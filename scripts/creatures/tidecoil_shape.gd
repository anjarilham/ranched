class_name TidecoilShape
extends RefCounted
## Tidecoil the Streamwyrm: an old river dragon, wise and half asleep, coiled up
## under a pearl of water. Faces +z and lies on y = 0. It passes on its pearl.
## After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.20, 0.42, 0.62)
const SECOND := Color(0.82, 0.91, 0.88)
const ACCENT := Color(0.26, 0.72, 0.70)
const PALETTE := [MAIN, SECOND, ACCENT]
const CORAL := Color(0.90, 0.50, 0.42)
const CORAL_TIP := Color(1.0, 0.78, 0.64)
const INK := Color(0.08, 0.06, 0.09)

const EYE := Vector3(0.098, 1.438, 0.404)
const PLAN := {
	"nod": 0.70, "glides": true, "tail": "floor",
	"nature": {"lid": 0.06, "smile": 0.10, "jaw": -0.15}, "down": [0.0, 0.0],
	"top": {"bone": "head", "at": Vector3(0, 1.520, 0.20), "size": 0.58, "tilt": -4.0},
	# High, so that the balls fly over its head from fin to fin.
	"toss": 1.9,
}
const GIFT := {"worn": true, "above": 0.36, "size": 1.35}
const NECK := [Vector3(0.06, 0.56, -0.20), Vector3(0.02, 0.80, -0.19), Vector3(0, 1.03, -0.07), Vector3(0, 1.24, 0.10)]


## The whole animal as one line, from the tip of its tail to the back of its head.
static func _line() -> Array:
	var points := []
	for p in [[-1.95, 0.76, 0.045], [-1.35, 0.75, 0.055], [-0.75, 0.72, 0.075], [-0.15, 0.64, 0.110]]:
		points.append(Vector3(sin(p[0]) * p[1], p[2], cos(p[0]) * p[1] * 0.94))
	for i in range(12):
		var a := 0.42 + i * 0.62
		var r := 0.53 * (1.0 - i * 0.022)
		points.append(Vector3(sin(a) * r, 0.145 + i * 0.027, cos(a) * r * 0.94))
	return points + [Vector3(0.06, 0.60, -0.22), Vector3(0.02, 0.82, -0.19), Vector3(0, 1.04, -0.07), Vector3(0, 1.24, 0.09), Vector3(0, 1.37, 0.24)]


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
		b.append(["ring_%d" % k, 0, Vector3(sin(TAU * k / 6.0) * 0.48, 0.20, cos(TAU * k / 6.0) * 0.45)])
	var line := _line()
	b.append(["tail_0", 0, line[3]])
	b.append(["tail_1", b.size() - 1, line[1]])
	for j in range(3):
		b.append(["neck_%d" % j, 0 if j == 0 else b.size() - 1, NECK[j]])
	var chest := b.size() - 2
	b.append(["head", b.size() - 1, NECK[3]])
	var head := b.size() - 1
	b.append(["jaw", head, Vector3(0, 1.300, 0.32)])
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["arm_%s_0" % side, chest, Vector3(s * 0.09, 0.90, -0.12)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.48, 1.02, -0.20)])
		b.append(["whisk_" + side, head, Vector3(s * 0.070, 1.345, 0.680)])
		b.append(["ear_" + side, head, Vector3(s * 0.13, 1.40, 0.20)])
	CreatureEyes.add_bones(b, head, EYE, 0.45, Vector3(0.105, 1.512, 0.40), Vector3(0, 1.300, 0.56))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	_body(c)
	_head(c)
	for b in c.blobs:
		if b.bone >= c.bone("head"):
			b.soft = 0.022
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
		var f := t * last
		var p := c._curve(line, t)
		var thick := lerpf(0.035, 0.155, smoothstep(0.0, 0.34, t))
		thick = lerpf(thick, 0.114, smoothstep(0.68, 0.95, t))
		var band := MAIN.lightened(0.08) if (i / 2) % 2 == 0 else MAIN
		var s := c.limb(_bone_at(f, p), p, c._curve(line, minf(u, 0.9999)), thick, thick, band, 0.02)
		s.soft = 0.09
	# Broad pale plates down its throat.
	c.paint_as(2)
	for i in range(8):
		var t := (i + 0.5) / 8.0
		var p := Vector3(0.01 * (1.0 - t), lerpf(0.66, 1.235, t), -0.07 + 0.235 * t * t)
		c.ball("neck_%d" % (0 if p.y < 0.82 else 1 if p.y < 1.03 else 2), p, Vector3(0.094 - 0.010 * t, 0.046, 0.064), SECOND, 0.010)
	c.paint_as(1)


