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
## Ids of the creatures at the Creature Hall that have no home yet.
var looking_for_home: Array[String] = ["juggler_octopus", "cottage_crab", "grumble_cloud"]
var acted_this_week: Dictionary = {}
# Maps monster_id -> {"action_id": String, "food_id": String, "food_cost": int, "used_fallback_food": bool, "station": String}
var dispatched_this_week: Dictionary = {}
# Tracks station chosen by each monster during the current week for Pair Training / Pack Play bonuses.
var week_station_log: Dictionary = {}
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


## Takes in a creature from the Creature Hall. It joins this week's work at once.
func adopt(monster_id: String) -> Dictionary:
	if not looking_for_home.has(monster_id):
		return {"ok": false, "error": "No such creature is looking for a home."}
	if coins < CreatureHall.ADOPT_COST:
		return {"ok": false, "error": "You need %d coins." % CreatureHall.ADOPT_COST}
	coins -= CreatureHall.ADOPT_COST
	looking_for_home.erase(monster_id)
	var m := CreatureHall.make(monster_id)
	monsters[monster_id] = m
	monster_order.append(monster_id)
	active_monster_id = monster_id
	history.push_front("%s moved in from the Creature Hall." % m.display_name)
	if history.size() > 8:
		history.resize(8)
	return {"ok": true, "monster_id": monster_id, "coins": coins}


func select_food(food_id: String) -> bool:
	if not WeekResolver.FOODS.has(food_id):
		return false
	selected_food = food_id
	return true


func has_acted_this_week(monster_id: String) -> bool:
	return bool(acted_this_week.get(monster_id, false))


func is_dispatched_this_week(monster_id: String) -> bool:
	return dispatched_this_week.has(monster_id)


func is_available_this_week(monster_id: String) -> bool:
	return monsters.has(monster_id) and (not has_acted_this_week(monster_id)) and (not is_dispatched_this_week(monster_id))


func dispatched_action_label(monster_id: String) -> String:
	if not dispatched_this_week.has(monster_id):
		return ""
	var ticket: Dictionary = dispatched_this_week[monster_id]
	var act_id := str(ticket.get("action_id", ""))
	if WeekResolver.ACTIONS.has(act_id):
		return str(WeekResolver.ACTIONS[act_id]["label"])
	return act_id


func acted_count_this_week() -> int:
	var count := 0
	for id in monster_order:
		if has_acted_this_week(id):
			count += 1
	return count


func dispatched_count_this_week() -> int:
	var count := 0
	for id in monster_order:
		if is_dispatched_this_week(id):
			count += 1
	return count


func pending_monster_ids() -> Array[String]:
	var pending: Array[String] = []
	for id in monster_order:
		if not has_acted_this_week(id):
			pending.append(id)
	return pending


func unassigned_monster_ids() -> Array[String]:
	var unassigned: Array[String] = []
	for id in monster_order:
		if is_available_this_week(id):
			unassigned.append(id)
	return unassigned


func pending_monster_names() -> Array[String]:
	var names: Array[String] = []
	for id in pending_monster_ids():
		var m: MonsterData = monsters[id]
		names.append(m.display_name)
	return names


func unassigned_monster_names() -> Array[String]:
	var names: Array[String] = []
	for id in unassigned_monster_ids():
		var m: MonsterData = monsters[id]
		names.append(m.display_name)
	return names


func all_acted_this_week() -> bool:
	return pending_monster_ids().is_empty()


func next_unassigned_monster_id() -> String:
	var unassigned := unassigned_monster_ids()
	if unassigned.is_empty():
		return ""
	return unassigned[0]


func next_pending_monster_id() -> String:
	var pending := pending_monster_ids()
	if pending.is_empty():
		return ""
	return pending[0]


func station_partner_names(action_id: String, for_monster_id: String = "") -> Array[String]:
	if not WeekResolver.ACTIONS.has(action_id):
		return []
	var target_id := active_monster_id if for_monster_id.is_empty() else for_monster_id
	var station := str(WeekResolver.ACTIONS[action_id]["station"])
	if station == "barn":
		return []
	var partners: Array[String] = []
	for id in monster_order:
		if id == target_id:
			continue
		if str(week_station_log.get(id, "")) == station:
			var buddy: MonsterData = monsters[id]
			partners.append(buddy.display_name)
	return partners


func preview_week_action(action_id: String, for_monster_id: String = "") -> Dictionary:
	var target_id := active_monster_id if for_monster_id.is_empty() else for_monster_id
	if not monsters.has(target_id):
		return {"ok": false, "error": "Unknown monster: %s" % target_id}
	var m: MonsterData = monsters[target_id]
	var partners := station_partner_names(action_id, target_id)
	return WeekResolver.preview_action(m, action_id, selected_food, coins, partners)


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


