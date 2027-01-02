extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run_unit_tests()
	_run_new_training_tests()
	_run_concurrent_week_tests()
	_run_station_and_pair_tests()
	_test_moods()
	_test_adoption()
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
	_assert(state.get_active_monster().great_week_percent() == 22, "Great week starts at 22%% with bond 30, tiredness 0, stress 0")
	_assert(state.weeks_until_next_cup() == 3, "Pebble Cup is in 3 weeks from week 1")

	# Training tradeoff + secondary stat check: Might raises Might & Guard, lowers Agility, increases Tiredness.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var m := state.get_active_monster()
	var before_might := m.might
	var before_guard := m.guard_stat
	var before_agility := m.agility
	var res := state.perform_week_action("might", rng)
	_assert(bool(res["ok"]), "Might training succeeds")
	_assert(not bool(res["week_advanced"]), "Week does NOT advance after only 1 of 3 monsters acts")
	_assert(state.week == 1, "Still week 1 after Bramble acts")
	_assert(state.acted_count_this_week() == 1, "1 of 3 monsters recorded as acted")
	_assert(state.active_monster_id == "cinder", "Auto-selects next pending monster (Cinder)")
	_assert(m.might > before_might, "Might increased")
	_assert(m.guard_stat > before_guard, "Might drill also builds secondary Guard stat")
	_assert(m.agility == before_agility - 1, "Agility decreased by tradeoff")
	_assert(m.tiredness > 0, "Tiredness increased after Might training")

	# Acting again with Bramble in the same week is rejected safely.
	state.select_monster("bramble")
	var dup_res := state.perform_week_action("rest", rng)
	_assert(not bool(dup_res["ok"]) and bool(dup_res.get("already_acted", false)), "Bramble cannot act twice in the same week")
	_assert(state.week == 1, "Rejected duplicate action does not advance week")

	# 2nd monster (Cinder) acts -> still Week 1, auto-selects Tidecoil.
	state.select_monster("cinder")
	var cinder_res := state.perform_week_action("agility", rng)
	_assert(bool(cinder_res["ok"]) and not bool(cinder_res["week_advanced"]), "Week still does not advance after 2 of 3 monsters act")
	_assert(state.week == 1, "Still week 1 after 2 monsters act")
	_assert(state.active_monster_id == "tidecoil", "Auto-selects final pending monster (Tidecoil)")

	# 3rd monster (Tidecoil) acts -> NOW advances to Week 2 and resets to Bramble!
	var tide_res := state.perform_week_action("wits", rng)
	_assert(bool(tide_res["ok"]) and bool(tide_res["week_advanced"]), "Week advances once all 3 monsters have acted")
	_assert(state.week == 2, "Week advanced to 2 after all 3 acted")
	_assert(state.acted_count_this_week() == 0, "Acted tracking resets for Week 2")
	_assert(state.active_monster_id == "bramble", "Week 2 starts back on Bramble")

	# Rest reduces tiredness & stress for Bramble in Week 2.
	var rest_res := state.perform_week_action("rest", rng)
	_assert(bool(rest_res["ok"]), "Rest succeeds in Week 2")
	_assert(m.tiredness == 0, "Rest clears tiredness down to 0")
	_assert(m.stress == 0, "Rest lowers stress back to 0")

	# Food cost fallback when coins are insufficient (Cinder's turn in Week 2).
	state.coins = 5
	state.select_food("meat")
	var fallback_res := state.perform_week_action("agility", rng)
	_assert(str(fallback_res["food_used"]) == "plain", "Falls back to plain food when coins are too low")
	_assert(state.coins >= 5, "Coins never go negative on food fallback")

	# Intelligence (wits) + Bond obedience profile increases with stats and drops with stress.
	var low_m := MonsterData.create({"wits": 4, "bond": 10, "stress": 50})
	var high_m := MonsterData.create({"wits": 25, "bond": 85, "stress": 0})
	_assert(
		float(high_m.order_obedience_profile()["chance"]) > float(low_m.order_obedience_profile()["chance"]),
		"Higher wits, higher bond, and lower stress raise sideline order obedience"
	)

	# Practice spar returns structured result.
	var spar := state.run_practice_spar(rng)
	_assert(spar.has("won") and spar.has("order_note") and spar.has("risk_label"), "Practice spar reports outcome, risk label, and order note")


