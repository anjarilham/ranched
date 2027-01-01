class_name SpeciesCatalog
extends RefCounted

const SPECIES := {
	"Cragback": {
		"species": "Cragback",
		"role": "Heavy Bruiser",
		"lifespan_weeks": 48,
		"prime_start": 0.22,
		"prime_end": 0.68,
		"favorite_food": "meat",
		"base_trait": "Ironhide",
		"growth": {
			"might": 1.24,
			"agility": 0.86,
			"wits": 0.92,
			"vigor": 1.20,
			"guard": 1.25,
			"will": 1.10,
		},
		"base_stats": {
			"might": 10,
			"agility": 5,
			"wits": 6,
			"vigor": 14,
			"guard": 11,
			"will": 9,
		},
		"tiredness_scale": 0.92,
		"rest_bonus": 0,
		"clarity_bonus": 0.0,
		"great_week_bonus": 0.0,
	},
	"Embercrest": {
		"species": "Embercrest",
		"role": "Swift Striker",
		"lifespan_weeks": 44,
		"prime_start": 0.18,
		"prime_end": 0.64,
		"favorite_food": "berries",
		"base_trait": "Quickfoot",
		"growth": {
			"might": 0.92,
			"agility": 1.26,
			"wits": 1.06,
			"vigor": 0.94,
			"guard": 0.86,
			"will": 1.04,
		},
		"base_stats": {
			"might": 7,
			"agility": 10,
			"wits": 7,
			"vigor": 11,
			"guard": 7,
			"will": 9,
		},
		"tiredness_scale": 1.0,
		"rest_bonus": 0,
		"clarity_bonus": 0.02,
		"great_week_bonus": 0.04,
	},
	"Streamwyrm": {
		"species": "Streamwyrm",
		"role": "Tactical Mind",
		"lifespan_weeks": 52,
		"prime_start": 0.28,
		"prime_end": 0.74,
		"favorite_food": "berries",
		"base_trait": "Deep Focus",
		"growth": {
			"might": 0.86,
			"agility": 0.96,
			"wits": 1.28,
			"vigor": 1.06,
			"guard": 1.00,
			"will": 1.24,
		},
		"base_stats": {
			"might": 6,
			"agility": 6,
			"wits": 11,
			"vigor": 12,
			"guard": 9,
			"will": 12,
		},
		"tiredness_scale": 1.0,
		"rest_bonus": 6,
		"clarity_bonus": 0.06,
		"great_week_bonus": 0.0,
	},
	"Mossback": {
		"species": "Mossback",
		"role": "Enduring Guardian",
		"lifespan_weeks": 56,
		"prime_start": 0.30,
		"prime_end": 0.76,
		"favorite_food": "berries",
		"base_trait": "Patient Shell",
		"growth": {
			"might": 1.05,
			"agility": 0.76,
			"wits": 1.08,
			"vigor": 1.32,
			"guard": 1.30,
			"will": 1.18,
		},
		"base_stats": {
			"might": 8,
			"agility": 4,
			"wits": 8,
			"vigor": 16,
			"guard": 13,
			"will": 11,
		},
		"tiredness_scale": 0.88,
		"rest_bonus": 5,
		"clarity_bonus": 0.02,
		"great_week_bonus": 0.0,
	},
	"Galehorn": {
		"species": "Galehorn",
		"role": "Relentless Charger",
		"lifespan_weeks": 46,
		"prime_start": 0.20,
		"prime_end": 0.66,
		"favorite_food": "meat",
		"base_trait": "Windstride",
		"growth": {
			"might": 1.16,
			"agility": 1.22,
			"wits": 0.84,
			"vigor": 1.04,
			"guard": 0.92,
			"will": 0.96,
		},
		"base_stats": {
			"might": 9,
			"agility": 9,
			"wits": 5,
			"vigor": 12,
			"guard": 8,
			"will": 8,
		},
		"tiredness_scale": 1.04,
		"rest_bonus": 0,
		"clarity_bonus": -0.02,
		"great_week_bonus": 0.03,
	},
	"Ashmaw": {
		"species": "Ashmaw",
		"role": "Cunning Predator",
		"lifespan_weeks": 44,
		"prime_start": 0.22,
		"prime_end": 0.65,
		"favorite_food": "meat",
		"base_trait": "Sharp Instinct",
		"growth": {
			"might": 1.18,
			"agility": 1.06,
			"wits": 1.18,
			"vigor": 0.90,
			"guard": 0.88,
			"will": 0.94,
		},
		"base_stats": {
			"might": 9,
			"agility": 8,
			"wits": 9,
			"vigor": 10,
			"guard": 7,
			"will": 8,
		},
		"tiredness_scale": 1.06,
		"rest_bonus": -2,
		"clarity_bonus": 0.04,
		"great_week_bonus": 0.02,
	},
}


static func get_profile(species_name: String) -> Dictionary:
	if SPECIES.has(species_name):
		return SPECIES[species_name]
	return {
		"species": species_name,
		"role": "All-Rounder",
		"lifespan_weeks": 48,
		"prime_start": 0.22,
		"prime_end": 0.70,
		"favorite_food": "plain",
		"base_trait": "Adaptable",
		"growth": {
			"might": 1.0,
			"agility": 1.0,
			"wits": 1.0,
			"vigor": 1.0,
			"guard": 1.0,
			"will": 1.0,
		},
		"base_stats": {
			"might": 8,
			"agility": 8,
			"wits": 8,
			"vigor": 12,
			"guard": 8,
			"will": 8,
		},
		"tiredness_scale": 1.0,
		"rest_bonus": 0,
		"clarity_bonus": 0.0,
		"great_week_bonus": 0.0,
	}


static func growth_mult(species_name: String, stat_key: String) -> float:
	var profile := get_profile(species_name)
	var growth: Dictionary = profile.get("growth", {})
	return float(growth.get(stat_key, 1.0))


static func list_species_names() -> Array[String]:
	var names: Array[String] = []
	for key in SPECIES.keys():
		names.append(str(key))
	return names
