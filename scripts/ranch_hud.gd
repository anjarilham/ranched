class_name RanchHud
extends CanvasLayer

signal action_requested(action_id: String)
signal food_selected(food_id: String)
signal monster_selected(monster_id: String)
signal view_requested(view_name: String)
signal shuffle_toggled()
signal practice_requested()

var _week_title: Label
var _coins_label: Label
var _col_active: Label
var _col_rival: Label
var _might_active: Label
var _might_rival: Label
var _agility_active: Label
var _agility_rival: Label
var _wits_active: Label
var _wits_rival: Label
var _tired_label: Label
var _tired_bar: ProgressBar
var _bond_label: Label
var _bond_bar: ProgressBar
var _cup_label: Label
var _prompt_label: Label
var _cal_now: Label
var _cal_cells: Array[PanelContainer] = []
var _history_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _fps_label: Label

var _shuffle_btn: Button
var _view_btns: Dictionary = {}
var _monster_btns: Dictionary = {}
var _food_btns: Dictionary = {}
var _action_btns: Dictionary = {}

var _toast_timer: float = 0.0
var _smooth_fps: float = 60.0


func _ready() -> void:
	layer = 5
	_build_ui()


func _process(delta: float) -> void:
	if delta > 0.0001 and delta < 0.25:
		_smooth_fps = lerpf(_smooth_fps, 1.0 / delta, 0.12)
	if _fps_label:
		_fps_label.text = "FPS: %d  (Target 60)" % int(round(_smooth_fps))
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel:
			_toast_panel.visible = false


func show_toast(text: String, duration: float = 4.2) -> void:
	if not _toast_panel or not _toast_label:
		return
	_toast_label.text = text
	_toast_panel.visible = true
	_toast_timer = duration


func set_busy(busy: bool) -> void:
	for btn in _action_btns.values():
		(btn as Button).disabled = busy


func refresh(state: GameState, view_name: String, shuffle_on: bool) -> void:
	var m := state.get_active_monster()
	var rival := state.rival
	var cup := state.next_cup()

	_week_title.text = "WEEK %d" % state.week
	_coins_label.text = "Coins: %d" % state.coins
	_col_active.text = m.display_name
	_col_rival.text = rival.display_name
	_might_active.text = str(m.might)
	_might_rival.text = str(rival.might)
	_agility_active.text = str(m.agility)
	_agility_rival.text = str(rival.agility)
	_wits_active.text = str(m.wits)
	_wits_rival.text = str(rival.wits)

	_tired_label.text = "Tiredness: %d" % m.tiredness
	_tired_bar.value = float(m.tiredness)

	var obey_pct := int(round(float(m.order_obedience_profile()["chance"]) * 100.0))
	_bond_label.text = "Bond: %d  (great week %d%% | orders %d%%)" % [m.bond, m.great_week_percent(), obey_pct]
	_bond_bar.value = float(m.bond)

	var w_left := state.weeks_until_next_cup()
	_cup_label.text = "%s: %s" % [
		str(cup["name"]),
		"THIS WEEK!" if w_left == 0 else ("in %d week%s" % [w_left, "" if w_left == 1 else "s"]),
	]

	_prompt_label.text = "What should %s do this week?" % m.display_name
	_cal_now.text = "Now: month %d, week %d" % [state.current_month(), state.current_week_in_month()]

	for i in range(_cal_cells.size()):
		var w_num := i + 1
		var cell := _cal_cells[i]
		var is_cup := (w_num % 4 == 0)
		var is_now := (w_num == state.week)
		var is_past := (w_num < state.week)
		cell.add_theme_stylebox_override("panel", _make_cal_cell_style(is_now, is_past, is_cup))

	if state.history.is_empty():
		_history_label.text = "Nothing yet"
	else:
		var lines: Array[String] = []
		for i in range(mini(4, state.history.size())):
			lines.append(state.history[i])
		_history_label.text = "\n".join(lines)

	_shuffle_btn.text = "Shuffle: %s" % ("on" if shuffle_on else "off")
	_apply_toggle_style(_shuffle_btn, shuffle_on)

	for key in _view_btns.keys():
		_apply_toggle_style(_view_btns[key], key == view_name)
	for key in _monster_btns.keys():
		_apply_toggle_style(_monster_btns[key], key == state.active_monster_id)
	for key in _food_btns.keys():
		_apply_toggle_style(_food_btns[key], key == state.selected_food)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_top_left_panel(root)
	_build_top_center_bar(root)
	_build_top_right_calendar(root)
	_build_bottom_dock(root)
	_build_controls_legend(root)
	_build_toast(root)


