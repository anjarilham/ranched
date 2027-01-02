class_name GrumbleCloudShape
extends RefCounted
## The Grumble cloud: a small storm in a bad mood, with arms and legs of
## lightning. It floats, faces +z, and its toes just miss y = 0. It passes on a
## raincloud of one's own. After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.90, 0.92, 1.0)
const SECOND := Color(0.66, 0.68, 0.88)
const ACCENT := Color(1.0, 0.84, 0.20)
const PALETTE := [MAIN, SECOND, ACCENT]
const RAIN := Color(0.42, 0.68, 1.0)
const BROW := Color(0.40, 0.40, 0.64)

const PLAN := {
	"clean": true, "nod": 0.40, "hover": 0.10,
	"nature": {"slant": 0.55, "brow": -0.35, "smile": -0.45}, "down": [0.50, -0.06],
	"top": {"bone": "head", "at": Vector3(0.01, 1.325, -0.08), "size": 0.72, "tilt": 0.0},
	# It is a raincloud already, so by itself it does not wear one.
	"bare": true,
}
const GIFT := {"worn": true, "above": 0.44, "size": 1.25}
## Zigzags, widest at the shoulder: the shape of one arm, hand to the right and up.
const BOLT := [Vector2(0.00, -0.055), Vector2(0.20, 0.015), Vector2(0.175, 0.105), Vector2(0.46, 0.34), Vector2(0.125, 0.190), Vector2(0.150, 0.090), Vector2(-0.02, 0.055)]


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.80, 0)], ["head", 0, Vector3(0, 0.74, 0)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["arm_%s_0" % side, 1, Vector3(s * 0.60, 0.78, 0.02)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 1.04, 1.19, 0.06)])
		b.append(["dangle_" + side, 0, Vector3(s * 0.19, 0.56, 0.02)])
	for i in range(4):
		b.append(["drop_%d" % i, 1, Vector3([-0.42, -0.10, 0.10, 0.45][i], [0.58, 0.50, 0.50, 0.60][i], [-0.04, -0.12, 0.08, -0.06][i])])
	DrawnFace.add_bones(b, 1, Vector3(0.125, 0.92, 0.325), Vector3(0.125, 1.00, 0.32), Vector3(0, 0.79, 0.345), Vector3(0, 0.68, 0.300))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	for q in [[0, 0.90, 0, 0.36], [-0.34, 0.84, -0.02, 0.26], [0.35, 0.86, -0.03, 0.27], [-0.20, 1.14, -0.05, 0.25], [0.16, 1.20, -0.06, 0.28], [0.58, 0.78, -0.05, 0.17], [-0.56, 0.76, -0.04, 0.17], [0.05, 0.94, -0.27, 0.30], [-0.28, 0.94, -0.22, 0.20], [0.40, 1.03, -0.14, 0.17], [-0.43, 0.98, -0.10, 0.15], [0.30, 0.78, -0.27, 0.19]]:
		c.ball("head", Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], MAIN, 0.030)
	c.paint_as(2)
	for q in [[-0.26, 0.655, 0, 0.20], [0.05, 0.625, 0.01, 0.22], [0.32, 0.665, -0.02, 0.19], [0.0, 0.67, -0.22, 0.20], [-0.49, 0.67, -0.03, 0.12], [0.51, 0.69, -0.04, 0.12]]:
		c.ball("head", Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.75, q[3]), SECOND, 0.035)
	# Curls drawn on the puffs, as in an old storybook.
	for q in [[0.20, 1.24, 0.120, 1.0], [-0.24, 1.15, 0.095, -1.0], [0.41, 0.83, 0.095, 1.0], [-0.40, 0.83, 0.090, -1.0]]:
		_curl(c, q[0], q[1], q[2], q[3])
	c.paint_as(3)
	var tip := ACCENT.lightened(0.35)
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		c.slab("arm_%s_0" % side, _mirrored(BOLT, s), Transform3D(Basis.IDENTITY, Vector3(s * 0.58, 0.78, 0.02)), 0.030, ACCENT, tip)
		var leg: Array = []
		for q in [Vector2(0.065, 0.06), Vector2(-0.065, 0.06), Vector2(-0.035, -0.175), Vector2(0.045, -0.165), Vector2(0.010, -0.520), Vector2(0.140, -0.100), Vector2(0.060, -0.105)]:
			leg.append(q)
		c.slab("dangle_" + side, _mirrored(leg, s), Transform3D(Basis.IDENTITY, Vector3(s * 0.19, 0.56, 0.02)), 0.030, tip, ACCENT)
	c.paint_as(0)
	for i in range(4):
		_drop(c, i, bones()[c.bone("drop_%d" % i)][2])
	DrawnFace.cheeks(c, "head", 0.225, 0.825, 0.055, Color(1.0, 0.60, 0.66))
	DrawnFace.mouth(c, "head", 0.79, 0.085)
	DrawnFace.eyes(c, 0.125, 0.925, 0.048, 0.25)
	# They belong to slot 2: as dark against another colour as against white.
	DrawnFace.brows(c, 0.125, 1.005, 0.055, 0.022, BROW, 2, 0.10)
	return c


