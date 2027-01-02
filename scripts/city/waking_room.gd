class_name WakingRoom
extends CityKit
## The room in the Lab where files are woken: a glass tank among the shelves of
## the old library. It shows a seed of light for a file, and then who was in it.

const TANK := Vector3(-1.75, 0.0, 0.0)
const FLOOR := 0.46
const TALL := 2.5
## The largest that fits behind the glass.
const FITS := 0.92
const LIQUID := Color(0.34, 0.80, 0.58)
## The light a file gives off, by its kind.
const SEEDS := {
	"music": Color(0.72, 0.46, 1.0), "picture": Color(1.0, 0.56, 0.24), "document": Color(0.44, 0.68, 1.0),
	"program": Color(0.60, 0.90, 0.32), "video": Color(1.0, 0.46, 0.66), "other": Color(0.84, 0.92, 1.0),
}

var creature: CreatureRig
var _glass: MeshInstance3D
var _pane: ShaderMaterial
var _lid: Node3D
var _seed: MeshInstance3D
var _seed_paint: StandardMaterial3D
var _halo: OmniLight3D
var _bubbles: MultiMesh
var _clock := 0.0
var _stir := 0.0
var _level := 1.0


func build() -> void:
	mats = RanchMaterials.new()
	_rng.seed = 91
	_build_walls()
	_build_shelves()
	_build_machine()
	_batch.commit(self, mats)
	_build_tank()
	_light()
	camera.fov = 34.0
	camera.near = 0.1
	camera.far = 60.0
	add_child(camera)
	_aim()


func _build_walls() -> void:
	for i in range(23):
		_box("planks", _xf(Vector3(-11.0 + i, -0.06, 2.5)), Vector3(0.98, 0.12, 13.0), _vary(Color(0.45, 0.32, 0.21), 0.03))
	_box("stone", _xf(Vector3(0, 3.8, -3.4)), Vector3(24, 8.0, 0.3), Color(0.47, 0.45, 0.45))
	_box("wood", _xf(Vector3(0, 0.15, -3.2)), Vector3(24, 0.3, 0.14), TIMBER)
	for x in [-8.5, -5.4, -3.55, 0.05, 2.3, 5.4, 8.5]:
		_box("wood", _xf(Vector3(x, 3.8, -3.15)), Vector3(0.24, 7.8, 0.24), TIMBER)
	_box("wood", _xf(Vector3(0, 4.25, -3.12)), Vector3(24, 0.26, 0.30), TIMBER.lightened(0.05))
	# A round window behind the tank, with the evening in it.
	var w := _xf(Vector3(TANK.x, 2.55, -3.24), 0, 90)
	_batch.cylinder("glow", w, 1.05, 1.05, 0.06, 28, Color(0.30, 0.44, 0.60))
	_batch.torus("wood", _xf(Vector3(TANK.x, 2.55, -3.20)), 1.08, 0.10, 28, 8, TIMBER.lightened(0.08))
	_box("wood", _xf(Vector3(TANK.x, 2.55, -3.17)), Vector3(0.08, 2.1, 0.08), TIMBER)
	_box("wood", _xf(Vector3(TANK.x, 2.55, -3.17)), Vector3(2.1, 0.08, 0.08), TIMBER)


## Books on one side, jars with small lights on the other.
func _build_shelves() -> void:
	for side in [[-4.5, 1.6], [1.18, 1.95]]:
		for y in [0.75, 1.75, 2.75, 3.65]:
			_box("wood", _xf(Vector3(side[0], y, -2.95)), Vector3(side[1], 0.09, 0.5), BOARD)
			var x: float = side[0] - side[1] * 0.5 + 0.12
			while x < side[0] + side[1] * 0.5 - 0.14:
				if _rng.randf() < 0.24:
					var tint: Color = SEEDS.values()[_rng.randi() % SEEDS.size()]
					_batch.cylinder("plain", _xf(Vector3(x + 0.07, y + 0.07, -2.9)), 0.11, 0.11, 0.06, 10, Color(0.70, 0.50, 0.24))
					_batch.cylinder("glow", _xf(Vector3(x + 0.07, y + 0.23, -2.9)), 0.085, 0.095, 0.26, 10, tint.darkened(0.18))
					_batch.cylinder("plain", _xf(Vector3(x + 0.07, y + 0.39, -2.9)), 0.07, 0.10, 0.07, 10, Color(0.70, 0.50, 0.24))
					x += 0.30
				else:
					var thick := _rng.randf_range(0.07, 0.13)
					var high := _rng.randf_range(0.42, 0.66)
					var cover: Color = [Color(0.56, 0.24, 0.20), Color(0.26, 0.38, 0.46), Color(0.34, 0.42, 0.24), Color(0.62, 0.48, 0.28), Color(0.40, 0.28, 0.42)][_rng.randi() % 5]
					_box("plain", _xf(Vector3(x + thick * 0.5, y + 0.045 + high * 0.5, -2.88)), Vector3(thick, high, 0.34), _vary(cover, 0.03))
					x += thick + 0.012


