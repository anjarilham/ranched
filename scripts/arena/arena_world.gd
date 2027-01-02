class_name ArenaWorld
extends CityKit
## The inside of the Cup Arena: sand, boards, full stands, banners and torches,
## and the dust, sparks and confetti of a fight.

const RING := 10.0
const TIERS := 7
const TIER_DEEP := 0.95
const TIER_RISE := 0.66
const WALL := 1.45

var excitement := 0.15

var _clock := 0.0
var _crowd: Array[Node3D] = []
var _flames: Array[OmniLight3D] = []
var _bits: Array[Dictionary] = []
## Tall things at the fence, by the angle they stand at. They step out of the
## picture when the camera looks over them.
var _tall: Dictionary = {}


func build(at_night: bool) -> void:
	night = at_night
	mats = RanchMaterials.new()
	_rng.seed = 404
	_lay_sand()
	_raise_stands()
	_light_torches()
	_batch.commit(self, mats)
	_build_gate(0.0)
	_build_gate(PI)
	_build_royal_box()
	_fill_stands()
	_grow_surroundings()
	_hang_flags()
	# Made now so that the evening mood reaches them too.
	for kind in ["flat", "glow", "plain"]:
		mats.painted(kind)
	_puff_mat = mats.cel("dust", Color(0.88, 0.76, 0.55), 0.0, 0.0)
	_puff.radius = 1.0
	_puff.height = 1.7
	_puff.radial_segments = 14
	_puff.rings = 7
	camera.near = 0.15
	camera.far = 260.0
	add_child(camera)


## Call once the fighters are in, so the light falls on them as well.
func finish() -> void:
	_set_mood()
	camera.environment.fog_depth_begin = 85.0
	if night:
		_hang_stars()
		# Floodlit: the ring and the fighters stand out from the dark stands.
		for node in get_children():
			if node is DirectionalLight3D:
				node.light_color = Color(1.0, 0.82, 0.60)
				node.light_energy = 0.46
		for key in mats._cache:
			for who in ["rival_", "dust"]:
				if str(key).begins_with(who):
					mats._cache[key].set_shader_parameter("ambient_tint", Color(0.66, 0.62, 0.68))
		for l in [[Vector3(0, 7.0, 3.0), 17.0, 4.6, Color(1.0, 0.80, 0.55)], [Vector3(-5, 4.5, 5), 12.0, 2.4, Color(1.0, 0.72, 0.42)], [Vector3(5, 4.5, 5), 12.0, 2.4, Color(1.0, 0.72, 0.42)]]:
			var light := OmniLight3D.new()
			light.position = l[0]
			light.omni_range = l[1]
			light.light_energy = l[2]
			light.light_color = l[3]
			add_child(light)


func _process(delta: float) -> void:
	_clock += delta
	excitement = lerpf(excitement, 0.15, delta * 0.55)
	for i in range(_crowd.size()):
		var beat := _clock * (3.2 + excitement * 7.0) + i * 1.7
		_crowd[i].position.y = absf(sin(beat)) * (0.02 + excitement * 0.30)
	for i in range(_flames.size()):
		_flames[i].light_energy = (2.6 if night else 0.6) + sin(_clock * 8.0 + i * 2.1) * 0.25
	_wave_flags(_clock)
	var eye := camera.position
	var behind := Vector2(eye.x, eye.z).length() > RING - 1.2 and eye.y < 20.0
	for a in _tall:
		_tall[a].visible = not (behind and absf(angle_difference(atan2(eye.z, eye.x), a)) < 0.75)


# ---------------------------------------------------------------- the building

func _round(a: float, r: float, y: float = 0.0) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


## A frame on the ring wall at angle a, looking in towards the sand.
func _inward(a: float, r: float, y: float = 0.0) -> Transform3D:
	return _xf(_round(a, r, y), -90.0 - rad_to_deg(a))


func _lay_sand() -> void:
	_batch.cylinder("stone", _xf(Vector3(0, -0.1, 0)), RING + 0.2, RING + 0.2, 0.2, 64, SAND, Color(0.80, 0.66, 0.44))
	# Raked rings, scuffs and the chalk circle.
	for r in [6.9, 7.6, 8.3, 9.0]:
		_batch.torus("flat", _xf(Vector3(0, 0.002, 0), 0, 90), r, 0.022, 64, 3, Color(0.70, 0.56, 0.36))
	_batch.torus("flat", _xf(Vector3(0, 0.0, 0), 0, 90), 5.2, 0.055, 64, 4, CHALK)
	_batch.torus("flat", _xf(Vector3(0, 0.0, 0), 0, 90), 1.1, 0.04, 32, 4, CHALK)
	_box("flat", _xf(Vector3.ZERO), Vector3(0.09, 0.03, 10.2), CHALK)
	for i in range(70):
		var p := _round(_rng.randf() * TAU, sqrt(_rng.randf()) * 9.4)
		_box("flat", _xf(p, _rng.randf_range(0, 180)), Vector3(_rng.randf_range(0.2, 0.7), 0.012, 0.05), _vary(Color(0.69, 0.55, 0.35), 0.03))
	for i in range(46):
		var p := _round(_rng.randf() * TAU, _rng.randf_range(7.5, 9.8))
		_rock(p, Vector3.ONE * _rng.randf_range(0.04, 0.10), Color(0.66, 0.55, 0.40), "flat")


