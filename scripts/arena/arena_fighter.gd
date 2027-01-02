class_name ArenaFighter
extends Node3D
## One creature in the ring. The fight moves it about and names what it is
## doing; the poses in between are worked out here.

var rig: CreatureRig
var act := "idle"
## Which way it looks, as a turn around y. Eased towards, never snapped.
var facing := 0.0
## How far through its present action it is, from 0 to 1.
var through := 0.0
## What it suffers from, and how that looks.
var ailment := ""
var _ailment_node: Node3D
## Set when it is close to losing.
var in_trouble := false
var _clock := 0.0
var _pose := {"lean": 0.0, "roll": 0.0, "lift": 0.0, "squash": 1.0, "nod": 0.0}


func setup(creature: CreatureRig, kind: String, mats: RanchMaterials) -> ArenaFighter:
	rig = creature
	add_child(rig)
	rig.setup(kind, "", kind, mats, Vector3.ZERO)
	# The ring decides how it moves, not the ranch's walking and napping.
	rig.set_process(false)
	rig.name_label.visible = false
	_clock = randf() * 5.0
	return self


func show_ailment(id: String, world: ArenaWorld) -> void:
	if id == ailment:
		return
	ailment = id
	if _ailment_node:
		_ailment_node.queue_free()
		_ailment_node = null
	if id != "":
		_ailment_node = world.make_ailment(id)
		add_child(_ailment_node)
		_ailment_node.scale = Vector3.ONE * rig.size()


func look_towards(point: Vector3) -> void:
	facing = atan2(point.x - global_position.x, point.z - global_position.z)


func face_now() -> void:
	rig.body_root.rotation.y = facing


## What its face shows: what it is doing comes first, then what it suffers from.
func feeling() -> String:
	match act:
		"brace", "strike", "spin", "push":
			return "fierce"
		"reel":
			return "hurt"
		"pant":
			return "weary"
		"sniff":
			return "curious"
		"stare":
			return "unimpressed"
		"dizzy":
			return "dizzy"
		"down":
			return "fainted"
		"cheer":
			return "joyful"
	match ailment:
		"rattled", "burning":
			return "scared"
		"slowed":
			return "tired"
		"rooted":
			return "straining"
		"stunned":
			return "dizzy"
	return "worried" if in_trouble else "focused"


