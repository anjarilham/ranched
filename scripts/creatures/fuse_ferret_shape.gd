class_name FuseFerretShape
extends RefCounted
## The Fuse ferret: a masked troublemaker with a lit match in its paw and a fuse
## for a tail. It carries a rack of rockets on its back, and passes that on. Faces
## +z, feet at y = 0. After a change, run tools/bake_creatures.gd.

## Charcoal: other coats looked like somebody else's, and on black no eyes show.
const MAIN := Color(0.23, 0.32, 0.38)
const SECOND := Color(1.0, 0.94, 0.80)
const ACCENT := Color(0.92, 0.20, 0.15)
const PALETTE := [MAIN, SECOND, ACCENT]
const DARK := Color(0.24, 0.15, 0.15)
const MASK := Color(0.44, 0.27, 0.24)
const GOLD := Color(0.90, 0.68, 0.22)
const INK := Color(0.08, 0.06, 0.09)
const FLAME := Color(1.0, 0.36, 0.07)
const FLAME_TIP := Color(1.0, 0.72, 0.18)

const EYE := Vector3(0.094, 1.296, 0.418)
const PLAN := {
	"clean": true, "nod": 0.60, "hops": true, "tail": "up",
	"nature": {"smile": 0.45, "slant": 0.20, "brow": 0.10}, "down": [1.42, 0.34],
	# On its back, like a rucksack.
	"top": {"bone": "body", "at": Vector3(0, 0.545, -0.295), "size": 0.80, "tilt": -12.0},
	"juggles_at": Vector3(0.52, 0.92, 0.36), "toss": 1.5,
}
const GIFT := {"worn": true}

const BACK := [Vector3(0, 0.26, -0.40), Vector3(0, 0.40, -0.28), Vector3(0, 0.47, -0.04), Vector3(0, 0.66, 0.13), Vector3(0, 0.94, 0.16), Vector3(0, 1.14, 0.20)]
const FUSE := [Vector3(0, 0.24, -0.48), Vector3(0.03, 0.15, -0.76), Vector3(-0.08, 0.30, -0.99), Vector3(0.04, 0.64, -1.03), Vector3(-0.02, 0.92, -0.92)]
const MATCH := [Vector3(-0.345, 0.985, 0.435), Vector3(-0.365, 1.290, 0.480)]


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.34, -0.20)], ["head", 0, Vector3(0, 1.13, 0.19)], ["jaw", 1, Vector3(0, 1.165, 0.34)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["ear_" + side, 1, Vector3(s * 0.145, 1.375, 0.19)])
		b.append(["step_" + side, 0, Vector3(s * 0.16, 0.28, -0.30)])
		var a := _arm(s)
		b.append(["arm_%s_0" % side, 0, a[0]])
		b.append(["arm_%s_1" % side, b.size() - 1, a[1]])
		b.append(["hand_" + side, b.size() - 1, a[2]])
	# The match, in the paw that faces the camera in a fight.
	b.append(["treat", b.find_custom(func(x: Array) -> bool: return x[0] == "arm_l_1"), MATCH[0]])
	b.append(["flame_3", b.size() - 1, MATCH[1]])
	var clay := Sculpt.new([])
	for j in range(4):
		b.append(["tail_%d" % j, 0 if j == 0 else b.size() - 1, clay._curve(FUSE, [0.02, 0.28, 0.52, 0.76][j])])
	var tip := b.size() - 1
	for i in range(3):
		b.append(["flame_%d" % i, tip, FUSE[4]])
	CreatureEyes.add_bones(b, 1, EYE, 0.40, Vector3(0.100, 1.358, 0.385), Vector3(0, 1.170, 0.55))
	return b


