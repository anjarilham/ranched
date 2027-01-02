class_name ArenaScreen
extends CanvasLayer
## Shows a live fight and takes the player's orders. The rules in sim/battle.gd
## decide everything that happens; this plays them out, aims the camera and
## reports back. It never changes health, energy or distance itself.

## The screen is dark and what lies behind it can be swapped: true on the way
## in, false on the way out.
signal covered(arriving: bool)
signal again_requested()
signal finished(battle: Battle)

const CREAM := Color(0.98, 0.92, 0.74)
const TRAILS := {"cinder": [Color(1.0, 0.50, 0.12), true], "tidecoil": [Color(0.62, 0.84, 0.90), false], "grumble_cloud": [Color(0.62, 0.80, 0.98), false]}
const ORDERS := [["closer", "Q", "Get closer"], ["space", "W", "Take space"], ["attack", "E", "Attack"], ["save", "R", "Save up"]]
const ORDER_KEYS := {KEY_Q: "closer", KEY_W: "space", KEY_E: "attack", KEY_R: "save"}
const BAND_NAMES := {"close": "Close", "mid": "Mid", "far": "Far"}

var world: ArenaWorld
var eye: ArenaCamera
var mine: ArenaFighter
var foe: ArenaFighter
var battle: Battle
var is_over := false
## The fight is running and orders can be given.
var live := false

var _kind := ""
var _shown: Array[float] = [1.0, 1.0]
var _skip := false
var _busy := false
var _cheering := false
## Pictures of the shots in flight, by the shot's id.
var _shots: Dictionary = {}
## Seconds left of: the freeze on a hit, the slow-down to think, the present shot.
var _freeze := 0.0
var _slow := 0.0
var _hold := 0.0
var _until_crane := 7.0
var _tempo := 1.0
var _hit_power := 1.0

var _root: Control
var _bars: Array[ProgressBar] = []
var _energy: Array[ProgressBar] = []
var _name_labels: Array[Label] = []
var _title: Label
var _call: PanelContainer
var _call_label: Label
var _call_time := 0.0
var _words: Label
var _words_time := 0.0
var _words_at: Node3D
var _skip_btn: Button
var _panel: PanelContainer
var _dark: ColorRect
var _strip: Control
var _orders: PanelContainer
var _order_btns: Dictionary = {}
var _move_btns: Array[Button] = []
var _voice: ProgressBar
var _hint: Label
var _usual_hint := ""
## On each name board: the ailment's tag, picture, name and time left.
var _tags: Array = []


func _ready() -> void:
	layer = 12
	visible = false
	_root = Control.new()
	_root.theme = UiSkin.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_build_ui()
	_build_orders()
	_dark = ColorRect.new()
	_dark.color = Color(0.07, 0.045, 0.03)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)


func is_open() -> bool:
	return visible


func play(new_battle: Battle, at_night: bool) -> void:
	if _busy:
		return
	_busy = true
	is_over = false
	var fresh := not visible
	visible = true
	if fresh:
		_root.visible = false
		_dark.modulate.a = 0.0
	await _fade(1.0)
	if fresh:
		covered.emit(true)
	_close_panel()
	battle = new_battle
	_set_stage(at_night)
	_root.visible = true
	_fade(0.0)
	await _open_fight()
	_strip.visible = true
	_orders.visible = true
	live = true


func skip() -> void:
	if _busy and not is_over:
		_skip = true


func leave() -> void:
	if not is_over or _busy:
		return
	_busy = true
	await _fade(1.0)
	_close_panel()
	_root.visible = false
	world.queue_free()
	world = null
	covered.emit(false)
	await _fade(0.0)
	visible = false
	_busy = false


func order(id: String) -> void:
	if not live or not battle.can_order(id):
		return
	battle.give_order(id)
	_slow = 0.0


func _fade(to: float) -> void:
	var tween := create_tween()
	tween.tween_property(_dark, "modulate:a", to, 0.28)
	await tween.finished


