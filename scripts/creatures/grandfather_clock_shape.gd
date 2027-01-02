class_name GrandfatherClockShape
extends RefCounted
## The Grandfather clock: tall, dignified and never late. The hands on its dial are
## its moustache. A basic creature: no GIFT, so it passes on only its colours.
## Faces +z, feet at y = 0. After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.50, 0.20, 0.28)
const SECOND := Color(0.97, 0.91, 0.76)
const ACCENT := Color(0.90, 0.66, 0.26)
const PALETTE := [MAIN, SECOND, ACCENT]

const PLAN := {
	"clean": true, "nod": 0.22, "tall": 2.05,
	"nature": {"lid": 0.12, "slant": -0.10, "brow": -0.10}, "down": [1.42, 0.42],
	"top": {"bone": "head", "at": Vector3(0, 1.810, 0.0), "size": 0.66, "tilt": 0.0},
	"juggles_at": Vector3(0.62, 1.00, 0.36), "toss": 1.7,
}


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.20, 0)], ["head", 0, Vector3(0, 0.24, 0)], ["pendulum", 1, Vector3(0, 0.970, 0.175)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["whisk_" + side, 1, Vector3(s * 0.02, 1.300, 0.28)])
		b.append(["step_" + side, 0, Vector3(s * 0.17, 0.24, 0.0)])
		b.append(["arm_%s_0" % side, 1, Vector3(s * 0.21, 0.84, 0.03)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.46, 0.76, 0.28)])
	DrawnFace.add_bones(b, 1, Vector3(0.105, 1.435, 0.26), Vector3(0.108, 1.515, 0.25), Vector3(0, 1.225, 0.265), Vector3(0, 1.125, 0.24))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.box("head", Vector3(0, 0.355, 0), Vector3(0.290, 0.165, 0.205), 0.030, MAIN, 0.010)
	c.box("head", Vector3(0, 0.765, 0), Vector3(0.215, 0.300, 0.150), 0.025, MAIN, 0.015)
	c.box("head", Vector3(0, 1.350, 0), Vector3(0.335, 0.315, 0.205), 0.035, MAIN, 0.015)
	c.box("head", Vector3(0, 1.035, 0), Vector3(0.290, 0.030, 0.185), 0.020, MAIN.darkened(0.15), 0.008)
	c.box("head", Vector3(0, 1.680, 0), Vector3(0.375, 0.036, 0.240), 0.022, MAIN.darkened(0.15), 0.008)
	# A rounded crest on top.
	c.box("head", Vector3(0, 1.735, 0), Vector3(0.230, 0.070, 0.120), 0.065, MAIN, 0.012)
	c.paint_as(3)
	c.ball("head", Vector3(0, 1.350, 0.195), Vector3(0.290, 0.290, 0.042), ACCENT, 0.004)
	c.paint_as(2)
	c.ball("head", Vector3(0, 1.350, 0.208), Vector3(0.258, 0.258, 0.074), SECOND, 0.004)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	c.paint_as(0)
	# A dark window with the pendulum behind it.
	c.block("head", Vector3(0, 0.775, 0.149), Vector3(0.135, 0.225, 0.006), Color(0.17, 0.08, 0.11))
	c.paint_as(3)
	c.block("pendulum", Vector3(0, 0.820, 0.166), Vector3(0.010, 0.150, 0.006), ACCENT)
	c.orb("pendulum", Vector3(0, 0.650, 0.170), Vector3(0.062, 0.062, 0.018), ACCENT, Sculpt.PLATE)
	# Four strokes are enough: twelve are too busy around a face.
	c.paint_as(0)
	for i in range(4):
		var a := TAU * i / 4.0
		var at: Vector3 = c.face_at(sin(a) * 0.222, 1.350 + cos(a) * 0.222)[0]
		c.block("head", at, Vector3(0.011, 0.024, 0.006), DrawnFace.INK, Vector3(0, 0, -rad_to_deg(a)))
	c.paint_as(3)
	var nose: Vector3 = c.face_at(0, 1.345)[0]
	c.orb("head", nose, Vector3(0.036, 0.036, 0.030), ACCENT, Sculpt.PLATE)
	c.paint_as(0)
	for s in [-1.0, 1.0]:
		var points := []
		for q in [[0.014, 1.305], [0.075, 1.288], [0.135, 1.292], [0.178, 1.325]]:
			points.append(c.face_at(s * q[0], q[1])[0] + Vector3(0, 0, 0.008))
		c.spike("whisk_l" if s < 0.0 else "whisk_r", points, [0.016, 0.030, 0.022, 0.003], DrawnFace.INK.lightened(0.10), DrawnFace.INK.lightened(0.10), 8, Sculpt.PLATE)
	DrawnFace.mouth(c, "head", 1.225, 0.075)
	DrawnFace.eyes(c, 0.105, 1.435, 0.038, 0.0)
	DrawnFace.brows(c, 0.108, 1.515, 0.038, 0.020, MAIN.darkened(0.30), 1, -0.15)
	return c


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	c.paint_as(3)
	c.limb("step_" + side, Vector3(s * 0.17, 0.24, 0.0), Vector3(s * 0.18, 0.09, 0.01), 0.066, 0.060, ACCENT, 0.02).leg = 1.0
	c.ball("step_" + side, Vector3(s * 0.185, 0.066, 0.06), Vector3(0.105, 0.066, 0.160), ACCENT, 0.02).leg = 1.0
	c.paint_as(1)
	c.limb("arm_%s_0" % side, Vector3(s * 0.21, 0.84, 0.03), Vector3(s * 0.40, 0.70, 0.10), 0.055, 0.046, MAIN, 0.02)
	c.limb("arm_%s_0" % side, Vector3(s * 0.40, 0.70, 0.10), Vector3(s * 0.45, 0.74, 0.22), 0.046, 0.044, MAIN, 0.02)
	c.paint_as(3)
	c.ball("arm_%s_0" % side, Vector3(s * 0.46, 0.765, 0.265), Vector3(0.076, 0.076, 0.076), ACCENT, 0.015)