## Shoulder, elbow and paw. One holds the match up, the other rests on its hip.
static func _arm(s: float) -> Array:
	if s < 0.0:
		return [Vector3(-0.12, 0.93, 0.19), Vector3(-0.30, 0.84, 0.31), Vector3(-0.34, 1.00, 0.42)]
	return [Vector3(0.12, 0.93, 0.19), Vector3(0.31, 0.77, 0.20), Vector3(0.16, 0.66, 0.29)]


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	for i in range(20):
		var t := i / 20.0
		var u := minf((i + 1) / 20.0, 0.999)
		c.limb("body", c._curve(BACK, t), c._curve(BACK, u), lerpf(0.185, 0.132, t), lerpf(0.185, 0.132, u), MAIN, 0.05)
	c.paint_as(2)
	for i in range(8):
		var at := [Vector3(0, 0.50, 0.15), Vector3(0, 0.72, 0.225), Vector3(0, 0.98, 0.245)]
		c.limb("body", c._curve(at, i / 8.0), c._curve(at, minf((i + 1) / 8.0, 0.999)), 0.108, 0.098, SECOND, 0.02)
	_head(c)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	_tail(c)
	for b in c.blobs:
		b.fur = 1.0
		if b.bone in [c.bone("head"), c.bone("jaw")]:
			b.soft = 0.022
	_face(c)
	# The strap that holds whatever is on its back.
	c.paint_as(3)
	c.hoop("body", Vector3(0, 0.735, 0.140), Vector3(0.34, 1, -0.10).normalized(), 0.182, 0.034, ACCENT)
	# A bandana, as bandits wear: round the neck, over the chest, and knotted behind.
	for k in range(3):
		c.hoop("body", Vector3(0, 1.075 - k * 0.030, 0.195 - k * 0.006), Vector3(0, 1, -0.16).normalized(), 0.140 + k * 0.008, 0.042, ACCENT)
	c.blade("body", [Vector3(0, 1.060, 0.335), Vector3(0, 0.950, 0.378), Vector3(0, 0.765, 0.365)], [0.172, 0.132, 0.006], Vector3.BACK, ACCENT, ACCENT.lightened(0.08), 0.020)
	for s in [-1.0, 1.0]:
		c.blade("body", [Vector3(0, 1.045, 0.035), Vector3(s * 0.060, 1.010, -0.045), Vector3(s * 0.110, 0.900, -0.100)], [0.020, 0.044, 0.014], Vector3(0, 0.5, -1), ACCENT, ACCENT.lightened(0.08), 0.014)
	c.paint_as(0)
	c.orb("body", Vector3(0.0, 0.722, 0.334), Vector3(0.042, 0.038, 0.018), GOLD, Sculpt.PLATE)
	c.spike("treat", [MATCH[0] - Vector3(0, 0.07, 0.01), MATCH[1]], [0.015, 0.015], SECOND, SECOND, 6, Sculpt.HIDE)
	_fire(c, 3, MATCH[1] - Vector3(0, 0.02, 0), 0.040, 0.16)
	for i in range(3):
		_fire(c, i, (FUSE[4] as Vector3) + Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0)) * 0.026, 0.056, 0.24 + 0.07 * (i % 2))
	return c


static func _head(c: Sculpt) -> void:
	c.paint_as(1)
	c.ball("head", Vector3(0, 1.265, 0.25), Vector3(0.185, 0.148, 0.205), MAIN, 0.05)
	c.paint_as(2)
	c.limb("head", Vector3(0, 1.236, 0.40), Vector3(0, 1.222, 0.590), 0.082, 0.052, SECOND, 0.04)
	c.limb("jaw", Vector3(0, 1.128, 0.34), Vector3(0, 1.122, 0.535), 0.058, 0.038, SECOND, 0.016)
	c.paint_as(0)
	for s in [-1.0, 1.0]:
		c.ball("head", Vector3(s * 0.094, 1.286, 0.388), Vector3(0.084, 0.060, 0.060), MASK, 0.03)
		CreatureEyes.sculpted(c, "amber", "head", s, Vector3(s * EYE.x, EYE.y, EYE.z), 0.046, MASK, 0.40)
	var mouth := c.box("head", Vector3(0, 1.166, 0.52), Vector3(0.100, 0.018, 0.150), 0.010, Color(0.48, 0.09, 0.11), 0.010)
	mouth.cut = true
	mouth.kind = Sculpt.WET
	c.orb("head", Vector3(0, 1.166, 0.40), Vector3(0.058, 0.038, 0.090), Color(0.15, 0.03, 0.06), Sculpt.WET)
	c.orb("jaw", Vector3(0, 1.152, 0.485), Vector3(0.028, 0.013, 0.070), Color(0.84, 0.36, 0.38), Sculpt.WET)


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	var a := _arm(s)
	c.paint_as(1)
	c.ball("ear_" + side, Vector3(s * 0.150, 1.392, 0.185), Vector3(0.062, 0.060, 0.034), MAIN, 0.02)
	c.limb("arm_%s_0" % side, a[0], a[1], 0.066, 0.052, MAIN, 0.03)
	c.ball("step_" + side, Vector3(s * 0.165, 0.245, -0.32), Vector3(0.110, 0.165, 0.175), MAIN, 0.05).leg = 1.0
	c.paint_as(2)
	c.ball("ear_" + side, Vector3(s * 0.152, 1.390, 0.214), Vector3(0.038, 0.038, 0.018), SECOND, 0.010)
	c.paint_as(0)
	c.limb("arm_%s_1" % side, a[1], a[2], 0.050, 0.050, DARK, 0.02)
	c.limb("step_" + side, Vector3(s * 0.185, 0.12, -0.30), Vector3(s * 0.195, 0.050, -0.10), 0.062, 0.052, DARK, 0.03).leg = 1.0
	for t in range(3):
		c.ball("step_" + side, Vector3(s * 0.195 + (t - 1) * 0.034, 0.040, -0.035 - absf(t - 1.0) * 0.016), Vector3(0.022, 0.026, 0.036), DARK, 0.010).leg = 1.0
		c.ball("arm_%s_1" % side, (a[2] as Vector3) + Vector3((t - 1) * 0.026, 0.012, 0.040), Vector3(0.017, 0.032, 0.022), DARK.lightened(0.06), 0.008)