static func _head(c: Sculpt) -> void:
	c.paint_as(1)
	c.ball("head", Vector3(0, 1.400, 0.28), Vector3(0.172, 0.135, 0.19), MAIN, 0.05)
	c.limb("head", Vector3(0, 1.385, 0.40), Vector3(0, 1.362, 0.60), 0.098, 0.082, MAIN, 0.05)
	c.ball("head", Vector3(0, 1.385, 0.665), Vector3(0.084, 0.056, 0.048), MAIN.lightened(0.10), 0.03)
	for s in [-1.0, 1.0]:
		# Cheekbones, and folds of old skin along the snout.
		c.ball("head", Vector3(s * 0.125, 1.345, 0.32), Vector3(0.058, 0.050, 0.085), MAIN.lightened(0.06), 0.03)
		c.limb("head", Vector3(s * 0.070, 1.425, 0.46), Vector3(s * 0.062, 1.405, 0.60), 0.020, 0.014, MAIN.lightened(0.05), 0.014)
		CreatureEyes.sculpted(c, "amber", "head", s, Vector3(s * EYE.x, EYE.y, EYE.z), 0.049, MAIN, 0.45)
	c.paint_as(2)
	c.limb("jaw", Vector3(0, 1.268, 0.30), Vector3(0, 1.252, 0.585), 0.076, 0.058, SECOND, 0.016)
	c.paint_as(0)
	var mouth := c.box("head", Vector3(0, 1.291, 0.58), Vector3(0.105, 0.012, 0.150), 0.010, Color(0.48, 0.09, 0.11), 0.012, Vector3(3, 0, 0))
	mouth.cut = true
	mouth.kind = Sculpt.WET
	c.orb("head", Vector3(0, 1.290, 0.44), Vector3(0.060, 0.040, 0.100), Color(0.15, 0.03, 0.06), Sculpt.WET)
	c.orb("jaw", Vector3(0, 1.282, 0.53), Vector3(0.036, 0.016, 0.085), Color(0.78, 0.30, 0.34), Sculpt.WET)


static func _fins(c: Sculpt) -> void:
	c.paint_as(1, 3)
	# A crest from the brow down its back, and low fins along the coil.
	for k in range(9):
		var t := k / 8.0
		var from := Vector3(0, 1.49 - t * 0.66, 0.20 - t * 0.40)
		var at := "head" if k < 3 else "neck_2" if k < 5 else "neck_1" if k < 8 else "neck_0"
		var tall := 0.17 + 0.10 * sin((t * 0.8 + 0.2) * PI)
		c.blade(at, [from, from + Vector3(0, tall * 0.55, -tall * 0.50), from + Vector3(0, tall * 0.62, -tall * 1.20)], [0.045, 0.064, 0.006], Vector3.RIGHT, MAIN, ACCENT)
	var line := _line()
	var last := line.size() - 1.0
	for k in range(17):
		var f := 3.4 + k * 0.52
		var p := c._curve(line, f / last)
		var along := (c._curve(line, (f + 0.1) / last) - c._curve(line, (f - 0.1) / last)).normalized()
		var out := Vector3(p.x, 0, p.z).normalized()
		var up := (out * 0.55 + Vector3.UP).normalized()
		var from := p + up * 0.115
		c.blade(_bone_at(f, p), [from, from + up * 0.065 - along * 0.05, from + up * 0.085 - along * 0.13], [0.046, 0.046, 0.005], out.cross(along).normalized().cross(along).normalized().cross(along), MAIN, ACCENT, 0.012)
	# The fan at the end of its tail.
	var tip: Vector3 = line[0]
	var away: Vector3 = (line[0] - line[1]).normalized()
	for k in range(5):
		var way := away.rotated(Vector3.UP, (k - 2) * 0.34)
		c.blade("tail_1", [tip, tip + way * 0.13 + Vector3(0, 0.035, 0), tip + way * (0.29 - absf(k - 2.0) * 0.03) + Vector3(0, 0.055, 0)], [0.020, 0.052, 0.006], Vector3.UP, MAIN, ACCENT)
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		c.paint_as(1, 3)
		for k in range(5):
			c.blade("ear_" + side, [Vector3(s * 0.13, 1.43 - k * 0.028, 0.21), Vector3(s * 0.26, 1.475 - k * 0.070, 0.13), Vector3(s * (0.40 - k * 0.028), 1.52 - k * 0.110, 0.03)], [0.020, 0.050, 0.004], Vector3(0, 0.2, 1), MAIN, ACCENT)
		# Flippers: what it slaps with.
		for k in range(4):
			c.blade("arm_%s_0" % side, [Vector3(s * 0.08, 0.93 - k * 0.030, -0.12), Vector3(s * 0.28, 1.05 - k * 0.085, -0.14), Vector3(s * (0.49 - k * 0.030), 1.03 - k * 0.135, -0.24)], [0.030, 0.062, 0.007], Vector3(0, 0.3, 1), MAIN, ACCENT, 0.018)
		# Antlers of coral.
		c.paint_as(0)
		var h := [Vector3(s * 0.100, 1.49, 0.17), Vector3(s * 0.185, 1.65, 0.07), Vector3(s * 0.285, 1.80, 0.04)]
		c.spike("head", h, [0.036, 0.029, 0.012], CORAL, CORAL_TIP, 9)
		var half := c._curve(h, 0.72)
		for twig in [[h[1], Vector3(s * 0.00, 0.13, 0.08), 0.024], [half, Vector3(s * 0.125, 0.015, -0.03), 0.020], [c._curve(h, 0.30), Vector3(s * 0.10, 0.03, 0.05), 0.020]]:
			c.spike("head", [twig[0], twig[0] + twig[1]], [twig[2], 0.008], CORAL, CORAL_TIP, 7)


