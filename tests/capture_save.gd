extends SceneTree
## Plays, closes and reopens the real game with a save file of its own, never the
## player's. Needs a window:
## godot --path . -s tests/capture_save.gd -- <folder>

const FOLDER := "user://save_picture_test"
const PATH := FOLDER + "/ranch.json"
var _main: Node
var _dir := "user://save"
var _failed := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_clean()
	_run.call_deferred()


func _run() -> void:
	var mine := _stamp()
	await _start()
	_expect(_main.title.visible and not _main.hud.visible and _main.title._about == "", "the first time, there is only a new game")
	await _save("title_first")
	_press(KEY_1)
	_expect(_main.state.dispatched_count_this_week() == 0, "ranch keys do nothing behind the title")
	_main._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_expect(not FileAccess.file_exists(PATH), "closing at the title saves nothing")
	_press(KEY_ENTER)
	_expect(not _main.title.visible and _main.hud.visible, "Enter starts it")
	_main.city.adopted.emit("grumble_cloud")
	_expect(FileAccess.file_exists(PATH), "taking in a creature is saved")
	_main._on_city_left()
	for id in _main.state.monster_order.duplicate():
		_press(KEY_7)
	_press(KEY_ENTER)
	await _seconds(0.3)
	_expect(_main.state.week == 2, "a week is played")
	_main.state.select_food("meat")
	_press(KEY_1)
	_expect(_main.state.dispatched_count_this_week() == 1, "one is on its way")
	var coins: int = _main.state.coins
	_main._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

	await _start()
	var s: GameState = _main.state
	_expect(s.week == 2 and s.monster_order.size() == 4 and _main.creatures.has("grumble_cloud") and not s.looking_for_home.has("grumble_cloud"), "it all comes back")
	_expect(s.dispatched_count_this_week() == 0 and s.coins == coins + 20, "who was on the way is home, its food paid back")
	await _seconds(0.8)
	await _save("title_continue")
	_press(KEY_ESCAPE)
	_expect(not _main.title.visible, "and on it goes")
	await _seconds(1.2)
	await _save("ranch_continued")
	_main.city.open(s, true)
	await _seconds(0.5)
	_expect(_main.city._waiting.size() == 2, "the city knows who has left the Creature Hall")
	_main.city.close(true)
	await _seconds(0.3)
	_press(KEY_ESCAPE)
	_expect(_main.title.visible, "Esc opens the menu")
	_click("New game")
	await _seconds(0.3)
	await _save("title_start_over")
	_press(KEY_ENTER)
	_expect(_main.title.visible and _main.state.week == 2, "starting over needs a clear yes")
	_click("Yes")
	await _seconds(1.2)
	_expect(_main.state.week == 1 and _main.creatures.size() == 3 and _main.hud._monster_btns.size() == 3, "a new ranch has the first three")
	await _save("ranch_new")
	_main.city.open(_main.state, true)
	await _seconds(0.5)
	_expect(_main.city._waiting.size() == 3, "all three wait in the city again")
	_expect(_stamp() == mine, "the player's own save was not touched")
	_clean()
	print("SAVE_PICTURES failed=%d" % _failed)
	quit(0 if _failed == 0 else 1)


## Opens the game as if it had just been started.
func _start() -> void:
	if _main:
		_main.free()
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = PATH
	root.add_child(_main)
	for i in range(15):
		await process_frame


func _stamp() -> int:
	return FileAccess.get_modified_time(SaveFile.DEFAULT_PATH) if FileAccess.file_exists(SaveFile.DEFAULT_PATH) else 0


func _clean() -> void:
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))


func _click(text: String) -> void:
	for b in _main.title._list.find_children("*", "Button", true, false):
		if b.text.begins_with(text):
			b.pressed.emit()
			return
	_expect(false, "there is a button %s" % text)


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