func _raise_stands() -> void:
	var f := Transform3D.IDENTITY
	_ring("stone", f, RING, RING + 0.5, 0.0, WALL, 64, SANDSTONE.darkened(0.06), SANDSTONE.lightened(0.10))
	# Timber boards around the sand, with banners between the posts.
	for i in range(40):
		var a := TAU * i / 40.0
		if _near_gate(a, 0.19):
			continue
		_box("wood", _inward(a, RING - 0.06, 0.70), Vector3(0.20, 1.44, 0.16), TIMBER)
		var b := a + TAU / 80.0
		if not _near_gate(b, 0.19):
			for y in [0.34, 0.80, 1.20]:
				_box("wood", _inward(b, RING - 0.04, y), Vector3(1.50, 0.34, 0.07), _vary(BOARD, 0.04))
			if i % 2 == 0:
				var cloth: Color = [RED, GOLD, BLUE.darkened(0.1)][(i / 2) % 3]
				_box("plain", _inward(b, RING - 0.12, 0.86), Vector3(0.62, 0.86, 0.04), cloth)
				_box("plain", _inward(b, RING - 0.12, 0.43) * _xf(Vector3.ZERO, 0, 0, 45), Vector3(0.44, 0.44, 0.035), cloth)
				_box("flat", _inward(b, RING - 0.15, 0.92) * _xf(Vector3.ZERO, 0, 0, 45), Vector3(0.24, 0.24, 0.03), cloth.lightened(0.5))
	for i in range(TIERS):
		var tone := Color(0.58, 0.28, 0.20) if i % 2 == 0 else Color(0.70, 0.58, 0.42)
		var r := RING + 0.5 + i * TIER_DEEP
		_ring("plain", f, r, r + TIER_DEEP, 0.0, WALL + i * TIER_RISE - 0.15, 64, tone.darkened(0.20), tone)
	# Stairways.
	for i in range(8):
		var a := TAU * (i + 0.5) / 8.0
		for k in range(TIERS * 2):
			_box("stone", _inward(a, RING + 0.72 + k * TIER_DEEP * 0.5, WALL - 0.08 + k * TIER_RISE * 0.5), Vector3(0.95, 0.30, 0.50), SANDSTONE)
	# An arcade around the top, roofed and hung with lights.
	var back := RING + 0.5 + TIERS * TIER_DEEP
	var top := WALL + TIERS * TIER_RISE - 0.15
	_ring("stone", f, back, back + 2.2, 0.0, top, 64, SANDSTONE.darkened(0.08), SANDSTONE)
	_ring("stone", f, back + 1.8, back + 2.3, top, top + 2.7, 64, SANDSTONE.darkened(0.22), SANDSTONE)
	_ring("stone", f, back + 0.1, back + 0.6, top + 2.25, top + 2.7, 64, SANDSTONE, SANDSTONE.lightened(0.1))
	for i in range(36):
		var a := TAU * i / 36.0
		_batch.cylinder("stone", _xf(_round(a, back + 0.35, top + 1.12)), 0.19, 0.22, 2.25, 10, SANDSTONE.lightened(0.06))
		_box("stone", _inward(a, back + 0.35, top + 2.16), Vector3(0.62, 0.20, 0.56), SANDSTONE.lightened(0.1))
		var b := a + TAU / 72.0
		_arch(_inward(b, back + 1.76, top + 0.25), 0.95, 1.55, "glow" if night else "flat", Color(1.0, 0.56, 0.20) if night else DARK.lightened(0.05))
		_box("shingle", _inward(b, back + 1.15, top + 3.02) * _xf(Vector3.ZERO, 0, 16), Vector3(3.42, 0.14, 2.9), _vary(ROOFS[0], 0.02))
		if i % 3 == 0:
			_flag(_round(a, back + 2.0, top + 3.1), 1.7, [RED, GOLD, CREAM][(i / 3) % 3])


func _near_gate(a: float, width: float) -> bool:
	return absf(wrapf(a, -PI, PI)) < width or absf(wrapf(a - PI, -PI, PI)) < width


## Puts what was just built in a node of its own, so that it can be hidden.
func _stand_alone(a: float) -> void:
	var node := Node3D.new()
	add_child(node)
	_batch.commit(node, mats)
	_batch = MeshBatch.new()
	_tall[a] = node


