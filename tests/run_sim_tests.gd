extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run_unit_tests()
	_run_new_training_tests()
	_run_concurrent_week_tests()
	_run_station_and_pair_tests()
	_test_moods()
	_test_lab()
	_test_waking()
	_test_retirement()
	_test_combining()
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


func _test_lab() -> void:
	var rng := RandomNumberGenerator.new()
	var state := GameState.create_default()
	_assert(not bool(state.buy_creature("Cup Rival")["ok"]), "The Lab only sells what it can make")
	var first := state.buy_creature("Juggler Octopus")
	var id: String = first["monster_id"]
	_assert(bool(first["ok"]) and state.coins == 40 - Lab.PRICE and state.monsters[id].display_name == "Pip", "A creature costs coins")
	_assert(state.active_monster_id == id and state.monster_order.size() == 4, "The newcomer joins the ranch")
	_assert(not bool(state.buy_creature("Cottage Crab")["ok"]), "Not without coins")
	for who in state.monster_order:
		_assert(state.week == 1, "The week waits for all four")
		state.select_monster(who)
		state.perform_week_action("play", rng)
	_assert(state.week == 2, "The week ends when all four have acted")
	state.coins = 500
	state.buy_creature("Cragback")
	state.buy_creature("Cragback")
	var names := state.monster_order.map(func(i: String) -> String: return state.monsters[i].display_name)
	_assert(names == ["Bramble", "Cinder", "Tidecoil", "Pip", "Thistle", "Briar"] and state.monsters.size() == 6, "Several of one species live side by side, each with its own name: %s" % str(names))
	_assert(state.monsters[state.monster_order[4]].body() == "bramble" and state.coins == 440, "and share a body")
	_assert(not bool(state.buy_creature("Cragback")["ok"]) and state.coins == 440, "A full ranch takes nobody in")
	for species in Lab.STOCK:
		_assert(SpeciesCatalog.SPECIES.has(species) and SpeciesCatalog.SPECIES[species].has("body") and BattleMoves.SETS.has(species) and BattleMoves.FAVOURITE_BAND.has(species), "%s has stats, a body and moves" % species)
		_assert(Lab.STOCK[species]["names"].size() >= Lab.MAX_CREATURES, "%s has names enough" % species)


