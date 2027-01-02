class_name SculptedBody
extends Skeleton3D
## A baked creature body. The rig moves plain nodes, as it always has (head,
## tail, legs); this copies them to the bones and adds what those imply: knees
## that bend as a foot lifts and a tail tip that trails. CreatureFace moves the face.
##
## A shape without four ordinary legs says in its PLAN how it moves. The rig then
## gets stand-in nodes to move, and the bones follow by name:
##   foot_<k>_<j>   feet that stand all round, on tentacles or crab legs
##   arm_<l,r>_<j>  arms; `hand_` marks where a ball is held, `nip_` is a pincer
##   dangle_<l,r>   legs that hang in the air
##   drop_<i>       falling rain
##   step_<l,r>     two legs to stand and hop on; `shank_` is the lower half, if it has a knee
##   tail_<j>       a chain that sways in the air or along the floor, see `tail`
##   neck_<j>       a long neck: it rears back, lunges, and lies down to sleep
##   ring_<k>       six parts of a coil, which ripples as it slithers
##   flame_<i>      fire, which burns low when it is tired
##   hatch          a lid that opens as far as the `jaw` does, but upwards
##   pendulum       swings once a second, and stops when it sleeps
##   hood_<l,r>     fins beside the neck: folded back to rest, spread in a fight
##   ear_, whisk_   <l,r>, which trail behind; `treat` is a thing in its paws
## PLAN: hops, glides (no bobbing), tail ("up" or "floor"), juggles_at (where the
## right hand goes to juggle), clean (bright paint), nod (how much of a nod its head makes), swings
## (tentacles that sway), boxes (two-part arms with the fists up, which punch in turn), sidles (walks sideways), hover (height), nature (see
## CreatureFace), bare (does not wear its own part),
## tall (where its name hangs, if it is taller than most),
## down (how it lies when beaten: its roll and its height) and top: where a part is worn,
## {bone, at, size, tilt}. A shape with leg_ bones only needs top, bare
## and toss (how high it throws balls, 1 is usual).

const FOLDER := "res://models/creatures/"
## How far the arms swing forward in each fight pose.
const REACH := {"brace": -0.55, "strike": 1.25, "guard": 0.60, "push": 1.0, "reel": -0.75, "pant": 0.45, "down": 0.50, "dizzy": 0.15}

## Bone name to the node that leads it.
var joints := {}
var clock := 0.0
## The part it carries, its own or another's.
var gift: SculptedGift

var _rig: CreatureRig
var _bones: Array = []
var _plan := {}
var _was: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _bend: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _legs: Array[Node3D] = []
var _height := 0.0
var _flop := 0.0
var _sway := 0.0
var _reach := 0.0
var _rain := 1.0
var _float := 1.0
var _loose := {}
var _stir := 0.0
var _laid := 0.0
var _heat := 1.0
var _ticking := 1.0
var _folded := 0.4
## How far each fist is out, for those that box, and whose turn it is.
var _punch := {"l": 0.0, "r": 0.0}
var _lead := "l"
var _last_act := ""
## Turns the arms to where they juggle, left and right.
var _arms := {}


static func exists(kind: String) -> bool:
	return ResourceLoader.exists(FOLDER + kind + ".res")


