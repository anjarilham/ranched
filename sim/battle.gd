class_name Battle
extends RefCounted
## A fight, moment by moment. Both creatures roam the ring by themselves. The
## gap between them decides which moves are possible, and energy decides when.
## Fighter 0 is the player's and can be given orders; fighter 1 is the rival.

const RING := 8.3
const BODY := 1.9
const SHOT_SPEED := 13.0
const ORDERS: Array[String] = ["closer", "space", "attack", "save"]

var fighters: Array[BattleFighter] = []
var shots: Array[Dictionary] = []
var time := 0.0
var over := false
var winner := -1
## Seconds until the player can shout again.
var voice := 0.0
var orders_given := 0
var orders_followed := 0

var _events: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _shot_count := 0


static func create(mine: MonsterData, rival: MonsterData, seed_value: int) -> Battle:
	var b := Battle.new()
	b._rng.seed = seed_value
	b.fighters = [BattleFighter.create(mine, Vector2(-3.4, 0)), BattleFighter.create(rival, Vector2(3.4, 0))]
	return b


func gap() -> float:
	return fighters[0].pos.distance_to(fighters[1].pos)


func band() -> String:
	return BattleMoves.band_of(gap())


## What has happened since the last call, oldest first.
func take_events() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out


func step(delta: float) -> void:
	while delta > 0.0 and not over:
		var dt := minf(delta, 1.0 / 30.0)
		delta -= dt
		_tick(dt)


func _tick(dt: float) -> void:
	time += dt
	voice = maxf(0.0, voice - dt)
	for i in range(2):
		_suffer(i, dt)
		_update(i, dt)
	_keep_apart()
	for s in shots.duplicate():
		s["age"] += dt
		if s["age"] >= s["time"] and not over:
			shots.erase(s)
			_resolve(s["who"], s["move"], fighters[1 - int(s["who"])].pos.distance_to(s["to"]) < (2.6 if s["move"]["look"] == "wave" else 1.7))
	if not over and time >= BattleMoves.TIME_LIMIT:
		_end(0 if fighters[0].health_share() >= fighters[1].health_share() else 1, "time")


# ---------------------------------------------------------------- orders

## Whether fighter i could start this move right now: right distance, enough energy.
func can_use(i: int, move: Dictionary) -> bool:
	var f := fighters[i]
	if f.ailment == "rooted" and move["kind"] in ["rush", "leap"]:
		return false
	return not over and f.state == "free" and band() == str(move["band"]) and f.energy >= float(move["cost"])


func usable_moves(i: int) -> Array:
	return fighters[i].moves.filter(func(m: Dictionary) -> bool: return can_use(i, m))


func knows_move_orders() -> bool:
	return fighters[0].data.wits >= BattleMoves.MOVE_ORDER_WITS


## Whether shouting this would mean anything just now. `id` is one of ORDERS or a move's id.
func can_order(id: String) -> bool:
	if over or voice > 0.0 or fighters[0].state != "free":
		return false
	if id == "attack":
		return not usable_moves(0).is_empty()
	if id in ORDERS:
		return true
	return knows_move_orders() and can_use(0, _move(id))


## Shouts an order. Wits decide whether it is understood, bond whether it is followed.
func give_order(id: String) -> Dictionary:
	if not can_order(id):
		return {"ok": false}
	voice = BattleMoves.VOICE_SECONDS
	orders_given += 1
	var f := fighters[0]
	var profile := f.data.order_obedience_profile()
	# Plain orders are easy to grasp. Naming a move takes a sharp creature.
	var plain := id in ORDERS
	var clarity := float(profile["clarity"]) + (0.30 if plain else 0.12)
	if f.ailment == "rattled":
		clarity = minf(clarity, 1.0) - BattleAilments.RATTLED_CLARITY
	var understood := _rng.randf() < clarity
	var obeyed := _rng.randf() < float(profile["loyalty"]) + 0.25
	var did := id
	if obeyed and not understood:
		did = _misheard(id)
	elif not obeyed:
		did = "stare" if understood else "sniff"
	if understood and obeyed:
		orders_followed += 1
	_events.append({"type": "order", "given": id, "did": did, "understood": understood, "obeyed": obeyed})
	_follow(did)
	return {"ok": true, "did": did, "understood": understood, "obeyed": obeyed}