func _test_waking() -> void:
	var folder := "user://waking_test"
	DirAccess.make_dir_recursive_absolute(folder)
	var put := func(title: String, bytes: PackedByteArray) -> String:
		var file := FileAccess.open(folder.path_join(title), FileAccess.WRITE)
		file.store_buffer(bytes)
		file.close()
		return folder.path_join(title)
	var song := Waking.read(put.call("Song.MP3", "la la la".to_utf8_buffer()))
	_assert(song["ok"] and song["kind"] == "music" and song["name"] == "Song.MP3", "A file is read, and its kind known")
	_assert(FileAccess.get_file_as_string(folder + "/Song.MP3") == "la la la", "and left as it was")
	var copy := Waking.read(put.call("copy.mp3", "la la la".to_utf8_buffer()))
	_assert(copy["print"] == song["print"] and Waking.sleeper("music", copy["print"]) == Waking.sleeper("music", song["print"]), "The same contents give the same creature")
	_assert(Waking.read(put.call("other.mp3", "la la lo".to_utf8_buffer()))["print"] != song["print"], "Other contents do not")
	# These must never change by accident: players count on their files.
	_assert(song["print"] == "595767fe11c347d252f61a07b9e4aa76", "The fingerprint is the same on every computer: %s" % song["print"])
	_assert(Waking.sleeper("music", song["print"]) == {"species": "Fuse Ferret", "mixed_with": "cottage_crab", "name": "Amber", "nature": "Dreams of Numbers", "swaps": [["agility", "might"], ["guard", "vigor"]], "stature": 101}, "and so is the creature: %s" % JSON.stringify(Waking.sleeper("music", song["print"])))
	var large := PackedByteArray()
	large.resize(Waking.SLICE * 3 + 5000)
	var first := Waking.read(put.call("large.bin", large))
	large[large.size() - 3] = 7
	var second := Waking.read(put.call("large.bin", large))
	_assert(first["ok"] and first["kind"] == "other" and first["print"] != second["print"], "A change at the end of a large file is noticed")
	for bad in [put.call("empty.txt", PackedByteArray()), folder, folder + "/not_there.txt"]:
		var answer := Waking.read(bad)
		_assert(not answer["ok"] and answer["error"] != "", "%s cannot be woken: %s" % [bad, answer.get("error", "")])
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

	# Many files of every kind.
	var looks := {}
	for kind in Waking.KINDS:
		var of_species := {}
		for i in range(600):
			var who := Waking.sleeper(kind, "%x" % i)
			of_species[who["species"]] = of_species.get(who["species"], 0) + 1
			looks[who["species"] + who["mixed_with"]] = true
			var m := Waking.wake(who, [])
			var plain := MonsterData.create({"species": who["species"]})
			var fair := m.wits == plain.wits and m.traits == plain.traits and m.might + m.agility == plain.might + plain.agility and m.vigor + m.guard_stat + m.will_stat == plain.vigor + plain.guard_stat + plain.will_stat
			if not fair or mini(m.might, m.agility) < mini(4, mini(plain.might, plain.agility)) or m.max_lifespan_weeks != plain.max_lifespan_weeks or m.mixed_with == m.body():
				_assert(false, "No file gives a stronger creature: %s" % str(who))
		for i in range(600, 12000):
			var who := Waking.sleeper(kind, "%x" % i)
			looks[who["species"] + who["mixed_with"]] = true
		var most: int = of_species[Waking.KINDS[kind]["species"]]
		_assert(most > 300 and most < 420 and of_species.size() == Lab.STOCK.size(), "A %s leans towards its species, with surprises: %s" % [kind, str(of_species)])
	_assert(looks.size() == 361, "There are 361 looks: %d" % looks.size())
	for body in SpeciesCatalog.PARTS:
		var facts: Dictionary = CreatureRig.SCULPTED[body].get_script_constant_map()
		_assert(facts.has("PALETTE") and facts.has("PLAN") and facts.has("GIFT") == (SpeciesCatalog.PARTS[body] != ""), "%s can be mixed" % body)
	for species in Lab.STOCK:
		for who in Lab.STOCK[species]["names"]:
			_assert(not Waking.NAMES.has(who[0]), "%s is not also a name for the woken" % who[0])

	var state := GameState.create_default()
	_assert(not state.wake_creature(song)["ok"] and state.woken.is_empty(), "Waking costs more than the first coins")
	state.coins = 200
	state.gifts.append({"from": "Old Moss", "stats": {"might": 9}, "bond": 12, "trait": "Devoted", "generation": 2})
	var woken := state.wake_creature(song)
	var m: MonsterData = state.monsters[woken["monster_id"]]
	_assert(woken["ok"] and state.coins == 150 and state.active_monster_id == m.id and m.traits.has("Devoted") and m.generation == 2, "A woken creature moves in, and gets the waiting gift")
	_assert(not state.wake_creature(copy)["ok"] and state.coins == 150, "A file works once on a ranch, whatever it is called")
	var twin := Waking.wake(Waking.sleeper("music", song["print"]), [m.display_name])
	_assert(twin.display_name != m.display_name, "Two on one ranch never share a name")
	state.wake_creature({"kind": "other", "print": "a"})
	state.wake_creature({"kind": "other", "print": "b"})
	_assert(state.monster_order.size() == 6 and not state.wake_creature({"kind": "other", "print": "c"})["ok"] and state.woken.size() == 3, "A full ranch wakes nobody, and the file is not used up")