func _set_stage(at_night: bool) -> void:
	if world:
		world.queue_free()
	_shots.clear()
	_kind = battle.fighters[0].data.body()
	world = ArenaWorld.new()
	add_child(world)
	world.build(at_night)
	mine = ArenaFighter.new()
	foe = ArenaFighter.new()
	world.add_child(mine)
	world.add_child(foe)
	var body := CreatureRig.new()
	body.look_like(battle.fighters[0].data)
	mine.setup(body, _kind, world.mats)
	foe.setup(RivalRig.new(), battle.fighters[1].data.display_name, world.mats)
	world.finish()
	mine.position = Vector3(-ArenaWorld.RING + 0.4, 0, 0)
	foe.position = Vector3(ArenaWorld.RING - 0.4, 0, 0)
	for f in [mine, foe]:
		f.look_towards(Vector3.ZERO)
		f.face_now()
	eye = ArenaCamera.new()
	world.add_child(eye)
	eye.camera = world.camera
	eye.mine = mine
	eye.rival = foe
	eye.settle()
	world.camera.make_current()

	_skip = false
	live = false
	_cheering = false
	_tempo = 1.0
	_freeze = 0.0
	_slow = 0.0
	_hold = 0.0
	_until_crane = 7.0
	_shown = [1.0, 1.0]
	for i in range(2):
		_name_labels[i].text = battle.fighters[i].data.display_name
	_dress_moves()
	_skip_btn.visible = true
	_strip.visible = false
	_orders.visible = false
	_words_time = 0.0
	_call_time = 0.0
	_title.modulate.a = 0.0


func _process(delta: float) -> void:
	if world == null:
		return
	delta = minf(delta, 0.05)
	_freeze = maxf(0.0, _freeze - delta)
	_slow = maxf(0.0, _slow - delta)
	_tempo = 0.06 if _freeze > 0.0 else lerpf(_tempo, 0.38 if _slow > 0.0 else 1.0, minf(1.0, delta * 12.0))
	var paced := delta * _tempo
	if live:
		_run_fight(paced, delta)
	mine.step(paced)
	foe.step(paced)
	world.step_bits(paced)
	eye.step(delta * lerpf(1.0, _tempo, 0.4))
	if _cheering and Engine.get_process_frames() % 7 == 0:
		world.confetti()
		world.excitement = 1.0
	_refresh_boards(delta)


# ---------------------------------------------------------------- the fight

## The whole ring first, then down to the fighters as they meet.
func _open_fight() -> void:
	eye.cut_to("ring")
	_show_title("%s  vs  %s" % [_name_labels[0].text, _name_labels[1].text])
	world.excitement = 0.9
	await _over(1.7, func(_t: float) -> void: pass)
	eye.cut_to("swoop")
	var from := [mine.position, foe.position]
	for f in [mine, foe]:
		f.act = "run"
	await _over(2.4, func(t: float) -> void:
		mine.position = (from[0] as Vector3).lerp(_ground(0), t)
		foe.position = (from[1] as Vector3).lerp(_ground(1), t))
	eye.cut_to("duel")


func _over(seconds: float, each: Callable) -> void:
	var t := 0.0
	while t < seconds and not _skip:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		each.call(minf(t / seconds, 1.0))
	each.call(1.0)


func _run_fight(paced: float, delta: float) -> void:
	var hushed := battle.voice > 0.0
	if _skip:
		while not battle.over:
			battle.step(1.0 / 30.0)
			battle.take_events()
	battle.step(paced)
	if hushed and battle.voice <= 0.0 and not battle.over:
		# Your voice is back: a moment to look and decide.
		_slow = 1.0
	for e in battle.take_events():
		_show_event(e)
	for i in range(2):
		_show_fighter(i)
	_show_shots()
	_hold -= delta
	_until_crane -= delta
	if _hold <= 0.0:
		if _until_crane <= 0.0:
			_until_crane = 11.0
			_film("crane", null, 3.2)
		elif eye.shot != "duel":
			eye.cut_to("duel")
	if battle.over:
		live = false
		_finish()