## The fighters walk in from the left and the right.
func _build_gate(a: float) -> void:
	_batch = MeshBatch.new()
	var g := _inward(a, RING - 0.1)
	_box("stone", g * _xf(Vector3(0, 1.45, -0.6)), Vector3(3.5, 2.9, 1.3), SANDSTONE)
	_arch(g * _xf(Vector3(0, 0, 0.06)), 2.45, 2.5, "flat", TIMBER)
	_arch(g * _xf(Vector3(0, 0, 0.09)), 2.10, 2.3, "flat", DARK.darkened(0.3))
	for i in range(9):
		var b := PI * i / 8.0
		_box("stone", g * _xf(Vector3(cos(b) * 1.34, 1.22 + sin(b) * 1.34, 0.12), 0, 0, rad_to_deg(b) - 90.0), Vector3(0.44, 0.30, 0.16), _vary(SANDSTONE.lightened(0.08), 0.03))
	for s in [-1.0, 1.0]:
		_box("stone", g * _xf(Vector3(s * 1.75, 1.6, -0.45)), Vector3(0.55, 3.2, 1.2), SANDSTONE.lightened(0.05))
	_box("stone", g * _xf(Vector3(0, 3.0, -0.5)), Vector3(4.2, 0.26, 1.5), SANDSTONE.lightened(0.10))
	_batch.cylinder("plain", g * _xf(Vector3(0, 2.78, 0.20), 0, 90), 0.24, 0.24, 0.12, 14, GOLD)
	_stand_alone(a)


## A canopied box at the back of the ring, where the cup waits.
func _build_royal_box() -> void:
	var f := _inward(-PI * 0.5, RING + 0.5)
	_box("planks", f * _xf(Vector3(0, 1.10, -0.9)), Vector3(4.6, 2.2, 2.4), BOARD)
	_box("wood", f * _xf(Vector3(0, 2.25, -0.9)), Vector3(4.9, 0.16, 2.6), BOARD_PALE)
	_box("plain", f * _xf(Vector3(0, 1.55, 0.34)), Vector3(4.4, 0.9, 0.06), RED)
	for i in range(7):
		_box("plain", f * _xf(Vector3(-1.9 + i * 0.633, 1.10, 0.35), 0, 0, 45), Vector3(0.42, 0.42, 0.05), RED if i % 2 == 0 else GOLD)
	for x in [-2.2, 2.2]:
		for z in [0.15, -1.95]:
			_batch.cylinder("plain", f * _xf(Vector3(x, 3.4, z)), 0.07, 0.07, 2.3, 8, GOLD)
	for i in range(9):
		_box("plain", f * _xf(Vector3(-2.24 + i * 0.56, 4.62, -0.9), 0, 9), Vector3(0.565, 0.08, 2.8), RED if i % 2 == 0 else CREAM)
		_batch.cylinder("plain", f * _xf(Vector3(-2.24 + i * 0.56, 4.34, 0.49), 0, 90), 0.27, 0.27, 0.05, 10, RED if i % 2 == 0 else CREAM)
	# The cup on its stand.
	_batch.cylinder("stone", f * _xf(Vector3(0, 2.62, -0.2)), 0.30, 0.36, 0.60, 12, STONE)
	_batch.cylinder("plain", f * _xf(Vector3(0, 2.98, -0.2)), 0.07, 0.20, 0.16, 10, GOLD)
	_batch.cylinder("plain", f * _xf(Vector3(0, 3.26, -0.2)), 0.30, 0.10, 0.42, 12, GOLD)
	for s in [-1.0, 1.0]:
		_batch.torus("plain", f * _xf(Vector3(s * 0.31, 3.30, -0.2)), 0.13, 0.03, 12, 5, GOLD)
	_stand_alone(-PI * 0.5)


func _light_torches() -> void:
	for i in range(8):
		var a := TAU * (i + 0.5) / 8.0
		var p := _round(a, RING + 0.25, WALL)
		_batch.cylinder("plain", _xf(p + Vector3(0, 0.55, 0)), 0.07, 0.10, 1.1, 8, IRON)
		_batch.cylinder("stone", _xf(p + Vector3(0, 1.18, 0)), 0.30, 0.17, 0.26, 10, IRON)
		_batch.cylinder("glow", _xf(p + Vector3(0, 1.66, 0), 0, 0, 4), 0.01, 0.24, 0.80, 8, Color(1.0, 0.52, 0.14))
		_batch.cylinder("glow", _xf(p + Vector3(0.06, 1.52, 0.05), 0, 0, -12), 0.01, 0.14, 0.52, 7, Color(1.0, 0.82, 0.40))
		var light := OmniLight3D.new()
		light.position = _round(a, RING - 0.6, WALL + 1.6)
		light.light_color = Color(1.0, 0.62, 0.28)
		light.omni_range = 6.5
		add_child(light)
		_flames.append(light)


