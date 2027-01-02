class_name SculptedGift
extends Skeleton3D
## The part a creature is known for, and passes on when two are combined: a
## cottage, a raincloud, juggling balls. It is baked by itself as <kind>_gift.res,
## so any body can carry it. Parts that are worn hang on the body's "top"; juggled
## ones fly between its hands.

var kind := ""
var _bones: Array = []
var _body: SculptedBody
var _bits := {}
var _rest := {}
var _clock := 0.0
var _how: Dictionary
var _base := Vector3.ZERO
var _calm := 1.0
## How high balls are thrown, beside the usual.
var _toss := 1.0


func build(body: SculptedBody, from: String, shape: Script, top: Dictionary, mat: Material) -> void:
	kind = from
	_body = body
	_bones = shape.gift_bones()
	_how = shape.GIFT
	_clock = body.clock
	for i in range(_bones.size()):
		var b: Array = _bones[i]
		var parent: int = b[1]
		add_bone(b[0])
		if parent >= 0:
			set_bone_parent(i, parent)
		var at: Vector3 = b[2] - (_bones[parent][2] if parent >= 0 else Vector3.ZERO)
		set_bone_rest(i, Transform3D(Basis.IDENTITY, at))
		_bits[b[0]] = i
		_rest[b[0]] = at
	reset_bone_poses()
	var mesh := MeshInstance3D.new()
	mesh.mesh = load(SculptedBody.FOLDER + kind + "_gift.res")
	mesh.material_override = mat
	# Its bones travel far from where it was made.
	mesh.extra_cull_margin = 3.0
	add_child(mesh)
	mesh.skin = create_skin_from_rest_transforms()
	mesh.skeleton = NodePath("..")
	if _how.has("juggled"):
		_toss = body.toss()
		body.get_parent().add_child(self)
	else:
		var holder: Node3D = body.joints[top["bone"]]
		holder.add_child(self)
		_base = (top["at"] as Vector3) - body.pivot(top["bone"]) + Vector3(0, _how.get("above", 0.0), 0)
		position = _base
		rotation.x = deg_to_rad(top["tilt"])
		scale = Vector3.ONE * float(top["size"]) * float(_how.get("size", 1.0))
	process_priority = 11


func is_worn() -> bool:
	return not _how.has("juggled")


## How far up it reaches above where it is worn.
func height() -> float:
	return float(_how.get("above", 0.0)) + 0.90 * scale.y


func _process(delta: float) -> void:
	_clock += delta
	if _how.has("juggled"):
		_juggle(delta)
		return
	if _how.has("above"):
		# A cloud drifts after its owner instead of sitting still.
		position = _base + Vector3(sin(_clock * 0.9) * 0.05, sin(_clock * 1.7) * 0.035, cos(_clock * 0.7) * 0.03)
	var fires := burning(_bits.keys(), _clock, 1.0)
	for title in fires:
		set_bone_pose_scale(_bits[title], fires[title])
	for title: String in _bits:
		if title.begins_with("moon_"):
			var at: Vector3 = _rest[title]
			set_bone_pose_position(_bits[title], at.rotated(Vector3.UP, _clock * 0.9) + Vector3(0, sin(_clock * 1.6 + at.x * 9.0) * 0.03, 0))
		if title.begins_with("fish_"):
			# They swim round, always looking ahead.
			var at: Vector3 = _rest[title]
			var turned := _clock * 0.8
			set_bone_pose_position(_bits[title], at.rotated(Vector3.UP, turned) + Vector3(0, sin(_clock * 2.1 + at.y * 20.0) * 0.035, 0))
			set_bone_pose_rotation(_bits[title], Quaternion(Vector3.UP, turned + sin(_clock * 9.0) * 0.12))
		if title == "spark":
			# Mostly small, with a flash now and then.
			var flash := 1.0 if fmod(_clock, 2.6) < 0.5 and fmod(_clock * 9.0, 2.0) < 1.3 else 0.45
			set_bone_pose_scale(_bits[title], Vector3.ONE * flash)
	var bits := loose(_rest, _clock, 1.0)
	for title in bits:
		var bit: Array = bits[title]
		set_bone_pose_position(_bits[title], bit[0])
		set_bone_pose_scale(_bits[title], Vector3.ONE * bit[1])


## How large each flame is now: {name: scale}. `heat` is how well it burns.
static func burning(titles: Array, clock: float, heat: float) -> Dictionary:
	var out := {}
	for title: String in titles:
		if title.begins_with("flame_"):
			var i := int(title.get_slice("_", 1))
			var lick := sin(clock * 9.0 + i * 2.1) * 0.10 + sin(clock * 14.3 + i * 4.7) * 0.07
			out[title] = Vector3(heat * (1.0 - lick * 0.35), heat * (1.0 + lick), heat * (1.0 - lick * 0.35))
	return out


## Where falling drops and rising puffs of smoke are now: {name: [place, size]}.
## `much` is how hard it rains.
static func loose(rest: Dictionary, clock: float, much: float) -> Dictionary:
	var out := {}
	for title: String in rest:
		if title.begins_with("drop_"):
			var t := fmod(clock * 0.9 + int(title.right(1)) * 0.37, 1.0)
			# It swells at the cloud, then falls.
			var fall := maxf(0.0, t - 0.30) / 0.70
			var size := minf(t / 0.30, 1.0) * (1.0 - smoothstep(0.85, 1.0, t)) * much
			out[title] = [rest[title] - Vector3(0, fall * fall * 0.46, 0), maxf(size, 0.02)]
		elif title.begins_with("puff_"):
			var t := fmod(clock * 0.32 + int(title.right(1)) / 3.0, 1.0)
			out[title] = [rest[title] + Vector3(sin(t * 5.0) * 0.06, t * 0.48, -t * 0.10), maxf(0.02, sin(t * PI) * (0.55 + t * 0.9))]
	for title in out:
		# The ink line stays as wide on a tiny thing and would show as a black dot,
		# so until it has some size it waits where it comes from, out of sight.
		if out[title][1] < 0.22:
			out[title] = [rest[title], 0.02]
	return out


## Three balls in the air, thrown from hand to hand in turn. They lie on the
## ground while it sleeps or is beaten.
func _juggle(delta: float) -> void:
	_calm = move_toward(_calm, 0.0 if _body.is_out() else 1.0, delta * 2.5)
	for i in range(3):
		var t := fmod(_clock * 0.62 + i / 3.0, 1.0)
		var to_right := t < 0.5
		var u := fmod(t, 0.5) * 2.0
		var from := _body.hand("l" if to_right else "r")
		var to := _body.hand("r" if to_right else "l")
		# It rests in the hand for a moment before it is thrown.
		var w := clampf((u - 0.16) / 0.84, 0.0, 1.0)
		var high := (0.42 + from.distance_to(to) * 0.16) * _toss
		var at := from.lerp(to, w) + Vector3(0, high * 4.0 * w * (1.0 - w), 0)
		var side := -1.0 if i == 0 else 1.0
		var lying := Vector3(side * (0.62 + 0.14 * (i % 2)), 0.092, 0.62 + 0.15 * i)
		# On the ground beside it, however its body has rolled over.
		var holder := get_parent_node_3d()
		lying = holder.transform.affine_inverse() * lying
		set_bone_pose_position(i, lying.lerp(at, smoothstep(0.0, 1.0, _calm)))
		set_bone_pose_rotation(i, Quaternion(Vector3(0.6, 0.2, 0.77).normalized(), _clock * 5.0 * _calm + i))
