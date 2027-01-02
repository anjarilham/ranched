class_name CreatureHall
extends RefCounted
## Creatures looking for a home. The player takes them in at the Creature Hall.
## `id` also names the body: see CreatureRig.

const ADOPT_COST := 30

const RESIDENTS := {
	"juggler_octopus": {
		"display_name": "Pip", "species": "Juggler Octopus", "personality": "Shameless Showoff", "bond": 30,
		"note": "Throws from afar. Helpless up close.",
	},
	"cottage_crab": {
		"display_name": "Hobb", "species": "Cottage Crab", "personality": "House-proud", "bond": 28,
		"note": "Tough and slow. Lands on you, house and all.",
	},
	"grumble_cloud": {
		"display_name": "Drizzle", "species": "Grumble Cloud", "personality": "Tender Grump", "bond": 24,
		"note": "Thunder at mid range. Nothing from afar.",
	},
}


static func make(id: String) -> MonsterData:
	var config: Dictionary = RESIDENTS[id].duplicate()
	config["id"] = id
	return MonsterData.create(config)
