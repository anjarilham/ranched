class_name ReefHoodShape
extends RefCounted
## The Reef hood: a banded sea serpent that spreads a hood of fins when it means
## it, and folds it away to rest. It wears a crown of living coral with two small
## fish that never leave it, and passes that on. Faces +z and lies on y = 0. After
## a change, run tools/bake_creatures.gd.

const MAIN := Color(0.05, 0.43, 0.35)
const SECOND := Color(0.95, 0.86, 0.64)
const ACCENT := Color(0.96, 0.43, 0.28)
const PALETTE := [MAIN, SECOND, ACCENT]
const INK := Color(0.08, 0.06, 0.09)

const EYE := Vector3(0.122, 1.512, 0.340)
const PLAN := {
	"nod": 0.60, "glides": true, "tail": "floor", "tall": 2.15,
	"nature": {"slant": 0.35, "brow": -0.10, "jaw": -0.05}, "down": [0.0, 0.0],
	"top": {"bone": "head", "at": Vector3(0, 1.555, 0.140), "size": 0.64, "tilt": -6.0},
	"toss": 1.9,
}
const GIFT := {"worn": true}
const NECK := [Vector3(0.06, 0.58, -0.22), Vector3(0.02, 0.86, -0.25), Vector3(0, 1.12, -0.14), Vector3(0, 1.34, 0.07)]
## How far each rib of the hood reaches, from the top one down.
const RIBS := [0.46, 0.58, 0.64, 0.60, 0.50, 0.36]


## The whole animal as one line, from the tip of its tail to the back of its head.
static func _line() -> Array:
	var points := []
	for p in [[-1.95, 0.80, 0.045], [-1.35, 0.79, 0.055], [-0.75, 0.75, 0.075], [-0.15, 0.66, 0.110]]:
		points.append(Vector3(sin(p[0]) * p[1], p[2], cos(p[0]) * p[1] * 0.94))
	for i in range(12):
		var a := 0.42 + i * 0.62
		var r := 0.54 * (1.0 - i * 0.022)
		points.append(Vector3(sin(a) * r, 0.155 + i * 0.028, cos(a) * r * 0.94))
	return points + [Vector3(0.06, 0.62, -0.24), Vector3(0.02, 0.88, -0.25), Vector3(0, 1.13, -0.14), Vector3(0, 1.34, 0.05), Vector3(0, 1.45, 0.18)]


static func _bone_at(f: float, p: Vector3) -> String:
	if f < 1.0:
		return "tail_1"
	if f < 2.6:
		return "tail_0"
	if f < 15.4:
		return "ring_%d" % (roundi(fposmod(atan2(p.x, p.z), TAU) / TAU * 6.0) % 6)
	return "neck_%d" % clampi(int(f - 15.4), 0, 2)


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.15, 0)]]
	for k in range(6):
		b.append(["ring_%d" % k, 0, Vector3(sin(TAU * k / 6.0) * 0.49, 0.21, cos(TAU * k / 6.0) * 0.46)])
	var line := _line()
	b.append(["tail_0", 0, line[3]])
	b.append(["tail_1", b.size() - 1, line[1]])
	for j in range(3):
		b.append(["neck_%d" % j, 0 if j == 0 else b.size() - 1, NECK[j]])
	var chest := b.size() - 1
	b.append(["head", chest, NECK[3]])
	var head := b.size() - 1
	b.append(["jaw", head, Vector3(0, 1.365, 0.24)])
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["hood_" + side, chest, Vector3(s * 0.09, 1.18, -0.06)])
		b.append(["arm_%s_0" % side, chest - 2, Vector3(s * 0.10, 0.74, -0.22)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.52, 0.84, 0.22)])
	CreatureEyes.add_bones(b, head, EYE, 0.50, Vector3(0.125, 1.575, 0.32), Vector3(0, 1.362, 0.50))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	_body(c)
	_head(c)
	for b in c.blobs:
		if b.bone >= c.bone("head"):
			b.soft = 0.022
	for s in [-1.0, 1.0]:
		_hood(c, s)
	_fins(c)
	_face(c)
	return c


