class_name BoxingHareShape
extends RefCounted
## The Boxing hare: lanky, long-eared and always ready for another round. A basic
## creature: its gloves are its paws, so it has no GIFT and passes on only its
## colours. Faces +z, feet at y = 0. After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.56, 0.60, 0.70)
const SECOND := Color(0.92, 0.88, 0.80)
const ACCENT := Color(0.88, 0.17, 0.18)
const PALETTE := [MAIN, SECOND, ACCENT]

const PLAN := {
	"clean": true, "nod": 0.55, "hops": true, "boxes": true,
	"nature": {"slant": 0.35, "smile": 0.20, "brow": 0.0}, "down": [1.42, 0.44],
	"top": {"bone": "head", "at": Vector3(0, 1.345, -0.02), "size": 0.58, "tilt": 0.0},
	"juggles_at": Vector3(0.56, 0.92, 0.34), "toss": 1.5,
}


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.34, 0)], ["head", 0, Vector3(0, 0.88, 0.02)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["ear_" + side, 1, Vector3(s * 0.12, 1.29, 0.0)])
		b.append(["step_" + side, 0, Vector3(s * 0.19, 0.42, -0.01)])
		b.append(["arm_%s_0" % side, 0, Vector3(s * 0.22, 0.78, 0.04)])
		b.append(["arm_%s_1" % side, b.size() - 1, Vector3(s * 0.40, 0.60, 0.13)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.33, 0.77, 0.38)])
	DrawnFace.add_bones(b, 1, Vector3(0.130, 1.150, 0.27), Vector3(0.130, 1.235, 0.23), Vector3(0, 1.005, 0.345), Vector3(0, 0.895, 0.300))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.ball("body", Vector3(0, 0.50, -0.01), Vector3(0.235, 0.255, 0.215), MAIN, 0.07)
	c.ball("body", Vector3(0, 0.76, 0.01), Vector3(0.200, 0.200, 0.175), MAIN, 0.08)
	c.ball("head", Vector3(0, 1.10, 0.05), Vector3(0.275, 0.255, 0.255), MAIN, 0.05)
	c.paint_as(2)
	c.ball("body", Vector3(0, 0.58, 0.115), Vector3(0.165, 0.260, 0.115), SECOND, 0.02)
	c.ball("body", Vector3(0, 0.44, -0.27), Vector3(0.115, 0.115, 0.105), SECOND, 0.02)
	c.ball("head", Vector3(0, 0.995, 0.215), Vector3(0.150, 0.110, 0.130), SECOND, 0.04)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	for b in c.blobs:
		if b.bone == 1:
			b.soft = 0.030
	c.paint_as(0)
	c.orb("head", c.face_at(0, 1.072)[0], Vector3(0.036, 0.026, 0.026), Color(0.96, 0.50, 0.52), Sculpt.WET)
	DrawnFace.mouth(c, "head", 1.005, 0.080)
	DrawnFace.eyes(c, 0.130, 1.150, 0.040, 0.40)
	DrawnFace.brows(c, 0.130, 1.235, 0.040, 0.016, MAIN.darkened(0.55), 1, 0.05)
	return c


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	var ear := "ear_" + side
	c.paint_as(1)
	c.limb(ear, Vector3(s * 0.12, 1.29, 0.0), Vector3(s * 0.175, 1.56, -0.03), 0.066, 0.082, MAIN, 0.03)
	c.limb(ear, Vector3(s * 0.175, 1.56, -0.03), Vector3(s * 0.205, 1.78, -0.07), 0.082, 0.040, MAIN, 0.03)
	c.ball("step_" + side, Vector3(s * 0.20, 0.34, 0.01), Vector3(0.125, 0.190, 0.160), MAIN, 0.04).leg = 1.0
	c.limb("step_" + side, Vector3(s * 0.21, 0.24, -0.04), Vector3(s * 0.215, 0.09, -0.02), 0.078, 0.066, MAIN, 0.03).leg = 1.0
	c.limb("arm_%s_0" % side, Vector3(s * 0.22, 0.78, 0.04), Vector3(s * 0.40, 0.60, 0.13), 0.074, 0.062, MAIN, 0.03)
	c.limb("arm_%s_1" % side, Vector3(s * 0.40, 0.60, 0.13), Vector3(s * 0.355, 0.70, 0.28), 0.062, 0.058, MAIN, 0.02)
	c.paint_as(2)
	c.ball("step_" + side, Vector3(s * 0.220, 0.062, 0.13), Vector3(0.094, 0.062, 0.220), SECOND, 0.03).leg = 1.0
	c.ball(ear, Vector3(s * 0.172, 1.545, 0.040), Vector3(0.042, 0.165, 0.026), SECOND, 0.012, Vector3(-8, 0, s * -9))
	c.limb("arm_%s_1" % side, Vector3(s * 0.362, 0.685, 0.255), Vector3(s * 0.354, 0.702, 0.290), 0.084, 0.084, SECOND, 0.010)
	c.paint_as(3)
	# The glove, as round as it is red, with its thumb on the inside.
	c.ball("arm_%s_1" % side, Vector3(s * 0.325, 0.785, 0.405), Vector3(0.148, 0.152, 0.158), ACCENT, 0.012)
	c.ball("arm_%s_1" % side, Vector3(s * 0.205, 0.815, 0.385), Vector3(0.052, 0.080, 0.064), ACCENT, 0.014, Vector3(0, 0, s * 14))