func _film(shot: String, star: Node3D, seconds: float) -> void:
	eye.cut_to(shot, star)
	_hold = seconds


func _fighter(i: int) -> ArenaFighter:
	return mine if i == 0 else foe


func _ground(i: int) -> Vector3:
	var p := battle.fighters[i].pos
	return Vector3(p.x, 0, p.y)


## Where a fighter is drawn. To the rules all are equally wide; here the small
## step in and the big stand back when they meet, so that they touch.
func _spot(i: int) -> Vector3:
	var b := battle.fighters[i]
	var size := _fighter(i).rig.size()
	var gap := battle.gap()
	var closer := (1.0 - size) * 0.95 * (1.0 - smoothstep(2.0, 5.0, gap))
	if b.state == "strike" and b.move["kind"] == "strike":
		# A small one has to dart in to land its blow.
		var left := maxf(0.0, gap - 0.95 * (size + _fighter(1 - i).rig.size()) - closer)
		closer += left * sin(b.progress() * PI) * clampf((1.25 - size) / 0.7, 0.0, 1.0)
	if _fighter(1 - i).rig is RivalRig:
		# The beasts of the Cups are long: stop before the tusks, or a tiny one is lost under them.
		closer = minf(closer, maxf(0.0, gap - 0.95 * size - 1.45 * _fighter(1 - i).rig.size()))
	return _ground(i) + (_ground(1 - i) - _ground(i)).normalized() * closer


func _show_fighter(i: int) -> void:
	var b := battle.fighters[i]
	var f := _fighter(i)
	var t := b.progress()
	f.through = t
	f.position = _spot(i)
	f.look_towards(_ground(1 - i))
	f.show_ailment(b.ailment, world)
	f.in_trouble = b.health_share() < 0.3
	if b.ailment == "burning" and Engine.get_process_frames() % 8 == 0:
		world.trail(f.position, Color(1.0, 0.50, 0.12), true)
	match b.state:
		"free":
			var speed := b.vel.length()
			if b.order == "save":
				f.act = "guard"
			elif speed < 0.35:
				f.act = "idle"
			else:
				f.act = "run" if speed > 2.9 else "walk"
				if speed > 2.9 and Engine.get_process_frames() % 9 == 0:
					world.dust(_spot(i), 1, 1.0)
		"windup":
			f.act = "brace"
		"strike":
			f.act = "spin" if b.move["look"] == "spin" else "strike"
			if b.move["kind"] == "leap":
				# The heavy jump lower, and so stay in the picture.
				f.position.y = sin(t * PI) * (2.7 - maxf(0.0, f.rig.size() - 0.9) * 3.0)
			elif b.move["kind"] == "rush":
				f.position.y = sin(t * PI) * 0.25
			_leave_trail(i)
		"hurt":
			f.act = "reel"
			f.position.y = sin(t * PI) * 0.40 * _hit_power
		"dodge":
			f.act = "run"
			f.position.y = sin(t * PI) * 0.75
		"winded":
			f.act = "pant"
		"stunned":
			f.act = "dizzy"
		"sniff":
			f.act = "sniff"
		"stare":
			# A long flat look at you.
			f.act = "stare"
			f.look_towards(world.camera.global_position)
		"down":
			f.act = "down"
		_:
			f.act = "idle"


