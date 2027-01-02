class_name WakingScreen
extends CanvasLayer
## Waking a creature from a file, in the back room of the Lab. It reads the file
## and shows what happens; `wake_requested` asks main.gd to make the change,
## and main.gd then calls `show_creature`.

signal wake_requested(found: Dictionary)
signal closed()

const CREAM := Color(0.98, 0.92, 0.74)
const WARN := Color(0.93, 0.58, 0.42)

var room: WakingRoom
var _state: GameState
var _root: Control
var _panel: PanelContainer
var _picker: FileDialog
## "empty", "held", "waking" or "awake".
var _stage := ""
var _found := {}


func _ready() -> void:
	layer = 11
	visible = false
	_root = Control.new()
	_root.theme = UiSkin.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)


func open(state: GameState, path: String = "") -> void:
	_state = state
	visible = true
	room = WakingRoom.new()
	add_child(room)
	room.build()
	room.camera.make_current()
	if path == "":
		_show_empty()
	else:
		take(path)


## A file was dropped on the window or picked. Ignored while one is waking.
func take(path: String) -> void:
	if _stage == "waking":
		return
	var found := Waking.read(path)
	if not found["ok"]:
		_show_empty(found["error"])
		return
	_found = found
	_stage = "held"
	room.show_seed(found["kind"])
	var kind: Dictionary = Waking.KINDS[found["kind"]]
	var trouble := _state.waking_trouble(found)
	var lines := [
		[found["name"], UiSkin.GOLD, 18],
		[kind["sense"], UiSkin.TEXT, 17],
		["Most likely: %s. But one never knows." % kind["species"], UiSkin.SOFT, 16],
	]
	if trouble != "":
		lines.append([trouble, WARN, 16])
	_show_panel("Someone is asleep in here", lines, [
		["Wake it for %d coins   (Enter)" % Waking.PRICE, trouble == "", _wake, trouble != ""],
		["Another file", false, _pick, false],
		["Back   (Esc)", false, close, false],
	])


func _show_empty(trouble: String = "") -> void:
	_stage = "empty"
	_found = {}
	room.show_seed("")
	var lines := [
		["Every file has a creature asleep in it. Drop any file on this window, or choose one.", UiSkin.TEXT, 17],
		["The kind of file matters, and what is in it decides the rest. The same file always gives the same creature, and works once.", UiSkin.SOFT, 16],
		["Your file is only read. It is never changed or sent anywhere.", UiSkin.SOFT, 16],
	]
	if trouble != "":
		lines.append([trouble, WARN, 16])
	lines.append(["You have %d coins. Waking costs %d." % [_state.coins, Waking.PRICE], UiSkin.GOLD, 16])
	_show_panel("Wake a creature", lines, [["Choose a file   (Enter)", true, _pick, false], ["Back   (Esc)", false, close, false]])


func _pick() -> void:
	if _picker == null:
		_picker = FileDialog.new()
		_picker.use_native_dialog = true
		_picker.access = FileDialog.ACCESS_FILESYSTEM
		_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_picker.title = "Choose a file to wake"
		_picker.file_selected.connect(take)
		add_child(_picker)
	_picker.popup_centered(Vector2i(900, 600))


func _wake() -> void:
	if _stage != "held" or _state.waking_trouble(_found) != "":
		return
	_stage = "waking"
	_close_panel()
	wake_requested.emit(_found)


func show_creature(m: MonsterData, change: Dictionary) -> void:
	await room.wake(m)
	_stage = "awake"
	var looks := m.look()
	var lines := [
		[m.species + (", " + looks if looks != "" else ""), UiSkin.GOLD, 18],
		[m.personality, UiSkin.TEXT, 17],
		[change["about"], UiSkin.SOFT, 16],
	]
	if not change["gift"].is_empty():
		lines.append(["It has the gift of %s: %s." % [change["gift"]["from"], Retirement.describe(change["gift"])], UiSkin.TEXT, 16])
	_show_panel("This is %s!" % m.display_name, lines, [["Welcome!   (Enter)", true, close, false], ["Wake another", false, _show_empty, false]])


func close() -> void:
	if _stage == "waking":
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


func _show_panel(title: String, lines: Array, buttons: Array) -> void:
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
		close()
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		match _stage:
			"empty":
				_pick()
			"held":
				_wake()
			"awake":
				close()