static func _tail(c: Sculpt) -> void:
	for i in range(20):
		var t := i / 20.0
		var u := minf((i + 1) / 20.0, 0.999)
		var at := "tail_%d" % (0 if t < 0.28 else 1 if t < 0.52 else 2 if t < 0.76 else 3)
		c.paint_as(1 if t < 0.55 else 0)
		c.limb(at, c._curve(FUSE, t), c._curve(FUSE, u), lerpf(0.092, 0.042, t), lerpf(0.092, 0.042, u), MAIN if t < 0.55 else DARK, 0.03)
	# Twine round the end of it: this is a fuse.
	for k in range(7):
		c.paint_as(3 if k % 2 == 0 else 2)
		var t := 0.56 + k * 0.062
		var at := "tail_%d" % (2 if t < 0.76 else 3)
		c.hoop(at, c._curve(FUSE, t), (c._curve(FUSE, t + 0.02) - c._curve(FUSE, t - 0.02)).normalized(), lerpf(0.095, 0.045, t), 0.020 if k % 2 == 0 else 0.013, ACCENT if k % 2 == 0 else SECOND)


static func _fire(c: Sculpt, i: int, at: Vector3, r: float, tall: float) -> void:
	c.paint_as(0)
	for k in range(3):
		var a := TAU * k / 3.0 + i
		var out := Vector3(sin(a), 0, cos(a)) * r
		c.spike("flame_%d" % i, [at + out * 0.4, at + out * 0.9 + Vector3(0, tall * 0.35, 0), at + out * 0.4 + Vector3(0, tall * 0.7, 0), at + out * 0.7 + Vector3(0, tall * (1.0 - 0.14 * k), 0)], [r * 0.7, r * 0.9, r * 0.5, 0.003], FLAME, FLAME_TIP, 8, Sculpt.GLOW)


static func _face(c: Sculpt) -> void:
	c.paint_as(0)
	c.orb("head", Vector3(0, 1.252, 0.632), Vector3(0.026, 0.019, 0.017), INK, Sculpt.WET)
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		c.paint_as(0)
		c.spike("lip_" + side, [Vector3(s * 0.050, 1.182, 0.590), Vector3(s * 0.086, 1.184, 0.49), Vector3(s * 0.120, 1.206, 0.395)], [0.005, 0.010, 0.005], INK, INK, 6, Sculpt.PLATE)
		c.spike("head", [Vector3(s * 0.034, 1.190, 0.608), Vector3(s * 0.035, 1.140, 0.614)], [0.011, 0.002], Color(1, 0.97, 0.86), Color(1, 0.97, 0.86), 6, Sculpt.PLATE)
		c.paint_as(2)
		c.spike("brow_" + side, [Vector3(s * 0.050, 1.350, 0.428), Vector3(s * 0.100, 1.366, 0.404), Vector3(s * 0.150, 1.352, 0.345)], [0.012, 0.018, 0.005], SECOND, SECOND, 7, Sculpt.HIDE)
		# Whiskery cheeks, and a tuft between the ears.
		for k in range(3):
			c.tuft("head", Vector3(s * 0.168, 1.245 - k * 0.032, 0.27), Vector3(s * 0.65, -0.55 - k * 0.1, -0.45), 0.115, 0.034, SECOND, SECOND, 0.1)
	c.paint_as(1)
	for k in range(3):
		c.tuft("head", Vector3((k - 1) * 0.035, 1.395, 0.24), Vector3((k - 1) * 0.5, 1, -0.35), 0.12 - absf(k - 1.0) * 0.02, 0.032, MAIN, DARK, 0.1)


