class_name RanchBuilder
extends Node3D

var mats: RanchMaterials
var stations: Dictionary = {}
var bridge_west: Vector3 = Vector3(-2.4, 0.0, 1.4)
var bridge_east: Vector3 = Vector3(2.8, 0.0, 1.4)
var braziers: Array[OmniLight3D] = []


func build_ranch(materials: RanchMaterials) -> void:
	mats = materials
	_setup_stations()
	_build_ground_and_hills()
	_build_stream_and_bridge()
	_build_rest_barn()
	_build_meadow_ponds_and_fences()
	_build_roads_and_gates()
	_build_training_grounds()
	_build_forest_bushes_and_details()
	_build_world_labels()


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in range(braziers.size()):
		var light := braziers[i]
		light.light_energy = 1.45 + sin(t * 7.2 + float(i) * 1.9) * 0.28 + cos(t * 12.5 + float(i)) * 0.12


func _stream_center_x(z: float) -> float:
	return -0.6 + z * 0.25 + sin(z * 0.16) * 1.45


func _setup_stations() -> void:
	stations = {
		"bridge": Vector3(-3.4, 0.0, 2.0),
		"pond": Vector3(-10.2, 0.0, 4.6),
		"barn": Vector3(-8.2, 0.0, -2.4),
		"meadow": Vector3(-7.0, 0.0, 2.2),
		"might": Vector3(6.8, 0.0, -5.6),
		"agility": Vector3(14.2, 0.0, -5.8),
		"sparring": Vector3(11.4, 0.0, -0.6),
		"wits": Vector3(9.0, 0.0, 6.2),
		"water_course": Vector3(17.6, 0.0, 2.5),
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


func _build_ground_and_hills() -> void:
	# Vast analytic painted ground with winding roads, training plateau, and curved riverbed.
	var ground_mat := mats.ground()
	_add_mesh(self, _box(Vector3(124.0, 1.0, 98.0)), ground_mat, Vector3(0.0, -0.5, 0.0), Vector3.ZERO, Vector3.ONE, false)

	# Soft rolling grassy valley hills along the distant far edges for depth.
	var hill_mat := mats.cel("hill_grass", Color(0.26, 0.34, 0.19), 0.0, 0.08, 0.20)
	var hills: Array[Array] = [
		[Vector3(-34.0, -0.6, -24.0), Vector3(16.0, 3.8, 12.0)],
		[Vector3(-14.0, -0.8, -28.0), Vector3(15.0, 3.5, 11.0)],
		[Vector3(10.0, -0.7, -27.0), Vector3(16.0, 4.0, 12.0)],
		[Vector3(34.0, -0.6, -20.0), Vector3(14.0, 3.6, 12.0)],
		[Vector3(-38.0, -0.8, 2.0), Vector3(12.0, 3.2, 16.0)],
		[Vector3(38.0, -0.8, 6.0), Vector3(12.0, 3.2, 16.0)],
	]
	for h in hills:
		_add_mesh(self, _sphere(1.0, 12), hill_mat, h[0], Vector3.ZERO, h[1], false)


func _build_stream_and_bridge() -> void:
	var water_mat := mats.water("stream_water", 0.72)
	var rock_mat := mats.cel("river_rock", Color(0.41, 0.43, 0.42), 0.036, 0.09, 0.30)
	var rock_dark := mats.cel("river_rock_dark", Color(0.32, 0.34, 0.34), 0.036, 0.09, 0.30)
	var wood_mat := mats.cel("bridge_wood", Color(0.41, 0.29, 0.19), 0.028, 0.08, 0.28)
	var wood_dark := mats.cel("wood_dark", Color(0.25, 0.18, 0.12), 0.028, 0.07, 0.28)
	var bush_mat := mats.cel("river_bush", Color(0.22, 0.34, 0.17), 0.028, 0.07, 0.25)

	# Smooth curved stream running all the way through the valley (-36 to +36 in Z).
	var segments := 30
	for i in range(segments):
		var t0 := float(i) / float(segments)
		var t1 := float(i + 1) / float(segments)
		var z0 := lerpf(-36.0, 36.0, t0)
		var z1 := lerpf(-36.0, 36.0, t1)
		var p0 := Vector3(_stream_center_x(z0), 0.0, z0)
		var p1 := Vector3(_stream_center_x(z1), 0.0, z1)
		var mid := (p0 + p1) * 0.5
		var diff := p1 - p0
		var seg_len := diff.length() + 0.55
		var yaw := rad_to_deg(atan2(diff.x, diff.z))

		_add_mesh(self, _box(Vector3(2.35, 0.06, seg_len)), water_mat, Vector3(mid.x, 0.04, mid.z), Vector3(0.0, yaw, 0.0), Vector3.ONE, false)

		# Riverbank mossy stones & small reed bushes tightly hugging the stream.
		if absf(mid.z - 1.4) > 2.3:
			var side := -1.0 if (i % 2 == 0) else 1.0
			var rmat := rock_mat if (i % 3 != 0) else rock_dark
			var rpos := Vector3(mid.x + side * 1.48, 0.20, mid.z)
			_add_mesh(self, _sphere(0.38, 8), rmat, rpos, Vector3(0.0, float(i * 41), 0.0), Vector3(1.25, 0.62, 0.95))
			if i % 3 == 0:
				_add_mesh(self, _sphere(0.26, 7), rock_dark, Vector3(mid.x - side * 1.42, 0.14, mid.z + 0.5), Vector3.ZERO, Vector3(1.1, 0.55, 1.0))
			if i % 4 == 1:
				_add_mesh(self, _sphere(0.42, 7), bush_mat, Vector3(mid.x + side * 2.05, 0.28, mid.z - 0.3), Vector3.ZERO, Vector3(1.15, 0.78, 1.1))

	# Weathered timber-and-stone footbridge at z = 1.4
	var bx := _stream_center_x(1.4)
	var bridge := Node3D.new()
	bridge.position = Vector3(bx, 0.0, 1.4)
	bridge.rotation_degrees = Vector3(0.0, -11.0, 0.0)
	add_child(bridge)

	# Stone abutments at bridge ends
	_add_mesh(bridge, _box(Vector3(0.65, 0.42, 2.75)), rock_dark, Vector3(-2.15, 0.18, 0.0))
	_add_mesh(bridge, _box(Vector3(0.65, 0.42, 2.75)), rock_dark, Vector3(2.15, 0.18, 0.0))

	# Timber stringers & deck planks
	_add_mesh(bridge, _box(Vector3(4.3, 0.20, 0.28)), wood_dark, Vector3(0.0, 0.24, -1.05))
	_add_mesh(bridge, _box(Vector3(4.3, 0.20, 0.28)), wood_dark, Vector3(0.0, 0.24, 1.05))
	for p in range(9):
		var px := lerpf(-1.82, 1.82, float(p) / 8.0)
		var arch_y := 0.34 + cos(float(p - 4) * 0.32) * 0.07
		_add_mesh(bridge, _box(Vector3(0.39, 0.13, 2.55)), wood_mat, Vector3(px, arch_y, 0.0))

	# Bridge railings & corner posts
	for z_side in [-1.18, 1.18]:
		for px in [-1.88, 0.0, 1.88]:
			_add_mesh(bridge, _box(Vector3(0.18, 0.98, 0.18)), wood_dark, Vector3(px, 0.72, z_side))
		_add_mesh(bridge, _box(Vector3(3.95, 0.13, 0.13)), wood_mat, Vector3(0.0, 1.08, z_side))
		_add_mesh(bridge, _box(Vector3(3.95, 0.10, 0.10)), wood_mat, Vector3(0.0, 0.70, z_side))


func _build_rest_barn() -> void:
	var barn := Node3D.new()
	barn.position = Vector3(-8.2, 0.0, -3.4)
	barn.rotation_degrees = Vector3(0.0, 18.0, 0.0)
	add_child(barn)

	var timber := mats.cel("barn_timber", Color(0.32, 0.23, 0.15), 0.036, 0.08, 0.30)
	var wall_wood := mats.cel("barn_wall", Color(0.45, 0.34, 0.22), 0.034, 0.09, 0.28)
	var roof_mat := mats.cel("barn_roof", Color(0.34, 0.28, 0.21), 0.036, 0.09, 0.30)
	var straw_mat := mats.cel("straw", Color(0.72, 0.60, 0.29), 0.026, 0.09, 0.22)
	var stone_base := mats.cel("barn_stone", Color(0.43, 0.43, 0.40), 0.032, 0.09, 0.28)

	# Low stone foundation curb + warm dirt floor
	_add_mesh(barn, _box(Vector3(7.9, 0.24, 5.1)), stone_base, Vector3(0.0, 0.10, 0.0), Vector3.ZERO, Vector3.ONE, false)

	# Back & side timber walls (open front bays like the reference image)
	_add_mesh(barn, _box(Vector3(7.4, 2.75, 0.26)), wall_wood, Vector3(0.0, 1.52, -2.25))
	_add_mesh(barn, _box(Vector3(0.26, 2.75, 4.5)), wall_wood, Vector3(-3.6, 1.52, 0.0))
	_add_mesh(barn, _box(Vector3(0.26, 2.75, 4.5)), wall_wood, Vector3(3.6, 1.52, 0.0))

	# Front posts, arched stall beams & stall dividers
	for x_pos in [-3.6, -1.2, 1.2, 3.6]:
		_add_mesh(barn, _box(Vector3(0.30, 2.85, 0.30)), timber, Vector3(x_pos, 1.54, 2.15))
	_add_mesh(barn, _box(Vector3(0.18, 1.25, 2.8)), timber, Vector3(-1.2, 0.78, -0.75))
	_add_mesh(barn, _box(Vector3(0.18, 1.25, 2.8)), timber, Vector3(1.2, 0.78, -0.75))
	_add_mesh(barn, _box(Vector3(7.6, 0.32, 0.32)), timber, Vector3(0.0, 2.85, 2.15))
	# Angled wooden knee braces along front fascia
	for bx in [-2.9, -1.9, -0.5, 0.5, 1.9, 2.9]:
		var sgn := -1.0 if (bx < -2.4 or (bx > -1.0 and bx < 0.0) or (bx > 1.3 and bx < 2.4)) else 1.0
		_add_mesh(barn, _box(Vector3(0.14, 0.72, 0.16)), timber, Vector3(bx, 2.52, 2.12), Vector3(0.0, 0.0, sgn * 38.0))

	# Gambrel / arched double-slope roof (closer to the iconic reference barn!)
	_add_mesh(barn, _box(Vector3(8.4, 0.22, 2.05)), roof_mat, Vector3(0.0, 3.25, -1.85), Vector3(-44.0, 0.0, 0.0))
	_add_mesh(barn, _box(Vector3(8.4, 0.22, 2.05)), roof_mat, Vector3(0.0, 3.25, 1.85), Vector3(44.0, 0.0, 0.0))
	_add_mesh(barn, _box(Vector3(8.4, 0.22, 1.85)), roof_mat, Vector3(0.0, 4.18, -0.68), Vector3(-18.0, 0.0, 0.0))
	_add_mesh(barn, _box(Vector3(8.4, 0.22, 1.85)), roof_mat, Vector3(0.0, 4.18, 0.68), Vector3(18.0, 0.0, 0.0))
	_add_mesh(barn, _box(Vector3(8.6, 0.28, 0.30)), timber, Vector3(0.0, 4.52, 0.0))
	# Side gable fill panels
	for side_x in [-3.6, 3.6]:
		_add_mesh(barn, _box(Vector3(0.24, 1.45, 3.0)), wall_wood, Vector3(side_x, 3.55, 0.0))

	# Cozy golden straw piles & hay bales inside the 3 stalls
	for sx in [-2.4, 0.0, 2.4]:
		_add_mesh(barn, _cyl(1.02, 1.24, 0.28, 10), straw_mat, Vector3(sx, 0.28, -0.35), Vector3.ZERO, Vector3(1.02, 1.0, 1.28))
	_add_mesh(barn, _box(Vector3(1.0, 0.64, 0.72)), straw_mat, Vector3(-2.55, 0.50, -1.45), Vector3(0.0, 12.0, 0.0))
	_add_mesh(barn, _box(Vector3(0.95, 0.60, 0.68)), straw_mat, Vector3(2.50, 0.48, -1.40), Vector3(0.0, -18.0, 0.0))

	# Hanging warm lantern inside barn
	var lantern_mat := mats.cel("barn_lantern", Color(0.98, 0.78, 0.32), 0.015, 0.0, 0.0, Color(1.0, 0.68, 0.22), 2.1)
	_add_mesh(barn, _box(Vector3(0.22, 0.32, 0.22)), lantern_mat, Vector3(0.0, 2.42, 1.72))
	var barn_light := OmniLight3D.new()
	barn_light.position = Vector3(0.0, 2.25, 1.1)
	barn_light.light_color = Color(1.0, 0.78, 0.44)
	barn_light.light_energy = 1.05
	barn_light.omni_range = 6.8
	barn.add_child(barn_light)


func _build_meadow_ponds_and_fences() -> void:
	var water_mat := mats.water("pond_water", 0.30)
	var pond_rim := mats.cel("pond_rim", Color(0.41, 0.40, 0.34), 0.028, 0.09, 0.26)
	var lily_mat := mats.cel("lily_pad", Color(0.22, 0.42, 0.20), 0.018, 0.05, 0.20)
	var flower_mat := mats.cel("lily_flower", Color(0.90, 0.84, 0.72), 0.012, 0.02, 0.08)
	var fence_mat := mats.cel("fence_wood", Color(0.38, 0.28, 0.18), 0.028, 0.07, 0.28)
	var rock_mat := mats.cel("pond_rock", Color(0.44, 0.45, 0.43), 0.032, 0.09, 0.28)

	# Two Grazing Meadow lily ponds matching the reference ranch layout.
	var ponds := [
		{"pos": Vector3(-6.4, 0.03, 5.4), "rx": 2.45, "rz": 1.80},
		{"pos": Vector3(-13.2, 0.03, 9.2), "rx": 3.15, "rz": 2.30},
	]
	for pd in ponds:
		var p: Vector3 = pd["pos"]
		var rx: float = pd["rx"]
		var rz: float = pd["rz"]
		_add_mesh(self, _cyl(1.09, 1.15, 0.06, 18), pond_rim, p, Vector3.ZERO, Vector3(rx, 1.0, rz), false)
		_add_mesh(self, _cyl(0.99, 0.99, 0.09, 18), water_mat, p + Vector3(0.0, 0.03, 0.0), Vector3.ZERO, Vector3(rx, 1.0, rz), false)
		for l in range(5):
			var ang := float(l) * 1.32 + 0.3
			var lp := p + Vector3(cos(ang) * rx * 0.48, 0.10, sin(ang) * rz * 0.48)
			_add_mesh(self, _cyl(0.30, 0.30, 0.04, 8), lily_mat, lp, Vector3.ZERO, Vector3.ONE, false)
			if l == 0 or l == 3:
				_add_mesh(self, _sphere(0.10, 6), flower_mat, lp + Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, false)
		# Pond edge stones
		for r in range(3):
			var ra := float(r) * 2.1 + 0.8
			_add_mesh(self, _sphere(0.34, 7), rock_mat, p + Vector3(cos(ra) * rx * 1.02, 0.18, sin(ra) * rz * 1.02), Vector3.ZERO, Vector3(1.2, 0.58, 0.95))

	# Wooden split-rail fences enclosing the Grazing Meadow, with an opening at the southwest road gate!
	_build_fence_line(Vector3(-12.2, 0.0, -2.5), Vector3(-17.8, 0.0, -1.2), 3, fence_mat)
	_build_fence_line(Vector3(-17.8, 0.0, -1.2), Vector3(-17.8, 0.0, 9.2), 5, fence_mat)
	# (Gap between (-17.8, 9.2) and (-14.5, 13.8) for the Southwest Ranch Entrance Gate!)
	_build_fence_line(Vector3(-14.2, 0.0, 14.0), Vector3(1.8, 0.0, 14.0), 8, fence_mat)
	_build_fence_line(Vector3(1.8, 0.0, 14.0), Vector3(-1.1, 0.0, 3.6), 5, fence_mat)
	_build_fence_line(Vector3(-2.0, 0.0, -0.7), Vector3(-3.8, 0.0, -6.2), 3, fence_mat)


func _build_fence_line(a: Vector3, b: Vector3, segments: int, mat: Material) -> void:
	var diff := b - a
	var yaw := rad_to_deg(atan2(diff.x, diff.z))
	var seg_len := diff.length() / float(segments)
	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var post_p := a.lerp(b, t)
		_add_mesh(self, _box(Vector3(0.16, 0.96, 0.16)), mat, post_p + Vector3(0.0, 0.48, 0.0), Vector3(0.0, yaw, 0.0))
		if i < segments:
			var next_p := a.lerp(b, float(i + 1) / float(segments))
			var mid := (post_p + next_p) * 0.5
			_add_mesh(self, _box(Vector3(0.09, 0.11, seg_len)), mat, mid + Vector3(0.0, 0.74, 0.0), Vector3(0.0, yaw, 0.0))
			_add_mesh(self, _box(Vector3(0.09, 0.11, seg_len)), mat, mid + Vector3(0.0, 0.38, 0.0), Vector3(0.0, yaw, 0.0))


func _build_roads_and_gates() -> void:
	var timber := mats.cel("gate_timber", Color(0.32, 0.23, 0.15), 0.032, 0.08, 0.28)
	var plank := mats.cel("gate_plank", Color(0.46, 0.35, 0.22), 0.028, 0.08, 0.26)
	var stone := mats.cel("road_stone", Color(0.44, 0.45, 0.42), 0.032, 0.09, 0.28)
	var iron := mats.cel("road_iron", Color(0.24, 0.25, 0.27), 0.024, 0.06, 0.26)
	var lantern_mat := mats.cel("road_lantern", Color(0.98, 0.76, 0.30), 0.014, 0.0, 0.0, Color(1.0, 0.65, 0.20), 2.2)

	# 1. Southwest Ranch Entrance Gate Arch (where the main wagon road enters the meadow).
	var gate := Node3D.new()
	gate.position = Vector3(-16.1, 0.0, 11.7)
	gate.rotation_degrees = Vector3(0.0, -48.0, 0.0)
	add_child(gate)
	_add_mesh(gate, _box(Vector3(0.34, 3.3, 0.34)), timber, Vector3(-1.85, 1.65, 0.0))
	_add_mesh(gate, _box(Vector3(0.34, 3.3, 0.34)), timber, Vector3(1.85, 1.65, 0.0))
	_add_mesh(gate, _box(Vector3(4.5, 0.34, 0.38)), timber, Vector3(0.0, 3.22, 0.0))
	_add_mesh(gate, _box(Vector3(2.4, 0.56, 0.14)), plank, Vector3(0.0, 2.82, 0.08))
	_add_mesh(gate, _box(Vector3(0.22, 0.30, 0.22)), lantern_mat, Vector3(-1.35, 2.72, 0.18))
	var gate_light := OmniLight3D.new()
	gate_light.position = Vector3(-1.35, 2.6, 0.25)
	gate_light.light_color = Color(1.0, 0.75, 0.38)
	gate_light.light_energy = 1.0
	gate_light.omni_range = 5.5
	gate.add_child(gate_light)

	# Wooden supply cart & barrels parked near the southwest entrance road
	var cart := Node3D.new()
	cart.position = Vector3(-20.4, 0.0, 14.4)
	cart.rotation_degrees = Vector3(0.0, 28.0, 0.0)
	add_child(cart)
	_add_mesh(cart, _box(Vector3(2.0, 0.55, 1.25)), plank, Vector3(0.0, 0.72, 0.0))
	_add_mesh(cart, _cyl(0.42, 0.42, 0.14, 12), timber, Vector3(-0.55, 0.42, 0.70), Vector3(90.0, 0.0, 0.0))
	_add_mesh(cart, _cyl(0.42, 0.42, 0.14, 12), timber, Vector3(-0.55, 0.42, -0.70), Vector3(90.0, 0.0, 0.0))
	_add_mesh(cart, _box(Vector3(1.1, 0.12, 0.12)), timber, Vector3(1.35, 0.52, -0.35))
	_add_mesh(cart, _box(Vector3(1.1, 0.12, 0.12)), timber, Vector3(1.35, 0.52, 0.35))
	_add_mesh(cart, _cyl(0.32, 0.34, 0.72, 10), timber, Vector3(-0.35, 1.15, 0.0))
	_add_mesh(cart, _cyl(0.28, 0.30, 0.64, 10), plank, Vector3(0.38, 1.12, 0.12))

	# 2. Roadside Wooden Signposts along the Southwest, Northeast, and Southeast roads
	var signs: Array[Array] = [
		[Vector3(-23.0, 0.0, 19.2), 25.0],
		[Vector3(21.4, 0.0, -10.8), -32.0],
		[Vector3(19.8, 0.0, 12.2), 40.0],
	]
	for sp in signs:
		var snode := Node3D.new()
		snode.position = sp[0]
		snode.rotation_degrees = Vector3(0.0, float(sp[1]), 0.0)
		add_child(snode)
		_add_mesh(snode, _box(Vector3(0.18, 2.0, 0.18)), timber, Vector3(0.0, 1.0, 0.0))
		_add_mesh(snode, _box(Vector3(1.25, 0.34, 0.10)), plank, Vector3(0.35, 1.68, 0.08))
		_add_mesh(snode, _box(Vector3(1.05, 0.28, 0.10)), plank, Vector3(-0.25, 1.26, -0.08))

	# 3. Road border fence rail segments & mossy mile-marker stones along the incoming roads
	_build_fence_line(Vector3(-27.5, 0.0, 17.5), Vector3(-21.2, 0.0, 14.8), 3, timber)
	_build_fence_line(Vector3(19.5, 0.0, -14.2), Vector3(25.0, 0.0, -19.5), 3, timber)

	var milestones: Array[Vector3] = [
		Vector3(-29.0, 0.32, 21.8), Vector3(-25.2, 0.30, 16.5),
		Vector3(25.5, 0.32, -14.5), Vector3(20.5, 0.28, -7.2),
		Vector3(17.5, 0.30, 13.8), Vector3(25.0, 0.34, 17.2),
	]
	for ms in milestones:
		_add_mesh(self, _cyl(0.22, 0.30, 0.72, 7), stone, ms)
		_add_mesh(self, _box(Vector3(0.16, 0.08, 0.16)), iron, ms + Vector3(0.0, 0.38, 0.0))


func _build_training_grounds() -> void:
	var stone := mats.cel("train_stone", Color(0.47, 0.48, 0.45), 0.036, 0.09, 0.30)
	var stone_dark := mats.cel("train_stone_dark", Color(0.36, 0.38, 0.37), 0.036, 0.09, 0.30)
	var iron := mats.cel("iron", Color(0.24, 0.25, 0.28), 0.028, 0.07, 0.28)
	var wood := mats.cel("train_wood", Color(0.45, 0.32, 0.20), 0.028, 0.08, 0.26)
	var red_flag := mats.cel("red_flag", Color(0.68, 0.21, 0.18), 0.024, 0.05, 0.22)
	var blue_flag := mats.cel("blue_flag", Color(0.22, 0.34, 0.58), 0.024, 0.05, 0.22)
	var gold_flag := mats.cel("gold_flag", Color(0.76, 0.58, 0.22), 0.024, 0.05, 0.22)
	var ring_sand := mats.cel("ring_sand", Color(0.58, 0.50, 0.37), 0.0, 0.07, 0.18)
	var chalk := mats.cel("ring_chalk", Color(0.82, 0.78, 0.68), 0.0, 0.02, 0.05)

	# 1. MIGHT STATION: Heavy mossy boulders, barbell rack, and red/gold pennants.
	var might_pos := Vector3(6.6, 0.0, -5.6)
	_add_mesh(self, _sphere(0.90, 9), stone, might_pos + Vector3(-1.3, 0.62, 0.8), Vector3.ZERO, Vector3(1.18, 0.85, 1.0))
	_add_mesh(self, _sphere(0.62, 8), stone_dark, might_pos + Vector3(-0.2, 0.44, -0.8), Vector3.ZERO, Vector3(1.0, 0.82, 1.12))
	# Stone barbell
	_add_mesh(self, _cyl(0.08, 0.08, 2.3, 8), iron, might_pos + Vector3(1.3, 0.44, 0.3), Vector3(0.0, 22.0, 90.0))
	_add_mesh(self, _cyl(0.44, 0.44, 0.34, 10), stone_dark, might_pos + Vector3(0.40, 0.44, 0.66), Vector3(0.0, 22.0, 90.0))
	_add_mesh(self, _cyl(0.44, 0.44, 0.34, 10), stone_dark, might_pos + Vector3(2.20, 0.44, -0.06), Vector3(0.0, 22.0, 90.0))
	# Timber rack frame
	_add_mesh(self, _box(Vector3(0.18, 1.35, 0.18)), wood, might_pos + Vector3(0.7, 0.68, -1.2))
	_add_mesh(self, _box(Vector3(0.18, 1.35, 0.18)), wood, might_pos + Vector3(2.1, 0.68, -1.2))
	_add_mesh(self, _box(Vector3(1.75, 0.18, 0.18)), wood, might_pos + Vector3(1.4, 1.25, -1.2))
	_add_flag(might_pos + Vector3(-2.3, 0.0, 1.8), red_flag, wood)
	_add_flag(might_pos + Vector3(2.5, 0.0, -1.4), gold_flag, wood)

	# 2. AGILITY STATION: Wooden hurdles, 3 timber jump hoops, weave poles.
	var agil_pos := Vector3(14.0, 0.0, -6.0)
	for h in range(3):
		var hp := agil_pos + Vector3(float(h) * 1.45 - 1.8, 0.0, float(h) * 0.42 - 0.5)
		_add_mesh(self, _box(Vector3(0.14, 1.22, 0.14)), wood, hp + Vector3(0.0, 0.60, -0.78))
		_add_mesh(self, _box(Vector3(0.14, 1.22, 0.14)), wood, hp + Vector3(0.0, 0.60, 0.78))
		_add_mesh(self, _box(Vector3(0.12, 0.14, 1.72)), red_flag if h % 2 == 0 else wood, hp + Vector3(0.0, 1.0, 0.0))
	for j in range(3):
		var torus := TorusMesh.new()
		torus.inner_radius = 0.74
		torus.outer_radius = 0.92
		torus.rings = 14
		torus.ring_segments = 8
		var jp := agil_pos + Vector3(1.2 + float(j) * 1.45, 1.28, 1.25 - float(j) * 0.72)
		_add_mesh(self, torus, wood, jp, Vector3(0.0, 34.0, 90.0))
		_add_mesh(self, _box(Vector3(0.16, 0.66, 0.16)), wood, Vector3(jp.x, 0.33, jp.z))

	# 3. SPARRING RING: Raised dusty sandy circle with compass/star mark + wooden practice frame.
	var ring_pos := Vector3(11.4, 0.0, -0.6)
	_add_mesh(self, _cyl(3.75, 3.95, 0.16, 26), stone_dark, ring_pos + Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, false)
	_add_mesh(self, _cyl(3.45, 3.50, 0.18, 26), ring_sand, ring_pos + Vector3(0.0, 0.08, 0.0), Vector3.ZERO, Vector3.ONE, false)
	for a in range(4):
		_add_mesh(self, _box(Vector3(0.08, 0.02, 3.25)), chalk, ring_pos + Vector3(0.0, 0.18, 0.0), Vector3(0.0, float(a * 45), 0.0), Vector3.ONE, false)
	# Wooden sparring rack / post beside the ring
	_add_mesh(self, _box(Vector3(0.20, 1.85, 0.20)), wood, ring_pos + Vector3(-3.8, 0.92, -0.4))
	_add_mesh(self, _box(Vector3(1.25, 0.16, 0.16)), wood, ring_pos + Vector3(-3.3, 1.55, -0.4))
	_add_flag(ring_pos + Vector3(-3.5, 0.0, -2.2), gold_flag, wood)
	_add_flag(ring_pos + Vector3(3.6, 0.0, -2.0), blue_flag, wood)

	# 4. WITS / CUNNING MAZE: Individual weathered grey stone blocks + warm campfires + flags!
	var wits_pos := Vector3(9.0, 0.0, 6.2)
	_build_stone_wall_blocks(wits_pos + Vector3(-3.0, 0.0, -2.4), wits_pos + Vector3(3.0, 0.0, -2.4), 7, stone, stone_dark)
	_build_stone_wall_blocks(wits_pos + Vector3(-3.0, 0.0, -2.4), wits_pos + Vector3(-3.0, 0.0, 2.4), 6, stone, stone_dark)
	_build_stone_wall_blocks(wits_pos + Vector3(3.0, 0.0, -2.4), wits_pos + Vector3(3.0, 0.0, 2.4), 6, stone, stone_dark)
	_build_stone_wall_blocks(wits_pos + Vector3(-3.0, 0.0, 2.4), wits_pos + Vector3(-0.6, 0.0, 2.4), 3, stone, stone_dark)
	_build_stone_wall_blocks(wits_pos + Vector3(1.0, 0.0, 2.4), wits_pos + Vector3(3.0, 0.0, 2.4), 3, stone, stone_dark)
	# Inner puzzle walls
	_build_stone_wall_blocks(wits_pos + Vector3(-1.8, 0.0, -0.6), wits_pos + Vector3(0.6, 0.0, -0.6), 3, stone, stone_dark)
	_build_stone_wall_blocks(wits_pos + Vector3(1.1, 0.0, -0.4), wits_pos + Vector3(1.1, 0.0, 1.5), 3, stone, stone_dark)

	var brazier_offsets: Array[Vector3] = [
		Vector3(-2.6, 0.0, -2.0),
		Vector3(2.6, 0.0, -2.0),
		Vector3(-2.6, 0.0, 2.0),
		Vector3(2.6, 0.0, 2.0),
	]
	for bo in brazier_offsets:
		_add_brazier(wits_pos + bo, iron)
	_add_flag(wits_pos + Vector3(-3.7, 0.0, 2.7), blue_flag, wood)
	_add_flag(wits_pos + Vector3(3.7, 0.0, -2.7), red_flag, wood)

	# 5. WATER COURSE: Organic dark-stone-rimmed shallow pool with stepping stones.
	var wc_pos := Vector3(17.6, 0.0, 2.5)
	var water_mat := mats.water("water_course_water", 0.48)
	_add_mesh(self, _cyl(2.85, 3.05, 0.08, 18), stone_dark, wc_pos + Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3(1.26, 1.0, 0.92), false)
	_add_mesh(self, _cyl(2.58, 2.62, 0.11, 18), water_mat, wc_pos + Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3(1.22, 1.0, 0.88), false)
	var step_offsets: Array[Vector3] = [
		Vector3(-2.1, 0.15, 0.45),
		Vector3(-1.1, 0.15, -0.42),
		Vector3(-0.1, 0.15, 0.36),
		Vector3(0.95, 0.15, -0.35),
		Vector3(2.0, 0.15, 0.30),
		Vector3(0.45, 0.15, 0.95),
	]
	for so in step_offsets:
		_add_mesh(self, _cyl(0.46, 0.52, 0.24, 10), stone, wc_pos + so)


func _build_stone_wall_blocks(a: Vector3, b: Vector3, count: int, stone_a: Material, stone_b: Material) -> void:
	var diff := b - a
	var yaw := rad_to_deg(atan2(diff.x, diff.z))
	var block_len := diff.length() / float(count)
	for i in range(count):
		var t := (float(i) + 0.5) / float(count)
		var p := a.lerp(b, t)
		var h := 0.78 + float((i * 7) % 3) * 0.07
		var mat := stone_a if (i % 2 == 0) else stone_b
		_add_mesh(self, _box(Vector3(0.52, h, block_len * 0.92)), mat, p + Vector3(0.0, h * 0.5, 0.0), Vector3(0.0, yaw, 0.0))


func _add_flag(pos: Vector3, flag_mat: Material, pole_mat: Material) -> void:
	_add_mesh(self, _cyl(0.06, 0.08, 2.5, 6), pole_mat, pos + Vector3(0.0, 1.25, 0.0))
	_add_mesh(self, _box(Vector3(0.78, 0.48, 0.06)), flag_mat, pos + Vector3(0.42, 2.15, 0.0))


func _add_brazier(pos: Vector3, iron_mat: Material) -> void:
	var fire_mat := mats.cel("brazier_fire", Color(0.98, 0.56, 0.14), 0.014, 0.0, 0.0, Color(1.0, 0.48, 0.10), 2.5)
	_add_mesh(self, _cyl(0.34, 0.24, 0.42, 8), iron_mat, pos + Vector3(0.0, 0.98, 0.0))
	_add_mesh(self, _cyl(0.03, 0.24, 0.54, 6), fire_mat, pos + Vector3(0.0, 1.42, 0.0), Vector3.ZERO, Vector3.ONE, false)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 1.85, 0.0)
	light.light_color = Color(1.0, 0.62, 0.25)
	light.light_energy = 1.45
	light.omni_range = 5.4
	add_child(light)
	braziers.append(light)