## Spectators, in six groups that bounce out of step.
func _fill_stands() -> void:
	var body := MeshBatch.new()
	body.cylinder("flat", _xf(Vector3(0, 0.26, 0)), 0.15, 0.24, 0.52, 7, Color.WHITE)
	for s in [-1.0, 1.0]:
		body.cylinder("flat", _xf(Vector3(s * 0.22, 0.32, 0.04), 0, 0, s * 20), 0.05, 0.06, 0.34, 5, Color(0.88, 0.88, 0.88))
	var body_mesh := body.commit_mesh("flat")
	var head := MeshBatch.new()
	head.rock("flat", _xf(Vector3(0, 0.66, 0)), Vector3(0.15, 0.165, 0.15), Color.WHITE, 3, 0.03)
	head.rock("flat", _xf(Vector3(0, 0.73, -0.03)), Vector3(0.165, 0.12, 0.16), Color(0.45, 0.32, 0.26), 4, 0.05)
	var head_mesh := head.commit_mesh("flat")
	var full := 0.90 if night else 0.62
	for group in range(6):
		var spots: Array[Transform3D] = []
		var coats: Array[Color] = []
		var skins: Array[Color] = []
		for tier in range(TIERS):
			var r := RING + 0.95 + tier * TIER_DEEP
			var seats := int(TAU * r / 0.66)
			for i in range(seats):
				var a := TAU * (i + 0.5 * (tier % 2)) / seats
				if (i * 7 + tier * 3) % 6 != group or _rng.randf() > full:
					continue
				var stairs := absf(wrapf(a * 8.0 / TAU - 0.5, -0.5, 0.5)) * TAU / 8.0 * r
				if stairs < 0.62 or (tier < 2 and _near_gate(a, 0.20)) or (tier < 4 and absf(wrapf(a + PI * 0.5, -PI, PI)) < 0.25):
					continue
				var size := _rng.randf_range(0.90, 1.12)
				spots.append(_inward(a, r, WALL + tier * TIER_RISE - 0.15) * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
				coats.append(_vary([RED, CREAM, GOLD, Color(0.27, 0.41, 0.54), Color(0.41, 0.50, 0.25), Color(0.48, 0.32, 0.46), Color(0.50, 0.37, 0.26)][_rng.randi() % 7], 0.06))
				skins.append(_vary([Color(0.90, 0.70, 0.54), Color(0.74, 0.52, 0.37), Color(0.52, 0.35, 0.25)][_rng.randi() % 3], 0.03))
		var stand := Node3D.new()
		add_child(stand)
		_crowd.append(stand)
		for pair in [[body_mesh, coats], [head_mesh, skins]]:
			_scatter(pair[0], mats.painted("flat"), spots, pair[1], false)
			get_child(get_child_count() - 1).reparent(stand)


func _grow_surroundings() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 260)
	var land := MeshInstance3D.new()
	land.mesh = plane
	land.position.y = -0.25
	land.material_override = mats.ground()
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	var pines: Array[Transform3D] = []
	var tones: Array[Color] = []
	for i in range(320):
		var s := _rng.randf_range(1.3, 2.3)
		pines.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), _round(_rng.randf() * TAU, _rng.randf_range(24, 85), -0.25)))
		var k := _rng.randf_range(0.85, 1.1)
		tones.append(Color(k, k, k))
	_scatter(_pine_mesh(), mats.painted("pine"), pines, tones, true)


func _hang_stars() -> void:
	var b := MeshBatch.new()
	b.rock("glow", Transform3D.IDENTITY, Vector3.ONE, Color.WHITE, 1, 0.0)
	var spots: Array[Transform3D] = []
	var tones: Array[Color] = []
	for i in range(240):
		var a := _rng.randf() * TAU
		var up := _rng.randf_range(0.12, 1.1)
		spots.append(Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.12, 0.36)), Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up)) * 140.0))
		tones.append(Color(0.80, 0.86, 1.0))
	_scatter(b.commit_mesh("glow"), _unfogged(), spots, tones, false)
	var moon := MeshBatch.new()
	moon.rock("glow", Transform3D.IDENTITY, Vector3.ONE * 6.0, Color(0.95, 0.93, 0.80), 2, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = moon.commit_mesh("glow")
	mi.material_override = _unfogged()
	mi.position = Vector3(-34, 42, -125)
	add_child(mi)


## Stars and moon are far past where the fog closes in.
func _unfogged() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	return m


# ---------------------------------------------------------------- dust, sparks and confetti

## Moves with the fight's own clock, so it slows down when the fight does.
func step_bits(delta: float) -> void:
	for i in range(_bits.size() - 1, -1, -1):
		var b := _bits[i]
		b["age"] += delta
		var t: float = b["age"] / b["life"]
		var node: Node3D = b["node"]
		if t >= 1.0:
			node.queue_free()
			_bits.remove_at(i)
			continue
		b["speed"] += Vector3(0, -float(b["fall"]) * delta, 0)
		b["speed"] *= 1.0 - minf(1.0, float(b["drag"]) * delta)
		node.position += b["speed"] * delta
		if node.position.y < 0.03:
			node.position.y = 0.03
			b["speed"] = Vector3.ZERO
		else:
			node.rotation += b["spin"] * delta
		node.scale = Vector3.ONE * maxf(0.01, float(b["size"]) * (sin(pow(t, 0.45) * PI) if b["puffs"] else 1.0 - t * t))


func _throw(mesh: Mesh, kind: String, p: Vector3, speed: Vector3, size: float, life: float, fall: float, drag: float, puffs: bool) -> void:
	if _bits.size() > 260:
		return
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _puff_mat if kind == "" else mats.painted(kind)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = p
	node.scale = Vector3.ONE * 0.01
	add_child(node)
	_bits.append({"node": node, "speed": speed, "size": size, "life": life, "age": 0.0, "fall": fall, "drag": drag, "puffs": puffs,
		"spin": Vector3(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6), _rng.randf_range(-6, 6))})


var _meshes: Dictionary = {}
var _puff := SphereMesh.new()
var _puff_mat: ShaderMaterial


