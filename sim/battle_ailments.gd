class_name BattleAilments
extends RefCounted
## What a hit can leave behind, and how a creature's nature and traits stand up
## to it. Kept rare on purpose: a creature has one at a time, with a rest
## after it. Every number worth tuning is here.

## Chance that a hit which can cause an ailment does.
const CHANCE := 0.18
const SIGNATURE_CHANCE := 0.75
## After one ends, nothing new takes hold for this long.
const REST_SECONDS := 5.0

const SLOWED_PACE := 0.6
const BURN_PER_SECOND := 1.6
## How much less of an order gets through to a rattled creature.
const RATTLED_CLARITY := 0.40

const ALL := {
	"slowed": {"name": "Slowed", "seconds": 5.0, "note": "%s is slowed: hard to get away or catch up."},
	"rooted": {"name": "Rooted", "seconds": 2.8, "note": "%s is rooted: it cannot walk, charge or dodge."},
	"stunned": {"name": "Stunned", "seconds": 1.5, "note": "%s is stunned and can do nothing."},
	"burning": {"name": "Burning", "seconds": 5.0, "note": "%s is burning and losing health."},
	"rattled": {"name": "Rattled", "seconds": 6.0, "note": "%s is rattled: it may mishear you and acts at random."},
}

## Never takes hold. By species, name or trait.
const IMMUNE := {
	"Ironhide": "stunned",
	"Embercrest": "burning",
	"Deep Focus": "rattled",
	"Slippery": "slowed",
	"Weightless": "rooted",
	"Fearless": "rattled",
	"Cold-blooded": "burning",
	"Deep Roots": "rooted",
	"Kettle-hot": "burning",
	"Clockwork": "slowed",
	"Half Asleep": "stunned",
	"Moss": "rooted",
	"Grit": "burning",
	"Craglord": "stunned",
}

## How long it lasts compared with normal, by trait. "" means every ailment.
const SHAKES_OFF := {
	"Quickfoot": {"slowed": 0.5, "rooted": 0.5},
	"Windstride": {"slowed": 0.5},
	"Homebody": {"": 0.6},
	"Eager": {"rattled": 0.5, "slowed": 0.7},
	"Keen Hunter": {"slowed": 0.5},
	"Iron Chin": {"stunned": 0.4},
	"Jumpy": {"rooted": 0.4, "slowed": 0.6},
	"Salt Scales": {"burning": 0.4, "stunned": 0.6},
	"Padlocked": {"stunned": 0.5, "rattled": 0.5},
	"Well-read": {"rattled": 0.4, "stunned": 0.8},
	"Devoted": {"rattled": 0.5},
	"Scholar": {"rattled": 0.7},
	"Steady": {"": 0.75},
}


static func is_immune(monster: MonsterData, id: String) -> bool:
	for key in [monster.species, monster.display_name] + monster.traits:
		if IMMUNE.get(key, "") == id:
			return true
	return false


static func seconds_for(monster: MonsterData, id: String) -> float:
	var s := float(ALL[id]["seconds"]) / (1.0 + monster.will_stat * 0.015)
	for t in monster.traits:
		var eased: Dictionary = SHAKES_OFF.get(t, {})
		s *= float(eased.get(id, 1.0)) * float(eased.get("", 1.0))
	return s
