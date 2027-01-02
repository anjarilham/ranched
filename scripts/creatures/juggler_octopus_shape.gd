class_name JugglerOctopusShape
extends RefCounted
## The Juggler octopus: it stands on six arms and never stops performing with the
## other two. Faces +z, feet at y = 0. It passes on its juggling balls.
## After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.70, 0.42, 0.96)
const SECOND := Color(1.0, 0.72, 0.86)
const ACCENT := Color(1.0, 0.80, 0.22)
const BROW := Color(0.36, 0.17, 0.60)
const PALETTE := [MAIN, SECOND, ACCENT]
const BALLS := [ACCENT, Color(0.30, 0.82, 0.74), Color(1.0, 0.42, 0.36)]

## What the body needs to know to move and to carry another's part: see SculptedBody.
const PLAN := {
	"clean": true, "nod": 0.55, "swings": true,
	"nature": {"jaw": 0.18, "smile": 0.22, "brow": 0.25}, "down": [1.42, 0.64],
	"top": {"bone": "head", "at": Vector3(0, 1.175, -0.05), "size": 0.66, "tilt": -5.0},
}
const GIFT := {"juggled": true}


static func _leg(k: int) -> Array:
	var a := TAU * (k + 0.5) / 6.0
	var d := Vector3(sin(a), 0, cos(a))
	var t := Vector3(cos(a), 0, -sin(a)) * (1.0 if k % 2 == 0 else -1.0)
	return [d * 0.12 + Vector3(0, 0.46, 0), d * 0.33 + Vector3(0, 0.15, 0), d * 0.56 + Vector3(0, 0.075, 0) + t * 0.05, d * 0.71 + Vector3(0, 0.16, 0) + t * 0.14, d * 0.69 + Vector3(0, 0.29, 0) + t * 0.21, d * 0.58 + Vector3(0, 0.27, 0) + t * 0.22]


static func _arm(s: float) -> Array:
	return [Vector3(s * 0.18, 0.55, 0.06), Vector3(s * 0.45, 0.56, 0.15), Vector3(s * 0.62, 0.78, 0.18), Vector3(s * 0.60, 1.02, 0.20), Vector3(s * 0.49, 1.09, 0.22)]


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.46, 0)], ["head", 0, Vector3(0, 0.60, 0)]]
	for k in range(6):
		var p := _leg(k)
		b.append(["foot_%d_0" % k, 0, p[0]])
		b.append(["foot_%d_1" % k, b.size() - 1, p[1]])
		b.append(["foot_%d_2" % k, b.size() - 1, p[2]])
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var p := _arm(s)
		b.append(["arm_%s_0" % side, 0, p[0]])
		b.append(["arm_%s_1" % side, b.size() - 1, p[1]])
		b.append(["arm_%s_2" % side, b.size() - 1, p[2]])
		b.append(["hand_" + side, b.size() - 1, p[3] + Vector3(s * -0.03, 0.13, 0.02)])
	DrawnFace.add_bones(b, 1, Vector3(0.145, 0.93, 0.275), Vector3(0.15, 1.03, 0.26), Vector3(0, 0.815, 0.322), Vector3(0, 0.705, 0.290))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.ball("head", Vector3(0, 0.88, -0.04), Vector3(0.36, 0.36, 0.35), MAIN, 0.06)
	# The bag of its head leans back a little.
	c.ball("head", Vector3(0, 0.98, -0.16), Vector3(0.29, 0.27, 0.27), MAIN, 0.08)
	c.ball("body", Vector3(0, 0.52, 0), Vector3(0.25, 0.20, 0.24), MAIN, 0.10)
	for k in range(6):
		_tentacle(c, "foot_%d_" % k, _leg(k), 0.115, 0.036, [0.30, 0.56])
	for s in [-1.0, 1.0]:
		_tentacle(c, "arm_%s_" % ("l" if s < 0.0 else "r"), _arm(s), 0.095, 0.042, [0.27, 0.55])
	for b in c.blobs:
		if b.bone == 1:
			b.soft = 0.035
	_suckers(c)
	# Freckles, more of them at the back where the face leaves room.
	c.paint_as(2)
	for d in [[-0.5, 1.9, 1.0, 0.050], [0.1, 2.1, 0.9, 0.034], [0.55, 1.7, 1.0, 0.038], [-1.0, 1.0, 0.2, 0.036], [1.0, 1.2, 0.1, 0.050], [-0.7, 1.3, -0.9, 0.060], [0.5, 0.9, -1.1, 0.046], [0.0, 1.9, -0.9, 0.040], [-0.2, 0.3, -1.2, 0.036], [1.1, 0.4, -0.6, 0.032], [-1.1, 0.3, -0.5, 0.044]]:
		var way := Vector3(d[0], d[1], d[2]).normalized()
		c.spot("head", Vector3(0, 0.90, -0.05) + way * 1.5, Vector3(0, 0.90, -0.05), Vector2(d[3], d[3] * 0.75), SECOND)
	DrawnFace.cheeks(c, "head", 0.235, 0.815, 0.055, Color(1.0, 0.42, 0.52))
	DrawnFace.mouth(c, "head", 0.815, 0.105)
	DrawnFace.eyes(c, 0.145, 0.93, 0.050, 0.35)
	DrawnFace.brows(c, 0.15, 1.035, 0.040, 0.014, BROW, 1)
	return c


