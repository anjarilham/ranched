class_name ArenaScreen
extends CanvasLayer
## Acts out a fight whose result the rules have already decided: the entrance,
## the blows, how the creature took its order, and the finish. Changes nothing
## in the game itself.

## The screen is dark and what lies behind it can be swapped: true on the way
## in, false on the way out.
signal covered(arriving: bool)
signal again_requested()

const CREAM := Color(0.98, 0.92, 0.74)
const TRAILS := {"cinder": [Color(1.0, 0.50, 0.12), true], "tidecoil": [Color(0.62, 0.84, 0.90), false]}

var world: ArenaWorld
var eye: ArenaCamera
var mine: ArenaFighter
var foe: ArenaFighter
var is_over := false

var _result: Dictionary = {}
var _names: Array[String] = ["", ""]
var _kind := ""
var _health: Array[float] = [1.0, 1.0]
var _shown_health: Array[float] = [1.0, 1.0]
var _left_over: Array[float] = [0.0, 0.0]
var _tempo := 1.0
var _skip := false
var _busy := false
var _cheering := false
var _rng := RandomNumberGenerator.new()

var _root: Control
var _bars: Array[ProgressBar] = []
var _name_labels: Array[Label] = []
var _title: Label
var _call: PanelContainer
var _call_label: Label
var _words: Label
var _words_time := 0.0
var _words_at: Node3D
var _skip_btn: Button
var _panel: PanelContainer
var _dark: ColorRect


func _ready() -> void:
	layer = 12
	visible = false
	_root = Control.new()
	_root.theme = UiSkin.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_build_ui()
	_dark = ColorRect.new()
	_dark.color = Color(0.07, 0.045, 0.03)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)


func is_open() -> bool:
	return visible


func play(result: Dictionary, monster: MonsterData, rival: MonsterData, at_night: bool) -> void:
	if _busy:
		return
	_busy = true
	is_over = false
	_result = result
	_kind = monster.id
	_names = [monster.display_name, rival.display_name]
	_rng.randomize()
	var fresh := not visible
	visible = true
	if fresh:
		_root.visible = false
		_dark.modulate.a = 0.0
	await _fade(1.0)
	if fresh:
		covered.emit(true)
	_close_panel()
	_set_stage(rival.display_name, at_night)
	_root.visible = true
	_fade(0.0)
	await _fight()
	_busy = false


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


func _fade(to: float) -> void:
	var tween := create_tween()
	tween.tween_property(_dark, "modulate:a", to, 0.28)
	await tween.finished


func _set_stage(rival_name: String, at_night: bool) -> void:
	if world:
		world.queue_free()
	world = ArenaWorld.new()
	add_child(world)
	world.build(at_night)
	mine = ArenaFighter.new()
	foe = ArenaFighter.new()
	world.add_child(mine)
	world.add_child(foe)
	mine.setup(CreatureRig.new(), _kind, world.mats)
	foe.setup(RivalRig.new(), rival_name, world.mats)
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
	_tempo = 1.0
	_cheering = false
	_health = [1.0, 1.0]
	_shown_health = [1.0, 1.0]
	# The winner keeps more health the clearer the win was.
	var margin := absf(float(_result["player_score"]) - float(_result["rival_score"]))
	var kept := clampf(0.16 + margin * 0.035, 0.16, 0.72)
	var best := 0 if bool(_result["won"]) else 1
	_left_over[best] = kept
	_left_over[1 - best] = 0.0
	for i in range(2):
		_name_labels[i].text = _names[i]
	_skip_btn.visible = true
	_words.visible = false
	_call.visible = false
	_title.modulate.a = 0.0


func _process(delta: float) -> void:
	if world == null:
		return
	delta = minf(delta, 0.05)
	var paced := delta * _tempo
	mine.step(paced)
	foe.step(paced)
	world.step_bits(paced)
	eye.step(delta * lerpf(1.0, _tempo, 0.4))
	if _cheering and Engine.get_process_frames() % 7 == 0:
		world.confetti()
		world.excitement = 1.0
	for i in range(2):
		_shown_health[i] = lerpf(_shown_health[i], _health[i], minf(1.0, delta * 7.0))
		_bars[i].value = _shown_health[i] * 100.0
	_words_time -= delta
	_words.visible = _words_time > 0.0 and _words_at != null
	if _words.visible:
		var p := world.camera.unproject_position(_words_at.global_position + Vector3(0, 2.1 + (0.9 - _words_time) * 0.5, 0))
		# Close-ups can push the spot off the top, or under the name boards.
		var room := _root.size - _words.size
		_words.position = (p - _words.size * 0.5).clamp(Vector2(20, 92), Vector2(room.x - 20, room.y - 110))
		_words.modulate.a = clampf(_words_time * 4.0, 0.0, 1.0)


