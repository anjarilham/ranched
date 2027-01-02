class_name CreatureRig
extends Node3D

signal activity_finished(monster_id: String)

## Creatures with a baked body, by kind. See tools/bake_creatures.gd.
const SCULPTED := {
	"bramble": preload("res://scripts/creatures/bramble_shape.gd"),
	"lantern_fox": preload("res://scripts/creatures/lantern_fox_shape.gd"),
	"drum_hopper": preload("res://scripts/creatures/drum_hopper_shape.gd"),
	"juggler_octopus": preload("res://scripts/creatures/juggler_octopus_shape.gd"),
	"cottage_crab": preload("res://scripts/creatures/cottage_crab_shape.gd"),
	"grumble_cloud": preload("res://scripts/creatures/grumble_cloud_shape.gd"),
}

var monster_id: String = ""
var species_kind: String = "bramble"
## The creature it was combined with, if any: it gives its colours and its part.
## Set it before `setup`. Both must have a PALETTE, a PLAN and a GIFT.
var mixed_with := ""
## What it is doing in a fight, for bodies that pose their own arms.
var act := ""
## How it lies when beaten: how far it rolls over and how high its middle is then.
var lies := [1.42, 0.42]
var mats: RanchMaterials

var body_root: Node3D
var head_node: Node3D
var tail_node: Node3D
var legs: Array[Node3D] = []
## The front legs are arms: it can raise its fists.
var has_arms := false
## It jumps along with both feet at once.
var hops := false
## It walks sideways on the ranch.
var sidles := false
var face: CreatureFace
## How it is doing, as MonsterData.mood() tells it. Shows in its face and posture.
var mood := "calm"
var selection_ring: MeshInstance3D
var sleep_label: Label3D
var name_label: Label3D

var _waypoints: Array[Vector3] = []
var _is_walking: bool = false
var _is_sleeping: bool = false
var _activity_timer: float = 0.0
var _current_activity: String = ""
var _walk_speed: float = 5.4
var _phase: float = 0.0
var _is_selected: bool = false


func setup(id: String, display_name: String, kind: String, materials: RanchMaterials, start_pos: Vector3, start_sleeping: bool = false) -> void:
	monster_id = id
	species_kind = kind
	if not SCULPTED.has(mixed_with):
		mixed_with = ""
	mats = materials
	position = start_pos
	_is_sleeping = start_sleeping
	_phase = float(hash(id) % 100) * 0.1

	body_root = Node3D.new()
	add_child(body_root)
	scale = Vector3(1.18, 1.18, 1.18)

	has_arms = species_kind in ["bramble", "drum_hopper"]
	hops = species_kind == "drum_hopper"
	sidles = species_kind == "cottage_crab"
	match species_kind:
		_ when SCULPTED.has(species_kind):
			SculptedBody.new().build(self, species_kind, SCULPTED[species_kind], mats, mixed_with)
			if species_kind == "drum_hopper":
				face.nature = {"lid": -0.14, "brow": 0.5, "slant": -0.2, "smile": 0.55}
		"cinder":
			_build_cinder()
		"tidecoil":
			_build_tidecoil()
		_:
			_build_other()

	# Gold ground selection ring under the active creature.
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.78
	ring_mesh.outer_radius = 0.92
	ring_mesh.rings = 18
	ring_mesh.ring_segments = 6
	var ring_mat := mats.cel("select_ring", Color(0.95, 0.78, 0.25), 0.0, 0.0, 0.0, Color(0.95, 0.76, 0.22), 1.4)
	selection_ring = MeshInstance3D.new()
	selection_ring.mesh = ring_mesh
	selection_ring.material_override = ring_mat
	selection_ring.position = Vector3(0.0, 0.07, 0.0)
	selection_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	selection_ring.visible = false
	add_child(selection_ring)

	# Floating "Z Z" sleep indicator
	sleep_label = Label3D.new()
	sleep_label.text = "Z z"
	sleep_label.position = Vector3(0.0, 1.55, 0.0)
	sleep_label.font_size = 26
	sleep_label.pixel_size = 0.015
	sleep_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sleep_label.modulate = Color(0.94, 0.96, 1.0)
	sleep_label.outline_modulate = Color(0.08, 0.08, 0.12)
	sleep_label.outline_size = 10
	sleep_label.no_depth_test = true
	sleep_label.visible = _is_sleeping
	add_child(sleep_label)

	# Crisp creature name tag
	name_label = Label3D.new()
	name_label.text = display_name
	name_label.position = Vector3(0.0, 1.95, 0.0)
	name_label.font = UiSkin.BOLD
	name_label.font_size = 24
	name_label.pixel_size = 0.013
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.modulate = Color(0.98, 0.92, 0.72)
	name_label.outline_modulate = Color(0.07, 0.06, 0.05)
	name_label.outline_size = 9
	name_label.no_depth_test = true
	add_child(name_label)