func _lump(kind: String, color: Color) -> Mesh:
	var key := kind + color.to_html()
	if not _meshes.has(key):
		var b := MeshBatch.new()
		if kind == "flat" and color.a < 0.99:
			b.box("flat", Transform3D.IDENTITY, Vector3(1.0, 0.08, 0.6), Color(color, 1.0))
		else:
			b.rock(kind, Transform3D.IDENTITY, Vector3.ONE, color, 5, 0.12)
		_meshes[key] = b.commit_mesh(kind)
	return _meshes[key]


func dust(p: Vector3, count: int, force: float) -> void:
	for i in range(count):
		if _bits.size() > 255:
			return
		var out := _round(_rng.randf() * TAU, 1.0)
		_throw(_puff, "", p + out * 0.3 + Vector3(0, 0.08, 0), out * force * _rng.randf_range(0.4, 1.0) + Vector3(0, force * 0.22, 0), _rng.randf_range(0.09, 0.21), _rng.randf_range(0.4, 0.75), 0.4, 3.2, true)
		_bits[-1]["spin"] = Vector3.ZERO


## Embers, water drops or chips, by what the creature is made of.
func trail(p: Vector3, tint: Color, glowing: bool) -> void:
	for i in range(2):
		var off := Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(0.3, 1.1), _rng.randf_range(-0.3, 0.3))
		_throw(_lump("glow" if glowing else "flat", tint), "glow" if glowing else "flat", p + off, off * 0.8, _rng.randf_range(0.07, 0.16), 0.5, 2.5, 1.5, true)