func _build_machine() -> void:
	var brass := Color(0.78, 0.56, 0.24)
	var at := _xf(TANK)
	_batch.cylinder("plain", at * _xf(Vector3(0, 0.12, 0)), 1.50, 1.62, 0.24, 32, brass.darkened(0.40))
	_batch.cylinder("plain", at * _xf(Vector3(0, 0.34, 0)), 1.36, 1.44, 0.24, 32, brass)
	for i in range(16):
		_batch.rock("flat", at * _xf(Vector3(sin(TAU * i / 16.0) * 1.43, 0.34, cos(TAU * i / 16.0) * 1.43)), Vector3.ONE * 0.045, brass.darkened(0.45), 1, 0.0)
	# Pipes along the floor to a copper still, and up the wall.
	var copper := Color(0.76, 0.42, 0.26)
	_batch.cylinder("plain", _xf(Vector3(-4.7, 0.62, -1.3)), 0.55, 0.60, 1.0, 20, copper)
	_batch.rock("plain", _xf(Vector3(-4.7, 1.15, -1.3)), Vector3(0.55, 0.45, 0.55), copper.lightened(0.05), 2, 0.0)
	_batch.cylinder("plain", _xf(Vector3(-4.7, 0.45, -1.3)), 0.61, 0.61, 0.08, 20, brass)
	_batch.cylinder("flat", _xf(Vector3(-4.55, 0.85, -0.74), 15, 90), 0.17, 0.17, 0.05, 16, CREAM)
	_batch.torus("plain", _xf(Vector3(-4.55, 0.85, -0.72), 15), 0.18, 0.03, 16, 6, brass)
	_box("flat", _xf(Vector3(-4.52, 0.90, -0.69), 15, 0, -35), Vector3(0.025, 0.15, 0.01), RED)
	for p in [[Vector3(-4.1, 0.35, -1.1), Vector3(TANK.x - 1.3, 0.35, -0.5), 0.15], [Vector3(-4.7, 1.5, -1.3), Vector3(-4.7, 3.3, -1.3), 0.14], [Vector3(-4.7, 3.24, -1.3), Vector3(-4.7, 3.24, -3.0), 0.14]]:
		_beam(p[0], p[1], p[2], brass, "plain")
	_box("wood", _xf(Vector3(0.55, 0.32, -1.5), 12), Vector3(1.0, 0.64, 0.7), BOARD)
	_box("plain", _xf(Vector3(0.45, 0.70, -1.5), 30), Vector3(0.46, 0.10, 0.34), Color(0.56, 0.24, 0.20))
	_box("plain", _xf(Vector3(0.47, 0.79, -1.5), 5), Vector3(0.40, 0.08, 0.30), Color(0.26, 0.38, 0.46))


func _build_tank() -> void:
	_pane = ShaderMaterial.new()
	_pane.shader = preload("res://shaders/tank_glass.gdshader")
	_pane.set_shader_parameter("liquid", LIQUID)
	_glass = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 1.25
	tube.bottom_radius = 1.25
	tube.height = TALL
	tube.radial_segments = 48
	tube.cap_top = false
	tube.cap_bottom = false
	_glass.mesh = tube
	_glass.material_override = _pane
	_glass.position = TANK + Vector3(0, FLOOR + TALL * 0.5, 0)
	_glass.sorting_offset = 2.0
	add_child(_glass)

	var batch := MeshBatch.new()
	var brass := Color(0.78, 0.56, 0.24)
	batch.cylinder("plain", _xf(Vector3(0, 0.06, 0)), 1.33, 1.36, 0.16, 32, brass)
	batch.cylinder("plain", _xf(Vector3(0, 0.28, 0)), 0.45, 1.25, 0.30, 32, brass.darkened(0.12))
	batch.cylinder("plain", _xf(Vector3(0, 2.0, 0)), 0.15, 0.15, 3.3, 14, brass)
	_lid = Node3D.new()
	_lid.position = TANK + Vector3(0, FLOOR + TALL, 0)
	add_child(_lid)
	batch.commit(_lid, mats)

	_seed = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	_seed.mesh = ball
	_seed_paint = StandardMaterial3D.new()
	_seed_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_seed.material_override = _seed_paint
	_seed.position = TANK + Vector3(0, FLOOR + 1.15, 0)
	_seed.visible = false
	add_child(_seed)

	var drop := SphereMesh.new()
	drop.radius = 0.05
	drop.height = 0.1
	drop.radial_segments = 10
	drop.rings = 5
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(0.80, 1.0, 0.88)
	_bubbles = MultiMesh.new()
	_bubbles.transform_format = MultiMesh.TRANSFORM_3D
	_bubbles.mesh = drop
	_bubbles.instance_count = 44
	var cloud := MultiMeshInstance3D.new()
	cloud.multimesh = _bubbles
	cloud.material_override = paint
	cloud.position = TANK + Vector3(0, FLOOR, 0)
	add_child(cloud)