func _show_shots() -> void:
	var flying := battle.shots.map(func(s: Dictionary) -> int: return s["id"])
	for id in _shots.keys():
		if not flying.has(id):
			_shots[id].queue_free()
			_shots.erase(id)
	for s in battle.shots:
		var look := str(s["move"]["look"])
		if not _shots.has(s["id"]):
			_shots[s["id"]] = world.make_shot(look)
		var node: Node3D = _shots[s["id"]]
		var t := clampf(float(s["age"]) / float(s["time"]), 0.0, 1.0)
		var at: Vector2 = (s["from"] as Vector2).lerp(s["to"], t)
		var way: Vector2 = (s["to"] as Vector2) - (s["from"] as Vector2)
		var high := 0.0 if look == "wave" else lerpf(_fighter(s["who"]).rig.size(), _fighter(1 - int(s["who"])).rig.size(), t) * 0.95 + sin(t * PI) * (1.9 if look == "rock" else 0.35)
		var thrower: MonsterData = battle.fighters[s["who"]].data
		if s["move"]["id"] == thrower.learned_move and SpeciesCatalog.PARTS.get(thrower.mixed_with, "") != "":
			# It comes from the part on its back or over its head.
			high += (1.0 - t) * 0.95 * _fighter(s["who"]).rig.size()
		node.position = Vector3(at.x, high, at.y)
		node.rotation.y = atan2(way.x, way.y)
		if look in ["rock", "ball", "balls"]:
			node.rotation.x = t * 9.0
		elif look in ["page", "pages"]:
			node.rotation = Vector3(0.55 + sin(t * 9.0) * 0.35, node.rotation.y + t * 7.0, 0.5)
		elif look in ["coin", "coins"]:
			node.rotation.x = t * 11.0
		elif look in ["petals", "rockets", "bubbles"]:
			node.rotation.z = t * 6.0
		elif look == "cracker":
			node.rotation.x = t * 9.0
		if look == "thunder":
			# Falls out of the sky onto where the other one stood, and stands there a moment.
			node.position = Vector3(s["to"].x, lerpf(6.0, 0.0, minf(1.0, t / 0.4)), s["to"].y)
		elif look == "smoke":
			node.scale = Vector3.ONE * lerpf(0.5, 1.3, t)
		elif look == "tongue":
			var f := _fighter(s["who"])
			var mouth := _spot(s["who"]) + Vector3(way.x, 0, way.y).normalized() * 0.45 * f.rig.size() + Vector3(0, 0.80 * f.rig.size(), 0)
			if node.position.distance_to(mouth) > 0.1:
				node.look_at(mouth)
			(node.get_child(0) as Node3D).scale.z = maxf(0.01, node.position.distance_to(mouth))
		elif look in ["balls", "pages", "coins", "boil", "rockets", "suds"]:
			node.scale = Vector3.ONE * lerpf(0.7, 1.25, t)
		elif look != "wave":
			node.scale = Vector3.ONE * clampf(float(s["move"]["power"]) / 11.0, 0.8, 2.6)
		else:
			node.scale = Vector3.ONE * smoothstep(0.0, 0.25, t) * 1.15
		if Engine.get_process_frames() % 2 == 0:
			match look:
				"ember":
					world.trail(node.position - Vector3(0, 0.6, 0), Color(1.0, 0.50, 0.12), true)
				"rocket", "rockets", "cracker":
					world.trail(node.position - Vector3(way.x, 0, way.y).normalized() * 0.5, Color(1.0, 0.62, 0.20), true)
				"bolt", "thunder":
					world.trail(node.position, Color(1.0, 0.86, 0.34), true)
				"smoke":
					world.trail(node.position - Vector3(0, 0.3, 0), Color(0.78, 0.76, 0.78), false)
				"tea", "boil":
					world.trail(node.position - Vector3(0, 0.3, 0), Color(0.93, 0.92, 0.90), false)
				"water", "wave":
					world.trail(node.position - Vector3(0, 0.5, 0), Color(0.62, 0.84, 0.90), false)


