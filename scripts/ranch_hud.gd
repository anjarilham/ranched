class_name RanchHud
extends CanvasLayer

signal action_requested(action_id: String)
signal food_selected(food_id: String)
signal monster_selected(monster_id: String)
signal view_requested(view_name: String)
signal shuffle_toggled()
signal practice_requested()
signal city_requested()
signal farewell_requested()
signal lab_requested()

var _week_title: Label
var _coins_label: Label
var _stage_label: Label
var _farewell_btn: Button
## Boards that say nothing while nobody lives here, and the one shown instead.
var _needs_creature: Array[Control] = []
var _empty_board: PanelContainer
var _col_active: Label
var _col_rival: Label
var _might_active: Label
var _might_rival: Label
var _agility_active: Label
var _agility_rival: Label
var _wits_active: Label
var _wits_rival: Label
var _secondary_label: Label
var _tired_label: Label
var _tired_bar: ProgressBar
var _stress_label: Label
var _stress_bar: ProgressBar
var _bond_label: Label
var _bond_bar: ProgressBar
var _traits_label: Label
var _cup_label: Label
var _prompt_label: Label
var _preview_label: Label
var _cal_now: Label
var _cal_cells: Array[PanelContainer] = []
var _history_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _fps_label: Label

var _shuffle_btn: Button
var _view_btns: Dictionary = {}
var _monster_btns: Dictionary = {}
var _monster_row: HBoxContainer
var _food_btns: Dictionary = {}
var _action_btns: Dictionary = {}
var _action_sub_labels: Dictionary = {}
var _action_base_subs: Dictionary = {}

var _toast_timer: float = 0.0
var _smooth_fps: float = 60.0
var _active_unavailable: bool = false
var _hovered_action_id: String = ""
var _last_state: GameState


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


func set_preview_action(action_id: String) -> void:
	_hovered_action_id = action_id
	if _last_state and _last_state.get_active_monster():
		_refresh_preview_line(_last_state)


func set_busy(_busy: bool) -> void:
	_sync_action_buttons_enabled()


func _sync_action_buttons_enabled() -> void:
	for btn in _action_btns.values():
		(btn as Button).disabled = _active_unavailable
		(btn as Button).modulate = Color(0.62, 0.62, 0.62) if _active_unavailable else Color.WHITE


func refresh(state: GameState, view_name: String, shuffle_on: bool) -> void:
	_last_state = state
	_add_monster_buttons(state)
	var m := state.get_active_monster()
	for board in _needs_creature:
		board.visible = m != null
	_empty_board.visible = m == null
	if m == null:
		_farewell_btn.visible = false
		return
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

	var wear_txt := " (-%dw)" % m.lifespan_wear_weeks if m.lifespan_wear_weeks > 0 else ""
	_stage_label.text = "%s • %s • Wk %d/%d%s" % [m.species, m.life_stage(), m.age_weeks, m.effective_lifespan_weeks(), wear_txt]
	var old := Retirement.may_retire(m)
	_stage_label.add_theme_color_override("font_color", Color(0.95, 0.62, 0.46) if old else UiSkin.GOLD)
	_farewell_btn.visible = old
	_farewell_btn.text = "RETIRE %s" % m.display_name.to_upper()

	_col_active.text = m.display_name
	_col_rival.text = rival.display_name
	_might_active.text = str(m.might)
	_might_rival.text = str(rival.might)
	_agility_active.text = str(m.agility)
	_agility_rival.text = str(rival.agility)
	_wits_active.text = str(m.wits)
	_wits_rival.text = str(rival.wits)
	_secondary_label.text = "Vigor %d   Guard %d   Will %d" % [m.vigor, m.guard_stat, m.will_stat]

	_tired_label.text = "Tiredness: %d%s" % [m.tiredness, "  [OVERWORK!]" if m.tiredness >= TrainingConfig.OVERWORK_TIRED_THRESHOLD else ""]
	_tired_bar.value = float(m.tiredness)

	_stress_label.text = "Stress: %d%s" % [m.stress, "  [HIGH!]" if m.stress >= TrainingConfig.HIGH_STRESS_THRESHOLD else ""]
	_stress_bar.value = float(m.stress)

	var obey_pct := int(round(float(m.order_obedience_profile()["chance"]) * 100.0))
	_bond_label.text = "Bond: %d  (great %d%% | orders %d%%)" % [m.bond, m.great_week_percent(), obey_pct]
	_bond_bar.value = float(m.bond)

	_traits_label.text = "Traits: %s" % (", ".join(m.traits) if not m.traits.is_empty() else "None yet")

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

	var fav_food := m.favorite_food_id()
	var food_labels := {
		"plain": "Plain, free",
		"meat": "Meat, 20c: +3 train",
		"berries": "Berries, 15c: -tired, +bond",
	}
	for key in _food_btns.keys():
		var f_key := str(key)
		var f_btn: Button = _food_btns[key]
		var txt := str(food_labels[f_key])
		if f_key == fav_food:
			txt += " (Fav)"
		f_btn.text = txt
		_apply_toggle_style(f_btn, f_key == state.selected_food)

	# Update Drill Level & live Pair Bonus tags on the 7 action buttons.
	for act_id in _action_sub_labels.keys():
		var a_key := str(act_id)
		var sub_lbl: Label = _action_sub_labels[a_key]
		var act_def: Dictionary = WeekResolver.ACTIONS[a_key]
		var drill_key := str(act_def.get("drill_key", ""))
		var partners := state.station_partner_names(a_key, state.active_monster_id)
		var has_pair := (not partners.is_empty()) and ((not drill_key.is_empty()) or a_key == "play")
		if has_pair:
			sub_lbl.text = "Pair w/ %s!" % partners[0]
			sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
		elif not drill_key.is_empty():
			sub_lbl.text = "%s • Lv%d" % [str(_action_base_subs[a_key]), m.drill_level(drill_key)]
			sub_lbl.add_theme_color_override("font_color", UiSkin.TEXT)
		else:
			sub_lbl.text = str(_action_base_subs[a_key])
			sub_lbl.add_theme_color_override("font_color", UiSkin.TEXT)

	_refresh_preview_line(state)
	_sync_action_buttons_enabled()


