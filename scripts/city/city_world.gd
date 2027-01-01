class_name CityWorld
extends CityKit
## The city in 3D: land, stream, roads, every building, the people and smoke that
## move through it, and its own camera. Knows nothing about the rules of the game.

const WALKERS := 24
const CUP_WALKERS := 40

var camera := Camera3D.new()

var _roads: Array[PackedVector2Array] = []
var _figures: Dictionary = {}
var _boxes: Dictionary = {}
var _rims: Dictionary = {}
var _rim_paint := ShaderMaterial.new()
var _picked := ""
var _walkers: Array[Dictionary] = []
var _cloths: Array[Node3D] = []
var _puffs: MultiMesh
var _clock := 0.0
var _bridge_mid := Vector3.ZERO
var _bridge_along := Vector3.RIGHT

var _pan := Vector3.ZERO
var _wanted_pan := Vector3.ZERO
var _lean := Vector3.ZERO
var _zoom := 1.0
var _wanted_zoom := 1.0
var _lean_zoom := 1.0


func build(cup_night: bool) -> void:
	night = cup_night
	mats = RanchMaterials.new()
	_rng.seed = 77
	_rim_paint.shader = preload("res://shaders/gold_rim.gdshader")
	for p in CityLayout.smooth(CityLayout.RIVER, 2.4):
		_stream.append(Vector3(p.x, 0, p.y))
	for road in CityLayout.ROADS:
		_roads.append(CityLayout.smooth(road, 3.2))

	_lay_ground()
	_build_stream()
	_lay_square()
	_raise_hill()
	_span_bridge()
	for h in CityLayout.HOUSES:
		var f := _xf(CityLayout.at(Vector2(h[0], h[1])), h[5]) * _sized(CityLayout.house_scale(h[1]))
		town_house(f, h[2], h[3], h[4])
	for l in CityLayout.LAMPS:
		lamp(CityLayout.at(Vector2(l[0], l[1])))
	for c in CityLayout.FIELDS:
		field(CityLayout.at(Vector2(c[0], c[1])), c[2], c[3], c[4])
	_plant_trees()
	_batch.commit(self, mats)

	_build_places()
	_plant_grass()
	_hang_flags()
	_light_up()
	_send_walkers(CUP_WALKERS if cup_night else WALKERS)
	_start_smoke()
	_set_mood()

	camera.fov = RanchLayout.CAM_FOV
	camera.near = 0.3
	camera.far = 200.0
	add_child(camera)
	_aim()


# ---------------------------------------------------------------- used by the screen

func place_at(mouse: Vector2) -> String:
	var from := camera.project_ray_origin(mouse)
	var along := camera.project_ray_normal(mouse)
	var best := ""
	var nearest := INF
	for id in _boxes:
		var hit: Variant = (_boxes[id] as AABB).intersects_ray(from, along)
		if hit != null and from.distance_squared_to(hit) < nearest:
			nearest = from.distance_squared_to(hit)
			best = id
	return best


