class_name CinderShape
extends RefCounted
## Cinder the Embercrest: a cheeky red squirrel whose tail is a bonfire, with a
## glowing coal for an acorn. Faces +z, feet at y = 0. It passes on a small
## bonfire. After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.90, 0.30, 0.17)
const SECOND := Color(1.0, 0.88, 0.66)
const ACCENT := Color(1.0, 0.56, 0.14)
const PALETTE := [MAIN, SECOND, ACCENT]
const PAW := Color(0.42, 0.14, 0.13)
const FLAME := Color(1.0, 0.36, 0.07)
const FLAME_TIP := Color(1.0, 0.70, 0.16)

const PLAN := {
	"clean": true, "nod": 0.55, "hops": true, "tail": "up",
	"nature": {"jaw": 0.14, "smile": 0.25, "brow": 0.15}, "down": [1.42, 0.52],
	"top": {"bone": "head", "at": Vector3(0, 1.150, 0.02), "size": 0.62, "tilt": -3.0},
	# Its tail is fire enough.
	"bare": true,
	# Where its paws go to juggle, and how high: the balls fly over its ears.
	"juggles_at": Vector3(0.50, 0.78, 0.26), "toss": 1.45,
}
const GIFT := {"worn": true}

const SPINE := [Vector3(0, 0.22, -0.20), Vector3(0, 0.28, -0.52), Vector3(0, 0.70, -0.66), Vector3(0, 1.12, -0.56), Vector3(0, 1.42, -0.68)]
## Where on the tail each group of flames burns.
const FIRES := [0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90, 0.99]


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.25, 0)], ["head", 0, Vector3(0, 0.70, 0.04)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["ear_" + side, 1, Vector3(s * 0.20, 1.10, 0.04)])
		b.append(["step_" + side, 0, Vector3(s * 0.22, 0.24, 0.02)])
		b.append(["arm_%s_0" % side, 0, Vector3(s * 0.22, 0.58, 0.10)])
		b.append(["arm_%s_1" % side, b.size() - 1, Vector3(s * 0.30, 0.47, 0.25)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.13, 0.58, 0.42)])
	b.append(["treat", b.find_custom(func(x: Array) -> bool: return x[0] == "arm_r_1"), Vector3(0, 0.52, 0.425)])
	var clay := Sculpt.new([])
	for j in range(4):
		b.append(["tail_%d" % j, 0 if j == 0 else b.size() - 1, clay._curve(SPINE, [0.02, 0.28, 0.52, 0.76][j])])
	for i in range(FIRES.size()):
		b.append(["flame_%d" % i, b.find_custom(func(x: Array) -> bool: return x[0] == _part_of_tail(FIRES[i])), clay._curve(SPINE, minf(FIRES[i], 0.999))])
	DrawnFace.add_bones(b, 1, Vector3(0.135, 0.985, 0.33), Vector3(0.135, 1.075, 0.29), Vector3(0, 0.850, 0.410), Vector3(0, 0.740, 0.375))
	return b