func _run_new_training_tests() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337

	# 1. Species affinities: Cragback gains more Might than Streamwyrm on identical Might drill.
	var crag := MonsterData.create({"species": "Cragback", "age_weeks": 16})
	var wyrm := MonsterData.create({"species": "Streamwyrm", "age_weeks": 16})
	var crag_prev := WeekResolver.preview_action(crag, "might", "plain", 100)
	var wyrm_prev := WeekResolver.preview_action(wyrm, "might", "plain", 100)
	_assert(int(crag_prev["max_gain"]) > int(wyrm_prev["max_gain"]), "Cragback has higher Might growth than Streamwyrm")

	# 2. Life stages & growth curve: Prime stage grows faster than Whelp and Elder.
	var whelp := MonsterData.create({"species": "Cragback", "age_weeks": 2})
	var prime := MonsterData.create({"species": "Cragback", "age_weeks": 20})
	var elder := MonsterData.create({"species": "Cragback", "age_weeks": 46})
	_assert(whelp.life_stage() == "Whelp", "Age 2 is Whelp")
	_assert(prime.life_stage() == "Prime", "Age 20 is Prime")
	_assert(elder.life_stage() == "Elder", "Age 46 is Elder")
	_assert(prime.stage_growth_multiplier() > whelp.stage_growth_multiplier(), "Prime grows faster than Whelp")
	_assert(prime.stage_growth_multiplier() > elder.stage_growth_multiplier(), "Prime grows faster than Elder")

	# 3. Drill mastery leveling increases station gains after repeated training.
	var learner := MonsterData.create({"species": "Embercrest", "age_weeks": 16})
	var lv1_prev := WeekResolver.preview_action(learner, "agility", "plain", 100)
	learner.drill_xp["agility"] = 12
	var lv4_prev := WeekResolver.preview_action(learner, "agility", "plain", 100)
	_assert(learner.drill_level("agility") == 4, "12 drill XP reaches Lv.4")
	_assert(int(lv4_prev["min_gain"]) > int(lv1_prev["min_gain"]), "Lv.4 drill yields stronger gains than Lv.1")

	# 4. Stale routine penalty triggers on 3rd consecutive identical training drill.
	var grinder := MonsterData.create({"species": "Cragback", "age_weeks": 16})
	WeekResolver.resolve_week(grinder, "might", "plain", 100, rng)
	WeekResolver.resolve_week(grinder, "might", "plain", 100, rng)
	var third := WeekResolver.resolve_week(grinder, "might", "plain", 100, rng)
	_assert(bool(third["stale_routine"]), "3rd identical hard drill in a row flags stale routine")

	# 5. Favorite food grants bonus Bond and stress relief.
	var bramble_fav := WeekResolver.preview_action(MonsterData.create({"species": "Cragback"}), "might", "meat", 100)
	var bramble_plain := WeekResolver.preview_action(MonsterData.create({"species": "Cragback"}), "might", "plain", 100)
	_assert(bool(bramble_fav["favorite_food"]), "Meat is Cragback's favorite food")
	_assert(int(bramble_fav["bond_delta"]) > int(bramble_plain["bond_delta"]), "Favorite food gives extra Bond")

	# 6. Overwork adds lifespan wear and eventually unlocks Spiteful trait.
	var pushed := MonsterData.create({"species": "Cragback", "tiredness": 84, "age_weeks": 10})
	var w1 := WeekResolver.resolve_week(pushed, "might", "plain", 100, rng)
	_assert(int(w1["wear_added"]) >= 1, "Overworking adds lifespan wear")
	pushed.tiredness = 84
	WeekResolver.resolve_week(pushed, "agility", "plain", 100, rng)
	_assert(pushed.traits.has("Spiteful"), "Repeated overwork unlocks Spiteful trait")

	# 7. Serialization round-trip preserves all stats, drill XP, traits, and wear.
	var snap := pushed.to_dict()
	var restored := MonsterData.from_dict(snap)
	_assert(restored.might == pushed.might and restored.guard_stat == pushed.guard_stat, "Round-trip preserves stats")
	_assert(restored.lifespan_wear_weeks == pushed.lifespan_wear_weeks, "Round-trip preserves lifespan wear")
	_assert(restored.traits.has("Spiteful"), "Round-trip preserves unlocked traits")
	_assert(restored.drill_xp["might"] == pushed.drill_xp["might"], "Round-trip preserves drill XP")


