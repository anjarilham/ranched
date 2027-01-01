class_name LightBeast
extends CreatureRig
## The light four-legged creatures: slim, quick, all on the same four legs.
## They differ in proportions, head, back and tail. They face +z, like every rig.

const KINDS: Array[String] = ["ashmaw", "frost_hare", "thorn_cat", "ink_weasel"]


func _build_other() -> void:
	match species_kind:
		"frost_hare":
			_build_frost_hare()
		"thorn_cat":
			_build_thorn_cat()
		"ink_weasel":
			_build_ink_weasel()
		_:
			_build_ashmaw()


# ---------------------------------------------------------------- shared parts

## Four legs hung from the hips, so they swing from the top. `front` and `back`
## are [half the width, hip height, z, thickness].
func _legs(front: Array, back: Array, hide: Material, paw: Material, paw_size: Vector3) -> void:
	# In this order the walk moves opposite corners together.
	for l in [[-1.0, front], [1.0, front], [1.0, back], [-1.0, back]]:
		var at: Array = l[1]
		var high: float = at[1]
		var leg := Node3D.new()
		leg.position = Vector3(l[0] * float(at[0]), high, at[2])
		body_root.add_child(leg)
		_part(leg, _cyl(float(at[3]) * 1.15, float(at[3]) * 0.85, high), hide, Vector3(0, -high * 0.5, 0))
		_part(leg, _box(paw_size), paw, Vector3(0, -high + paw_size.y * 0.5, paw_size.z * 0.18))
		legs.append(leg)


func _head_at(p: Vector3) -> void:
	head_node = Node3D.new()
	head_node.position = p
	body_root.add_child(head_node)


func _tail_at(p: Vector3) -> void:
	tail_node = Node3D.new()
	tail_node.position = p
	body_root.add_child(tail_node)


func _eyes(mat: Material, at: Vector3, r: float) -> void:
	for s in [-1.0, 1.0]:
		_part(head_node, _sphere(r), mat, Vector3(s * at.x, at.y, at.z))


## A few-sided spike, for ice, thorns and plates.
func _shard(r: float, h: float, sides: int = 5) -> CylinderMesh:
	var c := _cyl(0.012, r, h)
	c.radial_segments = sides
	return c


# ---------------------------------------------------------------- the creatures

## Ashmaw: a low ambusher, mostly jaw.
func _build_ashmaw() -> void:
	var ash := mats.cel("ashmaw_hide", Color(0.47, 0.44, 0.42), 0.050, 0.10)
	var coal := mats.cel("ashmaw_coal", Color(0.17, 0.16, 0.18), 0.046, 0.08)
	var maw := mats.cel("ashmaw_maw", Color(0.80, 0.20, 0.09), 0.0, 0.0, 0.0, Color(1.0, 0.28, 0.06), 0.9)
	var tooth := mats.cel("ashmaw_tooth", Color(0.92, 0.86, 0.70), 0.022, 0.03)
	var eye := mats.cel("ashmaw_eye", Color(1.0, 0.42, 0.12), 0.012, 0.0, 0.0, Color(1.0, 0.34, 0.06), 1.8)

	_part(body_root, _sphere(0.44), ash, Vector3(0, 0.76, 0.16), Vector3(10, 0, 0), Vector3(0.92, 0.84, 1.10))
	_part(body_root, _sphere(0.34), ash, Vector3(0, 0.68, -0.42), Vector3.ZERO, Vector3(0.88, 0.84, 1.15))
	# Ridge plates, tallest over the shoulders.
	for p in [[1.16, 0.34, 0.17, 0.44], [1.22, 0.10, 0.20, 0.56], [1.12, -0.16, 0.18, 0.46], [0.98, -0.40, 0.15, 0.36], [0.84, -0.62, 0.12, 0.28]]:
		_part(body_root, _shard(p[2], p[3], 4), coal, Vector3(0, p[0], p[1]), Vector3(-28, 0, 0), Vector3(0.55, 1, 1.25))

	_head_at(Vector3(0, 0.76, 0.58))
	_part(head_node, _box(Vector3(0.50, 0.26, 0.58)), ash, Vector3(0, 0.12, 0.20), Vector3(-6, 0, 0))
	_part(head_node, _box(Vector3(0.54, 0.12, 0.30)), coal, Vector3(0, 0.27, 0.10), Vector3(10, 0, 0))
	_part(head_node, _box(Vector3(0.40, 0.20, 0.44)), maw, Vector3(0, -0.06, 0.16), Vector3(8, 0, 0))
	_part(head_node, _box(Vector3(0.56, 0.17, 0.66)), ash, Vector3(0, -0.22, 0.24), Vector3(20, 0, 0))
	for s in [-1.0, 1.0]:
		_part(head_node, _cyl(0.02, 0.065, 0.20), tooth, Vector3(s * 0.20, -0.07, 0.43), Vector3(180, 0, 0))
		_part(head_node, _cyl(0.025, 0.070, 0.20), tooth, Vector3(s * 0.20, -0.15, 0.52), Vector3(16, 0, 0))
		_part(head_node, _shard(0.11, 0.30, 4), coal, Vector3(s * 0.24, 0.34, -0.10), Vector3(-44, 0, s * -22), Vector3(1, 1, 0.6))
	_part(head_node, _cyl(0.025, 0.055, 0.14), tooth, Vector3(0, -0.20, 0.57), Vector3(16, 0, 0))
	_eyes(eye, Vector3(0.235, 0.17, 0.34), 0.065)

	_legs([0.32, 0.64, 0.30, 0.125], [0.27, 0.58, -0.46, 0.115], ash, coal, Vector3(0.25, 0.14, 0.34))
	_tail_at(Vector3(0, 0.74, -0.74))
	_part(tail_node, _cyl(0.03, 0.11, 0.62), ash, Vector3(0, -0.02, -0.24), Vector3(-98, 0, 0))


