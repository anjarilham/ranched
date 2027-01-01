extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run_unit_tests()
	_run_soak_test()
	print("SIM_TESTS_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + msg)


func _run_unit_tests() -> void:
	var state := GameState.create_default()
	_assert(state.week == 1, "Starts at week 1")
	_assert(state.coins == 40, "Starts with 40 coins")
	_assert(state.monsters.size() == 3, "Has 3 starter creatures")
	_assert(state.get_active_monster().display_name == "Bramble", "Bramble is initial active creature")
	_assert(state.get_active_monster().great_week_percent() == 22, "Great week starts at 22%% with bond 30, tiredness 0")
	_assert(state.weeks_until_next_cup() == 3, "Pebble Cup is in 3 weeks from week 1")

	# Training tradeoff check: Might raises Might, lowers Agility, increases Tiredness.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var before_might := state.get_active_monster().might
	var before_agility := state.get_active_monster().agility
	var res := state.perform_week_action("might", rng)
	_assert(bool(res["ok"]), "Might training succeeds")
	_assert(state.get_active_monster().might > before_might, "Might increased")
	_assert(state.get_active_monster().agility == before_agility - 1, "Agility decreased by tradeoff")
	_assert(state.get_active_monster().tiredness == 24, "Tiredness increased by 24")
	_assert(state.week == 2, "Week advanced to 2")

	# Rest reduces tiredness.
	var rest_res := state.perform_week_action("rest", rng)
	_assert(bool(rest_res["ok"]), "Rest succeeds")
	_assert(state.get_active_monster().tiredness == 0, "Rest clears tiredness down to 0")

	# Food cost fallback when coins are insufficient.
	state.coins = 5
	state.select_food("meat")
	var fallback_res := state.perform_week_action("agility", rng)
	_assert(str(fallback_res["food_used"]) == "plain", "Falls back to plain food when coins are too low")
	_assert(state.coins >= 5, "Coins never go negative on food fallback")

	# Intelligence (wits) + Bond obedience profile increases with stats.
	var low_m := MonsterData.create({"wits": 4, "bond": 10})
	var high_m := MonsterData.create({"wits": 25, "bond": 85})
	_assert(
		float(high_m.order_obedience_profile()["chance"]) > float(low_m.order_obedience_profile()["chance"]),
		"Higher wits and bond raise sideline order obedience"
	)

	# Practice spar returns structured result.
	var spar := state.run_practice_spar(rng)
	_assert(spar.has("won") and spar.has("order_note"), "Practice spar reports outcome and sideline order note")


func _run_soak_test() -> void:
	# Longer stress check: 300 simulated weeks across randomized actions/foods/monsters.
	var state := GameState.create_default()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270101
	var action_keys := ["might", "agility", "wits", "rest", "play"]
	var food_keys := ["plain", "meat", "berries"]

	for step in range(300):
		var m_id: String = state.monster_order[rng.randi_range(0, state.monster_order.size() - 1)]
		state.select_monster(m_id)
		state.select_food(food_keys[rng.randi_range(0, food_keys.size() - 1)])
		var act: String = action_keys[rng.randi_range(0, action_keys.size() - 1)]
		var res := state.perform_week_action(act, rng)
		if not bool(res.get("ok", false)):
			_assert(false, "Soak step %d failed" % step)
			return
		var m := state.get_active_monster()
		if m.might < 1 or m.agility < 1 or m.wits < 1 or m.tiredness < 0 or m.tiredness > 100 or m.bond < 0 or m.bond > 100 or state.coins < 0:
			_assert(false, "Invariant broken at soak step %d" % step)
			return
		if step % 15 == 0:
			var spar := state.run_practice_spar(rng)
			if str(spar.get("order_note", "")).is_empty():
				_assert(false, "Empty spar note at step %d" % step)
				return

	_assert(true, "300-week randomized soak test preserved all invariants")
