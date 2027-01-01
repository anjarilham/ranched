extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run_multi_seed_soak()
	_run_edge_cases()
	print("LONG_TESTS_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + msg)


func _run_multi_seed_soak() -> void:
	var action_keys := ["might", "agility", "wits", "water", "spar", "rest", "play"]
	var food_keys := ["plain", "meat", "berries"]
	var total_weeks := 0
	var total_spars := 0
	var spar_wins := 0

	for seed_val in [101, 202, 303, 404, 505]:
		var state := GameState.create_default()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val

		for step in range(400):
			var pending := state.pending_monster_ids()
			var m_id: String = pending[rng.randi_range(0, pending.size() - 1)]
			state.select_monster(m_id)
			state.select_food(food_keys[rng.randi_range(0, food_keys.size() - 1)])
			var act: String = action_keys[rng.randi_range(0, action_keys.size() - 1)]
			var res := state.perform_week_action(act, rng)
			if not bool(res.get("ok", false)):
				_assert(false, "Seed %d step %d failed" % [seed_val, step])
				return
			total_weeks += 1

			for id in state.monster_order:
				var m: MonsterData = state.monsters[id]
				if m.might < 1 or m.might > 999 or m.agility < 1 or m.agility > 999 or m.wits < 1 or m.wits > 999:
					_assert(false, "Stat out of bounds for %s on seed %d step %d" % [id, seed_val, step])
					return
				if m.tiredness < 0 or m.tiredness > 100 or m.bond < 0 or m.bond > 100:
					_assert(false, "Condition meter out of bounds for %s on seed %d step %d" % [id, seed_val, step])
					return
			if state.coins < 0:
				_assert(false, "Negative coins on seed %d step %d" % [seed_val, step])
				return
			if state.week < 1 or state.week > GameState.TOTAL_WEEKS:
				_assert(false, "Week out of range on seed %d step %d" % [seed_val, step])
				return

			if step % 10 == 0:
				var spar := state.run_practice_spar(rng)
				total_spars += 1
				if bool(spar.get("won", false)):
					spar_wins += 1

	_assert(total_weeks == 2000, "Completed 2000 simulated weeks across 5 seeds")
	_assert(total_spars == 200 and spar_wins > 0 and spar_wins < total_spars, "Practice spars produce both wins and losses (%d/%d)" % [spar_wins, total_spars])


func _run_edge_cases() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	var state := GameState.create_default()

	# Invalid action rejected safely without mutating week or coins.
	var prev_week := state.week
	var prev_coins := state.coins
	var bad := state.perform_week_action("invalid_action", rng)
	_assert(not bool(bad.get("ok", true)), "Invalid action is rejected")
	_assert(state.week == prev_week and state.coins == prev_coins, "Invalid action leaves state unchanged")

	# Overworked monster penalty triggers cleanly at tiredness >= 75.
	var m := state.get_active_monster()
	m.tiredness = 85
	var overworked_res := state.perform_week_action("might", rng)
	_assert(bool(overworked_res.get("overworked", false)), "Overworked penalty triggers at tiredness >= 75")

	# Selecting unknown monster/food returns false safely.
	_assert(not state.select_monster("unknown"), "Unknown monster rejected")
	_assert(not state.select_food("gold_steak"), "Unknown food rejected")
