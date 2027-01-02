extends Node3D

var state: GameState
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var mats: RanchMaterials
var ranch: RanchBuilder
var camera: RanchCamera
var hud: RanchHud
var city: CityScreen
var arena: ArenaScreen
var title: TitleScreen
var farewell: FarewellScreen
## Where the game is kept. Empty means it is neither loaded nor saved: so it is
## for every script that only borrows the game to check it or take pictures.
var save_path := ""
## A game is under way, so there is something worth saving.
var _playing := false
var creatures: Dictionary = {}
## Taken in while the player was in the city; they walk in once the ranch shows again.
var _newcomers: Array[String] = []

var _capture_dir: String = ""
var _capture_frames: int = 0
var _fps_samples: Array[float] = []

## The six places on the ranch. Whoever comes takes the first free one: where it
## stands at first, its stall in the barn, and its spot at a busy station.
const PLACES := [
	["bridge", "barn_left", Vector3(-1.1, 0.0, 0.6)],
	["pond", "barn_right", Vector3(1.1, 0.0, 0.6)],
	["barn_middle", "barn_middle", Vector3(0.0, 0.0, -0.9)],
	["pond_bank", "barn_front_left", Vector3(-2.1, 0.0, -0.8)],
	["west_meadow", "barn_front_right", Vector3(2.1, 0.0, -0.8)],
	["south_meadow", "barn_front", Vector3(0.0, 0.0, 2.1)],
]
## Which place each creature has, by its id.
var _places: Dictionary = {}


func _ready() -> void:
	Engine.max_fps = 60
	rng.randomize()
	if get_tree().current_scene == self and not "--capture-dir" in " ".join(OS.get_cmdline_user_args()):
		save_path = SaveFile.DEFAULT_PATH
	var saved := SaveFile.read(save_path) if save_path != "" else {"state": null, "trouble": ""}
	state = saved["state"] if saved["state"] else GameState.create_default()
	mats = RanchMaterials.new()

	_setup_environment_and_lights()

	ranch = RanchBuilder.new()
	add_child(ranch)
	ranch.build_ranch(mats)

	_spawn_creatures()

	camera = RanchCamera.new()
	add_child(camera)
	camera.current = true
	camera.view_changed.connect(_on_camera_view_changed)

	hud = RanchHud.new()
	add_child(hud)
	hud.action_requested.connect(_on_action_requested)
	hud.food_selected.connect(_on_food_selected)
	hud.monster_selected.connect(_on_monster_selected)
	hud.view_requested.connect(func(v: String) -> void: camera.set_view(v))
	hud.shuffle_toggled.connect(func() -> void: camera.toggle_shuffle())
	hud.practice_requested.connect(_on_practice_requested)
	hud.city_requested.connect(_on_city_requested)
	hud.lab_requested.connect(func() -> void: _on_city_requested("lab"))
	hud.farewell_requested.connect(func() -> void: _open_farewell(state.active_monster_id))

	city = CityScreen.new()
	add_child(city)
	city.entered.connect(func() -> void: _set_ranch_shown(false))
	city.left.connect(_on_city_left)
	city.creature_bought.connect(_on_creature_bought)
	city.waking.wake_requested.connect(_on_wake_requested)
	city.combining.combine_requested.connect(_on_combine_requested)
	get_window().files_dropped.connect(_on_files_dropped)
	city.food_selected.connect(_on_food_selected)
	city.practice_requested.connect(_on_practice_requested)

	arena = ArenaScreen.new()
	add_child(arena)
	arena.covered.connect(_on_arena_covered)
	arena.again_requested.connect(_fight_in_arena)
	arena.finished.connect(func(battle: Battle) -> void:
		state.log_practice_battle(battle)
		_save())

	farewell = FarewellScreen.new()
	add_child(farewell)
	farewell.agreed.connect(_on_farewell_agreed)
	farewell.closed.connect(_on_farewell_closed)
	farewell.lab_requested.connect(func() -> void: _on_city_requested("lab"))

	title = TitleScreen.new()
	add_child(title)
	title.resumed.connect(_on_title_left)
	title.new_game_requested.connect(_on_new_game)
	title.quit_requested.connect(_quit)

	_sync_selected_creature()
	hud.refresh(state, camera.current_view, camera.shuffle_enabled)

	_parse_capture_args()
	if save_path != "":
		_open_title(saved["state"], saved["trouble"])