func _show_event(e: Dictionary) -> void:
	match str(e["type"]):
		"order":
			_show_order(e)
		"windup":
			var who: int = e["who"]
			var big: bool = e["move"] == battle.fighters[who].signature()
			_say(str(e["move"]["name"]) + ("!" if big else ""), _fighter(who), 1.0)
			if big:
				_film("close", _fighter(who), 0.55)
				world.excitement = 0.8
		"launch":
			var who: int = e["who"]
			var roar: bool = e["move"]["look"] == "roar"
			world.dust(_spot(who), 20 if roar else 5, 5.5 if roar else 2.4)
			if roar:
				eye.shake(0.5)
			if e["move"]["look"] in ["thorns", "roots"]:
				world.thorns(_spot(who), _fighter(who).rig.size(), e["move"]["look"] == "roots")
			if e["move"]["kind"] == "leap":
				_film("leap", _fighter(who), 0.9)
			elif e["move"]["kind"] == "rush":
				_film("chase", _fighter(who), 0.8)
			elif e["move"]["look"] in ["wave", "balls", "thunder"]:
				_film("crane", null, 1.2)
		"hit":
			_show_hit(e)
		"dodge":
			_say("Dodged!", _fighter(e["who"]), 0.9)
			world.dust(_ground(e["who"]), 6, 2.4)
		"miss":
			_say("Missed!", _fighter(e["who"]), 0.9)
		"ailment":
			_say("%s!" % BattleAilments.ALL[e["id"]]["name"], _fighter(e["who"]), 1.5)
		"immune":
			_say("Shrugs it off!", _fighter(e["who"]), 1.2)
		"winded":
			_say("Winded!", _fighter(e["who"]), 1.2)


func _show_hit(e: Dictionary) -> void:
	var a := _fighter(e["who"])
	var d := _fighter(1 - int(e["who"]))
	var power := clampf(float(e["move"]["power"]) / 15.0, 0.5, 1.9)
	_hit_power = power
	var spot := _spot(1 - int(e["who"])) + (_ground(e["who"]) - _ground(1 - int(e["who"]))).normalized() * 0.85 * d.rig.size()
	world.burst(spot + Vector3(0, 0.95 * (a.rig.size() + d.rig.size()) * 0.5, 0), power)
	world.dust(_ground(1 - int(e["who"])), int(5 + power * 5), 2.0 + power)
	world.excitement = minf(1.0, 0.45 + power * 0.3)
	eye.shake(0.30 + power * 0.32)
	_freeze = 0.05 + 0.05 * power
	if e["fence"]:
		_say("Against the fence!", d, 1.2)
	if power > 0.9:
		_film("impact", d, 0.55 + power * 0.2)
	a.look_towards(d.position)


func _show_order(e: Dictionary) -> void:
	_call_label.text = "You call:  “%s!”" % _order_name(e["given"])
	_call_time = 1.8
	var words := "Hmph."
	if e["understood"] and e["obeyed"]:
		words = "On it!"
	elif e["obeyed"]:
		words = "%s...?" % _order_name(e["did"])
	elif not e["understood"]:
		words = "Sniff, sniff"
	_say(words, mine, 1.2)


func _order_name(id: String) -> String:
	for o in ORDERS:
		if o[0] == id:
			return o[2]
	for m in battle.fighters[0].moves:
		if m["id"] == id:
			return m["name"]
	return id


func _finish() -> void:
	var w := _fighter(battle.winner)
	var l := _fighter(1 - battle.winner)
	_orders.visible = false
	_strip.visible = false
	_skip_btn.visible = false
	_call_time = 0.0
	for s in _shots:
		_shots[s].queue_free()
	_shots.clear()
	for i in range(2):
		_show_fighter(i)
		_fighter(i).position.y = 0.0
	w.act = "idle"
	l.act = "down" if battle.fighters[1 - battle.winner].health <= 0.0 else "pant"
	if not _skip:
		# The last blow lands slowly.
		_slow = 1.1
		_film("impact", l, 9.0)
		await get_tree().create_timer(1.5).timeout
	w.act = "cheer"
	_cheering = true
	eye.cut_to("hero", w)
	if _skip:
		eye.settle()
	# Turned to the camera, which films from the winner's own side.
	w.look_towards(w.position + eye.near_side().rotated(Vector3.UP, -0.45 if w == mine else 0.45) * 5.0)
	await get_tree().create_timer(0.4 if _skip else 1.3).timeout
	is_over = true
	_busy = false
	finished.emit(battle)
	_open_panel()


func _leave_trail(who: int) -> void:
	if who == 0 and TRAILS.has(_kind):
		world.trail(mine.position, TRAILS[_kind][0], TRAILS[_kind][1])
	elif Engine.get_process_frames() % 3 == 0:
		world.dust(_ground(who), 1, 1.2)


