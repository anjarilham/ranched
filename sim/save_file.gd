class_name SaveFile
extends RefCounted
## Turns a GameState into a file and back. The last good file is kept beside the
## new one, so a crash while writing costs at most one step.

const VERSION := 1
const DEFAULT_PATH := "user://ranch.json"
## Plain values copied as they are. Everything else in GameState is handled in
## pack and unpack by name; tests/run_save_tests.gd finds what was forgotten.
const PLAIN: Array[String] = ["week", "season", "coins", "selected_food", "active_monster_id"]


static func pack(state: GameState) -> Dictionary:
	var data := {"version": VERSION, "monsters": {}, "acted_this_week": state.acted_this_week.duplicate()}
	for key in PLAIN:
		data[key] = state.get(key)
	data["monster_order"] = Array(state.monster_order)
	data["history"] = Array(state.history)
	data["remembered"] = state.remembered.duplicate(true)
	data["gifts"] = state.gifts.duplicate(true)
	data["arrivals"] = state.arrivals
	data["woken"] = Array(state.woken)
	for id in state.monsters:
		data["monsters"][id] = (state.monsters[id] as MonsterData).to_dict()
	# Whoever is still on the way to its work has not done it yet: it stays home,
	# and its food is paid back.
	var stations := state.week_station_log.duplicate()
	for id in state.dispatched_this_week:
		data["coins"] += int(state.dispatched_this_week[id]["food_cost"])
		stations.erase(id)
	data["week_station_log"] = stations
	return data


## The game in this data, or null when it makes no sense.
static func unpack(data: Dictionary) -> GameState:
	if int(data.get("version", 0)) < 1 or int(data["version"]) > VERSION:
		return null
	for pair in [["monsters", TYPE_DICTIONARY], ["acted_this_week", TYPE_DICTIONARY], ["week_station_log", TYPE_DICTIONARY], ["monster_order", TYPE_ARRAY], ["history", TYPE_ARRAY]]:
		if typeof(data.get(pair[0])) != pair[1]:
			return null
	var state := GameState.new()
	for key in PLAIN:
		if not data.has(key):
			return null
		# JSON knows only one kind of number.
		state.set(key, int(data[key]) if state.get(key) is int else str(data[key]))
	state.monster_order.assign(data["monster_order"])
	state.history.assign(data["history"])
	# Saves from before there were retirement and the Lab have none of these.
	state.arrivals = int(data.get("arrivals", 0))
	for fingerprint in data.get("woken", []):
		state.woken.append(str(fingerprint))
	for gift in data.get("gifts", []):
		state.gifts.append(Retirement.gift_from(gift))
	for r in data.get("remembered", []):
		state.remembered.append({"id": str(r["id"]), "name": str(r["name"]), "species": str(r["species"]), "weeks": int(r["weeks"]), "generation": int(r["generation"])})
	for id in state.monster_order:
		if typeof(data["monsters"].get(id)) != TYPE_DICTIONARY:
			return null
		state.monsters[id] = MonsterData.from_dict(data["monsters"][id])
		if data["acted_this_week"].get(id, false):
			state.acted_this_week[id] = true
		if data["week_station_log"].has(id):
			state.week_station_log[id] = str(data["week_station_log"][id])
	var nobody := state.monsters.is_empty() and state.active_monster_id == ""
	if not (nobody or state.monsters.has(state.active_monster_id)) or state.week < 1 or state.week > GameState.TOTAL_WEEKS or state.coins < 0:
		return null
	state._sync_rival_for_week()
	return state


static func write(state: GameState, path: String) -> bool:
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return false
	var whole := file.store_string(JSON.stringify(pack(state), "\t"))
	file.close()
	if not whole:
		return false
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path, path + ".old") != OK:
		return false
	return DirAccess.rename_absolute(path + ".new", path) == OK


## {"state": the saved game or null, "trouble": what to tell the player, if anything}.
## Files that cannot be read are put aside, never overwritten.
static func read(path: String) -> Dictionary:
	var unread := 0
	for file in [path, path + ".old"]:
		if not FileAccess.file_exists(file):
			continue
		var json := JSON.new()
		var state: GameState = null
		if json.parse(FileAccess.get_file_as_string(file)) == OK and json.data is Dictionary:
			state = unpack(json.data)
		if state:
			return {"state": state, "trouble": "" if unread == 0 else "The last save could not be read, so this is the one before it."}
		DirAccess.rename_absolute(file, "%s.unread_%d" % [file, int(Time.get_unix_time_from_system())])
		unread += 1
	return {"state": null, "trouble": "" if unread == 0 else "Your saved ranch could not be read. The file was put aside, not deleted."}
