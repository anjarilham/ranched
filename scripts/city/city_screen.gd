class_name CityScreen
extends CanvasLayer
## The city as the player sees it: the 3D town with its name boards, the
## menu for each place, and the short trip between ranch and city.

signal entered()
signal left()
signal food_selected(food_id: String)
signal practice_requested()
signal creature_bought(species: String)

const TITLE := Color(0.98, 0.92, 0.74)
const PAPER := Color(0.88, 0.78, 0.57)
const TRIP_SECONDS := 1.5

var _state: GameState
var _root: Control
var _map_holder: Control
var _map: CityWorld
var _map_is_night := false
var _signs: Dictionary = {}
## Opened by itself on arrival.
var _first_place := ""
## The back room of the Lab.
var waking: WakingScreen
## The room beside it, where two become one.
var combining: CombiningScreen
## A file to wake once the city is reached.
var _brought := ""
var _header: Label
var _coins: Label
var _hint: PanelContainer
var _hint_label: Label
var _menu: PanelContainer
## The species whose tile is picked in the Lab.
var _lab_pick := "Cragback"
var _menu_place := ""
var _hovered := ""
var _pressed_at := Vector2.INF
var _dragging := false
var _trip: Control
var _trip_time := -1.0
var _trip_home := false
var _trip_switched := false


func _ready() -> void:
	layer = 10
	visible = false
	_root = Control.new()
	_root.theme = UiSkin.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_map_input)
	_root.mouse_exited.connect(func() -> void: _hover(""))
	add_child(_root)

	_map_holder = Control.new()
	_map_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_map_holder)
	_build_frame()

	_trip = Control.new()
	_trip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_trip.mouse_filter = Control.MOUSE_FILTER_STOP
	_trip.visible = false
	_trip.draw.connect(_draw_trip)
	add_child(_trip)

	waking = WakingScreen.new()
	waking.closed.connect(_on_waking_closed)
	add_child(waking)
	combining = CombiningScreen.new()
	combining.closed.connect(_on_waking_closed)
	add_child(combining)


func is_open() -> bool:
	return visible


## Sets off for the city. `entered` fires once the map covers the ranch.
func open(state: GameState, instant: bool = false, place: String = "") -> void:
	if visible:
		return
	_first_place = place
	_state = state
	visible = true
	_root.visible = false
	_start_trip(false, instant)


func close(instant: bool = false) -> void:
	if not visible or _trip.visible:
		return
	_close_menu()
	_start_trip(true, instant)


## Clears the town away, so that the next visit shows another game's city.
func forget() -> void:
	if _map:
		_map.queue_free()
		_map = null
	for board in _signs.values():
		(board as Control).queue_free()
	_signs.clear()


## Makes room for a fight in the arena, then takes the view back.
func step_aside(aside: bool) -> void:
	visible = not aside
	_map.visible = not aside
	_map.process_mode = Node.PROCESS_MODE_DISABLED if aside else Node.PROCESS_MODE_INHERIT
	if not aside:
		_map.camera.make_current()


## A file for the Lab, straight to the room where it is woken.
func bring(path: String) -> void:
	if waking.visible:
		waking.take(path)
	elif not visible or (_trip.visible and not _trip_home):
		_brought = path
	elif not _trip.visible and not combining.visible:
		_open_waking(path)


func _open_waking(path: String = "") -> void:
	_leave_town()
	waking.open(_state, path)


func _open_combining() -> void:
	_leave_town()
	combining.open(_state)


func _leave_town() -> void:
	_close_menu()
	_root.visible = false
	_map.visible = false
	_map.process_mode = Node.PROCESS_MODE_DISABLED


func _on_waking_closed() -> void:
	_map.visible = true
	_map.process_mode = Node.PROCESS_MODE_INHERIT
	_map.camera.make_current()
	_root.visible = true
	_refresh_frame()
	open_place("lab")


