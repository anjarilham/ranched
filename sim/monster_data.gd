class_name MonsterData
extends RefCounted

var id: String = ""
var display_name: String = ""
var species: String = ""
var personality: String = ""
var home_zone: String = "bridge"
## The body whose colours and part it wears, or "" when it looks like its species.
var mixed_with: String = ""
## The move it got with its part by combining, by id, or "": see BattleMoves.PART_MOVES.
var learned_move: String = ""
## How tall it is beside others of its species, in percent. Only its looks.
var stature: int = 100

# Core 6 combat & raising stats
var might: int = 10
var agility: int = 5
var wits: int = 6
var vigor: int = 12
var guard_stat: int = 8
var will_stat: int = 8

# Living condition meters (0..100)
var tiredness: int = 0
var stress: int = 0
var bond: int = 30

# Classic generation & lifespan tracking
var age_weeks: int = 1
var max_lifespan_weeks: int = 48
var lifespan_wear_weeks: int = 0
var generation: int = 1

# Training mastery & routine memory (all 5 training stations)
var drill_xp: Dictionary = {"might": 0, "agility": 0, "wits": 0, "water": 0, "spar": 0}
var last_action_id: String = ""
var same_action_streak: int = 0
var traits: Array[String] = []

# Habit counters that shape emerging personality traits
var hard_drills_count: int = 0
var play_count: int = 0
var rest_count: int = 0
var overwork_count: int = 0


static func create(config: Dictionary) -> MonsterData:
	var m := MonsterData.new()
	m.id = str(config.get("id", "monster"))
	m.display_name = str(config.get("display_name", "Creature"))
	m.species = str(config.get("species", "Beast"))
	m.personality = str(config.get("personality", "Curious"))
	m.home_zone = str(config.get("home_zone", "bridge"))
	m.mixed_with = str(config.get("mixed_with", ""))
	m.learned_move = str(config.get("learned_move", ""))
	m.stature = int(config.get("stature", 100))

	var profile := SpeciesCatalog.get_profile(m.species)
	var base_stats: Dictionary = profile.get("base_stats", {})

	m.might = int(config.get("might", base_stats.get("might", 10)))
	m.agility = int(config.get("agility", base_stats.get("agility", 5)))
	m.wits = int(config.get("wits", base_stats.get("wits", 6)))
	m.vigor = int(config.get("vigor", base_stats.get("vigor", 12)))
	m.guard_stat = int(config.get("guard_stat", base_stats.get("guard", 8)))
	m.will_stat = int(config.get("will_stat", base_stats.get("will", 8)))

	m.tiredness = clampi(int(config.get("tiredness", 0)), 0, 100)
	m.stress = clampi(int(config.get("stress", 0)), 0, 100)
	m.bond = clampi(int(config.get("bond", 30)), 0, 100)
	m.age_weeks = maxi(1, int(config.get("age_weeks", 1)))
	m.max_lifespan_weeks = maxi(12, int(config.get("max_lifespan_weeks", profile.get("lifespan_weeks", 48))))
	m.lifespan_wear_weeks = maxi(0, int(config.get("lifespan_wear_weeks", 0)))
	m.generation = maxi(1, int(config.get("generation", 1)))

	var base_trait := str(profile.get("base_trait", ""))
	if config.has("traits"):
		var raw_traits: Array = config["traits"]
		for t in raw_traits:
			var ts := str(t)
			if not ts.is_empty() and not m.traits.has(ts):
				m.traits.append(ts)
	elif not base_trait.is_empty():
		m.traits.append(base_trait)

	if config.has("drill_xp"):
		var raw_xp: Dictionary = config["drill_xp"]
		for k in TrainingConfig.DRILL_KEYS:
			m.drill_xp[k] = maxi(0, int(raw_xp.get(k, 0)))

	m.last_action_id = str(config.get("last_action_id", ""))
	m.same_action_streak = maxi(0, int(config.get("same_action_streak", 0)))
	m.hard_drills_count = maxi(0, int(config.get("hard_drills_count", 0)))
	m.play_count = maxi(0, int(config.get("play_count", 0)))
	m.rest_count = maxi(0, int(config.get("rest_count", 0)))
	m.overwork_count = maxi(0, int(config.get("overwork_count", 0)))
	m.clamp_stats()
	return m


