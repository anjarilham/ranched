extends SceneTree
## Opens the real game, visits the 3D city by day and on a cup night, and saves
## pictures. Needs a window. The parts are independent, so run them side by side:
## godot --path . -s tests/capture_city.gd -- <folder> <day|menus|lab|waking|combining|combining_six|night|speed>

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


## Files dropped on the ranch and in the city: one that cannot be woken, two that
## can, and how the woken walk in, train and fight.
func _part_waking() -> void:
	var files := {}
	for title in ["empty.txt", "holiday song.mp3", "a very long file name that nobody would ever type by hand, version 3, final, really final.zip"]:
		files[title] = ProjectSettings.globalize_path(_dir).path_join(title)
		var file := FileAccess.open(files[title], FileAccess.WRITE)
		if title != "empty.txt":
			# A number is added until someone with mixed looks sleeps in it.
			file.store_string("%s %d" % [title, _mixed_seed(title)])
		file.close()
	var names := files.keys()
	var state: GameState = _main.state
	root.files_dropped.emit(PackedStringArray([files[names[1]]]))
	await _seconds(0.3)
	while _main.city.waking._stage != "held":
		await process_frame
	var screen: WakingScreen = _main.city.waking
	await _seconds(0.8)
	_press(KEY_ENTER)
	_expect(state.monster_order.size() == 3 and state.coins == 40, "without coins it sleeps on")
	await _save("waking_poor")
	state.coins = 200
	root.files_dropped.emit(PackedStringArray([files[names[0]]]))
	await _seconds(0.5)
	_expect(screen._stage == "empty", "an empty file is turned away")
	await _save("waking_empty")
	for i in [1, 2]:
		root.files_dropped.emit(PackedStringArray([files[names[i]]]))
		await _seconds(0.9)
		await _save("waking_held_%d" % i)
		_press(KEY_ENTER)
		await _seconds(1.2)
		await _save("waking_glow_%d" % i)
		_press(KEY_ESCAPE)
		_expect(screen.visible, "it cannot be left half awake")
		await _seconds(1.3)
		await _save("waking_drain_%d" % i)
		while screen._stage != "awake":
			await process_frame
		await _seconds(0.9)
		await _save("waking_awake_%d" % i)
		_expect(state.monster_order.size() == 3 + i and state.get_active_monster().mixed_with != "", "somebody woke up: %s" % state.get_active_monster().look())
	_expect(state.coins == 100, "both were paid for")
	root.files_dropped.emit(PackedStringArray([files[names[1]]]))
	await _seconds(0.5)
	await _save("waking_again")
	_press(KEY_ENTER)
	_expect(state.monster_order.size() == 5, "a file works once")
	_press(KEY_ESCAPE)
	await _seconds(1.2)
	_expect(_main.city._menu_place == "lab" and _main.city._root.visible, "back in the Lab")
	await _save("waking_lab_menu")
	_press(KEY_3)
	await _seconds(0.8)
	await _save("waking_hall")
	_press(KEY_ESCAPE)
	await _seconds(0.3)
	_press(KEY_ESCAPE)
	await _seconds(9.5)
	_expect(_main.creatures.size() == 5 and _main.creatures[state.active_monster_id].mixed_with == state.get_active_monster().mixed_with, "they live on the ranch in their own looks")
	await _save("waking_ranch")
	_press(KEY_P)
	await _seconds(4.0)
	_expect(_main.arena.mine.rig.mixed_with == state.get_active_monster().mixed_with, "and fight in them")
	await _save("waking_fight")
	for path in files.values():
		DirAccess.remove_absolute(path)