func open_place(id: String) -> void:
	if not CityLayout.PLACES.has(id):
		return
	var info: Dictionary = CityLayout.PLACES[id]
	if id == "road":
		close()
		return
	_close_menu()
	if not bool(info["open"]):
		_say("%s is closed for now. Come back another season." % info["name"])
		return
	_menu_place = id
	_map.pick(id)
	_map.focus(id, -1.0 if _menu_on_left(id) else 1.0)
	_build_menu(id)


# ------------------------------------------------------------------ the map and its frame

func _arrive() -> void:
	var night := _state.weeks_until_next_cup() == 0
	if _map == null or night != _map_is_night:
		forget()
		_map = CityWorld.new()
		_map_is_night = night
		add_child(_map)
		_map.build(night)
		_build_signs()
		_fill_lab_yard()
	_map.visible = true
	_map.process_mode = Node.PROCESS_MODE_INHERIT
	_map.camera.make_current()
	_hovered = ""
	_refresh_frame()
	_root.visible = true
	entered.emit()


## A few of the Lab's creatures play outside it.
func _fill_lab_yard() -> void:
	for body in CityLayout.LAB_YARD:
		var rig := CreatureRig.new()
		_map.add_child(rig)
		rig.setup(body, "", body, _map.mats, CityLayout.at(CityLayout.LAB_YARD[body]))
		rig.scale *= CityLayout.YARD_SIZE
		rig.mood = "happy" if body != "grumble_cloud" else "calm"
		rig.name_label.visible = false


func _build_signs() -> void:
	for id in CityLayout.PLACES:
		var info: Dictionary = CityLayout.PLACES[id]
		var is_open: bool = info["open"]
		var board := PanelContainer.new()
		board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 7)
		board.add_child(row)
		if is_open:
			row.add_child(_label(info["key"], 15, UiSkin.GOLD))
		row.add_child(_label(info["name"], 19 if is_open else 14, TITLE if is_open else UiSkin.TEXT, is_open))
		if not is_open:
			row.add_child(_label("closed", 13, Color(0.95, 0.60, 0.44)))
		_map_holder.add_child(board)
		_signs[id] = board
		_dress_sign(id, false)


func _seat_sign(id: String) -> void:
	var board: Control = _signs[id]
	board.position = (_map.sign_spot(id) - board.size * 0.5).round()


func _dress_sign(id: String, lit: bool) -> void:
	var is_open: bool = CityLayout.PLACES[id]["open"]
	var box := UiSkin.board(UiSkin.PICKED if lit else (UiSkin.WOOD if is_open else Color(0.15, 0.12, 0.10)), 4, lit, false)
	box.content_margin_left = 11
	box.content_margin_right = 11
	box.content_margin_top = 1
	box.content_margin_bottom = 2
	(_signs[id] as PanelContainer).add_theme_stylebox_override("panel", box)


func _build_frame() -> void:
	var head := PanelContainer.new()
	head.position = Vector2(18, 18)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, 14))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	head.add_child(v)
	v.add_child(_label(CityLayout.CITY_NAME.to_upper(), 27, TITLE, true))
	_header = _label("", 15, UiSkin.SOFT)
	v.add_child(_header)
	_coins = _label("", 16)
	v.add_child(_coins)
	_root.add_child(head)

	_hint = PanelContainer.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, 10))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = 14
	_hint_label = _label("", 16)
	_hint.add_child(_hint_label)
	_hint.visible = false
	_root.add_child(_hint)

	var home := Button.new()
	home.text = "BACK TO RANCH   (Esc)"
	home.focus_mode = Control.FOCUS_NONE
	home.add_theme_font_override("font", UiSkin.BOLD)
	home.add_theme_font_size_override("font_size", 16)
	home.custom_minimum_size = Vector2(206, 38)
	UiSkin.dress(home, UiSkin.PLAIN)
	home.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	home.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	home.offset_right = -18
	home.offset_left = -224
	home.offset_top = 18
	home.pressed.connect(func() -> void: close())
	_root.add_child(home)


