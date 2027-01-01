class_name RivalRig
extends CreatureRig
## The beasts you meet in the Cups: a broad, tusked brawler with a shaggy mane.
## Each rival has its own colours and size.

const LOOKS := {
	"Moss": [Color(0.33, 0.43, 0.22), Color(0.52, 0.62, 0.28), Color(0.46, 0.38, 0.27), 1.0],
	"Grit": [Color(0.55, 0.47, 0.36), Color(0.72, 0.50, 0.26), Color(0.40, 0.37, 0.35), 1.08],
	"Craglord": [Color(0.27, 0.27, 0.33), Color(0.60, 0.24, 0.18), Color(0.50, 0.50, 0.54), 1.22],
}


func _build_other() -> void:
	var look: Array = LOOKS.get(species_kind, LOOKS["Moss"])
	var hide := mats.cel("rival_hide", look[0], 0.052, 0.10)
	var mane := mats.cel("rival_mane", look[1], 0.046, 0.12)
	var stone := mats.cel("rival_stone", look[2], 0.046, 0.10)
	var tusk := mats.cel("rival_tusk", Color(0.90, 0.84, 0.68), 0.032, 0.05)
	var eye := mats.cel("rival_eye", Color(0.95, 0.30, 0.14), 0.012, 0.0, 0.0, Color(1.0, 0.25, 0.08), 1.5)
	scale *= float(look[3])

	# High shoulders sloping to low hips.
	_part(body_root, _sphere(0.60), hide, Vector3(0, 0.84, 0.16), Vector3(12, 0, 0), Vector3(1.06, 0.92, 1.06))
	_part(body_root, _sphere(0.46), hide, Vector3(0, 0.66, -0.44), Vector3.ZERO, Vector3(0.96, 0.90, 1.10))
	for m in [[0.0, 1.34, 0.10, 0.30], [-0.32, 1.20, 0.16, 0.26], [0.32, 1.20, 0.16, 0.26], [0.0, 1.20, -0.26, 0.25], [-0.46, 0.96, 0.30, 0.22], [0.46, 0.96, 0.30, 0.22]]:
		_part(body_root, _sphere(m[3]), mane, Vector3(m[0], m[1], m[2]), Vector3(20, 0, 0), Vector3(1.0, 0.85, 1.15))
	for s in [-1.0, 1.0]:
		_part(body_root, _box(Vector3(0.30, 0.34, 0.44)), stone, Vector3(s * 0.60, 1.02, 0.12), Vector3(0, 0, s * -16))

	head_node = Node3D.new()
	head_node.position = Vector3(0, 0.86, 0.74)
	body_root.add_child(head_node)
	_part(head_node, _sphere(0.36), hide, Vector3(0, 0, 0.06), Vector3.ZERO, Vector3(1.02, 0.90, 1.05))
	_part(head_node, _box(Vector3(0.46, 0.24, 0.34)), stone, Vector3(0, -0.12, 0.32))
	_part(head_node, _box(Vector3(0.62, 0.12, 0.26)), mane, Vector3(0, 0.20, 0.26), Vector3(14, 0, 0))
	for s in [-1.0, 1.0]:
		_part(head_node, _sphere(0.065), eye, Vector3(s * 0.19, 0.07, 0.36))
		_part(head_node, _cyl(0.015, 0.075, 0.42), tusk, Vector3(s * 0.25, 0.0, 0.48), Vector3(24, 0, s * -14))
		_part(head_node, _cyl(0.03, 0.12, 0.24), hide, Vector3(s * 0.30, 0.30, -0.04), Vector3(0, 0, s * -36))

	for o in [Vector3(-0.44, 0.38, 0.36), Vector3(0.44, 0.38, 0.36), Vector3(-0.34, 0.34, -0.54), Vector3(0.34, 0.34, -0.54)]:
		var leg := Node3D.new()
		leg.position = o
		body_root.add_child(leg)
		_part(leg, _cyl(0.20, 0.17, 0.68), hide, Vector3(0, -0.02, 0))
		_part(leg, _box(Vector3(0.34, 0.15, 0.40)), stone, Vector3(0, -0.30, 0.06))
		legs.append(leg)

	tail_node = Node3D.new()
	tail_node.position = Vector3(0, 0.72, -0.86)
	body_root.add_child(tail_node)
	_part(tail_node, _sphere(0.17), mane, Vector3(0, 0.04, -0.08))