## Something thrown or spat. The fight moves it.
func make_shot(look: String) -> MeshInstance3D:
	var kind := "glow" if look in ["ember", "bolt", "thunder"] else "flat"
	var b := MeshBatch.new()
	match look:
		"wave":
			# A curling wall of water, highest in the middle.
			for i in range(9):
				var x := (i - 4) * 0.52
				var h := 1.25 - absf(x) * 0.34
				b.rock(kind, _xf(Vector3(x, h * 0.45, -absf(x) * 0.22)), Vector3(0.42, h * 0.62, 0.50), Color(0.27, 0.52, 0.70), i + 3, 0.10)
				b.rock(kind, _xf(Vector3(x, h * 0.98, 0.20 - absf(x) * 0.22)), Vector3(0.30, 0.17, 0.26), Color(0.90, 0.96, 0.98), i + 20, 0.16)
		"water":
			for i in range(4):
				b.rock(kind, _xf(Vector3(0, 0, -i * 0.34)), Vector3.ONE * (0.30 - i * 0.055), Color(0.42, 0.70, 0.84).lightened(i * 0.12), i + 3, 0.10)
		"ember":
			b.rock(kind, Transform3D.IDENTITY, Vector3.ONE * 0.26, Color(1.0, 0.56, 0.14), 4, 0.15)
			b.rock(kind, _xf(Vector3(0, 0, -0.28)), Vector3(0.16, 0.16, 0.30), Color(1.0, 0.82, 0.36), 6, 0.15)
		"ball", "balls":
			for i in range(1 if look == "ball" else 6):
				var at := Vector3.ZERO if look == "ball" else _round(TAU * i / 6.0, 0.62, 0.22 * (i % 2)) + Vector3(0, 0, -0.1 * i)
				b.rock(kind, _xf(at), Vector3.ONE * 0.27, [Color(1.0, 0.78, 0.26), Color(0.30, 0.82, 0.74), Color(1.0, 0.42, 0.36)][i % 3], 4, 0.0)
				b.cylinder(kind, _xf(at), 0.285, 0.285, 0.08, 14, Color(1.0, 0.96, 0.86))
		"tongue":
			b.rock(kind, Transform3D.IDENTITY, Vector3.ONE * 0.17, Color(1.0, 0.46, 0.54), 4, 0.0)
		"petals":
			for i in range(12):
				b.rock(kind, _xf(_round(TAU * i / 12.0 * 2.0, 0.22 + 0.08 * (i % 5), 0.24 * (i % 3) - 0.24) + Vector3(0, 0, -0.17 * i)), Vector3(0.21, 0.08, 0.16), Color(0.98, 0.62, 0.74).lightened(0.12 * (i % 3)), i, 0.10)
		"tea":
			for i in range(4):
				b.rock(kind, _xf(Vector3(0, 0, -i * 0.34)), Vector3.ONE * (0.30 - i * 0.055), Color(0.90, 0.58, 0.16).lightened(i * 0.14), i + 3, 0.10)
		"boil":
			# Boiling over: drops in all directions, and steam between them.
			for i in range(22):
				var at := _round(TAU * i / 22.0 * 3.0, 0.20 + 0.15 * (i % 5), 0.30 * (i % 4) - 0.40) + Vector3(0, 0, -0.07 * i)
				var steam := i % 4 == 3
				b.rock(kind, _xf(at), Vector3.ONE * (0.25 if steam else 0.12 + 0.045 * (i % 3)), Color(0.96, 0.95, 0.92) if steam else Color(0.90, 0.58, 0.16).lightened(0.14 * (i % 3)), i + 3, 0.08)
		"coin", "coins":
			for i in range(3 if look == "coin" else 16):
				var at := Vector3(0.22 * (i - 1), 0.16 * (i % 2), -0.20 * i) if look == "coin" else _round(TAU * i / 16.0 * 3.0, 0.30 + 0.13 * (i % 4), 0.30 * (i % 3) - 0.30) + Vector3(0, 0, -0.07 * i)
				var turn := Transform3D(Basis.from_euler(Vector3(0.9 + 0.5 * i, 0.4 * i, 0)), at)
				b.cylinder(kind, turn, 0.17, 0.17, 0.05, 12, Color(0.99, 0.79, 0.28))
				b.cylinder(kind, turn, 0.11, 0.11, 0.07, 10, Color(1.0, 0.90, 0.52))
		"chime":
			# Rings of sound, one behind the other.
			for i in range(3):
				b.torus(kind, _xf(Vector3(0, 0, -0.34 * i)), 0.50 - 0.13 * i, 0.055, 20, 6, Color(0.95, 0.74, 0.32).lightened(0.18 * i))
		"rocket", "rockets":
			# Nose first, with fire behind. The big one is the whole rack at once.
			for i in range(1 if look == "rocket" else 7):
				var at := Vector3.ZERO if look == "rocket" else _round(TAU * i / 7.0 * 2.0, 0.34 + 0.16 * (i % 3), 0.0) + Vector3(0, 0, -0.38 * (i % 4))
				var along := Transform3D(Basis(Vector3.RIGHT, PI / 2), at)
				var col: Color = [Color(0.86, 0.20, 0.17), Color(0.22, 0.48, 0.72), Color(0.95, 0.72, 0.22)][i % 3]
				b.cylinder(kind, along, 0.11, 0.11, 0.48, 12, col)
				b.cylinder(kind, along, 0.122, 0.122, 0.08, 12, Color(0.98, 0.93, 0.80))
				b.cylinder(kind, along * _xf(Vector3(0, 0.34, 0)), 0.01, 0.155, 0.24, 12, Color(0.98, 0.93, 0.80))
				b.rock(kind, _xf(at + Vector3(0, 0, -0.36)), Vector3(0.12, 0.12, 0.20), Color(1.0, 0.56, 0.14), i + 4, 0.15)
				b.rock(kind, _xf(at + Vector3(0, 0, -0.54)), Vector3(0.07, 0.07, 0.17), Color(1.0, 0.84, 0.36), i + 6, 0.15)
		"cracker":
			# A string of firecrackers, already going off.
			for i in range(5):
				var at := Vector3(0.13 * (1.0 if i % 2 == 0 else -1.0), 0.10 * sin(i * 2.0), 0.30 - 0.19 * i)
				b.cylinder(kind, Transform3D(Basis.from_euler(Vector3(0, 0, 0.9 if i % 2 == 0 else -0.9)), at), 0.075, 0.075, 0.30, 10, Color(0.86, 0.20, 0.17).lightened(0.14 * (i % 2)))
			for i in range(8):
				b.rock(kind, _xf(_round(TAU * i / 8.0, 0.36 + 0.10 * (i % 2), 0.0) + Vector3(0, 0, 0.16 * (i % 3) - 0.2)), Vector3.ONE * (0.055 + 0.02 * (i % 2)), Color(1.0, 0.82, 0.30), i, 0.15)
		"bubbles":
			for i in range(7):
				b.rock(kind, _xf(_round(TAU * i / 7.0 * 2.0, 0.10 + 0.07 * (i % 3), 0.0) + Vector3(0, 0, 0.3 - 0.20 * i)), Vector3.ONE * (0.10 + 0.045 * (i % 3)), Color(0.66, 0.90, 1.0).lightened(0.18 * (i % 2)), 4, 0.0)
		"suds":
			# A wall of foam, with bubbles round it.
			for i in range(26):
				var at := _round(TAU * i / 26.0 * 5.0, 0.18 + 0.15 * (i % 5), 0.0) + Vector3(0, 0, 0.16 * (i % 3) - 0.16)
				b.rock(kind, _xf(at), Vector3.ONE * (0.20 + 0.05 * (i % 3)), Color(0.90, 0.95, 0.98) if i % 4 != 3 else Color(0.60, 0.88, 1.0), 4, 0.0)
		"page", "pages":
			# One loose page, or a whole chapter.
			for i in range(1 if look == "page" else 9):
				var at := Vector3.ZERO if look == "page" else _round(TAU * i / 9.0, 0.60 + 0.20 * (i % 2), 0.32 * (i % 3) - 0.32) + Vector3(0, 0, -0.10 * i)
				var turn := Transform3D(Basis.from_euler(Vector3(0.25 * (i % 3), 0.5 * i, 0.35 * (i % 2) + 0.2)), at)
				b.box(kind, turn, Vector3(0.66, 0.03, 0.86), Color(0.97, 0.92, 0.76))
				for k in range(4):
					b.box(kind, turn * _xf(Vector3(0, 0, (k - 1.5) * 0.18)), Vector3(0.48, 0.04, 0.04), Color(0.42, 0.38, 0.36))
		"smoke":
			for i in range(6):
				b.rock(kind, _xf(_round(TAU * i / 6.0, 0.24, 0.10 * (i % 3)) + Vector3(0, 0, -0.22 * (i % 3))), Vector3.ONE * (0.24 + 0.05 * (i % 3)), Color(0.74, 0.71, 0.74).lightened(0.10 * (i % 3)), i, 0.10)
		"bolt", "thunder":
			# A zigzag: flat on its way across, upright when it falls.
			var long := 0.34 if look == "bolt" else 1.15
			var thick := 0.13 if look == "bolt" else 0.30
			for i in range(4):
				var from := Vector3(0.5 * long * (1.0 if i % 2 == 0 else -1.0) * 0.7, 0, -i * long)
				var to := Vector3(-from.x, 0, -(i + 1.0) * long)
				if look == "thunder":
					from = Vector3(from.x, -from.z, 0)
					to = Vector3(to.x, -to.z, 0)
				var along := (to - from).normalized()
				var side := along.cross(Vector3.UP if look == "bolt" else Vector3.BACK).normalized()
				for layer in [[1.0, Color(1.0, 0.74, 0.16)], [0.55, Color(1.0, 0.95, 0.62)]]:
					var w: float = thick * layer[0] * (0.55 + i * 0.22)
					b.box(kind, Transform3D(Basis(side, along, side.cross(along)), (from + to) * 0.5 + Vector3(0, 0.02, 0.02) * (2.0 - layer[0])), Vector3(w, from.distance_to(to) + w * 0.6, w * (1.0 if layer[0] == 1.0 else 2.1)), layer[1])
		_:
			b.rock(kind, Transform3D.IDENTITY, Vector3(0.36, 0.30, 0.34), Color(0.56, 0.52, 0.46), 5, 0.22)
			b.rock(kind, _xf(Vector3(0.38, -0.18, -0.30)), Vector3.ONE * 0.15, Color(0.50, 0.46, 0.40), 8, 0.22)
	var node := MeshInstance3D.new()
	node.mesh = b.commit_mesh(kind)
	node.material_override = mats.painted(kind)
	add_child(node)
	if look == "tongue":
		# The rest of it, one long: ArenaScreen stretches it back to the mouth.
		var rest := MeshBatch.new()
		rest.cylinder(kind, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.5)), 0.065, 0.065, 1.0, 8, Color(0.94, 0.38, 0.48))
		var band := MeshInstance3D.new()
		band.mesh = rest.commit_mesh(kind)
		band.material_override = node.material_override
		node.add_child(band)
	return node


