class_name Retirement
extends RefCounted
## Old age: when a creature leaves the ranch, and the gift it leaves behind for
## the next newcomer, whatever its species. Nothing to do with combining, where
## both creatures vanish.

## How much of each stat the elder gained in its life is in its gift.
## It levels off over the generations instead of piling up.
const STAT_SHARE := 0.12
const BOND_SHARE := 0.20
## Earned traits worth handing down. Only the last one learned is.
const HANDED_DOWN: Array[String] = ["Devoted", "Scholar", "Steady"]


## An elder may go whenever you like. Past its last week it has to.
static func may_retire(m: MonsterData) -> bool:
	return m.life_stage() == "Elder" or is_due(m)


static func is_due(m: MonsterData) -> bool:
	return m.weeks_left() <= 0


## {"from": name, "stats": {stat: points}, "bond": points, "trait": name or "", "generation": whose turn it is next}
static func gift_of(elder: MonsterData) -> Dictionary:
	var base: Dictionary = SpeciesCatalog.get_profile(elder.species)["base_stats"]
	var stats := {}
	for stat in base:
		var points := int(round(maxi(0, elder.get_stat(stat) - int(base[stat])) * STAT_SHARE))
		if points > 0:
			stats[stat] = points
	var skill := ""
	for t in elder.traits:
		if HANDED_DOWN.has(t):
			skill = t
	return {"from": elder.display_name, "stats": stats, "bond": int(elder.bond * BOND_SHARE), "trait": skill, "generation": elder.generation + 1}


static func give(gift: Dictionary, young: MonsterData) -> void:
	for stat in gift["stats"]:
		young.add_stat(stat, gift["stats"][stat])
	young.bond += gift["bond"]
	young.generation = gift["generation"]
	if gift["trait"] != "" and not young.traits.has(gift["trait"]):
		young.traits.append(gift["trait"])
	young.clamp_stats()


## "+9 Might, +6 Guard, the trait Devoted"
static func describe(gift: Dictionary) -> String:
	var parts: Array[String] = []
	for stat in gift["stats"]:
		parts.append("+%d %s" % [gift["stats"][stat], str(stat).capitalize()])
	if gift["bond"] > 0:
		parts.append("+%d Bond" % gift["bond"])
	if gift["trait"] != "":
		parts.append("the trait " + gift["trait"])
	return ", ".join(parts)


## A gift read back from a save, where every number has become a float.
static func gift_from(data: Dictionary) -> Dictionary:
	var stats := {}
	for stat in data["stats"]:
		stats[str(stat)] = int(data["stats"][stat])
	return {"from": str(data["from"]), "stats": stats, "bond": int(data["bond"]), "trait": str(data["trait"]), "generation": int(data["generation"])}
