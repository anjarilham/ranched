class_name TubNoodleShape
extends RefCounted
## The Tub noodle: a long, lazy water dragon that never leaves its bath, and hops
## along in it if it must. A rubber duck rides on its head in a heap of suds, and it
## passes that on. Faces +z, the tub stands on y = 0. After a change, run
## tools/bake_creatures.gd.

const MAIN := Color(0.36, 0.70, 0.94)
const SECOND := Color(0.94, 0.96, 0.84)
const ACCENT := Color(0.20, 0.44, 0.82)
const PALETTE := [MAIN, SECOND, ACCENT]
const WOOD := Color(0.74, 0.49, 0.29)
const BRASS := Color(0.90, 0.70, 0.30)
const WATER := Color(0.52, 0.88, 0.90)
## Not quite white, or it looks like a broken colour in full light.
const FOAM := Color(0.80, 0.88, 0.93)

const PLAN := {
	"clean": true, "nod": 0.45, "hops": true, "tail": "up",
	"nature": {"lid": 0.16, "smile": 0.20}, "down": [0.0, 0.0],
	"top": {"bone": "head", "at": Vector3(0, 1.545, 0.090), "size": 0.62, "tilt": 0.0},
	"juggles_at": Vector3(0.62, 0.90, 0.36), "toss": 1.7,
}
const GIFT := {"worn": true}
const NECK := [Vector3(-0.10, 0.44, 0.02), Vector3(-0.15, 0.72, 0.06), Vector3(-0.06, 0.98, 0.03), Vector3(0, 1.20, 0.08)]
const TAIL := [Vector3(-0.20, 0.40, -0.20), Vector3(-0.40, 0.70, -0.25), Vector3(-0.64, 0.64, -0.27), Vector3(-0.72, 0.38, -0.27)]


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.05, 0)]]
	for j in range(3):
		b.append(["neck_%d" % j, 0 if j == 0 else b.size() - 1, NECK[j]])
	b.append(["head", b.size() - 1, NECK[3]])
	var head := b.size() - 1
	b.append(["tail_0", 0, TAIL[0]])
	b.append(["tail_1", b.size() - 1, TAIL[2]])
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["ear_" + side, head, Vector3(s * 0.22, 1.37, 0.09)])
		b.append(["arm_%s_0" % side, 0, Vector3(s * 0.24, 0.50, 0.24)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.40, 0.66, 0.50)])
	DrawnFace.add_bones(b, head, Vector3(0.125, 1.425, 0.335), Vector3(0.125, 1.510, 0.275), Vector3(0, 1.300, 0.425), Vector3(0, 1.190, 0.395))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	# The neck, a loop of its back and the tail over the rim.
	_tube(c, NECK, 0.155, 0.128, MAIN, 1, func(t: float) -> String: return "neck_%d" % mini(int(t * 3.0), 2), 0.03)
	_tube(c, [Vector3(-0.10, 0.50, 0.110), Vector3(-0.15, 0.74, 0.160), Vector3(-0.06, 0.98, 0.130), Vector3(0, 1.15, 0.165)], 0.096, 0.080, SECOND, 2, func(t: float) -> String: return "neck_%d" % mini(int(t * 3.0), 2), 0.012)
	_tube(c, [Vector3(0.34, 0.36, 0.02), Vector3(0.32, 0.68, -0.10), Vector3(0.14, 0.76, -0.24), Vector3(-0.02, 0.60, -0.31), Vector3(-0.06, 0.36, -0.28)], 0.118, 0.122, MAIN, 1, func(_t: float) -> String: return "body", 0.03)
	_tube(c, TAIL, 0.100, 0.050, MAIN, 1, func(t: float) -> String: return "tail_0" if t < 0.66 else "tail_1", 0.03)
	c.paint_as(1)
	c.ball("head", Vector3(0, 1.365, 0.14), Vector3(0.262, 0.220, 0.240), MAIN, 0.05)
	c.paint_as(2)
	c.ball("head", Vector3(0, 1.265, 0.300), Vector3(0.180, 0.118, 0.128), SECOND, 0.035)
	for b in c.blobs:
		if b.bone == c.bone("head"):
			b.soft = 0.030
	_fins(c)
	_tub(c)
	c.paint_as(0)
	for s in [-1.0, 1.0]:
		c.orb("head", c.face_at(s * 0.032, 1.352)[0], Vector3(0.011, 0.009, 0.009), ACCENT.darkened(0.3), Sculpt.WET)
	DrawnFace.cheeks(c, "head", 0.190, 1.325, 0.044, Color(1.0, 0.52, 0.56))
	DrawnFace.mouth(c, "head", 1.300, 0.100)
	DrawnFace.eyes(c, 0.125, 1.425, 0.042, 0.35)
	DrawnFace.brows(c, 0.125, 1.505, 0.040, 0.016, ACCENT, 3, -0.15)
	return c


