extends SceneTree
## The fight rules, without graphics: what distance and energy allow, how orders
## are taken, and whether good positioning really wins fights.
## godot --headless --path . -s tests/run_battle_tests.gd -- [rules|<species>]
## Without a part it runs everything. The parts are independent.

const FIGHTS := 120
const RIVALS := ["Moss", "Grit", "Craglord"]
var _passed := 0
var _failed := 0
var _species: Array = ["Cragback", "Embercrest", "Streamwyrm", "Juggler Octopus", "Cottage Crab", "Grumble Cloud", "Dough Pup", "Little Raptor", "Barn Chick", "Pond Frog", "Boxing Hare", "Blossom Tree", "Story Book", "Tea Pot", "Treasure Chest", "Grandfather Clock", "Fuse Ferret", "Reef Hood", "Tub Noodle"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var part := str(args[0]) if args.size() > 0 else ""
	if part in _species:
		_species = [part]
	if part in ["", "rules"]:
		_test_gates()
		_test_orders()
		_test_ailments()
		_test_swaps()
	if part != "rules":
		_test_whole_fights()
		_test_positioning_matters()
		_test_learned_moves()
	print("BATTLE_TESTS_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _expect(ok: bool, what: String) -> void:
	_passed += 1 if ok else 0
	_failed += 0 if ok else 1
	if not ok:
		printerr("FAIL: " + what)


func _monster(species: String, extra: Dictionary = {}) -> MonsterData:
	var c := {"id": species, "display_name": species, "species": species, "bond": 50}
	c.merge(extra, true)
	return MonsterData.create(c)


func _test_gates() -> void:
	var b := Battle.create(_monster("Cragback"), _monster("Cup Rival"), 1)
	var with_gaps := 0
	for species in BattleMoves.SETS:
		var bands := {}
		for m in BattleMoves.SETS[species]:
			bands[m["band"]] = true
		_expect(BattleMoves.SETS[species].size() == 4 and bands.size() >= 2, "%s has 4 moves" % species)
		_expect(bands.has(BattleMoves.FAVOURITE_BAND[species]), "%s can fight where it likes to be" % species)
		with_gaps += 1 if bands.size() < 3 else 0
	_expect(with_gaps >= 2 and with_gaps < BattleMoves.SETS.size(), "some creatures have a distance with no moves, some do not")
	# Left helpless, a creature goes where it can do something.
	for pair in [["Cragback", 5.0, "far"], ["Streamwyrm", 1.0, "close"], ["Juggler Octopus", 1.0, "close"], ["Grumble Cloud", 5.0, "far"], ["Little Raptor", 5.0, "far"], ["Pond Frog", 1.0, "close"], ["Boxing Hare", 5.0, "far"], ["Blossom Tree", 5.0, "far"], ["Grandfather Clock", 5.0, "far"], ["Reef Hood", 5.0, "far"], ["Tub Noodle", 1.0, "close"]]:
		var out := 0
		for i in range(60):
			var h := Battle.create(_monster(pair[0]), _monster("Cup Rival"), i)
			h.fighters[0].pos = Vector2(-pair[1], 0)
			h.fighters[1].pos = Vector2(pair[1], 0)
			_expect(h.fighters[0].moves_at(pair[2]) == 0 and h.band() == pair[2], "%s has no %s moves" % [pair[0], pair[2]])
			h.fighters[1].enter("winded", 9.0)
			h.step(3.0)
			out += 1 if h.band() != pair[2] else 0
		print("  %s leaves %s range by itself within 3 s: %d%%" % [pair[0], pair[2], out * 100 / 60])
		_expect(out >= 48, "%s does not linger where it is helpless" % pair[0])
	var jab: Dictionary = b.fighters[0].moves[0]
	var crush := b.fighters[0].signature()
	b.fighters[0].energy = 100.0
	b.fighters[0].pos = Vector2(-1.2, 0)
	b.fighters[1].pos = Vector2(1.2, 0)
	_expect(b.can_use(0, jab) and b.can_use(0, crush), "close moves work up close")
	b.fighters[0].energy = 20.0
	_expect(b.can_use(0, jab) and not b.can_use(0, crush), "a big move needs its energy")
	b.fighters[0].energy = 100.0
	b.fighters[0].pos = Vector2(-4, 0)
	b.fighters[1].pos = Vector2(4, 0)
	_expect(b.usable_moves(0).is_empty(), "from afar Bramble can do nothing")
	b.fighters[0].state = "winded"
	_expect(b.usable_moves(0).is_empty(), "a winded creature can do nothing")


## Every body with every other's move: still four, and still itself.
func _test_swaps() -> void:
	for species in _species:
		var own: Array = BattleMoves.SETS[species]
		for body in BattleMoves.PART_MOVES:
			if body == SpeciesCatalog.SPECIES[species]["body"]:
				continue
			var m := _monster(species, {"learned_move": BattleMoves.PART_MOVES[body]["id"]})
			var moves := BattleMoves.moves_of(m)
			var kept := moves.filter(func(x: Dictionary) -> bool: return own.has(x))
			var bands := moves.map(func(x: Dictionary) -> String: return x["band"])
			_expect(moves.size() == 4 and kept.size() == 3 and moves.has(BattleMoves.PART_MOVES[body]), "%s learns the move of %s for one of its own" % [species, body])
			_expect(moves[3] == own[3] and bands.has(BattleMoves.favourite_band(m)), "%s keeps its signature, and a move where it likes to be" % species)
			_expect(own.all(func(x: Dictionary) -> bool: return bands.has(x["band"])), "%s with the move of %s loses no distance" % [species, body])
	for move in BattleMoves.PART_MOVES.values():
		_expect(not move.has("ailment") or BattleAilments.ALL.has(move["ailment"]), "%s names a real ailment" % move["id"])
	_expect(BattleMoves.PART_MOVES.keys() == SpeciesCatalog.PARTS.keys(), "every part has its move")
	_expect(BattleMoves.moves_of(_monster("Cragback", {"learned_move": "no such move"})) == BattleMoves.SETS["Cragback"], "a move nobody knows any more changes nothing")


## The learned moves are used, and make no creature hopeless or unbeatable.
func _test_learned_moves() -> void:
	for species in _species:
		var words := []
		for body in [""] + BattleMoves.PART_MOVES.keys():
			if body == SpeciesCatalog.SPECIES[species]["body"]:
				continue
			var id: String = "" if body == "" else BattleMoves.PART_MOVES[body]["id"]
			var won := 0
			var used := 0
			for i in range(FIGHTS):
				var b := Battle.create(_monster(species, {"learned_move": id}), _monster("Cup Rival", {"display_name": RIVALS[i % 3], "might": 9, "agility": 8, "wits": 8}), i * 13 + 5)
				while not b.over:
					b.step(1.0 / 30.0)
					for e in b.take_events():
						used += 1 if e["type"] == "windup" and e["move"]["id"] == id else 0
				won += 1 if b.winner == 0 else 0
			words.append("%s %d%% (used %.1f)" % [id if id != "" else "plain", won * 100 / FIGHTS, used / float(FIGHTS)])
			_expect(won * 100 / FIGHTS in range(20, 81), "%s with %s is neither hopeless nor unbeatable: %d%%" % [species, id, won * 100 / FIGHTS])
			# A creature that keeps away from that distance by nature needs it seldom.
			_expect(id == "" or used > FIGHTS / 10, "%s uses %s" % [species, id])
		print("  %s with a learned move wins: %s" % [species, ", ".join(words)])


func _test_orders() -> void:
	var dull := Battle.create(_monster("Cragback", {"wits": BattleMoves.MOVE_ORDER_WITS - 1}), _monster("Cup Rival"), 2)
	var sharp := Battle.create(_monster("Cragback", {"wits": BattleMoves.MOVE_ORDER_WITS}), _monster("Cup Rival"), 2)
	for b in [dull, sharp]:
		b.fighters[0].energy = 100.0
	_expect(not dull.can_order("bull_rush") and dull.can_order("attack"), "a dull creature picks its own move")
	_expect(sharp.can_order("bull_rush"), "a sharp creature can be told which move")
	_expect(not sharp.can_order("knuckle_jab"), "a named move still needs the right distance")
	_expect(bool(sharp.give_order("closer")["ok"]) and not bool(sharp.give_order("space")["ok"]), "you need a moment before shouting again")
	# The gap really changes when told, against a rival with a mind of its own.
	var nearer := 0.0
	var further := 0.0
	for i in range(60):
		for id in ["closer", "space"]:
			var b := Battle.create(_monster("Cragback" if id == "closer" else "Streamwyrm", {"wits": 60, "bond": 100}), _monster("Cup Rival"), i)
			b.give_order(id)
			b.step(2.5)
			if id == "closer":
				nearer += b.gap() / 60.0
			else:
				further += b.gap() / 60.0
	print("  average gap 2.5 s after the order: closer %.1f m, space %.1f m (from 6.8)" % [nearer, further])
	_expect(nearer < BattleMoves.CLOSE_END + 0.6 and further > BattleMoves.MID_END, "get closer and take space change the distance")
	var kept := [0, 0]
	for who in range(2):
		for i in range(300):
			var b := Battle.create(_monster("Cragback", [{"wits": 3, "bond": 5}, {"wits": 30, "bond": 95}][who]), _monster("Cup Rival"), i)
			var r := b.give_order("closer")
			kept[who] += 1 if r["understood"] and r["obeyed"] else 0
	print("  orders followed: dull and distant %d%%, sharp and devoted %d%%" % [kept[0] / 3, kept[1] / 3])
	_expect(kept[0] < 180 and kept[1] > 270, "wits and bond decide whether orders are followed")


func _test_ailments() -> void:
	# One of each, on a creature with nothing against it.
	for id in BattleAilments.ALL:
		var b := _pair("Cup Rival")
		var f := b.fighters[0]
		_expect(b.afflict(0, id) and f.ailment == id, "%s takes hold" % id)
		_expect(not b.afflict(0, "slowed") and f.ailment == id, "only one ailment at a time")
		var health := f.health
		var energy := f.energy
		var at := f.pos
		b.fighters[1].enter("winded", 99.0)
		b.step(0.9)
		match id:
			"rooted":
				_expect(f.pos.distance_to(at) < 0.2, "a rooted creature stays put")
				f.energy = 100.0
				f.state = "free"
				_expect(b.usable_moves(0).all(func(m: Dictionary) -> bool: return not m["kind"] in ["rush", "leap"]), "a rooted creature cannot charge")
			"stunned":
				_expect(f.state == "stunned" and not b.can_order("closer"), "a stunned creature can do nothing")
			"burning":
				_expect(f.health < health, "burning costs health")
				f.health = 0.5
				b.step(0.5)
				_expect(not b.over, "burning never lands the last blow")
				f.health = f.max_health
		b.fighters[1].enter("winded", 99.0)
		var waited := 0.0
		while f.ailment != "" and waited < 10.0:
			b.step(0.1)
			waited += 0.1
		_expect(f.ailment == "" and not b.afflict(0, id), "%s ends, and leaves a rest before the next" % id)
		b.step(BattleAilments.REST_SECONDS + 0.1)
		_expect(b.afflict(0, id), "%s can come again after the rest" % id)
	# Slowed really is slower, rattled really is harder to order about.
	var far := {"": 0.0, "slowed": 0.0}
	var heard := {"": 0, "rattled": 0}
	for i in range(200):
		for id in far:
			var b := _pair("Cup Rival", i)
			b.afflict(0, id) if id != "" else false
			b.fighters[0].order = "space"
			b.fighters[0].order_left = 4.0
			b.fighters[1].enter("winded", 99.0)
			b.step(1.5)
			far[id] += b.gap() / 200.0
		for id in heard:
			var b := _pair("Cup Rival", i)
			b.afflict(0, id) if id != "" else false
			heard[id] += 1 if b.give_order("closer")["understood"] else 0
	print("  after 1.5 s of taking space: %.1f m, slowed %.1f m" % [far[""], far["slowed"]])
	print("  orders understood: %d%%, rattled %d%%" % [heard[""] / 2, heard["rattled"] / 2])
	_expect(far["slowed"] < far[""] - 0.6 and heard["rattled"] < heard[""] - 50, "slowed and rattled do what they say")
	# Nature and traits.
	for pair in [["Cragback", "stunned"], ["Embercrest", "burning"], ["Streamwyrm", "rattled"], ["Juggler Octopus", "slowed"], ["Grumble Cloud", "rooted"], ["Barn Chick", "rattled"], ["Pond Frog", "burning"], ["Blossom Tree", "rooted"], ["Tea Pot", "burning"], ["Grandfather Clock", "slowed"], ["Tub Noodle", "stunned"]]:
		_expect(not _pair(pair[0]).afflict(0, pair[1]), "%s cannot be %s" % pair)
	var plain := BattleAilments.seconds_for(_monster("Cup Rival"), "slowed")
	_expect(BattleAilments.seconds_for(_monster("Embercrest", {"will": 8}), "slowed") < plain * 0.6, "Quickfoot shakes off slowing")
	_expect(BattleAilments.seconds_for(_monster("Cup Rival", {"will_stat": 60}), "slowed") < plain * 0.7, "Will shortens ailments")
	_expect(BattleAilments.seconds_for(_monster("Cup Rival", {"traits": ["Steady"]}), "burning") < BattleAilments.seconds_for(_monster("Cup Rival"), "burning"), "an earned trait helps too")
	for key in BattleMoves.SETS:
		for m in BattleMoves.SETS[key]:
			_expect(not m.has("ailment") or BattleAilments.ALL.has(m["ailment"]), "%s names a real ailment" % m["id"])


func _pair(species: String, seed_value: int = 4) -> Battle:
	var b := Battle.create(_monster(species), _monster("Cup Rival"), seed_value)
	b.fighters[0].pos = Vector2(-2.5, 0)
	b.fighters[1].pos = Vector2(2.5, 0)
	return b


func _test_whole_fights() -> void:
	var twice: Array = []
	for i in range(2):
		twice.append(_fight("Embercrest", {}, {}, 77, ""))
	_expect(twice[0] == twice[1], "the same seed gives the same fight")
	var long := 0.0
	var bands := {"close": 0, "mid": 0, "far": 0}
	var used := {}
	var broken := 0
	var ailing := [{}, {}]
	var with_many := 0
	var total := 0
	for species in _species:
		var won := 0
		var by_rival := [0, 0, 0]
		var timed := 0
		for i in range(FIGHTS):
			var b := Battle.create(_monster(species), _monster("Cup Rival", {"display_name": RIVALS[i % 3], "might": 9, "agility": 8, "wits": 8}), i * 13 + 5)
			var count := 0
			while not b.over:
				b.step(1.0 / 30.0)
				bands[b.band()] += 1
				for f in b.fighters:
					if f.energy < 0.0 or f.energy > 100.0 or f.pos.length() > Battle.RING + 0.01 or is_nan(f.pos.x):
						broken += 1
				for e in b.take_events():
					if e["type"] == "ailment":
						count += 1
						ailing[e["who"]][e["id"]] = int(ailing[e["who"]].get(e["id"], 0)) + 1
					if e["type"] == "windup":
						used[e["move"]["id"]] = int(used.get(e["move"]["id"], 0)) + 1
					if e["type"] == "end" and e["how"] == "time":
						timed += 1
			long += b.time
			with_many += 1 if count > 3 else 0
			total += 1
			won += 1 if b.winner == 0 else 0
			by_rival[i % 3] += 1 if b.winner == 0 else 0
		print("  %s by instinct against an even rival: wins %d%%, out of time %d%%" % [species, won * 100 / FIGHTS, timed * 100 / FIGHTS])
		print("    of which Moss %d%%, Grit %d%%, Craglord %d%%" % by_rival.map(func(n: int) -> int: return n * 300 / FIGHTS))
		_expect(won * 100 / FIGHTS in range(25, 76), "%s is neither hopeless nor unbeatable" % species)
		for r in range(3):
			_expect(by_rival[r] * 300 / FIGHTS in range(18, 90), "%s has a fair chance against %s without orders" % [species, RIVALS[r]])
	var ticks := float(bands["close"] + bands["mid"] + bands["far"])
	print("  average fight %.0f s; time spent close %.0f%%, mid %.0f%%, far %.0f%%" % [long / total, bands["close"] / ticks * 100, bands["mid"] / ticks * 100, bands["far"] / ticks * 100])
	print("  moves used per fight: ", used.keys().map(func(k: String) -> String: return "%s %.1f" % [k, float(used[k]) / FIGHTS]))
	var per := [0.0, 0.0]
	for who in range(2):
		for id in ailing[who]:
			per[who] += float(ailing[who][id]) / total
	print("  ailments per fight: %.1f on yours %s, %.1f on the rival %s; over 3 in %d%% of fights" % [per[0], ailing[0], per[1], ailing[1], with_many * 100 / total])
	_expect(per[0] < 1.0 and per[0] + per[1] < 2.0 and per[0] + per[1] > 0.4, "ailments happen, but seldom")
	_expect(broken == 0, "energy and positions stay within bounds")
	_expect(long / total > 35.0 and long / total < 72.0, "fights last about a minute")
	for species in _species:
		for m in BattleMoves.SETS[species]:
			if _species.size() == 1 and bands[m["band"]] / ticks < 0.12:
				_expect(false, "%s spends time at %s range, where it has moves" % [species, m["band"]])
	_expect(used.size() == 8 + 4 * _species.size(), "every move gets used")


## Coaches a creature to the right distance, to the wrong one, and not at all.
func _test_positioning_matters() -> void:
	for species in _species:
		var wins := {"right": 0, "": 0, "wrong": 0}
		var by_rival := [0, 0, 0]
		for plan in wins:
			for i in range(FIGHTS):
				var won: bool = _fight(species, {"wits": 12, "bond": 80}, {"display_name": RIVALS[i % 3], "might": 11, "agility": 9, "wits": 9}, i * 7 + 3, plan)[0] == 0
				wins[plan] += 1 if won else 0
				by_rival[i % 3] += 1 if won and plan == "right" else 0
		print("  %s: wins %d%% well coached, %d%% alone, %d%% badly coached" % [species, wins["right"] * 100 / FIGHTS, wins[""] * 100 / FIGHTS, wins["wrong"] * 100 / FIGHTS])
		print("    well coached: Moss %d%%, Grit %d%%, Craglord %d%%" % by_rival.map(func(n: int) -> int: return n * 300 / FIGHTS))
		_expect(wins["right"] > wins[""] + FIGHTS / 12 and wins["right"] > wins["wrong"] + FIGHTS / 6, "good positioning wins more with %s" % species)


func _fight(species: String, mine: Dictionary, other: Dictionary, seed_value: int, plan: String) -> Array:
	var b := Battle.create(_monster(species, mine), _monster("Cup Rival", other), seed_value)
	var big := b.fighters[0].signature()
	while not b.over:
		b.step(1.0 / 30.0)
		if plan == "" or b.voice > 0.0:
			continue
		if plan == "right":
			# Save up out of trouble, get to the right distance, then strike.
			if b.can_use(0, big):
				b.give_order("attack")
			elif b.fighters[0].energy >= float(big["cost"]):
				if big["band"] == "far" or (big["band"] == "mid" and b.band() == "close"):
					b.give_order("space")
				else:
					b.give_order("closer")
			elif b.fighters[0].moves_at(b.band()) == 0 and b.fighters[1].moves_at(b.band()) > 0:
				# Never stand where only the other one can strike.
				b.give_order("closer" if b.band() == "far" else "space")
			elif b.band() == "close" and b.fighters[1].energy > 50.0:
				b.give_order("space")
			elif b.fighters[0].order == "":
				b.give_order("save")
		else:
			b.give_order("closer" if BattleMoves.favourite_band(b.fighters[0].data) == "far" else "space")
	return [b.winner, snappedf(b.time, 0.01), snappedf(b.fighters[0].health, 0.01)]
