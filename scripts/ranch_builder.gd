class_name RanchBuilder
extends Node3D

var mats: RanchMaterials
var stations: Dictionary = {}
var bridge_west: Vector3 = Vector3(-1.8, 0.0, 1.4)
var bridge_east: Vector3 = Vector3(3.0, 0.0, 1.4)
var braziers: Array[OmniLight3D] = []


func build_ranch(materials: RanchMaterials) -> void:
	mats = materials
	_setup_stations()
	_build_ground_and_paths()
	_build_stream_and_bridge()
	_build_rest_barn()
	_build_meadow_ponds_and_fences()
	_build_training_grounds()
	_build_perimeter_trees_and_rocks()
	_build_world_labels()


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in range(braziers.size()):
		var light := braziers[i]
		light.light_energy = 1.85 + sin(t * 7.5 + float(i) * 1.9) * 0.35 + cos(t * 13.0 + float(i)) * 0.15


func _setup_stations() -> void:
	stations = {
		"bridge": Vector3(-2.6, 0.0, 2.0),
		"pond": Vector3(-8.4, 0.0, 3.8),
		"barn": Vector3(-6.8, 0.0, -2.5),
		"meadow": Vector3(-5.8, 0.0, 1.8),
		"might": Vector3(6.2, 0.0, -4.8),
		"agility": Vector3(12.2, 0.0, -5.0),
		"sparring": Vector3(10.0, 0.0, -0.4),
		"wits": Vector3(8.0, 0.0, 5.4),
		"water_course": Vector3(15.2, 0.0, 2.2),
	}