func _misheard(id: String) -> String:
	var others: Array[String] = []
	for o in ORDERS:
		if o != id and (o != "attack" or not usable_moves(0).is_empty()):
			others.append(o)
	return others[_rng.randi() % others.size()]


func _follow(did: String) -> void:
	var f := fighters[0]
	f.order = ""
	match did:
		"closer", "space":
			f.order = did
			f.order_left = 4.5
		"save":
			f.order = did
			f.order_left = 7.0
		"attack":
			_begin(0, _best(usable_moves(0)))
		"stare":
			f.enter("stare", 0.9)
		"sniff":
			f.enter("sniff", 1.4)
		_:
			_begin(0, _move(did))


func _move(id: String) -> Dictionary:
	for m in fighters[0].moves:
		if m["id"] == id:
			return m
	return {}


func _best(options: Array) -> Dictionary:
	var best: Dictionary = options[0]
	for m in options:
		if float(m["power"]) > float(best["power"]):
			best = m
	return best


# ---------------------------------------------------------------- what a fighter does

func _update(i: int, dt: float) -> void:
	var f := fighters[i]
	f.clock += dt
	match f.state:
		"free":
			_roam(i, dt)
			_think(i, dt)
		"windup":
			f.vel = Vector2.ZERO
			if f.clock >= f.length:
				_launch(i)
		"strike":
			if f.move["kind"] in ["rush", "leap"]:
				f.pos = f.from.lerp(f.to, f.progress())
			if f.clock >= f.length:
				_strike_ends(i)
		"hurt", "dodge":
			var t := f.progress()
			f.pos = f.from.lerp(f.to, 1.0 - (1.0 - t) * (1.0 - t))
			if f.clock >= f.length:
				_settle(i)
		"down":
			pass
		_:
			_refill(f, dt, 1.4 if f.state == "winded" else 0.6)
			if f.clock >= f.length:
				if f.state != "stare" and f.state != "sniff":
					_break_away(f)
				f.enter("free", 0.0)


func _refill(f: BattleFighter, dt: float, pace: float) -> void:
	f.energy = clampf(f.energy + f.refill_rate() * pace * dt, 0.0, 100.0)


func _roam(i: int, dt: float) -> void:
	var f := fighters[i]
	var o := fighters[1 - i]
	var apart := f.pos.distance_to(o.pos)
	var ahead := (o.pos - f.pos) / maxf(apart, 0.01)
	f.mood_left -= dt
	if f.mood_left <= 0.0:
		_new_mood(f)
	var want := f.mood_gap
	var pace := f.mood_pace
	var turn := f.mood_turn
	var rushing := false
	if f.order != "":
		f.order_left -= dt
		match f.order:
			"closer":
				want = 2.5
				rushing = true
			"space":
				want = 8.6
				rushing = true
			"save":
				want = _safe_gap(o, apart)
				pace = 1.25
		var there: bool = (f.order == "closer" and apart < 3.0) or (f.order == "space" and apart > 8.0) or (f.order == "save" and f.energy >= float(f.signature()["cost"]))
		if there or f.order_left <= 0.0:
			# Having got there, it stays of the same mind for a while.
			f.mood_gap = want
			f.mood_left = 2.5
			f.patient = f.order == "space"
			f.order = ""
	elif f.moves_at(band()) == 0:
		# Helpless here, so it hurries to where it can do something.
		pace = maxf(pace, 1.35)
		if f.moves_at(BattleMoves.band_of(want)) == 0:
			f.mood_gap = _liked_gap(f)
			f.mood_left = 2.0
	elif _is_focused(f) and band() != BattleMoves.favourite_band(f.data):
		# A focused creature does not dawdle on the way to its own distance.
		pace = maxf(pace, BattleMoves.FOCUS_PACE)
	var pull := clampf((apart - want) / 1.4, -1.0, 1.0)
	if absf(apart - want) < 0.35:
		pull = 0.0
	if rushing:
		pace = 2.0
		turn *= 0.35
	var go := ahead * pull + ahead.orthogonal() * turn * 0.75
	# Along the fence rather than into it.
	var out := f.pos.normalized()
	var near := smoothstep(RING - 1.6, RING - 0.1, f.pos.length())
	var push := go.dot(out)
	if push > 0.0 and near > 0.0:
		var side := out.orthogonal()
		var way := signf(go.dot(side)) if absf(go.dot(side)) > 0.05 else signf(turn + 0.01)
		go += side * way * push * near * 0.5 - out * push * near
	if pull < 0.0:
		pace *= 0.85
	f.vel = f.vel.lerp(go.limit_length(1.0) * f.walk_speed() * pace, minf(1.0, dt * 5.0))
	f.pos = (f.pos + f.vel * dt).limit_length(RING)
	_refill(f, dt, 0.35 if rushing else (1.7 if f.order == "save" else 1.0))