func _refresh_frame() -> void:
	_header.text = "Week %d%s" % [_state.week, ", the night of the %s" % _state.next_cup()["name"] if _map_is_night else ""]
	_coins.text = "Coins: %d" % _state.coins
	_hint.visible = false


func _say(text: String) -> void:
	_hint_label.text = text
	_hint.visible = true
	_hint.reset_size()
	_hint.modulate.a = 1.0
	if _hint.has_meta("fade"):
		(_hint.get_meta("fade") as Tween).kill()
	var fade := create_tween()
	fade.tween_interval(3.0)
	fade.tween_property(_hint, "modulate:a", 0.0, 0.5)
	_hint.set_meta("fade", fade)


# ------------------------------------------------------------------ input

func _on_map_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _pressed_at != Vector2.INF and (_dragging or event.position.distance_to(_pressed_at) > 7.0):
			_dragging = true
			_map.drag(event.relative)
		else:
			_hover(_map.place_at(event.position))
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_map.zoom_by(-0.07)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_map.zoom_by(0.07)
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_pressed_at = event.position
			_dragging = false
		elif event.button_index == MOUSE_BUTTON_LEFT:
			# A press that turned into a drag moves the view and picks nothing.
			if _pressed_at != Vector2.INF and not _dragging:
				var id := _map.place_at(event.position)
				if id.is_empty():
					_close_menu()
				else:
					open_place(id)
			_pressed_at = Vector2.INF
			_dragging = false


func _hover(id: String) -> void:
	if _map == null or id == _hovered:
		return
	if _signs.has(_hovered):
		_dress_sign(_hovered, false)
	_hovered = id
	if _signs.has(id):
		_dress_sign(id, true)
	_map.pick(id if not id.is_empty() else _menu_place)
	_root.mouse_default_cursor_shape = Control.CURSOR_ARROW if id.is_empty() else Control.CURSOR_POINTING_HAND


## Runs before the ranch's own keys, and keeps every key while the city is open.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or _trip.visible:
		return
	var key := (event as InputEventKey).keycode
	if key == KEY_ESCAPE and not _menu_place.is_empty():
		_close_menu()
	elif key == KEY_ESCAPE or key == KEY_T:
		close()
	else:
		for id in CityLayout.PLACES:
			if str(CityLayout.PLACES[id].get("key", "")) == OS.get_keycode_string(key):
				open_place(id)


# ------------------------------------------------------------------ menus

func _label(text: String, size: int = 15, color: Color = UiSkin.TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", UiSkin.BOLD)
	return l


func _words(text: String, color: Color = UiSkin.TEXT, size: int = 16) -> Label:
	var l := _label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(330, 0)
	return l


func _close_menu() -> void:
	if _menu:
		_menu.queue_free()
		_menu = null
	_menu_place = ""
	if _map:
		_map.pick(_hovered)
		_map.focus("")


func _menu_on_left(id: String) -> bool:
	return (CityLayout.PLACES[id]["spot"] as Vector2).x > 640.0


func _build_menu(id: String) -> void:
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, 20))
	_root.add_child(_menu)
	# Opens on the far side, so the place itself stays in view.
	var on_left := _menu_on_left(id)
	_menu.anchor_top = 0.5
	_menu.anchor_bottom = 0.5
	_menu.anchor_left = 0.0 if on_left else 1.0
	_menu.anchor_right = _menu.anchor_left
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.grow_horizontal = Control.GROW_DIRECTION_END if on_left else Control.GROW_DIRECTION_BEGIN
	_menu.offset_left = 34 if on_left else -34
	_menu.offset_right = _menu.offset_left
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	_menu.add_child(v)
	v.add_child(_label(CityLayout.PLACES[id]["name"], 27, TITLE, true))
	match id:
		"market":
			_fill_market(v)
		"arena":
			_fill_arena(v)
		"hall":
			_fill_hall(v)
		"lab":
			_fill_lab(v)
	var done := Button.new()
	done.text = "Leave"
	done.focus_mode = Control.FOCUS_NONE
	done.add_theme_font_size_override("font_size", 17)
	done.custom_minimum_size = Vector2(0, 34)
	UiSkin.dress(done, UiSkin.PLAIN)
	done.pressed.connect(_close_menu)
	v.add_child(done)
	_menu.modulate.a = 0.0
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.15)


