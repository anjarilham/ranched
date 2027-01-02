extends SceneTree
## Every pair of creatures that can be combined, in one picture: a row for the
## body and a column for what gives its colours and its part, the plain ones on
## the diagonal. Then poses of a few, large. Also checks that each mix has its
## part and really looks different from the plain creature. Needs a window.
## It takes a while with many creatures: name some bodies and run a few windows.
## godot --path . -s tests/capture_mixes.gd -- <folder> [sheet|poses] [body ...]

const STAGE := Vector3(0, 300, 0)
const TILE := Vector2i(560, 500)
const POSES := ["idle", "run", "brace", "strike", "reel", "down", "cheer", "asleep"]

var _main: Node
var _camera: Camera3D
var _dir := "user://mixes"
var _failed := 0
var _rows := []


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	for i in range(10):
		await process_frame
	for node in _main.find_children("*", "CanvasLayer", true, false):
		node.visible = false
	_camera = Camera3D.new()
	_camera.fov = 24.0
	root.add_child(_camera)
	_camera.make_current()
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(60, 60)
	ground.material_override = _main.mats.cel("mix_floor", Color(0.58, 0.72, 0.38), 0.0, 0.04)
	ground.position = STAGE
	root.add_child(ground)
	var kinds := []
	for kind in CreatureRig.SCULPTED:
		if SpeciesCatalog.PARTS.has(kind):
			kinds.append(kind)
	_rows = kinds.filter(func(k: String) -> bool: return args.size() < 3 or k in args.slice(2))
	if args.size() < 2 or args[1] == "sheet":
		await _sheet(kinds)
	if args.size() < 2 or args[1] == "poses":
		await _poses()
	print("MIXES failed=%d" % _failed)
	quit(0 if _failed == 0 else 1)


func _sheet(kinds: Array) -> void:
	var sheet := Image.create(TILE.x * kinds.size(), TILE.y * _rows.size(), false, Image.FORMAT_RGB8)
	for line in range(_rows.size()):
		var row := kinds.find(_rows[line])
		var tiles := []
		for column in range(kinds.size()):
			var rig := CreatureRig.new()
			rig.mixed_with = "" if row == column else kinds[column]
			root.add_child(rig)
			rig.setup("mix", "", kinds[row], _main.mats, STAGE)
			rig.scale = Vector3.ONE * CreatureRig.GROWN
			rig.body_root.rotation.y = deg_to_rad(24.0)
			var body: SculptedBody = rig.body_root.find_children("*", "SculptedBody", false, false)[0]
			if row != column:
				# A basic one gives no part, and the body keeps what it has.
				var bare: bool = CreatureRig.SCULPTED[kinds[row]].PLAN.has("bare") or SpeciesCatalog.PARTS[kinds[row]] == ""
				var part: String = kinds[column] if SpeciesCatalog.PARTS[kinds[column]] != "" else "" if bare else kinds[row]
				_expect((body.gift.kind if body.gift else "") == part, "%s with %s carries the right part" % [kinds[row], kinds[column]])
			for i in range(40):
				await process_frame
			tiles.append(await _shot())
			if row == column:
				_camera.position = STAGE + Vector3(0, 1.9, 5.6)
				_camera.look_at(STAGE + Vector3(0, 0.95, 0))
				await process_frame
				await RenderingServer.frame_post_draw
				_expect(root.get_texture().get_image().save_png("%s/one_%s.png" % [_dir, kinds[row]]) == OK, "saved " + kinds[row])
			sheet.blit_rect(tiles[-1], Rect2i(Vector2i.ZERO, TILE), Vector2i(column * TILE.x, line * TILE.y))
			rig.free()
		for column in range(kinds.size()):
			if row != column:
				var changed := 0
				for x in range(0, TILE.x, 4):
					for y in range(0, TILE.y, 4):
						var a: Color = tiles[row].get_pixel(x, y)
						var b: Color = tiles[column].get_pixel(x, y)
						changed += 1 if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.25 else 0
				_expect(changed > 300, "%s with %s looks like a new creature (%d points changed)" % [kinds[row], kinds[column], changed])
	_expect(sheet.save_png(_dir + "/mixes%s.png" % ("" if OS.get_cmdline_user_args().size() < 3 else "_" + _rows[0])) == OK, "saved the mixes")


func _poses() -> void:
	var sheet := Image.create(TILE.x / 2 * POSES.size(), TILE.y / 2 * _rows.size(), false, Image.FORMAT_RGB8)
	for row in range(_rows.size()):
		for column in range(POSES.size()):
			var fighter := ArenaFighter.new()
			root.add_child(fighter)
			fighter.position = STAGE
			fighter.setup(CreatureRig.new(), _rows[row], _main.mats)
			fighter.rig.scale = Vector3.ONE * CreatureRig.GROWN
			fighter.facing = deg_to_rad(50.0)
			fighter.face_now()
			var asleep: bool = POSES[column] == "asleep"
			fighter.act = "idle" if asleep else POSES[column]
			for i in range(45):
				fighter.step(1.0 / 60.0)
				if asleep:
					fighter.rig.face.feel("asleep")
				await process_frame
			var shot: Image = await _shot()
			shot.resize(TILE.x / 2, TILE.y / 2, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, TILE / 2), Vector2i(column * TILE.x / 2, row * TILE.y / 2))
			fighter.free()
	_expect(sheet.save_png(_dir + "/poses%s.png" % ("" if OS.get_cmdline_user_args().size() < 3 else "_" + _rows[0])) == OK, "saved the poses")


func _shot() -> Image:
	_camera.position = STAGE + Vector3(0, 2.2, 7.4)
	_camera.look_at(STAGE + Vector3(0, 1.22, 0))
	await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	var wide := int(shot.get_height() * TILE.x / float(TILE.y))
	shot = shot.get_region(Rect2i((shot.get_width() - wide) / 2, 0, wide, shot.get_height()))
	shot.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
	return shot


func _expect(ok: bool, what: String) -> void:
	_failed += 0 if ok else 1
	print(("PASS: " if ok else "FAIL: ") + what)