static func _tube(c: Sculpt, line: Array, ra: float, rb: float, col: Color, slot: int, at: Callable, k: float) -> void:
	c.paint_as(slot)
	var n := (line.size() - 1) * 5
	for i in range(n):
		var t := float(i) / n
		var u := minf(float(i + 1) / n, 0.999)
		c.limb(at.call(t), c._curve(line, t), c._curve(line, u), lerpf(ra, rb, t), lerpf(ra, rb, u), col, k).soft = 0.06


static func _fins(c: Sculpt) -> void:
	c.paint_as(3)
	var pale := ACCENT.lightened(0.28)
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		for k in range(3):
			c.blade("ear_" + side, [Vector3(s * 0.22, 1.405 - k * 0.040, 0.10), Vector3(s * 0.35, 1.505 - k * 0.095, 0.05), Vector3(s * (0.46 - k * 0.02), 1.565 - k * 0.170, 0.02)], [0.025, 0.064, 0.018], Vector3(0, 0.1, 1), ACCENT, pale, 0.018)
		# Flippers resting on the rim.
		c.blade("arm_%s_0" % side, [Vector3(s * 0.22, 0.44, 0.22), Vector3(s * 0.28, 0.640, 0.34), Vector3(s * 0.345, 0.640, 0.455), Vector3(s * 0.380, 0.500, 0.520)], [0.050, 0.072, 0.090, 0.040], Vector3(s * 0.5, 0.9, 0.7), ACCENT, pale, 0.030)
	var tip: Vector3 = TAIL[3]
	for e in [-1.0, 1.0]:
		c.blade("tail_1", [tip + Vector3(0, 0.03, 0), tip + Vector3(-0.02, -0.10, e * 0.075), tip + Vector3(-0.03, -0.20, e * 0.160)], [0.032, 0.078, 0.022], Vector3(1, 0, 0), ACCENT, pale, 0.020)
	# Bumps down the back of its neck.
	for k in range(5):
		var t := 0.98 - k * 0.17
		var p := c._curve(NECK, t)
		c.orb("neck_%d" % mini(int(t * 3.0), 2), p + Vector3(0, 0.02, -0.135), Vector3(0.036, 0.062 - k * 0.006, 0.046), ACCENT, Sculpt.HIDE)


