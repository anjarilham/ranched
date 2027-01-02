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
## How many creatures have come from the Lab. Makes every id different.
var arrivals: int = 0
## What elders left behind for the next newcomers, the oldest first: see Retirement.gift_of.
var gifts: Array[Dictionary] = []
## Retired creatures, the latest last: {"id", "name", "species", "weeks", "generation"}.
var remembered: Array[Dictionary] = []
## Fingerprints of the files that have already given their creature: see Waking.
var woken: Array[String] = []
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


## Null when nobody lives on the ranch.
func get_active_monster() -> MonsterData:
	return monsters.get(active_monster_id)


func select_monster(monster_id: String) -> bool:
	if not monsters.has(monster_id):
		return false
	active_monster_id = monster_id
	return true


## Creatures whose last week is over.
func due_to_retire() -> Array[String]:
	return monster_order.filter(func(id: String) -> bool: return Retirement.is_due(monsters[id]))


## An elder leaves for good. Its gift waits for the next newcomer.
func retire(monster_id: String) -> Dictionary:
	if not monsters.has(monster_id) or is_dispatched_this_week(monster_id) or not Retirement.may_retire(monsters[monster_id]):
		return {"ok": false, "error": "It is not time for that."}
	var elder: MonsterData = monsters[monster_id]
	var gift := Retirement.gift_of(elder)
	gifts.append(gift)
	_forget(monster_id)
	remembered.append({"id": elder.id, "name": elder.display_name, "species": elder.species, "weeks": mini(elder.age_weeks, elder.effective_lifespan_weeks()), "generation": elder.generation})
	history.push_front("%s retired to the hills." % elder.display_name)
	if history.size() > 8:
		history.resize(8)
	# The week may have been waiting for nobody else.
	var week_advanced := not monster_order.is_empty() and all_acted_this_week()
	if week_advanced:
		_begin_next_week()
	elif active_monster_id == monster_id:
		var free := next_unassigned_monster_id()
		active_monster_id = free if free != "" or monster_order.is_empty() else monster_order[0]
	return {"ok": true, "elder": elder, "gift": gift, "week_advanced": week_advanced}


func _forget(monster_id: String) -> void:
	monsters.erase(monster_id)
	monster_order.erase(monster_id)
	acted_this_week.erase(monster_id)
	week_station_log.erase(monster_id)


## With nobody left to earn coins, the Lab helps out for free.
func creature_price() -> int:
	return 0 if monster_order.is_empty() else Lab.PRICE


## A standard creature from the Lab. It gets the oldest waiting gift, and joins
## this week's work at once.
func buy_creature(species: String) -> Dictionary:
	if not Lab.STOCK.has(species):
		return {"ok": false, "error": "The Lab does not make those."}
	var price := creature_price()
	var trouble := _cannot_take_in(price)
	if trouble != "":
		return {"ok": false, "error": trouble}
	var who := Lab.name_for(species, _names_here(), _names_gone())
	var m := MonsterData.create({"species": species, "display_name": who[0], "personality": who[1], "bond": 28, "stature": Lab.stature_for("%s %d" % [who[0], arrivals])})
	return _move_in(m, price)


## Why the sleeper in this file (from Waking.read) cannot be woken now, or "".
func waking_trouble(found: Dictionary) -> String:
	if woken.has(found["print"]):
		return "This file has already given its creature to your ranch."
	return _cannot_take_in(Waking.PRICE)


## Wakes the creature that sleeps in a file. Each file does this once per ranch.
func wake_creature(found: Dictionary) -> Dictionary:
	var trouble := waking_trouble(found)
	if trouble != "":
		return {"ok": false, "error": trouble}
	woken.append(found["print"])
	var who := Waking.sleeper(found["kind"], found["print"])
	var change := _move_in(Waking.wake(who, _names_here()), Waking.PRICE)
	change["about"] = Waking.describe(who)
	return change


## Why these two cannot be combined now, or "".
func combining_trouble(body_id: String, giver_id: String) -> String:
	if is_dispatched_this_week(body_id) or is_dispatched_this_week(giver_id):
		return "Wait until both are back from their work."
	return Combining.trouble(monsters.get(body_id), monsters.get(giver_id))


## Who would come of these two. Changes nothing.
func preview_combining(body_id: String, giver_id: String) -> MonsterData:
	return Combining.child(monsters[body_id], monsters[giver_id], _names_here(), _names_gone())


## The first gives its body, the second its colours and part. Both vanish, and
## the new one joins this week's work, so the week never ends by this. It costs
## nothing more, and the gifts of elders go on waiting.
func combine(body_id: String, giver_id: String) -> Dictionary:
	var trouble := combining_trouble(body_id, giver_id)
	if trouble != "":
		return {"ok": false, "error": trouble}
	var m := preview_combining(body_id, giver_id)
	var parents := [monsters[body_id].display_name, monsters[giver_id].display_name]
	_forget(body_id)
	_forget(giver_id)
	_settle(m, "%s and %s became %s." % [parents[0], parents[1], m.display_name])
	return {"ok": true, "monster_id": m.id, "parents": parents}


func _names_gone() -> Array:
	return remembered.map(func(r: Dictionary) -> String: return r["name"])


func _names_here() -> Array:
	return monsters.values().map(func(m: MonsterData) -> String: return m.display_name)


func _cannot_take_in(price: int) -> String:
	if monster_order.size() >= Lab.MAX_CREATURES:
		return "Your ranch is full."
	return "You need %d coins." % price if coins < price else ""


func _move_in(m: MonsterData, price: int) -> Dictionary:
	coins -= price
	var gift: Dictionary = {} if gifts.is_empty() else gifts.pop_front()
	if not gift.is_empty():
		Retirement.give(gift, m)
	_settle(m, "%s moved in from the Lab." % m.display_name)
	return {"ok": true, "monster_id": m.id, "gift": gift, "coins": coins}


func _settle(m: MonsterData, news: String) -> void:
	arrivals += 1
	m.id = "%s_%d" % [m.body(), arrivals]
	monsters[m.id] = m
	monster_order.append(m.id)
	active_monster_id = m.id
	history.push_front(news)
	if history.size() > 8:
		history.resize(8)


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

	var week_advanced := all_acted_this_week()
	if week_advanced:
		_begin_next_week()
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


func _begin_next_week() -> void:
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
	active_monster_id = monster_order[0]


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
