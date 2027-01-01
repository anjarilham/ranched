extends SceneTree
## Plays a whole practice fight in the real game, checks that the camera keeps
## moving and keeps the fighters in view, and saves pictures along the way.
## Needs a window. The parts are independent, so run them side by side:
## godot --path . -s tests/capture_arena.gd -- <folder> <clean|post|stare|sniff|flow|speed>

const PARTS := {
	"clean": ["bramble", true, true, true, true],
	"post": ["cinder", false, true, false, false],
	"stare": ["tidecoil", true, false, true, true],
	"sniff": ["bramble", false, false, false, false],
	"speed": ["cinder", true, true, true, true],
}

var _main: Node
var _dir := "user://arena"
var _part := "clean"
var _failed := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_part = args[1]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	for i in range(15):
		await process_frame
	if _part == "flow":
		await _flow()
	else:
		await _film()
	print("ARENA_%s failed=%d" % [_part.to_upper(), _failed])
	quit(0 if _failed == 0 else 1)


## A fight with a chosen result: creature, understood, obeyed, won, night.
func _film() -> void:
	var p: Array = PARTS[_part]
	_main.state.select_monster(p[0])
	if p[4]:
		_main.state.week = 4
	var result := {"understood": p[1], "obeyed": p[2], "won": p[3], "player_score": 30.0 if p[3] else 22.0, "rival_score": 26.0,
		"headline": "Test fight", "order_note": "Test note."}
	var began := Time.get_ticks_msec()
	_main.arena.play(result, _main.state.get_active_monster(), _main.state.rival, p[4])
	while _main.arena.eye == null:
		await process_frame
	var arena: Node = _main.arena
	var still := 0.0
	var longest_still := 0.0
	var seen := 0
	var looked := 0
	var flipped := 0
	var old: Transform3D = arena.world.camera.global_transform
	var next_picture := 0.6
	var time := 0.0
	var frames := 0
	var shots := {}
	while not arena.is_over and time < 60.0:
		await process_frame
		var delta := root.get_process_delta_time()
		time += delta
		frames += 1
		var cam: Camera3D = arena.world.camera
		var moved := cam.global_position.distance_to(old.origin) + cam.global_basis.z.distance_to(old.basis.z)
		old = cam.global_transform
		still = still + delta if moved < 0.0004 else 0.0
		longest_still = maxf(longest_still, still)
		shots[arena.eye.shot] = true
		looked += 1
		var view := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(40)
		var a := cam.unproject_position(arena.mine.global_position + Vector3(0, 0.8, 0))
		var b := cam.unproject_position(arena.foe.global_position + Vector3(0, 0.8, 0))
		seen += 1 if view.has_point(a) or view.has_point(b) else 0
		if arena.eye.shot == "duel" and a.x > b.x:
			flipped += 1
		if time >= next_picture and _part != "speed":
			next_picture += 1.5
			await _save("%s_%04.1f_%s" % [_part, time, arena.eye.shot])
	_expect(arena.is_over, "the fight ends (%.1f s)" % time)
	_expect(longest_still < 0.15, "the camera never stops (longest still %.2f s)" % longest_still)
	_expect(seen > looked * 0.98, "a fighter is always in view (%d of %d frames)" % [seen, looked])
	_expect(flipped < looked * 0.03, "your creature stays on the left in duels (%d frames off)" % flipped)
	_expect(shots.has("ring") and shots.has("swoop") and shots.has("duel"), "it opens on the whole ring and moves in")
	_expect((arena._health[1] == 0.0) == bool(p[3]) and (arena._health[0] == 0.0) != bool(p[3]), "the bars agree with the result")
	if _part == "speed":
		print("ARENA_FPS %.1f" % (frames / time))
	for i in range(60):
		await process_frame
	await _save("%s_result" % _part)


## Getting in and out, by key from the ranch and by button from the city.
func _flow() -> void:
	_press(KEY_P)
	await _until(func() -> bool: return _main.arena._root.visible)
	_expect(not _main.hud.visible and not _main.ranch.visible, "the ranch is put away during a fight")
	var week: int = _main.state.week
	_press(KEY_1)
	await create_timer(0.4).timeout
	_expect(_main.state.week == week and not _main._is_any_busy(), "ranch keys do nothing during a fight")
	_press(KEY_ENTER)
	await _until(func() -> bool: return _main.arena.is_over and not _main.arena._busy)
	_expect(_main.arena._panel != null, "skipping goes straight to the result")
	_press(KEY_ENTER)
	await _until(func() -> bool: return not _main.arena.is_over)
	_press(KEY_ESCAPE)
	await create_timer(1.0).timeout
	_press(KEY_ESCAPE)
	await _until(func() -> bool: return _main.arena.is_over and not _main.arena._busy)
	_expect(_main.state.history.size() == 2, "fighting again is a new fight (%d in the log)" % _main.state.history.size())
	_press(KEY_ESCAPE)
	await _until(func() -> bool: return not _main.arena.is_open())
	_expect(_main.hud.visible and _main.ranch.visible and _main.camera.current, "leaving returns to the ranch")
	await _save("flow_ranch")
	_main.city.open(_main.state, true)
	await create_timer(0.5).timeout
	_main.city.open_place("arena")
	await create_timer(1.2).timeout
	await _save("flow_city_menu")
	_main.city.practice_requested.emit()
	await _until(func() -> bool: return _main.arena._root.visible)
	_expect(not _main.city._map.visible and not _main.hud.visible, "the city is put away during a fight")
	_press(KEY_ENTER)
	await _until(func() -> bool: return _main.arena.is_over and not _main.arena._busy)
	_press(KEY_ESCAPE)
	await _until(func() -> bool: return not _main.arena.is_open())
	_expect(_main.city.is_open() and _main.city._map.camera.current and not _main.hud.visible, "leaving returns to the city")
	await _save("flow_city")


func _until(ready: Callable) -> void:
	var t := 0.0
	while not ready.call():
		await process_frame
		t += root.get_process_delta_time()
		if t > 12.0:
			_expect(false, "waited too long")
			return


func _expect(ok: bool, what: String) -> void:
	_failed += 0 if ok else 1
	print("%s: %s" % ["PASS" if ok else "FAIL", what])


func _press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.pressed = down
		root.push_input(e)


func _save(picture: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(picture + ".png"))