func _build_forest_bushes_and_details() -> void:
	var trunk := mats.cel("pine_trunk", Color(0.28, 0.20, 0.13), 0.026, 0.07, 0.28)
	var pine_a := mats.cel("pine_a", Color(0.18, 0.32, 0.18), 0.034, 0.08, 0.28)
	var pine_b := mats.cel("pine_b", Color(0.23, 0.38, 0.20), 0.034, 0.08, 0.26)
	var pine_c := mats.cel("pine_c", Color(0.16, 0.27, 0.17), 0.034, 0.08, 0.30)
	var bush_mat := mats.cel("bush", Color(0.24, 0.37, 0.18), 0.028, 0.08, 0.26)
	var rock := mats.cel("boulder", Color(0.42, 0.44, 0.41), 0.036, 0.09, 0.30)
	var flower_w := mats.cel("flower_white", Color(0.88, 0.87, 0.78), 0.0, 0.0, 0.05)
	var flower_y := mats.cel("flower_yellow", Color(0.85, 0.72, 0.24), 0.0, 0.0, 0.05)

	# Rich surrounding pine forest framing the expanded ranch and incoming roads (60+ trees).
	var tree_spots: Array[Vector3] = [
		# Northwest dense woods
		Vector3(-24.0, 0.0, -14.0), Vector3(-20.2, 0.0, -12.2), Vector3(-16.5, 0.0, -14.5),
		Vector3(-12.5, 0.0, -13.2), Vector3(-8.5, 0.0, -15.0), Vector3(-28.5, 0.0, -11.0),
		Vector3(-26.0, 0.0, -6.0), Vector3(-22.5, 0.0, -5.2), Vector3(-20.8, 0.0, -1.5),
		Vector3(-27.0, 0.0, 1.5), Vector3(-23.2, 0.0, 5.0), Vector3(-28.5, 0.0, 8.2),
		# Southwest woods framing the main entrance road
		Vector3(-26.0, 0.0, 12.2), Vector3(-31.0, 0.0, 15.2), Vector3(-20.5, 0.0, 21.5),
		Vector3(-16.0, 0.0, 19.2), Vector3(-11.2, 0.0, 18.0), Vector3(-5.8, 0.0, 19.5),
		Vector3(-1.5, 0.0, 21.2), Vector3(-26.8, 0.0, 25.5),
		# Northern valley ridge behind the stream and training grounds
		Vector3(-4.2, 0.0, -17.5), Vector3(2.8, 0.0, -14.8), Vector3(6.8, 0.0, -16.2),
		Vector3(11.5, 0.0, -14.5), Vector3(16.0, 0.0, -15.8), Vector3(19.5, 0.0, -18.5),
		Vector3(8.5, 0.0, -21.0), Vector3(-15.0, 0.0, -20.0), Vector3(2.0, 0.0, -22.0),
		# Northeast & East woods framing the country road
		Vector3(26.5, 0.0, -12.0), Vector3(29.0, 0.0, -17.0), Vector3(24.5, 0.0, -6.5),
		Vector3(27.5, 0.0, -2.5), Vector3(24.0, 0.0, 1.5), Vector3(27.2, 0.0, 6.2),
		Vector3(23.5, 0.0, 9.2), Vector3(28.5, 0.0, 12.5), Vector3(31.5, 0.0, 2.5),
		# Southeast woods framing the tournament trail
		Vector3(13.0, 0.0, 15.5), Vector3(17.5, 0.0, 19.2), Vector3(8.8, 0.0, 18.8),
		Vector3(24.5, 0.0, 22.8), Vector3(29.5, 0.0, 19.5),
	]
	var foliage_mats: Array[Material] = [pine_a, pine_b, pine_c]
	for i in range(tree_spots.size()):
		var tp: Vector3 = tree_spots[i]
		var s := 0.80 + float(i % 5) * 0.16
		var foliage: Material = foliage_mats[i % 3]
		_add_mesh(self, _cyl(0.20 * s, 0.28 * s, 1.3 * s, 7), trunk, tp + Vector3(0.0, 0.62 * s, 0.0))
		_add_mesh(self, _cyl(0.10 * s, 1.48 * s, 1.85 * s, 8), foliage, tp + Vector3(0.0, 1.92 * s, 0.0))
		_add_mesh(self, _cyl(0.07 * s, 1.18 * s, 1.65 * s, 8), foliage, tp + Vector3(0.0, 3.0 * s, 0.0))
		_add_mesh(self, _cyl(0.02, 0.82 * s, 1.40 * s, 8), foliage, tp + Vector3(0.0, 3.95 * s, 0.0))

	# Leafy bushes & weathered boulders scattered naturally around roads, fences, and meadow.
	var bush_spots: Array[Vector3] = [
		Vector3(-14.5, 0.28, -4.2), Vector3(-16.8, 0.30, 4.5), Vector3(-10.8, 0.26, 13.5),
		Vector3(-4.2, 0.26, 13.8), Vector3(3.5, 0.30, -9.8), Vector3(18.5, 0.30, -9.2),
		Vector3(21.5, 0.28, -2.0), Vector3(15.2, 0.28, 10.2), Vector3(-22.2, 0.30, 11.2),
		Vector3(22.8, 0.30, 13.8),
	]
	for bp in bush_spots:
		_add_mesh(self, _sphere(0.62, 8), bush_mat, bp, Vector3.ZERO, Vector3(1.25, 0.78, 1.1))

	var rocks: Array[Vector3] = [
		Vector3(-14.2, 0.28, 1.8), Vector3(-10.5, 0.24, 11.4),
		Vector3(4.0, 0.30, -9.5), Vector3(19.0, 0.32, -6.5),
		Vector3(12.2, 0.34, 12.8), Vector3(-24.0, 0.36, 10.5),
		Vector3(24.2, 0.32, -16.8),
	]
	for rp in rocks:
		_add_mesh(self, _sphere(0.62, 8), rock, rp, Vector3.ZERO, Vector3(1.32, 0.72, 1.0))

	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for _f in range(65):
		var fx := rng.randf_range(-20.0, 22.0)
		var fz := rng.randf_range(-10.0, 16.0)
		if absf(fx - _stream_center_x(fz)) < 2.6:
			continue
		if fx > 3.5 and fx < 17.0 and fz > -7.0 and fz < 9.0:
			continue
		var fmat := flower_w if rng.randf() > 0.35 else flower_y
		_add_mesh(self, _sphere(0.10, 5), fmat, Vector3(fx, 0.08, fz), Vector3.ZERO, Vector3.ONE, false)


func _build_world_labels() -> void:
	var labels := [
		["GRAZING MEADOW", Vector3(-8.8, 1.8, 8.8), 24],
		["REST BARN", Vector3(-8.2, 5.1, -3.4), 22],
		["TRAINING GROUNDS", Vector3(11.2, 3.2, -9.6), 28],
		["MIGHT", Vector3(6.6, 2.5, -5.8), 20],
		["AGILITY", Vector3(14.0, 2.6, -6.2), 20],
		["SPARRING RING", Vector3(11.4, 2.2, -0.6), 20],
		["WITS", Vector3(9.0, 2.5, 6.2), 20],
		["WATER COURSE", Vector3(17.0, 1.4, 4.5), 20],
	]
	for item in labels:
		var lbl := Label3D.new()
		lbl.text = str(item[0])
		lbl.position = item[1]
		lbl.font_size = int(item[2])
		lbl.pixel_size = 0.016
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = Color(0.95, 0.91, 0.80, 0.94)
		lbl.outline_modulate = Color(0.06, 0.05, 0.04, 0.96)
		lbl.outline_size = 11
		lbl.no_depth_test = true
		add_child(lbl)
