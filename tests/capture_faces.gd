extends SceneTree
## Every feeling on every creature that has a face, close up, in one picture.
## Also checks that each feeling really looks different from a calm face.
## Needs a window. godot --path . -s tests/capture_faces.gd -- <folder> [creature ...]

const STAGE := Vector3(0, 300, 0)
const TILE := Vector2i(240, 190)
## Head height and distance of the camera for each.
const WHO := {"bramble": [1.42, 3.0], "lantern_fox": [1.56, 2.0], "drum_hopper": [1.64, 2.6], "juggler_octopus": [1.12, 2.3], "cottage_crab": [0.74, 2.3], "grumble_cloud": [1.20, 2.5], "cinder": [1.08, 2.4], "tidecoil": [1.62, 2.4], "dough_pup": [1.14, 2.6], "little_raptor": [1.56, 2.3], "barn_chick": [1.18, 2.5], "pond_frog": [0.96, 2.5], "boxing_hare": [1.16, 2.5], "blossom_tree": [0.95, 2.6], "story_book": [0.95, 2.8], "tea_pot": [0.74, 2.8], "treasure_chest": [0.86, 3.0], "grandfather_clock": [1.42, 2.4], "fuse_ferret": [1.26, 2.1], "reef_hood": [1.44, 2.7], "tub_noodle": [1.40, 2.5], "Moss": [1.10, 2.9]}

var _failed := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "user://faces"
	DirAccess.make_dir_recursive_absolute(dir)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in range(10):
		await process_frame
	for node in main.find_children("*", "CanvasLayer", true, false):
		node.visible = false
	var camera := Camera3D.new()
	camera.fov = 26.0
	root.add_child(camera)
	camera.make_current()
	var names: Array = CreatureFace.FEELINGS.keys()
	var columns := 6
	for kind in WHO:
		if args.size() > 1 and not kind in args:
			continue
		var rig: CreatureRig = RivalRig.new() if kind == "Moss" else CreatureRig.new()
		root.add_child(rig)
		rig.setup(kind, "", kind, main.mats, STAGE)
		if CreatureRig.SIZES.has(kind):
			rig.scale = Vector3.ONE * CreatureRig.GROWN
		rig.set_process(false)
		rig.body_root.rotation.y = deg_to_rad(20.0)
		var rows := ceili(names.size() / float(columns))
		var sheet := Image.create(TILE.x * columns, TILE.y * rows, false, Image.FORMAT_RGB8)
		var calm: Image
		for i in range(names.size()):
			rig.face.feel(names[i])
			rig.face.settle()
			camera.position = STAGE + Vector3(0, WHO[kind][0] + 0.1, WHO[kind][1] + 0.6)
			camera.look_at(STAGE + Vector3(0.1, WHO[kind][0], 0))
			# A long neck takes a moment to rise again.
			for f in range(50 if i > 0 and names[i - 1] in ["asleep", "fainted"] else 2):
				await process_frame
			rig.face.settle()
			await process_frame
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			var wide := int(shot.get_height() * TILE.x / float(TILE.y))
			shot = shot.get_region(Rect2i((shot.get_width() - wide) / 2, 0, wide, shot.get_height()))
			shot.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, TILE), Vector2i(i % columns * TILE.x, i / columns * TILE.y))
			if i == 0:
				calm = shot
			else:
				var changed := 0
				for x in range(0, TILE.x, 2):
					for y in range(0, TILE.y, 2):
						var a := calm.get_pixel(x, y)
						var b := shot.get_pixel(x, y)
						changed += 1 if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.25 else 0
				_expect(changed > 25, "%s looks %s (%d points changed)" % [kind, names[i], changed])
		_expect(sheet.save_png("%s/faces_%s.png" % [dir, kind]) == OK, "saved the faces of " + kind)
		rig.queue_free()
		await process_frame
	print("FACES failed=%d" % _failed)
	quit(0 if _failed == 0 else 1)


func _expect(ok: bool, what: String) -> void:
	_failed += 0 if ok else 1
	print(("PASS: " if ok else "FAIL: ") + what)