func _fill_market(v: VBoxContainer) -> void:
	var mine := _state.get_active_monster()
	v.add_child(_words("Choose what %s eats this week. You pay when the week is played." % (mine.display_name if mine else "your next creature"), UiSkin.SOFT))
	for food_id in WeekResolver.FOODS:
		var food: Dictionary = WeekResolver.FOODS[food_id]
		var chosen: bool = food_id == _state.selected_food
		var btn := Button.new()
		btn.text = str(food["label"])
		btn.icon = UiSkin.icon(food_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 42)
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_constant_override("h_separation", 10)
		UiSkin.dress(btn, UiSkin.PICKED if chosen else UiSkin.PLAIN, chosen)
		var id: String = food_id
		btn.pressed.connect(func() -> void:
			food_selected.emit(id)
			open_place("market"))
		v.add_child(btn)
	if int(WeekResolver.FOODS[_state.selected_food].get("cost", 0)) > _state.coins:
		v.add_child(_words("You can't afford that yet, so it will be plain food instead.", Color(0.93, 0.58, 0.42), 15))


func _fill_arena(v: VBoxContainer) -> void:
	var cup := _state.next_cup()
	var weeks := _state.weeks_until_next_cup()
	var mine := _state.get_active_monster()
	var rival := _state.rival
	v.add_child(_words("%s: %s" % [cup["name"], "this week!" if weeks == 0 else "in %d week%s" % [weeks, "" if weeks == 1 else "s"]], UiSkin.GOLD, 19))
	v.add_child(_words("Word in the stands is that %s will be the one to beat." % rival.display_name, UiSkin.SOFT))
	if mine == null:
		v.add_child(_words("You have nobody to send into the ring. The Lab can help.", UiSkin.SOFT))
		return
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 34)
	v.add_child(grid)
	for head in [["", UiSkin.SOFT], [mine.display_name, UiSkin.GOLD], [rival.display_name, UiSkin.SOFT]]:
		grid.add_child(_label(head[0], 16, head[1]))
	for row in [["Might", mine.might, rival.might], ["Agility", mine.agility, rival.agility], ["Wits", mine.wits, rival.wits]]:
		grid.add_child(_label(row[0], 20))
		grid.add_child(_label(str(row[1]), 20, Color(0.66, 0.84, 0.50) if row[1] >= row[2] else Color(0.93, 0.58, 0.42)))
		grid.add_child(_label(str(row[2]), 20, UiSkin.SOFT))
	var fight := Button.new()
	fight.text = "Practice fight"
	fight.focus_mode = Control.FOCUS_NONE
	fight.custom_minimum_size = Vector2(0, 42)
	fight.add_theme_font_override("font", UiSkin.BOLD)
	fight.add_theme_font_size_override("font_size", 19)
	UiSkin.dress(fight, UiSkin.PICKED, true)
	fight.pressed.connect(func() -> void: practice_requested.emit())
	v.add_child(fight)
	v.add_child(_words("Practice costs nothing. Cup fights are not open yet.", UiSkin.SOFT, 15))


