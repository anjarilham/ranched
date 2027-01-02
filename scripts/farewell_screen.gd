class_name FarewellScreen
extends CanvasLayer
## An elder's goodbye, on the ranch itself: a few words, the walk out along the
## road, and the gift it leaves behind. It only shows; `agreed` asks
## main.gd to make the change, and main.gd then calls `part`.

signal agreed(monster_id: String)
## It is over, or put off.
signal closed()
## The player wants to look for a newcomer at once. Comes after `closed`.
signal lab_requested()

const CREAM := Color(0.98, 0.92, 0.74)
const WALK_OUT := 4.2

var _camera: RanchCamera
var _root: Control
var _panel: PanelContainer
var _id := ""
var _may_wait := false
## "ask", "walk" or "gift".
var _stage := ""
var _skipped := false


func _ready() -> void:
	layer = 8
	visible = false
	_root = Control.new()
	_root.theme = UiSkin.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)


func open(elder: MonsterData, rig: CreatureRig, camera: RanchCamera) -> void:
	_camera = camera
	_id = elder.id
	_may_wait = not Retirement.is_due(elder)
	_stage = "ask"
	visible = true
	_camera.follow = rig
	var left := elder.weeks_left()
	_show_panel("Farewell, %s" % elder.display_name, [
		["%s has grown old. %s" % [elder.display_name, "It could work for %d more week%s." % [left, "" if left == 1 else "s"] if _may_wait else "Its last week of work is over."], UiSkin.TEXT],
		[_parting_words(elder), UiSkin.SOFT],
		["It will live in peace in the hills behind Willowford. It leaves a gift for your next newcomer.", UiSkin.TEXT],
	], [["Say farewell   (Enter)", true, _agree]] + ([["Not yet   (Esc)", false, _put_off]] if _may_wait else []))


static func _parting_words(elder: MonsterData) -> String:
	if elder.bond >= 65:
		return "It leans against you for a long while before it turns to the road."
	if elder.bond >= 35:
		return "It gives you a nod. You did all right, the two of you."
	return "It does not look back much. But it does look back once."


func _agree() -> void:
	if _stage == "ask":
		_stage = "walk"
		_close_panel()
		agreed.emit(_id)


func _put_off() -> void:
	_end()


## The change is made, and `rig` is walking off.
func part(elder: MonsterData, gift: Dictionary, rig: CreatureRig) -> void:
	_skipped = false
	_camera.follow = rig
	await _wait(WALK_OUT)
	_stage = "gift"
	_show_panel("%s left you a gift" % elder.display_name, [
		[Retirement.describe(gift), UiSkin.TEXT],
		["The next creature you bring home gets it, whatever its species. The Lab in the city has some.", UiSkin.SOFT],
	], [["Back to the ranch   (Enter)", true, _end], ["To the Lab   (T)", false, _to_lab]])


func _to_lab() -> void:
	_end()
	# Another elder may be waiting to say goodbye first.
	await get_tree().process_frame
	if not visible:
		lab_requested.emit()


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not _skipped:
		await get_tree().process_frame
		t += get_process_delta_time()


func _end() -> void:
	_close_panel()
	_stage = ""
	visible = false
	_camera.follow = null
	closed.emit()


func _close_panel() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null


func _show_panel(title: String, lines: Array, buttons: Array) -> void:
	_close_panel()
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, 22))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -26
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	_panel.add_child(v)
	_add_line(v, title, 30, CREAM)
	for line in lines:
		_add_line(v, line[0], 17, line[1])
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	for spec in buttons:
		var b := Button.new()
		b.text = spec[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(230, 42)
		b.add_theme_font_size_override("font_size", 18)
		UiSkin.dress(b, UiSkin.PICKED if spec[1] else UiSkin.PLAIN, spec[1])
		b.pressed.connect(spec[2])
		row.add_child(b)
	_root.add_child(_panel)
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.25)


func _add_line(v: VBoxContainer, text: String, size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(640, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size > 20:
		l.add_theme_font_override("font", UiSkin.BOLD)
	v.add_child(l)


## Keeps every key of the ranch while it is open.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	var key := (event as InputEventKey).keycode
	var enter := key in [KEY_ENTER, KEY_KP_ENTER]
	match _stage:
		"ask":
			if enter:
				_agree()
			elif key == KEY_ESCAPE and _may_wait:
				_put_off()
		"walk":
			_skipped = _skipped or enter
		"gift":
			if enter or key == KEY_ESCAPE:
				_end()
			elif key == KEY_T:
				_to_lab()
