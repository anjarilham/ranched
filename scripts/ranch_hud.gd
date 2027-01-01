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
var _active_unavailable: bool = false


func _ready() -> void:
	layer = 5
	_build_ui()


func _process(delta: float) -> void:
	if delta > 0.0001 and delta < 0.25:
		_smooth_fps = lerpf(_smooth_fps, 1.0 / delta, 0.12)
	if _fps_label:
		_fps_label.text = "%d FPS" % int(round(_smooth_fps))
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


func set_busy(_busy: bool) -> void:
	# Kept for compatibility; per-monster availability drives button enablement now.
	_sync_action_buttons_enabled()


func _sync_action_buttons_enabled() -> void:
	for btn in _action_btns.values():
		(btn as Button).disabled = _active_unavailable
		(btn as Button).modulate = Color(0.62, 0.62, 0.62) if _active_unavailable else Color.WHITE


func refresh(state: GameState, view_name: String, shuffle_on: bool) -> void:
	var m := state.get_active_monster()
	var rival := state.rival
	var cup := state.next_cup()
	var done_count := state.acted_count_this_week()
	var working_count := state.dispatched_count_this_week()
	var total_count := state.monster_order.size()
	var active_done := state.has_acted_this_week(state.active_monster_id)
	var active_working := state.is_dispatched_this_week(state.active_monster_id)
	_active_unavailable = active_done or active_working

	_week_title.text = "WEEK %d (%d/%d)" % [state.week, done_count, total_count]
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

	var unassigned_names := state.unassigned_monster_names()
	if unassigned_names.is_empty():
		if working_count == total_count:
			_prompt_label.text = "All %d monsters are working on Week %d... (Enter: skip)" % [total_count, state.week]
		else:
			_prompt_label.text = "%d monster%s still finishing Week %d... (Enter: skip)" % [working_count, "" if working_count == 1 else "s", state.week]
	elif active_working:
		var act_lbl := state.dispatched_action_label(state.active_monster_id)
		_prompt_label.text = "%s is busy (%s) — choose %s" % [m.display_name, act_lbl, ", ".join(unassigned_names)]
	elif active_done:
		_prompt_label.text = "%s is done for Week %d — choose %s" % [m.display_name, state.week, ", ".join(unassigned_names)]
	else:
		var to_assign := unassigned_names.size()
		if working_count > 0:
			_prompt_label.text = "What should %s do? (%d working, %d left)" % [m.display_name, working_count, to_assign]
		else:
			_prompt_label.text = "What should %s do this week? (%d left)" % [m.display_name, to_assign]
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
		var m_key := str(key)
		var m_btn: Button = _monster_btns[key]
		_apply_toggle_style(m_btn, m_key == state.active_monster_id)
		if state.has_acted_this_week(m_key):
			m_btn.modulate = Color(0.68, 0.86, 0.66)
		elif state.is_dispatched_this_week(m_key):
			m_btn.modulate = Color(1.0, 0.88, 0.56)
		else:
			m_btn.modulate = Color.WHITE
	for key in _food_btns.keys():
		_apply_toggle_style(_food_btns[key], key == state.selected_food)
	_sync_action_buttons_enabled()


func _build_ui() -> void:
	var root := Control.new()
	root.theme = UiSkin.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_top_left_panel(root)
	_build_top_center_bar(root)
	_build_top_right_calendar(root)
	_build_bottom_dock(root)
	_build_controls_legend(root)
	_build_toast(root)


func _apply_toggle_style(btn: Button, active: bool) -> void:
	UiSkin.dress(btn, UiSkin.PICKED if active else UiSkin.PLAIN, active)


func _make_cal_cell_style(is_now: bool, is_past: bool, is_cup: bool) -> StyleBox:
	var colour := Color(0.13, 0.09, 0.06)
	if is_past:
		colour = Color(0.23, 0.27, 0.16)
	if is_cup:
		colour = Color(0.47, 0.34, 0.13)
	return UiSkin.board(colour, 0, is_now, false)


func _label(text: String, size: int = 15, color: Color = UiSkin.TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", UiSkin.BOLD)
	return l


## A framed board pinned at a fixed spot of the 1280 x 720 layout.
func _board(root: Control, anchor: Vector2, rect: Rect2, margin: int = 14) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = anchor.x
	panel.anchor_right = anchor.x
	panel.anchor_top = anchor.y
	panel.anchor_bottom = anchor.y
	panel.offset_left = rect.position.x - anchor.x * 1280.0
	panel.offset_top = rect.position.y - anchor.y * 720.0
	panel.offset_right = rect.end.x - anchor.x * 1280.0
	panel.offset_bottom = rect.end.y - anchor.y * 720.0
	panel.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, margin))
	root.add_child(panel)
	return panel


## A thin bronze rule with a diamond in the middle.
func _rule() -> Control:
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(0, 7)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func() -> void:
		var mid := Vector2(rule.size.x * 0.5, 3.5)
		rule.draw_line(Vector2(0, 3.5), Vector2(rule.size.x, 3.5), UiSkin.BRONZE.darkened(0.2), 1.0)
		rule.draw_colored_polygon(PackedVector2Array([mid + Vector2(-5, 0), mid + Vector2(0, -3.5), mid + Vector2(5, 0), mid + Vector2(0, 3.5)]), UiSkin.BRONZE))
	return rule


