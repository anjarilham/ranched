class_name BarnChickShape
extends RefCounted
## The Barn chick: as round as an egg and afraid of nothing. A basic creature: no
## ornaments, so it has no GIFT and passes on only its colours. Faces +z, feet at
## y = 0. After a change, run tools/bake_creatures.gd.

const MAIN := Color(1.0, 0.82, 0.30)
const SECOND := Color(1.0, 0.95, 0.76)
const ACCENT := Color(0.97, 0.50, 0.14)
const PALETTE := [MAIN, SECOND, ACCENT]

const PLAN := {
	"clean": true, "nod": 0.25, "hops": true,
	"nature": {"slant": 0.40, "brow": 0.05}, "down": [1.42, 0.52],
	"top": {"bone": "head", "at": Vector3(0, 1.290, 0.02), "size": 0.62, "tilt": 0.0},
	"juggles_at": Vector3(0.72, 1.10, 0.20), "toss": 1.3,
}


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.34, 0)], ["head", 0, Vector3(0, 0.84, 0)], ["jaw", 1, Vector3(0, 0.985, 0.33)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["step_" + side, 0, Vector3(s * 0.17, 0.34, 0.02)])
		b.append(["arm_%s_0" % side, 0, Vector3(s * 0.41, 0.90, -0.02)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.56, 0.52, 0.0)])
	DrawnFace.add_bones(b, 1, Vector3(0.155, 1.09, 0.35), Vector3(0.155, 1.19, 0.29))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.ball("body", Vector3(0, 0.72, 0), Vector3(0.46, 0.46, 0.44), MAIN, 0.08)
	c.ball("head", Vector3(0, 0.98, 0.04), Vector3(0.37, 0.34, 0.35), MAIN, 0.10)
	c.ball("body", Vector3(0, 0.70, -0.45), Vector3(0.14, 0.085, 0.17), MAIN, 0.05, Vector3(32, 0, 0))
	c.paint_as(2)
	c.ball("body", Vector3(0, 0.58, 0.13), Vector3(0.35, 0.32, 0.34), SECOND, 0.04)
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		c.paint_as(1)
		c.ball("arm_%s_0" % side, Vector3(s * 0.475, 0.72, -0.03), Vector3(0.080, 0.235, 0.20), MAIN.darkened(0.10), 0.02, Vector3(14, 0, s * 16))
		c.paint_as(3)
		c.limb("step_" + side, Vector3(s * 0.17, 0.34, 0.02), Vector3(s * 0.18, 0.06, 0.02), 0.048, 0.042, ACCENT, 0.02).leg = 1.0
		for t in [-1.0, 0.0, 1.0]:
			c.limb("step_" + side, Vector3(s * 0.18, 0.045, 0.03), Vector3(s * 0.18 + t * 0.085, 0.036, 0.20 - absf(t) * 0.035), 0.042, 0.032, ACCENT, 0.025).leg = 1.0
	c.paint_as(3)
	c.spike("head", [Vector3(0, 1.015, 0.34), Vector3(0, 1.005, 0.44), Vector3(0, 0.968, 0.55)], [0.088, 0.064, 0.006], ACCENT, ACCENT.lightened(0.12), 12, Sculpt.PLATE)
	c.spike("jaw", [Vector3(0, 0.970, 0.33), Vector3(0, 0.955, 0.42), Vector3(0, 0.945, 0.49)], [0.062, 0.044, 0.006], ACCENT.darkened(0.14), ACCENT.darkened(0.06), 10, Sculpt.PLATE)
	c.paint_as(0)
	DrawnFace.cheeks(c, "head", 0.230, 0.985, 0.046, Color(1.0, 0.54, 0.38))
	DrawnFace.eyes(c, 0.155, 1.09, 0.044, 0.40)
	DrawnFace.brows(c, 0.155, 1.185, 0.042, 0.017, ACCENT.darkened(0.45), 3, 0.10)
	return c
