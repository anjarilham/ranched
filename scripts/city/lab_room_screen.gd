class_name LabRoomScreen
extends CanvasLayer
## A back room of the Lab as a full screen: the 3D room, one board with words and
## buttons, and the keys Enter and Esc. Waking and combining are made of it.

signal closed()

const CREAM := Color(0.98, 0.92, 0.74)
const WARN := Color(0.93, 0.58, 0.42)

var room: WakingRoom
var _state: GameState
var _root: Control
var _panel: PanelContainer
## What is going on in the room, by the names each screen gives.
var _stage := ""


func _ready() -> void:
	layer = 11
	visible = false
	_root = Control.new()
	_root.theme = UiSkin.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)


func _enter(state: GameState, which: WakingRoom) -> void:
	_state = state
	visible = true
	room = which
	add_child(room)
	room.build()
	room.camera.make_current()


## False while something is happening that must not be cut short.
func _may_leave() -> bool:
	return true


func _on_enter() -> void:
	pass


func _on_escape() -> void:
	close()


func close() -> void:
	if not _may_leave():
		return
	_close_panel()
	_stage = ""
	visible = false
	room.queue_free()
	room = null
	closed.emit()


func _close_panel() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null


## A line is [words, colour, size], or a control of its own. `quiet` is for a board
## that only changes while it stays up.
func _show_panel(title: String, lines: Array, buttons: Array, quiet: bool = false) -> void:
	_close_panel()
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, 22))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.offset_right = -56
	_panel.offset_left = -56
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_add_line(v, title, 28, CREAM)
	for line in lines:
		if line is Control:
			v.add_child(line)
		else:
			_add_line(v, line[0], line[2], line[1])
	for spec in buttons:
		var b := Button.new()
		b.text = spec[0]
		b.disabled = spec[3]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_size_override("font_size", 17)
		UiSkin.dress(b, UiSkin.PICKED if spec[1] else UiSkin.PLAIN, spec[1])
		b.modulate = Color(0.62, 0.60, 0.58) if spec[3] else Color.WHITE
		b.pressed.connect(spec[2])
		v.add_child(b)
	_root.add_child(_panel)
	if quiet:
		return
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.25)


func _add_line(v: VBoxContainer, text: String, size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	# A file name may be one very long word.
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.max_lines_visible = 4
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size = Vector2(390, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size > 20:
		l.add_theme_font_override("font", UiSkin.BOLD)
	v.add_child(l)


## Keeps every key of the city and the ranch while it is open.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	var key := (event as InputEventKey).keycode
	if key == KEY_ESCAPE:
		_on_escape()
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		_on_enter()
