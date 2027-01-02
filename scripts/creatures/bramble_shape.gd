class_name BrambleShape
extends RefCounted
## How Bramble the Cragback is sculpted: a stone-fisted ape that walks on its
## knuckles, with a mane of bramble leaves, thorns and berries. Faces +z, feet at
## y = 0. Its arms are the front legs. It passes on a crown of brambles.
## After a change, run tools/bake_creatures.gd.

const SKIN := Color(0.74, 0.44, 0.29)
const PALE := Color(0.90, 0.68, 0.46)
const SLATE := Color(0.33, 0.36, 0.44)
const MUZZLE := Color(0.56, 0.58, 0.62)
const ROCK := Color(0.50, 0.55, 0.62)
const LEAF := Color(0.27, 0.38, 0.12)
const LEAF_TIP := Color(0.66, 0.72, 0.26)
const AUTUMN := Color(0.80, 0.48, 0.16)
const VINE := Color(0.36, 0.20, 0.17)
const BERRY := Color(0.78, 0.08, 0.20)
const BONE := Color(0.62, 0.50, 0.34)
const IVORY := Color(0.95, 0.88, 0.68)
const PALETTE := [SKIN, SLATE, Color(0.46, 0.55, 0.19)]

## It has four ordinary legs, so this only says how it carries another's part.
const PLAN := {
	"top": {"bone": "body", "at": Vector3(0, 1.33, -0.10), "size": 0.95, "tilt": -6.0},
	# Its mane is part of its body, so by itself it does not wear a crown as well.
	"bare": true,
	# Low, or the balls would hide its face.
	"toss": 0.62,
}
const GIFT := {"worn": true}

## The middle of the mane, at the back of the head.
const NAPE := Vector3(0, 1.20, 0.50)


static func bones() -> Array:
	var b := [
		["body", -1, Vector3(0, 0.84, 0)],
		["head", 0, Vector3(0, 1.14, 0.38)],
		["jaw", 1, Vector3(0, 1.01, 0.60)],
		["tail", 0, Vector3(0, 0.68, -0.58)],
		["tail_tip", 3, Vector3(0, 0.64, -0.74)],
	]
	for s in [-1.0, 1.0]:
		var side := "_l" if s < 0.0 else "_r"
		var eye := Vector3(s * 0.118, 1.226, 0.766)
		b.append(["lid" + side, 1, eye])
		b.append(["low" + side, 1, eye])
		b.append(["eye" + side, 1, eye])
		b.append(["pupil" + side, b.size() - 1, eye + Vector3(s * 0.30, 0, 1).normalized() * 0.057])
		b.append(["brow" + side, 1, Vector3(s * 0.14, 1.315, 0.79)])
		b.append(["lip" + side, 1, Vector3(0, 1.005, 0.85)])
	for l in [["fl", -0.47, 1.06, 0.20, 0.71, 0.64, 0.32], ["fr", 0.47, 1.06, 0.20, 0.71, 0.64, 0.32], ["bl", -0.27, 0.58, -0.40, 0.35, 0.35, -0.25], ["br", 0.27, 0.58, -0.40, 0.35, 0.35, -0.25]]:
		b.append(["leg_" + l[0], 0, Vector3(l[1], l[2], l[3])])
		b.append(["shin_" + l[0], b.size() - 1, Vector3(signf(l[1]) * l[4], l[5], l[6])])
	# It bounces a ball off its knuckles.
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["hand_" + side, b.find_custom(func(x: Array) -> bool: return x[0] == "shin_f" + side), Vector3(s * 0.62, 0.42, 0.98)])
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	# A barrel of a chest on small hips.
	c.paint_as(1)
	c.ball("body", Vector3(0, 1.00, 0.12), Vector3(0.43, 0.39, 0.37), SKIN, 0.09)
	for s in [-1.0, 1.0]:
		c.ball("body", Vector3(s * 0.16, 0.93, 0.35), Vector3(0.21, 0.17, 0.15), PALE, 0.03)
	c.ball("body", Vector3(0, 0.70, 0.02), Vector3(0.29, 0.25, 0.31), PALE, 0.05)
	c.ball("body", Vector3(0, 0.78, -0.22), Vector3(0.31, 0.29, 0.32), SKIN, 0.09)
	c.ball("body", Vector3(0, 0.63, -0.42), Vector3(0.28, 0.24, 0.24), SKIN, 0.07)
	c.limb("body", Vector3(0, 1.12, 0.22), Vector3(0, 1.17, 0.46), 0.25, 0.20, SKIN, 0.08)
	for s in [-1.0, 1.0]:
		_arm(c, "l" if s < 0.0 else "r", s)
		_hind(c, "l" if s < 0.0 else "r", s)
	_face(c)
	_rocks(c)
	_mane(c)
	return c