func step(delta: float) -> void:
	_clock += delta
	if rig.face:
		rig.face.feel(feeling())
	rig.act = act
	var t := _clock
	var want := {"lean": 0.0, "roll": 0.0, "lift": sin(t * 3.4) * 0.03, "squash": 1.0 + sin(t * 3.4) * 0.03, "nod": 0.0}
	var stride := 0.0
	var turn := facing
	var snap := 14.0
	match act:
		"idle":
			want["lean"] = 0.05
			turn += sin(t * 1.3) * 0.10
			stride = sin(t * 3.4) * 0.07
		"run":
			want["lift"] = absf(sin(t * 15.0)) * 0.20
			want["lean"] = 0.14
			stride = sin(t * 15.0) * 0.65
		"walk":
			want["lift"] = absf(sin(t * 8.0)) * 0.07
			want["lean"] = 0.06
			stride = sin(t * 8.0) * 0.42
		"pant":
			want["squash"] = 0.88 + sin(t * 10.0) * 0.06
			want["lean"] = 0.16
			want["nod"] = 0.55
		"spin":
			want["lift"] = 0.15
			want["lean"] = 0.10
			stride = 0.5
		"brace":
			want["squash"] = 0.80 + sin(t * 38.0) * 0.012
			want["lean"] = -0.16
			want["nod"] = 0.35
		"strike":
			want["lean"] = 0.42
			want["squash"] = 1.10
			want["nod"] = 0.30
			stride = 0.7
			snap = 26.0
		"reel":
			want["lean"] = -0.55
			want["roll"] = sin(t * 22.0) * 0.14
			want["nod"] = -0.5
			snap = 26.0
		"guard":
			want["squash"] = 0.84
			want["lean"] = 0.10
			want["nod"] = 0.50
		"push":
			want["lean"] = 0.34 + sin(t * 17.0) * 0.05
			want["nod"] = 0.25
			want["lift"] = absf(sin(t * 17.0)) * 0.05
			stride = sin(t * 17.0) * 0.5
		"sniff":
			want["lean"] = 0.24
			want["nod"] = 0.65 + sin(t * 12.0) * 0.12
			turn += sin(t * 1.9) * 0.45
		"stare":
			want["lift"] = 0.0
			want["squash"] = 1.0
		"dizzy":
			want["roll"] = sin(t * 4.2) * 0.22
			want["lean"] = cos(t * 4.2) * 0.14
			turn += sin(t * 2.1) * 0.5
		"down":
			want["roll"] = rig.lies[0]
			want["lift"] = rig.lies[1]
			want["squash"] = 0.94 + sin(t * 2.0) * 0.02
			snap = 9.0
		"cheer":
			# The heavy hardly leave the ground.
			want["lift"] = absf(sin(t * 6.5)) * 0.62 / pow(maxf(1.0, rig.size()), 3.0)
			want["squash"] = 1.0 + sin(t * 13.0) * 0.07
			want["nod"] = -0.35
			stride = sin(t * 13.0) * 0.4
	if rig.hops and act in ["run", "walk"]:
		want["lift"] *= 2.6
	elif rig.glides and act in ["run", "walk", "idle"]:
		want["lift"] = 0.0
	if rig.glides:
		# Its neck does the leaning: the coil stays on the ground.
		want["lean"] *= 0.30
		want["lift"] *= 0.20
	elif rig.hops and act in ["strike", "push"]:
		want["lift"] += 0.15
	var ease_in := minf(1.0, delta * snap)
	for k in _pose:
		_pose[k] = lerpf(_pose[k], want[k], ease_in)
	if _ailment_node:
		match ailment:
			"stunned":
				_ailment_node.rotation.y = t * 3.2
			"rattled":
				_ailment_node.rotation = Vector3(sin(t * 9.0) * 0.10, t * -2.4, cos(t * 7.0) * 0.10)
			"burning":
				_ailment_node.rotation.y = floorf(t * 9.0) * 0.7
				_ailment_node.scale = Vector3(1.0, 1.0 + sin(t * 19.0) * 0.10, 1.0) * rig.size()
			"slowed":
				_ailment_node.scale = Vector3.ONE * (1.0 + sin(t * 3.0) * 0.05) * rig.size()
				_ailment_node.position.y = -position.y
			"rooted":
				_ailment_node.position.y = -position.y
	var body := rig.body_root
	body.rotation = Vector3(-float(_pose["lean"]) * -1.0, lerp_angle(body.rotation.y, turn, minf(1.0, delta * 11.0)), _pose["roll"])
	if act == "spin":
		body.rotation.y = facing + smoothstep(0.1, 1.0, through) * TAU
	body.position.y = _pose["lift"]
	var s: float = _pose["squash"]
	body.scale = Vector3(2.0 - s, s, 2.0 - s)
	if rig.head_node:
		rig.head_node.rotation.x = _pose["nod"]
	if rig.tail_node:
		rig.tail_node.rotation.y = sin(t * (9.0 if act in ["run", "cheer"] else 3.0)) * 0.28
	for i in range(rig.legs.size()):
		var swing := stride * rig.beat(i)
		if rig.has_arms and i < 2:
			match act:
				"brace":
					swing = -1.9
				"strike":
					swing = -0.55
				"guard":
					swing = -0.45
				"cheer":
					# Beats its chest.
					swing = -1.05 + sin(t * 20.0 + i * PI) * 0.35
		rig.legs[i].rotation.x = lerpf(rig.legs[i].rotation.x, swing, ease_in)
