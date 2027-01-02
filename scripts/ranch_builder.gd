class_name RanchBuilder
extends Node3D
## Builds the painted ranch: ground, stream, Rest Barn, Grazing Meadow,
## Training Grounds and the surrounding woods. All shapes are original and made
## in code; positions come from ranch_layout.gd.

var mats: RanchMaterials
var stations: Dictionary = {}
var bridge_west: Vector3
var bridge_east: Vector3
var braziers: Array[OmniLight3D] = []

var _batch := MeshBatch.new()
var _rng := RandomNumberGenerator.new()
var _stream: Array[Vector3] = []
var _labels: Array[Label3D] = []

const TIMBER := Color(0.36, 0.25, 0.16)
const BOARD := Color(0.46, 0.33, 0.21)
const BOARD_PALE := Color(0.57, 0.43, 0.27)
const ROOF := Color(0.40, 0.29, 0.19)
const HAY := Color(0.87, 0.68, 0.30)
const STONE := Color(0.66, 0.64, 0.57)
const ROCK := Color(0.71, 0.69, 0.62)
const IRON := Color(0.34, 0.36, 0.39)
const SAND := Color(0.76, 0.62, 0.43)
const CHALK := Color(0.95, 0.90, 0.74)
const RED := Color(0.72, 0.22, 0.16)
const BLUE := Color(0.22, 0.40, 0.66)
const GOLD := Color(0.88, 0.66, 0.18)
const LEAF := Color(0.46, 0.55, 0.23)


func build_ranch(materials: RanchMaterials) -> void:
	mats = materials
	_rng.seed = 2027
	_build_stream_samples()
	_setup_stations()
	_build_ground()
	_build_stream()
	_build_bridge()
	_build_rest_barn()
	_build_meadow()
	_build_training_grounds()
	_build_woods()
	_build_ground_cover()
	_batch.commit(self, mats)
	_build_world_labels()


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in range(braziers.size()):
		braziers[i].light_energy = 0.9 + sin(t * 7.2 + float(i) * 1.9) * 0.18 + cos(t * 12.5 + float(i)) * 0.08
	var camera := get_viewport().get_camera_3d()
	if camera:
		for lbl in _labels:
			var depth := -(camera.global_transform.affine_inverse() * lbl.global_position).z
			lbl.pixel_size = 0.0128 * clampf(depth / RanchLayout.CAM_OFFSET.length(), 0.40, 1.3)


func is_west_of_stream(p: Vector3) -> bool:
	return p.x < stream_x(p.z)


func stream_x(z: float) -> float:
	for i in range(_stream.size() - 1):
		var a := _stream[i]
		var b := _stream[i + 1]
		if z >= a.z and z <= b.z:
			return lerpf(a.x, b.x, inverse_lerp(a.z, b.z, z))
	return _stream[0].x if z < _stream[0].z else _stream[-1].x


# ---------------------------------------------------------------- helpers

func _at(u: float, v: float, h: float = 0.0) -> Vector3:
	return RanchLayout.at(u, v, h)


func _xf(pos: Vector3, yaw: float = 0.0, pitch: float = 0.0, roll: float = 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll))), pos)


func _box(kind: String, xf: Transform3D, size: Vector3, color: Color) -> void:
	_batch.box(kind, xf, size, color)


## A square timber running from one point to another.
func _beam(a: Vector3, b: Vector3, thick: float, color: Color, kind: String = "wood") -> void:
	var z := (b - a).normalized()
	var x := Vector3.UP.cross(z)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	_batch.box(kind, Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5), Vector3(thick, thick, a.distance_to(b)), color)


func _post(p: Vector3, radius: float, height: float, color: Color, segs: int = 8, kind: String = "wood") -> void:
	_batch.cylinder(kind, _xf(p + Vector3(0, height * 0.5, 0)), radius * 0.92, radius, height, segs, color, color.lightened(0.22))


func _rock(p: Vector3, radius: Vector3, color: Color = ROCK, kind: String = "stone") -> void:
	_batch.rock(kind, _xf(p, _rng.randf_range(0.0, 360.0)), radius, color, _rng.randi(), 0.18)


func _vary(c: Color, amount: float = 0.07) -> Color:
	var d := _rng.randf_range(-amount, amount)
	return Color(c.r + d, c.g + d, c.b + d * 0.8)


func _path_distance(p: Vector2) -> float:
	var best := 100.0
	for path in RanchLayout.PATHS:
		var pts: Array = path[1]
		for i in range(pts.size() - 1):
			var a := RanchLayout.xz(pts[i][0], pts[i][1])
			var b := RanchLayout.xz(pts[i + 1][0], pts[i + 1][1])
			var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a.lerp(b, t)) - float(path[0]) * 0.5)
	return best


## True on open grass: not on a path, bare patch, pool or the stream.
func _is_grass(p: Vector3, margin: float = 0.3) -> bool:
	var in_barn := _barn_xf().affine_inverse() * p
	if absf(in_barn.x) < 4.3 and in_barn.z > -3.0 and in_barn.z < 3.4:
		return false
	if absf(p.x - stream_x(p.z)) < 1.7 + margin:
		return false
	if _path_distance(Vector2(p.x, p.z)) < margin:
		return false
	var px := RanchLayout.project(p)
	for patch in RanchLayout.DIRT_PATCHES + RanchLayout.PONDS:
		var d := Vector2((px.x - patch[0][0]) / float(patch[1]), (px.y - patch[0][1]) / float(patch[2]))
		if d.length() < 1.15:
			return false
	return true


# ---------------------------------------------------------------- land

func _build_stream_samples() -> void:
	var pts: Array[Vector3] = []
	for p in RanchLayout.STREAM_PIXELS:
		pts.append(_at(p[0], p[1]))
	for i in range(pts.size() - 1):
		var p0 := pts[maxi(0, i - 1)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(pts.size() - 1, i + 2)]
		for s in range(5):
			_stream.append(p1.cubic_interpolate(p2, p0, p3, float(s) / 5.0))
	_stream.append(pts[-1])