func _test_retirement() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var state := GameState.create_default()
	_assert(not bool(state.retire("bramble")["ok"]) and state.due_to_retire().is_empty(), "A young creature cannot retire")
	var b: MonsterData = state.monsters["bramble"]
	b.age_weeks = 47
	b.might = 110
	b.bond = 80
	b.traits.append("Spiteful")
	b.traits.append("Scholar")
	_assert(b.weeks_left() == 2 and Retirement.may_retire(b), "An elder may retire early")
	for week in range(2):
		_assert(state.due_to_retire().is_empty(), "It can work its last weeks")
		for id in state.monster_order:
			state.select_monster(id)
			state.perform_week_action("rest", rng)
	_assert(state.due_to_retire() == ["bramble"], "After its last week its time has come")
	_assert(bool(state.retire("bramble")["ok"]) and state.monster_order == ["cinder", "tidecoil"] and state.active_monster_id == "cinder", "It leaves a free place")
	_assert(state.remembered.size() == 1 and state.remembered[0]["weeks"] == 48 and state.due_to_retire().is_empty(), "The elder is remembered")
	state.coins = 100
	var c: MonsterData = state.monsters[state.buy_creature("Grumble Cloud")["monster_id"]]
	var plain := MonsterData.create({"species": "Grumble Cloud"})
	_assert(c.might == plain.might + 12 and c.bond > 40 and c.generation == 2 and c.life_stage() == "Whelp", "Its gift goes to the next newcomer, whatever its species")
	_assert(c.traits.has(plain.traits[0]) and c.traits.has("Scholar") and not c.traits.has("Spiteful"), "with only the good trait")
	var d: MonsterData = state.monsters[state.buy_creature("Cragback")["monster_id"]]
	_assert(state.gifts.is_empty() and d.might == 10 and d.generation == 1 and d.display_name == "Thistle", "One gift is for one newcomer, and nobody takes the name of the retired")
	# The week must not wait for one that has left.
	state = GameState.create_default()
	state.monsters["tidecoil"].age_weeks = 49
	for id in ["bramble", "cinder"]:
		state.select_monster(id)
		state.perform_week_action("rest", rng)
	_assert(state.week == 1 and bool(state.retire("tidecoil")["week_advanced"]) and state.week == 2 and state.pending_monster_ids().size() == 2, "The week ends when the last one to work retires")
	state.monsters["cinder"].age_weeks = 43
	state.dispatch_week_action("rest", "cinder")
	_assert(not bool(state.retire("cinder")["ok"]), "Nobody retires on the way to work")
	# Everybody gone.
	state = GameState.create_default()
	for id in ["bramble", "cinder", "tidecoil"]:
		state.monsters[id].age_weeks = 90
		state.retire(id)
	state.coins = 3
	_assert(state.get_active_monster() == null and state.week == 1 and state.creature_price() == 0, "An empty ranch is possible")
	_assert(not bool(state.perform_week_action("rest", rng)["ok"]), "but nobody works there")
	_assert(bool(state.buy_creature("Cottage Crab")["ok"]) and state.coins == 3 and state.creature_price() == Lab.PRICE, "and the Lab gives one creature for free")
	_assert(not bool(state.buy_creature("Cottage Crab")["ok"]) and state.gifts.size() == 2, "but only one, and the other gifts wait")
	# The gift levels off instead of growing for ever.
	var starts: Array[int] = []
	state = GameState.create_default()
	while starts.size() < 24:
		state.coins = 500
		for id in state.monster_order.duplicate():
			state.select_monster(id)
			var m := state.get_active_monster()
			state.perform_week_action("rest" if m.tiredness > 55 else ["might", "agility", "wits", "water", "spar"][rng.randi() % 5], rng)
		for id in state.due_to_retire():
			var species: String = state.monsters[id].species
			state.retire(id)
			state.buy_creature(species)
			var m := state.get_active_monster()
			var base: Dictionary = SpeciesCatalog.get_profile(species)["base_stats"]
			var extra := 0
			for stat in base:
				extra += m.get_stat(stat) - int(base[stat])
			starts.append(extra)
	_assert(starts.slice(-6).max() < 90 and starts.slice(-6).max() < starts.slice(0, 9).max() + 20, "What is handed down levels off: %s" % str(starts))


