class_name Combining
extends RefCounted
## Two creatures become one new one: the body of the first, in the colours of
## the second and with its signature part and the move that goes with it. A basic
## creature has no part: it gives its colours and a move, and the body keeps its own. Both are gone for good, at any age.
## Nothing to do with Retirement, but what the two have learned is shared out by
## the same measure, so that it levels off over the generations.


## Why these two cannot be combined, or "".
static func trouble(body: MonsterData, giver: MonsterData) -> String:
	if body == null or giver == null or body == giver:
		return "It takes two creatures."
	if not SpeciesCatalog.PARTS.has(body.body()) or not SpeciesCatalog.PARTS.has(look_of(giver)):
		return "These two cannot be combined."
	return ""


## The body whose colours and part a creature shows: what it passes on.
static func look_of(m: MonsterData) -> String:
	return m.mixed_with if m.mixed_with != "" else m.body()


## The newcomer, not yet on any ranch. The same two always give the same one, so
## this is also the preview. `here` and `gone` are names that are taken.
static func child(body: MonsterData, giver: MonsterData, here: Array, gone: Array) -> MonsterData:
	var look := look_of(giver)
	var others := here.filter(func(n: String) -> bool: return n != body.display_name and n != giver.display_name)
	# It is someone new, so it takes a parent's name only when no other is free.
	var who := Lab.name_for(body.species, here, gone)
	if here.has(who[0]):
		who = Lab.name_for(body.species, others, gone)
	var m := MonsterData.create({
		"species": body.species, "display_name": who[0], "personality": who[1], "bond": 28, "stature": body.stature,
		"mixed_with": "" if look == body.body() else look,
		"learned_move": "" if look == body.body() else BattleMoves.PART_MOVES[look]["id"],
	})
	for parent in [body, giver]:
		Retirement.give(Retirement.gift_of(parent), m)
	m.generation = maxi(body.generation, giver.generation) + 1
	return m


## The move that came with the part, in words, or "".
static func describe_move(m: MonsterData) -> String:
	var change := BattleMoves.swap(m)
	if change.is_empty():
		return ""
	var new: Dictionary = change["new"]
	var part: String = SpeciesCatalog.PARTS[look_of(m)]
	return "With its %s comes %s, %s, instead of %s." % [part if part != "" else "new colours", new["name"], {"close": "a close move", "mid": "a move for mid range", "far": "a move from afar"}[new["band"]], change["old"]["name"]]


## What the two hand down together, in words, or "".
static func describe(m: MonsterData) -> String:
	var plain := MonsterData.create({"species": m.species, "bond": 28})
	var extra := {"stats": {}, "bond": m.bond - plain.bond, "trait": ""}
	for stat in SpeciesCatalog.get_profile(m.species)["base_stats"]:
		if m.get_stat(stat) > plain.get_stat(stat):
			extra["stats"][stat] = m.get_stat(stat) - plain.get_stat(stat)
	var words := Retirement.describe(extra)
	for t in m.traits:
		if not plain.traits.has(t):
			words += ("" if words == "" else ", ") + "the trait " + t
	return words
