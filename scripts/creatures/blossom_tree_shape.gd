class_name BlossomTreeShape
extends RefCounted
## The Blossom tree: a small tree that got up and walked. Its pink crown tells it
## apart from the trees that stay where they are. A basic creature: no GIFT, so it
## passes on only its colours. Faces +z, feet at y = 0. After a change, run
## tools/bake_creatures.gd.

const MAIN := Color(0.97, 0.60, 0.72)
const SECOND := Color(0.78, 0.56, 0.38)
const ACCENT := Color(0.42, 0.66, 0.28)
const PALETTE := [MAIN, SECOND, ACCENT]

const PLAN := {
	"clean": true, "tall": 2.25, "nod": 0.22, "tail": "up",
	"nature": {"lid": 0.10, "smile": 0.35, "brow": 0.15}, "down": [1.42, 0.50],
	"top": {"bone": "tail_0", "at": Vector3(0, 1.960, 0.0), "size": 0.74, "tilt": 0.0},
	"juggles_at": Vector3(0.76, 0.86, 0.36), "toss": 1.6,
}


static func bones() -> Array:
	# The crown hangs on a tail bone: that makes it sway.
	var b := [["body", -1, Vector3(0, 0.26, 0)], ["head", 0, Vector3(0, 0.46, 0)], ["tail_0", 1, Vector3(0, 1.02, 0)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["step_" + side, 0, Vector3(s * 0.15, 0.28, 0.0)])
		b.append(["arm_%s_0" % side, 1, Vector3(s * 0.22, 0.66, 0.02)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.66, 0.84, 0.18)])
	DrawnFace.add_bones(b, 1, Vector3(0.105, 0.885, 0.20), Vector3(0.110, 0.975, 0.18), Vector3(0, 0.690, 0.255), Vector3(0, 0.580, 0.265))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(2)
	c.limb("body", Vector3(0, 0.27, 0), Vector3(0, 0.46, 0), 0.275, 0.265, SECOND, 0.06)
	c.limb("head", Vector3(0, 0.46, 0), Vector3(0, 1.10, 0), 0.265, 0.210, SECOND, 0.06)
	# A broken twig for a nose.
	c.limb("head", Vector3(0, 0.790, 0.20), Vector3(0, 0.805, 0.315), 0.044, 0.036, SECOND.lightened(0.10), 0.02)
	c.paint_as(1)
	# High and far back in front, or its shadow hides the face.
	for q in [[0.0, 1.46, -0.04, 0.42], [-0.40, 1.36, -0.02, 0.24], [0.41, 1.40, -0.04, 0.23], [0.19, 1.43, 0.24, 0.20], [-0.17, 1.50, 0.25, 0.20],
			[-0.27, 1.66, 0.04, 0.22], [0.28, 1.64, 0.02, 0.22], [0.02, 1.77, -0.02, 0.22], [0.02, 1.68, 0.20, 0.17],
			[0.24, 1.38, -0.32, 0.24], [-0.22, 1.44, -0.34, 0.24]]:
		c.ball("tail_0", Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.94, q[3]), MAIN, 0.014)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	c.paint_as(0)
	DrawnFace.cheeks(c, "head", 0.165, 0.765, 0.038, Color(0.98, 0.55, 0.45))
	DrawnFace.mouth(c, "head", 0.690, 0.095)
	DrawnFace.eyes(c, 0.105, 0.885, 0.046, 0.35)
	DrawnFace.brows(c, 0.108, 0.975, 0.036, 0.018, ACCENT.darkened(0.25), 3)
	return c


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	c.paint_as(2)
	c.limb("step_" + side, Vector3(s * 0.15, 0.27, 0.0), Vector3(s * 0.19, 0.11, 0.03), 0.145, 0.120, SECOND, 0.05).leg = 1.0
	# Roots for toes.
	for t in [-1.0, 0.0, 1.0]:
		c.limb("step_" + side, Vector3(s * 0.19, 0.095, 0.03), Vector3(s * 0.22 + t * 0.125, 0.042, 0.225 - absf(t) * 0.065), 0.072, 0.036, SECOND, 0.03).leg = 1.0
	c.limb("step_" + side, Vector3(s * 0.19, 0.095, 0.0), Vector3(s * 0.24, 0.042, -0.17), 0.072, 0.036, SECOND, 0.03).leg = 1.0
	var arm := "arm_%s_0" % side
	c.limb(arm, Vector3(s * 0.20, 0.66, 0.02), Vector3(s * 0.48, 0.67, 0.10), 0.068, 0.050, SECOND, 0.04)
	c.limb(arm, Vector3(s * 0.48, 0.67, 0.10), Vector3(s * 0.62, 0.82, 0.17), 0.050, 0.040, SECOND, 0.02)
	c.limb(arm, Vector3(s * 0.50, 0.69, 0.11), Vector3(s * 0.67, 0.68, 0.18), 0.036, 0.028, SECOND, 0.02)
	c.paint_as(3)
	c.ball(arm, Vector3(s * 0.65, 0.875, 0.185), Vector3(0.095, 0.085, 0.090), ACCENT, 0.015)
	c.ball(arm, Vector3(s * 0.715, 0.685, 0.200), Vector3(0.060, 0.050, 0.056), ACCENT, 0.015)