## The name of its body in CreatureRig, and of its icon.
func body() -> String:
	return str(SpeciesCatalog.get_profile(species).get("body", ""))


## What is special about its looks, or "".
func look() -> String:
	for species_name in SpeciesCatalog.SPECIES:
		if mixed_with != "" and SpeciesCatalog.SPECIES[species_name].get("body", "") == mixed_with:
			var part: String = SpeciesCatalog.PARTS.get(mixed_with, "")
			return "in the colours of " + SpeciesCatalog.one(species_name) + (", with its " + part if part != "" else "")
	return ""


func favorite_food_id() -> String:
	var profile := SpeciesCatalog.get_profile(species)
	return str(profile.get("favorite_food", "plain"))


func effective_lifespan_weeks() -> int:
	return maxi(12, max_lifespan_weeks - lifespan_wear_weeks)


func remaining_lifespan_weeks() -> int:
	return maxi(0, effective_lifespan_weeks() - age_weeks)


## Weeks it can still work, this one included. At 0 it is time to retire.
func weeks_left() -> int:
	return maxi(0, effective_lifespan_weeks() - age_weeks + 1)


func life_stage() -> String:
	var profile := SpeciesCatalog.get_profile(species)
	var ratio := float(age_weeks) / float(effective_lifespan_weeks())
	var prime_start := float(profile.get("prime_start", 0.22))
	var prime_end := float(profile.get("prime_end", 0.70))
	if ratio < prime_start:
		return "Whelp"
	if ratio < prime_end:
		return "Prime"
	if ratio < 0.90:
		return "Veteran"
	return "Elder"


func stage_growth_multiplier() -> float:
	var stage := life_stage()
	return float(TrainingConfig.STAGE_GROWTH_MULT.get(stage, 1.0))


func drill_level(drill_key: String) -> int:
	var xp := int(drill_xp.get(drill_key, 0))
	return TrainingConfig.drill_level_from_xp(xp)


func get_stat(stat_key: String) -> int:
	match stat_key:
		"might":
			return might
		"agility":
			return agility
		"wits":
			return wits
		"vigor":
			return vigor
		"guard":
			return guard_stat
		"will":
			return will_stat
		_:
			return 0


func add_stat(stat_key: String, delta: int) -> void:
	match stat_key:
		"might":
			might += delta
		"agility":
			agility += delta
		"wits":
			wits += delta
		"vigor":
			vigor += delta
		"guard":
			guard_stat += delta
		"will":
			will_stat += delta


## How it is doing, in one word, for its face: tired, worried, sulky, happy or calm.
func mood() -> String:
	if tiredness >= TrainingConfig.TIRED_WARN_THRESHOLD:
		return "tired"
	if stress >= TrainingConfig.HIGH_STRESS_THRESHOLD:
		return "worried"
	if bond < (35 if traits.has("Spiteful") else 20):
		return "sulky"
	return "happy" if bond >= 50 else "calm"


func great_week_chance() -> float:
	var profile := SpeciesCatalog.get_profile(species)
	var raw := 0.10 + float(bond) * 0.004 - float(tiredness) * 0.002 - float(stress) * 0.0015
	raw += float(profile.get("great_week_bonus", 0.0))
	if traits.has("Devoted"):
		raw += 0.04
	if same_action_streak >= TrainingConfig.STALE_STREAK_LIMIT:
		raw -= 0.06
	return clampf(raw, 0.05, 0.58)


func great_week_percent() -> int:
	return int(round(great_week_chance() * 100.0))


func order_obedience_profile() -> Dictionary:
	# Intelligence (wits) + Veteran wisdom govern clarity; Bond - Stress - Fatigue govern loyalty.
	var profile := SpeciesCatalog.get_profile(species)
	var stage := life_stage()
	var clarity := 0.30 + float(wits) * 0.025 + float(profile.get("clarity_bonus", 0.0))
	clarity += float(TrainingConfig.STAGE_CLARITY_BONUS.get(stage, 0.0))
	if traits.has("Scholar"):
		clarity += 0.05
	clarity = clampf(clarity, 0.22, 0.97)

	var loyalty := 0.35 + float(bond) * 0.006 - float(tiredness) * 0.002 - float(stress) * 0.003
	if traits.has("Devoted"):
		loyalty += 0.06
	if traits.has("Spiteful"):
		loyalty -= 0.09
	loyalty = clampf(loyalty, 0.16, 0.98)

	var combined := clampf(clarity * 0.5 + loyalty * 0.5, 0.15, 0.97)
	var risk_label := "Sharp & Loyal"
	if clarity < 0.55 and loyalty >= 0.55:
		risk_label = "Eager but Confused"
	elif clarity >= 0.55 and loyalty < 0.55:
		risk_label = "Smart but Stubborn"
	elif clarity < 0.55 and loyalty < 0.55:
		risk_label = "Unpredictable"

	return {
		"clarity": clarity,
		"loyalty": loyalty,
		"chance": combined,
		"risk_label": risk_label,
	}