func _fill_hall(v: VBoxContainer) -> void:
	if not _state.monster_order.is_empty():
		v.add_child(_words("Yours:", UiSkin.GOLD, 18))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	v.add_child(grid)
	for id in _state.monster_order:
		var m: MonsterData = _state.monsters[id]
		grid.add_child(_creature_row(m.species, m.display_name, [m.species + (" in new colours" if m.mixed_with != "" else ""), m.personality.to_lower()]))
	v.add_child(_words("Remembered:", UiSkin.GOLD, 18))
	if _state.remembered.is_empty():
		v.add_child(_words("Nobody has retired yet. Those who do are honoured here.", UiSkin.SOFT, 15))
		return
	var old := GridContainer.new()
	old.columns = 2
	old.add_theme_constant_override("h_separation", 20)
	v.add_child(old)
	var latest := _state.remembered.slice(-6)
	latest.reverse()
	for r in latest:
		old.add_child(_creature_row(r["species"], r["name"], [r["species"], "%d good weeks" % r["weeks"]]))
	if _state.remembered.size() > latest.size():
		v.add_child(_words("and %d before them." % (_state.remembered.size() - latest.size()), UiSkin.SOFT, 15))


func _fill_lab(v: VBoxContainer) -> void:
	var full := _state.monster_order.size() >= Lab.MAX_CREATURES
	var price := _state.creature_price()
	if full:
		v.add_child(_words("Your ranch is full: %d creatures live there." % Lab.MAX_CREATURES, UiSkin.SOFT))
	elif price == 0:
		v.add_child(_words("Nobody on your ranch? Take one with you, for free.", UiSkin.GOLD, 18))
	else:
		v.add_child(_words("Young creatures, healthy and ready to learn.", UiSkin.SOFT))
	# One tile for each species, so that there is room for many more.
	var shelf := GridContainer.new()
	shelf.columns = 5
	shelf.add_theme_constant_override("h_separation", 6)
	shelf.add_theme_constant_override("v_separation", 6)
	v.add_child(shelf)
	for species in Lab.STOCK:
		var tile := Button.new()
		tile.icon = UiSkin.icon(SpeciesCatalog.SPECIES[species]["body"])
		tile.expand_icon = true
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.tooltip_text = species
		tile.focus_mode = Control.FOCUS_NONE
		tile.custom_minimum_size = Vector2(84, 60)
		UiSkin.dress(tile, UiSkin.PICKED if species == _lab_pick else UiSkin.PLAIN, species == _lab_pick)
		tile.pressed.connect(_pick_species.bind(species))
		shelf.add_child(tile)
	v.add_child(_creature_row(_lab_pick, _lab_pick, [Lab.STOCK[_lab_pick]["note"]]))
	var can := not full and _state.coins >= price
	var buy := Button.new()
	buy.text = "Take it home for " + ("free" if price == 0 else "%d coins" % price)
	buy.focus_mode = Control.FOCUS_NONE
	buy.disabled = not can
	buy.custom_minimum_size = Vector2(0, 42)
	buy.add_theme_font_override("font", UiSkin.BOLD)
	buy.add_theme_font_size_override("font_size", 18)
	UiSkin.dress(buy, UiSkin.PICKED if can else UiSkin.PLAIN, can)
	buy.modulate = Color.WHITE if can else Color(0.62, 0.60, 0.58)
	buy.pressed.connect(func() -> void: _buy(_lab_pick))
	v.add_child(buy)
	var rooms := HBoxContainer.new()
	rooms.add_theme_constant_override("separation", 10)
	v.add_child(rooms)
	for room in [["Wake one from a file", _open_waking, true], ["Combine two", _open_combining, _state.monster_order.size() >= 2]]:
		var btn := Button.new()
		btn.text = room[0]
		btn.disabled = not room[2]
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.add_theme_font_override("font", UiSkin.BOLD)
		btn.add_theme_font_size_override("font_size", 18)
		UiSkin.dress(btn, UiSkin.PICKED if room[2] else UiSkin.PLAIN, room[2])
		btn.modulate = Color.WHITE if room[2] else Color(0.62, 0.60, 0.58)
		btn.pressed.connect(room[1])
		rooms.add_child(btn)
	if not _state.gifts.is_empty():
		var gift: Dictionary = _state.gifts[0]
		v.add_child(_words("The gift of %s waits for the next one: %s." % [gift["from"], Retirement.describe(gift)], UiSkin.GOLD))


func _pick_species(species: String) -> void:
	_lab_pick = species
	open_place("lab")


