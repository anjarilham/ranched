class_name BattleMoves
extends RefCounted
## Every move and every fight number worth tuning. Distances are in metres,
## measured between the middles of the two creatures.

const CLOSE_END := 3.5
const MID_END := 7.0
const BANDS: Array[String] = ["close", "mid", "far"]

## Creatures this sharp can be told exactly which move to use.
const MOVE_ORDER_WITS := 10
const VOICE_SECONDS := 3.0
const TIME_LIMIT := 75.0
const WINDED_BELOW := 8.0

## The Deep Focus trait: how briskly a creature returns to its own distance, and
## how often it still strikes on the way. Small changes here move win rates a lot.
const FOCUS_PACE := 1.4
const FOCUS_STRAY := 0.6

## kind: how it reaches the other creature.
##   strike  a blow from where it stands     rush  a charge along the ground
##   leap    a jump onto the target          shot  something thrown or spat
## ailment: what a hit may leave behind, see BattleAilments. Most moves have none.
## Each set lists its biggest move last: the signature, worth saving up for.
## A set need not cover every distance. Where a creature has no move it is
## helpless, and that is a large part of its character.
## Creatures are looked up by species; the beasts of the Cups by name.
const SETS := {
	"Cragback": [
		{"id": "knuckle_jab", "name": "Knuckle Jab", "band": "close", "kind": "strike", "cost": 15, "power": 9.0, "knock": 0.9, "windup": 0.30, "look": "horn"},
		{"id": "bull_rush", "name": "Bull Rush", "band": "mid", "kind": "rush", "cost": 26, "power": 10.0, "knock": 0.5, "windup": 0.45, "look": "horn"},
		{"id": "fist_slam", "name": "Fist Slam", "band": "close", "kind": "strike", "cost": 28, "power": 16.0, "knock": 1.8, "windup": 0.45, "look": "slam"},
		{"id": "crush", "name": "Crush", "band": "close", "kind": "strike", "cost": 55, "power": 42.0, "knock": 3.2, "windup": 0.70, "look": "slam", "ailment": "stunned"},
	],
	"Embercrest": [
		{"id": "quick_nip", "name": "Quick Nip", "band": "close", "kind": "strike", "cost": 14, "power": 8.5, "knock": 0.5, "windup": 0.20, "look": "bite"},
		{"id": "tail_whip", "name": "Tail Whip", "band": "mid", "kind": "rush", "cost": 24, "power": 11.0, "knock": 2.0, "windup": 0.35, "look": "spin"},
		{"id": "spark_spit", "name": "Spark Spit", "band": "far", "kind": "shot", "cost": 18, "power": 8.5, "knock": 0.4, "windup": 0.40, "look": "ember", "ailment": "burning"},
		{"id": "ember_leap", "name": "Ember Leap", "band": "mid", "kind": "leap", "cost": 52, "power": 37.0, "knock": 2.6, "windup": 0.55, "look": "flame", "ailment": "burning"},
	],
	"Streamwyrm": [
		{"id": "bubble_burst", "name": "Bubble Burst", "band": "far", "kind": "shot", "cost": 30, "power": 13.5, "knock": 2.4, "windup": 0.50, "look": "water", "ailment": "rattled"},
		{"id": "fin_slap", "name": "Fin Slap", "band": "mid", "kind": "rush", "cost": 20, "power": 8.5, "knock": 4.2, "windup": 0.35, "look": "spin"},
		{"id": "water_jet", "name": "Water Jet", "band": "far", "kind": "shot", "cost": 21, "power": 9.0, "knock": 1.0, "windup": 0.40, "look": "water", "ailment": "slowed"},
		{"id": "tide_wave", "name": "Tide Wave", "band": "far", "kind": "shot", "cost": 55, "power": 38.0, "knock": 3.0, "windup": 0.75, "look": "wave", "ailment": "slowed"},
	],
	# Keeps its distance and throws things. Helpless once you are upon it.
	"Juggler Octopus": [
		{"id": "ball_toss", "name": "Ball Toss", "band": "far", "kind": "shot", "cost": 18, "power": 9.0, "knock": 0.6, "windup": 0.35, "look": "ball"},
		{"id": "curveball", "name": "Curveball", "band": "mid", "kind": "shot", "cost": 24, "power": 11.0, "knock": 1.8, "windup": 0.40, "look": "ball"},
		{"id": "cartwheel", "name": "Cartwheel", "band": "mid", "kind": "rush", "cost": 22, "power": 10.0, "knock": 4.0, "windup": 0.35, "look": "spin"},
		{"id": "grand_finale", "name": "Grand Finale", "band": "far", "kind": "shot", "cost": 55, "power": 38.0, "knock": 2.8, "windup": 0.75, "look": "balls", "ailment": "rattled"},
	],
	# A slow wall: something for every distance, and a house to land on you with.
	"Cottage Crab": [
		{"id": "claw_snap", "name": "Claw Snap", "band": "close", "kind": "strike", "cost": 15, "power": 9.0, "knock": 0.6, "windup": 0.30, "look": "bite"},
		{"id": "scuttle_pinch", "name": "Scuttle Pinch", "band": "mid", "kind": "rush", "cost": 25, "power": 11.0, "knock": 0.3, "windup": 0.45, "look": "bite", "ailment": "rooted"},
		{"id": "chimney_puff", "name": "Chimney Puff", "band": "far", "kind": "shot", "cost": 20, "power": 9.0, "knock": 0.6, "windup": 0.45, "look": "smoke"},
		{"id": "house_drop", "name": "House Drop", "band": "mid", "kind": "leap", "cost": 55, "power": 37.0, "knock": 2.6, "windup": 0.70, "look": "slam", "ailment": "stunned"},
	],
	# A small storm: it has to drift near before it can let go.
	"Grumble Cloud": [
		{"id": "thunderclap", "name": "Thunderclap", "band": "close", "kind": "strike", "cost": 24, "power": 11.0, "knock": 3.0, "windup": 0.40, "look": "roar", "ailment": "rattled"},
		{"id": "cold_shower", "name": "Cold Shower", "band": "mid", "kind": "shot", "cost": 20, "power": 9.0, "knock": 0.6, "windup": 0.40, "look": "water", "ailment": "slowed"},
		{"id": "spark", "name": "Spark", "band": "mid", "kind": "shot", "cost": 24, "power": 11.5, "knock": 0.8, "windup": 0.35, "look": "bolt"},
		{"id": "thunderbolt", "name": "Thunderbolt", "band": "mid", "kind": "shot", "cost": 55, "power": 38.0, "knock": 2.4, "windup": 0.75, "look": "thunder", "ailment": "stunned"},
	],
	# A heap of puppy: gentle taps, and then all of it at once.
	"Dough Pup": [
		{"id": "paw_swat", "name": "Paw Swat", "band": "close", "kind": "strike", "cost": 15, "power": 9.0, "knock": 1.0, "windup": 0.3, "look": "horn"},
		{"id": "big_bark", "name": "Big Bark", "band": "close", "kind": "strike", "cost": 24, "power": 11.0, "knock": 2.6, "windup": 0.4, "look": "roar", "ailment": "rattled"},
		{"id": "happy_tackle", "name": "Happy Tackle", "band": "mid", "kind": "rush", "cost": 26, "power": 11.0, "knock": 1.6, "windup": 0.45, "look": "horn"},
		{"id": "belly_flop", "name": "Belly Flop", "band": "mid", "kind": "leap", "cost": 55, "power": 38.0, "knock": 2.6, "windup": 0.7, "look": "slam", "ailment": "stunned"},
	],
	# Runs its prey down and holds on.
	"Little Raptor": [
		{"id": "snap", "name": "Snap", "band": "close", "kind": "strike", "cost": 14, "power": 8.5, "knock": 0.5, "windup": 0.2, "look": "bite"},
		{"id": "raking_kick", "name": "Raking Kick", "band": "close", "kind": "strike", "cost": 24, "power": 12.0, "knock": 1.4, "windup": 0.35, "look": "horn"},
		{"id": "run_down", "name": "Run Down", "band": "mid", "kind": "rush", "cost": 22, "power": 10.0, "knock": 0.4, "windup": 0.35, "look": "bite"},
		{"id": "jaw_clamp", "name": "Jaw Clamp", "band": "close", "kind": "strike", "cost": 54, "power": 39.0, "knock": 1.6, "windup": 0.6, "look": "bite", "ailment": "rooted"},
	],
	# Too small to be hit, too proud to run.
	"Barn Chick": [
		{"id": "peck", "name": "Peck", "band": "close", "kind": "strike", "cost": 13, "power": 8.0, "knock": 0.4, "windup": 0.18, "look": "bite"},
		{"id": "wing_slap", "name": "Wing Slap", "band": "close", "kind": "strike", "cost": 22, "power": 10.5, "knock": 2.6, "windup": 0.3, "look": "spin"},
		{"id": "flying_kick", "name": "Flying Kick", "band": "mid", "kind": "leap", "cost": 24, "power": 11.0, "knock": 1.2, "windup": 0.35, "look": "horn"},
		{"id": "cannonball", "name": "Cannonball", "band": "mid", "kind": "rush", "cost": 52, "power": 37.0, "knock": 2.8, "windup": 0.55, "look": "spin", "ailment": "stunned"},
	],
	# Sits far away with its tongue ready, until it jumps.
	"Pond Frog": [
		{"id": "tongue_flick", "name": "Tongue Flick", "band": "mid", "kind": "shot", "cost": 20, "power": 10.0, "knock": 0.3, "windup": 0.3, "look": "tongue", "ailment": "slowed"},
		{"id": "belly_bump", "name": "Belly Bump", "band": "mid", "kind": "leap", "cost": 25, "power": 10.5, "knock": 3.4, "windup": 0.4, "look": "slam"},
		{"id": "pond_spit", "name": "Pond Spit", "band": "far", "kind": "shot", "cost": 19, "power": 9.0, "knock": 0.8, "windup": 0.4, "look": "water"},
		{"id": "great_leap", "name": "Great Leap", "band": "far", "kind": "leap", "cost": 55, "power": 38.0, "knock": 2.8, "windup": 0.7, "look": "slam", "ailment": "stunned"},
	],
	# Gets in, lands one, and bounces out again.
	"Boxing Hare": [
		{"id": "glove_jab", "name": "Glove Jab", "band": "close", "kind": "strike", "cost": 13, "power": 8.5, "knock": 0.4, "windup": 0.18, "look": "horn"},
		{"id": "one_two", "name": "One-Two", "band": "close", "kind": "strike", "cost": 23, "power": 12.0, "knock": 1.2, "windup": 0.30, "look": "horn"},
		{"id": "hop_hook", "name": "Hop Hook", "band": "mid", "kind": "leap", "cost": 24, "power": 11.0, "knock": 1.0, "windup": 0.35, "look": "horn"},
		{"id": "uppercut", "name": "Uppercut", "band": "close", "kind": "strike", "cost": 54, "power": 39.0, "knock": 2.6, "windup": 0.60, "look": "horn", "ailment": "stunned"},
	],
	# Slow to arrive, and then it falls on you.
	"Blossom Tree": [
		{"id": "branch_swipe", "name": "Branch Swipe", "band": "close", "kind": "strike", "cost": 16, "power": 9.5, "knock": 1.6, "windup": 0.32, "look": "horn"},
		{"id": "root_tangle", "name": "Root Tangle", "band": "close", "kind": "strike", "cost": 24, "power": 11.0, "knock": 0.3, "windup": 0.40, "look": "roots", "ailment": "rooted"},
		{"id": "petal_gust", "name": "Petal Gust", "band": "mid", "kind": "shot", "cost": 21, "power": 10.0, "knock": 1.8, "windup": 0.42, "look": "petals"},
		{"id": "timber", "name": "Timber", "band": "mid", "kind": "leap", "cost": 55, "power": 38.0, "knock": 2.6, "windup": 0.75, "look": "slam", "ailment": "stunned"},
	],
	# Keeps you at reading distance, and shuts on whoever comes too near.
	"Story Book": [
		{"id": "slam_shut", "name": "Slam Shut", "band": "close", "kind": "strike", "cost": 23, "power": 10.0, "knock": 3.2, "windup": 0.35, "look": "bite"},
		{"id": "paper_cut", "name": "Paper Cut", "band": "mid", "kind": "shot", "cost": 20, "power": 10.0, "knock": 0.4, "windup": 0.30, "look": "page"},
		{"id": "loose_page", "name": "Loose Page", "band": "far", "kind": "shot", "cost": 18, "power": 9.0, "knock": 0.5, "windup": 0.38, "look": "page"},
		{"id": "plot_twist", "name": "Plot Twist", "band": "far", "kind": "shot", "cost": 55, "power": 38.0, "knock": 2.6, "windup": 0.75, "look": "pages", "ailment": "rattled"},
	],
	# Tea at every distance, and steam for whoever leans over it.
	"Tea Pot": [
		{"id": "steam_hiss", "name": "Steam Hiss", "band": "close", "kind": "strike", "cost": 22, "power": 10.0, "knock": 3.0, "windup": 0.35, "look": "roar"},
		{"id": "hot_splash", "name": "Hot Splash", "band": "mid", "kind": "shot", "cost": 21, "power": 10.0, "knock": 0.6, "windup": 0.35, "look": "tea", "ailment": "burning"},
		{"id": "long_pour", "name": "Long Pour", "band": "far", "kind": "shot", "cost": 19, "power": 9.0, "knock": 0.5, "windup": 0.40, "look": "tea"},
		{"id": "boil_over", "name": "Boil Over", "band": "mid", "kind": "shot", "cost": 55, "power": 37.0, "knock": 2.4, "windup": 0.75, "look": "boil", "ailment": "burning"},
	],
	# A mouth with a lock on it, and plenty to throw.
	"Treasure Chest": [
		{"id": "lid_snap", "name": "Lid Snap", "band": "close", "kind": "strike", "cost": 16, "power": 9.5, "knock": 0.6, "windup": 0.30, "look": "bite"},
		{"id": "chest_hop", "name": "Chest Hop", "band": "mid", "kind": "leap", "cost": 25, "power": 11.0, "knock": 1.8, "windup": 0.45, "look": "slam"},
		{"id": "coin_toss", "name": "Coin Toss", "band": "far", "kind": "shot", "cost": 18, "power": 8.5, "knock": 0.4, "windup": 0.40, "look": "coin"},
		{"id": "jackpot", "name": "Jackpot", "band": "mid", "kind": "shot", "cost": 55, "power": 38.0, "knock": 2.8, "windup": 0.75, "look": "coins", "ailment": "stunned"},
	],
	# Everything in its own time.
	"Grandfather Clock": [
		{"id": "pendulum_swing", "name": "Pendulum Swing", "band": "close", "kind": "strike", "cost": 18, "power": 10.0, "knock": 2.0, "windup": 0.32, "look": "spin"},
		{"id": "tick_tock", "name": "Tick Tock", "band": "mid", "kind": "shot", "cost": 20, "power": 9.5, "knock": 0.5, "windup": 0.40, "look": "chime", "ailment": "slowed"},
		{"id": "spring_forward", "name": "Spring Forward", "band": "mid", "kind": "rush", "cost": 25, "power": 11.0, "knock": 1.2, "windup": 0.45, "look": "horn"},
		{"id": "strike_twelve", "name": "Strike Twelve", "band": "close", "kind": "strike", "cost": 55, "power": 40.0, "knock": 3.0, "windup": 0.75, "look": "roar", "ailment": "stunned"},
	],
	# Lights it, throws it, runs. The best of it goes off far away.
	"Fuse Ferret": [
		{"id": "match_jab", "name": "Match Jab", "band": "close", "kind": "strike", "cost": 14, "power": 8.5, "knock": 0.6, "windup": 0.22, "look": "horn"},
		{"id": "firecracker", "name": "Firecracker", "band": "mid", "kind": "shot", "cost": 23, "power": 11.0, "knock": 1.6, "windup": 0.35, "look": "cracker", "ailment": "rattled"},
		{"id": "bottle_rocket", "name": "Bottle Rocket", "band": "far", "kind": "shot", "cost": 18, "power": 9.0, "knock": 0.8, "windup": 0.38, "look": "rocket"},
		{"id": "big_finish", "name": "Big Finish", "band": "far", "kind": "shot", "cost": 55, "power": 38.0, "knock": 3.0, "windup": 0.75, "look": "rockets", "ailment": "burning"},
	],
	# Glides in, opens its hood, and strikes. Nothing from afar.
	"Reef Hood": [
		{"id": "fang_strike", "name": "Fang Strike", "band": "close", "kind": "strike", "cost": 17, "power": 10.0, "knock": 0.5, "windup": 0.24, "look": "bite", "ailment": "slowed"},
		{"id": "hood_flare", "name": "Hood Flare", "band": "close", "kind": "strike", "cost": 23, "power": 10.5, "knock": 3.0, "windup": 0.38, "look": "roar", "ailment": "rattled"},
		{"id": "reef_lash", "name": "Reef Lash", "band": "mid", "kind": "rush", "cost": 24, "power": 11.0, "knock": 1.2, "windup": 0.38, "look": "spin"},
		{"id": "riptide", "name": "Riptide", "band": "mid", "kind": "leap", "cost": 55, "power": 38.0, "knock": 2.4, "windup": 0.65, "look": "bite", "ailment": "rooted"},
	],
	# Would rather not get up. Helpless once you lean into the tub.
	"Tub Noodle": [
		{"id": "tub_bump", "name": "Tub Bump", "band": "mid", "kind": "rush", "cost": 26, "power": 9.5, "knock": 2.4, "windup": 0.45, "look": "slam"},
		{"id": "soap_slick", "name": "Soap Slick", "band": "mid", "kind": "shot", "cost": 20, "power": 9.5, "knock": 0.6, "windup": 0.40, "look": "bubbles", "ailment": "slowed"},
		{"id": "bubble_stream", "name": "Bubble Stream", "band": "far", "kind": "shot", "cost": 18, "power": 9.0, "knock": 0.6, "windup": 0.40, "look": "bubbles"},
		{"id": "bath_time", "name": "Bath Time", "band": "mid", "kind": "shot", "cost": 55, "power": 38.0, "knock": 3.0, "windup": 0.75, "look": "suds", "ailment": "rattled"},
	],
	"Moss": [
		{"id": "tusk_hook", "name": "Tusk Hook", "band": "close", "kind": "strike", "cost": 16, "power": 9.5, "knock": 1.0, "windup": 0.35, "look": "horn"},
		{"id": "moss_roll", "name": "Moss Roll", "band": "mid", "kind": "rush", "cost": 24, "power": 9.5, "knock": 0.8, "windup": 0.45, "look": "spin", "ailment": "rooted"},
		{"id": "shoulder_charge", "name": "Shoulder Charge", "band": "mid", "kind": "rush", "cost": 30, "power": 15.0, "knock": 2.0, "windup": 0.55, "look": "horn"},
		{"id": "earth_stomp", "name": "Earth Stomp", "band": "close", "kind": "strike", "cost": 55, "power": 38.0, "knock": 3.0, "windup": 0.80, "look": "slam", "ailment": "stunned"},
	],
	"Grit": [
		{"id": "shoulder_charge", "name": "Shoulder Charge", "band": "mid", "kind": "rush", "cost": 30, "power": 15.0, "knock": 2.4, "windup": 0.55, "look": "horn"},
		{"id": "pebble_spray", "name": "Pebble Spray", "band": "far", "kind": "shot", "cost": 18, "power": 8.0, "knock": 0.4, "windup": 0.40, "look": "rock"},
		{"id": "hurl_boulder", "name": "Hurl Boulder", "band": "far", "kind": "shot", "cost": 28, "power": 13.0, "knock": 1.4, "windup": 0.60, "look": "rock"},
		{"id": "landslide", "name": "Landslide", "band": "far", "kind": "shot", "cost": 55, "power": 37.0, "knock": 3.0, "windup": 0.85, "look": "rock", "ailment": "slowed"},
	],
	# Dangerous anywhere, as the last of the Cup beasts should be.
	"Craglord": [
		{"id": "thunder_roar", "name": "Thunder Roar", "band": "close", "kind": "strike", "cost": 26, "power": 11.0, "knock": 2.6, "windup": 0.50, "look": "roar", "ailment": "rattled"},
		{"id": "shoulder_charge", "name": "Shoulder Charge", "band": "mid", "kind": "rush", "cost": 28, "power": 16.0, "knock": 2.0, "windup": 0.50, "look": "horn"},
		{"id": "hurl_boulder", "name": "Hurl Boulder", "band": "far", "kind": "shot", "cost": 24, "power": 12.0, "knock": 1.2, "windup": 0.55, "look": "rock"},
		{"id": "earth_stomp", "name": "Earth Stomp", "band": "close", "kind": "strike", "cost": 55, "power": 40.0, "knock": 3.0, "windup": 0.75, "look": "slam", "ailment": "stunned"},
	],
	# Any creature without moves of its own yet.
	"": [
		{"id": "tusk_hook", "name": "Tusk Hook", "band": "close", "kind": "strike", "cost": 16, "power": 9.5, "knock": 1.0, "windup": 0.35, "look": "horn"},
		{"id": "shoulder_charge", "name": "Shoulder Charge", "band": "mid", "kind": "rush", "cost": 30, "power": 15.0, "knock": 2.0, "windup": 0.55, "look": "horn"},
		{"id": "hurl_boulder", "name": "Hurl Boulder", "band": "far", "kind": "shot", "cost": 24, "power": 8.5, "knock": 0.8, "windup": 0.60, "look": "rock"},
		{"id": "earth_stomp", "name": "Earth Stomp", "band": "close", "kind": "strike", "cost": 55, "power": 38.0, "knock": 3.0, "windup": 0.80, "look": "slam", "ailment": "stunned"},
	],
}