func pick(id: String) -> void:
	if id == _picked:
		return
	for change in [[_picked, false], [id, true]]:
		if not _figures.has(change[0]):
			continue
		for rim in _rims[change[0]]:
			(rim as MeshInstance3D).visible = change[1]
		var tween := create_tween().set_trans(Tween.TRANS_BACK if change[1] else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(_figures[change[0]], "position:y", 0.14 if change[1] else 0.0, 0.2)
	_picked = id


## Leans the view towards a place while its menu is open. `side` is where the
## menu sits: -1 left, 1 right. An empty id goes back to the player's own view.
func focus(id: String, side: float = 0.0) -> void:
	_lean = Vector3.ZERO
	_lean_zoom = 1.0
	if id.is_empty():
		return
	var spot := CityLayout.at(CityLayout.PLACES[id]["spot"]) - Vector3(0, 0, 1.5)
	_lean_zoom = 0.66
	_lean = spot + Vector3(side * 5.0, 0, 0) - RanchLayout.CAM_TARGET - _wanted_pan


func drag(moved: Vector2) -> void:
	_wanted_pan.x = clampf(_wanted_pan.x - moved.x * 0.042 * _zoom, -15.0, 15.0)
	_wanted_pan.z = clampf(_wanted_pan.z - moved.y * 0.055 * _zoom, -11.0, 9.0)


func zoom_by(amount: float) -> void:
	_wanted_zoom = clampf(_wanted_zoom + amount, 0.45, 1.15)


func sign_spot(id: String) -> Vector2:
	return camera.unproject_position(CityLayout.at(CityLayout.PLACES[id]["sign"]))


func _aim() -> void:
	var target := RanchLayout.CAM_TARGET + _pan
	camera.position = target + RanchLayout.CAM_OFFSET * _zoom
	camera.look_at(target, Vector3.UP)


func _process(delta: float) -> void:
	_clock += delta
	var ease_in := minf(1.0, delta * 5.0)
	_pan = _pan.lerp(_wanted_pan + _lean, ease_in)
	_zoom = lerpf(_zoom, _wanted_zoom * _lean_zoom, ease_in)
	_aim()
	for w in _walkers:
		_walk(w, delta)
	for i in range(_cloths.size()):
		_cloths[i].rotation.y = -0.25 + sin(_clock * 2.3 + i * 1.3) * 0.32 + sin(_clock * 5.1 + i) * 0.08
	_drift_smoke()


# ---------------------------------------------------------------- land

func _lay_ground() -> void:
	var mat := mats.ground()
	var water := PackedVector2Array()
	for p in _stream:
		if water.size() < 64:
			water.append(Vector2(p.x, p.z))
	mat.set_shader_parameter("stream_pts", water)
	mat.set_shader_parameter("stream_count", water.size())
	var segs: Array[Vector4] = []
	var widths := PackedFloat32Array()
	for road in CityLayout.ROADS:
		var pts := CityLayout.smooth(road, 6.0)
		for i in range(pts.size() - 1):
			segs.append(Vector4(pts[i].x, pts[i].y, pts[i + 1].x, pts[i + 1].y))
			widths.append(CityLayout.ROAD_WIDTH)
	assert(segs.size() <= 48, "The ground shader draws at most 48 stretches of road")
	mat.set_shader_parameter("path_seg", segs)
	mat.set_shader_parameter("path_width", widths)
	mat.set_shader_parameter("path_count", segs.size())
	var square := CityLayout.at_xz(CityLayout.PLAZA)
	var patches: Array[Vector4] = [Vector4(square.x, square.y, CityLayout.PLAZA_RADIUS + 0.5, CityLayout.PLAZA_RADIUS + 0.5)]
	mat.set_shader_parameter("dirt_patch", patches)
	mat.set_shader_parameter("dirt_count", 1)
	var plane := PlaneMesh.new()
	plane.size = Vector2(230.0, 190.0)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Rings of cobbles around the fountain.
func _lay_square() -> void:
	var c := CityLayout.at(CityLayout.PLAZA)
	var r := CityLayout.PLAZA_RADIUS
	_batch.cylinder("stone", _xf(c + Vector3(0, 0.03, 0)), r, r + 0.05, 0.06, 48, Color(0.50, 0.41, 0.29))
	var rings := 16
	for ring in range(3, rings):
		var r0 := r * (ring + 0.06) / rings
		var r1 := r * (ring + 0.94) / rings
		var count := int(ring * 5.0)
		var turn := _rng.randf()
		for i in range(count):
			var a0 := TAU * (i + turn + 0.04) / count
			var a1 := TAU * (i + turn + 0.96) / count
			var pts: Array = []
			for corner in [[a0, r0], [a1, r0], [a1, r1], [a0, r1]]:
				pts.append(c + Vector3(cos(corner[0]) * corner[1], 0.075, sin(corner[0]) * corner[1]))
			var tone := Color(0.76, 0.67, 0.50) if ring % 4 != 0 else Color(0.63, 0.42, 0.29)
			_batch.face("flat", pts, _vary(tone, 0.05), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], Vector3.UP)


## The arena stands on a low rocky rise, with steps up from the road.
func _raise_hill() -> void:
	var c := CityLayout.at(CityLayout.ARENA)
	var r := CityLayout.HILL_RADIUS
	_batch.cylinder("stone", _xf(c + Vector3(0, 0.15, 0)), r - 0.15, r + 0.15, 0.30, 40, Color(0.58, 0.51, 0.38), Color(0.50, 0.53, 0.29))
	_batch.cylinder("flat", _xf(c + Vector3(0, 0.16, 0)), r - 0.7, r - 0.7, 0.30, 40, SAND)
	for i in range(52):
		var a := TAU * i / 52.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.20:
			continue
		var s := _rng.randf_range(0.20, 0.42)
		_rock(c + Vector3(cos(a) * r, s * 0.35, sin(a) * r), Vector3(s * 1.3, s * 0.8, s))
	for i in range(3):
		_box("stone", _xf(c + Vector3(0, 0.05 + i * 0.10, r + 0.35 - i * 0.24)), Vector3(2.6, 0.10 + i * 0.02, 0.34), SANDSTONE.lightened(0.05))