func _buy(species: String) -> void:
	var before := _state.monster_order.size()
	var gift: Dictionary = {} if _state.gifts.is_empty() else _state.gifts[0]
	creature_bought.emit(species)
	if _state.monster_order.size() == before:
		return
	_refresh_frame()
	open_place("lab")
	var who := _state.get_active_monster().display_name
	_say("%s is on the way to your ranch%s!" % [who, "" if gift.is_empty() else ", with the gift of " + gift["from"]])


func _creature_row(species: String, title: String, about: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var face := TextureRect.new()
	face.texture = UiSkin.icon(SpeciesCatalog.get_profile(species)["body"])
	face.custom_minimum_size = Vector2(40, 40)
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", -3)
	lines.add_child(_label(title, 18, UiSkin.GOLD))
	for line in about:
		lines.add_child(_label(line, 15))
	row.add_child(lines)
	return row


# ------------------------------------------------------------------ the trip

func _start_trip(home: bool, instant: bool) -> void:
	_trip_home = home
	_trip_switched = false
	_trip_time = 0.0
	_trip.visible = true
	if instant:
		_switch_sides()
		_end_trip()


func _switch_sides() -> void:
	_trip_switched = true
	if _trip_home:
		_root.visible = false
		_map.visible = false
		_map.process_mode = Node.PROCESS_MODE_DISABLED
		left.emit()
	else:
		_arrive()


func _end_trip() -> void:
	_trip_time = -1.0
	_trip.visible = false
	if _trip_home:
		visible = false
	elif _brought != "":
		var path := _brought
		_brought = ""
		_open_waking(path)
	elif _first_place != "":
		open_place(_first_place)


func _process(delta: float) -> void:
	if _root.visible:
		for id in _signs:
			_seat_sign(id)
	if _trip_time < 0.0:
		return
	# Building the city takes a moment; that pause should not skip the trip.
	_trip_time += minf(delta, 0.05)
	if not _trip_switched and _trip_time > TRIP_SECONDS * 0.4:
		_switch_sides()
	if _trip_time >= TRIP_SECONDS:
		_end_trip()
	_trip.queue_redraw()


## A parchment sweeps over, the creature trots along the road, and it sweeps off.
func _draw_trip() -> void:
	var size := _trip.size
	var t := _trip_time / TRIP_SECONDS
	var left_edge := lerpf(-80.0, size.x + 80.0, smoothstep(0.74, 1.0, t))
	var right_edge := lerpf(-80.0, size.x + 80.0, smoothstep(0.0, 0.26, t))
	# Any thinner and the two ragged edges would cross.
	if right_edge - left_edge < 40.0:
		return
	var sheet := PackedVector2Array()
	for i in range(25):
		sheet.append(Vector2(left_edge + sin(i * 2.1) * 9.0 + sin(i * 5.3) * 5.0, lerpf(-20.0, size.y + 20.0, i / 24.0)))
	for i in range(24, -1, -1):
		sheet.append(Vector2(right_edge + sin(i * 1.7) * 9.0 + sin(i * 4.7) * 5.0, lerpf(-20.0, size.y + 20.0, i / 24.0)))
	_trip.draw_colored_polygon(sheet, PAPER)
	sheet.append(sheet[0])
	_trip.draw_polyline(sheet, Color(0.45, 0.30, 0.16), 5.0, true)
	if t < 0.2 or t > 0.8:
		return
	var ink := Color(0.33, 0.20, 0.10, smoothstep(0.2, 0.28, t) * (1.0 - smoothstep(0.72, 0.8, t)))
	var mid := size * 0.5
	_draw_country(mid, ink)
	var road := func(u: float) -> Vector2: return mid + Vector2(lerpf(-230, 230, u), sin(u * TAU) * 34.0)
	for i in range(1, 24):
		_trip.draw_circle(road.call(i / 24.0), 3.0, Color(ink, ink.a * 0.7))
	_text(mid + Vector2(-300, 70), "The Ranch", ink)
	_text(mid + Vector2(300, 70), CityLayout.CITY_NAME, ink)
	_draw_roofs(mid + Vector2(-300, 20), [[0, 46, 34]], ink)
	_draw_roofs(mid + Vector2(300, 20), [[-34, 26, 30], [0, 28, 52], [34, 26, 36]], ink)
	var u := smoothstep(0.24, 0.76, t)
	var spot: Vector2 = road.call(1.0 - u if _trip_home else u) - Vector2(0, 30 + absf(sin(t * 34.0)) * 9.0)
	_trip.draw_circle(spot, 25, Color(UiSkin.WOOD, ink.a))
	_trip.draw_arc(spot, 25, 0, TAU, 40, Color(UiSkin.GOLD, ink.a), 2.5, true)
	_trip.draw_texture_rect(UiSkin.icon(_state.get_active_monster().body() if _state.get_active_monster() else "camera"), Rect2(spot - Vector2(17, 17), Vector2(34, 34)), false, Color(1, 1, 1, ink.a))


## Hills, pines and a stream sketched around the road, inside a double border.
func _draw_country(mid: Vector2, ink: Color) -> void:
	var faint := Color(ink, ink.a * 0.45)
	var frame := Rect2(Vector2(46, 46), _trip.size - Vector2(92, 92))
	_trip.draw_rect(frame, faint, false, 3.0)
	_trip.draw_rect(frame.grow(-8), faint, false, 1.2)
	for hill in [[-420, -130, 70], [-345, -118, 50], [60, -165, 84], [150, -150, 58], [400, -140, 64], [-190, 190, 60], [-120, 200, 44], [330, 205, 72]]:
		var c := mid + Vector2(hill[0], hill[1])
		var r: float = hill[2]
		_trip.draw_arc(c, r, PI * 1.12, PI * 1.88, 20, faint, 2.5, true)
		for k in range(4):
			var q := c + Vector2.from_angle(PI * (1.62 + k * 0.055)) * r
			_trip.draw_line(q, q + Vector2(-4, 12), faint, 1.5, true)
	for tree in [[-500, 60], [-470, 76], [-440, 58], [-60, 130], [-30, 142], [190, 120], [470, 40], [500, 58], [-250, -150], [-222, -138], [250, -190], [-400, 170], [110, 190]]:
		var c := mid + Vector2(tree[0], tree[1])
		for k in range(3):
			var w := 11.0 - k * 2.6
			_trip.draw_polyline(PackedVector2Array([c + Vector2(-w, -k * 9), c + Vector2(0, -13 - k * 9), c + Vector2(w, -k * 9)]), faint, 2.0, true)
		_trip.draw_line(c, c + Vector2(0, 7), faint, 2.0)
	for side in [-9.0, 9.0]:
		var bank := PackedVector2Array()
		for i in range(30):
			var y := lerpf(54.0, _trip.size.y - 54.0, i / 29.0)
			bank.append(Vector2(mid.x - 20 + sin(y * 0.014) * 34.0 + side, y))
		_trip.draw_polyline(bank, faint, 2.0, true)


func _text(at: Vector2, words: String, ink: Color) -> void:
	_trip.draw_string(UiSkin.BOLD, at - Vector2(120, 0), words, HORIZONTAL_ALIGNMENT_CENTER, 240, 26, ink)


func _draw_roofs(at: Vector2, houses: Array, ink: Color) -> void:
	for h in houses:
		var w: float = h[1]
		var tall: float = h[2]
		var x: float = at.x + h[0]
		_trip.draw_polyline(PackedVector2Array([Vector2(x - w * 0.5, at.y), Vector2(x - w * 0.5, at.y - tall * 0.6), Vector2(x, at.y - tall), Vector2(x + w * 0.5, at.y - tall * 0.6), Vector2(x + w * 0.5, at.y), Vector2(x - w * 0.5, at.y)]), ink, 3.0, true)