## `other` is the creature it was combined with: its colours and its part.
func build(rig: CreatureRig, kind: String, shape: Script, mats: RanchMaterials, other: String = "") -> void:
	_rig = rig
	_bones = shape.bones()
	var facts: Dictionary = shape.get_script_constant_map()
	_plan = facts.get("PLAN", {})
	rig.body_root.add_child(self)
	for i in range(_bones.size()):
		var b: Array = _bones[i]
		var parent: int = b[1]
		var from: Vector3 = b[2] - (_bones[parent][2] if parent >= 0 else Vector3.ZERO)
		add_bone(b[0])
		if parent >= 0:
			set_bone_parent(i, parent)
		set_bone_rest(i, Transform3D(Basis.IDENTITY, from))
		var joint := Node3D.new()
		joint.position = from
		(joints[_bones[parent][0]] if parent >= 0 else rig.body_root).add_child(joint)
		joints[b[0]] = joint
		if (b[0] as String).begins_with("drop_"):
			_loose[b[0]] = from
	reset_bone_poses()
	var skin_mesh := MeshInstance3D.new()
	skin_mesh.mesh = load(FOLDER + kind + ".res")
	var clean: bool = _plan.get("clean", false)
	if other != "":
		var theirs: Dictionary = CreatureRig.SCULPTED[other].get_script_constant_map()
		skin_mesh.material_override = mats.beast_in(kind + "+" + other, clean, facts["PALETTE"], theirs["PALETTE"])
	else:
		skin_mesh.material_override = mats.beast_in("clean", true) if clean else mats.beast()
	add_child(skin_mesh)
	skin_mesh.skin = create_skin_from_rest_transforms()
	skin_mesh.skeleton = NodePath("..")
	clock = float(hash(rig.monster_id) % 50) * 0.1
	if _on_four_legs():
		rig.head_node = joints["head"]
		rig.tail_node = joints["tail"]
		# In this order the walk moves opposite corners together.
		for l in ["leg_fl", "leg_fr", "leg_br", "leg_bl"]:
			rig.legs.append(joints[l])
	else:
		rig.head_node = _stand_in()
		rig.tail_node = _stand_in()
		for i in range(4):
			rig.legs.append(_stand_in())
	_legs = rig.legs
	rig.hops = _plan.get("hops", rig.hops)
	rig.label_height = _plan.get("tall", rig.label_height)
	rig.glides = _plan.get("glides", false)
	if _plan.has("down"):
		rig.lies = _plan["down"]
	rig.add_face(joints, 1.0)
	rig.face.nature = _plan.get("nature", {})
	# A basic creature has no part to give: then the body keeps its own.
	var gives: bool = other != "" and CreatureRig.SCULPTED[other].get_script_constant_map().has("GIFT")
	var giver := other if gives else kind
	if _plan.has("top") and CreatureRig.SCULPTED[giver].get_script_constant_map().has("GIFT") and (gives or not _plan.has("bare")):
		gift = SculptedGift.new()
		gift.build(self, giver, CreatureRig.SCULPTED[giver], _plan["top"], mats.beast_in("clean", true) if clean else mats.beast())
		if gift.is_worn():
			rig.label_height = maxf(rig.label_height, (_plan["top"]["at"] as Vector3).y + gift.height() + 0.15)
		elif _plan.has("juggles_at"):
			for s in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				var root := pivot("arm_%s_0" % side)
				var there: Vector3 = _plan["juggles_at"] * Vector3(s, 1, 1)
				_arms[side] = Quaternion((pivot("hand_" + side) - root).normalized(), (there - root).normalized())
	# After the rig, the fight poses and the face have had their say.
	process_priority = 10


func _on_four_legs() -> bool:
	return joints.has("leg_fl")


func _stand_in() -> Node3D:
	var node := Node3D.new()
	_rig.body_root.add_child(node)
	return node


## Where a bone sits in the shape.
func pivot(title: String) -> Vector3:
	return _bones[find_bone(title)][2]


func toss() -> float:
	return _plan.get("toss", 1.0)


## Where a hand is now, seen from the body.
func hand(side: String) -> Vector3:
	return _rig.body_root.global_transform.affine_inverse() * (joints["hand_" + side] as Node3D).global_position


## Asleep or beaten: then it holds nothing up.
func is_out() -> bool:
	return _rig.face.shown() in ["asleep", "fainted"]


func _process(delta: float) -> void:
	clock += delta
	if _on_four_legs():
		_follow_four_legs(delta)
	else:
		_follow_plan(delta)
	for i in range(_bones.size()):
		var joint: Node3D = joints[_bones[i][0]]
		set_bone_pose_rotation(i, joint.quaternion)
		set_bone_pose_position(i, joint.position)
		set_bone_pose_scale(i, joint.scale)