func _test_combining() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var state := GameState.create_default()
	state.coins = 200
	var pip: String = state.buy_creature("Juggler Octopus")["monster_id"]
	var before := JSON.stringify(SaveFile.pack(state))
	for pair in [["bramble", "bramble"], ["bramble", "nobody"], ["nobody", "bramble"], ["", ""]]:
		_assert(not state.combine(pair[0], pair[1])["ok"], "%s cannot be combined" % str(pair))
	var seen := state.preview_combining("bramble", pip)
	_assert(JSON.stringify(SaveFile.pack(state)) == before, "A refusal and a preview change nothing")
	_assert(seen.species == "Cragback" and seen.mixed_with == "juggler_octopus" and state.preview_combining(pip, "bramble").mixed_with == "bramble", "The first gives the body, the second its looks")
	_assert(seen.learned_move == "spare_ball" and Combining.describe_move(seen) == "With its juggling balls comes Spare Ball, a move from afar, instead of Knuckle Jab.", "and the move of its part: " + Combining.describe_move(seen))
	_assert(seen.display_name == "Thistle" and seen.age_weeks == 1 and seen.generation == 2, "It is young, and someone new")
	var bought := MonsterData.create({"species": "Cragback"})
	_assert(seen.might == bought.might and seen.vigor == bought.vigor and seen.traits == bought.traits, "Two who never learned anything hand nothing down")
	# What they learned counts, whatever their age, and the best trait of each.
	state.monsters["bramble"].might = 60
	state.monsters["bramble"].traits.append("Steady")
	state.monsters[pip].wits = 59
	state.monsters[pip].traits.append("Scholar")
	state.monsters[pip].generation = 4
	state.gifts.append({"from": "Old Moss", "stats": {"might": 9}, "bond": 12, "trait": "Devoted", "generation": 2})
	for id in ["bramble", "cinder", "tidecoil"]:
		state.select_monster(id)
		state.perform_week_action("rest", rng)
	state.dispatch_week_action("rest", pip)
	_assert(not state.combine("bramble", pip)["ok"], "Nobody is combined on the way to work")
	state.dispatched_this_week.clear()
	seen = state.preview_combining("bramble", pip)
	var coins := state.coins
	var change := state.combine("bramble", pip)
	var m: MonsterData = state.monsters[change["monster_id"]]
	seen.id = m.id
	_assert(change["ok"] and JSON.stringify(m.to_dict()) == JSON.stringify(seen.to_dict()), "What comes is what the preview showed")
	_assert(m.might == 16 and m.wits == 12 and m.generation == 5 and m.traits == ["Ironhide", "Steady", "Scholar"], "Each hands down a little: %d %d %s" % [m.might, m.wits, str(m.traits)])
	_assert(Combining.describe(m).begins_with("+6 Might, +6 Wits") and Combining.describe(m).ends_with("the trait Scholar"), "and it can be told: " + Combining.describe(m))
	_assert(state.monster_order == ["cinder", "tidecoil", m.id] and not state.monsters.has("bramble") and not state.monsters.has(pip), "Both are gone")
	_assert(state.gifts.size() == 1 and state.remembered.is_empty() and state.coins == coins, "It has nothing to do with retiring, and costs nothing more")
	_assert(state.week == 1 and state.pending_monster_ids() == [m.id] and state.active_monster_id == m.id, "The newcomer still has this week's work to do")
	state.perform_week_action("rest", rng)
	_assert(state.week == 2, "and then the week ends")
	_assert(Waking.wake({"species": "Cragback", "mixed_with": "cinder", "name": "Fig", "nature": "", "swaps": [], "stature": 100}, []).learned_move == "", "Files give looks, but no moves")
	# What it passes on is what it shows, not what its own kind has.
	_assert(state.preview_combining("cinder", m.id).mixed_with == "juggler_octopus" and state.preview_combining(m.id, "cinder").mixed_with == "cinder", "Borrowed looks are passed on")
	var back := MonsterData.create({"species": "Juggler Octopus", "display_name": "Dot"})
	_assert(Combining.child(back, m, ["Dot"], []).mixed_with == "" and Combining.child(back, m, ["Dot"], []).learned_move == "", "Its own looks coming back make it plain again, with its own moves")
	# Size is only looks: near the usual for the species, and kept in the family.
	var tall := {}
	for i in range(300):
		tall[Lab.stature_for(str(i))] = true
	_assert(tall.keys().min() == 92 and tall.keys().max() == 108 and tall.size() == 17, "Creatures differ a little in size: %s" % str(tall.keys()))
	back.stature = 107
	_assert(Combining.child(back, m, [], []).stature == 107, "The body parent gives its size")
	# A full ranch may combine, even one where every name of a kind is taken.
	state = GameState.create_default()
	for id in state.monster_order.duplicate():
		state.monsters[id].age_weeks = 90
		state.retire(id)
	state.remembered.clear()
	state.gifts.clear()
	state.coins = 500
	for i in range(6):
		state.buy_creature("Cragback")
	_assert(state.combine(state.monster_order[0], state.monster_order[1])["ok"] and state.monster_order.size() == 5, "A full ranch may combine")
	var names := {}
	for id in state.monster_order:
		names[state.monsters[id].display_name] = true
	_assert(names.size() == 5, "and no two share a name: %s" % str(names.keys()))
	# Every pair gives a look of its own.
	var looks := {}
	for a in Lab.STOCK:
		for b in Lab.STOCK:
			var c := Combining.child(MonsterData.create({"species": a}), MonsterData.create({"species": b}), [], [])
			looks[c.body() + c.mixed_with] = true
	_assert(looks.size() == 361, "There are 361 looks to combine: %d" % looks.size())
	# Training, then combining, again and again must level off too.
	var starts: Array[int] = []
	state = GameState.create_default()
	while starts.size() < 24:
		for i in range(60):
			state.select_monster(state.monster_order[i % state.monster_order.size()])
			var w := state.get_active_monster()
			state.perform_week_action("rest" if w.tiredness > 55 else ["might", "agility", "wits", "water", "spar"][rng.randi() % 5], rng)
		state.combine(state.monster_order[0], state.monster_order[1])
		var young := state.get_active_monster()
		var extra := 0
		var base: Dictionary = SpeciesCatalog.get_profile(young.species)["base_stats"]
		for stat in base:
			extra += young.get_stat(stat) - int(base[stat])
		starts.append(extra)
		state.coins = 500
		state.buy_creature(Lab.STOCK.keys()[rng.randi() % 6])
	_assert(starts.slice(-8).max() < starts.slice(0, 12).max() + 30, "What is handed down levels off: %s" % str(starts))
	print("  combined creatures start with this much extra: %s" % str(starts))


func _test_moods() -> void:
	for c in [[0, 0, 30, [], "calm"], [0, 0, 50, [], "happy"], [60, 0, 90, [], "tired"], [0, 60, 90, [], "worried"], [90, 90, 90, [], "tired"], [0, 0, 19, [], "sulky"], [0, 0, 30, ["Spiteful"], "sulky"]]:
		var m := MonsterData.create({"species": "Cragback", "tiredness": c[0], "stress": c[1], "bond": c[2], "traits": c[3]})
		_assert(m.mood() == c[4], "Tiredness %d, stress %d, bond %d %s looks %s" % [c[0], c[1], c[2], c[3], c[4]])
