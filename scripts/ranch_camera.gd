class_name RanchCamera
extends Camera3D

signal view_changed(view_name: String, shuffle_on: bool)

const PRESETS := {
	"whole": {
		"target": RanchLayout.OVERVIEW_TARGET,
		"offset": RanchLayout.OVERVIEW_OFFSET,
	},
	"left": {
		"target": Vector3(-8.0, 0.4, -1.6),
		"offset": Vector3(-6.0, 21.0, 26.5),
	},
	"right": {
		"target": Vector3(11.2, 0.4, 1.9),
		"offset": Vector3(4.0, 25.0, 28.0),
	},
}

const VIEW_ORDER := ["whole", "left", "right"]

var current_view: String = "whole"
var shuffle_enabled: bool = false
var _shuffle_timer: float = 0.0

var _target: Vector3 = Vector3(0.8, 0.2, 0.5)
var _desired_target: Vector3 = Vector3(0.8, 0.2, 0.5)
var _base_offset: Vector3 = Vector3(0.0, 23.0, 27.5)
var _desired_offset: Vector3 = Vector3(0.0, 23.0, 27.5)
var _zoom: float = 1.0
var _desired_zoom: float = 1.0
var _dragging: bool = false
## Behind the title it ignores the keys and drifts slowly by itself.
var resting := false:
	set(value):
		resting = value
		_dragging = false
## Stays close to this one, wherever it walks, until it is null again.
var follow: Node3D:
	set(value):
		follow = value
		_dragging = false
		if value == null:
			set_view(current_view)
var _clock := 0.0
var _rest := 0.0


func _ready() -> void:
	fov = RanchLayout.CAM_FOV
	near = 0.3
	far = 180.0
	set_view("whole", true)


func set_view(view_name: String, instant: bool = false) -> void:
	if not PRESETS.has(view_name):
		return
	current_view = view_name
	var preset: Dictionary = PRESETS[view_name]
	_desired_target = preset["target"]
	_desired_offset = preset["offset"]
	_desired_zoom = 1.0
	if instant:
		_target = _desired_target
		_base_offset = _desired_offset
		_zoom = _desired_zoom
		_apply_transform()
	view_changed.emit(current_view, shuffle_enabled)


func cycle_view() -> void:
	var idx := VIEW_ORDER.find(current_view)
	var next_idx := (idx + 1) % VIEW_ORDER.size()
	set_view(VIEW_ORDER[next_idx])


func toggle_shuffle() -> void:
	shuffle_enabled = not shuffle_enabled
	_shuffle_timer = 4.5
	view_changed.emit(current_view, shuffle_enabled)


func focus_point(world_pos: Vector3) -> void:
	_desired_target = Vector3(clampf(world_pos.x, -14.0, 16.0), 0.3, clampf(world_pos.z, -8.0, 10.0))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_desired_zoom = clampf(_desired_zoom - 0.10, 0.55, 1.45)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_desired_zoom = clampf(_desired_zoom + 0.10, 0.55, 1.45)
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var pan_scale := 0.042 * _zoom
		_desired_target.x = clampf(_desired_target.x - mm.relative.x * pan_scale, -26.0, 28.0)
		_desired_target.z = clampf(_desired_target.z - mm.relative.y * pan_scale, -18.0, 20.0)


func _process(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		move.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		move.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		move.y += 1.0
	if move.length_squared() > 0.01 and not resting and follow == null:
		move = move.normalized() * 14.0 * delta * _zoom
		_desired_target.x = clampf(_desired_target.x + move.x, -26.0, 28.0)
		_desired_target.z = clampf(_desired_target.z + move.y, -18.0, 20.0)

	if shuffle_enabled:
		_shuffle_timer -= delta
		if _shuffle_timer <= 0.0:
			_shuffle_timer = 5.0
			cycle_view()

	if is_instance_valid(follow):
		_desired_target = follow.position + Vector3(0, -1.2, 0)
		_desired_zoom = 0.36

	var t := minf(1.0, delta * (2.6 if follow else 6.5))
	_target = _target.lerp(_desired_target, t)
	_base_offset = _base_offset.lerp(_desired_offset, t)
	_zoom = lerpf(_zoom, _desired_zoom, t)
	_rest = lerpf(_rest, 1.0 if resting else 0.0, minf(1.0, delta * 3.0))
	_clock = _clock + delta if _rest > 0.01 else 0.0
	_apply_transform()


func _apply_transform() -> void:
	var drift := Vector3(sin(_clock * 0.11) * 3.0, 0, cos(_clock * 0.09) * 1.4 - 1.4) * _rest
	position = _target + drift + _base_offset * _zoom * lerpf(1.0, 0.82, _rest)
	look_at(_target + drift, Vector3.UP)
