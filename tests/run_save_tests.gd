extends SceneTree
## Saving and loading, without graphics: nothing is lost, a game goes on exactly
## as it would have, and bad files are neither trusted nor destroyed.
## godot --headless --path . -s tests/run_save_tests.gd

const PATH := "user://save_test/ranch.json"
## In GameState, but not worth saving: the same in every game, or worked out again.
const NOT_SAVED := ["cups", "rival", "dispatched_this_week"]
var _passed := 0
var _failed := 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("user://save_test")
	_clean()
	_test_everything_is_covered()
	_test_goes_on_the_same()
	_test_on_the_way()
	_test_bad_files()
	_clean()
	print("SAVE_TESTS_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _expect(ok: bool, what: String) -> void:
	_passed += 1 if ok else 0
	_failed += 0 if ok else 1
	if not ok:
		printerr("FAIL: " + what)


func _clean() -> void:
	for file in DirAccess.get_files_at("user://save_test"):
		DirAccess.remove_absolute("user://save_test/" + file)


func _own(thing: Object) -> Array:
	return thing.get_property_list().filter(func(p: Dictionary) -> bool: return p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE).map(func(p: Dictionary) -> String: return p["name"])


## A game some way in, with one of everything.
func _played(weeks: int, seed_value: int = 5) -> GameState:
	var state := GameState.create_default()
	state.buy_creature("Cottage Crab")
	_play(state, weeks, seed_value)
	return state


func _play(state: GameState, weeks: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for w in range(weeks):
		for id in state.monster_order.duplicate():
			state.select_monster(id)
			state.select_food(["plain", "meat", "berries"][rng.randi() % 3])
			state.perform_week_action(WeekResolver.ACTIONS.keys()[rng.randi() % 7], rng)


func _test_everything_is_covered() -> void:
	var state := _played(9)
	state.coins = 90
	state.wake_creature({"kind": "music", "print": "0123456789abcdef"})
	state.monsters["tidecoil"].age_weeks = 90
	state.retire("tidecoil")
	var data := SaveFile.pack(state)
	_expect(JSON.stringify(SaveFile.unpack(JSON.parse_string(JSON.stringify(data))).remembered) == JSON.stringify(state.remembered), "the retired are remembered")
	var old := data.duplicate(true)
	old.erase("remembered")
	_expect(SaveFile.unpack(old) != null, "a save from before retirement still loads")
	old.erase("gifts")
	old.erase("arrivals")
	old.erase("woken")
	old["looking_for_home"] = ["juggler_octopus"]
	var older := SaveFile.unpack(old)
	_expect(older != null and older.gifts.is_empty() and older.arrivals == 0, "a save from before the Lab still loads")
	var same_gift := SaveFile.unpack(JSON.parse_string(JSON.stringify(data)))
	_expect(state.gifts.size() == 1 and JSON.stringify(same_gift.gifts) == JSON.stringify(state.gifts) and same_gift.arrivals == 2, "the waiting gift is kept")
	_expect(same_gift.woken == state.woken and same_gift.woken.size() == 1, "files that were used are remembered")
	var nobody := GameState.create_default()
	for id in ["bramble", "cinder", "tidecoil"]:
		nobody.monsters[id].age_weeks = 90
		nobody.retire(id)
	var still := SaveFile.unpack(JSON.parse_string(JSON.stringify(SaveFile.pack(nobody))))
	_expect(still != null and still.monster_order.is_empty() and still.gifts.size() == 3, "an empty ranch can be saved")
	for field in _own(state):
		_expect(data.has(field) or field in NOT_SAVED, "GameState.%s is saved" % field)
	# Every value of a creature set to something unusual comes back.
	var m: MonsterData = state.monsters["bramble"]
	for field in _own(m):
		if m.get(field) is int:
			m.set(field, 13)
		elif m.get(field) is String and field != "id" and field != "species":
			m.set(field, "pond")
	var same := MonsterData.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	for field in _own(m):
		_expect(JSON.stringify(same.get(field)) == JSON.stringify(m.get(field)), "MonsterData.%s is saved" % field)


func _test_goes_on_the_same() -> void:
	for weeks in [0, 1, 11, 30]:
		var state := _played(weeks)
		# Stop in the middle of a week.
		state.select_monster("cinder")
		state.select_food("plain")
		var rng := RandomNumberGenerator.new()
		state.perform_week_action("spar", rng)
		_expect(SaveFile.write(state, PATH), "it writes")
		var read := SaveFile.read(PATH)
		var back: GameState = read["state"]
		_expect(back != null and read["trouble"] == "", "it reads after %d weeks" % weeks)
		_expect(JSON.stringify(SaveFile.pack(back)) == JSON.stringify(SaveFile.pack(state)), "nothing changed after %d weeks" % weeks)
		_expect(back.has_acted_this_week("cinder") and back.station_partner_names("spar", "bramble") == ["Cinder"], "who has worked where this week is kept")
		_expect(back.rival.display_name == state.rival.display_name, "the same rival waits")
		for game in [state, back]:
			for id in game.pending_monster_ids():
				game.select_monster(id)
				game.perform_week_action("rest", rng)
			_play(game, 6, 99)
		# The rests above may be lucky in one game and not in the other, so only the calendar must agree.
		_expect(state.week == back.week and state.season == back.season, "the calendar goes on")
	var one := _played(8)
	SaveFile.write(one, PATH)
	var two: GameState = SaveFile.read(PATH)["state"]
	_play(one, 10, 42)
	_play(two, 10, 42)
	_expect(JSON.stringify(SaveFile.pack(one)) == JSON.stringify(SaveFile.pack(two)), "a loaded game plays on exactly like the other")


func _test_on_the_way() -> void:
	var state := GameState.create_default()
	state.select_food("meat")
	state.dispatch_week_action("might", "bramble")
	_expect(state.coins == 20, "food is paid on leaving")
	var back := SaveFile.unpack(JSON.parse_string(JSON.stringify(SaveFile.pack(state))))
	_expect(back.coins == 40 and back.is_available_this_week("bramble") and back.week_station_log.is_empty(), "whoever was on the way can be sent again, and has its food back")
	_expect(state.coins == 20 and state.is_dispatched_this_week("bramble"), "saving changes nothing in the game itself")


func _test_bad_files() -> void:
	_clean()
	_expect(SaveFile.read(PATH) == {"state": null, "trouble": ""}, "no save is no trouble")
	SaveFile.write(_played(2), PATH)
	SaveFile.write(_played(3), PATH)
	_put(PATH, "{ \"version\": 1, \"week\": ")
	var read := SaveFile.read(PATH)
	_expect(read["state"] != null and read["state"].week == 3 and read["trouble"] != "", "a broken save falls back to the one before, and says so")
	var good := SaveFile.pack(_played(2))
	for change in [["version", 99], ["version", 0], ["monsters", []], ["monster_order", ["nobody"]], ["week", 77], ["active_monster_id", "nobody"], ["coins", -5], ["history", "x"]]:
		_clean()
		var bad := good.duplicate(true)
		bad[change[0]] = change[1]
		_put(PATH, JSON.stringify(bad))
		read = SaveFile.read(PATH)
		_expect(read["state"] == null and read["trouble"] != "", "a save with a strange %s is refused" % change[0])
		_expect(DirAccess.get_files_at("user://save_test").size() == 1, "and put aside, not deleted")
	_expect(not SaveFile.write(_played(1), "user://no_such_folder/ranch.json"), "a save that cannot be written says so")


func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