## The little square that names the key for a button.
func _keycap(key: String) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UiSkin.board(Color(0.14, 0.10, 0.07), 0, false, false))
	cap.custom_minimum_size = Vector2(20, 20)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(key, 13, UiSkin.SOFT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.add_child(l)
	return cap


func _button(text: String, size: int = 14, icon_kind: String = "") -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", size)
	if not icon_kind.is_empty():
		btn.icon = UiSkin.icon(icon_kind)
		btn.add_theme_constant_override("h_separation", 5)
	_apply_toggle_style(btn, false)
	return btn


func _stat_row(grid: GridContainer, title: String, size: int) -> Array[Label]:
	var name_label := _label(title, size)
	name_label.custom_minimum_size = Vector2(82, 0)
	grid.add_child(name_label)
	var mine := _label("0", size, Color(1.0, 0.95, 0.83))
	mine.custom_minimum_size = Vector2(62, 0)
	grid.add_child(mine)
	var theirs := _label("0", size, UiSkin.SOFT)
	grid.add_child(theirs)
	return [mine, theirs]


func _build_top_left_panel(root: Control) -> void:
	var panel := _board(root, Vector2.ZERO, Rect2(18, 20, 226, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)

	_week_title = _label("WEEK 1", 27, Color(0.98, 0.92, 0.74), true)
	v.add_child(_week_title)
	v.add_child(_rule())
	_coins_label = _label("Coins: 40", 16)
	v.add_child(_coins_label)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 0)
	v.add_child(grid)
	grid.add_child(_label("", 14))
	_col_active = _label("Bramble", 15, UiSkin.GOLD)
	_col_rival = _label("Moss", 15, UiSkin.SOFT)
	grid.add_child(_col_active)
	grid.add_child(_col_rival)
	var might := _stat_row(grid, "Might", 21)
	_might_active = might[0]
	_might_rival = might[1]
	var agility := _stat_row(grid, "Agility", 21)
	_agility_active = agility[0]
	_agility_rival = agility[1]
	var wits := _stat_row(grid, "Wits", 21)
	_wits_active = wits[0]
	_wits_rival = wits[1]
	v.add_child(_rule())

	_tired_label = _label("Tiredness: 0", 15)
	v.add_child(_tired_label)
	_tired_bar = _make_bar(Color(0.80, 0.42, 0.20))
	v.add_child(_tired_bar)
	_bond_label = _label("Bond: 30", 14)
	_bond_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bond_label.custom_minimum_size = Vector2(196, 0)
	v.add_child(_bond_label)
	_bond_bar = _make_bar(Color(0.42, 0.68, 0.34))
	v.add_child(_bond_bar)

	var cup_box := PanelContainer.new()
	cup_box.add_theme_stylebox_override("panel", UiSkin.board(Color(0.78, 0.66, 0.46), 6, false, false))
	var cup_row := HBoxContainer.new()
	cup_box.add_child(cup_row)
	_cup_label = _label("Pebble Cup: in 3 weeks", 15, UiSkin.INK, true)
	_cup_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cup_row.add_child(_cup_label)
	var trophy := TextureRect.new()
	trophy.texture = UiSkin.icon("trophy")
	trophy.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	cup_row.add_child(trophy)
	v.add_child(cup_box)

	# The practice button hangs just under the board.
	var practice_btn := _button("PRACTICE FIGHT", 17)
	practice_btn.add_theme_font_override("font", UiSkin.BOLD)
	practice_btn.custom_minimum_size = Vector2(226, 36)
	var cap := _keycap("P")
	cap.position = Vector2(9, 8)
	practice_btn.add_child(cap)
	practice_btn.pressed.connect(func() -> void: practice_requested.emit())
	root.add_child(practice_btn)
	var place := func() -> void: practice_btn.position = panel.position + Vector2(0, panel.size.y + 10)
	panel.resized.connect(place)
	place.call_deferred()


func _make_bar(fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 9)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.09, 0.06, 0.035)
	bg.border_color = UiSkin.BRONZE.darkened(0.25)
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = Color(0, 0, 0, 0.5)
	fill.set_border_width_all(1)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _build_top_center_bar(root: Control) -> void:
	var panel := _board(root, Vector2(0.5, 0.0), Rect2(322, -2, 636, 50), 8)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	panel.add_child(h)

	_shuffle_btn = _button("Shuffle: off", 14, "camera")
	_shuffle_btn.pressed.connect(func() -> void: shuffle_toggled.emit())
	h.add_child(_shuffle_btn)

	for pair in [["whole", "WHOLE"], ["left", "LEFT ANGLE"], ["right", "RIGHT ANGLE"]]:
		var btn := _button(pair[1], 13)
		var v_id: String = pair[0]
		btn.pressed.connect(func() -> void: view_requested.emit(v_id))
		h.add_child(btn)
		_view_btns[v_id] = btn

	h.add_child(VSeparator.new())

	for mpair in [["bramble", "Bramble"], ["cinder", "Cinder"], ["tidecoil", "Tidecoil"]]:
		var m_id: String = mpair[0]
		var btn := _button(mpair[1], 15, m_id)
		btn.pressed.connect(func() -> void: monster_selected.emit(m_id))
		h.add_child(btn)
		_monster_btns[m_id] = btn


