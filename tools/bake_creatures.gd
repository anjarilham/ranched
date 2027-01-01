extends SceneTree
## Turns the sculpted creatures into mesh files. Run it after changing a shape.
## godot --headless --path . -s tools/bake_creatures.gd -- [name]

const SHAPES := {
	"bramble": preload("res://scripts/creatures/bramble_shape.gd"),
	"lantern_fox": preload("res://scripts/creatures/lantern_fox_shape.gd"),
	"drum_hopper": preload("res://scripts/creatures/drum_hopper_shape.gd"),
}


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for kind in SHAPES:
		if only.size() > 0 and not kind in only:
			continue
		var began := Time.get_ticks_msec()
		var mesh: ArrayMesh = SHAPES[kind].sculpt().bake()
		var path := "%s%s.res" % [SculptedBody.FOLDER, kind]
		var saved := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d points, %d triangles, %.1f s, %s" % [kind, mesh.surface_get_array_len(0), mesh.surface_get_array_index_len(0) / 3, (Time.get_ticks_msec() - began) / 1000.0, error_string(saved)])
	quit()