## The young are smaller and the old walk slowly.
func show_age(stage: String) -> void:
	scale = Vector3.ONE * (0.98 if stage == "Whelp" else 1.18)
	_walk_speed = 3.6 if stage == "Elder" else 5.4


func wake_up() -> void:
	_is_sleeping = false
	sleep_label.visible = false


func set_selected(selected: bool) -> void:
	_is_selected = selected
	if selection_ring:
		selection_ring.visible = selected
	if name_label:
		name_label.modulate = Color(1.0, 0.88, 0.42) if selected else Color(0.92, 0.90, 0.84, 0.85)


func send_to_activity(waypoints: Array[Vector3], activity_id: String) -> void:
	_waypoints = waypoints.duplicate()
	_current_activity = activity_id
	_is_sleeping = false
	_is_walking = _waypoints.size() > 0
	_activity_timer = 0.0
	if sleep_label:
		sleep_label.visible = false


func skip_walk() -> void:
	if not _is_walking and _activity_timer <= 0.0:
		return
	if _waypoints.size() > 0:
		position = _waypoints[_waypoints.size() - 1]
		_waypoints.clear()
	_is_walking = false
	_activity_timer = 0.0
	_is_sleeping = (_current_activity == "rest")
	if sleep_label:
		sleep_label.visible = _is_sleeping
	var done_id := monster_id
	_current_activity = ""
	activity_finished.emit(done_id)


func is_busy() -> bool:
	return _is_walking or _activity_timer > 0.0


## Parts of a face, by the names CreatureFace knows.
func add_face(joints: Dictionary, size: float) -> void:
	face = CreatureFace.new().setup(joints, size, monster_id)
	add_child(face)


func _process(delta: float) -> void:
	_phase += delta
	if face:
		face.feel(_feeling())
	if _is_walking:
		_step_walk(delta)
	elif _activity_timer > 0.0:
		_activity_timer -= delta
		_animate_activity()
		if _activity_timer <= 0.0:
			_is_sleeping = (_current_activity == "rest")
			if sleep_label:
				sleep_label.visible = _is_sleeping
			_current_activity = ""
			activity_finished.emit(monster_id)
	else:
		_animate_idle()

	if sleep_label and sleep_label.visible:
		sleep_label.position.y = 1.45 + sin(_phase * 2.2) * 0.14


## What its face should show on the ranch.
func _feeling() -> String:
	if _is_sleeping:
		return "asleep"
	if _activity_timer > 0.0 and not _is_walking:
		match _current_activity:
			"rest":
				return "asleep"
			"play":
				return "joyful"
			"wits":
				return "focused"
			_:
				return "straining"
	if _is_walking and _current_activity == "play" and mood == "calm":
		return "happy"
	return mood