func _build_top_right_calendar(root: Control) -> void:
	var panel := _board(root, Vector2(1.0, 0.0), Rect2(1060, 48, 206, 418))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)

	v.add_child(_label("CALENDAR", 24, Color(0.98, 0.92, 0.74), true))
	v.add_child(_rule())
	_cal_now = _label("Now: month 1, week 1", 15)
	v.add_child(_cal_now)

	var month_names := ["Month 1: Pebble Cup", "Month 2: River Cup", "Month 3: Summit Cup"]
	for m_idx in range(3):
		v.add_child(_label(month_names[m_idx], 15))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		for w_idx in range(4):
			var cell := PanelContainer.new()
			cell.custom_minimum_size = Vector2(38, 36)
			var is_cup := (w_idx == 3)
			cell.add_theme_stylebox_override("panel", _make_cal_cell_style(false, false, is_cup))
			var c_lbl := _label("★" if is_cup else "", 22, Color(0.99, 0.83, 0.34))
			c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cell.add_child(c_lbl)
			row.add_child(cell)
			_cal_cells.append(cell)

	v.add_child(_label("Last weeks:", 15, UiSkin.GOLD))
	_history_label = _label("Nothing yet", 13)
	_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_history_label.custom_minimum_size = Vector2(176, 60)
	_history_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history_label.clip_text = true
	v.add_child(_history_label)


func _build_bottom_dock(root: Control) -> void:
	var panel := _board(root, Vector2(0.5, 1.0), Rect2(76, 566, 914, 166), 10)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	panel.add_child(v)

	_prompt_label = _label("What should Bramble do this week?", 21, Color(0.98, 0.93, 0.78), true)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_prompt_label)

	var food_row := HBoxContainer.new()
	food_row.alignment = BoxContainer.ALIGNMENT_CENTER
	food_row.add_theme_constant_override("separation", 10)
	v.add_child(food_row)
	food_row.add_child(_label("Food this week (F):", 16, UiSkin.SOFT))

	for fpair in [
		["plain", "Plain, free"],
		["meat", "Meat, 20 coins: +3 training"],
		["berries", "Berries, 15 coins: less tired, more bond"],
	]:
		var f_id: String = fpair[0]
		var fbtn := _button(fpair[1], 15, f_id)
		fbtn.pressed.connect(func() -> void: food_selected.emit(f_id))
		food_row.add_child(fbtn)
		_food_btns[f_id] = fbtn

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 11)
	v.add_child(act_row)

	var act_specs := [
		["might", "1", "Might", "+Might  −Agility", Color(0.45, 0.29, 0.12)],
		["agility", "2", "Agility", "+Agility  −Wits", Color(0.40, 0.14, 0.13)],
		["wits", "3", "Wits", "+Wits  −Might", Color(0.19, 0.20, 0.38)],
		["rest", "4", "Rest", "tiredness −50", Color(0.14, 0.29, 0.34)],
		["play", "5", "Play", "+bond, a bit of rest", Color(0.22, 0.32, 0.14)],
	]
	for spec in act_specs:
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(167, 58)
		UiSkin.dress(btn, spec[4])
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", -4)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.set_anchors_preset(Control.PRESET_FULL_RECT)
		for line in [_label("%s   %s" % [spec[1], spec[2]], 21, Color(0.99, 0.94, 0.80), true), _label(spec[3], 15)]:
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			words.add_child(line)
		btn.add_child(words)
		var cap := _keycap(spec[1])
		cap.position = Vector2(6, 6)
		btn.add_child(cap)
		var act_id: String = spec[0]
		btn.pressed.connect(func() -> void: action_requested.emit(act_id))
		act_row.add_child(btn)
		_action_btns[act_id] = btn


func _build_controls_legend(root: Control) -> void:
	var panel := _board(root, Vector2(1.0, 1.0), Rect2(1060, 542, 208, 170), 13)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)

	for pair in [["Enter", "skip walk"], ["P", "practice fight"], ["Scroll", "zoom"], ["Drag or arrows", "move"], ["C", "next view"], ["V", "shuffle"], ["Space", "whole ranch"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(_label(pair[0] + ":", 13, UiSkin.GOLD))
		row.add_child(_label(pair[1], 13))
		v.add_child(row)
	_fps_label = _label("60 FPS", 11, Color(0.62, 0.76, 0.52))
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_fps_label)


func _build_toast(root: Control) -> void:
	_toast_panel = _board(root, Vector2(0.5, 0.0), Rect2(330, 58, 620, 52), 12)
	_toast_panel.visible = false
	_toast_label = _label("", 16, Color(0.99, 0.94, 0.80))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)