static func _body(c: Sculpt) -> void:
	c.paint_as(1)
	var line := _line()
	var last := line.size() - 1
	var n := last * 3
	for i in range(n):
		var t := float(i) / n
		var u := float(i + 1) / n
		var p := c._curve(line, t)
		var thick := lerpf(0.035, 0.165, smoothstep(0.0, 0.34, t))
		thick = lerpf(thick, 0.122, smoothstep(0.68, 0.95, t))
		# Dark rings, like a sea snake's.
		var band := MAIN.darkened(0.45) if (i / 2) % 3 == 0 else MAIN
		c.limb(_bone_at(t * last, p), p, c._curve(line, minf(u, 0.9999)), thick, thick, band, 0.012).soft = 0.09
	c.paint_as(2)
	for i in range(9):
		var t := (i + 0.5) / 9.0
		var p := Vector3(0.01 * (1.0 - t), lerpf(0.68, 1.31, t), lerpf(-0.13, 0.115, t * t))
		c.ball("neck_%d" % (0 if p.y < 0.88 else 1 if p.y < 1.12 else 2), p, Vector3(0.104 - 0.010 * t, 0.046, 0.066), SECOND, 0.010)
	c.paint_as(1)


static func _head(c: Sculpt) -> void:
	c.paint_as(1)
	# Broad and flat, with heavy cheeks.
	c.ball("head", Vector3(0, 1.475, 0.20), Vector3(0.198, 0.116, 0.215), MAIN, 0.05)
	c.limb("head", Vector3(0, 1.462, 0.33), Vector3(0, 1.448, 0.520), 0.112, 0.086, MAIN, 0.05)
	for s in [-1.0, 1.0]:
		c.ball("head", Vector3(s * 0.140, 1.425, 0.20), Vector3(0.072, 0.056, 0.110), MAIN.lightened(0.06), 0.03)
		CreatureEyes.sculpted(c, "amber", "head", s, Vector3(s * EYE.x, EYE.y, EYE.z), 0.046, MAIN, 0.50)
	c.paint_as(2)
	c.limb("jaw", Vector3(0, 1.322, 0.24), Vector3(0, 1.318, 0.500), 0.084, 0.062, SECOND, 0.014)
	c.paint_as(0)
	var mouth := c.box("head", Vector3(0, 1.366, 0.48), Vector3(0.150, 0.019, 0.180), 0.010, Color(0.48, 0.09, 0.11), 0.010)
	mouth.cut = true
	mouth.kind = Sculpt.WET
	c.orb("head", Vector3(0, 1.366, 0.34), Vector3(0.074, 0.050, 0.110), Color(0.15, 0.03, 0.06), Sculpt.WET)
	c.orb("jaw", Vector3(0, 1.352, 0.45), Vector3(0.036, 0.016, 0.090), Color(0.78, 0.30, 0.34), Sculpt.WET)


static func _ribs(s: float) -> Array:
	var ribs := []
	for k in range(6):
		var a := lerpf(1.20, -0.75, k / 5.0)
		var long: float = RIBS[k]
		var root := Vector3(s * 0.085, 1.375 - k * 0.088, 0.035 - k * 0.052)
		ribs.append([root, root + Vector3(s * cos(a) * long * 0.55, sin(a) * long * 0.55, -0.01), root + Vector3(s * cos(a) * long, sin(a) * long, 0.09)])
	return ribs


static func _hood(c: Sculpt, s: float) -> void:
	var at := "hood_l" if s < 0.0 else "hood_r"
	var ribs := _ribs(s)
	c.paint_as(1, 3)
	for k in range(5):
		_web(c, at, ribs[k], ribs[k + 1], s)
	c.paint_as(1, 2)
	for r in ribs:
		c.spike(at, [r[0], r[1], r[2], r[2] + (r[2] - r[1]).normalized() * 0.07], [0.026, 0.021, 0.014, 0.002], MAIN, SECOND, 7)
	# A false eye on each side, to look bigger than it is.
	var spot := c._curve(ribs[2], 0.62).lerp(c._curve(ribs[3], 0.62), 0.5)
	for ring in [[0.094, 0.012, SECOND, 2], [0.066, 0.017, MAIN.darkened(0.55), 1], [0.030, 0.021, ACCENT, 3]]:
		c.paint_as(ring[3])
		c.orb(at, spot, Vector3(ring[0], ring[0], ring[1]), ring[2], Sculpt.HIDE, 1.0, Vector3(0, s * -12.0, 0))