func _refresh_preview_line(state: GameState) -> void:
	if not _preview_label:
		return
	var m := state.get_active_monster()
	if _hovered_action_id.is_empty() or not WeekResolver.ACTIONS.has(_hovered_action_id):
		var fav := m.favorite_food_id().capitalize()
		_preview_label.text = "Hover an action for exact gains & risks  •  %s loves %s  •  Pair 2 monsters at one station for a Buddy Bonus!" % [m.display_name, fav]
		_preview_label.add_theme_color_override("font_color", UiSkin.SOFT)
		return

	var prev := state.preview_week_action(_hovered_action_id)
	if not bool(prev.get("ok", false)):
		return

	var parts: Array[String] = []
	var lbl := str(prev["label"])
	if bool(prev["is_training"]):
		var pk := str(prev["primary"]).capitalize()
		var gain_str := "+%d..%d %s" % [int(prev["min_gain"]), int(prev["max_gain"]), pk]
		if int(prev["min_gain"]) == int(prev["max_gain"]):
			gain_str = "+%d %s" % [int(prev["min_gain"]), pk]
		parts.append("%s (Lv.%d): %s" % [lbl, int(prev["drill_level"]), gain_str])
		var sk := str(prev["secondary"])
		if not sk.is_empty() and int(prev["secondary_gain"]) > 0:
			parts.append("+%d %s" % [int(prev["secondary_gain"]), sk.capitalize()])
		var pen := str(prev["penalty"])
		if not pen.is_empty() and int(prev["penalty_amount"]) > 0:
			parts.append("-%d %s" % [int(prev["penalty_amount"]), pen.capitalize()])
	else:
		var care_txt := "%s:" % lbl
		if int(prev["bond_delta"]) != 0:
			care_txt += " %+d Bond" % int(prev["bond_delta"])
		var sk2 := str(prev["secondary"])
		if not sk2.is_empty() and int(prev["secondary_gain"]) > 0:
			care_txt += ", +%d %s" % [int(prev["secondary_gain"]), sk2.capitalize()]
		parts.append(care_txt)

	parts.append("Tired %+d  Stress %+d" % [int(prev["tiredness_delta"]), int(prev["stress_delta"])])
	if bool(prev["is_training"]):
		parts.append("Great %d%%" % int(prev["great_week_percent"]))

	var tags: Array[String] = []
	if bool(prev["pair_bonus"]):
		var p_list: Array = prev["pair_partners"]
		tags.append("PAIR w/ %s!" % ", ".join(p_list))
	if bool(prev["favorite_food"]):
		tags.append("Loved Food")
	if bool(prev["overworked"]):
		tags.append("OVERWORKED: gains cut & +wear!")
	elif bool(prev["stale_routine"]):
		tags.append("Stale Routine (+8 Stress)")
	if bool(prev["used_fallback_food"]):
		tags.append("Low coins -> Plain")

	var text := "  |  ".join(parts)
	if not tags.is_empty():
		text += "  [" + " • ".join(tags) + "]"
	_preview_label.text = text

	if bool(prev["overworked"]):
		_preview_label.add_theme_color_override("font_color", Color(0.98, 0.56, 0.42))
	elif bool(prev["pair_bonus"]):
		_preview_label.add_theme_color_override("font_color", Color(1.0, 0.89, 0.48))
	else:
		_preview_label.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78))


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
	_build_city_button(root)
	_build_controls_legend(root)
	_build_toast(root)
	_build_empty_board(root)