func _follow_four_legs(delta: float) -> void:
	joints["tail_tip"].rotation.y = joints["tail"].rotation.y * 0.8 + sin(clock * 2.0 - 0.9) * 0.10
	# Ears and lanterns lag behind what carries them.
	var rise := (_rig.body_root.position.y - _height) / maxf(delta, 0.001)
	_height = _rig.body_root.position.y
	_flop = lerpf(_flop, clampf(rise * 0.10, -0.5, 0.5), minf(1.0, delta * 12.0))
	for side in ["l", "r"]:
		if joints.has("ear_" + side):
			joints["ear_" + side].rotation.z += _flop * (1.0 if side == "l" else -1.0)
	if joints.has("lantern"):
		_sway = lerpf(_sway, joints["tail"].rotation.y, minf(1.0, delta * 4.0))
		joints["lantern"].rotation = Vector3(sin(clock * 1.7) * 0.08 - _flop * 0.5, 0, _sway * -0.9)
	_lift_feet(delta)
	for i in range(4):
		var fold := _bend[i]
		if _rig.has_arms and i < 2:
			# Elbows fold the other way, and stay bent while the fists are up.
			fold = -fold - clampf(-_legs[i].rotation.x - 0.6, 0.0, 1.2) * 0.55
		joints["shin_" + ["fl", "fr", "br", "bl"][i]].rotation.x = fold


## A foot coming forward is lifted: how much, for each leg.
func _lift_feet(delta: float) -> void:
	for i in range(4):
		var now := _legs[i].rotation.x
		var coming := clampf((_was[i] - now) / maxf(delta, 0.001) * 0.16, 0.0, 0.85)
		_was[i] = now
		_bend[i] = lerpf(_bend[i], coming, minf(1.0, delta * 16.0))


func _follow_plan(delta: float) -> void:
	_lift_feet(delta)
	var nod: float = _plan.get("nod", 1.0)
	joints["head"].rotation = _rig.head_node.rotation * nod
	var out := is_out()
	_trail(delta)
	if _plan.has("hover"):
		_float = lerpf(_float, 0.0 if out else 1.0, minf(1.0, delta * 3.0))
		joints["body"].position = pivot("body") + Vector3(0, float(_plan["hover"]) * _float + sin(clock * 1.8) * 0.045 * _float - 0.16 * (1.0 - _float), 0)
	for k in range(6):
		if joints.has("foot_%d_0" % k):
			_step_foot(k)
	# Arms: a slow sway, and in a fight a clear swing.
	var want: float = REACH.get(_rig.act, 0.0)
	if _rig.act == "cheer":
		want = -0.15 + sin(clock * 13.0) * 0.35
	elif out:
		want = 0.55
	_reach = lerpf(_reach, want, minf(1.0, delta * (20.0 if _rig.act == "strike" else 9.0)))
	for side in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		var parts := 0
		while joints.has("arm_%s_%d" % [side, parts]):
			parts += 1
		for j in range(parts):
			var sway := sin(clock * 2.3 + s * 1.2 - j * 0.9) * (0.10 if _plan.has("swings") else 0.05)
			# Hands dip as a ball lands in them.
			var catching := sin(clock * 0.62 * TAU * 3.0 + (0.0 if s < 0.0 else PI)) * 0.07 if gift and gift.kind == "juggler_octopus" and not out else 0.0
			joints["arm_%s_%d" % [side, j]].rotation = Vector3(_reach / parts + catching, 0, s * (sway - (0.25 if out else 0.0)))
		if _plan.has("boxes") and not _arms.has(side):
			_box(side, s, delta, out)
		if _arms.has(side):
			var root: Node3D = joints["arm_%s_0" % side]
			root.quaternion = Quaternion.IDENTITY.slerp(_arms[side], 0.0 if out else 1.0) * root.quaternion
		if joints.has("step_" + side):
			joints["step_" + side].rotation.x = _legs[3 if side == "l" else 2].rotation.x * 0.9
		if joints.has("shank_" + side):
			joints["shank_" + side].rotation.x = _bend[3 if side == "l" else 2]
		if joints.has("nip_" + side):
			# Pincers snap shut in a blow, and click now and then.
			var click := maxf(0.0, sin(clock * 9.0)) * 0.28 if fmod(clock + s, 3.4) < 1.05 else 0.0
			joints["nip_" + side].rotation.z = s * (0.30 if _rig.act == "brace" else -0.16 if _rig.act == "strike" else click)
		if joints.has("dangle_" + side):
			var i := 3 if side == "l" else 2
			joints["dangle_" + side].rotation = Vector3(_legs[i].rotation.x * 0.55 + sin(clock * 1.8 + s) * 0.10 + 1.15 * (1.0 - _float), 0, s * (0.05 + 0.35 * (1.0 - _float)))
	if joints.has("hatch"):
		joints["hatch"].rotation.x = -maxf(0.0, joints["jaw"].rotation.x) * 1.15
	if joints.has("pendulum"):
		_ticking = lerpf(_ticking, 0.0 if out else 1.0, minf(1.0, delta * 2.0))
		joints["pendulum"].rotation.z = sin(clock * PI) * 0.24 * _ticking
	if joints.has("hood_l"):
		# Spread wide to threaten or to cheer, folded away to sleep.
		var fold: float = {"calm": 0.55, "asleep": 1.15, "fainted": 1.05, "tired": 0.85, "weary": 0.75, "sulky": 0.80, "worried": 0.75, "hurt": 0.60, "scared": 0.95, "unimpressed": 0.70}.get(_rig.face.shown(), 0.30)
		if _rig.act == "brace":
			fold = -0.10
		elif _rig.act in ["strike", "push"]:
			# A fight is seen from the side, where a hood quite open is only a line.
			fold = 0.55
		_folded = lerpf(_folded, fold, minf(1.0, delta * 8.0))
		for s in [-1.0, 1.0]:
			joints["hood_l" if s < 0.0 else "hood_r"].rotation.y = s * (_folded + sin(clock * 1.9) * 0.05)
	if joints.has("neck_0"):
		_bend_neck(delta, out)
	if joints.has("ring_0"):
		_slither(delta)
	if joints.has("flame_0"):
		var hot: float = {"asleep": 0.45, "fainted": 0.35, "tired": 0.65, "weary": 0.65, "sulky": 0.75, "fierce": 1.25, "joyful": 1.15}.get(_rig.face.shown(), 1.0)
		_heat = lerpf(_heat, hot, minf(1.0, delta * 3.0))
		var fires := SculptedGift.burning(joints.keys(), clock, _heat)
		for title in fires:
			joints[title].scale = fires[title]
	# What it holds goes out of sight, inside its belly, while it juggles.
	if joints.has("treat") and not _arms.is_empty():
		joints["treat"].scale = Vector3.ONE * 0.02
		joints["treat"].global_position = (joints["body"] as Node3D).global_position
	# It stops raining when it is glad, and pours when it is not.
	var wet: float = {"happy": 0.0, "joyful": 0.0, "asleep": 0.45, "sulky": 1.25, "hurt": 1.35, "worried": 1.2}.get(_rig.face.shown(), 1.0)
	_rain = lerpf(_rain, wet, minf(1.0, delta * 3.0))
	var bits := SculptedGift.loose(_loose, clock, _rain)
	for title in bits:
		joints[title].position = bits[title][0]
		joints[title].scale = Vector3.ONE * float(bits[title][1])