## Brambles that shoot up in a ring around a creature, and sink back. Or only roots.
func thorns(p: Vector3, size: float, bare := false) -> void:
	var b := MeshBatch.new()
	for i in range(13):
		var a := TAU * i / 13.0
		var far := 1.15 + 0.35 * (i % 2)
		var foot := _round(a, far * 0.72)
		var tip := _round(a + 0.12, far + 0.55, 0.85 + 0.35 * (i % 3))
		var along := (tip - foot).normalized()
		var side := along.cross(Vector3.UP).normalized()
		var turn := Basis(side, along, side.cross(along))
		b.cylinder("flat", Transform3D(turn, (foot + tip) * 0.5), 0.015, 0.13, foot.distance_to(tip), 7, Color(0.34, 0.24, 0.14))
		if bare:
			continue
		for k in range(3):
			var at := foot.lerp(tip, 0.25 + k * 0.22)
			b.cylinder("flat", Transform3D(turn * Basis(Vector3.BACK, 1.3 if k % 2 == 0 else -1.3), at + side * (0.10 if k % 2 == 0 else -0.10) * -1.0), 0.005, 0.055, 0.24, 5, Color(0.88, 0.82, 0.62))
		b.rock("flat", _xf(foot.lerp(tip, 0.55) + Vector3(0, 0.06, 0)), Vector3(0.20, 0.08, 0.16), Color(0.42, 0.58, 0.20), i, 0.1)
		if i % 3 == 0:
			b.rock("flat", _xf(foot.lerp(tip, 0.8)), Vector3.ONE * 0.09, Color(0.84, 0.16, 0.16), i, 0.0)
	var node := MeshInstance3D.new()
	node.mesh = b.commit_mesh("flat")
	node.material_override = mats.painted("flat")
	add_child(node)
	node.position = p
	node.scale = Vector3(0.6, 0.05, 0.6) * size
	var t := node.create_tween()
	t.tween_property(node, "scale", Vector3.ONE * size, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.35)
	t.tween_property(node, "scale", Vector3(0.8, 0.02, 0.8) * size, 0.25)
	t.tween_callback(node.queue_free)