func _step_walk(delta: float) -> void:
	if _waypoints.is_empty():
		_is_walking = false
		_activity_timer = 1.05
		return

	var target := _waypoints[0]
	var to_target := target - position
	to_target.y = 0.0
	var dist := to_target.length()
	if dist <= 0.14:
		position.x = target.x
		position.z = target.z
		_waypoints.remove_at(0)
		if _waypoints.is_empty():
			_is_walking = false
			_activity_timer = 1.05
		return

	var dir := to_target / dist
	var move_dist := minf(dist, _walk_speed * delta)
	position += dir * move_dist
	var target_yaw := atan2(dir.x, dir.z)
	if sidles:
		# A crab hurries sideways, looking over its shoulder.
		target_yaw += 1.15
	body_root.rotation.y = lerp_angle(body_root.rotation.y, target_yaw, minf(1.0, delta * 10.0))

	# Lively walking bob & leg stride
	body_root.position.y = absf(sin(_phase * 11.0)) * (0.46 if hops else 0.18)
	body_root.rotation.z = 0.0 if hops else sin(_phase * 11.0) * 0.06
	for i in range(legs.size()):
		legs[i].rotation.x = sin(_phase * 11.0) * 0.45 * beat(i)
	if tail_node:
		tail_node.rotation.y = sin(_phase * 11.0) * 0.25


## Which way leg `i` swings: opposite corners together, or all at once in a hop.
func beat(i: int) -> float:
	return 1.0 if hops or i % 2 == 0 else -1.0


func _animate_activity() -> void:
	if _current_activity == "rest":
		body_root.position.y = lerpf(body_root.position.y, -0.14, 0.12)
		body_root.scale = Vector3(1.08, 0.84, 1.08)
		if sleep_label:
			sleep_label.visible = true
	elif _current_activity == "play":
		body_root.position.y = absf(sin(_phase * 10.0)) * 0.48
		body_root.rotation.y += 0.08
		body_root.scale = Vector3.ONE
	else:
		# Training exertion bounce & head nod
		body_root.position.y = absf(sin(_phase * 14.0)) * 0.26
		body_root.scale = Vector3(1.0 + sin(_phase * 14.0) * 0.06, 1.0 - sin(_phase * 14.0) * 0.06, 1.0)
		if head_node:
			head_node.rotation.x = sin(_phase * 14.0) * 0.22


func _animate_idle() -> void:
	if _is_sleeping:
		body_root.position.y = -0.12
		var breathe := 1.0 + sin(_phase * 1.9) * 0.04
		body_root.scale = Vector3(1.06 * breathe, 0.84, 1.06 * breathe)
		body_root.rotation.z = 0.0
	else:
		body_root.position.y = sin(_phase * 2.6) * 0.05
		body_root.rotation.z = 0.0
		var b := 1.0 + sin(_phase * 2.6) * 0.03
		body_root.scale = Vector3(b, 2.0 - b, b)
		if head_node:
			head_node.rotation.y = sin(_phase * 1.3) * 0.18
			# A tired or unhappy creature hangs its head.
			var droop: float = {"tired": 0.34, "worried": 0.18, "sulky": 0.24, "happy": -0.10}.get(mood, 0.0)
			head_node.rotation.x = lerpf(head_node.rotation.x, droop, 0.08)
		if tail_node:
			tail_node.rotation.y = sin(_phase * (7.0 if mood == "happy" else 3.1)) * 0.22
		for leg in legs:
			leg.rotation.x = lerpf(leg.rotation.x, 0.0, 0.15)


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 7
	return s


func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