## One fist after the other, straight out from the shoulder. A shove takes both, and
## so does a cheer, up in the air.
func _box(side: String, s: float, delta: float, out: bool) -> void:
	if _rig.act != _last_act:
		_last_act = _rig.act
		if _rig.act == "strike":
			_lead = "r" if _lead == "l" else "l"
	var cheers := _rig.act == "cheer"
	var far := 1.0 if cheers or _rig.act == "push" or (_rig.act == "strike" and side == _lead) else -0.12 if _rig.act == "brace" else 0.0
	_punch[side] = lerpf(_punch[side], far, minf(1.0, delta * (26.0 if far > 0.5 else 9.0)))
	var upper := (pivot("arm_%s_1" % side) - pivot("arm_%s_0" % side)).normalized()
	var fore := (pivot("hand_" + side) - pivot("arm_%s_1" % side)).normalized()
	var aim := (Vector3(s * 0.45, 1.0, 0.1) if cheers else Vector3(s * -0.10, 0.16, 1.0)).normalized()
	var bob := sin(clock * 3.2 + s) * 0.06 - (0.0 if out else _reach * 0.05)
	joints["arm_%s_0" % side].quaternion = Quaternion.IDENTITY.slerp(Quaternion(upper, aim), maxf(_punch[side], 0.0)) * Quaternion(Vector3.RIGHT, bob - _punch[side] * 0.2)
	joints["arm_%s_1" % side].quaternion = Quaternion.IDENTITY.slerp(Quaternion(fore, upper), maxf(_punch[side], 0.0))