static func _tub(c: Sculpt) -> void:
	c.paint_as(0)
	for i in range(18):
		var a := TAU * i / 18.0
		var out := Vector3(sin(a), 0, cos(a))
		c.block("body", out * 0.500 + Vector3(0, 0.290, 0), Vector3(0.096, 0.280, 0.032), WOOD.lightened(0.10 * (i % 3)), Vector3(7, rad_to_deg(a), 0))
	c.orb("body", Vector3(0, 0.485, 0), Vector3(0.505, 0.026, 0.505), WATER, Sculpt.WET)
	c.orb("body", Vector3(0, 0.060, 0), Vector3(0.450, 0.050, 0.450), WOOD.darkened(0.3), Sculpt.PLATE)
	c.hoop("body", Vector3(0, 0.130, 0), Vector3.UP, 0.512, 0.025, BRASS)
	c.hoop("body", Vector3(0, 0.440, 0), Vector3.UP, 0.550, 0.025, BRASS)
	for s in [-1.0, 1.0]:
		c.spike("body", [Vector3(s * 0.52, 0.33, -0.10), Vector3(s * 0.64, 0.25, 0.0), Vector3(s * 0.52, 0.33, 0.10)], [0.022, 0.026, 0.022], BRASS, BRASS, 8, Sculpt.PLATE)
	for p in [[-0.02, 0.545, 0.430, 0.088], [0.11, 0.535, 0.445, 0.066], [-0.13, 0.530, 0.430, 0.060], [0.44, 0.545, 0.10, 0.080], [0.46, 0.530, -0.04, 0.062], [-0.44, 0.540, 0.14, 0.074], [-0.47, 0.525, 0.02, 0.054], [0.16, 0.530, -0.46, 0.070], [0.04, 0.525, -0.47, 0.056]]:
		c.orb("body", Vector3(p[0], p[1], p[2]), Vector3.ONE * p[3], FOAM, Sculpt.HIDE)


static func gift_bones() -> Array:
	var b := [["suds", -1, Vector3.ZERO]]
	for i in range(3):
		b.append(["puff_%d" % i, 0, [Vector3(-0.19, 0.11, 0.06), Vector3(0.18, 0.11, -0.05), Vector3(0.03, 0.12, -0.18)][i]])
	return b


## A heap of suds with a rubber duck on top, and bubbles that rise from it. It
## rests on y = 0.
static func gift() -> Sculpt:
	var c := Sculpt.new(gift_bones())
	c.small_sides = 12
	for i in range(11):
		var a := TAU * i / 11.0
		c.orb("suds", Vector3(sin(a) * 0.235, 0.045 + 0.022 * (i % 3), cos(a) * 0.235), Vector3.ONE * (0.094 + 0.016 * ((i * 2) % 3)), FOAM.darkened(0.05 * (i % 2)), Sculpt.HIDE)
	for i in range(6):
		var a := TAU * i / 6.0 + 0.3
		c.orb("suds", Vector3(sin(a) * 0.125, 0.135, cos(a) * 0.125), Vector3.ONE * (0.098 + 0.012 * (i % 2)), FOAM, Sculpt.HIDE)
	var duck := Color(1.0, 0.83, 0.20)
	var beak := Color(1.0, 0.48, 0.16)
	c.orb("suds", Vector3(0, 0.300, -0.015), Vector3(0.150, 0.112, 0.190), duck, Sculpt.WET)
	c.spike("suds", [Vector3(0, 0.320, -0.150), Vector3(0, 0.370, -0.215), Vector3(0, 0.445, -0.245)], [0.075, 0.050, 0.004], duck, duck, 9, Sculpt.WET)
	c.orb("suds", Vector3(0, 0.480, 0.085), Vector3(0.112, 0.108, 0.110), duck, Sculpt.WET)
	c.orb("suds", Vector3(0, 0.476, 0.205), Vector3(0.060, 0.020, 0.062), beak, Sculpt.WET, 1.0, Vector3(-10, 0, 0))
	c.orb("suds", Vector3(0, 0.452, 0.195), Vector3(0.044, 0.014, 0.046), beak.darkened(0.15), Sculpt.WET, 1.0, Vector3(14, 0, 0))
	c.tuft("suds", Vector3(0, 0.575, 0.07), Vector3(0, 0.7, -0.6), 0.09, 0.026, duck, duck, 0.0)
	for s in [-1.0, 1.0]:
		c.orb("suds", Vector3(s * 0.145, 0.315, -0.030), Vector3(0.030, 0.062, 0.105), duck.darkened(0.08), Sculpt.WET, 1.0, Vector3(14, s * 6, 0))
		c.orb("suds", Vector3(s * 0.068, 0.508, 0.170), Vector3(0.016, 0.021, 0.014), DrawnFace.INK, Sculpt.WET)
	for i in range(3):
		c.orb("puff_%d" % i, gift_bones()[i + 1][2], Vector3.ONE * 0.050, Color(0.74, 0.93, 1.0), Sculpt.WET)
	return c
