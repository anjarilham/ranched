class_name GameState
extends RefCounted

const TOTAL_WEEKS := 12

var week: int = 1
var season: int = 1
var coins: int = 40
var selected_food: String = "plain"
var active_monster_id: String = "bramble"
var monsters: Dictionary = {}
var monster_order: Array[String] = ["bramble", "cinder", "tidecoil"]
var acted_this_week: Dictionary = {}
var rival: MonsterData
var history: Array[String] = []
var cups: Array[Dictionary] = [
	{"month": 1, "week": 4, "name": "Pebble Cup", "rival_name": "Moss", "might": 14, "agility": 9, "wits": 8},
	{"month": 2, "week": 8, "name": "River Cup", "rival_name": "Grit", "might": 22, "agility": 16, "wits": 15},
	{"month": 3, "week": 12, "name": "Summit Cup", "rival_name": "Craglord", "might": 32, "agility": 24, "wits": 23},
]


static func create_default() -> GameState:
	var state := GameState.new()
	state.monsters["bramble"] = MonsterData.create({
		"id": "bramble",
		"display_name": "Bramble",
		"species": "Cragback",
		"personality": "Stubbornly Loyal",
		"home_zone": "bridge",
		"might": 10,
		"agility": 5,
		"wits": 6,
		"tiredness": 0,
		"stress": 0,
		"bond": 30,
	})
	state.monsters["cinder"] = MonsterData.create({
		"id": "cinder",
		"display_name": "Cinder",
		"species": "Embercrest",
		"personality": "Clever Mischief",
		"home_zone": "pond",
		"might": 7,
		"agility": 10,
		"wits": 7,
		"tiredness": 5,
		"stress": 4,
		"bond": 26,
	})
	state.monsters["tidecoil"] = MonsterData.create({
		"id": "tidecoil",
		"display_name": "Tidecoil",
		"species": "Streamwyrm",
		"personality": "Drowsy Stoic",
		"home_zone": "barn",
		"might": 6,
		"agility": 6,
		"wits": 11,
		"tiredness": 0,
		"stress": 0,
		"bond": 34,
	})
	state._sync_rival_for_week()
	return state


func get_active_monster() -> MonsterData:
	return monsters[active_monster_id]


func select_monster(monster_id: String) -> bool:
	if not monsters.has(monster_id):
		return false
	active_monster_id = monster_id
	return true


func select_food(food_id: String) -> bool:
	if not WeekResolver.FOODS.has(food_id):
		return false
	selected_food = food_id
	return true


func has_acted_this_week(monster_id: String) -> bool:
	return bool(acted_this_week.get(monster_id, false))


func acted_count_this_week() -> int:
	var count := 0
	for id in monster_order:
		if has_acted_this_week(id):
			count += 1
	return count


func pending_monster_ids() -> Array[String]:
	var pending: Array[String] = []
	for id in monster_order:
		if not has_acted_this_week(id):
			pending.append(id)
	return pending


func pending_monster_names() -> Array[String]:
	var names: Array[String] = []
	for id in pending_monster_ids():
		var m: MonsterData = monsters[id]
		names.append(m.display_name)
	return names


func all_acted_this_week() -> bool:
	return pending_monster_ids().is_empty()


func next_pending_monster_id() -> String:
	var pending := pending_monster_ids()
	if pending.is_empty():
		return ""
	return pending[0]


func preview_week_action(action_id: String) -> Dictionary:
	return WeekResolver.preview_action(get_active_monster(), action_id, selected_food, coins)


func current_month() -> int:
	return int((week - 1) / 4) + 1


func current_week_in_month() -> int:
	return ((week - 1) % 4) + 1


func next_cup() -> Dictionary:
	for cup in cups:
		if week <= int(cup["week"]):
			return cup
	return cups[cups.size() - 1]


func weeks_until_next_cup() -> int:
	var cup := next_cup()
	return maxi(0, int(cup["week"]) - week)


func perform_week_action(action_id: String, rng: RandomNumberGenerator) -> Dictionary:
	if has_acted_this_week(active_monster_id):
		var done_m := get_active_monster()
		return {
			"ok": false,
			"error": "%s has already acted in Week %d." % [done_m.display_name, week],
			"already_acted": true,
		}

	var active := get_active_monster()
	var result := WeekResolver.resolve_week(active, action_id, selected_food, coins, rng)
	if not bool(result.get("ok", false)):
		return result

	coins = int(result["new_coins"])
	acted_this_week[active_monster_id] = true

	var entry := "W%d: %s" % [week, str(result["summary"])]
	history.push_front(entry)
	if history.size() > 8:
		history.resize(8)

	var week_advanced := false
	if all_acted_this_week():
		week_advanced = true
		acted_this_week.clear()
		week += 1
		if week > TOTAL_WEEKS:
			week = 1
			season += 1
			history.push_front("Season %d started! Your monsters kept their growth." % season)
			if history.size() > 8:
				history.resize(8)
		_sync_rival_for_week()
		if not monster_order.is_empty():
			active_monster_id = monster_order[0]
	else:
		var next_id := next_pending_monster_id()
		if not next_id.is_empty():
			active_monster_id = next_id

	result["week_advanced"] = week_advanced
	result["acted_count"] = acted_count_this_week()
	result["total_monsters"] = monster_order.size()
	result["pending_monsters"] = pending_monster_ids()
	result["next_week"] = week
	result["season"] = season
	result["coins"] = coins
	result["log_entry"] = entry
	return result


func run_practice_spar(rng: RandomNumberGenerator) -> Dictionary:
	var result := WeekResolver.resolve_practice_spar(get_active_monster(), rival, rng)
	var tag := "WIN" if bool(result["won"]) else "LOSS"
	var entry := "Spar (%s): %s" % [tag, str(result["order_note"])]
	history.push_front(entry)
	if history.size() > 8:
		history.resize(8)
	return result


func _sync_rival_for_week() -> void:
	var cup := next_cup()
	rival = MonsterData.create({
		"id": "rival",
		"display_name": str(cup["rival_name"]),
		"species": "Cup Rival",
		"might": int(cup["might"]),
		"agility": int(cup["agility"]),
		"wits": int(cup["wits"]),
		"bond": 35,
		"tiredness": 0,
		"stress": 0,
	})