# ---------------------------------------------------------------- orders and meters

func _build_orders() -> void:
	# How far apart they are, and which moves that allows.
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_strip.offset_left = -170
	_strip.offset_right = 170
	_strip.offset_top = 18
	_strip.offset_bottom = 72
	_strip.draw.connect(_draw_strip)
	_root.add_child(_strip)

	_orders = PanelContainer.new()
	_orders.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, 13))
	_orders.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_orders.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_orders.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_orders.offset_bottom = -12
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_orders.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	for o in ORDERS:
		var b := _button("%s   %s" % [o[1], o[2]], UiSkin.PICKED, true, order.bind(o[0]))
		b.custom_minimum_size = Vector2(168, 36)
		row.add_child(b)
		_order_btns[o[0]] = b
	_voice = _bar(UiSkin.GOLD, 6)
	v.add_child(_voice)
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	for i in range(4):
		var b := _button("", UiSkin.PLAIN, false, _order_move.bind(i))
		b.custom_minimum_size = Vector2(168, 46)
		b.add_theme_font_size_override("font_size", 15)
		row.add_child(b)
		_move_btns.append(b)
	_hint = _label("", 14, UiSkin.SOFT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_hint)
	_root.add_child(_orders)


func _order_move(i: int) -> void:
	order(str(battle.fighters[0].moves[i]["id"]))


func _dress_moves() -> void:
	var f := battle.fighters[0]
	var knows := battle.knows_move_orders()
	for i in range(4):
		var m: Dictionary = f.moves[i]
		_move_btns[i].text = "%s%s\n%s, %d energy" % ["%d   " % (i + 1) if knows else "", m["name"], BAND_NAMES[m["band"]], m["cost"]]
	var blind := BattleMoves.BANDS.filter(func(b: String) -> bool: return f.moves_at(b) == 0)
	var gaps := "" if blind.is_empty() else "%s has no %s moves.  " % [f.data.display_name, " or ".join(blind)]
	_usual_hint = gaps + ("%s is sharp enough to be told which move to use." % f.data.display_name if knows else "%s picks its own moves. With %d Wits you could name one." % [f.data.display_name, BattleMoves.MOVE_ORDER_WITS])


func _refresh_boards(delta: float) -> void:
	for i in range(2):
		var b := battle.fighters[i]
		_shown[i] = lerpf(_shown[i], b.health_share(), minf(1.0, delta * 7.0))
		_bars[i].value = _shown[i] * 100.0
		_energy[i].value = b.energy
		var tag: Dictionary = _tags[i]
		tag["box"].visible = b.ailment != ""
		if b.ailment != "":
			tag["icon"].texture = UiSkin.icon(b.ailment)
			tag["name"].text = BattleAilments.ALL[b.ailment]["name"]
			tag["time"].value = 100.0 * b.ailment_left / b.ailment_length
		_energy[i].modulate = Color(1.0, 0.55, 0.45) if b.state == "winded" else Color.WHITE
	_strip.queue_redraw()
	_voice.value = 100.0 * (1.0 - battle.voice / BattleMoves.VOICE_SECONDS)
	for id in _order_btns:
		_light(_order_btns[id], live and battle.can_order(id))
	var hurting := battle.fighters[0].ailment
	_hint.text = _usual_hint if hurting == "" else str(BattleAilments.ALL[hurting]["note"]) % battle.fighters[0].data.display_name
	_hint.modulate = Color.WHITE if hurting == "" else Color(1.35, 1.12, 0.85)
	var knows := battle.knows_move_orders()
	for i in range(4):
		var m: Dictionary = battle.fighters[0].moves[i]
		# Lit when it could be used now, whoever does the choosing.
		_light(_move_btns[i], live and battle.can_use(0, m))
		_move_btns[i].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if knows else Control.CURSOR_ARROW
	_call_time -= delta
	_call.visible = _call_time > 0.0
	_words_time -= delta
	_words.visible = _words_time > 0.0 and _words_at != null
	if _words.visible:
		var p := world.camera.unproject_position(_words_at.global_position + Vector3(0, 2.1 * (_words_at as ArenaFighter).rig.size() + maxf(0.0, 0.9 - _words_time) * 0.5, 0))
		# Close-ups can push the spot off the top, or under the boards.
		var room := _root.size - _words.size
		_words.position = (p - _words.size * 0.5).clamp(Vector2(20, 100), Vector2(room.x - 20, room.y - 200))
		_words.modulate.a = clampf(_words_time * 4.0, 0.0, 1.0)