func _run_concurrent_week_tests() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2468
	var state := GameState.create_default()
	# Start with 40 coins: Meat costs 20. Dispatching Meat for all 3 concurrently must reserve coins immediately.
	state.select_food("meat")

	var d1 := state.dispatch_week_action("might")
	_assert(bool(d1["ok"]) and str(d1["monster_id"]) == "bramble", "Bramble dispatched immediately")
	_assert(str(d1["food_used"]) == "meat" and state.coins == 20, "First Meat reserved 20 coins immediately")
	_assert(state.active_monster_id == "cinder", "Focus jumps immediately to Cinder while Bramble walks")
	_assert(state.week == 1 and state.dispatched_count_this_week() == 1, "Still Week 1 with 1 monster working")

	# Re-dispatching Bramble while already walking is rejected safely.
	var dup := state.dispatch_week_action("rest", "bramble")
	_assert(not bool(dup["ok"]) and bool(dup.get("already_dispatched", false)), "Cannot dispatch a monster that is already working")

	var d2 := state.dispatch_week_action("agility")
	_assert(bool(d2["ok"]) and str(d2["monster_id"]) == "cinder", "Cinder dispatched concurrently while Bramble walks")
	_assert(str(d2["food_used"]) == "meat" and state.coins == 0, "Second Meat reserved final 20 coins")
	_assert(state.active_monster_id == "tidecoil", "Focus jumps immediately to Tidecoil")

	var d3 := state.dispatch_week_action("wits")
	_assert(bool(d3["ok"]) and str(d3["monster_id"]) == "tidecoil", "Tidecoil dispatched concurrently while Bramble & Cinder walk")
	_assert(str(d3["food_used"]) == "plain" and bool(d3["used_fallback_food"]), "Third Meat falls back to plain cleanly when coins are 0")
	_assert(state.dispatched_count_this_week() == 3 and state.acted_count_this_week() == 0, "All 3 monsters working concurrently")
	_assert(state.week == 1, "Still Week 1 while all 3 are working")

	# Out-of-order completion: Tidecoil finishes 1st, Bramble 2nd, Cinder 3rd.
	var c1 := state.complete_dispatched_action("tidecoil", rng)
	_assert(bool(c1["ok"]) and not bool(c1["week_advanced"]), "1st completion (Tidecoil) keeps Week 1")
	_assert(state.week == 1 and state.acted_count_this_week() == 1 and state.dispatched_count_this_week() == 2, "1 done, 2 still working")

	var c2 := state.complete_dispatched_action("bramble", rng)
	_assert(bool(c2["ok"]) and not bool(c2["week_advanced"]), "2nd completion (Bramble) keeps Week 1")
	_assert(state.week == 1 and state.acted_count_this_week() == 2 and state.dispatched_count_this_week() == 1, "2 done, 1 still working")

	var c3 := state.complete_dispatched_action("cinder", rng)
	_assert(bool(c3["ok"]) and bool(c3["week_advanced"]), "3rd completion (Cinder) advances to Week 2")
	_assert(state.week == 2 and state.acted_count_this_week() == 0 and state.dispatched_count_this_week() == 0, "Week 2 starts cleanly with 0 acted and 0 dispatched")
	_assert(state.active_monster_id == "bramble", "Week 2 resets selection to Bramble")
	_assert(state.coins == 30, "All 3 training stipends (+10 each) awarded cleanly after reserved food costs")


func _run_station_and_pair_tests() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31415
	var state := GameState.create_default()

	# 1. Water Course builds Vigor & Agility with zero stat penalty and gentler tiredness.
	var tide: MonsterData = state.monsters["tidecoil"]
	var v0 := tide.vigor
	var a0 := tide.agility
	var m0 := tide.might
	var w0 := tide.wits
	var water_prev := state.preview_week_action("water", "tidecoil")
	_assert(bool(water_prev["ok"]) and str(water_prev["penalty"]).is_empty(), "Water Course has no stat penalty")
	state.select_monster("tidecoil")
	var water_res := state.perform_week_action("water", rng)
	_assert(bool(water_res["ok"]) and str(water_res["station"]) == "water_course", "Water drill maps to water_course station")
	_assert(tide.vigor > v0 and tide.agility > a0, "Water Course raises both Vigor and Agility")
	_assert(tide.might == m0 and tide.wits == w0, "Water Course causes zero stat drops")

	# 2. Pair Training on Sparring Ring: Bramble + Cinder both spar -> both get Pair Bonus!
	state.select_monster("bramble")
	var bramble_solo_prev := state.preview_week_action("spar", "bramble")
	state.dispatch_week_action("spar", "bramble")
	var cinder_pair_prev := state.preview_week_action("spar", "cinder")
	_assert(bool(cinder_pair_prev["pair_bonus"]), "Cinder sees Pair Bonus preview when Bramble is at Sparring Ring")
	_assert(int(cinder_pair_prev["bond_delta"]) == int(bramble_solo_prev["bond_delta"]) + TrainingConfig.PAIR_TRAIN_BOND_BONUS, "Pair Training grants extra Bond")
	state.dispatch_week_action("spar", "cinder")

	# Both Bramble (dispatched 1st) and Cinder (dispatched 2nd) receive Pair Bonus on completion!
	var b_done := state.complete_dispatched_action("bramble", rng)
	var c_done := state.complete_dispatched_action("cinder", rng)
	_assert(bool(b_done["pair_bonus"]) and bool(c_done["pair_bonus"]), "Both paired monsters receive Pair Bonus when dispatched concurrently")
	_assert(str(b_done["summary"]).find("Pair w/ Cinder") != -1, "Bramble log notes Pair w/ Cinder")
	_assert(str(c_done["summary"]).find("Pair w/ Bramble") != -1, "Cinder log notes Pair w/ Bramble")
	_assert(state.week == 2, "Week advances cleanly after all 3 finished")

	# 3. Pack Play bonus in Grazing Meadow when 2 monsters play in the same week.
	state.dispatch_week_action("play", "bramble")
	var play_pair_prev := state.preview_week_action("play", "cinder")
	_assert(bool(play_pair_prev["pair_bonus"]), "Pack Play activates when 2 monsters play in the meadow")
	_assert(int(play_pair_prev["bond_delta"]) >= 12, "Pack Play gives boosted Bond")


