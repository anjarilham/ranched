class_name CityKit
extends RanchBuilder
## The buildings and street furniture of the city, made with the ranch's own
## tools. Each one is built in a frame `f`: x right, y up, its front at z = 0
## and its body reaching away to negative z.

const PLASTER := [Color(0.88, 0.79, 0.61), Color(0.84, 0.72, 0.53), Color(0.86, 0.76, 0.60), Color(0.79, 0.72, 0.60)]
const ROOFS := [Color(0.66, 0.30, 0.20), Color(0.54, 0.37, 0.22), Color(0.31, 0.44, 0.47), Color(0.70, 0.41, 0.21), Color(0.50, 0.27, 0.21)]
const SANDSTONE := Color(0.78, 0.69, 0.53)
const CREAM := Color(0.92, 0.85, 0.69)
const DARK := Color(0.17, 0.12, 0.09)

var night := false
var camera := Camera3D.new()
## Collected while building, for the things that move or shine.
var chimneys: Array[Vector3] = []
var poles: Array = []
var lamps: Array = []
var _cloths: Array[Node3D] = []


func _shift(f: Transform3D, x: float, y: float, z: float, yaw: float = 0.0) -> Transform3D:
	return f * _xf(Vector3(x, y, z), yaw)


func _lamp_light(p: Vector3, reach: float, energy: float) -> void:
	lamps.append([p, reach, energy])


# ---------------------------------------------------------------- parts

## A hollow drum: outer wall, top and inner wall.
func _ring(kind: String, f: Transform3D, r_in: float, r_out: float, low: float, high: float, segs: int, color: Color, top: Color) -> void:
	for i in range(segs):
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var r0 := Vector3(cos(a0), 0, sin(a0))
		var r1 := Vector3(cos(a1), 0, sin(a1))
		var mid := f.basis * (r0 + r1)
		var y0 := Vector3(0, low, 0)
		var y1 := Vector3(0, high, 0)
		for wall in [[r_out, 1.0], [r_in, -1.0]]:
			var r: float = wall[0]
			var s: float = wall[1]
			_batch.face(kind, [f * (r0 * r + y0), f * (r1 * r + y0), f * (r1 * r + y1), f * (r0 * r + y1)], color,
				[Vector2(a0 * r, low), Vector2(a1 * r, low), Vector2(a1 * r, high), Vector2(a0 * r, high)],
				[f.basis * (r0 * s + Vector3.DOWN), f.basis * (r1 * s + Vector3.DOWN), f.basis * (r1 * s + Vector3.UP), f.basis * (r0 * s + Vector3.UP)], mid * s)
		_batch.face(kind, [f * (r0 * r_in + y1), f * (r1 * r_in + y1), f * (r1 * r_out + y1), f * (r0 * r_out + y1)], top,
			[Vector2(a0 * r_in, 0), Vector2(a1 * r_in, 0), Vector2(a1 * r_out, r_out - r_in), Vector2(a0 * r_out, r_out - r_in)],
			[f.basis * (Vector3.UP - r0), f.basis * (Vector3.UP - r1), f.basis * (Vector3.UP + r1), f.basis * (Vector3.UP + r0)], f.basis * Vector3.UP)


