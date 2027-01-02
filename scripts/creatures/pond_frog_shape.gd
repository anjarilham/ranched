class_name PondFrogShape
extends RefCounted
## The Pond frog: sits, looks, and then jumps a very long way. A basic creature: no
## ornaments, so it has no GIFT and passes on only its colours. Faces +z, feet at
## y = 0. After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.44, 0.78, 0.36)
const SECOND := Color(0.95, 0.95, 0.66)
const ACCENT := Color(0.20, 0.52, 0.32)
const PALETTE := [MAIN, SECOND, ACCENT]

const PLAN := {
	"clean": true, "nod": 0.22, "hops": true,
	"nature": {"lid": 0.10, "smile": 0.25}, "down": [1.42, 0.56],
	"top": {"bone": "body", "at": Vector3(0, 0.86, -0.16), "size": 0.78, "tilt": -14.0},
	"juggles_at": Vector3(0.62, 0.62, 0.56), "toss": 1.7,
}


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.36, -0.06)], ["head", 0, Vector3(0, 0.66, 0.02)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["step_" + side, 0, Vector3(s * 0.42, 0.34, -0.24)])
		b.append(["arm_%s_0" % side, 0, Vector3(s * 0.31, 0.43, 0.24)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.37, 0.10, 0.48)])
	DrawnFace.add_bones(b, 1, Vector3(0.255, 0.985, 0.31), Vector3(0.255, 1.065, 0.27), Vector3(0, 0.735, 0.475), Vector3(0, 0.625, 0.445))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.ball("body", Vector3(0, 0.50, -0.06), Vector3(0.44, 0.34, 0.44), MAIN, 0.08)
	c.ball("head", Vector3(0, 0.76, 0.16), Vector3(0.42, 0.24, 0.32), MAIN, 0.08)
	c.paint_as(2)
	c.ball("body", Vector3(0, 0.40, 0.10), Vector3(0.35, 0.27, 0.35), SECOND, 0.03)
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		c.paint_as(1)
		c.ball("head", Vector3(s * 0.25, 0.97, 0.20), Vector3(0.125, 0.125, 0.12), MAIN, 0.03)
		c.ball("step_" + side, Vector3(s * 0.46, 0.33, -0.18), Vector3(0.17, 0.25, 0.32), MAIN, 0.03, Vector3(-18, s * 14, 0)).leg = 1.0
		c.limb("arm_%s_0" % side, Vector3(s * 0.30, 0.43, 0.24), Vector3(s * 0.35, 0.10, 0.38), 0.088, 0.066, MAIN, 0.05).leg = 1.0
		c.paint_as(3)
		# Long feet, joined to the thigh, with round toes.
		c.limb("step_" + side, Vector3(s * 0.49, 0.10, -0.22), Vector3(s * 0.55, 0.062, 0.12), 0.085, 0.062, ACCENT, 0.03).leg = 1.0
		for t in [-1.0, 0.0, 1.0]:
			c.ball("step_" + side, Vector3(s * 0.56 + t * 0.085, 0.050, 0.215 - absf(t) * 0.04), Vector3(0.052, 0.046, 0.070), ACCENT, 0.03).leg = 1.0
			c.ball("arm_%s_0" % side, Vector3(s * 0.365 + t * 0.070, 0.046, 0.470 - absf(t) * 0.035), Vector3(0.046, 0.042, 0.062), ACCENT, 0.03).leg = 1.0
	c.paint_as(3)
	for q in [[0.18, -0.36, 0.085], [-0.16, -0.24, 0.070], [-0.04, -0.46, 0.055]]:
		c.spot("body", Vector3(q[0] * 1.5, 2.2, q[1] * 1.6), Vector3(q[0], 0.55, q[1]), Vector2(q[2], q[2] * 0.85), ACCENT)
	c.paint_as(0)
	for s in [-1.0, 1.0]:
		c.orb("head", c.face_at(s * 0.050, 0.845)[0], Vector3(0.014, 0.010, 0.010), DrawnFace.INK, Sculpt.WET)
	DrawnFace.cheeks(c, "head", 0.325, 0.735, 0.044, Color(1.0, 0.56, 0.48))
	DrawnFace.mouth(c, "head", 0.735, 0.235)
	DrawnFace.eyes(c, 0.255, 0.985, 0.052, 0.25)
	DrawnFace.brows(c, 0.255, 1.062, 0.045, 0.015, ACCENT, 3)
	return c