func combat_power() -> float:
	var primary := float(might) * 1.12 + float(agility) * 1.02 + float(wits) * 1.06
	var secondary := float(vigor) * 0.32 + float(guard_stat) * 0.30 + float(will_stat) * 0.28
	var min_primary := mini(might, mini(agility, wits))
	# Having no glaring weak stat gives tactical versatility; dumping a stat to 1-3 leaves a gap.
	var balance_term := float(min_primary) * 0.45 - (6.0 if min_primary <= 3 else 0.0)
	var condition := float(bond) * 0.16 - float(tiredness) * 0.18 - float(stress) * 0.12
	return primary + secondary + balance_term + condition


func evaluate_personality() -> String:
	# Organic traits unlock from raising habits; returns newly unlocked trait name or "".
	var unlocked := ""
	if overwork_count >= 2 and not traits.has("Spiteful"):
		traits.append("Spiteful")
		personality = "Grudging Veteran"
		unlocked = "Spiteful"
	elif bond >= 65 and play_count >= 3 and overwork_count == 0 and not traits.has("Devoted"):
		traits.append("Devoted")
		personality = "Fiercely Devoted"
		unlocked = "Devoted"
	elif wits >= 18 and drill_level("wits") >= 2 and not traits.has("Scholar"):
		traits.append("Scholar")
		personality = "Tactical Thinker"
		unlocked = "Scholar"
	elif hard_drills_count >= 6 and rest_count >= 2 and overwork_count == 0 and not traits.has("Steady"):
		traits.append("Steady")
		personality = "Disciplined Pro"
		unlocked = "Steady"
	return unlocked


func stat_summary() -> Dictionary:
	var levels := {}
	for k in TrainingConfig.DRILL_KEYS:
		levels[k] = drill_level(k)
	return {
		"might": might,
		"agility": agility,
		"wits": wits,
		"vigor": vigor,
		"guard": guard_stat,
		"will": will_stat,
		"tiredness": tiredness,
		"stress": stress,
		"bond": bond,
		"life_stage": life_stage(),
		"remaining_weeks": remaining_lifespan_weeks(),
		"drill_levels": levels,
		"traits": traits.duplicate(),
	}


func clamp_stats() -> void:
	might = clampi(might, 1, 999)
	agility = clampi(agility, 1, 999)
	wits = clampi(wits, 1, 999)
	vigor = clampi(vigor, 1, 999)
	guard_stat = clampi(guard_stat, 1, 999)
	will_stat = clampi(will_stat, 1, 999)
	tiredness = clampi(tiredness, 0, 100)
	stress = clampi(stress, 0, 100)
	bond = clampi(bond, 0, 100)


func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"species": species,
		"personality": personality,
		"home_zone": home_zone,
		"mixed_with": mixed_with,
		"learned_move": learned_move,
		"stature": stature,
		"might": might,
		"agility": agility,
		"wits": wits,
		"vigor": vigor,
		"guard_stat": guard_stat,
		"will_stat": will_stat,
		"tiredness": tiredness,
		"stress": stress,
		"bond": bond,
		"age_weeks": age_weeks,
		"max_lifespan_weeks": max_lifespan_weeks,
		"lifespan_wear_weeks": lifespan_wear_weeks,
		"generation": generation,
		"drill_xp": drill_xp.duplicate(),
		"last_action_id": last_action_id,
		"same_action_streak": same_action_streak,
		"traits": traits.duplicate(),
		"hard_drills_count": hard_drills_count,
		"play_count": play_count,
		"rest_count": rest_count,
		"overwork_count": overwork_count,
	}


static func from_dict(data: Dictionary) -> MonsterData:
	return MonsterData.create(data)