func _make_panel_style(bg: Color = Color(0.11, 0.085, 0.065, 0.93), border: Color = Color(0.44, 0.35, 0.23, 0.96), radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _apply_toggle_style(btn: Button, active: bool) -> void:
	var bg := Color(0.43, 0.31, 0.16, 0.96) if active else Color(0.19, 0.15, 0.11, 0.92)
	var border := Color(0.88, 0.72, 0.36, 1.0) if active else Color(0.42, 0.33, 0.22, 0.9)
	btn.add_theme_stylebox_override("normal", _make_btn_style(bg, border))
	btn.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.10), Color(0.95, 0.80, 0.42)))
	btn.add_theme_stylebox_override("pressed", _make_btn_style(bg.darkened(0.08), border))
	btn.add_theme_color_override("font_color", Color(0.99, 0.95, 0.84) if active else Color(0.86, 0.80, 0.68))


func _make_cal_cell_style(is_now: bool, is_past: bool, is_cup: bool) -> StyleBoxFlat:
	var bg := Color(0.14, 0.11, 0.08, 0.95)
	var border := Color(0.38, 0.30, 0.20, 0.95)
	if is_past:
		bg = Color(0.24, 0.28, 0.18, 0.95)
	if is_cup:
		bg = Color(0.36, 0.26, 0.12, 0.95)
		border = Color(0.80, 0.64, 0.28, 0.95)
	if is_now:
		border = Color(1.0, 0.86, 0.42, 1.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2 if is_now else 1)
	sb.set_corner_radius_all(3)
	return sb


func _label(text: String, size: int = 14, color: Color = Color(0.94, 0.89, 0.78)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _build_top_left_panel(root: Control) -> void:
	var wrap := VBoxContainer.new()
	wrap.position = Vector2(14, 14)
	wrap.custom_minimum_size = Vector2(246, 0)
	wrap.add_theme_constant_override("separation", 8)
	root.add_child(wrap)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	wrap.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	_week_title = _label("WEEK 1", 22, Color(0.98, 0.91, 0.72))
	v.add_child(_week_title)
	_coins_label = _label("Coins: 40", 14, Color(0.93, 0.82, 0.48))
	v.add_child(_coins_label)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 3)
	v.add_child(grid)

	grid.add_child(_label("", 13))
	_col_active = _label("Bramble", 13, Color(0.96, 0.85, 0.56))
	_col_rival = _label("Moss", 13, Color(0.84, 0.74, 0.60))
	grid.add_child(_col_active)
	grid.add_child(_col_rival)

	grid.add_child(_label("Might", 15))
	_might_active = _label("10", 15, Color(0.99, 0.95, 0.86))
	_might_rival = _label("16", 15, Color(0.84, 0.78, 0.68))
	grid.add_child(_might_active)
	grid.add_child(_might_rival)

	grid.add_child(_label("Agility", 15))
	_agility_active = _label("5", 15, Color(0.99, 0.95, 0.86))
	_agility_rival = _label("10", 15, Color(0.84, 0.78, 0.68))
	grid.add_child(_agility_active)
	grid.add_child(_agility_rival)

	grid.add_child(_label("Wits", 15))
	_wits_active = _label("6", 15, Color(0.99, 0.95, 0.86))
	_wits_rival = _label("9", 15, Color(0.84, 0.78, 0.68))
	grid.add_child(_wits_active)
	grid.add_child(_wits_rival)

	_tired_label = _label("Tiredness: 0", 13)
	v.add_child(_tired_label)
	_tired_bar = _make_bar(Color(0.82, 0.42, 0.22))
	v.add_child(_tired_bar)

	_bond_label = _label("Bond: 30 (great week 22%)", 12)
	_bond_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_bond_label)
	_bond_bar = _make_bar(Color(0.36, 0.72, 0.42))
	v.add_child(_bond_bar)

	var cup_box := PanelContainer.new()
	cup_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.19, 0.12, 0.95), Color(0.68, 0.54, 0.28), 4))
	_cup_label = _label("Pebble Cup: in 3 weeks", 13, Color(0.98, 0.90, 0.66))
	cup_box.add_child(_cup_label)
	v.add_child(cup_box)

	var practice_btn := Button.new()
	practice_btn.text = "[P]  PRACTICE FIGHT"
	practice_btn.add_theme_font_size_override("font_size", 14)
	_apply_toggle_style(practice_btn, false)
	practice_btn.pressed.connect(func() -> void: practice_requested.emit())
	wrap.add_child(practice_btn)


