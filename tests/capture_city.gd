extends SceneTree
## Opens the real game, visits the 3D city by day and on a cup night, and saves
## pictures. Needs a window. The parts are independent, so run them side by side:
## godot --path . -s tests/capture_city.gd -- <folder> <day|menus|lab|night|speed>

var _main: Node
var _dir := "user://city"
var _part := "day"
var _failed := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_dir = args[0]
	if args.size() > 1:
		_part = args[1]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _wait(20)
	if _part in ["night", "speed"]:
		_main.state.week = 4
	await call("_part_" + _part)
	print("CITY_%s failed=%d" % [_part.to_upper(), _failed])
	quit(0 if _failed == 0 else 1)


func _part_day() -> void:
	_press(KEY_T)
	await _seconds(0.72)
	await _save("day_trip")
	await _arrived()
	_expect(not _main.hud.visible, "the ranch menus are hidden in the city")
	await _save("day")
	_point(Vector2(735, 200), false)
	await _seconds(0.3)
	await _save("day_hover_arena")
	_point(Vector2(20, 400), false)
	await _seconds(0.3)
	for figure in _main.city._map._figures.values():
		if not is_zero_approx(figure.position.y):
			_expect(false, "a place settles back after being pointed at")
	_press(KEY_ESCAPE)
	await _seconds(2.0)
	_expect(not _main.city.is_open() and _main.hud.visible, "Esc goes back to the ranch")
	await _save("day_back")


func _part_menus() -> void:
	_press(KEY_T)
	await _arrived()
	_point(Vector2(1040, 440), true)
	await _seconds(0.3)
	await _seconds(0.9)
	await _save("menu_hall")
	_press(KEY_1)
	await _seconds(0.3)
	await _save("menu_market")
	_main.city.food_selected.emit("berries")
	_expect(_main.state.selected_food == "berries", "food picked in the city reaches the game")
	var week: int = _main.state.week
	_press(KEY_2)
	await _seconds(0.3)
	_expect(_main.state.week == week and not _main._is_any_busy(), "city keys do not start ranch training")
	_press(KEY_ESCAPE)
	_expect(_main.city.is_open(), "Esc closes the menu before leaving the city")
	await _seconds(1.5)
	_point(Vector2(508, 630), true)
	await _seconds(0.3)
	_expect(_main.city._hint.visible, "a closed place says so")
	await _save("menu_closed")
	# A drag over a building moves the view and opens nothing.
	_button(Vector2(1040, 440), true)
	for i in range(6):
		var move := InputEventMouseMotion.new()
		move.position = Vector2(1040 - i * 20, 440)
		move.relative = Vector2(-20, 0)
		root.push_input(move, true)
	_button(Vector2(940, 440), false)
	_expect(_main.city._menu_place.is_empty() and _main.city._map._wanted_pan.x > 1.0, "dragging moves the view and opens no menu")


## Buying three at the Lab, two of them alike, and how the full ranch looks.
func _part_lab() -> void:
	_main.state.coins = 70
	_main.state.gifts.append({"from": "Old Moss", "stats": {"might": 9, "guard": 6}, "bond": 12, "trait": "Devoted", "generation": 2})
	_press(KEY_T)
	await _arrived()
	await _save("lab_outside")
	_press(KEY_5)
	await _seconds(1.2)
	await _save("lab_menu")
	_main.city._buy("Cragback")
	await _seconds(0.3)
	var state: GameState = _main.state
	_expect(state.monster_order.size() == 4 and state.get_active_monster().display_name == "Thistle" and state.get_active_monster().traits.has("Devoted") and state.gifts.is_empty(), "a second Cragback comes along, with the gift")
	await _save("lab_bought")
	_main.city._buy("Cottage Crab")
	_expect(state.coins == 10 and _click("30") == false, "without coins nobody else can be bought")
	state.coins = 30
	_press(KEY_5)
	await _seconds(0.3)
	_main.city._buy("Grumble Cloud")
	await _seconds(0.5)
	_expect(state.monster_order.size() == 6, "six live on the ranch now")
	state.coins = 99
	_press(KEY_5)
	await _seconds(0.3)
	_expect(_click("30") == false, "and that is all there is room for")
	await _save("lab_full")
	_press(KEY_3)
	await _seconds(1.0)
	await _save("hall")
	_press(KEY_ESCAPE)
	await _seconds(0.3)
	_press(KEY_ESCAPE)
	await _seconds(2.6)
	_expect(_main.creatures.size() == 6 and _main._is_any_busy(), "they walk in along the road")
	await _save("ranch_walk_in")
	await _seconds(6.5)
	_expect(not _main._is_any_busy(), "and reach their places")
	await _save("ranch_home")
	for action in [KEY_5, KEY_6, KEY_7]:
		var week: int = _main.state.week
		for i in range(6):
			_press(action)
		_expect(_main.state.dispatched_count_this_week() == 6, "six can be sent at once")
		if action == KEY_5:
			await _seconds(1.3)
			await _save("ranch_on_the_way")
		_press(KEY_ENTER)
		await _seconds(0.6)
		_expect(_main.state.week == week + 1, "the week ends when all six are done")
		_main.camera.set_view("whole", true)
		await _seconds(0.2)
		await _save("ranch_six_%s" % {KEY_5: "spar", KEY_6: "rest", KEY_7: "play"}[action])


## Clicks the first usable button whose text starts like this.
func _click(text: String) -> bool:
	for btn in _main.city._menu.find_children("*", "Button", true, false):
		if btn.text.begins_with(text) and not btn.disabled and not btn.is_queued_for_deletion():
			btn.pressed.emit()
			return true
	return false


func _part_night() -> void:
	_press(KEY_T)
	await _arrived()
	await _save("night")
	_press(KEY_2)
	await _seconds(0.3)
	await _seconds(0.9)
	await _save("night_arena")


## Run this one alone, or the other parts will slow it down.
func _part_speed() -> void:
	var began := Time.get_ticks_msec()
	_main.city.open(_main.state, true)
	print("CITY_BUILD_MS %d" % (Time.get_ticks_msec() - began))
	await _seconds(1.0)
	var start := Engine.get_frames_drawn()
	await _seconds(4.0)
	print("CITY_FPS %.1f" % ((Engine.get_frames_drawn() - start) / 4.0))


func _arrived() -> void:
	while not _main.city._root.visible or _main.city._trip.visible:
		await process_frame
	await _wait(5)


func _expect(ok: bool, what: String) -> void:
	_failed += 0 if ok else 1
	print("%s: %s" % ["PASS" if ok else "FAIL", what])


func _press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.pressed = down
		root.push_input(e)


func _point(p: Vector2, click: bool) -> void:
	var move := InputEventMouseMotion.new()
	move.position = p
	root.push_input(move, true)
	if click:
		_button(p, true)
		_button(p, false)


func _button(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = down
	root.push_input(e, true)


func _wait(frames: int) -> void:
	for i in range(frames):
		await process_frame


func _seconds(time: float) -> void:
	await create_timer(time).timeout


func _save(picture: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(picture + ".png"))