func dispatch_week_action(action_id: String, monster_id: String = "") -> Dictionary:
	var target_id := active_monster_id if monster_id.is_empty() else monster_id
	if not monsters.has(target_id):
		return {"ok": false, "error": "Unknown monster: %s" % target_id}
	if not WeekResolver.ACTIONS.has(action_id):
		return {"ok": false, "error": "Unknown action: %s" % action_id}
	if has_acted_this_week(target_id):
		var done_m: MonsterData = monsters[target_id]
		return {
			"ok": false,
			"error": "%s has already acted in Week %d." % [done_m.display_name, week],
			"already_acted": true,
		}
	if is_dispatched_this_week(target_id):
		var busy_m: MonsterData = monsters[target_id]
		return {
			"ok": false,
			"error": "%s is already busy with %s." % [busy_m.display_name, dispatched_action_label(target_id)],
			"already_dispatched": true,
		}

	# Reserve food cost up front so concurrent dispatches can never overspend coins.
	var effective_food_id := selected_food if WeekResolver.FOODS.has(selected_food) else "plain"
	var food: Dictionary = WeekResolver.FOODS[effective_food_id]
	var food_cost := int(food["cost"])
	var used_fallback_food := false
	if coins < food_cost:
		effective_food_id = "plain"
		food_cost = 0
		used_fallback_food = true
	else:
		coins -= food_cost

	var station := str(WeekResolver.ACTIONS[action_id]["station"])
	var ticket := {
		"monster_id": target_id,
		"action_id": action_id,
		"food_id": effective_food_id,
		"food_cost": food_cost,
		"used_fallback_food": used_fallback_food,
		"station": station,
	}
	dispatched_this_week[target_id] = ticket
	week_station_log[target_id] = station

	var next_free := next_unassigned_monster_id()
	if not next_free.is_empty():
		active_monster_id = next_free

	return {
		"ok": true,
		"monster_id": target_id,
		"action_id": action_id,
		"station": station,
		"food_used": effective_food_id,
		"food_cost": food_cost,
		"used_fallback_food": used_fallback_food,
		"pair_partners": station_partner_names(action_id, target_id),
		"coins": coins,
		"next_active_monster_id": active_monster_id,
	}


func complete_dispatched_action(monster_id: String, rng: RandomNumberGenerator) -> Dictionary:
	if not dispatched_this_week.has(monster_id):
		return {"ok": false, "error": "No dispatched action for %s." % monster_id}

	var ticket: Dictionary = dispatched_this_week[monster_id]
	dispatched_this_week.erase(monster_id)

	var m: MonsterData = monsters[monster_id]
	var action_id := str(ticket["action_id"])
	var food_id := str(ticket["food_id"])
	var reserved_cost := int(ticket["food_cost"])
	var partners := station_partner_names(action_id, monster_id)

	var result := WeekResolver.resolve_week(m, action_id, food_id, coins + reserved_cost, rng, partners)
	if not bool(result.get("ok", false)):
		coins += reserved_cost
		return result

	coins = int(result["new_coins"])
	acted_this_week[monster_id] = true

	var summary := str(result["summary"])
	if bool(ticket.get("used_fallback_food", false)) and summary.find("[Plain food: low coins]") == -1:
		summary += " [Plain food: low coins]"
		result["summary"] = summary

	var entry := "W%d: %s" % [week, summary]
	history.push_front(entry)
	if history.size() > 8:
		history.resize(8)

	var week_advanced := false
	if all_acted_this_week():
		week_advanced = true
		acted_this_week.clear()
		dispatched_this_week.clear()
		week_station_log.clear()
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
		if active_monster_id == monster_id:
			var next_free := next_unassigned_monster_id()
			if not next_free.is_empty():
				active_monster_id = next_free

	result["monster_id"] = monster_id
	result["week_advanced"] = week_advanced
	result["acted_count"] = acted_count_this_week()
	result["dispatched_count"] = dispatched_count_this_week()
	result["total_monsters"] = monster_order.size()
	result["pending_monsters"] = pending_monster_ids()
	result["unassigned_monsters"] = unassigned_monster_ids()
	result["next_week"] = week
	result["season"] = season
	result["coins"] = coins
	result["log_entry"] = entry
	return result


func perform_week_action(action_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var target_id := active_monster_id
	var dispatched := dispatch_week_action(action_id, target_id)
	if not bool(dispatched.get("ok", false)):
		return dispatched
	return complete_dispatched_action(target_id, rng)


func run_practice_spar(rng: RandomNumberGenerator) -> Dictionary:
	var result := WeekResolver.resolve_practice_spar(get_active_monster(), rival, rng)
	var tag := "WIN" if bool(result["won"]) else "LOSS"
	var entry := "Spar (%s): %s" % [tag, str(result["order_note"])]
	history.push_front(entry)
	if history.size() > 8:
		history.resize(8)
	return result


## A live practice fight for the active creature. Nothing is at stake in it.
func start_practice_battle(rng: RandomNumberGenerator) -> Battle:
	return Battle.create(get_active_monster(), rival, rng.randi())


func log_practice_battle(battle: Battle) -> void:
	var result := battle.summary()
	history.push_front("Practice: %s" % str(result["headline"]))
	if history.size() > 8:
		history.resize(8)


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