static func _arm(c: Sculpt, side: String, s: float) -> void:
	var upper := "leg_f" + side
	var lower := "shin_f" + side
	c.paint_as(1)
	var parts: Array[Sculpt.Blob] = [
		c.ball(upper, Vector3(s * 0.47, 1.09, 0.19), Vector3(0.23, 0.24, 0.23), SKIN, 0.05),
		c.limb(upper, Vector3(s * 0.52, 0.99, 0.22), Vector3(s * 0.70, 0.66, 0.32), 0.155, 0.125, SKIN, 0.05),
		c.ball(upper, Vector3(s * 0.585, 0.86, 0.33), Vector3(0.115, 0.17, 0.11), SKIN, 0.04, Vector3(0, 0, s * 26)),
	]
	c.paint_as(2)
	parts.append_array([
		c.limb(lower, Vector3(s * 0.71, 0.62, 0.32), Vector3(s * 0.66, 0.28, 0.48), 0.145, 0.235, SLATE, 0.05),
		# A fist as big as its head, resting on the knuckles.
		c.ball(lower, Vector3(s * 0.645, 0.205, 0.52), Vector3(0.275, 0.205, 0.245), SLATE, 0.04),
		c.limb(lower, Vector3(s * 0.44, 0.25, 0.56), Vector3(s * 0.46, 0.13, 0.72), 0.085, 0.070, SLATE, 0.025),
	])
	for t in range(3):
		parts.append(c.ball(lower, Vector3(s * (0.55 + t * 0.145), 0.125, 0.715), Vector3(0.080, 0.120, 0.100), SLATE.lightened(0.06), 0.018))
	for p in parts:
		p.leg = 1.0
	parts[0].soft = 0.10


static func _hind(c: Sculpt, side: String, s: float) -> void:
	var upper := "leg_b" + side
	var lower := "shin_b" + side
	c.paint_as(1)
	var parts: Array[Sculpt.Blob] = [c.ball(upper, Vector3(s * 0.28, 0.52, -0.38), Vector3(0.18, 0.22, 0.22), SKIN, 0.05)]
	c.paint_as(2)
	parts.append_array([
		c.limb(lower, Vector3(s * 0.35, 0.36, -0.25), Vector3(s * 0.36, 0.13, -0.41), 0.120, 0.100, SLATE, 0.035),
		c.ball(lower, Vector3(s * 0.36, 0.070, -0.32), Vector3(0.130, 0.075, 0.185), SLATE, 0.03),
	])
	for t in range(3):
		var toe := Vector3(s * (0.36 + (t - 1) * 0.085), 0.055, -0.15 - absf(t - 1.0) * 0.03)
		parts.append(c.ball(lower, toe, Vector3(0.048, 0.050, 0.075), SLATE, 0.016))
		c.paint_as(0)
		c.spike(lower, [toe + Vector3(0, 0.012, 0.03), toe + Vector3(0, 0.018, 0.09), toe + Vector3(0, -0.03, 0.135)], [0.036, 0.030, 0.005], BONE, IVORY, 7)
		c.paint_as(2)
	for p in parts:
		p.leg = 1.0