func _span_bridge() -> void:
	var a := CityLayout.at(CityLayout.BRIDGE[0])
	var b := CityLayout.at(CityLayout.BRIDGE[1])
	_bridge_mid = (a + b) * 0.5
	_bridge_mid.x = stream_x(_bridge_mid.z)
	_bridge_along = (b - a).normalized()
	var f := _xf(_bridge_mid, rad_to_deg(atan2(-_bridge_along.z, _bridge_along.x)))
	var n := 13
	for i in range(n):
		var x := lerpf(-1.95, 1.95, i / (n - 1.0))
		var y := bridge_height(x)
		var lean := rad_to_deg(atan2(bridge_height(x + 0.1) - bridge_height(x - 0.1), 0.2))
		_box("stone", f * _xf(Vector3(x, y - 0.06, 0), 0, 0, lean), Vector3(0.33, 0.14, 1.55), _vary(Color(0.72, 0.64, 0.49), 0.03))
		for s in [-1.0, 1.0]:
			_box("stone", f * _xf(Vector3(x, y + 0.13, s * 0.82), 0, 0, lean), Vector3(0.335, 0.40, 0.17), _vary(STONE, 0.03))
			if absf(x) > 1.0:
				_box("stone", f * _xf(Vector3(x, y * 0.4, s * 0.80)), Vector3(0.33, maxf(0.1, y), 0.15), STONE.darkened(0.1))
	for x in [-2.05, 2.05]:
		for z in [-0.82, 0.82]:
			_box("stone", f * _xf(Vector3(x, 0.32, z)), Vector3(0.30, 0.64, 0.30), STONE.lightened(0.05))
			_batch.rock("stone", f * _xf(Vector3(x, 0.72, z)), Vector3(0.16, 0.15, 0.16), STONE.lightened(0.1), 3, 0.05)


func _sized(by: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * by), Vector3.ZERO)


func bridge_height(x: float) -> float:
	return 0.08 + 0.50 * maxf(0.0, cos(clampf(x / 2.1, -1.0, 1.0) * PI * 0.5))


## Replaces the ranch's test: open grass in the city.
func _is_grass(p: Vector3, margin: float = 0.3) -> bool:
	if absf(p.x - stream_x(p.z)) < 1.6 + margin:
		return false
	var q := Vector2(p.x, p.z)
	if q.distance_to(CityLayout.at_xz(CityLayout.PLAZA)) < CityLayout.PLAZA_RADIUS + 0.3 + margin:
		return false
	if q.distance_to(CityLayout.at_xz(CityLayout.ARENA)) < CityLayout.HILL_RADIUS + 0.3 + margin:
		return false
	for road in _roads:
		for i in range(road.size() - 1):
			if Geometry2D.get_closest_point_to_segment(q, road[i], road[i + 1]).distance_to(q) < CityLayout.ROAD_WIDTH * 0.5 + 0.2 + margin:
				return false
	return true


func _clear_of_buildings(p: Vector3, gap: float) -> bool:
	for h in CityLayout.HOUSES:
		var k := CityLayout.house_scale(h[1])
		var c := CityLayout.at(Vector2(h[0], h[1])) - Vector3(0, 0, h[3] * k * 0.5)
		if absf(p.x - c.x) < h[2] * k * 0.5 + gap and absf(p.z - c.z) < h[3] * k * 0.5 + gap:
			return false
	for id in CityLayout.PLACES:
		var size: Vector3 = CityLayout.PLACES[id]["box"]
		var c := CityLayout.at(CityLayout.PLACES[id]["spot"]) - Vector3(0, 0, size.z * 0.5)
		if absf(p.x - c.x) < size.x * 0.5 + gap and absf(p.z - c.z) < size.z * 0.5 + gap:
			return false
		# Keep the name boards clear.
		var board := CityLayout.at(CityLayout.PLACES[id]["sign"])
		if absf(p.x - board.x) < 1.7 and p.z > board.z - 0.6 and p.z < board.z + 1.9:
			return false
	for c in CityLayout.FIELDS:
		var mid := CityLayout.at(Vector2(c[0], c[1]))
		if absf(p.x - mid.x) < c[2] * 0.5 + gap and absf(p.z - mid.z) < c[3] * 0.5 + gap:
			return false
	return true


