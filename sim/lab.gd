class_name Lab
extends RefCounted
## The Lab in the city, where every new creature comes from: the standard ones it
## sells. Waking them from files is in waking.gd, combining two in combining.gd.

const PRICE := 30
## As many as there are places on the ranch: see main.gd.
const MAX_CREATURES := 6

## How far a creature may be from the usual size of its species, in percent.
const STATURE := 8

## What the Lab can make: a word about each, and the names and natures it gives,
## in turn. There must be at least MAX_CREATURES names each.
const STOCK := {
	"Cragback": {"note": "Strong and sturdy, a little slow.", "names": [
		["Bramble", "Stubbornly Loyal"], ["Thistle", "Quietly Curious"], ["Briar", "Short-tempered"], ["Burdock", "Slow to Anger"], ["Flint", "Hard to Impress"], ["Cobble", "Gentle Giant"]]},
	"Embercrest": {"note": "Quick and bold. Cannot take many hits.", "names": [
		["Cinder", "Clever Mischief"], ["Kindle", "Never Sits Still"], ["Rusty", "Cheerful Thief"], ["Flick", "Easily Bored"], ["Saffron", "Born Show-off"], ["Tinder", "Hot-headed"]]},
	"Streamwyrm": {"note": "Clever and calm. Fights from afar.", "names": [
		["Tidecoil", "Drowsy Stoic"], ["Eddy", "Daydreamer"], ["Brook", "Patient Watcher"], ["Ripple", "Politely Nosy"], ["Marsh", "Hums to Itself"], ["Delta", "Takes Its Time"]]},
	"Juggler Octopus": {"note": "Throws from afar. Helpless up close.", "names": [
		["Pip", "Shameless Showoff"], ["Topsy", "Practical Joker"], ["Dot", "Eager to Please"], ["Bobbin", "Nervous Genius"], ["Figaro", "Loves Applause"], ["Inky", "Sore Loser"]]},
	"Cottage Crab": {"note": "Tough and slow. Lands on you, house and all.", "names": [
		["Hobb", "House-proud"], ["Nook", "Keeps to Itself"], ["Pebble", "Proud of Its Roof"], ["Hatch", "Always Tidying"], ["Gable", "Suspicious of Guests"], ["Latch", "Early Riser"]]},
	"Grumble Cloud": {"note": "Thunder at mid range. Nothing from afar.", "names": [
		["Drizzle", "Tender Grump"], ["Mizzle", "Secretly Cheerful"], ["Squall", "All Bark"], ["Puff", "Sighs a Lot"], ["Nimbus", "Takes Offence"], ["Sleet", "Dry Humour"]]},
}


static func stature_for(fingerprint: String) -> int:
	return 100 - STATURE + Waking.pick(fingerprint, "stature", STATURE * 2 + 1)


## A name and nature nobody on the ranch has, and no retired one had if possible.
static func name_for(species: String, here: Array, gone: Array) -> Array:
	var names: Array = STOCK[species]["names"]
	for who in names:
		if not here.has(who[0]) and not gone.has(who[0]):
			return who
	for who in names:
		if not here.has(who[0]):
			return who
	return names[0]