static func _face(c: Sculpt) -> void:
	c.paint_as(2)
	var parts: Array[Sculpt.Blob] = [
		c.ball("head", Vector3(0, 1.215, 0.58), Vector3(0.275, 0.250, 0.235), SLATE, 0.05),
		c.ball("head", Vector3(0, 1.085, 0.80), Vector3(0.205, 0.120, 0.135), MUZZLE, 0.035),
		c.ball("jaw", Vector3(0, 0.945, 0.745), Vector3(0.215, 0.095, 0.165), MUZZLE.darkened(0.12), 0.022),
		c.ball("jaw", Vector3(0, 0.925, 0.865), Vector3(0.085, 0.060, 0.050), MUZZLE, 0.03),
		c.ball("head", Vector3(0, 1.165, 0.900), Vector3(0.088, 0.050, 0.050), SLATE.darkened(0.35), 0.022),
	]
	for s in [-1.0, 1.0]:
		var side := "_l" if s < 0.0 else "_r"
		parts.append(c.ball("head", Vector3(s * 0.185, 1.115, 0.700), Vector3(0.090, 0.090, 0.095), SLATE.lightened(0.06), 0.03))
		# Brows: two heavy bars that can lift by themselves.
		parts.append(c.limb("brow" + side, Vector3(s * 0.230, 1.338, 0.735), Vector3(s * 0.050, 1.326, 0.820), 0.045, 0.040, SLATE.lightened(0.10), 0.026))
		# The corners of the mouth, which smile or droop.
		parts.append(c.ball("lip" + side, Vector3(s * 0.172, 1.008, 0.835), Vector3(0.050, 0.046, 0.050), MUZZLE, 0.03))
		# Folds beside the nose and under the eyes.
		parts.append(c.limb("head", Vector3(s * 0.085, 1.185, 0.865), Vector3(s * 0.180, 1.075, 0.850), 0.022, 0.016, MUZZLE, 0.016))
		parts.append(c.limb("head", Vector3(s * 0.175, 1.160, 0.790), Vector3(s * 0.075, 1.165, 0.845), 0.020, 0.018, SLATE, 0.016))
		c.paint_as(0)
		var hole := c.ball("head", Vector3(s * 0.036, 1.155, 0.948), Vector3(0.022, 0.016, 0.022), Color(0.06, 0.04, 0.05), 0.008)
		hole.cut = true
		c.paint_as(2)
		var eye := Vector3(s * 0.118, 1.226, 0.766)
		CreatureEyes.sculpted(c, "brown", "head", s, eye, 0.052, SLATE)
	for p in parts:
		p.soft = 0.020
	c.paint_as(0)
	var mouth := c.box("head", Vector3(0, 1.007, 0.850), Vector3(0.190, 0.013, 0.150), 0.012, Color(0.48, 0.09, 0.11), 0.014, Vector3(-4, 0, 0))
	mouth.cut = true
	mouth.kind = Sculpt.WET
	# The throat, or a wide open mouth shows the leaves behind it.
	c.orb("head", Vector3(0, 0.99, 0.685), Vector3(0.155, 0.105, 0.075), Color(0.13, 0.03, 0.05), Sculpt.WET)
	for s in [-1.0, 1.0]:
		# Two stubby fangs over the lip.
		c.spike("jaw", [Vector3(s * 0.120, 0.970, 0.865), Vector3(s * 0.128, 1.030, 0.905), Vector3(s * 0.122, 1.098, 0.915)], [0.033, 0.027, 0.005], IVORY.darkened(0.18), IVORY, 8, Sculpt.WET)


