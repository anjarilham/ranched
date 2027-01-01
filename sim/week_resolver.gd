class_name WeekResolver
extends RefCounted

# Re-export tables for backwards compatibility with existing HUD and scripts.
const FOODS := TrainingConfig.FOODS
const ACTIONS := TrainingConfig.ACTIONS


static func preview_action(
	monster: MonsterData,
	action_id: String,
	food_id: String,
	coins: int,
	partner_names: Array[String] = []
) -> Dictionary:
	if not ACTIONS.has(action_id):
		return {"ok": false, "error": "Unknown action: %s" % action_id}

	var effective_food_id := food_id if FOODS.has(food_id) else "plain"
	var food: Dictionary = FOODS[effective_food_id]
	var food_cost := int(food["cost"])
	var used_fallback_food := false
	if coins < food_cost:
		effective_food_id = "plain"
		food = FOODS["plain"]
		food_cost = 0
		used_fallback_food = true

	var action: Dictionary = ACTIONS[action_id]
	var profile := SpeciesCatalog.get_profile(monster.species)
	var primary_key := str(action["primary"])
	var secondary_key := str(action.get("secondary", ""))
	var drill_key := str(action.get("drill_key", ""))
	var is_training := not primary_key.is_empty()
	var overworked := is_training and monster.tiredness >= TrainingConfig.OVERWORK_TIRED_THRESHOLD
	var stale_routine := is_training and monster.last_action_id == action_id and (monster.same_action_streak + 1) >= TrainingConfig.STALE_STREAK_LIMIT
	var is_favorite_food := (effective_food_id == str(profile.get("favorite_food", "")))
	var has_pair := (not partner_names.is_empty()) and (is_training or action_id == "play")

	var min_gain := 0
	var max_gain := 0
	var sec_gain := int(action.get("secondary_gain", 0))
	var drill_lvl := 1
	if is_training:
		drill_lvl = monster.drill_level(drill_key)
		var base := float(int(action["base_gain"]) + int(food["train_bonus"]) + TrainingConfig.drill_bonus_from_level(drill_lvl))
		var mult := SpeciesCatalog.growth_mult(monster.species, primary_key) * monster.stage_growth_multiplier()
		if monster.traits.has("Steady"):
			mult *= 1.05
		var scaled_low := int(round((base - 1.0) * mult))
		var scaled_high := int(round((base + 1.0) * mult))
		if overworked:
			scaled_low = maxi(1, int(floor(float(scaled_low) * 0.45)))
			scaled_high = maxi(1, int(floor(float(scaled_high) * 0.45)))
		if has_pair:
			scaled_low += TrainingConfig.PAIR_TRAIN_PRIMARY_BONUS
			scaled_high += TrainingConfig.PAIR_TRAIN_PRIMARY_BONUS
		min_gain = maxi(1, scaled_low)
		max_gain = maxi(min_gain, scaled_high)
		if not secondary_key.is_empty():
			sec_gain = maxi(1, int(round(float(sec_gain) * SpeciesCatalog.growth_mult(monster.species, secondary_key))))
			if has_pair:
				sec_gain += TrainingConfig.PAIR_TRAIN_SECONDARY_BONUS

	var tiredness_delta := int(action["tiredness_delta"]) + int(food["tiredness_delta"])
	if is_training:
		tiredness_delta = int(round(float(tiredness_delta) * float(profile.get("tiredness_scale", 1.0))))
		if monster.traits.has("Ironhide") and action_id == "might":
			tiredness_delta -= 4
	elif action_id == "rest":
		tiredness_delta -= int(profile.get("rest_bonus", 0))

	var stress_delta := int(action["stress_delta"]) + int(food["stress_delta"])
	if stale_routine:
		stress_delta += 8
	if overworked:
		stress_delta += 12
	if is_favorite_food:
		stress_delta += TrainingConfig.FAVORITE_FOOD_STRESS_RELIEF
	if has_pair:
		stress_delta += TrainingConfig.PAIR_TRAIN_STRESS_RELIEF if is_training else TrainingConfig.PAIR_PLAY_STRESS_RELIEF

	var bond_delta := int(action["bond_delta"]) + int(food["bond_delta"])
	if action_id == "play" and monster.life_stage() == "Whelp":
		bond_delta += 2
	if is_favorite_food:
		bond_delta += TrainingConfig.FAVORITE_FOOD_BOND_BONUS
	if has_pair:
		bond_delta += TrainingConfig.PAIR_TRAIN_BOND_BONUS if is_training else TrainingConfig.PAIR_PLAY_BOND_BONUS
	if overworked:
		bond_delta -= 5
	elif monster.stress >= TrainingConfig.HIGH_STRESS_THRESHOLD and is_training:
		bond_delta -= 2

	return {
		"ok": true,
		"action_id": action_id,
		"label": str(action["label"]),
		"is_training": is_training,
		"primary": primary_key,
		"secondary": secondary_key,
		"secondary_gain": sec_gain,
		"penalty": str(action["penalty"]),
		"penalty_amount": int(action["penalty_amount"]),
		"min_gain": min_gain,
		"max_gain": max_gain,
		"drill_key": drill_key,
		"drill_level": drill_lvl,
		"food_used": effective_food_id,
		"food_cost": food_cost,
		"used_fallback_food": used_fallback_food,
		"favorite_food": is_favorite_food,
		"pair_bonus": has_pair,
		"pair_partners": partner_names.duplicate(),
		"tiredness_delta": tiredness_delta,
		"stress_delta": stress_delta,
		"bond_delta": bond_delta,
		"overworked": overworked,
		"stale_routine": stale_routine,
		"injury_risk": is_training and monster.tiredness >= TrainingConfig.INJURY_RISK_TIRED_THRESHOLD,
		"great_week_percent": 0 if overworked else monster.great_week_percent(),
		"life_stage": monster.life_stage(),
	}