func _plant_trees() -> void:
	var spots: Array[Vector3] = []
	var pines: Array[Transform3D] = []
	var tones: Array[Color] = []
	var round_count := 0
	for i in range(2600):
		var p := Vector3(_rng.randf_range(-62, 62), 0, _rng.randf_range(-58, 27))
		var seen := RanchLayout.project(p) / RanchLayout.VIEW
		var inside := seen.x > 0.0 and seen.x < 1.0 and seen.y > 0.02 and seen.y < 1.04
		if (inside and _rng.randf() < 0.72) or not _is_grass(p, 0.55) or not _clear_of_buildings(p, 0.65):
			continue
		var gap := 1.7 if inside else 1.9
		var free := true
		for q in spots:
			if q.distance_squared_to(p) < gap * gap:
				free = false
				break
		if not free:
			continue
		spots.append(p)
		if round_count < 90 and (inside and _rng.randf() < 0.75 or p.z > -25.0 and _rng.randf() < 0.25):
			round_count += 1
			_round_tree(p, _rng.randf_range(0.80, 1.12))
		else:
			var s := _rng.randf_range(0.55, 0.80) if inside else _rng.randf_range(0.75, 1.15)
			pines.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3(s, s, s)), p))
			var k := _rng.randf_range(0.88, 1.10)
			tones.append(Color(k, k, k))
	_scatter(_pine_mesh(), mats.painted("pine"), pines, tones, true)


func _plant_grass() -> void:
	var cover := ShaderMaterial.new()
	cover.shader = preload("res://shaders/ground_cover.gdshader")
	mats._cache["city_cover"] = cover
	var tufts: Array[Transform3D] = []
	var greens: Array[Color] = []
	var flowers: Array[Transform3D] = []
	var petals: Array[Color] = []
	for i in range(2600):
		var p := Vector3(_rng.randf_range(-32, 32), 0, _rng.randf_range(-24, 17))
		if not _is_grass(p, 0.05) or not _clear_of_buildings(p, 0.1):
			continue
		if i % 13 == 0:
			var petal: Color = [Color(0.97, 0.96, 0.87), Color(0.92, 0.66, 0.18), Color(0.80, 0.42, 0.34)][_rng.randi() % 3]
			for k in range(9):
				var s := _rng.randf_range(0.6, 1.0)
				flowers.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), p + Vector3(_rng.randfn(0, 0.34), 0.06, _rng.randfn(0, 0.26))))
				petals.append(petal)
			continue
		var s := _rng.randf_range(0.6, 1.2)
		tufts.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.6, 0.6)).scaled(Vector3(s, s, s)), p))
		greens.append(_vary(Color(0.49, 0.56, 0.24) if _rng.randf() < 0.7 else Color(0.66, 0.63, 0.28), 0.06))
	_scatter(_tuft_mesh(), cover, tufts, greens, false)
	_scatter(_flower_mesh(), cover, flowers, petals, false)


# ---------------------------------------------------------------- places

func _build_places() -> void:
	for id in CityLayout.PLACES:
		var info: Dictionary = CityLayout.PLACES[id]
		var spot := CityLayout.at(info["spot"])
		var size: Vector3 = info["box"]
		var by := _sized(info["scale"])
		var figure := Node3D.new()
		add_child(figure)
		_figures[id] = figure
		_batch = MeshBatch.new()
		match id:
			"market":
				var c := CityLayout.at(CityLayout.PLAZA)
				spot = c + Vector3(0, 0, size.z * 0.5)
				fountain(figure, c + Vector3(0, 0.06, 0))
				for s in [[-2.6, -0.9, 16, RED, Color(0.76, 0.26, 0.17)], [2.5, -1.1, -16, Color(0.24, 0.42, 0.50), Color(0.85, 0.62, 0.22)],
						[-2.1, 1.9, 10, Color(0.82, 0.55, 0.17), Color(0.47, 0.20, 0.38)], [1.9, 2.0, -10, Color(0.38, 0.50, 0.24), Color(0.72, 0.42, 0.30)],
						[-0.3, -2.7, 0, Color(0.50, 0.30, 0.46), Color(0.58, 0.66, 0.30)]]:
					stall(_xf(c + Vector3(s[0] * 1.3, 0.07, s[1] * 1.3), s[2]) * by, s[3], s[4])
			"arena":
				var c := CityLayout.at(CityLayout.ARENA)
				spot = c + Vector3(0, 0, size.z * 0.5)
				_seat_crowd(figure, arena(_xf(c + Vector3(0, 0.30, 0)) * by, night))
			_:
				call("gate" if id == "road" else id, _xf(spot) * by)
		_boxes[id] = AABB(spot - Vector3(size.x * 0.5, 0, size.z), size)
		_batch.commit(figure, mats)
		var rims: Array[MeshInstance3D] = []
		for child in figure.get_children():
			if child is MeshInstance3D and (child as MeshInstance3D).material_override is ShaderMaterial and child.material_override.next_pass != null:
				var rim := MeshInstance3D.new()
				rim.mesh = (child as MeshInstance3D).mesh
				rim.material_override = _rim_paint
				rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				rim.visible = false
				rims.append(rim)
		for rim in rims:
			figure.add_child(rim)
		_rims[id] = rims


