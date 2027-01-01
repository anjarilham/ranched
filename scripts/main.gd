extends Node3D

var state: GameState
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var mats: RanchMaterials
var ranch: RanchBuilder
var camera: RanchCamera
var hud: RanchHud
var creatures: Dictionary = {}

var _capture_dir: String = ""
var _capture_frames: int = 0
var _fps_samples: Array[float] = []

const STATION_SLOTS := {
	"bramble": Vector3(-0.85, 0.0, 0.35),
	"cinder": Vector3(0.85, 0.0, 0.35),
	"tidecoil": Vector3(0.0, 0.0, -0.75),
}

const BARN_STALLS := {
	"bramble": "barn_left",
	"tidecoil": "barn_middle",
	"cinder": "barn_right",
}


func _ready() -> void:
	Engine.max_fps = 60
	rng.randomize()
	state = GameState.create_default()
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

	_sync_selected_creature()
	hud.refresh(state, camera.current_view, camera.shuffle_enabled)

	_parse_capture_args()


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
	var starts := {
		"bramble": [ranch.stations["bridge"], false],
		"cinder": [ranch.stations["pond"], false],
		"tidecoil": [ranch.stations["barn_middle"], true],
	}
	for m_id in state.monster_order:
		var m_data: MonsterData = state.monsters[m_id]
		var rig := CreatureRig.new()
		add_child(rig)
		var start_info: Array = starts[m_id]
		rig.setup(m_id, m_data.display_name, m_id, mats, start_info[0], start_info[1])
		rig.activity_finished.connect(_on_creature_activity_finished)
		creatures[m_id] = rig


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
	if not WeekResolver.ACTIONS.has(action_id):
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

	# Immediately refresh HUD & focus next unassigned monster while this monster walks!
	_sync_selected_creature()
	hud.refresh(state, camera.current_view, camera.shuffle_enabled)


func _resolve_station_pos(station_key: String, monster_id: String) -> Vector3:
	if station_key == "barn":
		var stall_key: String = str(BARN_STALLS.get(monster_id, "barn_middle"))
		if ranch.stations.has(stall_key):
			return ranch.stations[stall_key]
		return ranch.stations.get("barn", ranch.stations["meadow"])
	var base: Vector3 = ranch.stations.get(station_key, ranch.stations["meadow"])
	var slot: Vector3 = STATION_SLOTS.get(monster_id, Vector3.ZERO)
	return base + slot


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
		var msg := str(result.get("log_entry", ""))
		if bool(result.get("week_advanced", false)):
			msg += "  —  All 3 done! Week %d begins." % state.week
		hud.show_toast(msg)


func _on_practice_requested() -> void:
	var result := state.run_practice_spar(rng)
	hud.refresh(state, camera.current_view, camera.shuffle_enabled)
	hud.show_toast("%s — %s" % [str(result["headline"]), str(result["order_note"])], 5.0)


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
		KEY_P:
			_on_practice_requested()
		KEY_ENTER, KEY_KP_ENTER:
			# Skip all currently walking/working monsters concurrently.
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
		# Show live hover preview on Might before dispatching anything.
		hud.set_preview_action("might")
	elif _capture_frames == 45:
		_save_capture("01_hud_and_preview.png")
		# Dispatch Bramble -> Sparring Ring, then show live Pair Bonus preview for Cinder on Spar!
		_on_action_requested("spar")
		hud.set_preview_action("spar")
	elif _capture_frames == 55:
		_save_capture("02_pair_preview_on_spar.png")
		# Dispatch Cinder -> Sparring Ring (Pair Bonus!) and Tidecoil -> Water Course concurrently!
		_on_action_requested("spar")
		_on_action_requested("water")
		hud.set_preview_action("")
	elif _capture_frames == 88:
		_save_capture("03_pair_spar_and_water_working.png")
		for m_id in state.monster_order:
			var r: CreatureRig = creatures[m_id]
			if r.is_busy():
				r.skip_walk()
	elif _capture_frames == 108:
		_save_capture("04_after_pair_and_water_week2.png")
		var avg_fps := 0.0
		for f in _fps_samples:
			avg_fps += f
		if _fps_samples.size() > 0:
			avg_fps /= float(_fps_samples.size())
		print("LIVE_CAPTURE_DONE frames=%d avg_fps=%.1f week=%d acted=%d dispatched=%d" % [_capture_frames, avg_fps, state.week, state.acted_count_this_week(), state.dispatched_count_this_week()])
		get_tree().quit(0)


func _save_capture(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var full_path := _capture_dir.path_join(filename)
	img.save_png(full_path)
	print("CAPTURED %s (%dx%d)" % [full_path, img.get_width(), img.get_height()])
