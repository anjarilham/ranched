extends SceneTree
## Turns the sculpted creatures into mesh files. Run it after changing a shape.
## godot --headless --path . -s tools/bake_creatures.gd -- [name]

const SHAPES := {
	"bramble": preload("res://scripts/creatures/bramble_shape.gd"),
	"cinder": preload("res://scripts/creatures/cinder_shape.gd"),
	"tidecoil": preload("res://scripts/creatures/tidecoil_shape.gd"),
	"lantern_fox": preload("res://scripts/creatures/lantern_fox_shape.gd"),
	"drum_hopper": preload("res://scripts/creatures/drum_hopper_shape.gd"),
	"juggler_octopus": preload("res://scripts/creatures/juggler_octopus_shape.gd"),
	"cottage_crab": preload("res://scripts/creatures/cottage_crab_shape.gd"),
	"grumble_cloud": preload("res://scripts/creatures/grumble_cloud_shape.gd"),
	"dough_pup": preload("res://scripts/creatures/dough_pup_shape.gd"),
	"little_raptor": preload("res://scripts/creatures/little_raptor_shape.gd"),
	"barn_chick": preload("res://scripts/creatures/barn_chick_shape.gd"),
	"pond_frog": preload("res://scripts/creatures/pond_frog_shape.gd"),
	"boxing_hare": preload("res://scripts/creatures/boxing_hare_shape.gd"),
	"blossom_tree": preload("res://scripts/creatures/blossom_tree_shape.gd"),
	"story_book": preload("res://scripts/creatures/story_book_shape.gd"),
	"tea_pot": preload("res://scripts/creatures/tea_pot_shape.gd"),
	"treasure_chest": preload("res://scripts/creatures/treasure_chest_shape.gd"),
	"grandfather_clock": preload("res://scripts/creatures/grandfather_clock_shape.gd"),
	"fuse_ferret": preload("res://scripts/creatures/fuse_ferret_shape.gd"),
	"reef_hood": preload("res://scripts/creatures/reef_hood_shape.gd"),
	"tub_noodle": preload("res://scripts/creatures/tub_noodle_shape.gd"),
}


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for kind in SHAPES:
		if only.size() > 0 and not kind in only:
			continue
		var began := Time.get_ticks_msec()
		_save(kind, SHAPES[kind].sculpt(), began)
		# The part it passes on when creatures are combined.
		if SHAPES[kind].get_script_constant_map().has("GIFT"):
			_save(kind + "_gift", SHAPES[kind].gift(), Time.get_ticks_msec())
	quit()


func _save(title: String, clay: Sculpt, began: int) -> void:
	var mesh := clay.bake()
	var stray := 0
	for p: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		stray += 0 if p.is_finite() and p.length() < 3.0 else 1
	if stray > 0:
		push_error("%s has %d points far off: something missed the skin" % [title, stray])
	var path := "%s%s.res" % [SculptedBody.FOLDER, title]
	var saved := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d points, %d triangles, %.1f s, %s" % [title, mesh.surface_get_array_len(0), mesh.surface_get_array_index_len(0) / 3, (Time.get_ticks_msec() - began) / 1000.0, error_string(saved)])