func _open_title(going_on: GameState, trouble: String = "") -> void:
	hud.visible = false
	camera.resting = true
	title.open(going_on, trouble)


func _on_title_left() -> void:
	_playing = true
	hud.visible = true
	camera.resting = false
	_see_off_the_old()


func _on_new_game() -> void:
	for rig in creatures.values():
		remove_child(rig)
		rig.queue_free()
	creatures.clear()
	_places.clear()
	_newcomers.clear()
	state = GameState.create_default()
	city.forget()
	_spawn_creatures()
	_sync_selected_creature()
	camera.set_view("whole")
	_on_title_left()
	hud.refresh(state, camera.current_view, camera.shuffle_enabled)


## Called after everything the player would not want to lose.
func _save() -> void:
	if save_path != "" and _playing and not SaveFile.write(state, save_path):
		push_warning("Could not write " + save_path)
		hud.show_toast("Your ranch could not be saved! Is the disk full?", 8.0)


func _quit() -> void:
	_save()
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and state:
		_save()


func _setup_environment_and_lights() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.52, 0.36)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.82, 0.84)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.62, 0.68, 0.54)
	env.fog_depth_begin = 62.0
	env.fog_depth_end = 150.0
	env.fog_depth_curve = 1.2
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.15
	env.glow_intensity = 0.25
	env.glow_bloom = 0.0

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 48.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)


func _spawn_creatures() -> void:
	for m_id in state.monster_order:
		var home := _home_of(m_id)
		_spawn_creature(m_id, ranch.stations[home], home == "barn_middle")


func _home_of(m_id: String) -> String:
	if not _places.has(m_id):
		for i in range(PLACES.size()):
			if not _places.values().has(i):
				_places[m_id] = i
				break
	return PLACES[_places[m_id]][0]


func _spawn_creature(m_id: String, at: Vector3, sleeping: bool = false) -> CreatureRig:
	var m_data: MonsterData = state.monsters[m_id]
	var rig := CreatureRig.new()
	rig.mixed_with = m_data.mixed_with
	add_child(rig)
	rig.setup(m_id, m_data.display_name, m_data.body(), mats, at, sleeping)
	rig.activity_finished.connect(_on_creature_activity_finished)
	rig.mood = m_data.mood()
	rig.show_age(m_data.life_stage())
	creatures[m_id] = rig
	return rig


## Whoever has worked its last week says goodbye, one after the other.
func _see_off_the_old() -> void:
	var due := state.due_to_retire()
	if not due.is_empty() and not title.visible and not farewell.visible and not city.is_open() and not arena.is_open():
		_open_farewell(due[0])


func _open_farewell(monster_id: String) -> void:
	if farewell.visible or not Retirement.may_retire(state.monsters[monster_id]):
		return
	if (creatures[monster_id] as CreatureRig).is_busy():
		hud.show_toast("Wait until it is back from its work.")
		return
	hud.visible = false
	farewell.open(state.monsters[monster_id], creatures[monster_id], camera)


func _on_farewell_agreed(monster_id: String) -> void:
	var change := state.retire(monster_id)
	if not bool(change["ok"]):
		_on_farewell_closed()
		return
	_save()
	var old: CreatureRig = creatures[monster_id]
	creatures.erase(monster_id)
	_places.erase(monster_id)
	old.activity_finished.disconnect(_on_creature_activity_finished)
	old.activity_finished.connect(func(_id: String) -> void: old.queue_free())
	old.set_selected(false)
	old.mood = "happy"
	var road := _road_in()
	road.reverse()
	old.send_to_activity(_build_path(old.position, road[0]) + road.slice(1), "farewell")
	farewell.part(change["elder"], change["gift"], old)
	_sync_selected_creature()
	if change["week_advanced"]:
		hud.show_toast("Week %d begins." % state.week)


