class_name CottageCrabShape
extends RefCounted
## The Cottage crab: a cheerful crab that lives in a real little house. Faces +z,
## feet at y = 0. It passes on its cottage. After a change, run tools/bake_creatures.gd.

const MAIN := Color(1.0, 0.48, 0.28)
const SECOND := Color(1.0, 0.80, 0.56)
const ACCENT := Color(0.42, 0.62, 0.86)
const PALETTE := [MAIN, SECOND, ACCENT]

const WALL := Color(1.0, 0.92, 0.76)
const ROOF := Color(0.42, 0.62, 0.86)
const BEAM := Color(0.50, 0.32, 0.22)
const BRICK := Color(0.80, 0.46, 0.36)
const LAMP := Color(1.0, 0.86, 0.42)
const GREEN := Color(0.42, 0.68, 0.30)

const EYE := Vector3(0.150, 0.740, 0.405)
const PLAN := {
	"clean": true, "nod": 0.28, "sidles": true,
	"nature": {"jaw": 0.16, "smile": 0.20}, "down": [1.42, 0.80],
	"top": {"bone": "head", "at": Vector3(0, 0.470, -0.17), "size": 1.0, "tilt": 0.0},
}
const GIFT := {"worn": true}


static func _foot(k: int) -> Array:
	var s := -1.0 if k < 3 else 1.0
	var z := 0.12 - (k % 3) * 0.20
	var out := (1 - k % 3) * 0.13
	return [Vector3(s * 0.33, 0.33, z), Vector3(s * 0.64, 0.45, z + out * 0.6), Vector3(s * 0.80, 0.0, z + out)]


static func _claw(s: float) -> Vector3:
	return Vector3(s * 0.64, 0.58, 0.50)


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.30, 0)], ["head", 0, Vector3(0, 0.32, 0)]]
	for k in range(6):
		var p := _foot(k)
		b.append(["foot_%d_0" % k, 0, p[0]])
		b.append(["foot_%d_1" % k, b.size() - 1, p[1]])
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var big := 1.25 if s > 0.0 else 0.95
		b.append(["arm_%s_0" % side, 1, Vector3(s * 0.34, 0.34, 0.28)])
		b.append(["arm_%s_1" % side, b.size() - 1, Vector3(s * 0.58, 0.46, 0.44)])
		b.append(["nip_" + side, b.size() - 1, _claw(s) + Vector3(s * -0.07, 0.08, 0) * big])
		b.append(["hand_" + side, b.size() - 2, _claw(s) + Vector3(0, 0.42, 0.02) * big])
		b.append(["stalk_" + side, 1, Vector3(s * 0.130, 0.47, 0.35)])
		for part in ["lid_", "low_", "pupil_"]:
			b.append([part + side, b.size() - 1 - ["lid_", "low_", "pupil_"].find(part), Vector3(s * EYE.x, EYE.y, EYE.z)])
	DrawnFace.add_bones(b, 1, Vector3.ZERO, Vector3.ZERO, Vector3(0, 0.395, 0.452), Vector3(0, 0.285, 0.475))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.ball("head", Vector3(0, 0.35, 0.08), Vector3(0.46, 0.20, 0.36), MAIN, 0.05)
	c.ball("head", Vector3(0, 0.44, -0.09), Vector3(0.35, 0.18, 0.27), MAIN, 0.06)
	c.paint_as(2)
	c.ball("body", Vector3(0, 0.265, 0.13), Vector3(0.38, 0.13, 0.31), SECOND, 0.03)
	for s in [-1.0, 1.0]:
		_claws(c, s)
	for b in c.blobs:
		b.soft = 0.030
	_legs(c)
	# Little knobs along the edge of the shell, and dots on it.
	c.paint_as(1)
	for i in range(11):
		var a := PI * (i / 10.0 * 1.5 - 0.75)
		if absf(a) < 0.9:
			continue
		# On the rim of the shell itself: a line from outside would meet the claws.
		c.orb("head", Vector3(sin(a) * 0.435, 0.405, 0.06 + cos(a) * 0.335), Vector3.ONE * 0.038, MAIN.lightened(0.18), Sculpt.PLATE)
	c.paint_as(2)
	for d in [[-0.30, 0.14, 0.036], [0.31, 0.12, 0.042], [-0.22, 0.23, 0.022], [0.235, 0.235, 0.024], [0.0, 0.17, 0.030], [-0.12, -0.20, 0.050], [0.15, -0.14, 0.040], [0.02, -0.30, 0.034], [-0.27, -0.05, 0.034], [0.29, -0.07, 0.030]]:
		c.spot("head", Vector3(d[0], 2.0, d[1]), Vector3(d[0], 0, d[1]), Vector2(d[2], d[2] * 0.8), SECOND)
	DrawnFace.cheeks(c, "head", 0.205, 0.385, 0.045, Color(1.0, 0.32, 0.34))
	DrawnFace.mouth(c, "head", 0.400, 0.095)
	for s in [-1.0, 1.0]:
		_eye(c, s)
	return c


