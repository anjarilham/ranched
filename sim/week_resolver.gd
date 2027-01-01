class_name WeekResolver
extends RefCounted

const FOODS := {
	"plain": {
		"label": "Plain, free",
		"cost": 0,
		"train_bonus": 0,
		"tiredness_delta": 0,
		"bond_delta": 0,
	},
	"meat": {
		"label": "Meat, 20 coins: +3 training",
		"cost": 20,
		"train_bonus": 3,
		"tiredness_delta": 0,
		"bond_delta": 0,
	},
	"berries": {
		"label": "Berries, 15 coins: less tired, more trust",
		"cost": 15,
		"train_bonus": 0,
		"tiredness_delta": -12,
		"bond_delta": 6,
	},
}

const ACTIONS := {
	"might": {
		"label": "Might",
		"subtitle": "+Might -Agility",
		"primary": "might",
		"penalty": "agility",
		"base_gain": 5,
		"penalty_amount": 1,
		"tiredness_delta": 24,
		"bond_delta": 1,
		"station": "might",
	},
	"agility": {
		"label": "Agility",
		"subtitle": "+Agility -Wits",
		"primary": "agility",
		"penalty": "wits",
		"base_gain": 5,
		"penalty_amount": 1,
		"tiredness_delta": 24,
		"bond_delta": 1,
		"station": "agility",
	},
	"wits": {
		"label": "Wits",
		"subtitle": "+Wits -Might",
		"primary": "wits",
		"penalty": "might",
		"base_gain": 5,
		"penalty_amount": 1,
		"tiredness_delta": 22,
		"bond_delta": 1,
		"station": "wits",
	},
	"rest": {
		"label": "Rest",
		"subtitle": "tiredness -50",
		"primary": "",
		"penalty": "",
		"base_gain": 0,
		"penalty_amount": 0,
		"tiredness_delta": -50,
		"bond_delta": 1,
		"station": "barn",
	},
	"play": {
		"label": "Play",
		"subtitle": "+bond, a bit of rest",
		"primary": "",
		"penalty": "",
		"base_gain": 0,
		"penalty_amount": 0,
		"tiredness_delta": -18,
		"bond_delta": 9,
		"station": "meadow",
	},
}


static func resolve_week(
	monster: MonsterData,
	action_id: String,
	food_id: String,
	coins: int,
	rng: RandomNumberGenerator
) -> Dictionary:
	if not ACTIONS.has(action_id):
		return {"ok": false, "error": "Unknown action: %s" % action_id}

	var effective_food_id := food_id
	if not FOODS.has(effective_food_id):
		effective_food_id = "plain"

	var food: Dictionary = FOODS[effective_food_id]
	var food_cost := int(food["cost"])
	var used_fallback_food := false
	if coins < food_cost:
		effective_food_id = "plain"
		food = FOODS["plain"]
		food_cost = 0
		used_fallback_food = true

	var action: Dictionary = ACTIONS[action_id]
	var is_training := str(action["primary"]) != ""
	var overworked := is_training and monster.tiredness >= 75
	var great_week := false

	var stat_changes := {
		"might": 0,
		"agility": 0,
		"wits": 0,
	}

	if is_training:
		var gain := int(action["base_gain"]) + int(food["train_bonus"]) + rng.randi_range(-1, 1)
		if overworked:
			gain = maxi(1, int(floor(float(gain) * 0.5)))
		else:
			if rng.randf() < monster.great_week_chance():
				great_week = true
				gain += 3

		var primary_key := str(action["primary"])
		var penalty_key := str(action["penalty"])
		stat_changes[primary_key] = gain
		stat_changes[penalty_key] = -int(action["penalty_amount"])

		monster.might += stat_changes["might"]
		monster.agility += stat_changes["agility"]
		monster.wits += stat_changes["wits"]

	var tiredness_delta := int(action["tiredness_delta"]) + int(food["tiredness_delta"])
	var bond_delta := int(action["bond_delta"]) + int(food["bond_delta"])
	if great_week:
		bond_delta += 3
	if overworked:
		bond_delta -= 4

	monster.tiredness += tiredness_delta
	monster.bond += bond_delta
	monster.age_weeks += 1
	monster.clamp_stats()

	var coin_reward := 8 if is_training else 4
	var new_coins := coins - food_cost + coin_reward

	var summary := "%s: %s" % [monster.display_name, str(action["label"])]
	if is_training:
		var pk := str(action["primary"])
		summary += " (+%d %s)" % [stat_changes[pk], pk.capitalize()]
	elif action_id == "rest":
		summary += " (rested well)"
	else:
		summary += " (+%d Bond)" % bond_delta

	if great_week:
		summary += " [Great Week!]"
	elif overworked:
		summary += " [Overworked]"
	if used_fallback_food:
		summary += " [Plain food: low coins]"

	return {
		"ok": true,
		"action_id": action_id,
		"station": str(action["station"]),
		"food_used": effective_food_id,
		"food_cost": food_cost,
		"coin_reward": coin_reward,
		"new_coins": new_coins,
		"stat_changes": stat_changes,
		"tiredness_delta": tiredness_delta,
		"bond_delta": bond_delta,
		"great_week": great_week,
		"overworked": overworked,
		"summary": summary,
	}


static func resolve_practice_spar(
	monster: MonsterData,
	rival: MonsterData,
	rng: RandomNumberGenerator
) -> Dictionary:
	# Quick sideline coaching preview showing how Wits (clarity) + Bond (loyalty) affect orders.
	var profile := monster.order_obedience_profile()
	var understood := rng.randf() < float(profile["clarity"])
	var obeyed := rng.randf() < float(profile["loyalty"])

	var order_note := ""
	var coach_bonus := 0.0
	if understood and obeyed:
		order_note = "Read your sideline call cleanly and struck at the opening!"
		coach_bonus = 6.0
	elif (not understood) and obeyed:
		order_note = "Eagerly tried to obey—charged straight into a fence post first."
		coach_bonus = 1.0
	elif understood and (not obeyed):
		order_note = "Understood your order, gave you a flat stare, and improvised anyway."
		coach_bonus = -1.5
	else:
		order_note = "Ignored your call completely and paused to sniff the sand."
		coach_bonus = -4.0

	var player_score := monster.combat_power() + coach_bonus + rng.randf_range(-3.5, 3.5)
	var rival_score := rival.combat_power() + rng.randf_range(-3.5, 3.5)
	var won := player_score >= rival_score

	return {
		"won": won,
		"understood": understood,
		"obeyed": obeyed,
		"order_note": order_note,
		"player_score": snappedf(player_score, 0.1),
		"rival_score": snappedf(rival_score, 0.1),
		"headline": "%s %s vs %s!" % [
			monster.display_name,
			"won the practice bout" if won else "lost the practice bout",
			rival.display_name,
		],
	}