func _light(b: Button, on: bool) -> void:
	b.modulate = Color.WHITE if on else Color(0.62, 0.60, 0.58, 0.80)


func _draw_strip() -> void:
	if battle == null:
		return
	var wide := _strip.size.x
	var ends := [0.0, _along(BattleMoves.CLOSE_END), _along(BattleMoves.MID_END), 1.0]
	var tones := [Color(0.70, 0.30, 0.20), Color(0.76, 0.56, 0.22), Color(0.30, 0.50, 0.62)]
	_strip.draw_rect(Rect2(-4, -4, wide + 8, 42), Color(0.09, 0.055, 0.03))
	_strip.draw_rect(Rect2(-2, -2, wide + 4, 38), UiSkin.BRONZE.darkened(0.2))
	for i in range(3):
		var here: bool = BattleMoves.BANDS[i] == battle.band()
		var r := Rect2(ends[i] * wide, 0, (ends[i + 1] - ends[i]) * wide, 34)
		_strip.draw_rect(r.grow_individual(0, 0, -1, 0), tones[i] if here else tones[i].darkened(0.62))
		# One dot for each move: yours on the left in green, the rival's in red.
		for who in range(2):
			for n in range(battle.fighters[who].moves_at(BattleMoves.BANDS[i])):
				var dot := Vector2(r.position.x + 9 + n * 9 if who == 0 else r.end.x - 10 - n * 9, 27)
				_strip.draw_circle(dot, 3.6, Color(0.09, 0.055, 0.03))
				_strip.draw_circle(dot, 2.6, Color(0.56, 0.82, 0.36) if who == 0 else Color(0.95, 0.44, 0.26))
		_strip.draw_string(UiSkin.BOLD, r.position + Vector2(0, 19), BAND_NAMES[BattleMoves.BANDS[i]], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, CREAM if here else UiSkin.SOFT.darkened(0.2))
	var x := _along(battle.gap()) * wide
	_strip.draw_colored_polygon(PackedVector2Array([Vector2(x - 10, 51), Vector2(x + 10, 51), Vector2(x, 35)]), Color(0.10, 0.06, 0.03))
	_strip.draw_colored_polygon(PackedVector2Array([Vector2(x - 7, 49), Vector2(x + 7, 49), Vector2(x, 38)]), CREAM)


## Where a distance falls on the strip, from 0 to 1.
func _along(gap: float) -> float:
	return clampf((gap - 1.2) / 9.3, 0.0, 1.0)


# ---------------------------------------------------------------- boards and words