static func gift_bones() -> Array:
	return [["rack", -1, Vector3.ZERO], ["spark", 0, Vector3(0.325, 0.235, 0.20)]]


## Three rockets in a wooden rack, with one fuse for all. It stands on y = 0.
static func gift() -> Sculpt:
	var c := Sculpt.new(gift_bones())
	c.small_sides = 12
	var wood := Color(0.56, 0.36, 0.22)
	c.block("rack", Vector3(0, 0.045, 0), Vector3(0.325, 0.045, 0.165), wood)
	for z in [-0.150, 0.150]:
		c.block("rack", Vector3(0, 0.235, z), Vector3(0.325, 0.036, 0.020), wood.lightened(0.12))
		for x in [-0.30, 0.30]:
			c.block("rack", Vector3(x, 0.150, z), Vector3(0.026, 0.120, 0.024), wood.darkened(0.12))
			c.orb("rack", Vector3(x, 0.235, z + signf(z) * 0.028), Vector3.ONE * 0.018, GOLD, Sculpt.PLATE)
	for k in range(3):
		var col: Color = [Color(0.22, 0.48, 0.72), Color(0.86, 0.20, 0.17), Color(0.95, 0.72, 0.22)][k]
		var pale := Color(0.98, 0.93, 0.80)
		var up := Vector3((k - 1) * 0.13, 1, 0).normalized()
		var at := Vector3((k - 1) * 0.190, 0.09, 0)
		var tall: float = [0.42, 0.54, 0.42][k]
		c.spike("rack", [at, at + up * tall], [0.088, 0.088], col, col, 14, Sculpt.PLATE)
		c.spike("rack", [at + up * tall, at + up * (tall + 0.11), at + up * (tall + 0.21)], [0.118, 0.062, 0.003], pale, pale, 14, Sculpt.PLATE)
		c.orb("rack", at + up * tall, Vector3(0.116, 0.012, 0.116), pale.darkened(0.15), Sculpt.PLATE)
		for q in [0.62, 0.80]:
			c.hoop("rack", at + up * tall * q, up, 0.088, 0.013, pale)
		# A star on each, seen from every side.
		for turn in range(4):
			var out := Vector3(sin(turn * PI / 2), 0, cos(turn * PI / 2))
			c.orb("rack", at + up * tall * 0.71 + out * 0.088, Vector3(0.026, 0.026, 0.026), pale, Sculpt.PLATE)
	var fuse := [Vector3(-0.19, 0.09, 0.10), Vector3(-0.05, 0.12, 0.215), Vector3(0.14, 0.09, 0.215), Vector3(0.28, 0.13, 0.20), Vector3(0.325, 0.235, 0.20)]
	c.spike("rack", fuse, [0.013, 0.013], Color(0.30, 0.25, 0.25), Color(0.30, 0.25, 0.25), 6, Sculpt.HIDE)
	var hot: Vector3 = fuse[4]
	c.orb("spark", hot, Vector3.ONE * 0.034, FLAME_TIP, Sculpt.GLOW)
	for k in range(8):
		var out := Vector3(sin(k * 2.4), cos(k * 1.9), cos(k * 2.4)).normalized()
		c.spike("spark", [hot, hot + out * (0.085 + 0.030 * (k % 2))], [0.016, 0.002], FLAME_TIP, FLAME, 5, Sculpt.GLOW)
	return c