static func _face(c: Sculpt) -> void:
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		# Eyebrows like an old man's.
		c.paint_as(2)
		for k in range(4):
			c.tuft("brow_" + side, Vector3(s * (0.060 + k * 0.028), 1.516 - k * 0.002, 0.420 - k * 0.020), Vector3(s * (0.65 + k * 0.25), 0.42 - k * 0.12, 0.35), 0.100 + k * 0.014, 0.024, SECOND, SECOND, 0.22)
		c.paint_as(3, 2)
		c.spike("whisk_" + side, [Vector3(s * 0.066, 1.350, 0.680), Vector3(s * 0.20, 1.315, 0.78), Vector3(s * 0.34, 1.10, 0.76), Vector3(s * 0.43, 0.97, 0.62), Vector3(s * 0.54, 1.01, 0.53)], [0.018, 0.016, 0.012, 0.008, 0.002], ACCENT, SECOND, 8, Sculpt.HIDE)
		c.paint_as(0)
		# The line of its mouth, and a nostril.
		c.spike("lip_" + side, [Vector3(s * 0.082, 1.306, 0.60), Vector3(s * 0.112, 1.300, 0.48), Vector3(s * 0.140, 1.322, 0.37)], [0.005, 0.010, 0.005], INK, INK, 6, Sculpt.PLATE)
		c.orb("head", Vector3(s * 0.038, 1.400, 0.704), Vector3(0.013, 0.010, 0.010), INK, Sculpt.WET)
		c.spike("head", [Vector3(s * 0.058, 1.315, 0.640), Vector3(s * 0.062, 1.255, 0.655)], [0.013, 0.002], Color(0.95, 0.88, 0.68), Color(0.95, 0.88, 0.68), 7, Sculpt.WET)
	c.paint_as(2)
	for k in range(7):
		var x := (k - 3) * 0.022
		c.tuft("jaw", Vector3(x, 1.215, 0.560 - absf(x) * 0.6), Vector3(x * 5.0, -1, 0.12), 0.25 - absf(x) * 1.7, 0.032, SECOND, SECOND, 0.0)


static func gift_bones() -> Array:
	var b := [["pearl", -1, Vector3(0, 0.17, 0)]]
	for i in range(5):
		var a := TAU * i / 5.0
		b.append(["moon_%d" % i, -1, Vector3(sin(a) * 0.27, 0.17 + 0.05 * sin(i * 2.5), cos(a) * 0.27)])
	return b


## A floating pearl of water, with drops that circle it. Its lowest point is y = 0.
static func gift() -> Sculpt:
	var c := Sculpt.new(gift_bones())
	c.orb("pearl", Vector3(0, 0.17, 0), Vector3.ONE * 0.165, Color(0.44, 0.74, 0.84), Sculpt.GLOW, 1.0, Vector3.ZERO, Color(0.16, 0.44, 0.64), Vector3(-0.35, 0.45, 0.8))
	# A curl of foam and a small fish of light inside, close under the skin.
	for side in range(3):
		var points := []
		for i in range(9):
			var a := i * 0.34 + side * TAU / 3.0
			var high := -0.55 + i * 0.13
			points.append(Vector3(0, 0.17, 0) + Vector3(sin(a) * cos(high), sin(high), cos(a) * cos(high)) * 0.163)
		c.spike("pearl", points, [0.004, 0.013, 0.004], Color(0.56, 0.82, 0.90), Color(0.56, 0.82, 0.90), 6, Sculpt.GLOW)
	for i in range(5):
		c.orb("moon_%d" % i, gift_bones()[i + 1][2], Vector3.ONE * (0.036 - 0.005 * (i % 3)), Color(0.50, 0.82, 0.95), Sculpt.WET)
	return c