func _build_empty_board(root: Control) -> void:
	_empty_board = _board(root, Vector2(0.5, 1.0), Rect2(360, 560, 560, 130), 18)
	_empty_board.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_empty_board.add_child(v)
	for line in [["It is quiet here", 26, Color(0.98, 0.92, 0.74)], ["Nobody lives on your ranch now. The Lab will give you a creature for free.", 16, UiSkin.TEXT]]:
		var l := _label(line[0], line[1], line[2], line[1] > 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var btn := _button("GO TO THE LAB", 17)
	btn.add_theme_font_override("font", UiSkin.BOLD)
	btn.custom_minimum_size = Vector2(240, 38)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_apply_toggle_style(btn, true)
	btn.pressed.connect(func() -> void: lab_requested.emit())
	v.add_child(btn)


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
	rule.custom_minimum_size = Vector2(0, 6)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func() -> void:
		var mid := Vector2(rule.size.x * 0.5, 3.0)
		rule.draw_line(Vector2(0, 3.0), Vector2(rule.size.x, 3.0), UiSkin.BRONZE.darkened(0.2), 1.0)
		rule.draw_colored_polygon(PackedVector2Array([mid + Vector2(-5, 0), mid + Vector2(0, -3.0), mid + Vector2(5, 0), mid + Vector2(0, 3.0)]), UiSkin.BRONZE))
	return rule


## The little square that names the key for a button.
func _keycap(key: String) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UiSkin.board(Color(0.14, 0.10, 0.07), 0, false, false))
	cap.custom_minimum_size = Vector2(18, 18)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(key, 12, UiSkin.SOFT)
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
	name_label.custom_minimum_size = Vector2(78, 0)
	grid.add_child(name_label)
	var mine := _label("0", size, Color(1.0, 0.95, 0.83))
	mine.custom_minimum_size = Vector2(58, 0)
	grid.add_child(mine)
	var theirs := _label("0", size, UiSkin.SOFT)
	grid.add_child(theirs)
	return [mine, theirs]


