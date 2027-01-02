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
	"Dough Pup": {"note": "Big, loyal and eager. Flops on top of you.", "names": [
		["Waffle", "Everybody's Friend"], ["Barley", "Follows You Around"], ["Scone", "Thinks It Is Small"], ["Bagel", "Digs Holes"], ["Tater", "Sheds Everywhere"], ["Muffin", "Afraid of Cats"]]},
	"Little Raptor": {"note": "Fast and fierce up close. Nothing from afar.", "names": [
		["Nip", "Always Hunting"], ["Zig", "Bites First"], ["Talon", "Plays Rough"], ["Dash", "Hates Waiting"], ["Snag", "Steals Lunches"], ["Rip", "Soft at Heart"]]},
	"Barn Chick": {"note": "Tiny, and afraid of nothing.", "names": [
		["Peep", "Brave for No Reason"], ["Yolk", "Picks Fights"], ["Maize", "Up Before Dawn"], ["Henny", "Bosses Everyone"], ["Speck", "Small but Loud"], ["Corny", "Tells Bad Jokes"]]},
	"Pond Frog": {"note": "Waits, then jumps a long way. Helpless up close.", "names": [
		["Lily", "Calm as a Pond"], ["Hopkin", "Stares for Hours"], ["Croak", "Sings at Night"], ["Bog", "Likes the Rain"], ["Newton", "Thinks Before It Jumps"], ["Puddle", "Hard to Surprise"]]},
	"Boxing Hare": {"note": "Quick fists and a hard chin. Nothing from afar.", "names": [
		["Mitts", "Always Warming Up"], ["Bop", "Fierce but Fair"], ["Scamp", "Never Skips a Round"], ["Dodger", "Light on Its Feet"], ["Clove", "Bad at Losing"], ["Duke", "Shakes Hands First"]]},
	"Blossom Tree": {"note": "Hard to fell, and in no hurry at all.", "names": [
		["Petal", "Loves Spring"], ["Twiggy", "Creaks When It Laughs"], ["Willow", "Listens to Birds"], ["Sappy", "Cries at Weddings"], ["Knot", "Set in Its Ways"], ["Maple", "Sweet on Everyone"]]},
	"Story Book": {"note": "Sharp enough to be told its moves. Fights from afar.", "names": [
		["Folio", "Knows How It Ends"], ["Blurb", "Gives Away the Plot"], ["Quarto", "Corrects Everyone"], ["Margin", "Full of Notes"], ["Fable", "Makes Things Up"], ["Tome", "Takes Itself Seriously"]]},
	"Tea Pot": {"note": "Spits hot tea from anywhere. Boils over easily.", "names": [
		["Steep", "Boils Over Easily"], ["Chai", "Warm to Everyone"], ["Brew", "Never in a Hurry"], ["Assam", "Strong Opinions"], ["Dollop", "Spills Secrets"], ["Simmer", "Hums Before It Shouts"]]},
	"Treasure Chest": {"note": "Slow and hard to hurt. Bites those who reach in.", "names": [
		["Trove", "Does Not Share"], ["Hinges", "Creaks on Purpose"], ["Coffer", "Counts Its Coins"], ["Doubloon", "Dreams of the Sea"], ["Plunder", "Full of Surprises"], ["Hoard", "Trusts Nobody"]]},
	"Grandfather Clock": {"note": "Sharp enough to be told its moves. Never hurries.", "names": [
		["Tock", "Always on Time"], ["Horace", "Tells Long Stories"], ["Chimes", "Loud on the Hour"], ["Noon", "Naps at Twelve"], ["Tempus", "Older and Wiser"], ["Pendle", "Will Not Be Rushed"]]},
	"Fuse Ferret": {"note": "Quick and full of rockets. Strongest from afar, but frail.", "names": [
		["Fizz", "Never Thinks Twice"], ["Squib", "All Talk, Some Bang"], ["Wick", "Burns at Both Ends"], ["Popper", "Loves a Loud Noise"], ["Cinch", "Has a Plan, Honest"], ["Tinder", "Easily Set Off"]]},
	"Reef Hood": {"note": "A fierce hunter that strikes up close. Nothing from afar.", "names": [
		["Coralie", "Stares First"], ["Brack", "Holds a Grudge"], ["Venna", "Patient as the Tide"], ["Scylle", "Proud of Its Crown"], ["Shoal", "Talks to Its Fish"], ["Krait", "Counts Its Enemies"]]},
	"Tub Noodle": {"note": "Tough, gentle and hard to hurry. Helpless up close.", "names": [
		["Soak", "Five More Minutes"], ["Udon", "Goes With the Flow"], ["Lather", "Hums in the Bath"], ["Puddles", "Splashes Everyone"], ["Sudsy", "Clean and Proud of It"], ["Dozer", "Asleep Before Noon"]]},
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