## The skin between two ribs, hanging in a little at the rim. Both sides of it.
static func _web(c: Sculpt, at: String, a: Array, b: Array, s: float) -> void:
	var long := 9
	var wide := 6
	var n := ((a[2] - a[0]) as Vector3).cross(b[2] - b[0]).normalized() * -s
	if n.z < 0.0:
		n = -n
	for face in [1.0, -1.0]:
		var first := c._verts.size()
		for i in range(long + 1):
			for j in range(wide + 1):
				var u := float(j) / wide
				var t := float(i) / long * (1.0 - 0.60 * u * (1.0 - u))
				var p := c._curve(a, minf(t, 0.999)).lerp(c._curve(b, minf(t, 0.999)), u)
				var out := (p - (a[0] as Vector3)).normalized()
				c._along = smoothstep(0.30, 0.95, t)
				c._point(at, p + n * 0.007 * face, n * face, out if i == long else n * face, MAIN.lerp(ACCENT, c._along), Sculpt.HIDE, 1.0, 0.3 if i == long else 0.0)
		for i in range(long):
			for j in range(wide):
				var q := first + i * (wide + 1) + j
				if face * s > 0.0:
					c._quad(q, q + wide + 1, q + wide + 2, q + 1)
				else:
					c._quad(q, q + 1, q + wide + 2, q + wide + 1)
	c._along = 0.0


static func _fins(c: Sculpt) -> void:
	c.paint_as(1, 3)
	var line := _line()
	var last := line.size() - 1.0
	for k in range(15):
		var f := 3.4 + k * 0.60
		var p := c._curve(line, f / last)
		var along := (c._curve(line, (f + 0.1) / last) - c._curve(line, (f - 0.1) / last)).normalized()
		var up := (Vector3(p.x, 0, p.z).normalized() * 0.55 + Vector3.UP).normalized()
		var from := p + up * 0.125
		c.spike(_bone_at(f, p), [from, from + up * 0.050 - along * 0.03, from + up * 0.090 - along * 0.10], [0.040, 0.030, 0.003], MAIN, ACCENT, 7, Sculpt.HIDE)
	var tip: Vector3 = line[0]
	var away: Vector3 = (line[0] - line[1]).normalized()
	for k in range(5):
		var way := away.rotated(Vector3.UP, (k - 2) * 0.34)
		c.blade("tail_1", [tip, tip + way * 0.13 + Vector3(0, 0.035, 0), tip + way * (0.29 - absf(k - 2.0) * 0.03) + Vector3(0, 0.055, 0)], [0.020, 0.052, 0.006], Vector3.UP, MAIN, ACCENT)
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		for k in range(4):
			c.blade("arm_%s_0" % side, [Vector3(s * 0.08, 0.78 - k * 0.030, -0.22), Vector3(s * 0.33, 0.88 - k * 0.070, 0.00), Vector3(s * (0.53 - k * 0.030), 0.84 - k * 0.100, 0.22 - k * 0.02)], [0.030, 0.060, 0.007], Vector3(-s * 0.5, 0.3, 1), MAIN, ACCENT, 0.018)


static func _face(c: Sculpt) -> void:
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		c.paint_as(3, 2)
		# Ridges of horn for brows.
		c.spike("brow_" + side, [Vector3(s * 0.055, 1.548, 0.405), Vector3(s * 0.122, 1.577, 0.350), Vector3(s * 0.205, 1.590, 0.230), Vector3(s * 0.255, 1.615, 0.140)], [0.018, 0.028, 0.020, 0.003], ACCENT, SECOND, 7)
		c.paint_as(0)
		c.spike("lip_" + side, [Vector3(s * 0.086, 1.384, 0.540), Vector3(s * 0.120, 1.380, 0.42), Vector3(s * 0.176, 1.404, 0.28)], [0.005, 0.011, 0.005], INK, INK, 6, Sculpt.PLATE)
		c.spike("head", [Vector3(s * 0.060, 1.400, 0.560), Vector3(s * 0.064, 1.330, 0.590), Vector3(s * 0.062, 1.270, 0.580)], [0.021, 0.014, 0.002], Color(1, 0.97, 0.86), Color(1, 0.97, 0.86), 7, Sculpt.PLATE)
		c.orb("head", Vector3(s * 0.040, 1.490, 0.590), Vector3(0.014, 0.010, 0.011), INK, Sculpt.WET)


static func gift_bones() -> Array:
	var b := [["reef", -1, Vector3.ZERO]]
	for i in range(2):
		b.append(["fish_%d" % i, -1, _fish(i)])
	return b