static func _rocks(c: Sculpt) -> void:
	c.paint_as(2)
	for s in [-1.0, 1.0]:
		var upper := "leg_fl" if s < 0.0 else "leg_fr"
		var lower := "shin_fl" if s < 0.0 else "shin_fr"
		c.plate_on(upper, Vector3(s * 1.5, 1.75, 0.16), Vector3(s * 0.46, 1.06, 0.18), Vector2(0.18, 0.19), 0.11, ROCK)
		c.plate_on(upper, Vector3(s * 1.7, 1.08, 0.30), Vector3(s * 0.46, 1.00, 0.22), Vector2(0.12, 0.12), 0.07, ROCK.darkened(0.12), Vector3.UP, 6)
		c.plate_on(upper, Vector3(s * 1.3, 1.40, -0.60), Vector3(s * 0.44, 1.06, 0.16), Vector2(0.12, 0.11), 0.07, ROCK.darkened(0.08), Vector3.UP, 6)
		c.plate_on(lower, Vector3(s * 1.7, 0.52, 0.46), Vector3(s * 0.69, 0.48, 0.40), Vector2(0.14, 0.13), 0.075, ROCK, Vector3.UP)
		c.plate_on(lower, Vector3(s * 1.7, 0.26, 0.56), Vector3(s * 0.64, 0.24, 0.52), Vector2(0.13, 0.11), 0.065, ROCK.darkened(0.10), Vector3.UP, 6)
		c.plate_on(lower, Vector3(s * 0.74, 0.90, 1.40), Vector3(s * 0.66, 0.34, 0.50), Vector2(0.14, 0.11), 0.070, ROCK, Vector3.UP)
		for t in range(3):
			var x: float = s * (0.55 + t * 0.145)
			c.plate_on(lower, Vector3(x, 0.50, 1.35), Vector3(x, 0.15, 0.70), Vector2(0.062, 0.062), 0.045, ROCK.lightened(0.06), Vector3.UP, 6)
	for p in [[1.9, -0.05, 0.02, 0.18, 0.15], [1.8, -0.50, -0.20, 0.17, 0.14], [1.5, -1.00, -0.38, 0.14, 0.12]]:
		c.plate_on("body", Vector3(0, p[0], p[1]), Vector3(0, 0.80, p[2]), Vector2(p[3], p[4]), 0.085, ROCK.darkened(0.06))


static func _mane(c: Sculpt) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	c.paint_as(3)
	# Three collars of leaves, the back one longest, open only under the chin.
	for ring in range(3):
		var count := 15 + ring * 2
		for i in range(count):
			var a := PI * (-0.30 + 1.60 * i / (count - 1.0)) + rng.randf_range(-0.05, 0.05)
			var out := Vector3(cos(a), sin(a), [0.10, -0.35, -0.95][ring])
			var from := NAPE + Vector3(cos(a) * (0.235 + ring * 0.02), sin(a) * (0.215 + ring * 0.015), 0.06 - ring * 0.085)
			_leaf(c, "head", from, out, 0.21 + ring * 0.07 + rng.randf_range(-0.03, 0.05), 0.072 + ring * 0.008, AUTUMN if rng.randf() < 0.16 else LEAF_TIP)
	# A beard.
	for i in range(7):
		var x := (i - 3) * 0.055
		_leaf(c, "jaw", Vector3(x, 0.895, 0.79 - absf(x) * 0.35), Vector3(x * 1.6, -1, 0.10), 0.24 - absf(x) * 0.55, 0.050, LEAF_TIP)
	# Thorny canes looped through the leaves, and berries.
	c.paint_as(0)
	for loop in [[0.345, 0.02, -0.16, 1.16], [0.390, -0.12, 0.05, 0.95]]:
		var points := []
		for i in range(12):
			var a := PI * lerpf(loop[2], loop[3], i / 11.0)
			var wave := sin(i * 2.1) * 0.022
			points.append(NAPE + Vector3(cos(a) * (loop[0] + wave), sin(a) * (loop[0] - 0.03 + wave), float(loop[1]) + cos(i * 1.7) * 0.03))
		c.spike("head", points, [0.026, 0.030, 0.026, 0.008], VINE, VINE.lightened(0.15), 7, Sculpt.HIDE)
		for i in range(1, 11):
			var p: Vector3 = points[i]
			var out := (p - NAPE).normalized().rotated(Vector3.BACK, rng.randf_range(-0.7, 0.7))
			c.spike("head", [p, p + out * 0.095], [0.021, 0.003], BONE, IVORY, 6)
	for b in [[0.15, 0.36, 0.10], [0.20, 0.39, 0.06], [0.55, 0.37, 0.08], [0.83, 0.38, 0.07], [0.88, 0.35, 0.12], [1.06, 0.37, 0.05], [0.36, 0.42, -0.06]]:
		var a := PI * float(b[0])
		c.orb("head", NAPE + Vector3(cos(a) * b[1], sin(a) * b[1], b[2]), Vector3.ONE * 0.036, BERRY, Sculpt.WET)
	# A tuft for a tail.
	c.paint_as(3)
	for i in range(6):
		var a := TAU * i / 6.0
		_leaf(c, "tail" if i % 2 == 0 else "tail_tip", Vector3(0, 0.68, -0.62), Vector3(cos(a) * 0.55, sin(a) * 0.5 + 0.1, -1), 0.24, 0.055, LEAF_TIP)


