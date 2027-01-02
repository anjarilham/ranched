class_name TitleScreen
extends CanvasLayer
## The first thing the player sees, over the ranch itself. Esc brings it back.

signal resumed()
signal new_game_requested()
signal quit_requested()

const CREAM := Color(0.98, 0.92, 0.74)

var _root: Control
var _list: VBoxContainer
var _about := ""
var _trouble := ""
var _asking := false


func _ready() -> void:
	layer = 20
	visible = false
	_root = Control.new()
	_root.theme = UiSkin.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.07, 0.045, 0.03, 0.34)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, 30))
	board.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	board.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(board)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	board.add_child(_list)


## `state` is the game to go on with, or null when there is none.
func open(state: GameState, trouble: String = "") -> void:
	_about = ""
	if state:
		_about = "Season %d, week %d. %d creatures, %d coins." % [state.season, state.week, state.monster_order.size(), state.coins]
	_trouble = trouble
	visible = true
	_fill(false)


func _fill(asking: bool) -> void:
	_asking = asking
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_line("RANCHED", 64, CREAM)
	if asking:
		_line("Start over?", 24, UiSkin.GOLD)
		_line("This ranch and its creatures will be gone for good.", 17, UiSkin.TEXT)
		_button("Yes, start a new ranch", false, _start_new)
		_button("No, keep my ranch   (Esc)", true, _fill.bind(false))
		return
	if _trouble != "":
		_line(_trouble, 16, Color(0.95, 0.62, 0.46))
	if _about != "":
		_line(_about, 17, UiSkin.SOFT)
		_button("Continue   (Enter)", true, _resume)
		_button("New game", false, _fill.bind(true))
	else:
		_button("New game   (Enter)", true, _start_new)
	_button("Quit", false, func() -> void: quit_requested.emit())
	_line("Your ranch is saved by itself as you play.", 14, UiSkin.SOFT)


func _resume() -> void:
	visible = false
	resumed.emit()


func _start_new() -> void:
	visible = false
	new_game_requested.emit()


func _line(text: String, size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size > 20:
		l.add_theme_font_override("font", UiSkin.BOLD)
	_list.add_child(l)


func _button(text: String, lit: bool, pressed: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(380, 46)
	b.add_theme_font_size_override("font_size", 20)
	UiSkin.dress(b, UiSkin.PICKED if lit else UiSkin.PLAIN, lit)
	b.pressed.connect(pressed)
	_list.add_child(b)


## Runs before every other screen's keys, and keeps them all while it is open.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	var key := (event as InputEventKey).keycode
	if _asking:
		if key == KEY_ESCAPE:
			_fill(false)
	elif key in [KEY_ENTER, KEY_KP_ENTER] and _about == "":
		_start_new()
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE] and _about != "":
		_resume()
