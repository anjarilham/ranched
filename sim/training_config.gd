class_name TrainingConfig
extends RefCounted

# All core training, food, fatigue, stress, pair-training, and life-stage numbers live here
# so gameplay balance can be reviewed and tuned in one place.

const FOODS := {
	"plain": {
		"label": "Plain, free",
		"cost": 0,
		"train_bonus": 0,
		"tiredness_delta": 0,
		"stress_delta": 0,
		"bond_delta": 0,
	},
	"meat": {
		"label": "Meat, 20 coins: +3 training",
		"cost": 20,
		"train_bonus": 3,
		"tiredness_delta": 0,
		"stress_delta": -2,
		"bond_delta": 1,
	},
	"berries": {
		"label": "Berries, 15 coins: less tired, more trust",
		"cost": 15,
		"train_bonus": 0,
		"tiredness_delta": -14,
		"stress_delta": -10,
		"bond_delta": 6,
	},
}

const ACTIONS := {
	"might": {
		"label": "Might",
		"subtitle": "+Might  −Agility",
		"primary": "might",
		"secondary": "guard",
		"secondary_gain": 2,
		"penalty": "agility",
		"base_gain": 5,
		"penalty_amount": 1,
		"tiredness_delta": 24,
		"stress_delta": 8,
		"bond_delta": 1,
		"station": "might",
		"drill_key": "might",
	},
	"agility": {
		"label": "Agility",
		"subtitle": "+Agility  −Wits",
		"primary": "agility",
		"secondary": "vigor",
		"secondary_gain": 2,
		"penalty": "wits",
		"base_gain": 5,
		"penalty_amount": 1,
		"tiredness_delta": 24,
		"stress_delta": 8,
		"bond_delta": 1,
		"station": "agility",
		"drill_key": "agility",
	},
	"wits": {
		"label": "Wits",
		"subtitle": "+Wits  −Might",
		"primary": "wits",
		"secondary": "will",
		"secondary_gain": 2,
		"penalty": "might",
		"base_gain": 5,
		"penalty_amount": 1,
		"tiredness_delta": 21,
		"stress_delta": 9,
		"bond_delta": 1,
		"station": "wits",
		"drill_key": "wits",
	},
	"water": {
		"label": "Water",
		"subtitle": "+Vigor  +Agility",
		"primary": "vigor",
		"secondary": "agility",
		"secondary_gain": 3,
		"penalty": "",
		"base_gain": 4,
		"penalty_amount": 0,
		"tiredness_delta": 16,
		"stress_delta": 3,
		"bond_delta": 2,
		"station": "water_course",
		"drill_key": "water",
	},
	"spar": {
		"label": "Spar",
		"subtitle": "+Guard  +Will  +Bond",
		"primary": "guard",
		"secondary": "will",
		"secondary_gain": 3,
		"penalty": "",
		"base_gain": 4,
		"penalty_amount": 0,
		"tiredness_delta": 19,
		"stress_delta": 5,
		"bond_delta": 3,
		"station": "sparring",
		"drill_key": "spar",
	},
	"rest": {
		"label": "Rest",
		"subtitle": "tiredness −50",
		"primary": "",
		"secondary": "vigor",
		"secondary_gain": 1,
		"penalty": "",
		"base_gain": 0,
		"penalty_amount": 0,
		"tiredness_delta": -50,
		"stress_delta": -18,
		"bond_delta": 1,
		"station": "barn",
		"drill_key": "",
	},
	"play": {
		"label": "Play",
		"subtitle": "+bond, −stress",
		"primary": "",
		"secondary": "will",
		"secondary_gain": 1,
		"penalty": "",
		"base_gain": 0,
		"penalty_amount": 0,
		"tiredness_delta": -18,
		"stress_delta": -28,
		"bond_delta": 9,
		"station": "meadow",
		"drill_key": "",
	},
}

const DRILL_KEYS: Array[String] = ["might", "agility", "wits", "water", "spar"]

# Drill mastery XP thresholds for Lv.1 -> Lv.2 -> Lv.3 -> Lv.4
const DRILL_LEVEL_XP: Array[int] = [0, 3, 7, 12]
const DRILL_LEVEL_BONUS: Array[int] = [0, 1, 2, 4]

# Pair training & pack play bonuses when 2+ monsters share a station in the same week
const PAIR_TRAIN_PRIMARY_BONUS := 1
const PAIR_TRAIN_SECONDARY_BONUS := 1
const PAIR_TRAIN_BOND_BONUS := 3
const PAIR_TRAIN_STRESS_RELIEF := -3
const PAIR_PLAY_BOND_BONUS := 3
const PAIR_PLAY_STRESS_RELIEF := -6

# Fatigue & stress thresholds
const TIRED_WARN_THRESHOLD := 60
const OVERWORK_TIRED_THRESHOLD := 75
const INJURY_RISK_TIRED_THRESHOLD := 82
const HIGH_STRESS_THRESHOLD := 60
const BURNOUT_STRESS_THRESHOLD := 80
const STALE_STREAK_LIMIT := 3

# Favorite food perk
const FAVORITE_FOOD_BOND_BONUS := 2
const FAVORITE_FOOD_STRESS_RELIEF := -5

# Life stage multipliers
const STAGE_GROWTH_MULT := {
	"Whelp": 0.92,
	"Prime": 1.18,
	"Veteran": 0.95,
	"Elder": 0.72,
}

const STAGE_CLARITY_BONUS := {
	"Whelp": -0.04,
	"Prime": 0.0,
	"Veteran": 0.08,
	"Elder": 0.12,
}

# Weekly coin stipends
const COIN_REWARD_TRAIN := 10
const COIN_REWARD_CARE := 5
const COIN_REWARD_GREAT_WEEK_BONUS := 4


static func drill_level_from_xp(xp: int) -> int:
	var lvl := 1
	for i in range(DRILL_LEVEL_XP.size()):
		if xp >= DRILL_LEVEL_XP[i]:
			lvl = i + 1
	return lvl


static func drill_bonus_from_level(level: int) -> int:
	var idx := clampi(level - 1, 0, DRILL_LEVEL_BONUS.size() - 1)
	return DRILL_LEVEL_BONUS[idx]