func _light() -> void:
	_set_mood()
	var env := camera.environment
	env.background_color = Color(0.10, 0.09, 0.10)
	env.fog_enabled = false
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = 0.45
	for node in get_children():
		if node is DirectionalLight3D:
			node.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
			node.light_color = Color(1.0, 0.86, 0.66)
			node.light_energy = 0.55
	_halo = OmniLight3D.new()
	_halo.position = TANK + Vector3(0, 1.9, 0.9)
	_halo.omni_range = 7.0
	_halo.light_color = LIQUID
	_halo.light_energy = 1.0
	add_child(_halo)
	var lamp_light := OmniLight3D.new()
	lamp_light.position = Vector3(1.4, 3.2, 0.5)
	lamp_light.omni_range = 7.0
	lamp_light.light_color = Color(1.0, 0.70, 0.38)
	lamp_light.light_energy = 0.9
	add_child(lamp_light)


func _aim() -> void:
	var sway := Vector3(sin(_clock * 0.31) * 0.30, sin(_clock * 0.23) * 0.10, 0)
	camera.position = Vector3(0.1, 2.35, 8.3) + sway
	camera.look_at(Vector3(0.0, 1.72, 0))


## Closed and full again, with the light of this kind of file in it, or nothing.
func show_seed(kind: String) -> void:
	if creature:
		creature.queue_free()
		creature = null
	_open_to(0.0)
	_set_level(1.0)
	_set_glow(0.0)
	_seed.visible = kind != ""
	_halo.light_color = SEEDS.get(kind, LIQUID)
	if kind != "":
		_seed_paint.albedo_color = (SEEDS[kind] as Color) * 1.35
		_seed.scale = Vector3.ONE * 0.05
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_seed, "scale", Vector3.ONE * 0.5, 0.45)


## The seed swells until everything is light; then the tank runs dry and opens.
func wake(m: MonsterData) -> void:
	var t := create_tween()
	t.set_parallel()
	t.tween_property(_seed, "scale", Vector3.ONE * 1.5, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(self, "_stir", 1.0, 1.0)
	t.tween_method(_set_glow, 0.0, 1.0, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await t.finished
	_seed.visible = false
	creature = _in_tank(m, true)
	await _let_out(m)


func _in_tank(m: MonsterData, asleep: bool) -> CreatureRig:
	var rig := _stand(m, TANK + Vector3(0, FLOOR, 0), asleep)
	rig.scale *= minf(1.0, FITS / rig.size())
	return rig


func _stand(m: MonsterData, at: Vector3, asleep: bool = false) -> CreatureRig:
	var rig := CreatureRig.new()
	rig.look_like(m)
	add_child(rig)
	rig.setup(m.id, "", m.body(), mats, at, asleep)
	rig.show_age(m.life_stage())
	rig.name_label.visible = false
	rig.sleep_label.visible = false
	return rig


## The light fades, the tank runs dry and opens, and the creature wakes up.
func _let_out(m: MonsterData) -> void:
	var t := create_tween()
	t.set_parallel()
	t.tween_method(_set_glow, 1.0, 0.0, 0.5)
	t.tween_property(self, "_stir", 0.0, 1.0)
	t.tween_method(_set_level, 1.0, 0.0, 1.3).set_delay(0.35).set_trans(Tween.TRANS_SINE)
	t.tween_method(_open_to, 0.0, 1.0, 0.9).set_delay(1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	creature.wake_up()
	creature.mood = "happy"
	# A big one was curled up in there, and now has a good stretch.
	var curled := creature.scale
	creature.show_age(m.life_stage())
	var full := creature.scale
	creature.scale = curled
	create_tween().tween_property(creature, "scale", full, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	creature.face.react("joyful", 3.0)


func _set_glow(to: float) -> void:
	_pane.set_shader_parameter("glow", to)
	_halo.light_energy = 1.0 + to * 3.0


func _set_level(to: float) -> void:
	_level = to
	_pane.set_shader_parameter("level", to)


## The glass goes up with its lid.
func _open_to(share: float) -> void:
	_glass.position.y = FLOOR + TALL * 0.5 + share * 3.2
	_lid.position.y = FLOOR + TALL + share * 3.2


func _process(delta: float) -> void:
	_clock += delta
	_aim()
	if _seed.visible:
		_seed.position.y = FLOOR + 1.15 + sin(_clock * 1.7) * 0.07
	for i in range(_bubbles.instance_count):
		var k := fmod(i * 0.618, 1.0)
		var high := fmod(_clock * (0.16 + k * 0.18) * (1.0 + _stir * 0.4) + i * 0.377, 1.0)
		var seen := high < _level - 0.03 and (i < 14 or _stir > 0.05)
		var a := i * 2.399 + sin(_clock * 1.3 + i) * 0.12
		var spot := Vector3(cos(a) * (0.35 + k * 0.72), high * TALL, sin(a) * (0.35 + k * 0.72))
		_bubbles.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.45 + k * 0.9) if seen else Vector3.ZERO), spot))