static func _leaf(c: Sculpt, at: String, from: Vector3, out: Vector3, long: float, wide: float, tip: Color) -> void:
	c.tuft(at, from, out, long, wide, LEAF, tip, 0.30)

static func gift_bones() -> Array:
	return [["crown", -1, Vector3.ZERO]]


## A crown of brambles: leaves standing up and out in a ring, thorny canes wound
## through them, and berries. It rests on y = 0 and is open in the middle.
static func gift() -> Sculpt:
	var c := Sculpt.new(gift_bones())
	c.small_sides = 14
	var at := "crown"
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for ring in range(4):
		var count: int = [17, 15, 12, 8][ring]
		for i in range(count):
			var a := TAU * (i + ring * 0.5) / count + rng.randf_range(-0.08, 0.08)
			var way := Vector3(sin(a), 0, cos(a))
			var wide: float = [0.27, 0.26, 0.22, 0.15][ring]
			var up: float = [0.05, 0.55, 1.3, 2.6][ring]
			_leaf(c, at, way * wide + Vector3(0, 0.03 + ring * 0.035, 0), way + Vector3(0, up, 0), [0.27, 0.30, 0.31, 0.30][ring] + rng.randf_range(-0.03, 0.04), 0.074, AUTUMN if rng.randf() < 0.16 else LEAF_TIP)
	for loop in [[0.33, 0.09, 0.05, 0.0], [0.29, 0.20, 0.06, 2.0]]:
		var points := []
		for i in range(17):
			var a: float = TAU * i / 15.0 + loop[3]
			var r: float = loop[0] + sin(i * 2.3) * 0.022
			points.append(Vector3(sin(a) * r, loop[1] + sin(i * 1.7) * loop[2], cos(a) * r))
		c.spike(at, points, [0.024, 0.028, 0.026, 0.020], VINE, VINE.lightened(0.15), 7, Sculpt.HIDE)
		for i in range(15):
			var p: Vector3 = points[i]
			c.spike(at, [p, p + (Vector3(p.x, 0, p.z).normalized() + Vector3(0, rng.randf_range(-0.2, 1.0), 0)).normalized() * 0.095], [0.021, 0.003], BONE, IVORY, 6)
	for i in range(11):
		var a := TAU * i / 11.0 + 0.2
		var b := Vector3(sin(a) * 0.35, 0.10 + 0.13 * (i % 3) * 0.7, cos(a) * 0.35)
		c.orb(at, b, Vector3.ONE * (0.046 - 0.006 * (i % 2)), BERRY, Sculpt.WET)
	return c