## After an exchange a creature often wants room before the next one.
func _break_away(f: BattleFighter) -> void:
	if f.order == "" and _rng.randf() < (0.18 if BattleMoves.favourite_band(f.data) == "close" else 0.40):
		f.mood_gap = _rng.randf_range(5.5, 9.5 if f.moves_at("far") > 0 else 6.9)
		f.mood_left = _rng.randf_range(1.8, 3.2)
		f.mood_turn = _rng.randf_range(0.4, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
		f.mood_pace = _rng.randf_range(1.1, 1.5)
		f.patient = false


## Deep Focus: left to itself, it keeps to the distance it fights best at.
func _is_focused(f: BattleFighter) -> bool:
	return f.data.traits.has("Deep Focus") and f.ailment != "rattled"


## Creatures wander. Mostly near the distance they like, sometimes not.
func _new_mood(f: BattleFighter) -> void:
	f.mood_left = _rng.randf_range(1.4, 3.4)
	f.mood_turn = _rng.randf_range(0.35, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
	f.mood_pace = 0.25 if _rng.randf() < 0.14 else _rng.randf_range(0.65, 1.1)
	f.patient = _rng.randf() < 0.35 + minf(f.data.wits, 40) * 0.01
	var focus := 0.45 + minf(f.data.wits, 40) * 0.01
	if f.ailment == "rattled" or (_rng.randf() > focus and not _is_focused(f)):
		f.mood_gap = _rng.randf_range(2.4, 9.5)
		if f.ailment == "rattled" or f.moves_at(BattleMoves.band_of(f.mood_gap)) > 0:
			return
	f.mood_gap = _liked_gap(f)


## Where the other one can do least: a distance it has no moves for, if any.
func _safe_gap(other: BattleFighter, apart: float) -> float:
	if other.moves_at("far") == 0:
		return 8.6
	return 2.4 if other.moves_at("close") == 0 else clampf(apart, 5.0, 8.5)


func _liked_gap(f: BattleFighter) -> float:
	# With enough for the big one, it goes where that works.
	var goal := BattleMoves.favourite_band(f.data)
	if f.energy >= float(f.signature()["cost"]):
		goal = str(f.signature()["band"])
	match goal:
		"close":
			return _rng.randf_range(2.3, 3.4)
		"mid":
			return _rng.randf_range(4.2, 6.4)
	return _rng.randf_range(7.6, 9.5)


## By instinct: now and then it uses something it can reach and afford.
func _think(i: int, dt: float) -> void:
	var f := fighters[i]
	f.think_left -= dt
	if f.think_left > 0.0 or f.state != "free":
		return
	f.think_left = _rng.randf_range(0.25, 0.45)
	# On its way somewhere else, it seldom stops to strike.
	var settled := BattleMoves.band_of(f.mood_gap) == band()
	var chance := 0.36 if settled else 0.09
	if _is_focused(f) and band() != BattleMoves.favourite_band(f.data):
		chance *= BattleMoves.FOCUS_STRAY
	if f.order != "" or _rng.randf() > chance:
		return
	var options := usable_moves(i)
	if options.is_empty():
		return
	# A patient mood keeps its energy for the big one.
	var big := f.signature()
	if f.patient and not options.has(big):
		return
	# Sharp creatures pick well, dull ones pick anything.
	var pick: Dictionary = options[_rng.randi() % options.size()]
	if f.ailment != "rattled" and _rng.randf() < 0.25 + minf(f.data.wits, 40) * 0.018:
		pick = _best(options)
	_begin(i, pick)


# ---------------------------------------------------------------- moves

func _begin(i: int, move: Dictionary) -> void:
	var f := fighters[i]
	f.energy -= float(move["cost"])
	f.move = move
	f.order = ""
	f.enter("windup", float(move["windup"]))
	_events.append({"type": "windup", "who": i, "move": move})


func _launch(i: int) -> void:
	var f := fighters[i]
	var o := fighters[1 - i]
	var apart := f.pos.distance_to(o.pos)
	var way := (o.pos - f.pos) / maxf(apart, 0.01)
	f.from = f.pos
	f.to = f.pos
	match str(f.move["kind"]):
		"strike":
			f.enter("strike", 0.18)
		"rush":
			f.to = f.pos + way * maxf(0.0, apart - BODY)
			f.enter("strike", clampf(apart / 12.0, 0.22, 0.60))
		"leap":
			f.to = f.pos + way * maxf(0.0, apart - BODY)
			f.enter("strike", clampf(apart / 8.0, 0.40, 0.85))
		"shot":
			f.enter("strike", 0.25)
			_shot_count += 1
			shots.append({"id": _shot_count, "who": i, "move": f.move, "from": f.pos, "to": o.pos, "age": 0.0, "time": apart / SHOT_SPEED + 0.12})
	_events.append({"type": "launch", "who": i, "move": f.move})


func _strike_ends(i: int) -> void:
	var f := fighters[i]
	# Spent: the longer pause after a big move is the rival's chance.
	f.enter("recover", 0.35 + float(f.move["cost"]) * 0.008)
	if f.energy < BattleMoves.WINDED_BELOW:
		f.enter("winded", 2.2 / (1.0 + f.data.will_stat * 0.015))
		_events.append({"type": "winded", "who": i})
	if f.move["kind"] != "shot":
		var reach := BattleMoves.CLOSE_END + 0.3 if f.move["kind"] == "strike" else BODY + 1.1
		_resolve(i, f.move, gap() < reach)


func _resolve(i: int, move: Dictionary, on_target: bool) -> void:
	var a := fighters[i]
	var d := fighters[1 - i]
	if over or d.state == "down":
		return
	if not on_target:
		_events.append({"type": "miss", "who": i, "move": move})
		return
	var slip := 0.12 + minf(d.data.agility, 60) * 0.010 - minf(a.data.wits, 60) * 0.007
	slip += 0.18 if d.order == "save" else 0.0
	slip += 0.06 if move["kind"] == "shot" else 0.0
	if d.ailment == "rooted" or d.state in ["winded", "stunned", "sniff", "stare", "hurt", "windup", "strike"]:
		slip = 0.0
	if _rng.randf() < clampf(slip, 0.0, 0.55):
		var side := (d.pos - a.pos).normalized().orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0)
		_send(d, "dodge", side * 1.7, 0.35)
		_events.append({"type": "dodge", "who": 1 - i, "move": move})
		return
	var damage := float(move["power"]) * (0.75 + a.data.might * 0.022) / (1.0 + d.data.guard_stat * 0.018) * _rng.randf_range(0.9, 1.1)
	if d.state == "winded":
		damage *= 1.25
	var shove := (d.pos - a.pos).normalized() * float(move["knock"]) / (1.0 + d.data.guard_stat * 0.012)
	var fenced := (d.pos + shove).length() > RING + 0.3
	if fenced:
		damage += 4.0
	d.health -= damage
	# A light tap does not stop a creature that is already winding up.
	if float(move["power"]) >= 9.0 or not d.state in ["windup", "strike"] or d.health <= 0.0:
		d.order = ""
		_send(d, "hurt", shove, 0.65 if fenced else 0.28 + float(move["power"]) * 0.010)
	_events.append({"type": "hit", "who": i, "move": move, "damage": damage, "fence": fenced})
	if d.health <= 0.0:
		d.health = 0.0
		_end(i, "down")
	elif move.has("ailment"):
		if _rng.randf() < (BattleAilments.SIGNATURE_CHANCE if move == a.signature() else BattleAilments.CHANCE):
			afflict(1 - i, str(move["ailment"]))


# ---------------------------------------------------------------- ailments

## Gives fighter i an ailment, unless its nature or a recent one forbids it.
func afflict(i: int, id: String) -> bool:
	var f := fighters[i]
	if over or f.ailment != "" or f.ailment_rest > 0.0:
		return false
	if BattleAilments.is_immune(f.data, id):
		_events.append({"type": "immune", "who": i, "id": id})
		return false
	f.ailment = id
	f.ailment_length = BattleAilments.seconds_for(f.data, id)
	f.ailment_left = f.ailment_length
	if id == "stunned" and f.state != "hurt":
		f.order = ""
		f.enter("stunned", f.ailment_left)
	elif id == "rattled":
		f.mood_left = 0.0
	_events.append({"type": "ailment", "who": i, "id": id})
	return true


func _suffer(i: int, dt: float) -> void:
	var f := fighters[i]
	f.ailment_rest = maxf(0.0, f.ailment_rest - dt)
	if f.ailment == "":
		return
	# Holding back to save up also lets it recover twice as fast. A stun only
	# starts to wear off once the creature has stopped tumbling.
	if f.ailment != "stunned" or f.state == "stunned":
		f.ailment_left -= dt * (2.0 if f.order == "save" else 1.0)
	if f.ailment == "burning":
		# It hurts, but never lands the last blow.
		f.health = maxf(minf(f.health, 1.0), f.health - BattleAilments.BURN_PER_SECOND * dt)
	if f.ailment_left <= 0.0:
		_events.append({"type": "recovered", "who": i, "id": f.ailment})
		f.ailment = ""
		f.ailment_rest = BattleAilments.REST_SECONDS


func _send(f: BattleFighter, state: String, by: Vector2, seconds: float) -> void:
	f.from = f.pos
	f.to = (f.pos + by).limit_length(RING)
	f.vel = Vector2.ZERO
	f.enter(state, seconds)


func _settle(i: int) -> void:
	var f := fighters[i]
	if f.ailment == "stunned":
		f.enter("stunned", f.ailment_left)
		return
	if f.state == "hurt":
		_break_away(f)
	f.enter("free", 0.0)
	f.think_left = 0.35


func _keep_apart() -> void:
	var a := fighters[0]
	var b := fighters[1]
	var between := b.pos - a.pos
	var apart := between.length()
	if apart >= BODY:
		return
	var way := between / apart if apart > 0.01 else Vector2.RIGHT
	a.pos = (a.pos - way * (BODY - apart) * 0.5).limit_length(RING)
	b.pos = (b.pos + way * (BODY - apart) * 0.5).limit_length(RING)


func _end(who: int, how: String) -> void:
	over = true
	winner = who
	shots.clear()
	var loser := fighters[1 - who]
	if how == "down":
		loser.enter("down", 0.0)
	_events.append({"type": "end", "winner": who, "how": how})


func summary() -> Dictionary:
	var mine := fighters[0].data.display_name
	var other := fighters[1].data.display_name
	var won := winner == 0
	var note := "%s fought by instinct, without a word from you." % mine
	if orders_given > 0:
		note = "%s followed %d of your %d orders." % [mine, orders_followed, orders_given]
	return {
		"won": won,
		"headline": "%s %s %s!" % [mine, "beat" if won else "lost to", other],
		"order_note": note,
		"seconds": time,
	}