func _add_mesh(
	parent: Node3D,
	mesh: Mesh,
	mat: Material,
	pos: Vector3,
	rot_deg: Vector3 = Vector3.ZERO,
	scl: Vector3 = Vector3.ONE,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _cyl(top_r: float, bot_r: float, height: float, segs: int = 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = height
	c.radial_segments = segs
	return c


func _sphere(radius: float, segs: int = 12) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segs
	s.rings = maxi(6, segs / 2)
	return s


func _build_ground_and_paths() -> void:
	# Main lush pastoral grass ground (no ink outline on ground plane).
	var grass_mat := mats.cel("grass", Color(0.41, 0.52, 0.27), 0.0, 0.085, 0.16)
	var grass_dark := mats.cel("grass_dark", Color(0.34, 0.44, 0.22), 0.0, 0.08, 0.18)
	var dirt_mat := mats.cel("dirt", Color(0.56, 0.47, 0.34), 0.0, 0.075, 0.18)
	var sand_mat := mats.cel("sand", Color(0.64, 0.56, 0.41), 0.0, 0.065, 0.15)

	_add_mesh(self, _box(Vector3(72.0, 1.0, 56.0)), grass_mat, Vector3(0.0, -0.5, 0.0), Vector3.ZERO, Vector3.ONE, false)

	# Subtle darker grass patches around meadow & perimeter for visual richness.
	var patch_positions := [
		Vector3(-15.0, 0.01, -9.0),
		Vector3(-13.0, 0.01, 2.0),
		Vector3(-6.0, 0.01, 11.0),
		Vector3(16.0, 0.01, -10.0),
		Vector3(18.0, 0.01, 9.0),
	]
	for p in patch_positions:
		_add_mesh(self, _cyl(4.5, 4.8, 0.03, 14), grass_dark, p, Vector3.ZERO, Vector3(1.2, 1.0, 0.85), false)

	# Training grounds dirt clearing on the right side.
	_add_mesh(self, _cyl(9.2, 9.5, 0.04, 20), dirt_mat, Vector3(10.0, 0.015, -1.2), Vector3.ZERO, Vector3(1.12, 1.0, 0.96), false)
	_add_mesh(self, _cyl(5.2, 5.4, 0.04, 16), dirt_mat, Vector3(8.4, 0.015, 5.0), Vector3.ZERO, Vector3(1.15, 1.0, 0.85), false)

	# Winding dirt path from barn -> bridge -> training grounds -> meadow pond.
	var path_nodes := [
		[Vector3(-6.2, 0.02, -0.6), Vector3(3.4, 0.03, 2.6), 18.0],
		[Vector3(-3.6, 0.02, 0.8), Vector3(3.6, 0.03, 2.0), -18.0],
		[Vector3(-1.4, 0.02, 1.4), Vector3(2.8, 0.03, 2.1), 0.0],
		[Vector3(3.2, 0.02, 1.0), Vector3(3.6, 0.03, 2.2), 16.0],
		[Vector3(-7.6, 0.02, 1.5), Vector3(2.2, 0.03, 3.2), 25.0],
	]
	for pn in path_nodes:
		_add_mesh(self, _box(pn[1]), sand_mat, pn[0], Vector3(0.0, pn[2], 0.0), Vector3.ONE, false)


func _build_stream_and_bridge() -> void:
	var water_mat := mats.water("stream_water", 0.9)
	var bank_mat := mats.cel("bank_mud", Color(0.47, 0.41, 0.31), 0.0, 0.07, 0.18)
	var rock_mat := mats.cel("river_rock", Color(0.50, 0.52, 0.53), 0.035, 0.09, 0.28)
	var wood_mat := mats.cel("bridge_wood", Color(0.49, 0.35, 0.22), 0.026, 0.07, 0.24)
	var wood_dark := mats.cel("wood_dark", Color(0.32, 0.22, 0.14), 0.026, 0.06, 0.26)

	# Stream runs diagonally from (-4.5, -24) through (0.6, 0) to (6.2, 24).
	var segments := 16
	for i in range(segments):
		var t0 := float(i) / float(segments)
		var t1 := float(i + 1) / float(segments)
		var p0 := Vector3(lerpf(-5.2, 6.8, t0) + sin(t0 * PI * 2.2) * 1.1, 0.0, lerpf(-24.0, 24.0, t0))
		var p1 := Vector3(lerpf(-5.2, 6.8, t1) + sin(t1 * PI * 2.2) * 1.1, 0.0, lerpf(-24.0, 24.0, t1))
		var mid := (p0 + p1) * 0.5
		var diff := p1 - p0
		var seg_len := diff.length() + 0.55
		var yaw := rad_to_deg(atan2(diff.x, diff.z))

		# Muddy bank skirt underneath water
		_add_mesh(self, _box(Vector3(3.7, 0.06, seg_len)), bank_mat, Vector3(mid.x, 0.02, mid.z), Vector3(0.0, yaw, 0.0), Vector3.ONE, false)
		# Flowing water ribbon
		_add_mesh(self, _box(Vector3(2.65, 0.08, seg_len)), water_mat, Vector3(mid.x, 0.05, mid.z), Vector3(0.0, yaw, 0.0), Vector3.ONE, false)

		# Riverbank boulders on alternating edges (skip right around the bridge).
		if absf(mid.z - 1.4) > 2.4:
			var side := -1.0 if (i % 2 == 0) else 1.0
			var rock_pos := Vector3(mid.x + side * 1.75, 0.22, mid.z)
			_add_mesh(self, _sphere(0.42, 8), rock_mat, rock_pos, Vector3(0.0, float(i * 37), 0.0), Vector3(1.2, 0.65, 0.95))

	# Wooden plank bridge across the stream at z = 1.4
	var bridge := Node3D.new()
	bridge.position = Vector3(0.75, 0.0, 1.4)
	bridge.rotation_degrees = Vector3(0.0, -10.0, 0.0)
	add_child(bridge)

	# Bridge beams & planks
	_add_mesh(bridge, _box(Vector3(4.3, 0.20, 0.30)), wood_dark, Vector3(0.0, 0.22, -1.05))
	_add_mesh(bridge, _box(Vector3(4.3, 0.20, 0.30)), wood_dark, Vector3(0.0, 0.22, 1.05))
	for p in range(9):
		var px := lerpf(-1.85, 1.85, float(p) / 8.0)
		_add_mesh(bridge, _box(Vector3(0.40, 0.14, 2.55)), wood_mat, Vector3(px, 0.34, 0.0))

	# Bridge railings & posts
	for z_side in [-1.18, 1.18]:
		for px in [-1.85, 0.0, 1.85]:
			_add_mesh(bridge, _box(Vector3(0.18, 0.95, 0.18)), wood_dark, Vector3(px, 0.72, z_side))
		_add_mesh(bridge, _box(Vector3(3.9, 0.13, 0.14)), wood_mat, Vector3(0.0, 1.06, z_side))
		_add_mesh(bridge, _box(Vector3(3.9, 0.11, 0.11)), wood_mat, Vector3(0.0, 0.68, z_side))


func _build_rest_barn() -> void:
	var barn := Node3D.new()
	barn.position = Vector3(-7.0, 0.0, -3.5)
	barn.rotation_degrees = Vector3(0.0, 16.0, 0.0)
	add_child(barn)

	var timber := mats.cel("barn_timber", Color(0.44, 0.31, 0.19), 0.032, 0.07, 0.25)
	var wall_wood := mats.cel("barn_wall", Color(0.56, 0.42, 0.26), 0.030, 0.08, 0.22)
	var roof_mat := mats.cel("barn_roof", Color(0.39, 0.29, 0.21), 0.034, 0.09, 0.26)
	var straw_mat := mats.cel("straw", Color(0.84, 0.71, 0.33), 0.024, 0.09, 0.18)
	var floor_mat := mats.cel("barn_floor", Color(0.53, 0.44, 0.31), 0.0, 0.07, 0.16)

	# Barn dirt/plank floor base
	_add_mesh(barn, _box(Vector3(7.4, 0.14, 4.8)), floor_mat, Vector3(0.0, 0.07, 0.0), Vector3.ZERO, Vector3.ONE, false)

	# Back & side walls (front stays open like the ranch image so you see the sleeping creature inside!)
	_add_mesh(barn, _box(Vector3(7.0, 2.7, 0.26)), wall_wood, Vector3(0.0, 1.45, -2.15))
	_add_mesh(barn, _box(Vector3(0.26, 2.7, 4.3)), wall_wood, Vector3(-3.4, 1.45, 0.0))
	_add_mesh(barn, _box(Vector3(0.26, 2.7, 4.3)), wall_wood, Vector3(3.4, 1.45, 0.0))

	# Front support posts & stall dividers
	for x_pos in [-3.4, -1.1, 1.1, 3.4]:
		_add_mesh(barn, _box(Vector3(0.28, 2.75, 0.28)), timber, Vector3(x_pos, 1.45, 2.05))
	_add_mesh(barn, _box(Vector3(0.18, 1.25, 2.6)), timber, Vector3(-1.1, 0.72, -0.7))
	_add_mesh(barn, _box(Vector3(0.18, 1.25, 2.6)), timber, Vector3(1.1, 0.72, -0.7))
	_add_mesh(barn, _box(Vector3(7.2, 0.28, 0.28)), timber, Vector3(0.0, 2.75, 2.05))

	# Pitched wooden gable roof (two angled slabs + ridge beam)
	_add_mesh(barn, _box(Vector3(7.9, 0.24, 3.3)), roof_mat, Vector3(0.0, 3.45, -1.15), Vector3(-28.0, 0.0, 0.0))
	_add_mesh(barn, _box(Vector3(7.9, 0.24, 3.3)), roof_mat, Vector3(0.0, 3.45, 1.15), Vector3(28.0, 0.0, 0.0))
	_add_mesh(barn, _box(Vector3(8.1, 0.30, 0.32)), timber, Vector3(0.0, 4.18, 0.0))

	# Cozy golden straw piles & hay bales inside the 3 stalls
	for sx in [-2.25, 0.0, 2.25]:
		_add_mesh(barn, _cyl(0.95, 1.15, 0.26, 10), straw_mat, Vector3(sx, 0.22, -0.35), Vector3.ZERO, Vector3(1.0, 1.0, 1.25))
	_add_mesh(barn, _box(Vector3(0.95, 0.62, 0.68)), straw_mat, Vector3(-2.45, 0.42, -1.4), Vector3(0.0, 12.0, 0.0))
	_add_mesh(barn, _box(Vector3(0.90, 0.58, 0.64)), straw_mat, Vector3(2.4, 0.40, -1.35), Vector3(0.0, -18.0, 0.0))

	# Warm hanging lantern light inside barn
	var lantern_mat := mats.cel("barn_lantern", Color(1.0, 0.82, 0.35), 0.015, 0.0, 0.0, Color(1.0, 0.72, 0.25), 2.2)
	_add_mesh(barn, _box(Vector3(0.24, 0.34, 0.24)), lantern_mat, Vector3(0.0, 2.35, 1.6))
	var barn_light := OmniLight3D.new()
	barn_light.position = Vector3(0.0, 2.2, 1.0)
	barn_light.light_color = Color(1.0, 0.82, 0.48)
	barn_light.light_energy = 1.15
	barn_light.omni_range = 7.5
	barn.add_child(barn_light)


func _build_meadow_ponds_and_fences() -> void:
	var water_mat := mats.water("pond_water", 0.35)
	var pond_rim := mats.cel("pond_rim", Color(0.55, 0.52, 0.44), 0.025, 0.08, 0.22)
	var lily_mat := mats.cel("lily_pad", Color(0.28, 0.56, 0.24), 0.018, 0.05, 0.16)
	var flower_mat := mats.cel("lily_flower", Color(0.96, 0.88, 0.76), 0.012, 0.02, 0.08)
	var fence_mat := mats.cel("fence_wood", Color(0.46, 0.34, 0.22), 0.024, 0.06, 0.24)

	# Two grazing meadow lily ponds matching the ranch image.
	var ponds := [
		{"pos": Vector3(-5.8, 0.03, 5.2), "rx": 2.3, "rz": 1.7},
		{"pos": Vector3(-11.8, 0.03, 8.6), "rx": 2.9, "rz": 2.2},
	]
	for pd in ponds:
		var p: Vector3 = pd["pos"]
		var rx: float = pd["rx"]
		var rz: float = pd["rz"]
		_add_mesh(self, _cyl(1.08, 1.14, 0.05, 16), pond_rim, p, Vector3.ZERO, Vector3(rx, 1.0, rz), false)
		_add_mesh(self, _cyl(0.98, 0.98, 0.08, 16), water_mat, p + Vector3(0.0, 0.03, 0.0), Vector3.ZERO, Vector3(rx, 1.0, rz), false)
		for l in range(4):
			var ang := float(l) * 1.6 + 0.4
			var lp := p + Vector3(cos(ang) * rx * 0.45, 0.09, sin(ang) * rz * 0.45)
			_add_mesh(self, _cyl(0.32, 0.32, 0.04, 8), lily_mat, lp, Vector3.ZERO, Vector3.ONE, false)
			if l == 0 or l == 2:
				_add_mesh(self, _sphere(0.11, 6), flower_mat, lp + Vector3(0.0, 0.07, 0.0), Vector3.ZERO, Vector3.ONE, false)

	# Wooden split-rail fences enclosing the Grazing Meadow.
	_build_fence_line(Vector3(-15.5, 0.0, 0.5), Vector3(-15.5, 0.0, 12.2), 6, fence_mat)
	_build_fence_line(Vector3(-15.5, 0.0, 12.2), Vector3(1.5, 0.0, 12.2), 8, fence_mat)
	_build_fence_line(Vector3(1.5, 0.0, 12.2), Vector3(-0.6, 0.0, 3.6), 4, fence_mat)
	_build_fence_line(Vector3(-1.4, 0.0, -0.8), Vector3(-3.0, 0.0, -6.4), 3, fence_mat)


func _build_fence_line(a: Vector3, b: Vector3, segments: int, mat: Material) -> void:
	var diff := b - a
	var yaw := rad_to_deg(atan2(diff.x, diff.z))
	var seg_len := diff.length() / float(segments)
	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var post_p := a.lerp(b, t)
		_add_mesh(self, _box(Vector3(0.15, 0.92, 0.15)), mat, post_p + Vector3(0.0, 0.46, 0.0), Vector3(0.0, yaw, 0.0))
		if i < segments:
			var next_p := a.lerp(b, float(i + 1) / float(segments))
			var mid := (post_p + next_p) * 0.5
			_add_mesh(self, _box(Vector3(0.09, 0.11, seg_len)), mat, mid + Vector3(0.0, 0.72, 0.0), Vector3(0.0, yaw, 0.0))
			_add_mesh(self, _box(Vector3(0.09, 0.11, seg_len)), mat, mid + Vector3(0.0, 0.36, 0.0), Vector3(0.0, yaw, 0.0))


func _build_training_grounds() -> void:
	var stone := mats.cel("train_stone", Color(0.55, 0.54, 0.50), 0.032, 0.09, 0.28)
	var iron := mats.cel("iron", Color(0.28, 0.29, 0.32), 0.026, 0.06, 0.26)
	var wood := mats.cel("train_wood", Color(0.54, 0.38, 0.23), 0.026, 0.07, 0.22)
	var red_flag := mats.cel("red_flag", Color(0.76, 0.22, 0.19), 0.022, 0.04, 0.18)
	var blue_flag := mats.cel("blue_flag", Color(0.24, 0.38, 0.68), 0.022, 0.04, 0.18)
	var gold_flag := mats.cel("gold_flag", Color(0.84, 0.66, 0.22), 0.022, 0.04, 0.18)
	var ring_sand := mats.cel("ring_sand", Color(0.68, 0.60, 0.45), 0.0, 0.06, 0.15)
	var chalk := mats.cel("ring_chalk", Color(0.86, 0.82, 0.72), 0.0, 0.02, 0.05)

	# 1. MIGHT STATION: Boulders, heavy barbell rack, and red/gold flags.
	var might_pos := Vector3(5.8, 0.0, -5.0)
	_add_mesh(self, _sphere(0.82, 9), stone, might_pos + Vector3(-1.3, 0.58, 0.8), Vector3.ZERO, Vector3(1.15, 0.85, 1.0))
	_add_mesh(self, _sphere(0.58, 8), stone, might_pos + Vector3(-0.2, 0.42, -0.7), Vector3.ZERO, Vector3(1.0, 0.8, 1.1))
	# Stone barbell
	_add_mesh(self, _cyl(0.08, 0.08, 2.2, 8), iron, might_pos + Vector3(1.2, 0.42, 0.3), Vector3(0.0, 22.0, 90.0))
	_add_mesh(self, _cyl(0.42, 0.42, 0.32, 10), stone, might_pos + Vector3(0.35, 0.42, 0.64), Vector3(0.0, 22.0, 90.0))
	_add_mesh(self, _cyl(0.42, 0.42, 0.32, 10), stone, might_pos + Vector3(2.05, 0.42, -0.04), Vector3(0.0, 22.0, 90.0))
	_add_flag(might_pos + Vector3(-2.1, 0.0, 1.6), red_flag, wood)
	_add_flag(might_pos + Vector3(2.2, 0.0, -1.2), gold_flag, wood)

	# 2. AGILITY STATION: Wooden hurdles, jump hoops, weave poles.
	var agil_pos := Vector3(12.2, 0.0, -5.2)
	for h in range(3):
		var hp := agil_pos + Vector3(float(h) * 1.45 - 1.4, 0.0, float(h) * 0.45 - 0.5)
		_add_mesh(self, _box(Vector3(0.14, 1.15, 0.14)), wood, hp + Vector3(0.0, 0.58, -0.75))
		_add_mesh(self, _box(Vector3(0.14, 1.15, 0.14)), wood, hp + Vector3(0.0, 0.58, 0.75))
		_add_mesh(self, _box(Vector3(0.12, 0.14, 1.65)), red_flag if h % 2 == 0 else wood, hp + Vector3(0.0, 0.95, 0.0))
	# Jump hoops
	for j in range(2):
		var torus := TorusMesh.new()
		torus.inner_radius = 0.72
		torus.outer_radius = 0.90
		torus.rings = 14
		torus.ring_segments = 8
		var jp := agil_pos + Vector3(1.8 + float(j) * 1.5, 1.25, 1.1 - float(j) * 0.8)
		_add_mesh(self, torus, wood, jp, Vector3(0.0, 35.0, 90.0))
		_add_mesh(self, _box(Vector3(0.16, 0.65, 0.16)), wood, Vector3(jp.x, 0.32, jp.z))

	# 3. SPARRING RING: Raised sandy circle with compass/star mark and perimeter posts.
	var ring_pos := Vector3(10.0, 0.0, -0.4)
	_add_mesh(self, _cyl(3.45, 3.65, 0.16, 24), stone, ring_pos + Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, false)
	_add_mesh(self, _cyl(3.15, 3.20, 0.18, 24), ring_sand, ring_pos + Vector3(0.0, 0.08, 0.0), Vector3.ZERO, Vector3.ONE, false)
	# Star/compass lines on the ring floor
	for a in range(4):
		_add_mesh(self, _box(Vector3(0.09, 0.02, 3.1)), chalk, ring_pos + Vector3(0.0, 0.18, 0.0), Vector3(0.0, float(a * 45), 0.0), Vector3.ONE, false)
	_add_flag(ring_pos + Vector3(-3.3, 0.0, -1.8), gold_flag, wood)
	_add_flag(ring_pos + Vector3(3.3, 0.0, -1.8), blue_flag, wood)

	# 4. WITS / CUNNING STATION: Low stone maze walls + 4 flickering braziers + blue flags.
	var wits_pos := Vector3(8.0, 0.0, 5.4)
	var wall_specs := [
		[Vector3(0.0, 0.45, -2.2), Vector3(5.6, 0.9, 0.48)],
		[Vector3(-2.6, 0.45, 0.0), Vector3(0.48, 0.9, 4.4)],
		[Vector3(2.6, 0.45, 0.0), Vector3(0.48, 0.9, 4.4)],
		[Vector3(-1.1, 0.45, 2.2), Vector3(2.6, 0.9, 0.48)],
		[Vector3(1.6, 0.45, 2.2), Vector3(1.8, 0.9, 0.48)],
		[Vector3(-0.7, 0.45, -0.5), Vector3(2.2, 0.85, 0.44)],
		[Vector3(0.9, 0.45, 0.7), Vector3(0.44, 0.85, 2.2)],
	]
	for ws in wall_specs:
		_add_mesh(self, _box(ws[1]), stone, wits_pos + ws[0])

	var brazier_offsets := [
		Vector3(-2.6, 0.0, -2.2),
		Vector3(2.6, 0.0, -2.2),
		Vector3(-2.6, 0.0, 2.2),
		Vector3(2.6, 0.0, 2.2),
	]
	for bo in brazier_offsets:
		_add_brazier(wits_pos + bo, iron)
	_add_flag(wits_pos + Vector3(-3.3, 0.0, 2.5), blue_flag, wood)
	_add_flag(wits_pos + Vector3(3.3, 0.0, -2.5), red_flag, wood)

	# 5. WATER COURSE: Shallow rocky pool with stepping stones.
	var wc_pos := Vector3(15.2, 0.0, 2.2)
	var water_mat := mats.water("water_course_water", 0.55)
	_add_mesh(self, _cyl(2.6, 2.8, 0.08, 16), stone, wc_pos + Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3(1.25, 1.0, 0.92), false)
	_add_mesh(self, _cyl(2.35, 2.4, 0.11, 16), water_mat, wc_pos + Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3(1.22, 1.0, 0.88), false)
	var step_offsets := [
		Vector3(-1.8, 0.14, 0.4),
		Vector3(-0.9, 0.14, -0.4),
		Vector3(0.0, 0.14, 0.3),
		Vector3(0.9, 0.14, -0.35),
		Vector3(1.8, 0.14, 0.25),
	]
	for so in step_offsets:
		_add_mesh(self, _cyl(0.46, 0.52, 0.22, 10), stone, wc_pos + so)


func _add_flag(pos: Vector3, flag_mat: Material, pole_mat: Material) -> void:
	_add_mesh(self, _cyl(0.06, 0.08, 2.3, 6), pole_mat, pos + Vector3(0.0, 1.15, 0.0))
	_add_mesh(self, _box(Vector3(0.75, 0.46, 0.06)), flag_mat, pos + Vector3(0.40, 1.98, 0.0))


func _add_brazier(pos: Vector3, iron_mat: Material) -> void:
	var fire_mat := mats.cel("brazier_fire", Color(1.0, 0.58, 0.15), 0.015, 0.0, 0.0, Color(1.0, 0.48, 0.10), 2.8)
	_add_mesh(self, _cyl(0.36, 0.24, 0.52, 8), iron_mat, pos + Vector3(0.0, 1.15, 0.0))
	_add_mesh(self, _cyl(0.04, 0.26, 0.58, 6), fire_mat, pos + Vector3(0.0, 1.62, 0.0), Vector3.ZERO, Vector3.ONE, false)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 2.1, 0.0)
	light.light_color = Color(1.0, 0.62, 0.24)
	light.light_energy = 1.8
	light.omni_range = 6.2
	add_child(light)
	braziers.append(light)


func _build_perimeter_trees_and_rocks() -> void:
	var trunk := mats.cel("pine_trunk", Color(0.36, 0.25, 0.16), 0.025, 0.06, 0.24)
	var pine_a := mats.cel("pine_a", Color(0.24, 0.44, 0.23), 0.032, 0.07, 0.24)
	var pine_b := mats.cel("pine_b", Color(0.29, 0.49, 0.25), 0.032, 0.07, 0.22)
	var rock := mats.cel("boulder", Color(0.50, 0.51, 0.49), 0.034, 0.09, 0.26)
	var flower_w := mats.cel("flower_white", Color(0.95, 0.94, 0.86), 0.0, 0.0, 0.05)
	var flower_y := mats.cel("flower_yellow", Color(0.93, 0.80, 0.26), 0.0, 0.0, 0.05)

	var tree_spots: Array[Vector3] = [
		Vector3(-17.5, 0.0, -9.5), Vector3(-13.8, 0.0, -11.0), Vector3(-9.2, 0.0, -12.0),
		Vector3(-18.5, 0.0, -3.5), Vector3(-18.0, 0.0, 3.0), Vector3(-18.2, 0.0, 9.8),
		Vector3(-14.5, 0.0, 14.5), Vector3(-8.5, 0.0, 14.8), Vector3(-2.0, 0.0, 15.2),
		Vector3(3.2, 0.0, -11.5), Vector3(8.5, 0.0, -12.2), Vector3(14.5, 0.0, -11.8),
		Vector3(19.5, 0.0, -8.0), Vector3(20.5, 0.0, -2.5), Vector3(20.0, 0.0, 5.5),
		Vector3(16.8, 0.0, 11.2), Vector3(11.0, 0.0, 12.6),
	]
	for i in range(tree_spots.size()):
		var tp: Vector3 = tree_spots[i]
		var s := 0.85 + float(i % 4) * 0.16
		var foliage := pine_a if i % 2 == 0 else pine_b
		_add_mesh(self, _cyl(0.22 * s, 0.30 * s, 1.35 * s, 7), trunk, tp + Vector3(0.0, 0.65 * s, 0.0))
		_add_mesh(self, _cyl(0.12 * s, 1.55 * s, 1.9 * s, 8), foliage, tp + Vector3(0.0, 2.0 * s, 0.0))
		_add_mesh(self, _cyl(0.08 * s, 1.25 * s, 1.7 * s, 8), foliage, tp + Vector3(0.0, 3.1 * s, 0.0))
		_add_mesh(self, _cyl(0.02, 0.85 * s, 1.45 * s, 8), foliage, tp + Vector3(0.0, 4.1 * s, 0.0))

	# Scattered decorative meadow rocks & wildflowers
	var rocks := [
		Vector3(-12.5, 0.25, 1.5), Vector3(-9.5, 0.22, 10.5),
		Vector3(4.2, 0.26, -8.5), Vector3(16.2, 0.28, -5.8),
	]
	for rp in rocks:
		_add_mesh(self, _sphere(0.55, 8), rock, rp, Vector3.ZERO, Vector3(1.3, 0.72, 1.0))

	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for _f in range(38):
		var fx := rng.randf_range(-14.5, -2.5)
		var fz := rng.randf_range(-1.0, 11.0)
		var fmat := flower_w if rng.randf() > 0.35 else flower_y
		_add_mesh(self, _sphere(0.10, 5), fmat, Vector3(fx, 0.08, fz), Vector3.ZERO, Vector3.ONE, false)


func _build_world_labels() -> void:
	var labels := [
		["GRAZING MEADOW", Vector3(-6.5, 1.6, 8.2), 24],
		["REST BARN", Vector3(-6.8, 4.7, -3.5), 22],
		["TRAINING GROUNDS", Vector3(10.0, 3.1, -8.6), 28],
		["MIGHT", Vector3(5.8, 2.5, -5.4), 20],
		["AGILITY", Vector3(12.2, 2.6, -5.8), 20],
		["SPARRING RING", Vector3(10.0, 2.2, -0.4), 20],
		["WITS", Vector3(8.0, 2.5, 5.2), 20],
		["WATER COURSE", Vector3(15.4, 2.2, 2.2), 20],
	]
	for item in labels:
		var lbl := Label3D.new()
		lbl.text = str(item[0])
		lbl.position = item[1]
		lbl.font_size = int(item[2])
		lbl.pixel_size = 0.015
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = Color(0.97, 0.94, 0.85, 0.95)
		lbl.outline_modulate = Color(0.08, 0.06, 0.05, 0.95)
		lbl.outline_size = 10
		lbl.no_depth_test = true
		add_child(lbl)