func _make_bar(fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.08, 0.06, 0.95)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _build_top_center_bar(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -305
	panel.offset_right = 305
	panel.offset_top = 12
	panel.offset_bottom = 54
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.15, 0.11, 0.08, 0.90), Color(0.45, 0.35, 0.22), 6))
	root.add_child(panel)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	panel.add_child(h)

	_shuffle_btn = Button.new()
	_shuffle_btn.text = "Shuffle: off"
	_shuffle_btn.add_theme_font_size_override("font_size", 12)
	_shuffle_btn.pressed.connect(func() -> void: shuffle_toggled.emit())
	h.add_child(_shuffle_btn)

	for pair in [["whole", "WHOLE"], ["left", "LEFT ANGLE"], ["right", "RIGHT ANGLE"]]:
		var btn := Button.new()
		btn.text = pair[1]
		btn.add_theme_font_size_override("font_size", 12)
		var v_id: String = pair[0]
		btn.pressed.connect(func() -> void: view_requested.emit(v_id))
		h.add_child(btn)
		_view_btns[v_id] = btn

	var sep := VSeparator.new()
	h.add_child(sep)

	for mpair in [["bramble", "Bramble"], ["cinder", "Cinder"], ["tidecoil", "Tidecoil"]]:
		var btn := Button.new()
		btn.text = mpair[1]
		btn.add_theme_font_size_override("font_size", 12)
		var m_id: String = mpair[0]
		btn.pressed.connect(func() -> void: monster_selected.emit(m_id))
		h.add_child(btn)
		_monster_btns[m_id] = btn


