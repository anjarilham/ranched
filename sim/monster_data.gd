class_name MonsterData
extends RefCounted

var id: String = ""
var display_name: String = ""
var species: String = ""
var personality: String = ""
var home_zone: String = "bridge"

var might: int = 10
var agility: int = 5
var wits: int = 6
var vigor: int = 12
var guard_stat: int = 8
var will_stat: int = 8

var tiredness: int = 0
var bond: int = 30
var age_weeks: int = 1
var max_lifespan_weeks: int = 48
var generation: int = 1


static func create(config: Dictionary) -> MonsterData:
	var m := MonsterData.new()
	m.id = str(config.get("id", "monster"))
	m.display_name = str(config.get("display_name", "Creature"))
	m.species = str(config.get("species", "Beast"))
	m.personality = str(config.get("personality", "Curious"))
	m.home_zone = str(config.get("home_zone", "bridge"))
	m.might = int(config.get("might", 10))
	m.agility = int(config.get("agility", 5))
	m.wits = int(config.get("wits", 6))
	m.vigor = int(config.get("vigor", 12))
	m.guard_stat = int(config.get("guard_stat", 8))
	m.will_stat = int(config.get("will_stat", 8))
	m.tiredness = clampi(int(config.get("tiredness", 0)), 0, 100)
	m.bond = clampi(int(config.get("bond", 30)), 0, 100)
	m.age_weeks = maxi(1, int(config.get("age_weeks", 1)))
	m.max_lifespan_weeks = maxi(12, int(config.get("max_lifespan_weeks", 48)))
	m.generation = maxi(1, int(config.get("generation", 1)))
	return m


func great_week_chance() -> float:
	var raw := 0.10 + float(bond) * 0.004 - float(tiredness) * 0.002
	return clampf(raw, 0.05, 0.55)


func great_week_percent() -> int:
	return int(round(great_week_chance() * 100.0))


func order_obedience_profile() -> Dictionary:
	# Intelligence (wits) determines clarity of understanding; bond determines willingness to obey.
	var clarity := clampf(0.30 + float(wits) * 0.025, 0.25, 0.96)
	var loyalty := clampf(0.35 + float(bond) * 0.006 - float(tiredness) * 0.002, 0.20, 0.98)
	var combined := clampf(clarity * 0.5 + loyalty * 0.5, 0.15, 0.97)
	return {
		"clarity": clarity,
		"loyalty": loyalty,
		"chance": combined,
	}


func combat_power() -> float:
	return float(might) * 1.15 + float(agility) * 1.0 + float(wits) * 1.05 + float(bond) * 0.12 - float(tiredness) * 0.15


func clamp_stats() -> void:
	might = clampi(might, 1, 999)
	agility = clampi(agility, 1, 999)
	wits = clampi(wits, 1, 999)
	vigor = clampi(vigor, 1, 999)
	guard_stat = clampi(guard_stat, 1, 999)
	will_stat = clampi(will_stat, 1, 999)
	tiredness = clampi(tiredness, 0, 100)
	bond = clampi(bond, 0, 100)