## Frost hare: the fastest, with ears of ice.
func _build_frost_hare() -> void:
	var snow := mats.cel("hare_snow", Color(0.84, 0.87, 0.88), 0.046, 0.06)
	var ice := mats.cel("hare_ice", Color(0.48, 0.74, 0.88), 0.038, 0.03, 0.0, Color(0.30, 0.60, 0.85), 0.25)
	var eye := mats.cel("hare_eye", Color(0.08, 0.10, 0.18), 0.0, 0.0)

	_part(body_root, _sphere(0.38), snow, Vector3(0, 0.74, 0.04), Vector3(-18, 0, 0), Vector3(0.86, 0.90, 1.18))
	# Haunches as big as its body: this is where the speed comes from.
	for s in [-1.0, 1.0]:
		_part(body_root, _sphere(0.30), snow, Vector3(s * 0.25, 0.60, -0.34), Vector3(-20, 0, 0), Vector3(0.72, 1.05, 1.12))
	for c in [[0.0, 0.66, 0.42, 0.13, 0.34, 0.0], [-0.15, 0.76, 0.38, 0.10, 0.26, 22.0], [0.15, 0.76, 0.38, 0.10, 0.26, -22.0]]:
		_part(body_root, _shard(c[3], c[4]), ice, Vector3(c[0], c[1], c[2]), Vector3(158, 0, c[5]))

	_head_at(Vector3(0, 1.14, 0.36))
	_part(head_node, _sphere(0.29), snow, Vector3(0, 0, 0.04), Vector3.ZERO, Vector3(0.94, 0.92, 1.10))
	_part(head_node, _sphere(0.13), snow, Vector3(0, -0.09, 0.28), Vector3.ZERO, Vector3(1.15, 0.80, 0.9))
	_part(head_node, _sphere(0.045), ice, Vector3(0, -0.02, 0.40))
	for s in [-1.0, 1.0]:
		# One long crystal: it widens from the head, then runs to a point.
		var ear := Node3D.new()
		ear.position = Vector3(s * 0.13, 0.20, -0.04)
		ear.rotation_degrees = Vector3(-14, 0, s * -15)
		ear.scale = Vector3(1, 1, 0.5)
		head_node.add_child(ear)
		for piece in [[0.17, 0.09, 0.42, 0.21], [0.13, 0.17, 0.26, 0.55], [0.012, 0.13, 0.30, 0.83]]:
			var ice_part := _cyl(piece[0], piece[1], piece[2])
			ice_part.radial_segments = 5
			_part(ear, ice_part, ice, Vector3(0, piece[3], 0))
	_eyes(eye, Vector3(0.215, 0.05, 0.20), 0.070)

	_legs([0.20, 0.60, 0.30, 0.085], [0.30, 0.44, -0.32, 0.110], snow, ice, Vector3(0.20, 0.14, 0.34))
	# Long back feet to jump from.
	for i in [2, 3]:
		_part(legs[i], _box(Vector3(0.21, 0.13, 0.34)), snow, Vector3(0, -0.37, 0.20))
	_tail_at(Vector3(0, 0.74, -0.68))
	_part(tail_node, _sphere(0.19), snow, Vector3(0, 0.04, -0.04))