## What an ailment looks like on a creature, built around its feet.
func make_ailment(id: String) -> Node3D:
	var b := MeshBatch.new()
	var kind := "glow" if id in ["stunned", "burning"] else "flat"
	match id:
		"slowed":
			# Standing in a clinging puddle.
			for i in range(7):
				var p := _round(TAU * i / 7.0, 0.55 + 0.18 * (i % 2))
				b.cylinder(kind, _xf(p + Vector3(0, 0.03 + i * 0.002, 0)), 0.50, 0.54, 0.05, 14, Color(0.36, 0.60, 0.74))
			for i in range(9):
				b.rock(kind, _xf(_round(TAU * i / 9.0, 0.95, 0.10)), Vector3.ONE * (0.07 + 0.03 * (i % 3)), Color(0.74, 0.90, 0.96), i, 0.1)
		"rooted":
			# Roots out of the sand, hooked in over the feet.
			for i in range(8):
				var a := TAU * i / 8.0
				var last := _round(a, 1.15, -0.05)
				for k in range(1, 5):
					var next := _round(a + k * 0.16, 1.15 - k * 0.14, sin(k / 4.0 * PI * 0.75) * (0.75 + 0.15 * (i % 2)))
					var along := (next - last).normalized()
					var side := along.cross(Vector3.UP).normalized()
					b.box(kind, Transform3D(Basis(side, along, side.cross(along)), (last + next) * 0.5), Vector3(0.17 - k * 0.025, last.distance_to(next) + 0.05, 0.17 - k * 0.025), Color(0.38, 0.27, 0.15))
					last = next
				b.rock(kind, _xf(last), Vector3(0.17, 0.07, 0.13), Color(0.44, 0.64, 0.26), i, 0.1)
				b.rock(kind, _xf(_round(a + 0.3, 1.05, 0.30)), Vector3(0.14, 0.06, 0.12), Color(0.54, 0.72, 0.32), i + 9, 0.1)
		"stunned":
			for i in range(5):
				var a := TAU * i / 5.0
				var at := _round(a, 0.68, 2.0)
				var side := Vector3(-sin(a), 0, cos(a))
				var pts: Array[Vector3] = []
				for k in range(10):
					var r := 0.25 if k % 2 == 0 else 0.11
					pts.append(at + side * sin(TAU * k / 10.0) * r + Vector3.UP * cos(TAU * k / 10.0) * r)
				# Seen from both sides as they circle.
				for way in [1.0, -1.0]:
					for k in range(10):
						b.face(kind, [at, pts[k], pts[(k + 1) % 10]], Color(1.0, 0.84, 0.32), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [Vector3.UP, Vector3.UP, Vector3.UP], _round(a, way))
		"burning":
			for i in range(9):
				var p := _round(TAU * i / 9.0, 1.02 - 0.20 * (i % 2), 0.60 + 0.42 * (i % 3))
				b.cylinder(kind, _xf(p), 0.01, 0.20, 0.78, 7, Color(1.0, 0.46, 0.10))
				b.cylinder(kind, _xf(p * 1.04 + Vector3(0, -0.10, 0)), 0.01, 0.12, 0.44, 6, Color(1.0, 0.84, 0.36))
		"rattled":
			# Ringing in the ears: broken rings wobbling round the head.
			for ring in range(3):
				for i in range(14):
					if i % 5 < 3:
						b.rock(kind, _xf(_round(TAU * i / 14.0, 0.50 + ring * 0.18, 1.75 + ring * 0.20)), Vector3(0.08, 0.045, 0.08), Color(0.86, 0.74, 0.97).lightened(ring * 0.15), i, 0.0)
	var node := MeshInstance3D.new()
	node.mesh = b.commit_mesh(kind)
	node.material_override = mats.painted(kind)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func burst(p: Vector3, big: float) -> void:
	# A flat star that faces the camera, then sparks.
	var star := MeshBatch.new()
	var turn := camera.global_basis
	for layer in [[1.0, Color(1.0, 0.62, 0.16), 0.0], [0.62, Color(1.0, 0.95, 0.70), 0.03]]:
		var pts: Array = []
		for i in range(16):
			var r: float = (1.0 if i % 2 == 0 else 0.42) * float(layer[0]) * (1.0 if i % 4 == 0 else 0.8)
			pts.append(turn * Vector3(cos(TAU * i / 16.0) * r, sin(TAU * i / 16.0) * r, layer[2]))
		for i in range(16):
			star.face("glow", [turn * Vector3(0, 0, layer[2]), pts[i], pts[(i + 1) % 16]], layer[1], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [Vector3.UP, Vector3.UP, Vector3.UP], turn.z)
	_throw(star.commit_mesh("glow"), "glow", p + turn.z * 0.9, Vector3.ZERO, 0.75 * big, 0.26, 0.0, 0.0, true)
	_bits[-1]["spin"] = Vector3.ZERO
	for i in range(int(10 * big)):
		var out := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.1, 1.2), _rng.randf_range(-1, 1)).normalized()
		_throw(_lump("glow", Color(1.0, 0.78, 0.30)), "glow", p, out * _rng.randf_range(3.0, 7.0) * big, _rng.randf_range(0.05, 0.10), 0.55, 9.0, 1.0, false)


func confetti() -> void:
	for i in range(14):
		var tone: Color = [RED, GOLD, Color(0.30, 0.52, 0.70), CREAM, Color(0.46, 0.60, 0.28)][i % 5]
		_throw(_lump("flat", Color(tone, 0.5)), "flat", _round(_rng.randf() * TAU, sqrt(_rng.randf()) * 8.0, _rng.randf_range(2.6, 7.0)), Vector3(_rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(-0.8, 0.8)), _rng.randf_range(0.11, 0.18), 5.5, 2.2, 1.6, false)