func _on_farewell_closed() -> void:
	hud.visible = true
	hud.refresh(state, camera.current_view, camera.shuffle_enabled)
	_see_off_the_old.call_deferred()


func _road_in() -> Array[Vector3]:
	var road: Array[Vector3] = []
	for p in RanchLayout.ROAD_IN:
		road.append(RanchLayout.at(p[0], p[1]))
	return road


## A newcomer comes in by the long road, and has a look at the meadow.
func _walk_in(m_id: String, behind: float) -> CreatureRig:
	var road := _road_in()
	var rig := _spawn_creature(m_id, road[0] - Vector3(behind, 0, 0))
	road.append(ranch.stations[_home_of(m_id)])
	rig.send_to_activity(road, "play")
	return rig


func _on_creature_bought(species: String) -> void:
	var deal := state.buy_creature(species)
	if bool(deal["ok"]):
		_newcomers.append(deal["monster_id"])
		_save()


func _on_wake_requested(found: Dictionary) -> void:
	var change := state.wake_creature(found)
	if bool(change["ok"]):
		_newcomers.append(change["monster_id"])
		_save()
		city.waking.show_creature(state.monsters[change["monster_id"]], change)


func _on_combine_requested(body_id: String, giver_id: String) -> void:
	var change := state.combine(body_id, giver_id)
	if not bool(change["ok"]):
		return
	for id in [body_id, giver_id]:
		# One that came today is not on the ranch yet.
		_newcomers.erase(id)
		_places.erase(id)
		if creatures.has(id):
			(creatures[id] as CreatureRig).queue_free()
			creatures.erase(id)
	_newcomers.append(change["monster_id"])
	_save()
	city.combining.show_child(state.monsters[change["monster_id"]])


## A file dropped anywhere in the game is taken to the Lab.
func _on_files_dropped(files: PackedStringArray) -> void:
	if files.is_empty() or title.visible or farewell.visible or arena.is_open():
		return
	if city.is_open():
		city.bring(files[0])
	elif _is_any_busy():
		hud.show_toast("Wait until the creatures finish walking, then bring your file again.")
	else:
		city.bring(files[0])
		_on_city_requested("lab")


func _on_city_left() -> void:
	for i in range(_newcomers.size()):
		_walk_in(_newcomers[i], i * 2.6)
	if not _newcomers.is_empty():
		var names := _newcomers.map(func(id: String) -> String: return (state.monsters[id] as MonsterData).display_name)
		hud.show_toast("%s moved in!" % ", ".join(names))
	_newcomers.clear()
	_sync_selected_creature()
	_set_ranch_shown(true)


func _sync_selected_creature() -> void:
	for m_id in creatures.keys():
		var rig: CreatureRig = creatures[m_id]
		rig.set_selected(m_id == state.active_monster_id)


func _on_monster_selected(monster_id: String) -> void:
	if state.select_monster(monster_id):
		_sync_selected_creature()
		hud.refresh(state, camera.current_view, camera.shuffle_enabled)


func _on_food_selected(food_id: String) -> void:
	if state.select_food(food_id):
		hud.refresh(state, camera.current_view, camera.shuffle_enabled)


func _on_camera_view_changed(view_name: String, shuffle_on: bool) -> void:
	if hud:
		hud.refresh(state, view_name, shuffle_on)