func _cyl(tr: float, br: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = tr
	c.bottom_radius = br
	c.height = h
	c.radial_segments = 10
	return c


## A simple face for a creature that is not sculpted: eyes, lids, brows and a
## mouth on the front of the head. `style` is one of CreatureEyes.STYLES. `at` is the right eye, `mouth` the middle of
## the mouth with half its width in `wide`, and `yaw` how far the eyes look outwards.
func _simple_face(at: Vector3, r: float, skin: Color, style: String, mouth: Vector3, wide: float, yaw: float = 0.35) -> void:
	var look: Dictionary = CreatureEyes.STYLES[style]
	var iris: Color = look["iris"]
	var colour := mats.cel("eye_" + style, iris, 0.0, 0.0, 0.0, iris, {"ember": 1.6, "dark": 0.0}.get(style, 0.25))
	var light := mats.cel("eye_light", CreatureEyes.LIGHT, 0.0, 0.0, 0.0, CreatureEyes.LIGHT, 0.8)
	var dark := mats.cel("face_dark", Color(0.07, 0.05, 0.06), 0.0, 0.0)
	var gum := mats.cel("face_mouth", Color(0.09, 0.03, 0.04), 0.0, 0.0)
	var lid := mats.cel(species_kind + "_lid", skin.darkened(0.18), 0.008, 0.0)
	var brow := mats.cel(species_kind + "_brow", skin.darkened(0.55), 0.010, 0.0)
	var dome := _sphere(r * 1.15)
	dome.height = r * 1.15
	dome.is_hemisphere = true
	var joints := {}
	for s in [-1.0, 1.0]:
		var side := "_l" if s < 0.0 else "_r"
		var base := Node3D.new()
		base.position = Vector3(s * at.x, at.y, at.z)
		base.rotation.y = s * yaw
		head_node.add_child(base)
		for part in ["eye", "lid", "low", "brow"]:
			joints[part + side] = Node3D.new()
			base.add_child(joints[part + side])
		_part(base, _sphere(r * 1.22), dark, Vector3(0, 0, -r * 0.18), Vector3(0, 0, s * float(look["open"][2])), Vector3(1.12, 0.95, 0.85))
		_part(joints["eye" + side], _sphere(r), colour, Vector3.ZERO)
		joints["pupil" + side] = Node3D.new()
		joints["pupil" + side].position.z = r * 0.76
		joints["eye" + side].add_child(joints["pupil" + side])
		if look["pupil"] > 0.0:
			_part(joints["pupil" + side], _sphere(r * 0.34), dark, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.84))
		if style != "ember":
			_part(base, _sphere(r * 0.13), light, Vector3(-0.22, 0.24, 0.94) * r)
		_part(joints["lid" + side], dome, lid, Vector3.ZERO, Vector3(-25, 0, 0))
		_part(joints["low" + side], dome, lid, Vector3.ZERO, Vector3(212, 0, 0))
		joints["brow" + side].position = Vector3(0, r * 1.45, r * 0.30)
		_part(joints["brow" + side], _box(Vector3(r * 2.5, r * 0.50, r * 0.90)), brow, Vector3.ZERO)
		# Each half of the mouth swings from the middle.
		joints["lip" + side] = Node3D.new()
		joints["lip" + side].position = mouth
		head_node.add_child(joints["lip" + side])
		_part(joints["lip" + side], _box(Vector3(wide, 0.016, 0.04)), dark, Vector3(s * wide * 0.5, 0, -0.012), Vector3(0, s * 24, 0))
	joints["maw"] = Node3D.new()
	joints["maw"].position = mouth
	head_node.add_child(joints["maw"])
	_part(joints["maw"], _sphere(wide * 0.85), gum, Vector3(0, 0, -0.025), Vector3.ZERO, Vector3(1, 0.9, 0.40))
	add_face(joints, r / 0.066)


## For creatures with a script of their own.
func _build_other() -> void:
	push_error("No body for " + species_kind)


