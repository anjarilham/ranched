extends SceneTree
## Plays practice fights in the real game and checks that the camera keeps
## moving, that both fighters stay in view, and that orders given with the keys
## reach the fight. Saves pictures along the way. Needs a window. The parts are
## independent, so run them side by side, except speed, which wants the computer
## to itself:
## godot --path . -s tests/capture_arena.gd -- <folder> <bramble|cinder|tidecoil|juggler_octopus|cottage_crab|grumble_cloud|dough_pup|little_raptor|barn_chick|pond_frog|boxing_hare|blossom_tree|story_book|tea_pot|treasure_chest|grandfather_clock|fuse_ferret|reef_hood|tub_noodle [week]|moves [creature ...]|learned [giver ...]|ailments|flow|speed>

## Creature, night, and the longest to film before skipping to the end.
const PARTS := {
	"bramble": ["bramble", false, 40.0],
	"cinder": ["cinder", true, 40.0],
	"tidecoil": ["tidecoil", false, 40.0],
	"juggler_octopus": ["juggler_octopus", false, 40.0],
	"cottage_crab": ["cottage_crab", false, 40.0],
	"grumble_cloud": ["grumble_cloud", true, 40.0],
	"dough_pup": ["dough_pup", false, 40.0],
	"little_raptor": ["little_raptor", false, 40.0],
	"barn_chick": ["barn_chick", true, 40.0],
	"pond_frog": ["pond_frog", false, 40.0],
	"boxing_hare": ["boxing_hare", false, 40.0],
	"blossom_tree": ["blossom_tree", false, 40.0],
	"story_book": ["story_book", false, 40.0],
	"tea_pot": ["tea_pot", false, 40.0],
	"treasure_chest": ["treasure_chest", false, 40.0],
	"grandfather_clock": ["grandfather_clock", false, 40.0],
	"fuse_ferret": ["fuse_ferret", false, 40.0],
	"reef_hood": ["reef_hood", false, 40.0],
	"tub_noodle": ["tub_noodle", false, 40.0],
	"speed": ["cinder", true, 25.0],
}
const BODIES := ["bramble", "cinder", "tidecoil", "juggler_octopus", "cottage_crab", "grumble_cloud", "fuse_ferret", "reef_hood", "tub_noodle"] + BASIC
const BASIC := ["dough_pup", "little_raptor", "barn_chick", "pond_frog", "boxing_hare", "blossom_tree", "story_book", "tea_pot", "treasure_chest", "grandfather_clock"]

var _main: Node
var _dir := "user://arena"
var _part := "bramble"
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
	elif _part == "moves":
		await _moves()
	elif _part == "learned":
		await _learned()
	elif _part == "ailments":
		await _ailments()
	else:
		await _film()
	print("ARENA_%s failed=%d" % [_part.to_upper(), _failed])
	quit(0 if _failed == 0 else 1)