## Tails, ears and whiskers lag behind what carries them.
func _trail(delta: float) -> void:
	var rise := (_rig.body_root.position.y - _height) / maxf(delta, 0.001)
	_height = _rig.body_root.position.y
	_flop = lerpf(_flop, clampf(rise * 0.10, -0.5, 0.5), minf(1.0, delta * 12.0))
	var wag := _rig.tail_node.rotation.y
	var j := 0
	while joints.has("tail_%d" % j):
		if _plan.get("tail", "up") == "floor":
			joints["tail_%d" % j].rotation.y = sin(clock * 1.6 - j * 0.9) * 0.10 + wag * 0.35
		else:
			joints["tail_%d" % j].rotation = Vector3(sin(clock * 1.5 - j * 0.8) * 0.05 + _flop * 0.22, 0, sin(clock * 1.2 - j * 0.7) * 0.06 + wag * 0.25)
		j += 1
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		if joints.has("ear_" + side):
			joints["ear_" + side].rotation.z -= _flop * s * 0.8
		if joints.has("whisk_" + side):
			joints["whisk_" + side].rotation = Vector3(sin(clock * 1.4 + s) * 0.10 - _flop * 0.4, 0, s * sin(clock * 1.1) * 0.10)


## Curves like an S, leans into a blow, and sinks down over its own coil to sleep.
func _bend_neck(delta: float, out: bool) -> void:
	_laid = lerpf(_laid, 1.0 if out else 0.0, minf(1.0, delta * 3.5))
	var turned := Basis.IDENTITY
	for j in range(3):
		var up := Vector3(sin(clock * 1.3 - j * 0.8) * 0.045 + _reach * 0.19, sin(clock * 0.9 - j * 0.7) * 0.05, sin(clock * 0.8 - j * 0.6) * 0.03)
		var joint: Node3D = joints["neck_%d" % j]
		joint.rotation = up.lerp(Vector3(0.22, 0, 0.80), _laid)
		turned = turned * joint.basis
	# The head stays level, whatever the neck does.
	var head: Node3D = joints["head"]
	head.quaternion = Quaternion.IDENTITY.slerp(turned.get_rotation_quaternion().inverse(), 0.55 + 0.37 * _laid) * head.quaternion


func _slither(delta: float) -> void:
	var busy := 0.0
	for leg in _legs:
		busy = maxf(busy, absf(leg.rotation.x))
	_stir = lerpf(_stir, clampf(busy * 2.2, 0.0, 1.0), minf(1.0, delta * 5.0))
	for k in range(6):
		var wave := sin(clock * 10.0 - k * TAU / 3.0)
		var rest := pivot("ring_%d" % k) - pivot("body")
		var way := Vector3(rest.x, 0, rest.z).normalized()
		joints["ring_%d" % k].position = rest + way * (wave * 0.060 * _stir + sin(clock * 1.6) * 0.008) + Vector3(0, maxf(0.0, wave) * 0.055 * _stir, 0)


## Every other foot steps together. A foot reaches out from the body, so a step is
## partly a turn around the body and partly a stretch.
func _step_foot(k: int) -> void:
	var i := 2 + k % 2
	var root: Node3D = joints["foot_%d_0" % k]
	var way: Vector3 = (joints["foot_%d_1" % k] as Node3D).position
	way = Vector3(way.x, 0, way.z).normalized()
	var hinge := way.cross(Vector3.UP)
	var stride := _legs[i].rotation.x
	var lift := _bend[i] * 0.42
	root.quaternion = Quaternion(Vector3.UP, stride * way.x * 0.75) * Quaternion(hinge, lift - stride * way.z * 0.55)
	var j := 1
	while joints.has("foot_%d_%d" % [k, j]):
		var wave := sin(clock * 1.7 + k * 1.3 - j * 0.9) * 0.11 if _plan.has("swings") else 0.0
		joints["foot_%d_%d" % [k, j]].quaternion = Quaternion(hinge, maxf(wave, -0.06) + lift * (0.5 if _plan.has("swings") else -0.55))
		j += 1
