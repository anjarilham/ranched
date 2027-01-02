class_name CombiningRoom
extends WakingRoom
## The tank again, with a stand on either side of it. The two to be combined
## stand there, and the tank shows who would come of them. Then they turn into
## light, the light runs into the tank, and the new one steps out of it.

const STANDS := [Vector3(-3.95, 0.0, 1.6), Vector3(0.45, 0.0, 1.6)]
const STAND_HIGH := 0.26
const PARENT_SIZE := 0.72

var parents: Array = [null, null]
var _lights: Array[MeshInstance3D] = []
var _turn := 0.0


func build() -> void:
	super()
	_open_to(0.0)
	_set_level(0.0)


func _build_machine() -> void:
	super()
	var brass := Color(0.78, 0.56, 0.24)
	for at in STANDS:
		_batch.cylinder("plain", _xf(at + Vector3(0, 0.07, 0)), 1.06, 1.14, 0.14, 28, brass.darkened(0.40))
		_batch.cylinder("plain", _xf(at + Vector3(0, 0.19, 0)), 0.98, 1.04, 0.14, 28, brass)
		_beam(at + Vector3(0, 0.10, 0), TANK + Vector3(0, 0.10, 0.3), 0.20, brass.darkened(0.2), "plain")


func _build_tank() -> void:
	super()
	for i in range(2):
		var ball := _seed.duplicate() as MeshInstance3D
		ball.material_override = _seed_paint.duplicate()
		add_child(ball)
		_lights.append(ball)


func _aim() -> void:
	var sway := Vector3(sin(_clock * 0.31) * 0.30, sin(_clock * 0.23) * 0.10, 0)
	camera.position = Vector3(0.55, 2.75, 12.0) + sway
	camera.look_at(Vector3(0.55, 1.50, 0))


## Puts a creature on the left stand (0) or the right one (1), or nobody.
func show_parent(side: int, m: MonsterData) -> void:
	if parents[side]:
		parents[side].queue_free()
		parents[side] = null
	if m == null:
		return
	var rig := _stand(m, STANDS[side] + Vector3(0, STAND_HIGH, 0))
	rig.scale *= PARENT_SIZE
	rig.mood = m.mood()
	rig.body_root.rotation.y = 0.5 if side == 0 else -0.5
	parents[side] = rig


## Who would come of the two, turning in the empty tank.
func show_preview(m: MonsterData) -> void:
	if creature:
		creature.queue_free()
		creature = null
	if m:
		creature = _in_tank(m, false)
		creature.body_root.rotation.y = _turn


## `colors` are the light the two turn into; that of the second wins.
func combine(m: MonsterData, colors: Array) -> void:
	show_preview(null)
	# Each shrinks inside its light, which hides it, and only then is taken away.
	var t := create_tween().set_parallel()
	for i in range(2):
		var ball := _lights[i]
		var size: float = parents[i].size()
		ball.position = parents[i].position + Vector3(0, size, 0)
		ball.scale = Vector3.ONE * 0.05
		ball.visible = true
		(ball.material_override as StandardMaterial3D).albedo_color = (colors[i] as Color) * 1.35
		t.tween_property(ball, "scale", Vector3.ONE * clampf(size * 2.2, 1.0, 2.3), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(parents[i], "scale", Vector3.ONE * size * 0.30, 0.5)
		t.tween_property(parents[i], "position:y", ball.position.y - size * 0.25, 0.5)
	_halo.light_color = colors[1]
	t.tween_method(_set_level, 0.0, 1.0, 1.0)
	await t.finished
	for i in range(2):
		show_parent(i, null)
	t = create_tween().set_parallel()
	for i in range(2):
		t.tween_property(_lights[i], "scale", Vector3.ONE * 0.45, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t.finished
	var from := [_lights[0].position, _lights[1].position]
	var goal := TANK + Vector3(0, FLOOR + 1.15, 0)
	t = create_tween().set_parallel()
	t.tween_property(self, "_stir", 1.0, 0.8)
	t.tween_method(func(k: float) -> void:
		for i in range(2):
			# In a bow over the lid's edge, and around each other at the end.
			var side := Vector3(cos(k * 9.0 + i * PI), 0, sin(k * 9.0 + i * PI)) * 0.5 * sin(k * PI)
			_lights[i].position = (from[i] as Vector3).lerp(goal, k) + side + Vector3(0, sin(k * PI) * 0.9, 0)
	, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	_lights[1].visible = false
	_lights[0].visible = false
	_seed_paint.albedo_color = _halo.light_color * 1.35
	_seed.scale = Vector3.ONE * 0.5
	_seed.visible = true
	await wake(m)


func _process(delta: float) -> void:
	super(delta)
	if creature and _level == 0.0 and _glass.position.y < FLOOR + TALL * 0.5 + 0.01:
		_turn += delta * 0.6
		creature.body_root.rotation.y = _turn
