class_name DoughPupShape
extends RefCounted
## The Dough pup: a puppy the size of a cart, with one dark ear. A basic creature:
## no ornaments, so it has no GIFT and passes on only its colours. Faces +z,
## feet at y = 0. After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.96, 0.79, 0.53)
const SECOND := Color(1.0, 0.95, 0.84)
const ACCENT := Color(0.50, 0.28, 0.17)
const PALETTE := [MAIN, SECOND, ACCENT]

const PLAN := {
	"clean": true,
	"nature": {"jaw": 0.16, "smile": 0.40, "brow": 0.25},
	# On its head: behind it nobody would see the part.
	"top": {"bone": "head", "at": Vector3(0, 1.265, 0.20), "size": 0.66, "tilt": 0.0},
	"down": [1.42, 0.56], "toss": 0.55,
}
const TAIL := [Vector3(0, 0.58, -0.54), Vector3(0, 0.70, -0.78), Vector3(0, 0.92, -0.86)]


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.50, 0)], ["head", 0, Vector3(0, 0.74, 0.16)], ["tail", 0, TAIL[0]], ["tail_tip", 2, TAIL[1]]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["ear_" + side, 1, Vector3(s * 0.26, 1.20, 0.20)])
		for z in [0.10, -0.44]:
			var leg := ("f" if z > 0.0 else "b") + side
			b.append(["leg_" + leg, 0, Vector3(s * 0.18, 0.42, z)])
			b.append(["shin_" + leg, b.size() - 1, Vector3(s * 0.19, 0.22, z)])
			if z > 0.0:
				b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.46, 0.24, 0.70)])
	DrawnFace.add_bones(b, 1, Vector3(0.165, 1.04, 0.52), Vector3(0.165, 1.14, 0.49), Vector3(0, 0.872, 0.645), Vector3(0, 0.765, 0.605))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.ball("body", Vector3(0, 0.51, -0.20), Vector3(0.285, 0.26, 0.42), MAIN, 0.08)
	c.ball("head", Vector3(0, 0.97, 0.24), Vector3(0.37, 0.33, 0.32), MAIN, 0.06)
	c.limb("tail", TAIL[0], TAIL[1], 0.085, 0.075, MAIN, 0.05)
	c.paint_as(2)
	c.ball("body", Vector3(0, 0.48, 0.07), Vector3(0.215, 0.235, 0.24), SECOND, 0.04)
	c.ball("head", Vector3(0, 0.870, 0.49), Vector3(0.20, 0.155, 0.16), SECOND, 0.05)
	c.limb("tail_tip", TAIL[1], TAIL[2], 0.075, 0.055, SECOND, 0.04)
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		for z in [0.10, -0.44]:
			var leg := ("f" if z > 0.0 else "b") + side
			c.paint_as(1)
			c.limb("leg_" + leg, Vector3(s * 0.18, 0.40, z), Vector3(s * 0.19, 0.22, z), 0.120, 0.100, MAIN, 0.06).leg = 1.0
			c.limb("shin_" + leg, Vector3(s * 0.19, 0.22, z), Vector3(s * 0.19, 0.12, z + 0.01), 0.100, 0.095, MAIN, 0.03).leg = 1.0
			c.paint_as(2)
			c.ball("shin_" + leg, Vector3(s * 0.195, 0.085, z + 0.05), Vector3(0.125, 0.085, 0.155), SECOND, 0.03).leg = 1.0
		# One ear is dark, the other is not.
		c.paint_as(3 if s > 0.0 else 1)
		var col := ACCENT if s > 0.0 else MAIN.darkened(0.12)
		c.limb("ear_" + side, Vector3(s * 0.26, 1.205, 0.20), Vector3(s * 0.42, 1.12, 0.22), 0.085, 0.100, col, 0.025)
		c.limb("ear_" + side, Vector3(s * 0.42, 1.12, 0.22), Vector3(s * 0.48, 0.90, 0.27), 0.100, 0.115, col, 0.025)
	for b in c.blobs:
		if b.bone == 1:
			b.soft = 0.030
	c.paint_as(0)
	c.orb("head", c.face_at(0, 0.965)[0], Vector3(0.056, 0.040, 0.034), DrawnFace.INK, Sculpt.WET)
	DrawnFace.mouth(c, "head", 0.872, 0.095)
	DrawnFace.eyes(c, 0.165, 1.04, 0.046, 0.35)
	DrawnFace.brows(c, 0.165, 1.14, 0.042, 0.016, ACCENT, 3)
	return c