## Thorn cat: a coiled spring with six thorns and two fangs.
func _build_thorn_cat() -> void:
	var fur := mats.cel("cat_fur", Color(0.22, 0.36, 0.25), 0.050, 0.09)
	var pale := mats.cel("cat_pale", Color(0.52, 0.60, 0.40), 0.036, 0.06)
	var thorn := mats.cel("cat_thorn", Color(0.72, 0.22, 0.28), 0.036, 0.05)
	var fang := mats.cel("cat_fang", Color(0.96, 0.91, 0.76), 0.022, 0.03, 0.0, Color(0.96, 0.88, 0.70), 0.30)
	var eye := mats.cel("cat_eye", Color(0.98, 0.80, 0.22), 0.012, 0.0, 0.0, Color(1.0, 0.72, 0.12), 1.4)

	_part(body_root, _sphere(0.43), fur, Vector3(0, 0.80, 0.18), Vector3.ZERO, Vector3(0.94, 0.90, 1.05))
	_part(body_root, _sphere(0.37), fur, Vector3(0, 0.76, -0.38), Vector3.ZERO, Vector3(0.88, 0.88, 1.15))
	for s in [-1.0, 1.0]:
		_part(body_root, _shard(0.13, 0.56, 6), thorn, Vector3(s * 0.25, 1.26, 0.20), Vector3(-26, 0, s * -24))
		_part(body_root, _shard(0.11, 0.44, 6), thorn, Vector3(s * 0.20, 1.18, -0.20), Vector3(-34, 0, s * -22))

	_head_at(Vector3(0, 0.96, 0.62))
	_part(head_node, _sphere(0.32), fur, Vector3(0, 0, 0.06), Vector3.ZERO, Vector3(1.06, 0.90, 0.98))
	_part(head_node, _box(Vector3(0.32, 0.18, 0.22)), pale, Vector3(0, -0.10, 0.34))
	_part(head_node, _box(Vector3(0.11, 0.07, 0.06)), thorn, Vector3(0, 0.01, 0.46))
	for s in [-1.0, 1.0]:
		_part(head_node, _shard(0.13, 0.27, 4), fur, Vector3(s * 0.22, 0.32, 0.0), Vector3(-8, 0, s * -18), Vector3(1, 1, 0.6))
		_part(head_node, _shard(0.12, 0.28, 4), pale, Vector3(s * 0.34, -0.08, 0.06), Vector3(0, 0, s * -118), Vector3(1, 1, 0.6))
		_part(head_node, _cyl(0.070, 0.016, 0.34), fang, Vector3(s * 0.13, -0.29, 0.45), Vector3(-6, 0, 0))
	_eyes(eye, Vector3(0.155, 0.08, 0.34), 0.060)

	_legs([0.29, 0.66, 0.30, 0.130], [0.27, 0.62, -0.46, 0.125], fur, pale, Vector3(0.27, 0.15, 0.33))
	# The tail curls up, with the last two thorns at its tip.
	_tail_at(Vector3(0, 0.84, -0.76))
	_part(tail_node, _cyl(0.075, 0.10, 0.46), fur, Vector3(0, 0.05, -0.18), Vector3(-72, 0, 0))
	_part(tail_node, _cyl(0.07, 0.075, 0.42), fur, Vector3(0, 0.28, -0.42), Vector3(-18, 0, 0))
	for s in [-1.0, 1.0]:
		_part(tail_node, _shard(0.10, 0.38, 6), thorn, Vector3(s * 0.11, 0.58, -0.46), Vector3(-8, 0, s * -38))