func _film() -> void:
	var p: Array = PARTS[_part]
	_bring(p[0])
	if p[1]:
		_main.state.week = 4
	if OS.get_cmdline_user_args().size() > 2:
		# Another week, another rival: Grit from 5, Craglord from 9.
		_main.state.week = int(OS.get_cmdline_user_args()[2])
		_main.state._sync_rival_for_week()
	_main.rng.seed = 12
	_main._fight_in_arena()
	var arena: ArenaScreen = _main.arena
	while arena.eye == null or not arena._root.visible:
		await process_frame
	var still := 0.0
	var longest_still := 0.0
	var duel := 0
	var both := 0
	var left := 0
	var travelled := 0.0
	var old: Transform3D = arena.world.camera.global_transform
	var was: Vector3 = arena.mine.position
	var next_picture := 0.6
	var time := 0.0
	var frames := 0
	var gaps: Array[float] = []
	while not arena.is_over and time < 60.0:
		await process_frame
		var delta := root.get_process_delta_time()
		time += delta
		frames += 1
		if time > p[2] and not arena._skip:
			arena.skip()
		_coach(arena)
		var cam: Camera3D = arena.world.camera
		var moved := cam.global_position.distance_to(old.origin) + cam.global_basis.z.distance_to(old.basis.z)
		old = cam.global_transform
		still = still + delta if moved < 0.0004 else 0.0
		longest_still = maxf(longest_still, still)
		if arena.live:
			travelled += arena.mine.position.distance_to(was)
			gaps.append(arena.battle.gap())
			if arena.eye.shot in ["duel", "crane"]:
				duel += 1
				var view := Rect2(Vector2.ZERO, root.get_visible_rect().size)
				var a := cam.unproject_position(arena.mine.global_position + Vector3(0, 0.8, 0))
				var b := cam.unproject_position(arena.foe.global_position + Vector3(0, 0.8, 0))
				both += 1 if view.has_point(a) and view.has_point(b) else 0
				left += 1 if a.x < b.x else 0
		was = arena.mine.position
		if time >= next_picture and _part != "speed":
			next_picture += 1.7
			await _save("%s_%04.1f_%s" % [_part, time, arena.eye.shot])
	_expect(arena.is_over, "the fight ends (%.1f s)" % time)
	_expect(longest_still < 0.15, "the camera never stops (longest still %.2f s)" % longest_still)
	_expect(both > duel * 0.95, "both fighters stay in view (%d of %d frames)" % [both, duel])
	_expect(left > duel * 0.93, "your creature stays on the left (%d of %d frames)" % [left, duel])
	_expect(travelled > 25.0 and gaps.max() - gaps.min() > 4.0, "they roam (%.0f m walked, gap %.1f to %.1f m)" % [travelled, gaps.min(), gaps.max()])
	_expect(arena.battle.orders_given >= 3, "orders by key reach the fight (%d given, %d followed)" % [arena.battle.orders_given, arena.battle.orders_followed])
	if _part == "speed":
		print("ARENA_FPS %.1f" % (frames / time))
	for i in range(50):
		await process_frame
	await _save("%s_result" % _part)


## Picks a creature by its body, buying it at the Lab first if need be.
func _bring(body: String) -> void:
	var state: GameState = _main.state
	for id in state.monster_order:
		if state.monsters[id].body() == body:
			state.select_monster(id)
			return
	state.coins = 100
	if state.monster_order.size() == Lab.MAX_CREATURES:
		# Room for the next one.
		state._forget(state.monster_order[-1])
	for species in Lab.STOCK:
		if SpeciesCatalog.SPECIES[species]["body"] == body:
			_expect(bool(state.buy_creature(species)["ok"]), "%s can be bought" % species)


## Every move of every creature, one picture each, or only of those named.
func _moves() -> void:
	var named := OS.get_cmdline_user_args().slice(2)
	for id in (BODIES if named.is_empty() else named):
		_bring(id)
		_main.rng.seed = 12
		_main._fight_in_arena()
		var arena: ArenaScreen = _main.arena
		await _until(func() -> bool: return arena.live)
		var f := arena.battle.fighters[0]
		for m in f.moves:
			await _show_move(arena, m, "moves_%s_%s" % [id, m["id"]])
		arena.skip()
		await _until(func() -> bool: return arena.is_over)
		await create_timer(0.2).timeout


func _show_move(arena: ArenaScreen, m: Dictionary, picture: String) -> void:
	var f := arena.battle.fighters[0]
	var half: float = {"close": 1.3, "mid": 2.6, "far": 4.0}[m["band"]]
	for who in range(2):
		var b := arena.battle.fighters[who]
		b.health = b.max_health
		b.energy = 100.0
		b.ailment = ""
		b.ailment_rest = 99.0
		b.enter("free" if who == 0 else "winded", 9.0)
		b.pos = Vector2(-half if who == 0 else half, 0)
	arena.battle._begin(0, m)
	await _until(func() -> bool: return f.state == "strike")
	await create_timer(0.08 if m["kind"] == "strike" else 0.34 if m["look"] in ["thunder", "balls"] else 0.16).timeout
	await _save(picture)
	await create_timer(0.9).timeout


## The move that comes with each part, on the next body in the list, or only the
## moves of those named.
func _learned() -> void:
	var named := OS.get_cmdline_user_args().slice(2)
	for giver in (BODIES if named.is_empty() else named):
		var body: String = BODIES[(BODIES.find(giver) + 2) % BODIES.size()]
		_bring(body)
		var mine: MonsterData = _main.state.get_active_monster()
		mine.mixed_with = giver
		mine.learned_move = BattleMoves.PART_MOVES[giver]["id"]
		_main._fight_in_arena()
		var arena: ArenaScreen = _main.arena
		await _until(func() -> bool: return arena.live)
		_expect(arena.battle.fighters[0].moves.has(BattleMoves.PART_MOVES[giver]), "%s knows %s" % [body, mine.learned_move])
		await _show_move(arena, BattleMoves.PART_MOVES[giver], "learned_" + mine.learned_move)
		arena.skip()
		await _until(func() -> bool: return arena.is_over)
		await create_timer(0.2).timeout