static func _tentacle(c: Sculpt, at: String, points: Array, thick: float, thin: float, cuts: Array) -> void:
	var n := (points.size() - 1) * 3
	for i in range(n):
		var t := float(i) / n
		var u := float(i + 1) / n
		c.paint_as(1 if t < 0.72 else 2)
		var which := 0 if t < cuts[0] else (1 if t < cuts[1] else 2)
		var s := c.limb(at + str(which), c._curve(points, t), c._curve(points, minf(u, 0.9999)), lerpf(thick, thin, t), lerpf(thick, thin, u), MAIN.lerp(SECOND, smoothstep(0.35, 0.95, t)), 0.03)
		s.soft = 0.05
	c.paint_as(1)


static func _suckers(c: Sculpt) -> void:
	c.small_sides = 9
	c.paint_as(2)
	var pale := SECOND.lightened(0.45)
	for k in range(6):
		var p := _leg(k)
		var a := TAU * (k + 0.5) / 6.0
		var across := Vector3(cos(a), 0, -sin(a))
		for i in range(9):
			var t := 0.50 + i * 0.054
			var along := (c._curve(p, t + 0.02) - c._curve(p, t - 0.02)).normalized()
			_sucker(c, "foot_%d_%d" % [k, 1 if t < 0.56 else 2], c._curve(p, t), across.cross(along).normalized(), 0.030 - i * 0.0018, pale)
	for s in [-1.0, 1.0]:
		var p := _arm(s)
		for i in range(8):
			var t := 0.36 + i * 0.078
			_sucker(c, "arm_%s_%d" % ["l" if s < 0.0 else "r", 1 if t < 0.55 else 2], c._curve(p, minf(t, 0.999)), Vector3(s * -0.5, 0.15, 0.85).normalized(), 0.029 - i * 0.0016, pale)
	c.small_sides = 24


static func _sucker(c: Sculpt, at: String, from: Vector3, way: Vector3, r: float, col: Color) -> void:
	var hit := c.touch(from + way * 0.16, from)
	var turn := Basis(Quaternion(Vector3.UP, hit[1])).get_euler() * 180.0 / PI
	c.orb(at, hit[0], Vector3(r, r * 0.42, r), col, Sculpt.HIDE, 1.0, turn)
	c.orb(at, hit[0] + hit[1] * r * 0.30, Vector3(r * 0.45, r * 0.22, r * 0.45), col.darkened(0.28), Sculpt.HIDE, 1.0, turn)


static func gift_bones() -> Array:
	return [["ball_0", -1, Vector3.ZERO], ["ball_1", -1, Vector3.ZERO], ["ball_2", -1, Vector3.ZERO]]


## Three balls, each with a stripe and a star, so that you see them spin.
static func gift() -> Sculpt:
	var c := Sculpt.new(gift_bones())
	for i in range(3):
		var at := "ball_%d" % i
		c.orb(at, Vector3.ZERO, Vector3.ONE * 0.092, BALLS[i], Sculpt.WET)
		c.hoop(at, Vector3.ZERO, Vector3(0.3, 1, 0.2).normalized(), 0.088, 0.013, Color(1.0, 0.96, 0.84))
	return c
