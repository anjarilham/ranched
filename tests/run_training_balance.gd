extends SceneTree

# Simulates 6 distinct raising strategies across 80 full 12-week seasons each
# to verify that every choice (training rotation, rest, play, and foods) matters.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	var results := {}
	var strategies := [
		"reckless_might_spam",
		"smart_might_rest",
		"balanced_rotation",
		"meat_power_plan",
		"berries_bond_plan",
		"play_heavy_care",
	]

	print("=== RANCHED TRAINING & STATS BALANCE REPORT (80 x 12-week seasons per strategy) ===")
	for strat in strategies:
		var metrics := _simulate_strategy(strat, 80)
		results[strat] = metrics
		print(
			"%-20s | Power: %5.1f | M/A/W: %2.0f/%2.0f/%2.0f | Bond: %4.1f | Stress: %4.1f | Wear: %3.1fw | CupWin%%: %4.1f%% | Obey%%: %4.1f%%"
			% [
				strat,
				float(metrics["avg_power"]),
				float(metrics["avg_might"]),
				float(metrics["avg_agility"]),
				float(metrics["avg_wits"]),
				float(metrics["avg_bond"]),
				float(metrics["avg_stress"]),
				float(metrics["avg_wear"]),
				float(metrics["cup_win_rate"]) * 100.0,
				float(metrics["avg_obey"]) * 100.0,
			]
		)

	# Key balance assertions: "Every choice should be worth making."
	var reckless: Dictionary = results["reckless_might_spam"]
	var smart_rest: Dictionary = results["smart_might_rest"]
	var balanced: Dictionary = results["balanced_rotation"]
	var meat_plan: Dictionary = results["meat_power_plan"]
	var berries_plan: Dictionary = results["berries_bond_plan"]

	_assert(float(smart_rest["avg_power"]) > float(reckless["avg_power"]), "Smart resting beats reckless no-rest grinding on combat power")
	_assert(float(reckless["avg_wear"]) > float(smart_rest["avg_wear"]) + 2.0, "Reckless grinding causes meaningful lifespan wear")
	_assert(float(balanced["cup_win_rate"]) > float(reckless["cup_win_rate"]), "Balanced rotation beats reckless spam in Cup bouts")
	_assert(float(meat_plan["avg_power"]) > float(balanced["avg_power"]), "Spending coins on Meat gives a real power edge over Plain food")
	_assert(float(berries_plan["avg_obey"]) > float(meat_plan["avg_obey"]), "Spending coins on Berries yields higher Bond/order reliability than Meat")
	_assert(float(berries_plan["avg_stress"]) < float(reckless["avg_stress"]), "Berries + care keeps stress much lower than grinding")

	print("=== SPECIES COMPARISON (balanced_rotation, 40 seasons each) ===")
	for m_id in ["bramble", "cinder", "tidecoil"]:
		var sp := _simulate_species(m_id, 40)
		print(
			"%-10s (%-10s) | Power: %5.1f | M/A/W: %2.0f/%2.0f/%2.0f | V/G/Wi: %2.0f/%2.0f/%2.0f | Obey%%: %4.1f%%"
			% [
				m_id,
				str(sp["species"]),
				float(sp["avg_power"]),
				float(sp["avg_might"]),
				float(sp["avg_agility"]),
				float(sp["avg_wits"]),
				float(sp["avg_vigor"]),
				float(sp["avg_guard"]),
				float(sp["avg_will"]),
				float(sp["avg_obey"]) * 100.0,
			]
		)

	print("BALANCE_TESTS_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + msg)


func _simulate_strategy(strat: String, runs: int) -> Dictionary:
	var sum_power := 0.0
	var sum_m := 0.0
	var sum_a := 0.0
	var sum_w := 0.0
	var sum_bond := 0.0
	var sum_stress := 0.0
	var sum_wear := 0.0
	var sum_obey := 0.0
	var cup_wins := 0
	var cup_bouts := 0

	for r in range(runs):
		var rng := RandomNumberGenerator.new()
		rng.seed = 5000 + r * 31
		var state := GameState.create_default()
		state.select_monster("bramble")

		for w in range(12):
			# On Cup weeks (4, 8, 12), test Bramble against the current Cup rival before completing the week.
			state.select_monster("bramble")
			if state.weeks_until_next_cup() == 0:
				var spar := state.run_practice_spar(rng)
				cup_bouts += 1
				if bool(spar["won"]):
					cup_wins += 1
			# All 3 monsters must take an action for the week to advance.
			var bm: MonsterData = state.monsters["bramble"]
			var choice := _pick_action_and_food(strat, bm, state.coins, w)
			state.select_monster("bramble")
			state.select_food(str(choice["food"]))
			state.perform_week_action(str(choice["action"]), rng)
			for buddy_id in ["cinder", "tidecoil"]:
				state.select_monster(buddy_id)
				state.select_food("plain")
				state.perform_week_action("rest", rng)

		var fin: MonsterData = state.monsters["bramble"]
		sum_power += fin.combat_power()
		sum_m += float(fin.might)
		sum_a += float(fin.agility)
		sum_w += float(fin.wits)
		sum_bond += float(fin.bond)
		sum_stress += float(fin.stress)
		sum_wear += float(fin.lifespan_wear_weeks)
		sum_obey += float(fin.order_obedience_profile()["chance"])

	var n := float(runs)
	return {
		"avg_power": sum_power / n,
		"avg_might": sum_m / n,
		"avg_agility": sum_a / n,
		"avg_wits": sum_w / n,
		"avg_bond": sum_bond / n,
		"avg_stress": sum_stress / n,
		"avg_wear": sum_wear / n,
		"avg_obey": sum_obey / n,
		"cup_win_rate": float(cup_wins) / float(maxi(1, cup_bouts)),
	}


func _pick_action_and_food(strat: String, m: MonsterData, coins: int, week_idx: int) -> Dictionary:
	match strat:
		"reckless_might_spam":
			return {"action": "might", "food": "plain"}
		"smart_might_rest":
			if m.tiredness >= 58:
				return {"action": "rest", "food": "plain"}
			if m.same_action_streak >= 2:
				return {"action": "wits", "food": "plain"}
			return {"action": "might", "food": "plain"}
		"balanced_rotation":
			if m.tiredness >= 58:
				return {"action": "rest", "food": "plain"}
			if m.stress >= 30:
				return {"action": "play", "food": "plain"}
			var rot := ["might", "wits", "agility"]
			return {"action": rot[week_idx % 3], "food": "plain"}
		"meat_power_plan":
			if m.tiredness >= 58:
				return {"action": "rest", "food": "plain"}
			var act := "might" if (week_idx % 3 != 2) else "wits"
			var food := "meat" if coins >= 20 else "plain"
			return {"action": act, "food": food}
		"berries_bond_plan":
			if m.tiredness >= 64:
				return {"action": "rest", "food": "plain"}
			if week_idx % 4 == 1:
				return {"action": "play", "food": "berries" if coins >= 15 else "plain"}
			var act := "wits" if (week_idx % 2 == 0) else "might"
			var food := "berries" if coins >= 15 else "plain"
			return {"action": act, "food": food}
		"play_heavy_care":
			if m.tiredness >= 50:
				return {"action": "rest", "food": "plain"}
			if week_idx % 2 == 0:
				return {"action": "play", "food": "plain"}
			return {"action": "wits", "food": "plain"}
		_:
			return {"action": "rest", "food": "plain"}


func _simulate_species(monster_id: String, runs: int) -> Dictionary:
	var sum_p := 0.0
	var sum_m := 0.0
	var sum_a := 0.0
	var sum_w := 0.0
	var sum_v := 0.0
	var sum_g := 0.0
	var sum_wi := 0.0
	var sum_obey := 0.0
	var sp_name := ""

	for r in range(runs):
		var rng := RandomNumberGenerator.new()
		rng.seed = 9000 + r * 17
		var state := GameState.create_default()
		state.select_monster(monster_id)
		sp_name = state.get_active_monster().species
		for w in range(12):
			for id in state.monster_order:
				state.select_monster(id)
				if id == monster_id:
					var c := _pick_action_and_food("balanced_rotation", state.get_active_monster(), state.coins, w)
					state.select_food(str(c["food"]))
					state.perform_week_action(str(c["action"]), rng)
				else:
					state.select_food("plain")
					state.perform_week_action("rest", rng)
		var fin: MonsterData = state.monsters[monster_id]
		sum_p += fin.combat_power()
		sum_m += float(fin.might)
		sum_a += float(fin.agility)
		sum_w += float(fin.wits)
		sum_v += float(fin.vigor)
		sum_g += float(fin.guard_stat)
		sum_wi += float(fin.will_stat)
		sum_obey += float(fin.order_obedience_profile()["chance"])

	var n := float(runs)
	return {
		"species": sp_name,
		"avg_power": sum_p / n,
		"avg_might": sum_m / n,
		"avg_agility": sum_a / n,
		"avg_wits": sum_w / n,
		"avg_vigor": sum_v / n,
		"avg_guard": sum_g / n,
		"avg_will": sum_wi / n,
		"avg_obey": sum_obey / n,
	}
