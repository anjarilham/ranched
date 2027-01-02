class_name LittleRaptorShape
extends RefCounted
## The Little raptor: a small hunter, all legs, tail and appetite. A basic
## creature: no ornaments, so it has no GIFT and passes on only its colours.
## Faces +z, feet at y = 0. After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.84, 0.43, 0.20)
const SECOND := Color(0.98, 0.86, 0.60)
const ACCENT := Color(0.38, 0.17, 0.17)
const PALETTE := [MAIN, SECOND, ACCENT]

const PLAN := {
	"clean": true, "nod": 0.45, "tail": "floor",
	"nature": {"slant": 0.45, "brow": -0.25}, "down": [1.42, 0.30],
	"top": {"bone": "body", "at": Vector3(0, 1.00, -0.20), "size": 0.70, "tilt": 0.0},
	# Low, or the balls would hide its face.
	"juggles_at": Vector3(0.50, 0.84, 0.46), "toss": 0.45,
}
const TAIL := [Vector3(0, 0.82, -0.36), Vector3(0, 0.83, -0.64), Vector3(0, 0.88, -0.90), Vector3(0, 0.98, -1.14)]


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.80, -0.10)], ["head", 0, Vector3(0, 0.98, 0.18)], ["jaw", 1, Vector3(0, 1.245, 0.42)]]
	for j in range(3):
		b.append(["tail_%d" % j, 0 if j == 0 else b.size() - 1, TAIL[j]])
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["step_" + side, 0, Vector3(s * 0.19, 0.74, -0.14)])
		b.append(["shank_" + side, b.size() - 1, Vector3(s * 0.20, 0.50, -0.02)])
		b.append(["arm_%s_0" % side, 0, Vector3(s * 0.17, 0.87, 0.14)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.19, 0.78, 0.42)])
	DrawnFace.add_bones(b, 1, Vector3(0.125, 1.390, 0.50), Vector3(0.104, 1.440, 0.50))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.ball("body", Vector3(0, 0.80, -0.12), Vector3(0.20, 0.21, 0.36), MAIN, 0.08)
	c.limb("body", Vector3(0, 0.88, 0.10), Vector3(0, 1.00, 0.20), 0.165, 0.150, MAIN, 0.06)
	c.limb("head", Vector3(0, 1.00, 0.20), Vector3(0, 1.26, 0.28), 0.150, 0.130, MAIN, 0.06)
	c.ball("head", Vector3(0, 1.345, 0.36), Vector3(0.190, 0.165, 0.21), MAIN, 0.05)
	c.limb("head", Vector3(0, 1.325, 0.46), Vector3(0, 1.295, 0.74), 0.115, 0.078, MAIN, 0.05)
	for j in range(3):
		c.paint_as(1 if j < 2 else 3)
		c.limb("tail_%d" % j, TAIL[j], TAIL[j + 1], [0.155, 0.112, 0.070][j], [0.112, 0.070, 0.030][j], MAIN if j < 2 else ACCENT, 0.05)
	c.paint_as(2)
	c.ball("body", Vector3(0, 0.735, -0.02), Vector3(0.145, 0.165, 0.29), SECOND, 0.03)
	c.limb("jaw", Vector3(0, 1.212, 0.42), Vector3(0, 1.198, 0.69), 0.074, 0.052, SECOND, 0.014)
	c.paint_as(0)
	# A slit between the jaws, dark inside.
	var mouth := c.box("head", Vector3(0, 1.242, 0.66), Vector3(0.110, 0.008, 0.170), 0.006, Color(0.48, 0.09, 0.11), 0.010, Vector3(2, 0, 0))
	mouth.cut = true
	mouth.kind = Sculpt.WET
	c.orb("head", Vector3(0, 1.250, 0.54), Vector3(0.062, 0.030, 0.110), Color(0.15, 0.03, 0.06), Sculpt.WET)
	c.orb("jaw", Vector3(0, 1.232, 0.62), Vector3(0.032, 0.014, 0.075), Color(0.90, 0.42, 0.44), Sculpt.WET)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	for b in c.blobs:
		if b.bone in [1, 2]:
			b.soft = 0.020
	c.paint_as(3)
	for k in range(5):
		var z := -0.02 - k * 0.14
		c.spot("body" if k < 3 else "tail_0", Vector3(0, 3.0, z), Vector3(0, 0.8, z), Vector2(0.120 - k * 0.013, 0.030), ACCENT)
	var tooth := Color(1.0, 0.97, 0.88)
	c.paint_as(0)
	for s in [-1.0, 1.0]:
		for k in range(3):
			var at := Vector3(s * (0.044 + k * 0.016), 1.258, 0.775 - k * 0.065)
			c.spike("head", [at, at + Vector3(s * 0.004, -0.048 + k * 0.010, 0)], [0.015, 0.002], tooth, tooth, 6, Sculpt.PLATE)
		c.orb("head", c.face_at(s * 0.034, 1.325)[0], Vector3(0.012, 0.009, 0.010), DrawnFace.INK, Sculpt.WET)
	DrawnFace.eyes(c, 0.125, 1.390, 0.036, 0.75)
	DrawnFace.brows(c, 0.104, 1.440, 0.030, 0.016, ACCENT, 3, 0.20)
	return c


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	c.paint_as(1)
	c.ball("step_" + side, Vector3(s * 0.19, 0.68, -0.14), Vector3(0.115, 0.22, 0.17), MAIN, 0.05).leg = 1.0
	c.limb("shank_" + side, Vector3(s * 0.20, 0.50, -0.02), Vector3(s * 0.20, 0.29, -0.20), 0.082, 0.055, MAIN, 0.03).leg = 1.0
	c.paint_as(3)
	c.limb("shank_" + side, Vector3(s * 0.20, 0.29, -0.20), Vector3(s * 0.20, 0.07, -0.06), 0.053, 0.046, ACCENT, 0.03).leg = 1.0
	c.ball("shank_" + side, Vector3(s * 0.20, 0.050, 0.03), Vector3(0.088, 0.050, 0.15), ACCENT, 0.03).leg = 1.0
	c.paint_as(2)
	for k in [-1.0, 0.0, 1.0]:
		c.spike("shank_" + side, [Vector3(s * 0.20 + k * 0.045, 0.055, 0.14), Vector3(s * 0.20 + k * 0.060, 0.022, 0.25)], [0.024, 0.003], SECOND, SECOND, 6, Sculpt.PLATE)
	c.paint_as(1)
	c.limb("arm_%s_0" % side, Vector3(s * 0.17, 0.87, 0.14), Vector3(s * 0.225, 0.74, 0.25), 0.054, 0.042, MAIN, 0.03)
	c.paint_as(3)
	c.limb("arm_%s_0" % side, Vector3(s * 0.225, 0.74, 0.25), Vector3(s * 0.19, 0.74, 0.37), 0.040, 0.036, ACCENT, 0.02)