## Ink weasel: long and low, with a loaded paintbrush for a tail.
func _build_ink_weasel() -> void:
	var ink := mats.cel("weasel_ink", Color(0.25, 0.26, 0.35), 0.046, 0.06)
	var cream := mats.cel("weasel_cream", Color(0.86, 0.80, 0.64), 0.034, 0.05)
	var wet := mats.cel("weasel_wet", Color(0.22, 0.22, 0.66), 0.036, 0.0, 0.0, Color(0.16, 0.16, 0.75), 0.35)
	var brass := mats.cel("weasel_brass", Color(0.76, 0.56, 0.24), 0.030, 0.05)
	var eye := mats.cel("weasel_eye", Color(0.92, 0.92, 0.98), 0.010, 0.0, 0.0, Color(0.75, 0.78, 1.0), 0.8)

	# An arched body, one barrel after another.
	for p in [[0.52, 0.46, 0.27, -8.0], [0.60, 0.10, 0.28, 6.0], [0.60, -0.28, 0.28, 0.0], [0.50, -0.62, 0.27, 14.0]]:
		_part(body_root, _sphere(p[2]), ink, Vector3(0, p[0], p[1]), Vector3(p[3], 0, 0), Vector3(0.92, 0.88, 1.20))
	_part(body_root, _cyl(0.17, 0.23, 0.46), ink, Vector3(0, 0.76, 0.60), Vector3(22, 0, 0))
	_part(body_root, _box(Vector3(0.24, 0.50, 0.12)), cream, Vector3(0, 0.66, 0.76), Vector3(16, 0, 0))

	_head_at(Vector3(0, 1.00, 0.74))
	_part(head_node, _sphere(0.25), ink, Vector3(0, 0, 0.04), Vector3.ZERO, Vector3(1.04, 0.84, 1.12))
	_part(head_node, _box(Vector3(0.24, 0.13, 0.20)), cream, Vector3(0, -0.08, 0.26))
	_part(head_node, _sphere(0.045), ink, Vector3(0, -0.02, 0.37))
	for s in [-1.0, 1.0]:
		_part(head_node, _sphere(0.085), ink, Vector3(s * 0.20, 0.15, -0.04), Vector3.ZERO, Vector3(1, 1, 0.6))
	# A crest like a falling drop of ink.
	_part(head_node, _sphere(0.11), wet, Vector3(0, 0.25, 0.02))
	_part(head_node, _cyl(0.012, 0.095, 0.34), wet, Vector3(0, 0.38, -0.10), Vector3(-44, 0, 0))
	_eyes(eye, Vector3(0.155, 0.05, 0.22), 0.050)

	_legs([0.23, 0.36, 0.44, 0.095], [0.23, 0.36, -0.60, 0.100], ink, ink, Vector3(0.22, 0.12, 0.30))
	_tail_at(Vector3(0, 0.58, -0.86))
	_part(tail_node, _cyl(0.075, 0.11, 0.42), ink, Vector3(0, 0.07, -0.16), Vector3(-62, 0, 0))
	_part(tail_node, _cyl(0.15, 0.12, 0.17), brass, Vector3(0, 0.20, -0.38), Vector3(-56, 0, 0))
	_part(tail_node, _sphere(0.25), wet, Vector3(0, 0.35, -0.58), Vector3(-56, 0, 0), Vector3(0.90, 1.20, 0.90))
	_part(tail_node, _cyl(0.012, 0.19, 0.46), wet, Vector3(0, 0.62, -0.84), Vector3(-34, 0, 0))
	for d in [[-0.12, 0.10, -0.66, 0.065], [0.10, 0.02, -0.56, 0.050]]:
		_part(tail_node, _sphere(d[3]), wet, Vector3(d[0], d[1], d[2]), Vector3.ZERO, Vector3(0.85, 1.5, 0.85))