# ---------------------------------------------------------------- the fight

func _fight() -> void:
	# The whole ring first, then down to the fighters as they meet.
	eye.cut_to("ring")
	_show_title("%s  vs  %s" % _names)
	world.excitement = 0.9
	await _wait(1.7)
	eye.cut_to("swoop")
	_walk_on(mine, Vector3(-2.7, 0, 0), 2.5)
	await _walk_on(foe, Vector3(2.7, 0, 0), 2.5)
	eye.cut_to("duel")
	await _wait(0.9)

	# Trade blows. Each fighter lands at least one.
	var first := _rng.randf() < 0.5
	await _attack(0 if first else 1, "hit", 0.30)
	await _regroup("crane")
	await _attack(1 if first else 0, ["guard", "dodge"][_rng.randi() % 2], 0.0)
	await _regroup("duel")
	await _attack(1 if first else 0, "hit", 0.30)
	await _regroup("crane")

	await _take_order()
	await _regroup("duel")
	await _clash()
	await _regroup("duel")
	await _finish()
	is_over = true
	_skip_btn.visible = false
	_open_panel()


## Waits on the fight's own clock. Skipping makes every wait and move immediate.
func _over(seconds: float, each: Callable) -> void:
	var t := 0.0
	while t < seconds and not _skip:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05) * _tempo
		each.call(minf(t / seconds, 1.0))
	each.call(1.0)


func _wait(seconds: float) -> void:
	await _over(seconds, func(_t: float) -> void: pass)


func _fighter(i: int) -> ArenaFighter:
	return mine if i == 0 else foe


func _walk_on(f: ArenaFighter, to: Vector3, seconds: float) -> void:
	var from := f.position
	f.look_towards(to)
	f.act = "run"
	await _over(seconds, func(t: float) -> void: f.position = from.lerp(to, t))
	f.act = "idle"


## Both circle back to their own sides, a little further round the ring.
func _regroup(shot: String) -> void:
	eye.cut_to(shot)
	var middle := Vector3(_rng.randf_range(-1.6, 1.6), 0, _rng.randf_range(-1.8, 0.9))
	var half := _rng.randf_range(2.2, 2.9)
	var spots := [middle + Vector3(-half, 0, _rng.randf_range(-0.4, 0.4)), middle + Vector3(half, 0, _rng.randf_range(-0.4, 0.4))]
	var from := [mine.position, foe.position]
	for f in [mine, foe]:
		f.act = "run"
	await _over(0.95, func(t: float) -> void:
		for i in range(2):
			var f := _fighter(i)
			var before := f.position
			f.position = (from[i] as Vector3).lerp(spots[i], smoothstep(0.0, 1.0, t))
			f.position.y = 0.0
			if f.position.distance_to(before) > 0.004 and t < 0.75:
				f.look_towards(f.position + (f.position - before))
			else:
				f.look_towards(_fighter(1 - i).position))
	for i in range(2):
		_fighter(i).act = "idle"
		_fighter(i).look_towards(_fighter(1 - i).position)
	await _wait(0.45)


## One fighter rushes the other. `outcome` is "hit", "guard" or "dodge".
func _attack(who: int, outcome: String, share: float, power: float = 1.0) -> void:
	var a := _fighter(who)
	var d := _fighter(1 - who)
	a.look_towards(d.position)
	a.act = "brace"
	eye.cut_to("chase", a)
	await _wait(0.5)
	world.dust(_ground(a), 5 if not _skip else 0, 2.4)
	var from := a.position
	var way := (d.position - from).normalized()
	var to := d.position - way * 1.95
	var aside := d.position + Vector3(0, 0, -1.9 if d.position.z > -1.0 else 1.9)
	var d_from := d.position
	if outcome == "dodge":
		to = d.position + way * 1.3
	elif outcome == "guard":
		d.act = "guard"
	a.act = "strike"
	await _over(0.36, func(t: float) -> void:
		a.position = from.lerp(to, t * t)
		a.position.y = sin(t * PI) * _spring(who)
		_leave_trail(who)
		if outcome == "dodge":
			var k := smoothstep(0.35, 0.95, t)
			d.position = d_from.lerp(aside, k)
			d.position.y = sin(k * PI) * 0.7)
	a.position.y = 0.0
	d.position.y = 0.0
	match outcome:
		"hit":
			await _land(who, way, share, power)
		"guard":
			_say("Blocked!", d)
			_flash(a.position.lerp(d.position, 0.55) + Vector3(0, 0.9, 0), 0.6, 0.35)
			var back := a.position - way * 1.5
			var start := a.position
			a.act = "reel"
			await _over(0.35, func(t: float) -> void: a.position = start.lerp(back, 1.0 - (1.0 - t) * (1.0 - t)))
		"dodge":
			_say("Dodged!", d)
			world.dust(_ground(a), 0 if _skip else 7, 2.6)
			d.look_towards(a.position)
			a.act = "idle"
			eye.cut_to("duel")
			await _wait(0.5)
	a.act = "idle"
	d.act = "idle"