static func resolve_week(
	monster: MonsterData,
	action_id: String,
	food_id: String,
	coins: int,
	rng: RandomNumberGenerator,
	partner_names: Array[String] = []
) -> Dictionary:
	var preview := preview_action(monster, action_id, food_id, coins, partner_names)
	if not bool(preview.get("ok", false)):
		return preview

	var action: Dictionary = ACTIONS[action_id]
	var is_training := bool(preview["is_training"])
	var overworked := bool(preview["overworked"])
	var stale_routine := bool(preview["stale_routine"])
	var is_favorite_food := bool(preview["favorite_food"])
	var has_pair := bool(preview["pair_bonus"])
	var great_week := false
	var injured := false
	var drill_leveled_up := false
	var new_drill_level := int(preview["drill_level"])

	var stat_changes := {
		"might": 0,
		"agility": 0,
		"wits": 0,
		"vigor": 0,
		"guard": 0,
		"will": 0,
	}

	# Track routine streak before mutating stats
	if monster.last_action_id == action_id:
		monster.same_action_streak += 1
	else:
		monster.last_action_id = action_id
		monster.same_action_streak = 1

	var tiredness_delta := int(preview["tiredness_delta"])
	var stress_delta := int(preview["stress_delta"])
	var bond_delta := int(preview["bond_delta"])
	var wear_added := 0

	if is_training:
		monster.hard_drills_count += 1
		var primary_key := str(preview["primary"])
		var penalty_key := str(preview["penalty"])
		var secondary_key := str(preview["secondary"])
		var drill_key := str(preview["drill_key"])

		var gain := rng.randi_range(int(preview["min_gain"]), int(preview["max_gain"]))
		if overworked:
			monster.overwork_count += 1
			wear_added += 1
			if bool(preview["injury_risk"]) and rng.randf() < 0.35:
				injured = true
				gain = 1
				tiredness_delta += 10
				stress_delta += 10
				bond_delta -= 4
				wear_added += 1
		else:
			if rng.randf() < monster.great_week_chance():
				great_week = true
				gain += 3
				bond_delta += 3
				stress_delta -= 6

		stat_changes[primary_key] = gain
		if not penalty_key.is_empty() and int(preview["penalty_amount"]) > 0:
			stat_changes[penalty_key] = -int(preview["penalty_amount"])
		if not secondary_key.is_empty() and not injured:
			stat_changes[secondary_key] = int(preview["secondary_gain"])

		# Advance station Drill Mastery XP
		var prev_lvl := monster.drill_level(drill_key)
		var xp_gain := 2 if great_week else (0 if injured else 1)
		monster.drill_xp[drill_key] = int(monster.drill_xp.get(drill_key, 0)) + xp_gain
		new_drill_level = monster.drill_level(drill_key)
		drill_leveled_up = new_drill_level > prev_lvl
	else:
		if action_id == "rest":
			monster.rest_count += 1
		elif action_id == "play":
			monster.play_count += 1
		var care_sec := str(preview["secondary"])
		if not care_sec.is_empty():
			stat_changes[care_sec] = int(preview["secondary_gain"])

	# Chronic stress burnout also chips away at lifespan
	if monster.stress + stress_delta >= TrainingConfig.BURNOUT_STRESS_THRESHOLD:
		wear_added += 1

	for stat_key in stat_changes.keys():
		var delta_val := int(stat_changes[stat_key])
		if delta_val != 0:
			monster.add_stat(str(stat_key), delta_val)

	monster.tiredness += tiredness_delta
	monster.stress += stress_delta
	monster.bond += bond_delta
	monster.lifespan_wear_weeks += wear_added
	monster.age_weeks += 1
	monster.clamp_stats()

	var unlocked_trait := monster.evaluate_personality()

	var coin_reward := TrainingConfig.COIN_REWARD_TRAIN if is_training else TrainingConfig.COIN_REWARD_CARE
	if great_week:
		coin_reward += TrainingConfig.COIN_REWARD_GREAT_WEEK_BONUS
	var food_cost := int(preview["food_cost"])
	var new_coins := coins - food_cost + coin_reward

	var summary := "%s: %s" % [monster.display_name, str(action["label"])]
	if is_training:
		var pk := str(preview["primary"])
		summary += " (+%d %s" % [stat_changes[pk], pk.capitalize()]
		var sk := str(preview["secondary"])
		if not sk.is_empty() and int(stat_changes[sk]) > 0:
			summary += ", +%d %s" % [stat_changes[sk], sk.capitalize()]
		summary += ")"
	elif action_id == "rest":
		summary += " (rested well)"
	else:
		summary += " (+%d Bond)" % bond_delta

	if has_pair:
		summary += " [Pair w/ %s!]" % ", ".join(partner_names)
	if injured:
		summary += " [Minor Strain!]"
	elif great_week:
		summary += " [Great Week!]"
	elif overworked:
		summary += " [Overworked]"
	if drill_leveled_up:
		summary += " [Drill Lv.%d!]" % new_drill_level
	if stale_routine:
		summary += " [Stale Routine]"
	if is_favorite_food:
		summary += " [Loved Food]"
	if not unlocked_trait.is_empty():
		summary += " [Trait: %s]" % unlocked_trait
	if bool(preview["used_fallback_food"]):
		summary += " [Plain food: low coins]"

	return {
		"ok": true,
		"action_id": action_id,
		"station": str(action["station"]),
		"food_used": str(preview["food_used"]),
		"food_cost": food_cost,
		"favorite_food": is_favorite_food,
		"pair_bonus": has_pair,
		"pair_partners": partner_names.duplicate(),
		"coin_reward": coin_reward,
		"new_coins": new_coins,
		"stat_changes": stat_changes,
		"tiredness_delta": tiredness_delta,
		"stress_delta": stress_delta,
		"bond_delta": bond_delta,
		"wear_added": wear_added,
		"great_week": great_week,
		"overworked": overworked,
		"injured": injured,
		"stale_routine": stale_routine,
		"drill_level": new_drill_level,
		"drill_leveled_up": drill_leveled_up,
		"unlocked_trait": unlocked_trait,
		"life_stage": monster.life_stage(),
		"summary": summary,
	}