func _setup_stations() -> void:
	stations = {}
	for key in RanchLayout.STATION_PIXELS:
		var p: Array = RanchLayout.STATION_PIXELS[key]
		stations[key] = _at(p[0], p[1])


func _build_ground() -> void:
	var mat := mats.ground()
	var stream_pts := PackedVector2Array()
	for i in range(0, _stream.size(), 2):
		if stream_pts.size() < 64:
			stream_pts.append(Vector2(_stream[i].x, _stream[i].z))
	mat.set_shader_parameter("stream_pts", stream_pts)
	mat.set_shader_parameter("stream_count", stream_pts.size())

	var segs: Array[Vector4] = []
	var widths := PackedFloat32Array()
	for path in RanchLayout.PATHS:
		var pts: Array = path[1]
		for i in range(pts.size() - 1):
			var a := RanchLayout.xz(pts[i][0], pts[i][1])
			var b := RanchLayout.xz(pts[i + 1][0], pts[i + 1][1])
			segs.append(Vector4(a.x, a.y, b.x, b.y))
			widths.append(path[0])
	mat.set_shader_parameter("path_seg", segs)
	mat.set_shader_parameter("path_width", widths)
	mat.set_shader_parameter("path_count", segs.size())

	var patches: Array[Vector4] = []
	for patch in RanchLayout.DIRT_PATCHES:
		var u := float(patch[0][0])
		var v := float(patch[0][1])
		var c := _at(u, v)
		var rx := (_at(u + patch[1], v).x - _at(u - patch[1], v).x) * 0.5
		var rz := (_at(u, v + patch[2]).z - _at(u, v - patch[2]).z) * 0.5
		patches.append(Vector4(c.x, c.z, rx, rz))
	mat.set_shader_parameter("dirt_patch", patches)
	mat.set_shader_parameter("dirt_count", patches.size())

	var plane := PlaneMesh.new()
	plane.size = Vector2(190.0, 150.0)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_stream() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var prev: Array = []
	for i in range(_stream.size()):
		var p := _stream[i]
		var dir := (_stream[mini(_stream.size() - 1, i + 1)] - _stream[maxi(0, i - 1)]).normalized()
		var side := dir.cross(Vector3.UP).normalized() * (1.10 + sin(float(i) * 0.7) * 0.09)
		if i > 0:
			along += p.distance_to(_stream[i - 1])
		var here := [p - side + Vector3(0, 0.035, 0), p + side + Vector3(0, 0.035, 0), along]
		if not prev.is_empty():
			var quad := [
				[prev[0], Vector2(0, prev[2])], [prev[1], Vector2(1, prev[2])], [here[1], Vector2(1, here[2])],
				[prev[0], Vector2(0, prev[2])], [here[1], Vector2(1, here[2])], [here[0], Vector2(0, here[2])],
			]
			for vert in quad:
				st.set_uv(vert[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(vert[0])
		prev = here
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mats.water("stream_water", 0.55)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	# Stones along both banks.
	for i in range(2, _stream.size() - 1, 2):
		var p := _stream[i]
		if p.distance_to(_at(690, 332)) < 3.0:
			continue
		var dir := (_stream[i + 1] - _stream[i - 1]).normalized()
		var side := dir.cross(Vector3.UP).normalized() * (-1.0 if _rng.randf() < 0.5 else 1.0)
		if _rng.randf() < 0.7:
			var r := _rng.randf_range(0.14, 0.34)
			_rock(p + side * _rng.randf_range(1.12, 1.4) + Vector3(0, r * 0.3, 0), Vector3(r * 1.2, r * 0.7, r))


## A filled blob, used for the pools: a water skin over a slightly wider earth lip.
func _pool(outline: PackedVector3Array, key: String) -> void:
	var centre := Vector3.ZERO
	for p in outline:
		centre += p
	centre /= float(outline.size())
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		for vert in [[centre, 0.0], [a, 1.0], [b, 1.0]]:
			var p: Vector3 = vert[0]
			water.set_uv(Vector2(vert[1], 0.0))
			water.set_uv2(Vector2(p.x, p.z))
			water.set_normal(Vector3.UP)
			water.add_vertex(p + Vector3(0, 0.05, 0))
		var out_a := centre + (a - centre) * 1.13
		var out_b := centre + (b - centre) * 1.13
		var lip := Vector3(0, 0.035, 0)
		_batch.face("flat", [a + lip, b + lip, out_b + lip, out_a + lip], _vary(Color(0.46, 0.37, 0.24), 0.03),
			[Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.mesh = water.commit()
	mi.material_override = mats.water(key, 0.25, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_bridge() -> void:
	var v := 332.0
	var centre := _at(690, v)
	centre.x = stream_x(centre.z)
	var flow := Vector3(stream_x(centre.z + 1.0) - stream_x(centre.z - 1.0), 0, 2.0).normalized()
	var across := flow.cross(Vector3.UP).normalized()
	if across.x < 0.0:
		across = -across
	bridge_west = centre - across * 2.4
	bridge_east = centre + across * 2.4
	var yaw := rad_to_deg(atan2(-across.z, across.x))
	var base := _xf(centre, yaw)
	for i in range(11):
		var x := lerpf(-1.75, 1.75, float(i) / 10.0)
		var arch := 0.20 + cos(x * 0.8) * 0.14
		_box("wood", base * _xf(Vector3(x, arch, 0), 0, 0, -sin(x * 0.8) * 7.0), Vector3(0.32, 0.12, 2.0), _vary(BOARD_PALE))
	for z in [-1.02, 1.02]:
		for x in [-1.8, -0.6, 0.6, 1.8]:
			var h: float = 0.75 + cos(x * 0.8) * 0.12
			_box("wood", base * _xf(Vector3(x, h * 0.5 + 0.1, z)), Vector3(0.17, h, 0.17), TIMBER)
		_beam(base * Vector3(-1.9, 0.72, z), base * Vector3(0, 1.0, z), 0.11, BOARD)
		_beam(base * Vector3(0, 1.0, z), base * Vector3(1.9, 0.72, z), 0.11, BOARD)
		_beam(base * Vector3(-1.9, 0.26, z), base * Vector3(1.9, 0.26, z), 0.16, TIMBER)


# ---------------------------------------------------------------- rest barn

## Height of the barn's front gable at a distance x from its middle.
func _gable_height(x: float) -> float:
	var ax := absf(x)
	if ax > 3.0:
		return lerpf(4.70, 3.70, (ax - 3.0) / 1.1)
	return lerpf(5.40, 4.70, ax / 3.0)


func _barn_xf() -> Transform3D:
	var spot := _at(RanchLayout.BARN_PIXEL[0], RanchLayout.BARN_PIXEL[1])
	return _xf(spot, RanchLayout.BARN_YAW) * Transform3D(Basis.from_scale(Vector3.ONE * RanchLayout.BARN_SCALE), Vector3.ZERO)


func _build_rest_barn() -> void:
	var barn := _barn_xf()
	var size := RanchLayout.BARN_SCALE
	# A stall each for the first three; the others lie down in front.
	stations["barn"] = barn * Vector3(-2.75, 0.38, 1.95)
	stations["barn_left"] = stations["barn"]
	stations["barn_right"] = barn * Vector3(2.75, 0.38, 1.95)
	stations["barn_front_left"] = barn * Vector3(-3.0, 0.0, 4.5)
	stations["barn_front"] = barn * Vector3(0.0, 0.0, 4.8)
	stations["barn_front_right"] = barn * Vector3(3.0, 0.0, 4.5)
	stations["barn_middle"] = barn * Vector3(0.0, 0.38, 1.95)

	# Straw-littered floor, back wall and side walls.
	_box("straw", barn * _xf(Vector3(0, 0.03, 0.35)), Vector3(8.1, 0.06, 5.5), Color(0.55, 0.42, 0.25))
	_box("planks", barn * _xf(Vector3(0, 1.45, -2.55)), Vector3(8.2, 2.9, 0.18), Color(0.34, 0.24, 0.16))
	for side in [-1.0, 1.0]:
		var x: float = 4.08 * side
		_box("planks", barn * _xf(Vector3(x, 1.65, -0.9)), Vector3(0.18, 3.3, 3.4), BOARD.darkened(0.08))
		# Low open fence running forward from each side wall.
		for z in [1.6, 2.4, 3.1]:
			_box("stone", barn * _xf(Vector3(x, 0.55, z)), Vector3(0.24, 1.1, 0.24), Color(0.68, 0.62, 0.50))
		for y in [0.45, 0.85]:
			_box("wood", barn * _xf(Vector3(x, y, 1.9)), Vector3(0.11, 0.13, 2.5), BOARD)

	# Stall dividers.
	for x in [-1.38, 1.38]:
		for y in [0.38, 0.76]:
			_box("wood", barn * _xf(Vector3(x, y, 0.35)), Vector3(0.12, 0.15, 4.2), BOARD)
		_box("wood", barn * _xf(Vector3(x, 0.5, 2.45)), Vector3(0.22, 1.0, 0.22), TIMBER)

	# Front posts with knee braces, and the beam they carry.
	for x in [-4.05, -1.38, 1.38, 4.05]:
		_box("wood", barn * _xf(Vector3(x, 1.08, 0.75)), Vector3(0.24, 2.16, 0.24), TIMBER)
		for side in [-1.0, 1.0]:
			if absf(x + side * 0.6) < 4.1:
				_beam(barn * Vector3(x, 1.45, 0.75), barn * Vector3(x + side * 0.55, 2.04, 0.75), 0.13 * size, TIMBER)
	_box("wood", barn * _xf(Vector3(0, 2.14, 0.75)), Vector3(8.4, 0.22, 0.22), TIMBER)

	# Lean-to porch roof made of single boards running down the slope.
	var high := Vector3(0, 2.92, -0.62)
	var low := Vector3(0, 2.18, 1.05)
	var slope := (low - high).normalized()
	var tilt := rad_to_deg(atan2(-slope.y, slope.z))
	var x := -4.42
	while x < 4.42:
		var drop := _rng.randf_range(-0.06, 0.08)
		var mid := high.lerp(low, 0.5) + Vector3(x + 0.2, 0, 0) + slope * drop
		_box("mossboard", barn * _xf(mid, 0, tilt), Vector3(0.38, 0.11, high.distance_to(low)), _vary(Color(0.46, 0.35, 0.22), 0.06))
		x += 0.40
	_box("wood", barn * _xf(low + Vector3(0, -0.09, 0)), Vector3(8.9, 0.14, 0.14), TIMBER)
	# Boarded gable above the porch.
	var bx := -3.96
	while bx < 4.0:
		var top := _gable_height(bx) - 0.06
		_box("wood", barn * _xf(Vector3(bx, (2.6 + top) * 0.5, -0.72)), Vector3(0.33, top - 2.6, 0.16), _vary(Color(0.42, 0.29, 0.18), 0.05))
		bx += 0.36
	# Hay loft window.
	_box("flat", barn * _xf(Vector3(0, 3.92, -0.62)), Vector3(1.5, 0.95, 0.05), Color(0.16, 0.10, 0.06))
	_batch.rock("straw", barn * _xf(Vector3(0, 3.75, -0.56)), Vector3(0.72, 0.42, 0.28), HAY, 11, 0.28)
	for side in [-0.82, 0.82]:
		_box("wood", barn * _xf(Vector3(side, 3.92, -0.58)), Vector3(0.14, 1.1, 0.14), TIMBER)
	for y in [3.40, 4.44]:
		_box("wood", barn * _xf(Vector3(0, y, -0.58)), Vector3(1.8, 0.13, 0.15), TIMBER)
	_box("wood", barn * _xf(Vector3(0, 3.08, -0.6)), Vector3(8.2, 0.16, 0.14), TIMBER)

	# Shingled gambrel roof.
	var profile: Array[Vector2] = [Vector2(-4.65, 3.42), Vector2(-3.1, 4.88), Vector2(0, 5.62), Vector2(3.1, 4.88), Vector2(4.65, 3.42)]
	for i in range(profile.size() - 1):
		var a := profile[i]
		var b := profile[i + 1]
		var dir := Vector3(b.x - a.x, b.y - a.y, 0).normalized()
		var ridge := Vector3(0, 0, 1)
		var basis := Basis(ridge, dir.cross(ridge), dir)
		var mid := Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, -1.90)
		_batch.box("shingle", barn * Transform3D(basis, mid), Vector3(2.9, 0.17, a.distance_to(b) + 0.08), _vary(ROOF, 0.03))
		# Barge board along the front edge.
		_beam(barn * Vector3(a.x, a.y - 0.04, -0.44), barn * Vector3(b.x, b.y - 0.04, -0.44), 0.17 * size, TIMBER.darkened(0.1))
	for p in [profile[1], profile[2], profile[3]]:
		_beam(barn * Vector3(p.x, p.y + 0.10, -3.34), barn * Vector3(p.x, p.y + 0.10, -0.42), 0.15 * size, TIMBER)
	# Back gable.
	bx = -3.96
	while bx < 4.0:
		var top := _gable_height(bx) - 0.06
		_box("wood", barn * _xf(Vector3(bx, (2.85 + top) * 0.5, -2.6)), Vector3(0.34, top - 2.85, 0.14), BOARD.darkened(0.12))
		bx += 0.36

	# Straw beds, one to a stall, out in front of the porch where they show.
	for sx in [-2.75, 0.0, 2.75]:
		_batch.rock("straw", barn * _xf(Vector3(sx, 0.10, 1.75), _rng.randf_range(0, 360)), Vector3(1.08, 0.36, 0.92), HAY, _rng.randi(), 0.16)
		_batch.rock("straw", barn * _xf(Vector3(sx - 0.15, 0.30, 1.6)), Vector3(0.6, 0.3, 0.52), HAY.lightened(0.08), _rng.randi(), 0.24)
		for i in range(34):
			var spot := Vector3(sx + _rng.randf_range(-1.25, 1.25), 0.09, 1.75 + _rng.randf_range(-1.1, 1.35))
			_box("flat", barn * _xf(spot, _rng.randf_range(0, 180)), Vector3(0.34, 0.015, 0.035), _vary(HAY, 0.12))
	_batch.rock("straw", barn * _xf(Vector3(-2.9, 0.35, -0.4)), Vector3(0.8, 0.5, 0.65), HAY.darkened(0.12), 5, 0.2)
	_box("straw", barn * _xf(Vector3(3.1, 0.34, -0.9), -18), Vector3(1.05, 0.62, 0.72), HAY.darkened(0.08))

	# Lantern by the middle stall.
	_box("glow", barn * _xf(Vector3(1.38, 1.72, 0.95)), Vector3(0.18, 0.26, 0.18), Color(1.0, 0.76, 0.34))
	_box("flat", barn * _xf(Vector3(1.38, 1.90, 0.95)), Vector3(0.26, 0.08, 0.26), IRON)
	var light := OmniLight3D.new()
	light.position = barn * Vector3(0, 1.7, 0.4)
	light.light_color = Color(1.0, 0.78, 0.44)
	light.light_energy = 0.9
	light.omni_range = 5.0 * size
	add_child(light)


# ---------------------------------------------------------------- meadow

func _fence(points: Array) -> void:
	for i in range(points.size() - 1):
		var a := _at(points[i][0], points[i][1])
		var b := _at(points[i + 1][0], points[i + 1][1])
		var count := maxi(1, int(round(a.distance_to(b) / 1.25)))
		for s in range(count):
			var p := a.lerp(b, float(s) / float(count))
			var q := a.lerp(b, float(s + 1) / float(count))
			_post(p, 0.11, 0.80, _vary(TIMBER, 0.04), 6)
			for y in [0.34, 0.62]:
				_beam(p + Vector3(0, y + _rng.randf_range(-0.04, 0.04), 0), q + Vector3(0, y + _rng.randf_range(-0.04, 0.04), 0), 0.085, _vary(BOARD, 0.04))
		_post(b, 0.11, 0.80, TIMBER, 6)


func _ellipse_outline(u: float, v: float, rx: float, ry: float, count: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in range(count):
		var a := TAU * float(i) / float(count)
		var k := 1.0 + _rng.randf_range(-0.10, 0.08)
		pts.append(_at(u + cos(a) * rx * k, v + sin(a) * ry * k))
	return pts


func _lily(p: Vector3) -> void:
	_batch.cylinder("soft", _xf(p + Vector3(0, 0.075, 0), _rng.randf_range(0, 360)), 0.21, 0.21, 0.03, 7, _vary(Color(0.44, 0.58, 0.24), 0.05))


func _build_meadow() -> void:
	for i in range(2):
		var pond: Array = RanchLayout.PONDS[i]
		var u := float(pond[0][0])
		var v := float(pond[0][1])
		var ru := float(pond[1])
		var rv := float(pond[2])
		_pool(_ellipse_outline(u, v, ru, rv, 26), "pond_water")
		for l in range(5):
			var a := float(l) * 1.4 + 0.5
			_lily(_at(u + cos(a) * ru * 0.5, v + sin(a) * rv * 0.45))
		for a in [3.7, 4.1, 0.4]:
			_rock(_at(u + cos(a) * ru * 1.08, v + sin(a) * rv * 1.08) + Vector3(0, 0.1, 0), Vector3(0.34, 0.22, 0.28))

	_fence([[296, 362], [258, 366]])
	_fence([[272, 420], [300, 480], [344, 590], [420, 598], [540, 604], [700, 606], [826, 600]])
	_fence([[668, 356], [704, 392], [752, 444], [788, 500], [810, 556], [826, 600]])
	_fence([[606, 322], [640, 318], [668, 318]])

	# Little rounded orchard trees.
	for t in [[292, 440, 1.0], [327, 494, 0.95], [640, 284, 0.8], [240, 322, 0.9], [668, 508, 0.85]]:
		_round_tree(_at(t[0], t[1]), t[2])
	for r in [[350, 436, 0.40], [368, 442, 0.26], [690, 470, 0.22], [292, 560, 0.3]]:
		_rock(_at(r[0], r[1]) + Vector3(0, r[2] * 0.4, 0), Vector3(r[2] * 1.3, r[2] * 0.8, r[2]))


func _round_tree(p: Vector3, size: float) -> void:
	_post(p, 0.13 * size, 0.75 * size, TIMBER, 6)
	var green := _vary(LEAF, 0.05)
	for part in [[Vector3(0, 1.15, 0), 0.62], [Vector3(-0.36, 0.92, 0.1), 0.42], [Vector3(0.38, 0.96, -0.05), 0.44], [Vector3(0.05, 1.50, 0.05), 0.40]]:
		var r: float = part[1] * size
		_batch.rock("leaves", _xf(p + part[0] * size, _rng.randf_range(0, 360)), Vector3(r, r * 0.88, r), _vary(green, 0.03), _rng.randi(), 0.14)


# ---------------------------------------------------------------- training grounds

## A spot in one of the training yards, as a pixel offset from its middle.
func _yard(yard: String, du: float, dv: float) -> Vector3:
	var c: Array = RanchLayout.YARDS[yard]
	return _at(c[0] + du, c[1] + dv)


func _banner(p: Vector3, cloth: Color) -> void:
	_post(p, 0.08, 2.1, TIMBER, 6)
	_box("wood", _xf(p + Vector3(0.28, 1.98, 0)), Vector3(0.70, 0.08, 0.08), TIMBER)
	_box("plain", _xf(p + Vector3(0.36, 1.60, 0.02)), Vector3(0.56, 0.68, 0.05), cloth)
	_box("plain", _xf(p + Vector3(0.36, 1.26, 0.02), 0, 0, 45), Vector3(0.39, 0.39, 0.045), cloth)
	_box("flat", _xf(p + Vector3(0.36, 1.62, 0.06), 0, 0, 45), Vector3(0.18, 0.18, 0.02), cloth.lightened(0.45))
	_batch.rock("plain", _xf(p + Vector3(0, 2.16, 0)), Vector3(0.11, 0.13, 0.11), GOLD, 3, 0.05)


func _dummy(p: Vector3) -> void:
	_post(p, 0.14, 0.5, TIMBER)
	_batch.cylinder("plain", _xf(p + Vector3(0, 0.85, 0)), 0.22, 0.28, 0.80, 9, _vary(Color(0.66, 0.45, 0.22), 0.05))
	_batch.rock("plain", _xf(p + Vector3(0, 1.40, 0)), Vector3(0.21, 0.23, 0.21), Color(0.72, 0.54, 0.30), 9, 0.08)
	for y in [0.62, 1.05]:
		_batch.cylinder("plain", _xf(p + Vector3(0, y, 0)), 0.285, 0.285, 0.09, 9, Color(0.32, 0.20, 0.12))
	_box("wood", _xf(p + Vector3(0, 0.98, 0)), Vector3(0.92, 0.11, 0.11), BOARD)


func _barbell(p: Vector3, yaw: float) -> void:
	var base := _xf(p + Vector3(0, 0.40, 0), yaw)
	_batch.cylinder("plain", base * _xf(Vector3.ZERO, 0, 0, 90), 0.075, 0.075, 1.55, 7, IRON.lightened(0.2))
	for x in [-0.72, 0.72]:
		_batch.cylinder("stone", base * _xf(Vector3(x, 0, 0), 0, 0, 90), 0.40, 0.40, 0.24, 12, IRON, IRON.lightened(0.12))
		_batch.cylinder("plain", base * _xf(Vector3(x * 1.18, 0, 0), 0, 0, 90), 0.15, 0.15, 0.12, 8, IRON.lightened(0.25))


func _hoop(p: Vector3, radius: float, yaw: float) -> void:
	var centre := p + Vector3(0, radius + 0.35, 0)
	_batch.torus("wood", _xf(centre, yaw), radius, 0.10, 20, 6, Color(0.50, 0.33, 0.18))
	_batch.torus("flat", _xf(centre, yaw), radius, 0.035, 20, 5, Color(0.30, 0.19, 0.11))
	_post(p, 0.11, 0.45, TIMBER, 6)
	_box("wood", _xf(p + Vector3(0, 0.07, 0), yaw), Vector3(0.75, 0.14, 0.34), BOARD)


func _brazier(p: Vector3, flame: Color, light_color: Color) -> void:
	_batch.cylinder("stone", _xf(p + Vector3(0, 0.17, 0)), 0.24, 0.40, 0.34, 8, Color(0.45, 0.31, 0.22))
	_batch.cylinder("stone", _xf(p + Vector3(0, 0.42, 0)), 0.34, 0.24, 0.18, 8, IRON)
	_batch.cylinder("glow", _xf(p + Vector3(0, 0.86, 0), 0, 0, 3), 0.01, 0.24, 0.72, 7, flame)
	_batch.cylinder("glow", _xf(p + Vector3(0.11, 0.70, 0.05), 0, 0, -14), 0.01, 0.13, 0.44, 6, flame.lightened(0.3))
	var light := OmniLight3D.new()
	light.position = p + Vector3(0, 1.3, 0)
	light.light_color = light_color
	light.light_energy = 0.9
	light.omni_range = 3.6
	add_child(light)
	braziers.append(light)


## The pixel positions of the maze were measured on an enlarged crop of the concept.
func _maze_point(x: float, y: float) -> Vector3:
	return _yard("wits", (x - 600.0) / 3.0 * RanchLayout.MAZE_SCALE, (y - 640.0) / 3.0 * RanchLayout.MAZE_SCALE)


## Same crop, for the water course.
func _course_point(x: float, y: float) -> Vector3:
	return _yard("water", (x - 1040.0) / 3.0 * RanchLayout.COURSE_SCALE, (y - 520.0) / 3.0 * RanchLayout.COURSE_SCALE)


func _maze_wall(points: Array) -> void:
	for i in range(points.size() - 1):
		var a := _maze_point(points[i][0], points[i][1])
		var b := _maze_point(points[i + 1][0], points[i + 1][1])
		var count := maxi(1, int(round(a.distance_to(b) / 0.50)))
		var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
		for s in range(count + 1):
			var p := a.lerp(b, float(s) / float(count))
			var h := _rng.randf_range(0.40, 0.50)
			_box("stone", _xf(p + Vector3(0, h * 0.5, 0), yaw + _rng.randf_range(-6, 6)), Vector3(0.40, h, 0.43), _vary(STONE, 0.07))


func _build_training_grounds() -> void:
	# Might: a row of straw-sack dummies at the back, boulders to the west and
	# barbells to the east, with open ground in the middle.
	for d in [[-60, -18], [-24, -28], [12, -34]]:
		_dummy(_yard("might", d[0], d[1]))
	_rock(_yard("might", -66, 24) + Vector3(0, 0.55, 0), Vector3(0.98, 0.85, 0.85))
	_rock(_yard("might", -36, 38) + Vector3(0, 0.3, 0), Vector3(0.58, 0.44, 0.5))
	_barbell(_yard("might", 50, -14), -8)
	_barbell(_yard("might", 76, 12), 24)
	_banner(_yard("might", -94, 4), RED)
	_banner(_yard("might", 84, -34), RED)

	# Agility: a hoop run along the front, barrels and the climbing pole behind it,
	# weave posts nearest the camera.
	_hoop(_yard("agility", -96, 2), 0.90, 14)
	_hoop(_yard("agility", 88, 0), 0.90, -20)
	_hoop(_yard("agility", -44, 12), 0.52, 65)
	_hoop(_yard("agility", 40, 4), 0.42, 40)
	for i in range(5):
		var base := _yard("agility", -40 + i * 17, -38 + (i % 2) * 2)
		_batch.cylinder("stone", _xf(base + Vector3(0, 0.38, 0)), 0.28, 0.28, 0.76, 11, _vary(Color(0.55, 0.55, 0.50), 0.04), STONE.lightened(0.1))
		for y in [0.18, 0.58]:
			_batch.cylinder("plain", _xf(base + Vector3(0, y, 0)), 0.295, 0.295, 0.06, 11, IRON)
	_post(_yard("agility", 60, -32), 0.12, 2.4, BOARD, 8)
	for i in range(8):
		var t := float(i) / 7.0
		_post(_yard("agility", lerpf(-36, 86, t), lerpf(46, 32, t)), 0.10, 0.62, _vary(BOARD, 0.05), 7)
	for hurdle in [[[-88, 32], [-62, 41]], [[-6, -14], [16, -5]]]:
		var a := _yard("agility", hurdle[0][0], hurdle[0][1])
		var b := _yard("agility", hurdle[1][0], hurdle[1][1])
		_post(a, 0.09, 0.7, TIMBER, 6)
		_post(b, 0.09, 0.7, TIMBER, 6)
		_beam(a + Vector3(0, 0.6, 0), b + Vector3(0, 0.6, 0), 0.12, BOARD_PALE)
	_banner(_yard("agility", -118, -18), GOLD)
	_banner(_yard("agility", 118, -18), GOLD)

	# Sparring ring: swept sand, chalk star, low kerb and knob posts.
	var ring := _yard("sparring", 0, 0)
	var radius := RanchLayout.RING_RADIUS
	_batch.cylinder("flat", _xf(ring + Vector3(0, 0.03, 0)), radius, radius, 0.05, 40, SAND)
	_batch.torus("flat", _xf(ring + Vector3(0, 0.07, 0), 0, 90), radius * 0.45, 0.032, 36, 4, CHALK)
	for i in range(4):
		_box("flat", _xf(ring + Vector3(0, 0.068, 0), i * 45.0), Vector3(0.055, 0.012, radius * (0.79 if i % 2 == 0 else 0.62)), CHALK)
	for i in range(40):
		var turn := float(i) / 40.0
		# Gaps on the west, north and south sides let creatures walk in.
		if absf(turn - 0.5) < 0.06 or absf(turn - 0.75) < 0.05 or absf(turn - 0.25) < 0.05:
			continue
		var a := TAU * turn
		var p := ring + Vector3(cos(a), 0, sin(a)) * (radius + 0.16)
		_box("stone", _xf(p + Vector3(0, 0.12, 0), -rad_to_deg(a)), Vector3(0.24, 0.24, 0.41), _vary(Color(0.57, 0.50, 0.38), 0.05))
	for i in range(4):
		var a := TAU * (float(i) + 0.5) / 4.0
		var p := ring + Vector3(cos(a), 0, sin(a)) * (radius + 0.85)
		_post(p, 0.09, 0.85, TIMBER, 6)
		_rock(p + Vector3(0, 0.96, 0), Vector3(0.16, 0.16, 0.16), STONE)
	# Log on trestles, on the near side of the might yard.
	var left := _yard("might", 42, 44)
	var right := _yard("might", 72, 32)
	for end in [left, right]:
		_beam(end + Vector3(-0.28, 0, 0.1), end + Vector3(0, 0.72, 0), 0.13, TIMBER)
		_beam(end + Vector3(0.28, 0, -0.1), end + Vector3(0, 0.72, 0), 0.13, TIMBER)
	var log_dir := (right - left).normalized()
	_batch.cylinder("wood", Transform3D(Basis(log_dir.cross(Vector3.UP), log_dir, log_dir.cross(Vector3.UP).cross(log_dir)), (left + right) * 0.5 + Vector3(0, 0.80, 0)), 0.26, 0.26, left.distance_to(right) + 0.55, 10, Color(0.53, 0.36, 0.20), Color(0.80, 0.63, 0.38))

	# Wits: a little stone maze with rune stones and four flames.
	_maze_wall([[440, 578], [292, 625], [474, 774]])
	_maze_wall([[474, 776], [600, 750], [742, 718]])
	_maze_wall([[522, 556], [630, 522], [716, 506]])
	_maze_wall([[792, 552], [850, 622], [905, 684]])
	_maze_wall([[905, 690], [830, 702]])
	_maze_wall([[432, 648], [498, 628]])
	_maze_wall([[432, 648], [520, 718]])
	_maze_wall([[642, 590], [720, 568]])
	_maze_wall([[706, 578], [778, 650]])
	_maze_wall([[584, 712], [680, 678]])
	for r in [[548, 592], [700, 640], [516, 688]]:
		var p := _maze_point(r[0], r[1])
		_batch.cylinder("flat", _xf(p + Vector3(0, 0.03, 0)), 0.38, 0.38, 0.04, 14, Color(0.70, 0.67, 0.52))
		for i in range(3):
			_box("flat", _xf(p + Vector3(0, 0.06, 0), i * 60.0), Vector3(0.07, 0.012, 0.62), Color(0.97, 0.96, 0.86))
	_brazier(_maze_point(368, 632), Color(1.0, 0.86, 0.52), Color(1.0, 0.75, 0.40))
	_brazier(_maze_point(722, 528), Color(0.80, 0.90, 1.0), Color(0.65, 0.78, 1.0))
	_brazier(_maze_point(842, 664), Color(1.0, 0.66, 0.16), Color(1.0, 0.62, 0.25))
	_brazier(_maze_point(470, 742), Color(0.76, 0.86, 1.0), Color(0.65, 0.78, 1.0))
	_banner(_maze_point(280, 560), BLUE)
	_banner(_maze_point(850, 780), BLUE)
	_banner(_course_point(820, 400), BLUE)

	# Water course: an irregular pool with a line of log stumps.
	var shore := PackedVector3Array()
	for s in [[830, 492], [872, 452], [960, 446], [1040, 418], [1110, 430], [1196, 462], [1254, 538], [1212, 566], [1104, 592], [1000, 622], [900, 602], [848, 558]]:
		shore.append(_course_point(s[0], s[1]))
	_pool(shore, "course_water")
	for s in [[862, 540], [928, 545], [972, 528], [1036, 546], [1096, 532], [1134, 506], [1200, 528]]:
		var p := _course_point(s[0], s[1])
		_batch.cylinder("wood", _xf(p + Vector3(0, 0.38, 0)), 0.27, 0.30, 0.76, 11, _vary(Color(0.52, 0.46, 0.37), 0.04), Color(0.74, 0.68, 0.55))
		_batch.torus("flat", _xf(p + Vector3(0, 0.07, 0), 0, 90), 0.36, 0.028, 14, 4, Color(0.72, 0.84, 0.82))

	for t in [[806, 372, 0.85], [1176, 372, 0.9], [694, 402, 0.85], [880, 570, 0.9]]:
		_round_tree(_at(t[0], t[1]), t[2])
	for r in [[668, 168, 0.55], [1112, 118, 0.6], [1136, 250, 0.3], [1180, 320, 0.34], [660, 232, 0.4], [1170, 480, 0.5], [846, 420, 0.3], [180, 420, 0.38], [130, 480, 0.5]]:
		_rock(_at(r[0], r[1]) + Vector3(0, r[2] * 0.4, 0), Vector3(r[2] * 1.25, r[2] * 0.82, r[2]))


# ---------------------------------------------------------------- woods

func _pine_mesh() -> ArrayMesh:
	var batch := MeshBatch.new()
	batch.cylinder("pine", _xf(Vector3(0, 0.30, 0)), 0.13, 0.17, 0.60, 6, Color(0.40, 0.28, 0.17))
	var tiers := [[0.42, 1.02, 1.55], [1.02, 0.82, 2.10], [1.58, 0.62, 2.60], [2.10, 0.42, 3.05]]
	var points := 9
	for t in range(tiers.size()):
		var base: float = tiers[t][0]
		var radius: float = tiers[t][1]
		var apex := Vector3(0, tiers[t][2], 0)
		var rim: Array[Vector3] = []
		for i in range(points * 2):
			var a := TAU * float(i) / float(points * 2) + float(t) * 0.5
			var r := radius if i % 2 == 0 else radius * 0.68
			rim.append(Vector3(cos(a) * r, base + (0.0 if i % 2 == 0 else 0.20), sin(a) * r))
		for i in range(rim.size()):
			var a := rim[i]
			var b := rim[(i + 1) % rim.size()]
			var shade := Color(0.28, 0.43, 0.29).lightened(float(t) * 0.045 + (0.07 if i % 2 == 0 else 0.0))
			var out := (a + b) * 0.5
			batch.face("pine", [a, b, apex], shade, [Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2.ZERO],
				[a.normalized(), b.normalized(), Vector3.UP], Vector3(out.x, 0.5, out.z))
			batch.face("pine", [a, b, Vector3(0, base + 0.25, 0)], Color(0.17, 0.27, 0.20), [Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2.ZERO],
				[a.normalized(), b.normalized(), Vector3.DOWN], Vector3.DOWN)
	return batch.commit_mesh("pine")


func _scatter(mesh: Mesh, material: Material, transforms: Array[Transform3D], colors: Array[Color], shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## The open ranch, in concept pixels, where only hand-placed trees stand.
const CLEARING := [[190, 340], [225, 235], [320, 160], [540, 130], [610, 165], [700, 130], [820, 108], [960, 104], [1110, 104], [1190, 220], [1210, 400], [1180, 590], [1040, 650], [700, 700], [300, 660], [200, 480]]


func _build_woods() -> void:
	var spots: Array[Vector3] = []
	var sizes: Array[float] = []
	# Pines placed where the concept shows them.
	for t in [[650, 205, 0.9], [846, 128, 0.85], [1204, 262, 0.9], [1150, 132, 0.9], [640, 152, 0.8],
			[165, 352, 0.9], [150, 306, 0.9], [226, 240, 1.0], [244, 200, 1.0], [285, 172, 1.1], [356, 162, 1.0], [420, 136, 1.0],
			[455, 118, 0.9], [662, 96, 0.9], [725, 112, 0.9], [1176, 214, 1.0], [1222, 300, 1.1], [1090, 92, 1.0], [968, 84, 0.9],
			[76, 604, 1.2], [40, 520, 1.0], [1206, 436, 1.0], [1186, 560, 1.1], [240, 620, 1.1]]:
		spots.append(_at(t[0], t[1]))
		sizes.append(t[2])

	var clearing := PackedVector2Array()
	for p in CLEARING:
		clearing.append(Vector2(p[0], p[1]))
	var tries := 0
	while spots.size() < 330 and tries < 6000:
		tries += 1
		var p := Vector3(_rng.randf_range(-58.0, 58.0), 0.0, _rng.randf_range(-46.0, 34.0))
		var px := RanchLayout.project(p)
		if Geometry2D.is_point_in_polygon(px, clearing) or not _is_grass(p, 0.9):
			continue
		# Thick toward the far ridge, sparse down the sides of the clearing.
		if p.z > -17.0 and _rng.randf() < 0.55:
			continue
		var crowded := false
		for other in spots:
			if other.distance_squared_to(p) < 3.6:
				crowded = true
				break
		if crowded:
			continue
		spots.append(p)
		sizes.append(_rng.randf_range(0.75, 1.15))

	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in range(spots.size()):
		var s := sizes[i]
		transforms.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * _rng.randf_range(0.9, 1.12), s)), spots[i]))
		var k := _rng.randf_range(0.86, 1.10)
		colors.append(Color(k, k, k * _rng.randf_range(0.9, 1.05)))
	_scatter(_pine_mesh(), mats.painted("pine"), transforms, colors, true)

	# Bushes and stones among the trees.
	var placed := 0
	while placed < 90:
		var p := Vector3(_rng.randf_range(-36.0, 36.0), 0.0, _rng.randf_range(-26.0, 22.0))
		if Geometry2D.is_point_in_polygon(RanchLayout.project(p), clearing) or not _is_grass(p, 0.5):
			continue
		placed += 1
		if placed % 3 == 0:
			var r := _rng.randf_range(0.2, 0.55)
			_rock(p + Vector3(0, r * 0.35, 0), Vector3(r * 1.3, r * 0.8, r))
		else:
			var r := _rng.randf_range(0.3, 0.6)
			_batch.rock("leaves", _xf(p + Vector3(0, r * 0.4, 0), _rng.randf_range(0, 360)), Vector3(r * 1.2, r * 0.8, r), _vary(Color(0.38, 0.49, 0.23), 0.06), _rng.randi(), 0.2)


func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in [[-0.09, -0.07, 0.20], [0.0, 0.01, 0.30], [0.09, 0.08, 0.22]]:
		var x: float = blade[0]
		for v in [Vector3(x - 0.035, 0, 0), Vector3(blade[1] * 1.8, blade[2], 0.03), Vector3(x + 0.035, 0, 0)]:
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE if v.y > 0.0 else Color(0.80, 0.80, 0.80))
			st.add_vertex(v)
	return st.commit()


func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var a0 := TAU * float(i) / 6.0
		var a1 := TAU * float(i + 1) / 6.0
		for v in [Vector3(0, 0.10, 0), Vector3(cos(a1), 0.9, sin(a1)) * Vector3(0.10, 0.10, 0.10), Vector3(cos(a0), 0.9, sin(a0)) * Vector3(0.10, 0.10, 0.10)]:
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	return st.commit()


func _build_ground_cover() -> void:
	var cover := ShaderMaterial.new()
	cover.shader = load("res://shaders/ground_cover.gdshader")

	var tufts: Array[Transform3D] = []
	var tuft_colors: Array[Color] = []
	while tufts.size() < 2600:
		var p := Vector3(_rng.randf_range(-34.0, 34.0), 0.0, _rng.randf_range(-24.0, 22.0))
		if not _is_grass(p, 0.15):
			continue
		var s := _rng.randf_range(0.6, 1.25)
		tufts.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.6, 0.6)).scaled(Vector3(s, s, s)), p))
		tuft_colors.append(_vary(Color(0.49, 0.56, 0.24) if _rng.randf() < 0.7 else Color(0.66, 0.63, 0.28), 0.06))
	_scatter(_tuft_mesh(), cover, tufts, tuft_colors, false)

	# Drifts of white and gold flowers.
	var flowers: Array[Transform3D] = []
	var flower_colors: Array[Color] = []
	var drifts := [[452, 428, 0], [478, 486, 1], [392, 452, 0], [636, 500, 0], [610, 474, 1], [300, 530, 0], [668, 560, 0], [520, 566, 1],
		[1140, 274, 0], [860, 250, 0], [980, 300, 1], [1172, 346, 0], [800, 345, 0], [840, 440, 0], [1000, 415, 0], [1085, 520, 0], [960, 560, 1], [640, 260, 0], [175, 280, 0], [120, 320, 0],
		[1150, 130, 0], [1000, 470, 1], [220, 560, 0], [70, 440, 0], [420, 160, 0], [760, 130, 0]]
	for d in drifts:
		var centre := _at(d[0], d[1])
		for i in range(22):
			var p := centre + Vector3(_rng.randfn(0.0, 0.62), 0.0, _rng.randfn(0.0, 0.42))
			if not _is_grass(p, 0.05):
				continue
			var s := _rng.randf_range(0.6, 1.0)
			flowers.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), p + Vector3(0, 0.06, 0)))
			flower_colors.append(Color(0.97, 0.96, 0.87) if d[2] == 0 or _rng.randf() < 0.4 else Color(0.92, 0.66, 0.18))
	_scatter(_flower_mesh(), cover, flowers, flower_colors, false)


func _build_world_labels() -> void:
	var labels := [
		["GRAZING MEADOW", 470, 476, 1.2, 72],
		["REST BARN", 412, 222, 4.6, 60],
		["TRAINING GROUNDS", 872, 98, 3.4, 72],
		["MIGHT", 742, 172, 2.4, 44],
		["AGILITY", 990, 150, 2.2, 44],
		["SPARRING RING", 888, 272, 1.2, 44],
		["WITS", 985, 428, 1.5, 46],
		["WATER COURSE", 1085, 298, 1.3, 44],
	]
	for item in labels:
		var lbl := Label3D.new()
		lbl.text = str(item[0])
		lbl.position = _at(item[1], item[2], item[3])
		lbl.font = UiSkin.BOLD
		lbl.font_size = int(item[4])
		lbl.pixel_size = 0.0128
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = Color(0.97, 0.93, 0.80)
		lbl.outline_modulate = Color(0.14, 0.09, 0.05)
		lbl.outline_size = 14
		lbl.no_depth_test = true
		lbl.render_priority = 2
		lbl.outline_render_priority = 1
		add_child(lbl)
		_labels.append(lbl)