func _build_top_left_panel(root: Control) -> void:
	var panel := _board(root, Vector2.ZERO, Rect2(16, 16, 232, 0), 12)
	_needs_creature.append(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)

	_week_title = _label("WEEK 1 (0/3)", 24, Color(0.98, 0.92, 0.74), true)
	v.add_child(_week_title)
	v.add_child(_rule())
	_coins_label = _label("Coins: 40", 15)
	v.add_child(_coins_label)
	_stage_label = _label("Cragback • Whelp • Wk 1/48", 13, UiSkin.GOLD)
	v.add_child(_stage_label)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 0)
	v.add_child(grid)
	grid.add_child(_label("", 13))
	_col_active = _label("Bramble", 14, UiSkin.GOLD)
	_col_rival = _label("Moss", 14, UiSkin.SOFT)
	grid.add_child(_col_active)
	grid.add_child(_col_rival)
	var might := _stat_row(grid, "Might", 19)
	_might_active = might[0]
	_might_rival = might[1]
	var agility := _stat_row(grid, "Agility", 19)
	_agility_active = agility[0]
	_agility_rival = agility[1]
	var wits := _stat_row(grid, "Wits", 19)
	_wits_active = wits[0]
	_wits_rival = wits[1]

	_secondary_label = _label("Vigor 14   Guard 11   Will 9", 13, UiSkin.SOFT)
	v.add_child(_secondary_label)
	v.add_child(_rule())

	_tired_label = _label("Tiredness: 0", 14)
	v.add_child(_tired_label)
	_tired_bar = _make_bar(Color(0.80, 0.42, 0.20))
	v.add_child(_tired_bar)

	_stress_label = _label("Stress: 0", 14)
	v.add_child(_stress_label)
	_stress_bar = _make_bar(Color(0.68, 0.26, 0.44))
	v.add_child(_stress_bar)

	_bond_label = _label("Bond: 30", 13)
	_bond_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bond_label.custom_minimum_size = Vector2(204, 0)
	v.add_child(_bond_label)
	_bond_bar = _make_bar(Color(0.42, 0.68, 0.34))
	v.add_child(_bond_bar)

	_traits_label = _label("Traits: Ironhide", 13, Color(0.95, 0.86, 0.62))
	_traits_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_traits_label.custom_minimum_size = Vector2(204, 0)
	v.add_child(_traits_label)

	var cup_box := PanelContainer.new()
	cup_box.add_theme_stylebox_override("panel", UiSkin.board(Color(0.78, 0.66, 0.46), 5, false, false))
	var cup_row := HBoxContainer.new()
	cup_box.add_child(cup_row)
	_cup_label = _label("Pebble Cup: in 3 weeks", 14, UiSkin.INK, true)
	_cup_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cup_row.add_child(_cup_label)
	var trophy := TextureRect.new()
	trophy.texture = UiSkin.icon("trophy")
	trophy.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	cup_row.add_child(trophy)
	v.add_child(cup_box)

	# Practice button hangs cleanly under the board.
	var practice_btn := _button("PRACTICE FIGHT", 16)
	practice_btn.add_theme_font_override("font", UiSkin.BOLD)
	practice_btn.custom_minimum_size = Vector2(232, 34)
	var cap := _keycap("P")
	cap.position = Vector2(9, 8)
	practice_btn.add_child(cap)
	practice_btn.pressed.connect(func() -> void: practice_requested.emit())
	root.add_child(practice_btn)
	_needs_creature.append(practice_btn)
	_farewell_btn = _button("RETIRE", 15)
	_farewell_btn.add_theme_font_override("font", UiSkin.BOLD)
	_farewell_btn.custom_minimum_size = Vector2(232, 32)
	_farewell_btn.visible = false
	_farewell_btn.pressed.connect(func() -> void: farewell_requested.emit())
	root.add_child(_farewell_btn)
	var place := func() -> void:
		practice_btn.position = panel.position + Vector2(0, panel.size.y + 8)
		_farewell_btn.position = practice_btn.position + Vector2(0, 42)
	panel.resized.connect(place)
	place.call_deferred()


