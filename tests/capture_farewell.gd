extends SceneTree
## Old age in the real game: a last week, the goodbye and the gift, an elder that
## is asked to stay, and everybody leaving, down to the free creature from the Lab. Needs a window:
## godot --path . -s tests/capture_farewell.gd -- <folder>

var _main: Node
var _dir := "user://farewell"
var _failed := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _seconds(0.3)
	var state: GameState = _main.state
	var bramble: MonsterData = state.monsters["bramble"]
	bramble.age_weeks = 48
	bramble.might = 86
	bramble.guard_stat = 60
	bramble.bond = 72
	bramble.traits.append("Devoted")
	var cinder: MonsterData = state.monsters["cinder"]
	cinder.age_weeks = 41
	_main._sync_selected_creature()
	_main.hud.refresh(state, "whole", false)
	_expect(_main.hud._farewell_btn.visible, "an elder can be retired from the menu")
	await _save("elder_menu")
	for i in range(3):
		_press(KEY_7)
	_press(KEY_ENTER)
	await _seconds(2.2)
	_expect(_main.farewell.visible and not _main.hud.visible, "after its last week the goodbye begins")
	await _save("goodbye")
	_press(KEY_ESCAPE)
	_press(KEY_1)
	_expect(_main.farewell.visible and state.dispatched_count_this_week() == 0, "it cannot be put off for ever, and the ranch waits")
	_press(KEY_ENTER)
	_expect(not state.monsters.has("bramble") and not _main.creatures.has("bramble") and state.week == 2, "it leaves")
	await _seconds(2.6)
	await _save("walking_off")
	await _seconds(2.6)
	_expect(_main.farewell._stage == "gift", "then you see its gift")
	await _save("gift")
	_press(KEY_ENTER)
	await _seconds(2.2)
	_expect(_main.hud.visible and not _main.farewell.visible and _main.hud._monster_btns.size() == 2, "and the week goes on with two")
	await _save("ranch_after")
	# An elder with weeks to go may stay.
	_main.hud.monster_selected.emit("cinder")
	_main.hud.farewell_requested.emit()
	await _seconds(1.5)
	await _save("early")
	_press(KEY_ESCAPE)
	_expect(not _main.farewell.visible and state.monsters["cinder"] == cinder and _main.hud.visible, "an elder may be asked to stay")
	# Everybody at once, one after the other, skipping the walks.
	for id in state.monster_order:
		state.monsters[id].age_weeks = 90
	_main._see_off_the_old()
	for i in range(2):
		await _seconds(0.3)
		_expect(_main.farewell.visible and _main.farewell._stage == "ask", "goodbye number %d" % (i + 1))
		_press(KEY_ENTER)
		await _seconds(0.2)
		_press(KEY_ENTER)
		await _seconds(0.3)
		if i == 0:
			_press(KEY_ENTER)
	_expect(state.monster_order.is_empty() and _main.creatures.is_empty(), "the ranch is empty")
	_press(KEY_ENTER)
	await _seconds(2.0)
	for key in [KEY_1, KEY_7, KEY_P, KEY_F, KEY_ENTER, KEY_C, KEY_SPACE]:
		_press(key)
	await _seconds(0.6)
	_expect(_main.hud._empty_board.visible and not _main.city.is_open() and not _main.arena.is_open(), "and says so, and no key breaks it")
	await _save("empty_ranch")
	state.coins = 0
	_main.hud.lab_requested.emit()
	while _main.city._menu_place != "lab":
		await process_frame
	for place in ["market", "arena", "hall", "lab"]:
		_main.city.open_place(place)
		await _seconds(0.3)
	await _seconds(0.8)
	await _save("lab_free")
	_main.city._buy("Cottage Crab")
	_expect(state.monster_order.size() == 1 and state.coins == 0 and state.gifts.size() == 2 and state.get_active_monster().generation == 2, "the Lab gives one for free, and it gets the oldest gift")
	_main.city.open_place("hall")
	await _seconds(1.0)
	await _save("hall_remembers")
	_main.city.close(true)
	_press(KEY_ESCAPE)
	_main.city.close(true)
	await _seconds(9.0)
	_expect(_main.hud.visible and _main.hud._monster_btns.size() == 1 and not _main.hud._empty_board.visible, "the ranch is alive again")
	_expect(_main.get_children().filter(func(n: Node) -> bool: return n is CreatureRig).size() == 1, "the elders are gone from the road")
	await _save("first_of_the_new")
	_press(KEY_7)
	_press(KEY_ENTER)
	await _seconds(0.3)
	_expect(state.week == 3, "and the weeks go on")
	print("FAREWELL failed=%d" % _failed)
	quit(0 if _failed == 0 else 1)


func _expect(ok: bool, what: String) -> void:
	_failed += 0 if ok else 1
	print("%s: %s" % ["PASS" if ok else "FAIL", what])


func _press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.pressed = down
		root.push_input(e)


func _seconds(time: float) -> void:
	await create_timer(time).timeout


func _save(picture: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(picture + ".png"))