func _land(who: int, way: Vector3, share: float, power: float) -> void:
	var a := _fighter(who)
	var d := _fighter(1 - who)
	_hurt(1 - who, share)
	_flash(a.position.lerp(d.position, 0.6) + Vector3(0, 0.95, 0), power, 0.55 + power * 0.25)
	world.excitement = minf(1.0, 0.5 + power * 0.35)
	eye.cut_to("impact", d)
	d.act = "reel"
	# The blow hangs for a moment before it throws them back.
	if not _skip:
		_tempo = 0.06
		await get_tree().create_timer(0.09 + 0.05 * power).timeout
		_tempo = 1.0
	var from := d.position
	var to := _inside(d.position + way * 1.7 * power)
	await _over(0.42, func(t: float) -> void:
		d.position = from.lerp(to, 1.0 - (1.0 - t) * (1.0 - t))
		d.position.y = sin(t * PI) * 0.45 * power)
	d.position.y = 0.0
	world.dust(_ground(d), 0 if _skip else 6, 2.2)
	await _wait(0.25)


## The heart of it: what the creature makes of your call.
func _take_order() -> void:
	var understood: bool = _result["understood"]
	var obeyed: bool = _result["obeyed"]
	_call_label.text = "You call:  “%s, strike now!”" % _names[0]
	_call.visible = not _skip
	eye.cut_to("close", mine)
	mine.act = "brace" if understood else "idle"
	await _wait(1.3)
	if understood and obeyed:
		_say("On it!", mine)
		await _wait(0.35)
		await _attack(0, "hit", 0.45, 1.3)
	elif obeyed:
		_say("...Charge?", mine)
		await _wait(0.5)
		await _charge_the_fence()
	elif understood:
		# A long flat look at you, and then whatever it feels like.
		mine.act = "stare"
		mine.look_towards(world.camera.global_position)
		await _over(1.5, func(_t: float) -> void: mine.look_towards(world.camera.global_position))
		_say("Hmph.", mine)
		await _wait(0.5)
		await _attack(0, "hit", 0.15, 0.7)
	else:
		mine.act = "sniff"
		await _wait(0.7)
		_say("Sniff, sniff", mine)
		await _wait(1.2)
		await _attack(1, "hit", 0.40, 1.1)
	_call.visible = false


func _charge_the_fence() -> void:
	var from := mine.position
	var post := Vector3(from.x * 0.3 + 2.5, 0, -ArenaWorld.RING + 1.15)
	post = post.normalized() * (ArenaWorld.RING - 1.15)
	mine.look_towards(post)
	mine.act = "run"
	eye.cut_to("chase", mine)
	foe.act = "idle"
	await _over(1.15, func(t: float) -> void:
		mine.position = from.lerp(post, t * t)
		foe.look_towards(mine.position)
		_leave_trail(0))
	_flash(post * 1.06 + Vector3(0, 0.9, 0), 1.2, 0.8)
	world.dust(post, 0 if _skip else 12, 3.0)
	world.excitement = 0.8
	_hurt(0, 0.20)
	eye.cut_to("close", mine)
	mine.act = "dizzy"
	_say("Bonk!", mine)
	var bounce := post * 0.84
	await _over(0.4, func(t: float) -> void:
		mine.position = post.lerp(bounce, t)
		mine.position.y = sin(t * PI) * 0.6)
	mine.position.y = 0.0
	await _wait(1.4)


## Both meet in the middle and push, while the camera circles them.
func _clash() -> void:
	var middle := (mine.position + foe.position) * 0.5
	var from := [mine.position, foe.position]
	for i in range(2):
		_fighter(i).look_towards(middle)
		_fighter(i).act = "brace"
	await _wait(0.4)
	for i in range(2):
		_fighter(i).act = "strike"
	await _over(0.34, func(t: float) -> void:
		mine.position = (from[0] as Vector3).lerp(middle + Vector3(-1.18, 0, 0), t * t)
		foe.position = (from[1] as Vector3).lerp(middle + Vector3(1.18, 0, 0), t * t))
	_flash(middle + Vector3(0, 0.95, 0), 1.1, 0.7)
	world.excitement = 1.0
	eye.cut_to("circle")
	for i in range(2):
		_fighter(i).act = "push"
	var sway := 0.55 if bool(_result["won"]) else -0.55
	await _over(2.8, func(t: float) -> void:
		var shift := sin(t * TAU * 1.5) * 0.35 * (1.0 - t) + sway * t * t
		mine.position = middle + Vector3(-1.18 + shift, 0, 0)
		foe.position = middle + Vector3(1.18 + shift, 0, 0)
		if _rng.randf() < 0.12 and not _skip:
			world.dust(middle + Vector3(shift, 0, 0), 1, 1.6))
	var stronger := 0 if bool(_result["won"]) else 1
	await _land(stronger, Vector3(1 if stronger == 0 else -1, 0, 0), 0.35, 0.9)