func _seat_crowd(parent: Node3D, seats: Array[Transform3D]) -> void:
	var b := MeshBatch.new()
	b.rock("flat", _xf(Vector3(0, 0.02, 0)), Vector3(0.085, 0.13, 0.085), Color.WHITE, 2, 0.04)
	var coats: Array[Color] = []
	for i in range(seats.size()):
		coats.append(_vary([RED, CREAM, GOLD, Color(0.28, 0.42, 0.56), Color(0.42, 0.52, 0.26)][_rng.randi() % 5], 0.06))
	_scatter(b.commit_mesh("flat"), mats.painted("flat"), seats, coats, false)
	var crowd := get_child(get_child_count() - 1)
	crowd.reparent(parent)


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


# ---------------------------------------------------------------- life

func _send_walkers(count: int) -> void:
	for i in range(count):
		var node := MeshInstance3D.new()
		node.mesh = townsfolk_mesh(i)
		node.material_override = mats.painted("plain")
		add_child(node)
		# Every other one keeps to the streets around the square.
		var road := _roads[[0, 1, 2, 3, 4, 5, 1, 2][i % 8]]
		var w := {"node": node, "road": road, "at": _rng.randf_range(0, road.size() - 1.01), "side": _rng.randf_range(-0.36, 0.36),
			"pace": _rng.randf_range(0.10, 0.19) * (1.0 if _rng.randf() < 0.5 else -1.0), "beat": _rng.randf() * TAU}
		_walkers.append(w)
		_walk(w, 0.0)


func _walk(w: Dictionary, delta: float) -> void:
	var road: PackedVector2Array = w["road"]
	w["at"] = float(w["at"]) + float(w["pace"]) * delta
	if w["at"] <= 0.0 or w["at"] >= road.size() - 1.001:
		w["pace"] = -float(w["pace"])
		w["at"] = clampf(w["at"], 0.0, road.size() - 1.001)
	var i := int(w["at"])
	var q := road[i].lerp(road[i + 1], float(w["at"]) - i)
	var ahead := (road[i + 1] - road[i]).normalized() * signf(w["pace"])
	q += ahead.orthogonal() * float(w["side"])
	# Around the fountain, not through it.
	var square := CityLayout.at_xz(CityLayout.PLAZA)
	if q.distance_to(square) < 1.55:
		q = square + (q - square).normalized() * 1.55
	var p := Vector3(q.x, 0.0, q.y)
	if q.distance_to(square) < CityLayout.PLAZA_RADIUS:
		p.y = 0.07
	var along := (p - _bridge_mid).dot(_bridge_along)
	if absf(along) < 2.1 and p.distance_to(_bridge_mid) < 2.4:
		p.y = bridge_height(along)
	p.y += absf(sin(_clock * 6.0 + float(w["beat"]))) * 0.045
	var node: MeshInstance3D = w["node"]
	node.position = p
	node.rotation = Vector3(0, atan2(ahead.x, ahead.y), sin(_clock * 6.0 + float(w["beat"])) * 0.06)


func _start_smoke() -> void:
	var b := MeshBatch.new()
	b.rock("flat", Transform3D.IDENTITY, Vector3.ONE, Color.WHITE, 9, 0.10)
	var none: Array[Transform3D] = []
	var tones: Array[Color] = []
	for i in range(chimneys.size() * 3):
		none.append(Transform3D.IDENTITY)
		tones.append(Color(0.88, 0.87, 0.82))
	_scatter(b.commit_mesh("flat"), mats.painted("flat"), none, tones, false)
	var node := get_child(get_child_count() - 1) as MultiMeshInstance3D
	_puffs = node.multimesh
	node.custom_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 20, 120))


## Round puffs that swell as they leave the chimney and shrink away.
func _drift_smoke() -> void:
	for i in range(_puffs.instance_count):
		var t := fposmod(_clock * 0.10 + (i % 3) / 3.0 + (i / 3) * 0.37, 1.0)
		var size := 0.02 + 0.21 * sin(pow(t, 0.75) * PI)
		var p := chimneys[i / 3] + Vector3(t * 0.9 + sin(t * 5.0 + i) * 0.06, t * 1.25, 0)
		_puffs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size, size * 0.85, size)), p))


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