func _run_soak_test() -> void:
	var state := GameState.create_default()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270101
	var action_keys := ["might", "agility", "wits", "water", "spar", "rest", "play"]
	var food_keys := ["plain", "meat", "berries"]

	for step in range(300):
		var pending := state.pending_monster_ids()
		var m_id: String = pending[rng.randi_range(0, pending.size() - 1)]
		state.select_monster(m_id)
		state.select_food(food_keys[rng.randi_range(0, food_keys.size() - 1)])
		var act: String = action_keys[rng.randi_range(0, action_keys.size() - 1)]
		var res := state.perform_week_action(act, rng)
		if not bool(res.get("ok", false)):
			_assert(false, "Soak step %d failed" % step)
			return
		var m: MonsterData = state.monsters[m_id]
		if m.might < 1 or m.agility < 1 or m.wits < 1 or m.tiredness < 0 or m.tiredness > 100 or m.stress < 0 or m.stress > 100 or m.bond < 0 or m.bond > 100 or state.coins < 0:
			_assert(false, "Invariant broken at soak step %d" % step)
			return
		if step % 15 == 0:
			var spar := state.run_practice_spar(rng)
			if str(spar.get("order_note", "")).is_empty():
				_assert(false, "Empty spar note at step %d" % step)
				return

	_assert(true, "300-week randomized soak test preserved all invariants")


func _test_adoption() -> void:
	var rng := RandomNumberGenerator.new()
	var state := GameState.create_default()
	var first: String = state.looking_for_home[0]
	_assert(not bool(state.adopt("bramble")["ok"]), "A creature you have cannot be adopted")
	_assert(bool(state.adopt(first)["ok"]) and state.coins == 40 - CreatureHall.ADOPT_COST, "Adopting costs coins")
	_assert(state.active_monster_id == first and state.monster_order.size() == 4 and not state.looking_for_home.has(first), "The newcomer joins the ranch")
	_assert(not bool(state.adopt(first)["ok"]) and not bool(state.adopt(state.looking_for_home[0])["ok"]), "Not twice, and not without coins")
	for id in state.monster_order:
		_assert(state.week == 1, "The week waits for all four")
		state.select_monster(id)
		state.perform_week_action("play", rng)
	_assert(state.week == 2, "The week ends when all four have acted")
	for id in CreatureHall.RESIDENTS:
		var m := CreatureHall.make(id)
		_assert(SpeciesCatalog.SPECIES.has(m.species) and BattleMoves.SETS.has(m.species) and BattleMoves.FAVOURITE_BAND.has(m.species), "%s has stats and moves" % m.display_name)


func _test_moods() -> void:
	for c in [[0, 0, 30, [], "calm"], [0, 0, 50, [], "happy"], [60, 0, 90, [], "tired"], [0, 60, 90, [], "worried"], [90, 90, 90, [], "tired"], [0, 0, 19, [], "sulky"], [0, 0, 30, ["Spiteful"], "sulky"]]:
		var m := MonsterData.create({"species": "Cragback", "tiredness": c[0], "stress": c[1], "bond": c[2], "traits": c[3]})
		_assert(m.mood() == c[4], "Tiredness %d, stress %d, bond %d %s looks %s" % [c[0], c[1], c[2], c[3], c[4]])