static func _fish(i: int) -> Vector3:
	return Vector3(sin(PI * i + 0.5) * 0.46, 0.30 + 0.20 * i, cos(PI * i + 0.5) * 0.46)


## A ring of reef with coral growing on it, and two fish that swim round. It rests
## on y = 0.
static func gift() -> Sculpt:
	var c := Sculpt.new(gift_bones())
	c.small_sides = 12
	var coral := Color(1.0, 0.47, 0.34)
	var tip := Color(1.0, 0.84, 0.68)
	var pink := Color(1.0, 0.50, 0.68)
	for i in range(10):
		var a := TAU * i / 10.0
		c.orb("reef", Vector3(sin(a) * 0.225, 0.035, cos(a) * 0.225), Vector3(0.088, 0.060 + 0.012 * (i % 3), 0.072), Color(0.80, 0.70, 0.56).lightened(0.12 * (i % 2)), Sculpt.PLATE, 1.0, Vector3(0, rad_to_deg(a), 0))
	c.orb("reef", Vector3(0, 0.03, 0), Vector3(0.20, 0.060, 0.20), Color(0.66, 0.58, 0.50), Sculpt.PLATE)
	for i in range(7):
		var a := TAU * i / 7.0 + 0.2
		var out := Vector3(sin(a), 0, cos(a))
		var tall: float = [0.52, 0.36, 0.44][i % 3]
		var col: Color = [coral, pink, coral.lightened(0.12)][i % 3]
		var from := out * 0.185 + Vector3(0, 0.05, 0)
		var stem := [from, from + out * 0.055 + Vector3(0, tall * 0.5, 0), from + out * 0.075 + Vector3(0, tall, 0)]
		c.spike("reef", stem, [0.054, 0.045, 0.030], col, tip, 9, Sculpt.PLATE)
		c.orb("reef", stem[2], Vector3.ONE * 0.037, tip, Sculpt.PLATE)
		for e in [-1.0, 1.0]:
			var side := out.rotated(Vector3.UP, e * 1.2)
			var fork := c._curve(stem, 0.42 + 0.12 * e)
			var end := fork + side * 0.085 + Vector3(0, tall * 0.28, 0)
			c.spike("reef", [fork, fork + side * 0.065 + Vector3(0, tall * 0.08, 0), end], [0.034, 0.030, 0.022], col, tip, 8, Sculpt.PLATE)
			c.orb("reef", end, Vector3.ONE * 0.028, tip, Sculpt.PLATE)
	# A starfish that lives in front.
	for k in range(5):
		var a := TAU * k / 5.0
		c.spike("reef", [Vector3(0, 0.090, 0.300), Vector3(sin(a) * 0.095, 0.090 + cos(a) * 0.095, 0.300)], [0.032, 0.010], Color(0.98, 0.78, 0.30), Color(1.0, 0.88, 0.52), 7, Sculpt.PLATE)
	for i in range(2):
		var at := _fish(i)
		# They swim the way the crown turns them.
		var ahead := Vector3(at.z, 0, -at.x).normalized()
		var col: Color = [Color(1.0, 0.70, 0.20), Color(0.34, 0.62, 0.92)][i]
		var yaw := rad_to_deg(atan2(ahead.x, ahead.z))
		c.orb("fish_%d" % i, at, Vector3(0.036, 0.062, 0.092), col, Sculpt.HIDE, 1.0, Vector3(0, yaw, 0))
		c.orb("fish_%d" % i, at + ahead * 0.006, Vector3(0.038, 0.064, 0.020), Color(1.0, 0.97, 0.90), Sculpt.HIDE, 1.0, Vector3(0, yaw, 0))
		for e in [-1.0, 1.0]:
			c.blade("fish_%d" % i, [at - ahead * 0.075, at - ahead * 0.125 + Vector3(0, e * 0.035, 0), at - ahead * 0.155 + Vector3(0, e * 0.075, 0)], [0.016, 0.030, 0.010], ahead.cross(Vector3.UP), col, col.lightened(0.3), 0.012)
			c.orb("fish_%d" % i, at + ahead * 0.055 + ahead.cross(Vector3.UP) * e * 0.030 + Vector3(0, 0.014, 0), Vector3.ONE * 0.013, INK, Sculpt.WET)
	return c