static func _part_of_tail(t: float) -> String:
	return "tail_%d" % (0 if t < 0.28 else 1 if t < 0.52 else 2 if t < 0.76 else 3)


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.ball("body", Vector3(0, 0.40, 0.00), Vector3(0.28, 0.33, 0.26), MAIN, 0.07)
	c.ball("head", Vector3(0, 0.92, 0.08), Vector3(0.33, 0.28, 0.285), MAIN, 0.05)
	c.paint_as(2)
	c.ball("body", Vector3(0, 0.38, 0.16), Vector3(0.20, 0.25, 0.15), SECOND, 0.02)
	c.ball("head", Vector3(0, 0.825, 0.275), Vector3(0.175, 0.125, 0.135), SECOND, 0.04)
	c.paint_as(1)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	for b in c.blobs:
		if b.bone == 1:
			b.soft = 0.030
	_tail(c)
	_fluff(c)
	c.paint_as(0)
	_coal(c)
	c.orb("head", c.face_at(0, 0.915)[0], Vector3(0.036, 0.027, 0.026), PAW.darkened(0.4), Sculpt.WET)
	DrawnFace.cheeks(c, "head", 0.215, 0.870, 0.050, Color(1.0, 0.46, 0.42))
	DrawnFace.mouth(c, "head", 0.850, 0.090)
	# Two big front teeth that always show.
	for s in [-1.0, 1.0]:
		var at: Vector3 = c.face_at(s * 0.021, 0.828)[0]
		c.block("head", at + Vector3(0, 0, 0.014), Vector3(0.018, 0.026, 0.008), Color(1.0, 0.97, 0.88), Vector3(-8, 0, 0))
	DrawnFace.eyes(c, 0.135, 0.985, 0.046, 0.35)
	DrawnFace.brows(c, 0.140, 1.082, 0.042, 0.015, PAW, 1)
	return c


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	var ear := "ear_" + side
	c.paint_as(1)
	c.ball("head", Vector3(s * 0.185, 0.850, 0.205), Vector3(0.120, 0.100, 0.110), MAIN.lightened(0.10), 0.04)
	c.limb(ear, Vector3(s * 0.19, 1.10, 0.04), Vector3(s * 0.255, 1.29, 0.02), 0.088, 0.045, MAIN, 0.03)
	c.limb("arm_%s_0" % side, Vector3(s * 0.22, 0.58, 0.10), Vector3(s * 0.30, 0.47, 0.25), 0.074, 0.058, MAIN, 0.03)
	c.limb("arm_%s_1" % side, Vector3(s * 0.30, 0.47, 0.25), Vector3(s * 0.125, 0.515, 0.385), 0.056, 0.050, PAW, 0.02)
	c.ball("step_" + side, Vector3(s * 0.235, 0.20, 0.07), Vector3(0.130, 0.165, 0.185), MAIN, 0.04)
	c.ball("step_" + side, Vector3(s * 0.235, 0.060, 0.225), Vector3(0.092, 0.060, 0.155), PAW, 0.03)
	for t in range(3):
		c.ball("step_" + side, Vector3(s * 0.235 + (t - 1) * 0.055, 0.050, 0.360 - absf(t - 1.0) * 0.02), Vector3(0.034, 0.036, 0.046), PAW.lightened(0.06), 0.014)
		c.ball("arm_%s_1" % side, Vector3(s * (0.095 - t * 0.004), 0.555 - t * 0.036, 0.425 - t * 0.004), Vector3(0.036, 0.020, 0.026), PAW.lightened(0.06), 0.010)
	c.paint_as(2)
	c.ball(ear, Vector3(s * 0.222, 1.185, 0.086), Vector3(0.040, 0.082, 0.024), SECOND, 0.015)


static func _tail(c: Sculpt) -> void:
	c.paint_as(1)
	for i in range(18):
		var t := i / 18.0
		var u := (i + 1) / 18.0
		c.limb(_part_of_tail(t), c._curve(SPINE, t), c._curve(SPINE, minf(u, 0.999)), lerpf(0.105, 0.150, t), lerpf(0.105, 0.150, u), PAW.lerp(MAIN, t), 0.04)
	# Three tongues of fire at every stop, turned a little further each time.
	c.paint_as(3)
	for i in range(FIRES.size()):
		var t: float = FIRES[i]
		var at: Vector3 = c._curve(SPINE, minf(t, 0.999))
		var much := 0.20 + 0.17 * sin(minf(t + 0.08, 1.0) * PI * 0.85)
		for k in range(4):
			var a := i * 2.1 + TAU * k / 4.0
			var out := Vector3(sin(a), 0.30, cos(a) * 0.8 - 0.22).normalized()
			var h := much * (0.92 + 0.22 * sin(i * 3.7 + k * 2.3))
			if i == FIRES.size() - 1:
				out = Vector3(sin(a) * 0.55, 0.9, cos(a) * 0.5 - 0.1).normalized()
				h *= 1.15
			c.spike("flame_%d" % i, [at, at + out * h * 0.55, at + out * h * 0.76 + Vector3(0, h * 0.48, 0), at + out * h * 0.70 + Vector3(0, h * 1.15, 0)], [0.100, 0.096, 0.055, 0.003], FLAME, FLAME_TIP, 9, Sculpt.GLOW)