func _label(text: String, size: int, color: Color = UiSkin.TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", UiSkin.BOLD)
	return l


func _button(text: String, color: Color, lit: bool, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(170, 42)
	UiSkin.dress(b, color, lit)
	b.pressed.connect(pressed)
	return b


func _bar(color: Color, high: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(0, high)
	# The tiny font keeps the bar from growing to fit text it never shows.
	bar.add_theme_font_size_override("font_size", 1)
	for part in [["background", Color(0.09, 0.06, 0.035)], ["fill", color]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.border_color = UiSkin.BRONZE.darkened(0.25)
		box.set_border_width_all(1)
		bar.add_theme_stylebox_override(part[0], box)
	return bar


func _build_ui() -> void:
	for i in range(2):
		var board := PanelContainer.new()
		board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, 13))
		board.custom_minimum_size = Vector2(330, 0)
		board.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if i == 0 else Control.PRESET_TOP_RIGHT)
		board.grow_horizontal = Control.GROW_DIRECTION_END if i == 0 else Control.GROW_DIRECTION_BEGIN
		board.offset_left = 18 if i == 0 else -18
		board.offset_right = board.offset_left
		board.offset_top = 16
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		board.add_child(v)
		var l := _label("", 23, CREAM, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		var top := HBoxContainer.new()
		v.add_child(top)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tag := HBoxContainer.new()
		tag.add_theme_constant_override("separation", 6)
		var picture := TextureRect.new()
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		var word := _label("", 17, CREAM)
		var left := _bar(UiSkin.GOLD, 7)
		left.custom_minimum_size.x = 54
		left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for part in [picture, word, left]:
			tag.add_child(part)
		# The name stays at the outer edge on both sides.
		for part in ([l, tag] if i == 0 else [tag, l]):
			top.add_child(part)
		_tags.append({"box": tag, "icon": picture, "name": word, "time": left})
		_name_labels.append(l)
		for meter in [[_bars, Color(0.46, 0.68, 0.30) if i == 0 else Color(0.80, 0.36, 0.20), 15], [_energy, Color(0.36, 0.60, 0.78), 9]]:
			var bar := _bar(meter[1], meter[2])
			bar.fill_mode = ProgressBar.FILL_BEGIN_TO_END if i == 0 else ProgressBar.FILL_END_TO_BEGIN
			v.add_child(bar)
			meter[0].append(bar)
		_root.add_child(board)

	_title = _label("", 54, CREAM, true)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 128
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink(_title, 16)
	_root.add_child(_title)

	_words = _label("", 34, CREAM, true)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink(_words, 12)
	_root.add_child(_words)

	_call = PanelContainer.new()
	_call.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call.add_theme_stylebox_override("panel", UiSkin.board(Color(0.78, 0.66, 0.46), 14, false, false))
	_call.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_call.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_call.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_call.offset_bottom = -186
	_call_label = _label("", 24, UiSkin.INK, true)
	_call.add_child(_call_label)
	_root.add_child(_call)

	_skip_btn = _button("Skip  (Enter)", UiSkin.PLAIN, false, skip)
	_skip_btn.custom_minimum_size = Vector2(130, 34)
	_skip_btn.add_theme_font_size_override("font_size", 15)
	_skip_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_skip_btn.offset_right = -18
	_skip_btn.offset_bottom = -18
	_root.add_child(_skip_btn)


func _ink(l: Label, width: int) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.13, 0.08, 0.05))
	l.add_theme_constant_override("outline_size", width)


func _show_title(text: String) -> void:
	_title.text = text
	var tween := create_tween()
	tween.tween_property(_title, "modulate:a", 1.0, 0.35)
	tween.tween_interval(1.7)
	tween.tween_property(_title, "modulate:a", 0.0, 0.5)


func _say(text: String, who: Node3D, seconds: float) -> void:
	_words.text = text
	_words.reset_size()
	_words_at = who
	_words_time = seconds


func _close_panel() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null


func _open_panel() -> void:
	_title.modulate.a = 0.0
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiSkin.board(UiSkin.WOOD, 20))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -26
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	for line in [[str(battle.summary()["headline"]), 27, CREAM, true], [str(battle.summary()["order_note"]), 17, UiSkin.TEXT, false]]:
		var l := _label(line[0], line[1], line[2], line[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.add_child(_button("Fight again", UiSkin.PICKED, true, _again))
	row.add_child(_button("Leave  (Esc)", UiSkin.PLAIN, false, leave))
	v.add_child(row)
	_root.add_child(_panel)
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.3)


func _again() -> void:
	if is_over and not _busy:
		again_requested.emit()


## Runs before the city's and the ranch's keys, and keeps every key meanwhile.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	var key := (event as InputEventKey).keycode
	if not is_over:
		if ORDER_KEYS.has(key):
			order(ORDER_KEYS[key])
		elif live and key >= KEY_1 and key <= KEY_4:
			_order_move(key - KEY_1)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
			skip()
	elif key == KEY_ESCAPE:
		leave()
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		_again()