func _make_bar(fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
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

	for pair in [["whole", "WHOLE"], ["left", "LEFT"], ["right", "RIGHT"]]:
		var btn := _button(pair[1], 13)
		var v_id: String = pair[0]
		btn.pressed.connect(func() -> void: view_requested.emit(v_id))
		h.add_child(btn)
		_view_btns[v_id] = btn

	h.add_child(VSeparator.new())

	_monster_row = HBoxContainer.new()
	_monster_row.add_theme_constant_override("separation", 6)
	h.add_child(_monster_row)
	# In the middle while it fits there, but never over the week board.
	var place := func() -> void: panel.position.x = maxf(256.0, (root.size.x - panel.size.x) * 0.5)
	panel.resized.connect(place)
	root.resized.connect(func() -> void: place.call_deferred())


## A button for each creature on the ranch, in the order they came.
func _add_monster_buttons(state: GameState) -> void:
	for m_id in _monster_btns.keys():
		if not state.monster_order.has(m_id):
			_monster_row.remove_child(_monster_btns[m_id])
			_monster_btns[m_id].queue_free()
			(_monster_row.get_parent().get_parent() as Control).reset_size()
			_monster_btns.erase(m_id)
	for m_id in state.monster_order:
		if _monster_btns.has(m_id):
			continue
		var m: MonsterData = state.monsters[m_id]
		var btn := _button(m.display_name, 15, m.body())
		btn.pressed.connect(func() -> void: monster_selected.emit(m_id))
		_monster_row.add_child(btn)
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
	var panel := _board(root, Vector2(0.5, 1.0), Rect2(32, 534, 1008, 180), 9)
	_needs_creature.append(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)

	_prompt_label = _label("What should Bramble do this week?", 19, Color(0.98, 0.93, 0.78), true)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_prompt_label)

	var food_row := HBoxContainer.new()
	food_row.alignment = BoxContainer.ALIGNMENT_CENTER
	food_row.add_theme_constant_override("separation", 8)
	v.add_child(food_row)
	food_row.add_child(_label("Food this week (F):", 15, UiSkin.SOFT))

	for fpair in [
		["plain", "Plain, free"],
		["meat", "Meat, 20c: +3 train"],
		["berries", "Berries, 15c: -tired, +bond"],
	]:
		var f_id: String = fpair[0]
		var fbtn := _button(fpair[1], 14, f_id)
		fbtn.pressed.connect(func() -> void: food_selected.emit(f_id))
		food_row.add_child(fbtn)
		_food_btns[f_id] = fbtn

	_preview_label = _label("Hover an action to preview gains & risks", 13, UiSkin.SOFT)
	_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_label.clip_text = true
	v.add_child(_preview_label)

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 7)
	v.add_child(act_row)

	var act_specs := [
		["might", "1", "Might", "+Might −Agil", Color(0.45, 0.29, 0.12)],
		["agility", "2", "Agility", "+Agil −Wits", Color(0.40, 0.14, 0.13)],
		["wits", "3", "Wits", "+Wits −Might", Color(0.19, 0.20, 0.38)],
		["water", "4", "Water", "+Vig +Agil", Color(0.15, 0.33, 0.39)],
		["spar", "5", "Spar", "+Grd +Will", Color(0.39, 0.23, 0.18)],
		["rest", "6", "Rest", "tired −50", Color(0.16, 0.26, 0.33)],
		["play", "7", "Play", "+bond −stress", Color(0.22, 0.32, 0.14)],
	]
	for spec in act_specs:
		var act_id: String = spec[0]
		_action_base_subs[act_id] = spec[3]
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(134, 54)
		UiSkin.dress(btn, spec[4])
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", -3)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.set_anchors_preset(Control.PRESET_FULL_RECT)
		var title_lbl := _label("  %s" % spec[2], 18, Color(0.99, 0.94, 0.80), true)
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sub_lbl := _label(spec[3], 12)
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(title_lbl)
		words.add_child(sub_lbl)
		btn.add_child(words)
		var cap := _keycap(spec[1])
		cap.position = Vector2(5, 6)
		btn.add_child(cap)
		btn.pressed.connect(func() -> void: action_requested.emit(act_id))
		btn.mouse_entered.connect(func() -> void: set_preview_action(act_id))
		btn.mouse_exited.connect(func() -> void:
			if _hovered_action_id == act_id:
				set_preview_action("")
		)
		act_row.add_child(btn)
		_action_btns[act_id] = btn
		_action_sub_labels[act_id] = sub_lbl


## Sits between the calendar and the list of controls.
func _build_city_button(root: Control) -> void:
	var btn := _button("GO TO CITY", 17)
	btn.add_theme_font_override("font", UiSkin.BOLD)
	btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn.offset_left = -220
	btn.offset_right = -14
	btn.offset_top = 480
	btn.offset_bottom = 520
	var cap := _keycap("T")
	cap.position = Vector2(9, 10)
	btn.add_child(cap)
	btn.pressed.connect(func() -> void: city_requested.emit())
	root.add_child(btn)


func _build_controls_legend(root: Control) -> void:
	var panel := _board(root, Vector2(1.0, 1.0), Rect2(1060, 534, 208, 178), 11)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)

	for pair in [["1–7", "pick activity"], ["Enter", "skip walk"], ["T", "city"], ["P", "practice fight"], ["Scroll", "zoom"], ["Drag/arrows", "move"], ["C / V / Space", "views"], ["Esc", "menu, new game"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(_label(pair[0] + ":", 12, UiSkin.GOLD))
		row.add_child(_label(pair[1], 12))
		v.add_child(row)
	_fps_label = _label("60 FPS", 11, Color(0.62, 0.76, 0.52))
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_fps_label)


func _build_toast(root: Control) -> void:
	_toast_panel = _board(root, Vector2(0.5, 0.0), Rect2(335, 58, 610, 48), 8)
	_toast_panel.visible = false
	_toast_label = _label("", 15, Color(0.99, 0.94, 0.80))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)