## The move that goes with each part, by the body it comes from. Whoever gets the
## part by combining learns it instead of one of its small ones: see `swap`.
## About as strong as those, so that it changes how a creature fights, not how well.
const PART_MOVES := {
	"bramble": {"id": "thorn_burst", "name": "Thorn Burst", "band": "close", "kind": "strike", "cost": 20, "power": 9.5, "knock": 1.6, "windup": 0.35, "look": "thorns", "ailment": "rooted"},
	"cinder": {"id": "bonfire_spark", "name": "Bonfire Spark", "band": "far", "kind": "shot", "cost": 18, "power": 8.5, "knock": 0.4, "windup": 0.40, "look": "ember", "ailment": "burning"},
	"tidecoil": {"id": "pearl_splash", "name": "Pearl Splash", "band": "mid", "kind": "shot", "cost": 21, "power": 9.5, "knock": 1.6, "windup": 0.40, "look": "water", "ailment": "slowed"},
	"juggler_octopus": {"id": "spare_ball", "name": "Spare Ball", "band": "far", "kind": "shot", "cost": 18, "power": 9.0, "knock": 0.6, "windup": 0.35, "look": "ball"},
	"cottage_crab": {"id": "hearth_smoke", "name": "Hearth Smoke", "band": "far", "kind": "shot", "cost": 20, "power": 9.0, "knock": 0.6, "windup": 0.45, "look": "smoke"},
	"grumble_cloud": {"id": "cloud_spark", "name": "Cloud Spark", "band": "mid", "kind": "shot", "cost": 23, "power": 11.0, "knock": 0.8, "windup": 0.35, "look": "bolt"},
	"fuse_ferret": {"id": "pocket_rocket", "name": "Pocket Rocket", "band": "far", "kind": "shot", "cost": 18, "power": 9.0, "knock": 0.8, "windup": 0.38, "look": "rocket"},
	"reef_hood": {"id": "coral_jab", "name": "Coral Jab", "band": "close", "kind": "strike", "cost": 16, "power": 9.5, "knock": 1.0, "windup": 0.28, "look": "horn"},
	"tub_noodle": {"id": "soap_bubbles", "name": "Soap Bubbles", "band": "mid", "kind": "shot", "cost": 20, "power": 9.5, "knock": 0.6, "windup": 0.40, "look": "bubbles", "ailment": "slowed"},
	# From the basic ones: nothing to carry, just a knack.
	"dough_pup": {"id": "friendly_shove", "name": "Friendly Shove", "band": "mid", "kind": "rush", "cost": 24, "power": 10.0, "knock": 2.0, "windup": 0.4, "look": "horn"},
	"little_raptor": {"id": "quick_bite", "name": "Quick Bite", "band": "close", "kind": "strike", "cost": 15, "power": 9.0, "knock": 0.5, "windup": 0.2, "look": "bite"},
	"barn_chick": {"id": "bold_hop", "name": "Bold Hop", "band": "mid", "kind": "leap", "cost": 23, "power": 10.0, "knock": 1.2, "windup": 0.35, "look": "horn"},
	"pond_frog": {"id": "puddle_spit", "name": "Puddle Spit", "band": "far", "kind": "shot", "cost": 19, "power": 9.0, "knock": 0.8, "windup": 0.4, "look": "water", "ailment": "slowed"},
	"boxing_hare": {"id": "left_hook", "name": "Left Hook", "band": "close", "kind": "strike", "cost": 16, "power": 9.5, "knock": 1.0, "windup": 0.22, "look": "horn"},
	"blossom_tree": {"id": "petal_puff", "name": "Petal Puff", "band": "mid", "kind": "shot", "cost": 20, "power": 9.5, "knock": 1.2, "windup": 0.40, "look": "petals"},
	"story_book": {"id": "paper_dart", "name": "Paper Dart", "band": "far", "kind": "shot", "cost": 18, "power": 9.0, "knock": 0.5, "windup": 0.36, "look": "page"},
	"tea_pot": {"id": "tea_spray", "name": "Tea Spray", "band": "mid", "kind": "shot", "cost": 20, "power": 9.5, "knock": 0.5, "windup": 0.38, "look": "tea", "ailment": "burning"},
	"treasure_chest": {"id": "spare_change", "name": "Spare Change", "band": "far", "kind": "shot", "cost": 18, "power": 9.0, "knock": 0.4, "windup": 0.38, "look": "coin"},
	"grandfather_clock": {"id": "quarter_chime", "name": "Quarter Chime", "band": "mid", "kind": "shot", "cost": 20, "power": 9.5, "knock": 0.8, "windup": 0.40, "look": "chime", "ailment": "slowed"},
}