func _on_action_requested(action_id: String) -> void:
	if not WeekResolver.ACTIONS.has(action_id) or state.monsters.is_empty():
		return
	var target_id := state.active_monster_id
	if state.has_acted_this_week(target_id):
		var m := state.get_active_monster()
		var left := ", ".join(state.unassigned_monster_names())
		if left.is_empty():
			hud.show_toast("%s is done — waiting for teammates to finish Week %d (Enter to skip)." % [m.display_name, state.week], 3.0)
		else:
			hud.show_toast("%s already acted in Week %d. Next up: %s" % [m.display_name, state.week, left], 3.2)
		return
	if state.is_dispatched_this_week(target_id):
		var m := state.get_active_monster()
		hud.show_toast("%s is already busy with %s!" % [m.display_name, state.dispatched_action_label(target_id)], 2.6)
		return

	var ticket := state.dispatch_week_action(action_id, target_id)
	if not bool(ticket.get("ok", false)):
		return

	var station_key := str(ticket["station"])
	var target_pos := _resolve_station_pos(station_key, target_id)
	var rig: CreatureRig = creatures[target_id]
	var path := _build_path(rig.position, target_pos)
	rig.send_to_activity(path, action_id)

	_sync_selected_creature()
	hud.refresh(state, camera.current_view, camera.shuffle_enabled)


func _resolve_station_pos(station_key: String, monster_id: String) -> Vector3:
	if station_key == "barn":
		return ranch.stations[PLACES[_places[monster_id]][1]]
	var base: Vector3 = ranch.stations.get(station_key, ranch.stations["meadow"])
	return base + PLACES[_places[monster_id]][2]