static func _claws(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	var big := 1.25 if s > 0.0 else 0.95
	var at := _claw(s)
	c.paint_as(1)
	c.limb("arm_%s_0" % side, Vector3(s * 0.34, 0.34, 0.28), Vector3(s * 0.55, 0.43, 0.42), 0.068, 0.062, MAIN, 0.03)
	c.ball("arm_%s_1" % side, Vector3(s * 0.57, 0.445, 0.435), Vector3.ONE * 0.074, MAIN, 0.014)
	c.ball("arm_%s_1" % side, at, Vector3(0.155, 0.175, 0.105) * big, MAIN, 0.022)
	c.limb("stalk_" + side, Vector3(s * 0.130, 0.47, 0.35), Vector3(s * 0.148, 0.69, 0.395), 0.038, 0.034, MAIN, 0.03)
	c.paint_as(1, 2)
	c.spike("arm_%s_1" % side, [at + Vector3(s * 0.06, 0.07, 0) * big, at + Vector3(s * 0.15, 0.24, 0.02) * big, at + Vector3(s * 0.00, 0.39, 0.03) * big], [0.088 * big, 0.070 * big, 0.006], MAIN, SECOND, 12, Sculpt.PLATE)
	c.spike("nip_" + side, [at + Vector3(s * -0.07, 0.07, 0) * big, at + Vector3(s * -0.13, 0.20, 0.02) * big, at + Vector3(s * -0.045, 0.31, 0.03) * big], [0.062 * big, 0.050 * big, 0.006], MAIN, SECOND, 12, Sculpt.PLATE)
	# Blunt teeth on the inside, for cracking nuts.
	c.paint_as(2)
	for i in range(3):
		c.orb("arm_%s_1" % side, at + Vector3(s * (0.085 - i * 0.008), 0.19 + i * 0.055, 0.025) * big, Vector3.ONE * (0.024 - i * 0.004) * big, SECOND.lightened(0.3), Sculpt.PLATE)
	c.paint_as(1)


static func _legs(c: Sculpt) -> void:
	for k in range(6):
		var p := _foot(k)
		var at := "foot_%d_" % k
		c.paint_as(1)
		c.spike(at + "0", [p[0], (p[0] + p[1]) * 0.5 + Vector3(0, 0.03, 0), p[1]], [0.066, 0.060, 0.050], MAIN, MAIN, 10, Sculpt.PLATE)
		c.orb(at + "1", p[1], Vector3.ONE * 0.060, MAIN.lightened(0.12), Sculpt.PLATE)
		c.paint_as(1, 2)
		var bow := Vector3(signf(p[0].x) * 0.05, 0, 0)
		c.spike(at + "1", [p[1], p[1].lerp(p[2], 0.5) + bow, p[2]], [0.050, 0.044, 0.010], MAIN, SECOND, 10, Sculpt.PLATE)


static func _eye(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	var at := Vector3(s * EYE.x, EYE.y, EYE.z)
	var look := Vector3(s * 0.12, 0.02, 1).normalized()
	c.paint_as(1)
	c.orb("stalk_" + side, at, Vector3.ONE * 0.064, MAIN, Sculpt.HIDE)
	c.orb("lid_" + side, at, Vector3.ONE * 0.076, MAIN.darkened(0.10), Sculpt.HIDE, 0.50, Vector3(-38, 0, 0))
	c.orb("low_" + side, at, Vector3.ONE * 0.074, MAIN, Sculpt.HIDE, 0.50, Vector3(222, 0, 0))
	c.paint_as(0)
	c.orb("pupil_" + side, at + look * 0.036, Vector3(0.038, 0.050, 0.034), DrawnFace.INK, Sculpt.WET)
	c.orb("pupil_" + side, at + look * 0.066 + Vector3(-0.011, 0.020, 0.0), Vector3.ONE * 0.010, DrawnFace.LIGHT, Sculpt.GLOW)


static func gift_bones() -> Array:
	var b := [["house", -1, Vector3.ZERO]]
	for i in range(3):
		b.append(["puff_%d" % i, 0, Vector3(0.17, 0.92, -0.14)])
	return b


## The cottage, its floor at y = 0 and its gable to the front.
static func gift() -> Sculpt:
	var c := Sculpt.new(gift_bones())
	c.small_sides = 12
	var h := "house"
	var flat := Transform3D.IDENTITY
	c.block(h, Vector3(0, 0.20, 0), Vector3(0.29, 0.26, 0.25), WALL)
	c.slab(h, [Vector2(-0.29, 0), Vector2(0.29, 0), Vector2(0, 0.30)], flat.translated(Vector3(0, 0.46, 0)), 0.245, WALL, WALL)
	# Stones along the foot of the walls.
	for i in range(7):
		for z in [-0.255, 0.255]:
			c.orb(h, Vector3(-0.27 + i * 0.09, 0.015, z), Vector3(0.050, 0.046, 0.026), Color(0.66, 0.64, 0.66).lightened(0.12 * (i % 2)), Sculpt.PLATE)
		if i < 6:
			for x in [-0.295, 0.295]:
				c.orb(h, Vector3(x, 0.015, -0.22 + i * 0.088), Vector3(0.026, 0.046, 0.050), Color(0.66, 0.64, 0.66).lightened(0.12 * (i % 2)), Sculpt.PLATE)
	# Timber frame.
	for x in [-0.28, 0.28]:
		for z in [-0.245, 0.245]:
			c.block(h, Vector3(x, 0.20, z), Vector3(0.026, 0.265, 0.026), BEAM)
	for z in [-0.250, 0.250]:
		c.block(h, Vector3(0, 0.455, z), Vector3(0.30, 0.022, 0.018), BEAM)
	# Roof: two boards with rows of round tiles, and a ridge.
	for s in [-1.0, 1.0]:
		c.block(h, Vector3(s * 0.185, 0.625, 0), Vector3(0.265, 0.028, 0.325), ROOF.darkened(0.25), Vector3(0, 0, s * -45))
		for i in range(4):
			for j in range(6):
				var z := -0.285 + j * 0.114
				c.orb(h, Vector3(s * (0.062 + i * 0.097), 0.795 - i * 0.097, z), Vector3(0.088, 0.024, 0.062), ROOF.lightened(0.09 * ((i * 2 + j) % 3)), Sculpt.PLATE, 1.0, Vector3(0, 0, s * -50))
	for j in range(6):
		c.orb(h, Vector3(0, 0.825, -0.285 + j * 0.114), Vector3(0.048, 0.034, 0.064), ROOF.darkened(0.12), Sculpt.PLATE)
	# Chimney.
	c.block(h, Vector3(0.17, 0.80, -0.14), Vector3(0.056, 0.15, 0.056), BRICK)
	c.block(h, Vector3(0.17, 0.95, -0.14), Vector3(0.070, 0.022, 0.070), BRICK.darkened(0.2))
	for i in range(5):
		c.block(h, Vector3(0.17 + 0.026 * (1 if i % 2 == 0 else -1), 0.76 + i * 0.036, -0.082), Vector3(0.022, 0.011, 0.004), BRICK.lightened(0.22))
	_window(c, Vector3(0, 0.565, 0.248), 0.0)
	_window(c, Vector3(-0.292, 0.24, 0), -90.0)
	_window(c, Vector3(0.292, 0.24, 0), 90.0)
	_window(c, Vector3(0, 0.25, -0.252), 180.0)
	# The front door, just high enough to be seen between the eyes.
	c.block(h, Vector3(0, 0.185, 0.252), Vector3(0.105, 0.200, 0.018), BEAM)
	c.block(h, Vector3(0, 0.175, 0.262), Vector3(0.080, 0.180, 0.018), Color(0.34, 0.62, 0.50))
	for x in [-0.027, 0.027]:
		c.block(h, Vector3(x, 0.175, 0.264), Vector3(0.003, 0.175, 0.0175), Color(0.20, 0.42, 0.34))
	c.orb(h, Vector3(0.052, 0.19, 0.288), Vector3.ONE * 0.014, LAMP, Sculpt.PLATE)
	# A flower box below the front window.
	c.block(h, Vector3(0, 0.462, 0.285), Vector3(0.105, 0.026, 0.030), BEAM.lightened(0.10))
	for i in range(5):
		var at := Vector3(-0.08 + i * 0.04, 0.502 + 0.008 * (i % 2), 0.292)
		c.orb(h, at - Vector3(0, 0.014, 0), Vector3(0.026, 0.020, 0.024), GREEN, Sculpt.HIDE)
		c.orb(h, at + Vector3(0, 0.008, 0.012), Vector3.ONE * 0.017, [Color(1.0, 0.42, 0.46), Color(1.0, 0.86, 0.36)][i % 2], Sculpt.HIDE)
	for i in range(3):
		c.orb("puff_%d" % i, Vector3(0.17, 0.92, -0.14), Vector3.ONE * 0.052, Color(0.95, 0.95, 0.97), Sculpt.HIDE)
	return c


static func _window(c: Sculpt, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	c.block("house", at, Vector3(0.080, 0.078, 0.016), BEAM, Vector3(0, yaw, 0))
	c.block("house", at + turn * Vector3(0, 0, 0.008), Vector3(0.060, 0.058, 0.014), LAMP, Vector3(0, yaw, 0), Sculpt.GLOW)
	c.block("house", at + turn * Vector3(0, 0, 0.014), Vector3(0.007, 0.060, 0.013), BEAM, Vector3(0, yaw, 0))
	c.block("house", at + turn * Vector3(0, 0, 0.014), Vector3(0.060, 0.007, 0.013), BEAM, Vector3(0, yaw, 0))