## Where each kind of creature likes to fight.
const FAVOURITE_BAND := {"Cragback": "close", "Embercrest": "mid", "Streamwyrm": "far", "Juggler Octopus": "mid", "Cottage Crab": "close", "Grumble Cloud": "mid", "Dough Pup": "close", "Little Raptor": "close", "Barn Chick": "close", "Pond Frog": "mid", "Boxing Hare": "close", "Blossom Tree": "close", "Story Book": "far", "Tea Pot": "mid", "Treasure Chest": "close", "Grandfather Clock": "close", "Fuse Ferret": "far", "Reef Hood": "close", "Tub Noodle": "mid", "Moss": "close", "Grit": "far", "Craglord": "close", "": "close"}


static func set_name(monster: MonsterData) -> String:
	for key in [monster.species, monster.display_name]:
		if SETS.has(key):
			return key
	return ""


static func moves_of(monster: MonsterData) -> Array:
	var own: Array = SETS[set_name(monster)]
	var change := swap(monster)
	return own if change.is_empty() else own.map(func(m: Dictionary) -> Dictionary: return change["new"] if m == change["old"] else m)


## The move it learned by combining and the one it gave up for it, {"new", "old"},
## or {}. It gives up the weakest small move of the same distance; if it has none
## there, of the distance where it has the most. Never its signature move.
static func swap(monster: MonsterData) -> Dictionary:
	var learned := {}
	for body in PART_MOVES:
		if PART_MOVES[body]["id"] == monster.learned_move:
			learned = PART_MOVES[body]
	if learned.is_empty():
		return {}
	var own: Array = SETS[set_name(monster)]
	var small := own.slice(0, own.size() - 1)
	var most: Array = []
	for band in [learned["band"]] + BANDS:
		var there := small.filter(func(m: Dictionary) -> bool: return m["band"] == band)
		if there.size() > most.size():
			most = there
		if band == learned["band"] and not there.is_empty():
			break
	var old: Dictionary = most[0]
	for m in most:
		if m["power"] < old["power"]:
			old = m
	return {"new": learned, "old": old}


static func favourite_band(monster: MonsterData) -> String:
	return FAVOURITE_BAND[set_name(monster)]


static func band_of(gap: float) -> String:
	if gap < CLOSE_END:
		return "close"
	return "mid" if gap < MID_END else "far"