## Shows every ailment on both sides, with pictures to look at.
func _ailments() -> void:
	_main.rng.seed = 12
	_main._fight_in_arena()
	var arena: ArenaScreen = _main.arena
	await _until(func() -> bool: return arena.live)
	var ids := BattleAilments.ALL.keys()
	for i in range(ids.size()):
		for who in range(2):
			var f := arena.battle.fighters[who]
			f.health = f.max_health
			f.ailment = ""
			f.ailment_rest = 0.0
			# Bramble cannot be stunned, so nature is set aside for the picture.
			f.data.traits.clear()
			f.enter("free", 0.0)
			f.pos = Vector2(-2.6 if who == 0 else 2.6, 0)
			var id: String = ids[(i + who) % ids.size()]
			if who == 1 and BattleAilments.is_immune(f.data, id):
				id = "burning"
			_expect(arena.battle.afflict(who, id), "%s shows on %s" % [id, f.data.display_name])
		await create_timer(0.7).timeout
		for who in range(2):
			_expect(arena._tags[who]["box"].visible and arena._fighter(who)._ailment_node != null, "tag and effect are there")
		await _save("ailments_%d_%s" % [i, ids[i]])
	arena.skip()
	await _until(func() -> bool: return arena.is_over)


## Presses keys the way a player would.
func _coach(arena: ArenaScreen) -> void:
	if not arena.live or arena.battle.voice > 0.0:
		return
	var f := arena.battle.fighters[0]
	var big := f.signature()
	if arena.battle.can_order(big["id"]):
		_press(KEY_4)
	elif arena.battle.can_use(0, big):
		_press(KEY_E)
	elif f.energy < 50.0 and f.order == "":
		_press(KEY_R)
	elif f.order == "":
		_press(KEY_W if big["band"] == "far" else KEY_Q)


## Getting in and out, by key from the ranch and by button from the city.
func _flow() -> void:
	_press(KEY_P)
	await _until(func() -> bool: return _main.arena._root.visible)
	_expect(not _main.hud.visible and not _main.ranch.visible, "the ranch is put away during a fight")
	await _until(func() -> bool: return _main.arena.live)
	var dispatched: int = _main.state.dispatched_count_this_week()
	_press(KEY_1)
	_expect(_main.state.dispatched_count_this_week() == dispatched and not _main._is_any_busy(), "ranch keys do nothing during a fight")
	_expect(_main.arena.battle.orders_given == 0, "Bramble is not sharp enough to be told a move")
	_main.arena._order_btns["closer"].pressed.emit()
	_expect(_main.arena.battle.orders_given == 1, "the order buttons work")
	_press(KEY_ENTER)
	await _until(func() -> bool: return _main.arena.is_over)
	_expect(_main.arena._panel != null and _main.arena.battle.over, "skipping goes straight to the result")
	_press(KEY_ENTER)
	await _until(func() -> bool: return not _main.arena.is_over)
	await create_timer(1.0).timeout
	_press(KEY_ESCAPE)
	await _until(func() -> bool: return _main.arena.is_over)
	_expect(_main.state.history.size() == 2, "fighting again is a new fight (%d in the log)" % _main.state.history.size())
	_press(KEY_ESCAPE)
	await _until(func() -> bool: return not _main.arena.is_open())
	_expect(_main.hud.visible and _main.ranch.visible and _main.camera.current, "leaving returns to the ranch")
	await _save("flow_ranch")
	_main.city.open(_main.state, true)
	await create_timer(0.5).timeout
	_main.city.open_place("arena")
	await create_timer(0.8).timeout
	_main.city.practice_requested.emit()
	await _until(func() -> bool: return _main.arena._root.visible)
	_expect(not _main.city._map.visible and not _main.hud.visible, "the city is put away during a fight")
	_press(KEY_ENTER)
	await _until(func() -> bool: return _main.arena.is_over)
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