static func resolve_practice_spar(
	monster: MonsterData,
	rival: MonsterData,
	rng: RandomNumberGenerator
) -> Dictionary:
	# Sideline coaching preview showing how Wits (clarity) + Bond & Stress (loyalty) drive orders.
	var profile := monster.order_obedience_profile()
	var understood := rng.randf() < float(profile["clarity"])
	var obeyed := rng.randf() < float(profile["loyalty"])

	var order_note := ""
	var coach_bonus := 0.0
	if understood and obeyed:
		order_note = "Read your sideline call cleanly and struck at the opening!"
		coach_bonus = 8.5
	elif (not understood) and obeyed:
		order_note = "Eagerly tried to obey—charged straight into a fence post first."
		coach_bonus = 1.5
	elif understood and (not obeyed):
		order_note = "Understood your order, gave you a flat stare, and improvised anyway."
		coach_bonus = -2.0
	else:
		order_note = "Ignored your call completely and paused to sniff the sand."
		coach_bonus = -6.0

	var player_score := monster.combat_power() + coach_bonus + rng.randf_range(-3.5, 3.5)
	var rival_score := rival.combat_power() + rng.randf_range(-3.5, 3.5)
	var won := player_score >= rival_score

	return {
		"won": won,
		"understood": understood,
		"obeyed": obeyed,
		"risk_label": str(profile["risk_label"]),
		"order_note": order_note,
		"player_score": snappedf(player_score, 0.1),
		"rival_score": snappedf(rival_score, 0.1),
		"headline": "%s %s vs %s!" % [
			monster.display_name,
			"won the practice bout" if won else "lost the practice bout",
			rival.display_name,
		],
	}