static func _fluff(c: Sculpt) -> void:
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		c.paint_as(1)
		for k in range(4):
			c.tuft("ear_" + side, Vector3(s * 0.252, 1.27, 0.02), Vector3(s * (0.05 + k * 0.18), 1, -0.15 + 0.1 * (k % 2)), 0.21 - k * 0.025, 0.040, PAW, PAW.darkened(0.25), -0.05)
		for k in range(3):
			c.tuft("head", Vector3(s * 0.275, 0.885 - k * 0.045, 0.13), Vector3(s, -0.25 - k * 0.25, -0.35), 0.14 - k * 0.012, 0.042, MAIN, MAIN.lightened(0.15), 0.1)
	# A fringe that will not lie flat, and a bib.
	for k in range(3):
		c.tuft("head", Vector3((k - 1) * 0.05, 1.175, 0.10), Vector3((k - 1) * 0.45, 1, 0.35), 0.16 - absf(k - 1.0) * 0.03, 0.040, MAIN, PAW, 0.25)
	c.paint_as(2)
	for row in range(2):
		for k in range(5):
			var x := (k - 2) * 0.062
			c.tuft("body", Vector3(x, 0.655 - row * 0.075, 0.205 + row * 0.045 - absf(x) * 0.35), Vector3(x * 2.0, -0.8, 0.45), 0.13, 0.044, SECOND.darkened(0.05 * row), SECOND, 0.15)


static func _coal(c: Sculpt) -> void:
	var at := Vector3(0, 0.52, 0.425)
	var black := Color(0.20, 0.15, 0.17)
	c.orb("treat", at, Vector3(0.092, 0.084, 0.082), black, Sculpt.PLATE)
	for p in [[0.5, 0.5, 0.7, 0.036], [-0.55, 0.3, 0.75, 0.030], [0.1, -0.35, 0.9, 0.034], [-0.2, 0.85, 0.4, 0.030], [0.75, -0.25, 0.5, 0.022]]:
		var n := Vector3(p[0], p[1], p[2]).normalized()
		c.orb("treat", at + n * Vector3(0.086, 0.078, 0.076), Vector3.ONE * float(p[3]) * Vector3(1, 0.6, 0.6), FLAME.lerp(FLAME_TIP, 0.35), Sculpt.GLOW)


static func gift_bones() -> Array:
	var b := [["hearth", -1, Vector3.ZERO]]
	for i in range(4):
		var a := TAU * i / 3.0 + 0.5
		b.append(["flame_%d" % i, 0, Vector3(0, 0.16, 0) if i == 3 else Vector3(sin(a) * 0.10, 0.12, cos(a) * 0.10)])
	return b


## A campfire on crossed logs inside a ring of stones. It rests on y = 0.
static func gift() -> Sculpt:
	var c := Sculpt.new(gift_bones())
	c.small_sides = 12
	var bark := Color(0.44, 0.27, 0.18)
	for i in range(11):
		var a := TAU * i / 11.0
		c.orb("hearth", Vector3(sin(a) * 0.285, 0.035, cos(a) * 0.285), Vector3(0.072, 0.058 + 0.010 * (i % 3), 0.060), Color(0.62, 0.60, 0.64).lightened(0.10 * (i % 2)), Sculpt.PLATE, 1.0, Vector3(0, rad_to_deg(a), 0))
	c.orb("hearth", Vector3(0, 0.02, 0), Vector3(0.25, 0.035, 0.25), FLAME.darkened(0.25), Sculpt.GLOW)
	for i in range(5):
		var a := TAU * i / 5.0 + 0.3
		var way := Vector3(sin(a), 0, cos(a))
		c.spike("hearth", [way * 0.25 + Vector3(0, 0.07, 0), way * -0.05 + Vector3(0, 0.25, 0)], [0.050, 0.046], bark, bark.darkened(0.25), 9, Sculpt.PLATE)
		c.orb("hearth", way * 0.256 + Vector3(0, 0.067, 0), Vector3.ONE * 0.049, Color(0.86, 0.68, 0.46), Sculpt.PLATE)
	for i in range(4):
		var root: Vector3 = gift_bones()[i + 1][2]
		var tall := 0.66 if i == 3 else 0.44
		for k in range(3):
			var a := TAU * k / 3.0 + i
			var out := Vector3(sin(a), 0, cos(a)) * 0.055
			c.spike("flame_%d" % i, [root + out * 0.5, root + out * 1.5 + Vector3(0, tall * 0.32, 0), root + out * 0.6 + Vector3(0, tall * 0.66, 0), root + out * 1.2 + Vector3(0, tall * (1.0 - 0.13 * k), 0)], [0.070, 0.092, 0.050, 0.003], FLAME, FLAME_TIP, 9, Sculpt.GLOW)
	return c