## Turns an outline over for the left side, still running anticlockwise.
static func _mirrored(outline: Array, s: float) -> Array:
	if s > 0.0:
		return outline
	var out := []
	for q in outline:
		out.push_front(Vector2(-q.x, q.y))
	return out


static func _curl(c: Sculpt, x: float, y: float, r: float, s: float) -> void:
	c.paint_as(2)
	var points := []
	for i in range(12):
		var t := i / 11.0
		var a := PI * (0.95 - 2.1 * t)
		var q := Vector2(cos(a) * s, sin(a)) * r * (1.0 - t * 0.62)
		points.append(c.face_at(x + q.x, y + q.y)[0])
	c.spike("head", points, [0.003, 0.011, 0.012, 0.009, 0.004], SECOND, SECOND, 6, Sculpt.PLATE)
	c.paint_as(1)


static func _drop(c: Sculpt, i: int, at: Vector3, size: float = 1.0) -> void:
	c.spike("drop_%d" % i, [at, at + Vector3(0, 0.040, 0) * size, at + Vector3(0, 0.095, 0) * size], [0.038 * size, 0.028 * size, 0.003], RAIN, RAIN.lightened(0.25), 12, Sculpt.WET)
	c.orb("drop_%d" % i, at, Vector3.ONE * 0.038 * size, RAIN, Sculpt.WET)


static func gift_bones() -> Array:
	var b := [["storm", -1, Vector3.ZERO], ["spark", 0, Vector3(0.06, -0.10, 0.02)]]
	for i in range(4):
		b.append(["drop_%d" % i, 0, Vector3([-0.20, -0.07, 0.10, 0.24][i], -0.08, [0.03, -0.09, 0.09, -0.02][i])])
	return b


## A small dark raincloud that follows its owner about.
static func gift() -> Sculpt:
	var c := Sculpt.new(gift_bones())
	var grey := Color(0.62, 0.65, 0.84)
	for q in [[0, 0.06, 0, 0.17], [-0.19, 0.03, 0, 0.13], [0.20, 0.04, -0.01, 0.14], [0.07, 0.17, -0.02, 0.14], [-0.10, 0.14, -0.03, 0.12], [0.33, 0.0, -0.01, 0.085], [-0.31, 0.0, 0, 0.08], [0.0, 0.06, -0.13, 0.13]]:
		c.ball("storm", Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], grey, 0.022)
	for q in [[-0.13, -0.045, 0.10], [0.04, -0.06, 0.12], [0.20, -0.04, 0.10]]:
		c.ball("storm", Vector3(q[0], q[1], 0), Vector3(q[2], q[2] * 0.65, q[2]), grey.darkened(0.28), 0.022)
	c.slab("spark", [Vector2(0.050, 0.02), Vector2(-0.040, 0.02), Vector2(-0.060, -0.115), Vector2(0.000, -0.105), Vector2(-0.045, -0.260), Vector2(0.075, -0.070), Vector2(0.020, -0.075)], Transform3D(Basis.IDENTITY, Vector3(0.06, -0.10, 0.02)), 0.020, ACCENT, ACCENT)
	for i in range(4):
		_drop(c, i, gift_bones()[2 + i][2], 0.72)
	return c