## Round pane of water, for basins.
func _basin(parent: Node3D, p: Vector3, radius: float, key: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(24):
		for k in [[0.0, i], [1.0, i], [1.0, i + 1]]:
			var v := Vector3(cos(TAU * k[1] / 24.0), 0, sin(TAU * k[1] / 24.0)) * radius * float(k[0])
			st.set_uv(Vector2(k[0], 0))
			st.set_uv2(Vector2(v.x, v.z) * 1.6)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = p
	mi.material_override = mats.water(key, 0.5, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## A pane with its frame, on a wall whose face is the frame's z = 0.
func _window(f: Transform3D, w: float = 0.30, h: float = 0.40, shutters: bool = true) -> void:
	_box("wood", f * _xf(Vector3(0, 0, 0.0)), Vector3(w + 0.12, h + 0.12, 0.08), TIMBER)
	_box("glow" if night else "flat", f * _xf(Vector3(0, 0, 0.035)), Vector3(w, h, 0.05), Color(1.0, 0.70, 0.30) if night else Color(0.30, 0.37, 0.41))
	_box("flat", f * _xf(Vector3(0, 0, 0.06)), Vector3(0.035, h, 0.03), TIMBER)
	_box("flat", f * _xf(Vector3(0, 0, 0.06)), Vector3(w, 0.035, 0.03), TIMBER)
	if shutters:
		for s in [-1.0, 1.0]:
			_box("wood", f * _xf(Vector3(s * (w * 0.5 + 0.13), 0, 0.03)), Vector3(0.15, h + 0.06, 0.06), Color(0.35, 0.44, 0.36))


func _door(f: Transform3D, w: float, h: float, color: Color = Color(0.43, 0.27, 0.16)) -> void:
	_box("wood", f * _xf(Vector3(0, h * 0.5, 0.0)), Vector3(w + 0.16, h + 0.10, 0.10), TIMBER.darkened(0.15))
	_box("planks", f * _xf(Vector3(0, h * 0.5 - 0.02, 0.05)), Vector3(w, h - 0.04, 0.06), color)
	_batch.rock("flat", f * _xf(Vector3(w * 0.32, h * 0.48, 0.1)), Vector3(0.035, 0.035, 0.035), GOLD, 2, 0.0)
	_box("stone", f * _xf(Vector3(0, 0.04, 0.16)), Vector3(w + 0.3, 0.09, 0.30), STONE)


func _arch(f: Transform3D, w: float, h: float, kind: String, color: Color) -> void:
	_box(kind, f * _xf(Vector3(0, (h - w * 0.5) * 0.5, 0)), Vector3(w, h - w * 0.5, 0.05), color)
	_batch.cylinder(kind, f * _xf(Vector3(0, h - w * 0.5, 0), 0, 90), w * 0.5, w * 0.5, 0.05, 14, color)


## Walls and gabled roof with the ridge along x; `c` is the middle of the floor.
func _gabled(c: Transform3D, length: float, depth: float, h: float, rise: float, wall: Color, roof: Color, wall_kind: String = "plain", roof_kind: String = "shingle", framed: bool = true) -> void:
	var over := 0.20
	_box(wall_kind, c * _xf(Vector3(0, h * 0.5, 0)), Vector3(length, h, depth), wall)
	_box("stone", c * _xf(Vector3(0, 0.13, 0)), Vector3(length + 0.10, 0.26, depth + 0.10), STONE.darkened(0.12))
	for s in [-1.0, 1.0]:
		var x: float = s * length * 0.5
		_batch.face(wall_kind, [c * Vector3(x, h, -depth * 0.5), c * Vector3(x, h, depth * 0.5), c * Vector3(x, h + rise, 0)], wall,
			[Vector2(-depth * 0.5, h), Vector2(depth * 0.5, h), Vector2(0, h + rise)], [c.basis * Vector3(s, 0, 0), c.basis * Vector3(s, 0, 0), c.basis * Vector3(s, 0, 0)], c.basis * Vector3(s, 0, 0))
	if framed:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_box("wood", c * _xf(Vector3(sx * length * 0.5, h * 0.5 + 0.12, sz * depth * 0.5)), Vector3(0.14, h - 0.2, 0.14), TIMBER)
			var x: float = sx * (length * 0.5 + 0.02)
			_box("wood", c * _xf(Vector3(x, h, 0)), Vector3(0.10, 0.13, depth), TIMBER)
			_box("wood", c * _xf(Vector3(x, h + rise * 0.42, 0)), Vector3(0.09, rise * 0.84, 0.10), TIMBER)
			for sz in [-1.0, 1.0]:
				_beam(c * Vector3(x, h + 0.05, sz * depth * 0.28), c * Vector3(x, h + rise * 0.48, 0), 0.08, TIMBER)
		for sz in [-1.0, 1.0]:
			_box("wood", c * _xf(Vector3(0, h - 0.10, sz * (depth * 0.5 + 0.02))), Vector3(length, 0.13, 0.09), TIMBER)
	var pitch := rise / (depth * 0.5)
	for s in [-1.0, 1.0]:
		var ridge := Vector3(0, h + rise + 0.06, 0)
		var eave := Vector3(0, h + 0.06 - over * pitch, s * (depth * 0.5 + over))
		var down := (eave - ridge).normalized()
		var basis := Basis(Vector3.RIGHT, down.cross(Vector3.RIGHT), down)
		_box(roof_kind, c * Transform3D(basis, (ridge + eave) * 0.5), Vector3(length + over * 2.0, 0.13, ridge.distance_to(eave)), roof)
		for sx in [-1.0, 1.0]:
			var x: float = sx * (length * 0.5 + over)
			_beam(c * (ridge + Vector3(x, 0, 0)), c * (eave + Vector3(x, 0, 0)), 0.15, TIMBER.darkened(0.12))
	_box("wood", c * _xf(Vector3(0, h + rise + 0.11, 0)), Vector3(length + over * 2.0 + 0.08, 0.13, 0.16), roof.darkened(0.3))


func _chimney(f: Transform3D, x: float, top: float, z: float) -> void:
	_box("stone", f * _xf(Vector3(x, top - 0.45, z)), Vector3(0.32, 0.9, 0.32), STONE.darkened(0.1))
	_box("stone", f * _xf(Vector3(x, top + 0.03, z)), Vector3(0.44, 0.11, 0.44), STONE)
	chimneys.append(f * Vector3(x, top + 0.15, z))


func _flag(p: Vector3, height: float, cloth: Color) -> void:
	_batch.cylinder("plain", _xf(p + Vector3(0, height * 0.5, 0)), 0.035, 0.045, height, 6, TIMBER)
	_batch.rock("plain", _xf(p + Vector3(0, height + 0.04, 0)), Vector3(0.07, 0.07, 0.07), GOLD, 3, 0.0)
	poles.append([p + Vector3(0, height - 0.22, 0), cloth])


## A round tower; its roof is a shingled cone.
func _tower(f: Transform3D, r: float, h: float, cone: float, wall: Color, roof: Color, flag: Color) -> void:
	_batch.cylinder("stone", f * _xf(Vector3(0, h * 0.5, 0)), r, r * 1.06, h, 16, wall)
	_batch.cylinder("stone", f * _xf(Vector3(0, 0.15, 0)), r * 1.14, r * 1.2, 0.30, 16, wall.darkened(0.15))
	_batch.cylinder("stone", f * _xf(Vector3(0, h - 0.12, 0)), r * 1.14, r * 1.05, 0.24, 16, wall.darkened(0.08))
	for i in range(9):
		var a := _rng.randf_range(0.2, PI - 0.2)
		_box("stone", f * _xf(Vector3(cos(a) * r, _rng.randf_range(0.4, h - 0.4), sin(a) * r), 90.0 - rad_to_deg(a)), Vector3(0.24, 0.13, 0.05), _vary(wall.darkened(0.08), 0.05))
	_window(f * _xf(Vector3(0, h * 0.64, r * 1.02)), 0.20, 0.42, false)
	_batch.cylinder("shingle", f * _xf(Vector3(0, h + cone * 0.5, 0)), 0.01, r * 1.42, cone, 16, roof)
	_flag(f * Vector3(0, h + cone - 0.12, 0), 0.62, flag)


func _bush(p: Vector3, r: float) -> void:
	_batch.rock("leaves", _xf(p + Vector3(0, r * 0.5, 0), _rng.randf_range(0, 360)), Vector3(r * 1.15, r * 0.85, r), _vary(Color(0.38, 0.49, 0.22), 0.05), _rng.randi(), 0.16)


func _barrel(p: Vector3) -> void:
	_batch.cylinder("wood", _xf(p + Vector3(0, 0.24, 0)), 0.17, 0.17, 0.48, 10, Color(0.52, 0.35, 0.20), Color(0.64, 0.46, 0.28))
	for y in [0.12, 0.36]:
		_batch.cylinder("plain", _xf(p + Vector3(0, y, 0)), 0.185, 0.185, 0.05, 10, IRON)


func _crate(p: Vector3, goods: Color) -> void:
	var f := _xf(p, _rng.randf_range(-25, 25))
	_box("wood", f * _xf(Vector3(0, 0.13, 0)), Vector3(0.44, 0.26, 0.34), BOARD_PALE)
	for i in range(6):
		_batch.rock("plain", f * _xf(Vector3(-0.13 + (i % 3) * 0.13, 0.28, -0.07 + (i / 3) * 0.14)), Vector3(0.08, 0.08, 0.08), _vary(goods, 0.06), i, 0.05)


# ---------------------------------------------------------------- town

func town_house(f: Transform3D, w: float, d: float, ridge: String) -> void:
	var h := _rng.randf_range(1.15, 1.5)
	var wall := _vary(PLASTER[_rng.randi() % PLASTER.size()], 0.03)
	var roof := _vary(ROOFS[_rng.randi() % ROOFS.size()], 0.03)
	var mid := _shift(f, 0, 0, -d * 0.5)
	var rise := (d if ridge == "x" else w) * _rng.randf_range(0.42, 0.50)
	if ridge == "x":
		_gabled(mid, w, d, h, rise, wall, roof)
	else:
		_gabled(mid * _xf(Vector3.ZERO, 90), d, w, h, rise, wall, roof)
		_window(f * _xf(Vector3(0, h + rise * 0.28, 0.02)), 0.24, 0.28, false)
	_door(f, 0.42, 0.86, _vary(Color(0.43, 0.27, 0.16), 0.05))
	for s in [-1.0, 1.0]:
		_window(f * _xf(Vector3(s * w * 0.31, h * 0.56, 0.02)), 0.26, 0.36)
		_window(mid * _xf(Vector3(s * w * 0.5, h * 0.56, 0), s * 90.0) * _xf(Vector3(0, 0, 0.02)), 0.28, 0.36)
	_chimney(mid, w * 0.24, h + rise + 0.28, -d * 0.16)
	# Not every hearth is lit.
	if _rng.randf() < 0.5:
		chimneys.pop_back()
	if _rng.randf() < 0.6:
		_bush(f * Vector3(-w * 0.5 - 0.1, 0, 0.22), 0.24)
	if _rng.randf() < 0.45:
		_barrel(f * Vector3(w * 0.5 - 0.1, 0, 0.26))


func lamp(p: Vector3) -> void:
	_batch.cylinder("plain", _xf(p + Vector3(0, 0.6, 0)), 0.045, 0.065, 1.2, 7, DARK.lightened(0.08))
	_batch.cylinder("stone", _xf(p + Vector3(0, 0.07, 0)), 0.11, 0.15, 0.14, 8, STONE.darkened(0.2))
	_box("glow" if night else "flat", _xf(p + Vector3(0, 1.33, 0)), Vector3(0.17, 0.24, 0.17), Color(1.0, 0.78, 0.38) if night else Color(0.84, 0.80, 0.64))
	_batch.cylinder("plain", _xf(p + Vector3(0, 1.52, 0)), 0.02, 0.18, 0.16, 6, DARK.lightened(0.08))
	_lamp_light(p + Vector3(0, 1.5, 0.3), 3.6, 2.2)


func field(c: Vector3, w: float, d: float, crop: String) -> void:
	_box("flat", _xf(c + Vector3(0, 0.02, 0)), Vector3(w, 0.06, d), Color(0.47, 0.34, 0.21))
	var rows := int(w / 0.42)
	for i in range(rows):
		var x := -w * 0.5 + (i + 0.5) * w / rows
		if crop == "wheat":
			_box("straw", _xf(c + Vector3(x, 0.22, 0)), Vector3(0.26, 0.36, d - 0.2), _vary(Color(0.83, 0.66, 0.30), 0.04))
		else:
			for k in range(int(d / 0.5)):
				_bush(c + Vector3(x, 0.02, -d * 0.5 + 0.3 + k * 0.5), 0.15)
	for s in [-1.0, 1.0]:
		for y in [0.24, 0.46]:
			_beam(c + Vector3(-w * 0.5 - 0.15, y, s * (d * 0.5 + 0.15)), c + Vector3(w * 0.5 + 0.15, y, s * (d * 0.5 + 0.15)), 0.07, BOARD)
			_beam(c + Vector3(s * (w * 0.5 + 0.15), y, -d * 0.5 - 0.15), c + Vector3(s * (w * 0.5 + 0.15), y, d * 0.5 + 0.15), 0.07, BOARD)
		for i in range(5):
			_post(c + Vector3(lerpf(-w * 0.5 - 0.15, w * 0.5 + 0.15, i / 4.0), 0, s * (d * 0.5 + 0.15)), 0.06, 0.6, TIMBER, 6)


func stall(f: Transform3D, cloth: Color, goods: Color) -> void:
	for x in [-0.72, 0.72]:
		_box("wood", f * _xf(Vector3(x, 0.60, 0.30)), Vector3(0.09, 1.20, 0.09), TIMBER)
		_box("wood", f * _xf(Vector3(x, 0.78, -0.55)), Vector3(0.09, 1.56, 0.09), TIMBER)
	_box("planks", f * _xf(Vector3(0, 0.25, 0.18)), Vector3(1.50, 0.50, 0.42), Color(0.55, 0.38, 0.23))
	_box("wood", f * _xf(Vector3(0, 0.53, 0.18)), Vector3(1.62, 0.07, 0.54), BOARD_PALE)
	for i in range(14):
		var tone := goods if i % 7 < 4 else goods.lightened(0.4)
		_batch.rock("plain", f * _xf(Vector3(-0.60 + (i % 7) * 0.20, 0.63, 0.08 + (i / 7) * 0.20)), Vector3(0.095, 0.09, 0.095), _vary(tone, 0.05), i, 0.06)
	# Striped cloth sloping to the front, with a hanging edge.
	var tilt := rad_to_deg(atan2(0.42, 1.12))
	for i in range(7):
		var x := -0.78 + i * 0.26
		var tone := cloth if i % 2 == 0 else CREAM
		_box("plain", f * _xf(Vector3(x, 1.40, -0.10), 0, tilt), Vector3(0.262, 0.05, 1.20), tone)
		_box("plain", f * _xf(Vector3(x, 1.11, 0.46)), Vector3(0.262, 0.15, 0.04), tone.darkened(0.06))
		_batch.cylinder("plain", f * _xf(Vector3(x, 1.04, 0.46), 0, 90), 0.128, 0.128, 0.035, 10, tone.darkened(0.06))
	_crate(f * Vector3(1.10, 0, 0.25), goods)
	if night:
		_box("glow", f * _xf(Vector3(0, 0.98, 0.1)), Vector3(0.12, 0.16, 0.12), Color(1.0, 0.76, 0.36))
	_lamp_light(f * Vector3(0, 1.0, 0.7), 2.8, 1.8)


func fountain(parent: Node3D, p: Vector3) -> void:
	var f := _xf(p)
	_batch.cylinder("stone", f * _xf(Vector3(0, 0.06, 0)), 1.28, 1.36, 0.12, 20, STONE.darkened(0.15))
	_ring("stone", f, 0.92, 1.14, 0.0, 0.46, 20, STONE, STONE.lightened(0.14))
	_basin(parent, p + Vector3(0, 0.36, 0), 0.95, "fountain")
	_batch.cylinder("stone", f * _xf(Vector3(0, 0.5, 0)), 0.15, 0.26, 1.0, 10, STONE)
	_batch.cylinder("stone", f * _xf(Vector3(0, 1.0, 0)), 0.56, 0.20, 0.20, 16, STONE.lightened(0.08))
	_basin(parent, p + Vector3(0, 1.115, 0), 0.48, "fountain")
	# A little stone beast, horns and all.
	_batch.rock("stone", f * _xf(Vector3(0, 1.30, 0)), Vector3(0.22, 0.24, 0.20), STONE.lightened(0.05), 4, 0.06)
	_batch.rock("stone", f * _xf(Vector3(0, 1.60, 0.04)), Vector3(0.18, 0.17, 0.17), STONE.lightened(0.05), 6, 0.06)
	for s in [-1.0, 1.0]:
		_batch.cylinder("plain", f * _xf(Vector3(s * 0.17, 1.80, 0), 0, 0, -s * 24), 0.01, 0.06, 0.28, 7, CREAM)
		_batch.rock("flat", f * _xf(Vector3(s * 0.07, 1.62, 0.20)), Vector3(0.03, 0.035, 0.02), DARK, 1, 0.0)
		for k in range(4):
			var t := k / 3.0
			_batch.rock("flat", f * _xf(Vector3(s * (0.50 + t * 0.22), 1.06 - t * t * 0.62, 0.12)), Vector3(0.05, 0.11, 0.05), Color(0.78, 0.89, 0.88), k, 0.0)
	_lamp_light(p + Vector3(0, 1.9, 0.9), 4.6, 1.3)


# ---------------------------------------------------------------- the eight places

func arena(f: Transform3D, cup_week: bool) -> Array[Transform3D]:
	var r := 4.35
	var high := 1.75
	_ring("stone", f, r - 0.42, r, 0.0, high, 44, SANDSTONE, SANDSTONE.lightened(0.16))
	for band in [[0.0, 0.20], [high * 0.5 - 0.05, high * 0.5 + 0.06], [high - 0.14, high + 0.04]]:
		_ring("stone", f, r - 0.05, r + 0.10, band[0], band[1], 44, SANDSTONE.darkened(0.10), SANDSTONE)
	var bays := 32
	for i in range(bays):
		var a := TAU * (i + 0.5) / bays
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.24:
			continue
		var out := f * _xf(Vector3(cos(a) * (r + 0.01), 0, sin(a) * (r + 0.01)), 90.0 - rad_to_deg(a))
		for y in [0.22, high * 0.5 + 0.08]:
			_arch(out * _xf(Vector3(0, y, 0)), 0.40, 0.58, "glow" if night else "flat", Color(1.0, 0.60, 0.22) if night else Color(0.27, 0.19, 0.14))
		var b := TAU * i / bays
		_box("stone", f * _xf(Vector3(cos(b) * (r + 0.03), high * 0.5, sin(b) * (r + 0.03)), 90.0 - rad_to_deg(b)), Vector3(0.15, high, 0.14), SANDSTONE.lightened(0.05))
	# Seats stepping down to the sand.
	var tiers := 5
	for i in range(tiers):
		var tone := Color(0.60, 0.29, 0.21) if i % 2 == 0 else Color(0.73, 0.60, 0.43)
		_ring("plain", f, r - 0.42 - (i + 1) * 0.36, r - 0.42 - i * 0.36, 0.0, high - 0.20 - i * 0.27, 44, tone.darkened(0.12), tone)
	for i in range(12):
		var a := TAU * (i + 0.5) / 12.0
		_beam(f * Vector3(cos(a) * (r - 0.5), high - 0.14, sin(a) * (r - 0.5)), f * Vector3(cos(a) * (r - 2.2), 0.50, sin(a) * (r - 2.2)), 0.13, SANDSTONE, "plain")
	_batch.cylinder("flat", f * _xf(Vector3(0, 0.10, 0)), 2.2, 2.2, 0.2, 36, SAND.lightened(0.08))
	_batch.torus("flat", f * _xf(Vector3(0, 0.21, 0), 0, 90), 0.95, 0.035, 32, 4, CHALK)
	_box("flat", f * _xf(Vector3(0, 0.205, 0)), Vector3(3.4, 0.02, 0.06), CHALK)
	# Gatehouse facing the square.
	var g := _shift(f, 0, 0, r + 0.42)
	_gabled(_shift(g, 0, 0, -0.55), 1.7, 1.0, 1.85, 0.62, SANDSTONE.lightened(0.05), ROOFS[0], "stone", "shingle", false)
	_arch(g * _xf(Vector3(0, 0, -0.03)), 0.95, 1.32, "flat", TIMBER)
	_arch(g * _xf(Vector3(0, 0, -0.005)), 0.76, 1.20, "glow" if night else "flat", Color(1.0, 0.64, 0.26) if night else DARK)
	for s in [-1.0, 1.0]:
		_box("plain", g * _xf(Vector3(s * 0.67, 1.10, 0.0)), Vector3(0.24, 0.80, 0.05), RED)
		_box("plain", g * _xf(Vector3(s * 0.67, 0.70, 0.0), 0, 0, 45), Vector3(0.17, 0.17, 0.045), RED)
	_batch.cylinder("plain", g * _xf(Vector3(0, 1.58, 0), 0, 90), 0.17, 0.17, 0.08, 14, GOLD)
	for i in range(10):
		var a := TAU * (i + 0.5) / 10.0 + PI * 0.5
		_flag(f * Vector3(cos(a) * (r - 0.2), high, sin(a) * (r - 0.2)), 0.95, RED if i % 2 == 0 else GOLD)
	_lamp_light(f * Vector3(0, 2.6, 0.6), 7.0, 3.4)
	_lamp_light(g * Vector3(0, 1.0, 0.9), 3.6, 2.4)
	# Where the crowd sits.
	var seats: Array[Transform3D] = []
	for i in range(520 if cup_week else 50):
		var tier := _rng.randi() % tiers
		var a := _rng.randf_range(0, TAU)
		var sr := r - 0.60 - tier * 0.36
		seats.append(f * _xf(Vector3(cos(a) * sr, high - 0.08 - tier * 0.27, sin(a) * sr)))
	return seats


func hall(f: Transform3D) -> void:
	var wall := Color(0.84, 0.74, 0.55)
	var roof := Color(0.28, 0.43, 0.44)
	_gabled(_shift(f, 0, 0, -1.35), 4.3, 2.3, 1.65, 1.10, wall, roof)
	for x in [-1.72, -1.16, 1.16]:
		_window(f * _xf(Vector3(x, 0.92, -0.17)), 0.30, 0.62, false)
	_tower(_shift(f, -2.15, 0, -2.2), 0.55, 2.9, 1.25, wall.darkened(0.05), roof, GOLD)
	_tower(_shift(f, 2.20, 0, -0.55), 0.62, 2.35, 1.45, wall.darkened(0.03), roof, RED)
	# Porch with a horned beast carved over the door.
	_gabled(_shift(f, 0, 0, -0.45) * _xf(Vector3.ZERO, 90), 0.95, 1.65, 1.45, 0.85, wall.lightened(0.05), roof.darkened(0.05))
	_door(_shift(f, 0, 0, 0.06), 0.78, 1.15, Color(0.45, 0.25, 0.15))
	var face := _shift(f, 0, 1.68, 0.22)
	_batch.rock("plain", face, Vector3(0.24, 0.23, 0.16), Color(0.64, 0.36, 0.22), 8, 0.05)
	_batch.rock("plain", face * _xf(Vector3(0, -0.10, 0.12)), Vector3(0.12, 0.09, 0.08), CREAM, 2, 0.04)
	for s in [-1.0, 1.0]:
		_batch.cylinder("plain", face * _xf(Vector3(s * 0.30, 0.20, 0), 0, 0, -s * 38), 0.01, 0.08, 0.42, 7, CREAM)
		_batch.rock("flat", face * _xf(Vector3(s * 0.09, 0.05, 0.15)), Vector3(0.035, 0.04, 0.03), DARK, 1, 0.0)
	for x in [-1.75, -1.3, 1.25]:
		_bush(f * Vector3(x, 0, 0.12), 0.27)
	_lamp_light(f * Vector3(0, 1.1, 1.1), 4.6, 2.8)


func gate(f: Transform3D) -> void:
	var wall := STONE.lightened(0.05)
	for s in [-1.0, 1.0]:
		_tower(_shift(f, s * 1.28, 0, -0.5), 0.52, 1.95, 1.05, wall, ROOFS[0], GOLD)
		_box("stone", f * _xf(Vector3(s * 0.68, 0.65, -0.5)), Vector3(0.34, 1.3, 0.7), wall)
	_box("stone", f * _xf(Vector3(0, 1.42, -0.5)), Vector3(1.9, 0.56, 0.7), wall)
	for i in range(7):
		var a := PI * i / 6.0
		_box("stone", f * _xf(Vector3(cos(a) * 0.56, 0.72 + sin(a) * 0.50, -0.14), 0, 0, rad_to_deg(a) - 90.0), Vector3(0.25, 0.20, 0.14), _vary(wall.darkened(0.1), 0.04))
	for i in range(5):
		_box("stone", f * _xf(Vector3(-0.76 + i * 0.38, 1.80, -0.5)), Vector3(0.22, 0.22, 0.7), wall.lightened(0.04))
	_batch.cylinder("plain", f * _xf(Vector3(0, 1.46, -0.12), 0, 90), 0.16, 0.16, 0.08, 12, GOLD)
	_lamp_light(f * Vector3(0, 1.1, 0.7), 3.8, 2.2)


func healer(f: Transform3D) -> void:
	_gabled(_shift(f, 0, 0, -0.9), 2.5, 1.7, 1.2, 1.0, Color(0.90, 0.84, 0.70), Color(0.80, 0.62, 0.30), "plain", "straw")
	_door(f, 0.44, 0.88, Color(0.34, 0.45, 0.30))
	for s in [-1.0, 1.0]:
		_window(f * _xf(Vector3(s * 0.78, 0.68, -0.03)), 0.30, 0.38)
	_chimney(f, 0.7, 2.42, -1.1)
	_batch.cylinder("plain", f * _xf(Vector3(0, 1.22, 0.22), 0, 90), 0.20, 0.20, 0.06, 14, CREAM)
	_batch.rock("plain", f * _xf(Vector3(0, 1.22, 0.26), 0, 0, 30), Vector3(0.07, 0.14, 0.03), Color(0.36, 0.54, 0.26), 2, 0.0)
	for i in range(3):
		var x := 1.62 + i * 0.44
		_box("wood", f * _xf(Vector3(x, 0.08, -0.5)), Vector3(0.36, 0.16, 1.2), BOARD)
		for k in range(4):
			_batch.rock("leaves", f * _xf(Vector3(x, 0.22, -0.95 + k * 0.30)), Vector3(0.14, 0.13, 0.14), [Color(0.42, 0.57, 0.25), Color(0.58, 0.46, 0.66), Color(0.80, 0.70, 0.32)][i], k, 0.2)
	_bush(f * Vector3(-1.4, 0, 0.1), 0.30)
	_lamp_light(f * Vector3(0, 1.0, 0.8), 3.2, 1.8)


func carpenter(f: Transform3D) -> void:
	_gabled(_shift(f, 0, 0, -0.95), 2.8, 1.8, 1.3, 1.0, Color(0.60, 0.43, 0.27), ROOFS[1].darkened(0.1), "planks")
	_box("glow" if night else "flat", f * _xf(Vector3(-0.35, 0.55, -0.02)), Vector3(1.35, 0.98, 0.06), Color(0.95, 0.52, 0.20) if night else DARK)
	_box("wood", f * _xf(Vector3(-0.35, 1.07, 0.02)), Vector3(1.55, 0.13, 0.12), TIMBER)
	_box("wood", f * _xf(Vector3(-0.35, 0.44, 0.18)), Vector3(1.05, 0.08, 0.34), BOARD_PALE)
	for x in [-0.80, 0.10]:
		_box("wood", f * _xf(Vector3(x, 0.20, 0.18)), Vector3(0.08, 0.40, 0.30), TIMBER)
	_window(f * _xf(Vector3(0.92, 0.72, -0.03)), 0.34, 0.38)
	_chimney(f, -0.85, 2.5, -1.15)
	for row in range(3):
		for i in range(4 - row):
			_batch.cylinder("wood", f * _xf(Vector3(1.78 + i * 0.30 + row * 0.15, 0.15 + row * 0.26, -0.35), 0, 90), 0.15, 0.15, 1.1, 10, Color(0.44, 0.30, 0.19), Color(0.80, 0.62, 0.38))
	for i in range(4):
		_box("wood", f * _xf(Vector3(-1.62 + i * 0.05, 0.62, -0.30 + i * 0.16), 0, 0, -9), Vector3(0.05, 1.3, 0.14), _vary(BOARD_PALE, 0.05))
	_lamp_light(f * Vector3(-0.3, 0.9, 0.9), 3.4, 2.0)


## The old library, with the Lab moved in: glass tanks, brass pipes and a still.
func lab(f: Transform3D) -> void:
	var wall := Color(0.70, 0.68, 0.62)
	var roof := Color(0.29, 0.33, 0.49)
	_gabled(_shift(f, 0, 0, -1.15), 3.1, 1.9, 1.75, 1.0, wall, roof, "stone", "shingle", false)
	for x in [-1.22, -0.78, 0.78, 1.22]:
		_window(f * _xf(Vector3(x, 0.95, -0.17)), 0.24, 0.86, false)
	_gabled(_shift(f, 0, 0, -0.35) * _xf(Vector3.ZERO, 90), 0.7, 1.15, 1.85, 0.62, wall.lightened(0.07), roof, "stone", "shingle", false)
	_door(f, 0.52, 0.98, Color(0.30, 0.21, 0.17))
	_batch.cylinder("plain", f * _xf(Vector3(0, 1.58, 0.0), 0, 90), 0.27, 0.27, 0.10, 16, STONE)
	_batch.cylinder("glow" if night else "flat", f * _xf(Vector3(0, 1.58, 0.03), 0, 90), 0.20, 0.20, 0.10, 16, Color(0.50, 0.95, 0.62) if night else Color(0.40, 0.72, 0.56))
	_tower(_shift(f, 1.78, 0, -1.6), 0.48, 3.5, 1.15, wall, roof, Color(0.36, 0.48, 0.68))
	var brass := Color(0.78, 0.56, 0.24)
	# Tanks along the front, each with something growing in it.
	for t in [[-1.02, 0.34, 1.05, Color(0.36, 0.86, 0.60)], [-1.78, 0.10, 1.45, Color(0.64, 0.50, 0.95)], [1.00, 0.34, 0.90, Color(0.98, 0.66, 0.30)]]:
		var at := _shift(f, t[0], 0, t[1])
		_batch.cylinder("plain", at * _xf(Vector3(0, 0.10, 0)), 0.34, 0.38, 0.20, 14, brass.darkened(0.25))
		_batch.cylinder("glow", at * _xf(Vector3(0, 0.20 + t[2] * 0.5, 0)), 0.26, 0.26, t[2], 14, t[3])
		_batch.rock("flat", at * _xf(Vector3(0.02, 0.20 + t[2] * 0.42, 0.20)), Vector3(0.11, 0.15, 0.08), t[3].darkened(0.55), 3, 0.05)
		for i in range(2):
			_batch.cylinder("plain", at * _xf(Vector3(0, 0.22 + t[2] * i, 0)), 0.285, 0.285, 0.05, 14, brass)
		_batch.cylinder("plain", at * _xf(Vector3(0, 0.30 + t[2], 0)), 0.10, 0.28, 0.18, 14, brass)
		_beam(at * Vector3(0, 0.34 + t[2], 0), at * Vector3(0, 0.62 + t[2], 0), 0.08, brass)
		_beam(at * Vector3(0, 0.60 + t[2], 0), f * Vector3(t[0], 0.60 + t[2], -0.35), 0.08, brass)
	# A copper still on the roof, steaming.
	_batch.cylinder("plain", f * _xf(Vector3(-0.95, 2.45, -1.15)), 0.30, 0.34, 0.50, 14, Color(0.76, 0.42, 0.26))
	_batch.rock("plain", f * _xf(Vector3(-0.95, 2.74, -1.15)), Vector3(0.30, 0.24, 0.30), Color(0.80, 0.46, 0.28), 2, 0.0)
	_beam(f * Vector3(-0.95, 2.9, -1.15), f * Vector3(-0.95, 3.25, -1.15), 0.10, brass)
	_beam(f * Vector3(-0.95, 3.22, -1.15), f * Vector3(-1.45, 3.05, -1.0), 0.08, brass)
	chimneys.append(f * Vector3(-0.95, 3.35, -1.15))
	_lamp_light(f * Vector3(0, 1.1, 0.9), 3.6, 2.0)


func tavern(f: Transform3D) -> void:
	var wall := Color(0.85, 0.73, 0.52)
	_box("stone", f * _xf(Vector3(0, 0.55, -0.95)), Vector3(2.6, 1.1, 1.7), STONE)
	_gabled(_shift(f, 0, 1.0, -0.92), 2.9, 1.95, 1.05, 1.0, wall, ROOFS[0])
	_door(_shift(f, 0, 0, -0.08), 0.52, 0.92)
	for s in [-1.0, 1.0]:
		_window(f * _xf(Vector3(s * 0.82, 0.62, -0.08)), 0.36, 0.38)
	for x in [-1.02, -0.34, 0.34, 1.02]:
		_window(f * _xf(Vector3(x, 1.62, 0.07)), 0.26, 0.36, false)
	_chimney(f, -0.8, 3.45, -1.15)
	_chimney(f, 0.9, 3.45, -1.15)
	# A wooden mug hangs out front.
	_beam(f * Vector3(-1.4, 1.42, 0.05), f * Vector3(-2.0, 1.42, 0.15), 0.09, TIMBER)
	_batch.cylinder("plain", f * _xf(Vector3(-1.86, 1.06, 0.14)), 0.17, 0.15, 0.38, 10, GOLD)
	_batch.rock("plain", f * _xf(Vector3(-1.86, 1.28, 0.14)), Vector3(0.20, 0.10, 0.20), CREAM, 5, 0.12)
	_batch.torus("plain", f * _xf(Vector3(-1.66, 1.06, 0.14)), 0.10, 0.03, 10, 5, GOLD)
	for p in [Vector3(1.15, 0, 0.35), Vector3(1.50, 0, 0.15), Vector3(-0.85, 0, 0.35)]:
		_barrel(f * p)
	_lamp_light(f * Vector3(0, 1.2, 1.0), 4.2, 2.8)


# ---------------------------------------------------------------- people

func townsfolk_mesh(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var coat: Color = [RED, Color(0.26, 0.40, 0.52), Color(0.42, 0.50, 0.25), Color(0.74, 0.54, 0.24), Color(0.47, 0.32, 0.46), CREAM.darkened(0.12)][rng.randi() % 6]
	var b := MeshBatch.new()
	b.cylinder("plain", _xf(Vector3(0, 0.21, 0)), 0.09, 0.16, 0.42, 8, coat)
	b.cylinder("plain", _xf(Vector3(0, 0.26, 0)), 0.135, 0.145, 0.05, 8, TIMBER)
	b.rock("plain", _xf(Vector3(0, 0.53, 0)), Vector3(0.115, 0.12, 0.115), Color(0.88, 0.68, 0.51), 3, 0.02)
	for s in [-1.0, 1.0]:
		b.cylinder("plain", _xf(Vector3(s * 0.14, 0.29, 0.02), 0, 0, s * 18), 0.035, 0.045, 0.24, 6, coat.darkened(0.12))
	if rng.randf() < 0.55:
		b.cylinder("plain", _xf(Vector3(0, 0.60, 0)), 0.19, 0.20, 0.03, 10, HAY.darkened(0.08))
		b.cylinder("plain", _xf(Vector3(0, 0.66, 0)), 0.08, 0.11, 0.11, 8, HAY.darkened(0.08))
	else:
		b.rock("plain", _xf(Vector3(0, 0.575, -0.025)), Vector3(0.125, 0.10, 0.12), Color(0.34, 0.20, 0.12).lightened(rng.randf() * 0.3), 5, 0.06)
	return b.commit_mesh("plain")


func _hang_flags() -> void:
	for pole in poles:
		var b := MeshBatch.new()
		for s in [1.0, -1.0]:
			b.face("flat", [Vector3(0, 0.17, 0), Vector3(0, -0.17, 0), Vector3(0.58, 0, 0)], pole[1], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO],
				[Vector3.UP, Vector3.DOWN, Vector3.RIGHT], Vector3(0, 0, s))
		var cloth := MeshInstance3D.new()
		cloth.mesh = b.commit_mesh("flat")
		cloth.material_override = mats.painted("flat")
		cloth.position = pole[0]
		add_child(cloth)
		_cloths.append(cloth)


func _wave_flags(clock: float) -> void:
	for i in range(_cloths.size()):
		_cloths[i].rotation.y = -0.25 + sin(clock * 2.3 + i * 1.3) * 0.32 + sin(clock * 5.1 + i) * 0.08


# ---------------------------------------------------------------- light

func _light_up() -> void:
	if not night:
		return
	for l in lamps:
		var light := OmniLight3D.new()
		light.position = l[0]
		light.light_color = Color(1.0, 0.66, 0.32)
		light.light_energy = l[2]
		light.omni_range = l[1]
		light.omni_attenuation = 0.8
		add_child(light)


func _set_mood() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.14, 0.22) if night else Color(0.45, 0.52, 0.36)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK if night else Color(0.80, 0.82, 0.84)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.12, 0.17, 0.27) if night else Color(0.62, 0.68, 0.54)
	env.fog_depth_begin = 62.0
	env.fog_depth_end = 150.0
	env.fog_depth_curve = 1.2
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0 if night else 1.15
	env.glow_intensity = 0.55 if night else 0.25
	env.glow_bloom = 0.0
	camera.environment = env

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 48.0, 0.0)
	sun.light_color = Color(0.50, 0.64, 1.0) if night else Color(1.0, 0.94, 0.82)
	sun.light_energy = 0.20 if night else 0.78
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)
	for mat in mats._cache.values():
		(mat as ShaderMaterial).set_shader_parameter("scramble", 1.0)
		(mat as ShaderMaterial).set_shader_parameter("mossy", 0.3)
	if night:
		for mat in mats._cache.values():
			(mat as ShaderMaterial).set_shader_parameter("ambient_tint", Color(0.39, 0.46, 0.65))
			(mat as ShaderMaterial).set_shader_parameter("tint", Color(0.42, 0.52, 0.78))