func _finish() -> void:
	var best := 0 if bool(_result["won"]) else 1
	var w := _fighter(best)
	var l := _fighter(1 - best)
	l.act = "dizzy"
	w.look_towards(l.position)
	w.act = "brace"
	eye.cut_to("close", w)
	await _wait(0.9)
	world.dust(_ground(w), 0 if _skip else 9, 3.0)
	eye.cut_to("leap", w)
	w.act = "strike"
	var from := w.position
	var way := (l.position - from).normalized()
	var to := l.position - way * 1.7
	await _over(0.95, func(t: float) -> void:
		w.position = from.lerp(to, t)
		w.position.y = sin(t * PI) * 3.0
		# Time stretches at the top of the jump.
		_tempo = 1.0 if _skip else lerpf(1.0, 0.34, smoothstep(0.22, 0.42, t) * (1.0 - smoothstep(0.62, 0.80, t)))
		_leave_trail(best))
	_tempo = 1.0
	w.position.y = 0.0
	_health[1 - best] = 0.0
	_health[best] = _left_over[best]
	_flash(l.position + Vector3(0, 0.9, 0), 1.9, 1.0)
	world.dust(l.position, 0 if _skip else 18, 4.2)
	world.excitement = 1.0
	eye.cut_to("impact", l)
	l.act = "down"
	var start := l.position
	var rest := _inside(l.position + way * 2.3)
	await _over(0.6, func(t: float) -> void:
		l.position = start.lerp(rest, 1.0 - (1.0 - t) * (1.0 - t))
		l.position.y = sin(t * PI) * 0.9)
	l.position.y = 0.0
	await _wait(0.5)
	w.act = "cheer"
	w.look_towards(w.position + Vector3(0, 0, 5))
	_cheering = true
	eye.cut_to("hero", w)
	await _wait(1.4)


func _hurt(i: int, share: float) -> void:
	# Never below what the finish will leave them with, so the bars tell no lies.
	_health[i] = maxf(_health[i] - share * (1.0 - _left_over[i]) * 0.9, maxf(_left_over[i], 0.10))


func _ground(f: ArenaFighter) -> Vector3:
	return Vector3(f.position.x, 0, f.position.z)


func _inside(p: Vector3) -> Vector3:
	return p.limit_length(ArenaWorld.RING - 2.4)


## How high each creature springs when it rushes in.
func _spring(who: int) -> float:
	return {"cinder": 1.5, "tidecoil": 1.0}.get(_kind, 0.15) if who == 0 else 0.25


func _leave_trail(who: int) -> void:
	if _skip:
		return
	if who == 0 and TRAILS.has(_kind):
		world.trail(mine.position, TRAILS[_kind][0], TRAILS[_kind][1])
	elif Engine.get_process_frames() % 3 == 0:
		world.dust(_ground(_fighter(who)), 1, 1.2)


func _flash(p: Vector3, power: float, jolt: float) -> void:
	if _skip:
		return
	world.burst(p, power)
	eye.shake(jolt)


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
		v.add_child(l)
		_name_labels.append(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 15)
		bar.fill_mode = ProgressBar.FILL_BEGIN_TO_END if i == 0 else ProgressBar.FILL_END_TO_BEGIN
		for part in [["background", Color(0.09, 0.06, 0.035)], ["fill", Color(0.46, 0.68, 0.30) if i == 0 else Color(0.80, 0.36, 0.20)]]:
			var box := StyleBoxFlat.new()
			box.bg_color = part[1]
			box.border_color = UiSkin.BRONZE.darkened(0.25)
			box.set_border_width_all(1)
			bar.add_theme_stylebox_override(part[0], box)
		v.add_child(bar)
		_bars.append(bar)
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
	_call.offset_bottom = -34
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


func _say(text: String, who: Node3D) -> void:
	if _skip:
		return
	_words.text = text
	_words.reset_size()
	_words_at = who
	_words_time = 0.9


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
	for line in [[str(_result["headline"]), 27, CREAM, true], ["%s: %s" % [_names[0], str(_result["order_note"])], 17, UiSkin.TEXT, false]]:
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
		if key in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
			skip()
	elif key == KEY_ESCAPE:
		leave()
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		_again()