func _build_cinder() -> void:
	# Cinder (Embercrest): nimble weathered ivory-and-rust runner with bright ember crest and tail plume.
	var body_mat := mats.cel("cinder_body", Color(0.76, 0.66, 0.46), 0.052, 0.09, 0.30)
	var crest_mat := mats.cel("cinder_crest", Color(0.68, 0.29, 0.13), 0.050, 0.08, 0.30)
	var fire_mat := mats.cel("cinder_fire", Color(0.96, 0.60, 0.14), 0.024, 0.0, 0.0, Color(1.0, 0.46, 0.10), 2.1)

	# Agile upright-hunched torso
	_part(body_root, _sphere(0.42), body_mat, Vector3(0.0, 0.72, 0.0), Vector3(15.0, 0.0, 0.0), Vector3(0.85, 1.05, 1.15))
	_part(body_root, _box(Vector3(0.68, 0.22, 0.48)), crest_mat, Vector3(0.0, 0.96, -0.05), Vector3(-18.0, 0.0, 0.0))

	# Head with swept twin crests
	head_node = Node3D.new()
	head_node.position = Vector3(0.0, 1.12, 0.34)
	body_root.add_child(head_node)
	_part(head_node, _sphere(0.30), body_mat, Vector3(0.0, 0.0, 0.08), Vector3.ZERO, Vector3(0.95, 0.88, 1.18))
	_part(head_node, _cyl(0.02, 0.12, 0.58), crest_mat, Vector3(-0.14, 0.24, -0.10), Vector3(-42.0, 0.0, 18.0))
	_part(head_node, _cyl(0.02, 0.12, 0.58), crest_mat, Vector3(0.14, 0.24, -0.10), Vector3(-42.0, 0.0, -18.0))
	_simple_face(Vector3(0.150, 0.055, 0.335), 0.056, Color(0.76, 0.66, 0.46), "ember", Vector3(0, -0.095, 0.415), 0.12)

	# Two agile springy legs
	for sx in [-0.26, 0.26]:
		var leg := Node3D.new()
		leg.position = Vector3(sx, 0.42, 0.02)
		body_root.add_child(leg)
		_part(leg, _cyl(0.10, 0.13, 0.68), crest_mat, Vector3(0.0, -0.06, 0.0))
		_part(leg, _box(Vector3(0.20, 0.12, 0.32)), body_mat, Vector3(0.0, -0.36, 0.08))
		legs.append(leg)

	# Long tail with glowing ember plume
	tail_node = Node3D.new()
	tail_node.position = Vector3(0.0, 0.64, -0.44)
	body_root.add_child(tail_node)
	_part(tail_node, _cyl(0.07, 0.14, 0.72), crest_mat, Vector3(0.0, 0.14, -0.28), Vector3(-55.0, 0.0, 0.0))
	_part(tail_node, _cyl(0.02, 0.20, 0.48), fire_mat, Vector3(0.0, 0.44, -0.56), Vector3(-20.0, 0.0, 0.0))


func _build_tidecoil() -> void:
	# Tidecoil (Streamwyrm): coiled deep slate-blue serpent with pale mist belly plates and finned ears.
	var scale_mat := mats.cel("tide_scale", Color(0.24, 0.39, 0.58), 0.046, 0.09, 0.30)
	var belly_mat := mats.cel("tide_belly", Color(0.66, 0.75, 0.80), 0.032, 0.06, 0.22)
	var fin_mat := mats.cel("tide_fin", Color(0.36, 0.62, 0.66), 0.028, 0.05, 0.24)

	# Coiled body torus base + upright neck
	var coil := TorusMesh.new()
	coil.inner_radius = 0.32
	coil.outer_radius = 0.68
	coil.rings = 16
	coil.ring_segments = 10
	_part(body_root, coil, scale_mat, Vector3(0.0, 0.24, 0.0))
	_part(body_root, _cyl(0.22, 0.29, 0.76), scale_mat, Vector3(0.0, 0.68, 0.24), Vector3(14.0, 0.0, 0.0))
	_part(body_root, _box(Vector3(0.24, 0.64, 0.12)), belly_mat, Vector3(0.0, 0.66, 0.44), Vector3(14.0, 0.0, 0.0))

	# Serpent head with side fins
	head_node = Node3D.new()
	head_node.position = Vector3(0.0, 1.06, 0.36)
	body_root.add_child(head_node)
	_part(head_node, _sphere(0.28), scale_mat, Vector3(0.0, 0.0, 0.10), Vector3.ZERO, Vector3(1.0, 0.82, 1.28))
	_part(head_node, _box(Vector3(0.44, 0.14, 0.28)), fin_mat, Vector3(-0.28, 0.08, -0.04), Vector3(0.0, -25.0, 18.0))
	_part(head_node, _box(Vector3(0.44, 0.14, 0.28)), fin_mat, Vector3(0.28, 0.08, -0.04), Vector3(0.0, 25.0, -18.0))
	_simple_face(Vector3(0.155, 0.065, 0.350), 0.056, Color(0.24, 0.39, 0.58), "amber", Vector3(0, -0.085, 0.445), 0.12)

	# Tail fin poking out of coil
	tail_node = Node3D.new()
	tail_node.position = Vector3(0.0, 0.24, -0.58)
	body_root.add_child(tail_node)
	_part(tail_node, _box(Vector3(0.16, 0.34, 0.44)), fin_mat, Vector3(0.0, 0.10, -0.18), Vector3(20.0, 0.0, 0.0))
