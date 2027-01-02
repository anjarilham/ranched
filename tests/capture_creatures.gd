extends SceneTree
## Lines up the sculpted creatures and the simple light ones under the ranch's own light and saves
## pictures: from the front, the side and behind, walking, each one large, and on
## the ranch. Needs a window.
## godot --path . -s tests/capture_creatures.gd -- <folder>

## High above the ranch, where nothing else is in view.
const STAGE := Vector3(0, 300, 0)
const FEW := 18

var _main: Node
var _dir := "user://creatures"
var _camera: Camera3D
var _rigs: Array[CreatureRig] = []
var _failed := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	for i in range(15):
		await process_frame
	for node in _main.find_children("*", "CanvasLayer", true, false):
		node.visible = false
	_camera = Camera3D.new()
	_camera.fov = 30.0
	root.add_child(_camera)
	_camera.make_current()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(60, 60)
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	ground.material_override = _main.mats.cel("gallery_floor", Color(0.62, 0.60, 0.42), 0.0, 0.05)
	ground.position = STAGE
	root.add_child(ground)

	for kind in CreatureRig.SCULPTED:
		_add(CreatureRig.new(), kind, _rigs.size())
	for i in range(LightBeast.KINDS.size()):
		_add(LightBeast.new(), LightBeast.KINDS[i], _rigs.size())
	for r in _rigs:
		_expect(r.legs.size() == 4 and r.head_node != null and r.tail_node != null, "%s has what the poses need" % r.species_kind)

	for i in range(CreatureRig.SCULPTED.size()):
		await _find_glare(i)
	await _look("front", 35.0, Vector3(0, 3.6, 29.0))
	await _look("side", 90.0, Vector3(0, 2.4, 29.0))
	await _look("back", 215.0, Vector3(0, 4.4, 29.0))
	for r in _rigs:
		r.set_process(false)
		for i in range(4):
			r.legs[i].rotation.x = 0.45 * (1.0 if i % 2 == 0 else -1.0)
	await _look("walk", 65.0, Vector3(0, 3.2, 29.0))
	# Each one large.
	_camera.fov = 22.0
	for r in _rigs:
		r.body_root.rotation.y = deg_to_rad(40.0)
		_camera.position = r.position + Vector3(0, 2.5, 9.0)
		_camera.look_at(r.position + Vector3(0, 1.2, 0))
		await _save("one_" + r.species_kind)
	# In the meadow, where the creatures of the ranch live.
	var home: Vector3 = _main.creatures["bramble"].position
	for r in _main.creatures.values():
		r.visible = false
	for i in range(_rigs.size()):
		_rigs[i].position = home + Vector3((i % 3 - 1) * 2.9 + (i / 3) * 1.0, 0, (i / 3) * 2.6 - 3.0)
		_rigs[i].body_root.rotation.y = deg_to_rad(20.0 + i * 9.0)
		for leg in _rigs[i].legs:
			leg.rotation.x = 0.0
	_camera.fov = 32.0
	_camera.position = home + Vector3(0.5, 6.5, 13.5)
	_camera.look_at(home + Vector3(0.5, 0.6, 0))
	await _save("ranch")
	await _sizes()
	print("CREATURES failed=%d" % _failed)
	quit(0 if _failed == 0 else 1)


## The playable ones side by side as big as they are in the game, and the rivals.
func _sizes() -> void:
	for r in _rigs:
		r.visible = false
	var x := 0.0
	var line: Array[CreatureRig] = []
	for kind in CreatureRig.SIZES.keys() + ["Moss", "Grit", "Craglord"]:
		var rig: CreatureRig = CreatureRig.new() if CreatureRig.SCULPTED.has(kind) else RivalRig.new()
		root.add_child(rig)
		rig.setup(kind, "", kind, _main.mats, STAGE)
		rig.body_root.rotation.y = 0.3
		rig.position.x = x + rig.size()
		x += rig.size() * 2.1
		line.append(rig)
	for rig in line:
		rig.position.x -= x * 0.5
	_expect(line[9].size() > line[8].size() and line[9].size() < line[5].size(), "the pup is big, but not as big as the ape")
	_expect(line[5].size() > line[0].size() * 2.0, "the ape is more than twice as big as the squirrel")
	_camera.fov = 24.0
	_camera.position = STAGE + Vector3(0, 4.0, 68.0)
	_camera.look_at(STAGE + Vector3(0, 1.3, 0))
	await _save("sizes")


## Turns a sculpted creature all the way round. A broken colour shows as a white flare.
func _find_glare(who: int) -> void:
	var worst := 0
	var proof: Image
	var rig := _rigs[who]
	# A white creature is white all over, so it is looked at in another's colours.
	var tinted := rig.species_kind == "grumble_cloud"
	if tinted:
		rig = CreatureRig.new()
		rig.mixed_with = "juggler_octopus"
		root.add_child(rig)
		rig.setup("tinted", "", "grumble_cloud", _main.mats, _rigs[who].position)
		rig.scale = Vector3.ONE * CreatureRig.GROWN
	for r in _rigs:
		r.visible = r == rig
	for turn in range(16):
		rig.body_root.rotation.y = TAU * turn / 16.0
		_camera.position = rig.position + Vector3(0, 1.8, 7.0)
		_camera.look_at(rig.position + Vector3(0, 1.2, 0))
		for i in range(2):
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		var white := 0
		for x in range(0, picture.get_width(), 2):
			for y in range(0, picture.get_height(), 2):
				var c := picture.get_pixel(x, y)
				white += 1 if minf(c.r, minf(c.g, c.b)) > 0.97 else 0
		if white > worst:
			worst = white
			proof = picture
	for r in _rigs:
		r.visible = true
	# Teeth, eyes and lit windows always shine in a few points.
	if worst >= FEW:
		proof.save_png("%s/glare_%s.png" % [_dir, rig.species_kind])
	print("  most white points from any side: %d" % worst)
	_expect(worst < FEW, "no white flares on %s from any side" % rig.species_kind)
	if tinted:
		rig.free()


func _add(rig: CreatureRig, kind: String, i: int) -> void:
	root.add_child(rig)
	rig.setup(kind, "", kind, _main.mats, STAGE + Vector3((i - (CreatureRig.SCULPTED.size() + LightBeast.KINDS.size() - 1) / 2.0) * 2.5, 0, 0))
	# Looked at closely all are the same size; the last picture shows the real ones.
	rig.scale = Vector3.ONE * CreatureRig.GROWN
	_rigs.append(rig)


func _look(title: String, turn: float, from: Vector3) -> void:
	for r in _rigs:
		r.body_root.rotation.y = deg_to_rad(turn)
	_camera.position = STAGE + from
	_camera.look_at(STAGE + Vector3(0, 0.9, 0))
	await _save(title)


func _save(title: String) -> void:
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	_expect(root.get_texture().get_image().save_png("%s/%s.png" % [_dir, title]) == OK, "saved " + title)


func _expect(ok: bool, what: String) -> void:
	_failed += 0 if ok else 1
	print(("PASS: " if ok else "FAIL: ") + what)