## Two are picked, swapped, asked about, and combined.
func _part_combining() -> void:
	var state: GameState = _main.state
	state.coins = 30
	state.monsters["bramble"].might = 58
	state.monsters["bramble"].traits.append("Steady")
	state.monsters["tidecoil"].wits = 52
	_press(KEY_T)
	await _arrived()
	_press(KEY_5)
	await _seconds(0.3)
	_main.city._buy("Cottage Crab")
	await _seconds(0.9)
	await _save("combining_lab_menu")
	_expect(_click("Combine two"), "the Lab leads to the room")
	var screen: CombiningScreen = _main.city.combining
	await _seconds(0.8)
	await _save("combining_first")
	screen.pick(1, "tidecoil")
	await _seconds(0.5)
	await _save("combining_pick")
	screen.pick(0, "tidecoil")
	_expect(screen.picked == (["tidecoil", "bramble"] as Array[String]), "picking the other one swaps them")
	await _seconds(0.5)
	await _save("combining_swapped")
	screen.pick(0, "bramble")
	root.files_dropped.emit(PackedStringArray(["C:/nothing.mp3"]))
	_expect(not _main.city.waking.visible, "a file dropped here is left alone")
	_press(KEY_ENTER)
	await _seconds(0.5)
	await _save("combining_sure")
	_expect(state.monster_order.size() == 4, "nothing happens before the second yes")
	_press(KEY_ESCAPE)
	_expect(screen.visible and screen._stage == "pick", "and it can be called off")
	_press(KEY_ENTER)
	_press(KEY_ENTER)
	_expect(state.monster_order.size() == 3 and not _main.creatures.has("bramble") and not _main.creatures.has("tidecoil"), "both are gone")
	for i in range(12):
		await _seconds(0.3)
		await _save("combining_change_%d" % i)
		if i == 2:
			_press(KEY_ESCAPE)
			_expect(screen.visible, "it cannot be left half done")
	while screen._stage != "done":
		await process_frame
	await _seconds(0.9)
	await _save("combining_done")
	var first := state.get_active_monster()
	_expect(first.species == "Cragback" and first.mixed_with == "tidecoil" and first.traits.has("Steady"), "it is %s, %s" % [first.display_name, first.look()])
	_press(KEY_ENTER)
	await _seconds(0.5)
	_expect(_main.city._menu_place == "lab" and _main._newcomers == ([state.monster_order[1], first.id] as Array[String]), "back in the Lab, with two to walk in later")


## On a full ranch: one who lives there with one bought today, and the child walks
## in, looking as the tank showed it.
func _part_combining_six() -> void:
	var state: GameState = _main.state
	state.coins = 90
	_press(KEY_T)
	await _arrived()
	_press(KEY_5)
	await _seconds(0.3)
	for species in ["Cottage Crab", "Grumble Cloud", "Juggler Octopus"]:
		_main.city._buy(species)
	await _seconds(0.9)
	await _save("combining_full_lab")
	_expect(_click("Combine two"), "a full ranch may combine")
	var screen: CombiningScreen = _main.city.combining
	screen.pick(0, state.monster_order[3])
	screen.pick(1, "tidecoil")
	await _seconds(0.5)
	await _save("combining_second")
	_press(KEY_ENTER)
	_press(KEY_ENTER)
	while screen._stage != "done":
		await process_frame
	await _seconds(0.9)
	await _save("combining_second_done")
	_expect(state.monster_order.size() == 5, "five are left")
	_press(KEY_ENTER)
	await _seconds(0.3)
	_press(KEY_ESCAPE)
	await _seconds(0.3)
	_press(KEY_ESCAPE)
	await _seconds(9.5)
	var last := state.get_active_monster()
	_expect(_main.creatures.size() == 5 and _main._places.size() == 5 and _main.creatures[last.id].mixed_with == last.mixed_with, "the three newcomers walked in, one of them just made")
	await _save("combining_ranch")


func _mixed_seed(title: String) -> int:
	var i := 0
	while true:
		var words := "%s %d" % [title, i]
		if Waking.sleeper(Waking.kind_of(title), ("%d:%s" % [words.to_utf8_buffer().size(), words]).sha256_text().left(32))["mixed_with"] != "":
			return i
		i += 1
	return 0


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