func _build_path(from_pos: Vector3, to_pos: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var from_west := ranch.is_west_of_stream(from_pos)
	var to_west := ranch.is_west_of_stream(to_pos)
	if from_west and not to_west:
		pts.append(ranch.bridge_west)
		pts.append(ranch.bridge_east)
	elif (not from_west) and to_west:
		pts.append(ranch.bridge_east)
		pts.append(ranch.bridge_west)
	pts.append(to_pos)
	return pts


func _on_creature_activity_finished(monster_id: String) -> void:
	if not state.is_dispatched_this_week(monster_id):
		return
	var result := state.complete_dispatched_action(monster_id, rng)
	_sync_selected_creature()
	hud.refresh(state, camera.current_view, camera.shuffle_enabled)
	if bool(result.get("ok", false)):
		_show_feelings(monster_id, result)
		var m: MonsterData = state.monsters[monster_id]
		(creatures[monster_id] as CreatureRig).show_age(m.life_stage())
		var msg := str(result.get("log_entry", ""))
		if Retirement.may_retire(m) and not Retirement.is_due(m):
			msg += "  —  %s is an elder: %d week%s left." % [m.display_name, m.weeks_left(), "" if m.weeks_left() == 1 else "s"]
		if bool(result.get("week_advanced", false)):
			msg += "  —  All %d done! Week %d begins." % [state.monster_order.size(), state.week]
			_see_off_the_old.call_deferred()
		hud.show_toast(msg)
		_save()


## Its mood from now on, after a short reaction to how the week went.
func _show_feelings(monster_id: String, result: Dictionary) -> void:
	var rig: CreatureRig = creatures[monster_id]
	rig.mood = (state.monsters[monster_id] as MonsterData).mood()
	if bool(result.get("injured", false)):
		rig.face.react("hurt", 3.5)
	elif bool(result.get("overworked", false)):
		rig.face.react("sulky", 3.5)
	elif bool(result.get("great_week", false)) or bool(result.get("drill_leveled_up", false)):
		rig.face.react("joyful", 3.5)
	elif bool(result.get("favorite_food", false)) and str(result.get("action_id", "")) != "rest":
		rig.face.react("happy", 3.5)


func _on_practice_requested() -> void:
	if arena.is_open() or state.monsters.is_empty():
		return
	if _is_any_busy():
		hud.show_toast("Wait until the creatures finish walking before a practice fight.")
		return
	_fight_in_arena()


func _fight_in_arena() -> void:
	arena.play(state.start_practice_battle(rng), state.weeks_until_next_cup() == 0)


## The screen is dark: swap what is behind it.
func _on_arena_covered(arriving: bool) -> void:
	if city.is_open() or city.has_meta("waiting"):
		city.step_aside(arriving)
		if arriving:
			city.set_meta("waiting", true)
		else:
			city.remove_meta("waiting")
	else:
		_set_ranch_shown(not arriving)


func _on_city_requested(place: String = "") -> void:
	if _is_any_busy():
		hud.show_toast("Wait until the creatures finish walking before leaving for the city.")
		return
	city.open(state, false, place)


## The ranch rests, undrawn, while the player is in the city.
func _set_ranch_shown(shown: bool) -> void:
	for child in get_children():
		if child is Node3D:
			(child as Node3D).visible = shown
	if shown:
		camera.make_current()
	hud.visible = shown
	var mode := Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
	camera.process_mode = mode
	for rig in creatures.values():
		(rig as CreatureRig).process_mode = mode
	hud.refresh(state, camera.current_view, camera.shuffle_enabled)


func _is_any_busy() -> bool:
	for rig in creatures.values():
		if (rig as CreatureRig).is_busy():
			return true
	return false


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return

	match ke.keycode:
		KEY_1:
			_on_action_requested("might")
		KEY_2:
			_on_action_requested("agility")
		KEY_3:
			_on_action_requested("wits")
		KEY_4:
			_on_action_requested("water")
		KEY_5:
			_on_action_requested("spar")
		KEY_6:
			_on_action_requested("rest")
		KEY_7:
			_on_action_requested("play")
		KEY_F:
			var food_order := ["plain", "meat", "berries"]
			var idx := food_order.find(state.selected_food)
			_on_food_selected(food_order[(idx + 1) % food_order.size()])
		KEY_ESCAPE:
			if save_path != "":
				_save()
				_open_title(state)
		KEY_T:
			_on_city_requested()
		KEY_P:
			_on_practice_requested()
		KEY_ENTER, KEY_KP_ENTER:
			for m_id in state.monster_order:
				var rig: CreatureRig = creatures[m_id]
				if rig.is_busy():
					rig.skip_walk()
		KEY_SPACE:
			camera.set_view("whole")
		KEY_C:
			camera.cycle_view()
		KEY_V:
			camera.toggle_shuffle()


func _parse_capture_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=")
			DirAccess.make_dir_recursive_absolute(_capture_dir)
			set_process(true)


func _process(delta: float) -> void:
	if _capture_dir.is_empty():
		return
	_capture_frames += 1
	if delta > 0.0001 and _capture_frames > 10:
		_fps_samples.append(1.0 / delta)

	if _capture_frames == 40:
		hud.set_preview_action("might")
	elif _capture_frames == 45:
		_save_capture("01_whole_ranch.png")
		hud.set_preview_action("")
		camera.set_view("left", true)
	elif _capture_frames == 70:
		_save_capture("02_left_meadow_creatures.png")
		camera.set_view("right", true)
	elif _capture_frames == 95:
		_save_capture("03_right_training_grounds.png")
		camera.set_view("whole", true)
		_on_action_requested("spar")
		_on_action_requested("spar")
		_on_action_requested("water")
	elif _capture_frames == 120:
		for m_id in state.monster_order:
			var r: CreatureRig = creatures[m_id]
			if r.is_busy():
				r.skip_walk()
		state.run_practice_spar(rng)
		hud.refresh(state, camera.current_view, camera.shuffle_enabled)
	elif _capture_frames == 140:
		_save_capture("04_after_week_and_spar.png")
		var avg_fps := 0.0
		for f in _fps_samples:
			avg_fps += f
		if _fps_samples.size() > 0:
			avg_fps /= float(_fps_samples.size())
		print("LIVE_CAPTURE_DONE frames=%d avg_fps=%.1f week=%d" % [_capture_frames, avg_fps, state.week])
		get_tree().quit(0)


func _save_capture(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var full_path := _capture_dir.path_join(filename)
	img.save_png(full_path)
	print("CAPTURED %s (%dx%d)" % [full_path, img.get_width(), img.get_height()])