func _build_top_right_calendar(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -224
	panel.offset_right = -14
	panel.offset_top = 14
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	root.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	v.add_child(_label("CALENDAR", 18, Color(0.98, 0.91, 0.72)))
	_cal_now = _label("Now: month 1, week 1", 12, Color(0.88, 0.82, 0.70))
	v.add_child(_cal_now)

	var month_names := ["Month 1: Pebble Cup", "Month 2: River Cup", "Month 3: Summit Cup"]
	for m_idx in range(3):
		v.add_child(_label(month_names[m_idx], 12, Color(0.93, 0.85, 0.68)))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		for w_idx in range(4):
			var cell := PanelContainer.new()
			cell.custom_minimum_size = Vector2(38, 28)
			var is_cup := (w_idx == 3)
			cell.add_theme_stylebox_override("panel", _make_cal_cell_style(false, false, is_cup))
			var c_lbl := _label("★" if is_cup else str(m_idx * 4 + w_idx + 1), 12, Color(0.98, 0.84, 0.36) if is_cup else Color(0.74, 0.68, 0.58))
			c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cell.add_child(c_lbl)
			row.add_child(cell)
			_cal_cells.append(cell)

	v.add_child(_label("Last weeks:", 12, Color(0.95, 0.86, 0.66)))
	_history_label = _label("Nothing yet", 11, Color(0.84, 0.79, 0.69))
	_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_history_label.custom_minimum_size = Vector2(182, 54)
	v.add_child(_history_label)


func _build_bottom_dock(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -450
	panel.offset_right = 345
	panel.offset_top = -128
	panel.offset_bottom = -12
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	root.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	_prompt_label = _label("What should Bramble do this week?", 16, Color(0.99, 0.94, 0.82))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_prompt_label)

	var food_row := HBoxContainer.new()
	food_row.alignment = BoxContainer.ALIGNMENT_CENTER
	food_row.add_theme_constant_override("separation", 6)
	v.add_child(food_row)
	food_row.add_child(_label("Food this week (F):", 12, Color(0.88, 0.82, 0.68)))

	for fpair in [
		["plain", "Plain, free"],
		["meat", "Meat, 20c: +3 train"],
		["berries", "Berries, 15c: -tired, +bond"],
	]:
		var fbtn := Button.new()
		fbtn.text = fpair[1]
		fbtn.add_theme_font_size_override("font_size", 11)
		var f_id: String = fpair[0]
		fbtn.pressed.connect(func() -> void: food_selected.emit(f_id))
		food_row.add_child(fbtn)
		_food_btns[f_id] = fbtn

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 8)
	v.add_child(act_row)

	var act_specs := [
		["might", "[1] Might\n+Might -Agility", Color(0.42, 0.29, 0.14)],
		["agility", "[2] Agility\n+Agility -Wits", Color(0.46, 0.17, 0.18)],
		["wits", "[3] Wits\n+Wits -Might", Color(0.20, 0.25, 0.44)],
		["rest", "[4] Rest\ntiredness -50", Color(0.16, 0.34, 0.40)],
		["play", "[5] Play\n+bond, a bit of rest", Color(0.20, 0.38, 0.22)],
	]
	for spec in act_specs:
		var btn := Button.new()
		btn.text = spec[1]
		btn.custom_minimum_size = Vector2(142, 46)
		btn.add_theme_font_size_override("font_size", 12)
		var bg: Color = spec[2]
		var border := bg.lightened(0.35)
		btn.add_theme_stylebox_override("normal", _make_btn_style(bg, border))
		btn.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.12), Color(0.98, 0.85, 0.46)))
		btn.add_theme_stylebox_override("pressed", _make_btn_style(bg.darkened(0.10), border))
		btn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
		var act_id: String = spec[0]
		btn.pressed.connect(func() -> void: action_requested.emit(act_id))
		act_row.add_child(btn)
		_action_btns[act_id] = btn


func _build_controls_legend(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -216
	panel.offset_right = -14
	panel.offset_top = -144
	panel.offset_bottom = -12
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.11, 0.08, 0.88)))
	root.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)

	_fps_label = _label("FPS: 60  (Target 60)", 11, Color(0.68, 0.92, 0.62))
	v.add_child(_fps_label)
	var legend := _label(
		"Enter: skip walk\nP: practice fight\nScroll: zoom\nDrag/Arrows: move\nC: next view | V: shuffle\nSpace: whole ranch",
		11,
		Color(0.84, 0.79, 0.69)
	)
	v.add_child(legend)


func _build_toast(root: Control) -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -290
	_toast_panel.offset_right = 290
	_toast_panel.offset_top = 64
	_toast_panel.offset_bottom = 114
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.20, 0.14, 0.09, 0.96), Color(0.92, 0.75, 0.34), 6))
	root.add_child(_toast_panel)

	_toast_label = _label("", 13, Color(0.99, 0.94, 0.82))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)
