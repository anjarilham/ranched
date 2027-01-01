class_name LanternFoxShape
extends RefCounted
## The Lantern fox: a will-o'-the-wisp. A slim night-blue fox with glowing spots
## whose tail arches over its back and dangles a lantern before its face, as bait.
## Faces +z, feet at y = 0. After a change, run tools/bake_creatures.gd.

const COAT := Color(0.17, 0.31, 0.46)
const DEEP := Color(0.10, 0.17, 0.30)
const MIST := Color(0.66, 0.82, 0.80)
const SOCK := Color(0.08, 0.12, 0.22)
const WISP := Color(0.45, 1.0, 0.82)
const IRON := Color(0.33, 0.28, 0.28)
const FLAME := Color(1.0, 0.80, 0.34)

const EYE := Vector3(0.096, 1.290, 0.684)
const HANG := Vector3(0, 2.10, 0.74)
const TAIL := [Vector3(0, 0.90, -0.48), Vector3(0, 1.28, -0.96), Vector3(0, 1.84, -0.92), Vector3(0, 2.20, -0.42), Vector3(0, 2.27, 0.18), Vector3(0, 2.16, 0.66)]


static func bones() -> Array:
	var b := [
		["body", -1, Vector3(0, 0.82, 0)],
		["head", 0, Vector3(0, 1.18, 0.44)],
		["jaw", 1, Vector3(0, 1.175, 0.66)],
		["tail", 0, TAIL[0]],
		["tail_tip", 3, TAIL[2]],
		["lantern", 4, HANG],
	]
	for l in [["fl", -0.155, 0.84, 0.25, 0.170, 0.42, 0.21], ["fr", 0.155, 0.84, 0.25, 0.170, 0.42, 0.21], ["bl", -0.155, 0.80, -0.36, 0.180, 0.38, -0.47], ["br", 0.155, 0.80, -0.36, 0.180, 0.38, -0.47]]:
		b.append(["leg_" + l[0], 0, Vector3(l[1], l[2], l[3])])
		b.append(["shin_" + l[0], b.size() - 1, Vector3(signf(l[1]) * l[4], l[5], l[6])])
	CreatureEyes.add_bones(b, 1, EYE, 0.50, Vector3(0.105, 1.355, 0.69), Vector3(0, 1.170, 0.72))
	for s in [-1.0, 1.0]:
		b.append(["ear_l" if s < 0.0 else "ear_r", 1, Vector3(s * 0.115, 1.39, 0.50)])
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.ball("body", Vector3(0, 0.86, 0.20), Vector3(0.200, 0.250, 0.260), COAT, 0.07)
	c.ball("body", Vector3(0, 0.86, -0.10), Vector3(0.155, 0.175, 0.290), COAT, 0.08)
	c.ball("body", Vector3(0, 0.86, -0.36), Vector3(0.180, 0.205, 0.200), COAT, 0.07)
	c.ball("body", Vector3(0, 0.75, 0.04), Vector3(0.115, 0.100, 0.280), MIST.darkened(0.25), 0.04)
	c.limb("body", Vector3(0, 0.96, 0.30), Vector3(0, 1.20, 0.46), 0.150, 0.115, COAT, 0.07)
	for s in [-1.0, 1.0]:
		_legs(c, s)
	_head(c)
	for b in c.blobs:
		b.fur = 1.0
	_tail(c)
	_coat(c)
	return c


static func _legs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	var parts: Array[Sculpt.Blob] = [
		c.ball("leg_f" + side, Vector3(s * 0.150, 0.80, 0.25), Vector3(0.085, 0.185, 0.125), COAT, 0.035),
		c.limb("leg_f" + side, Vector3(s * 0.165, 0.68, 0.26), Vector3(s * 0.170, 0.42, 0.21), 0.068, 0.046, COAT, 0.03),
		c.limb("shin_f" + side, Vector3(s * 0.170, 0.41, 0.21), Vector3(s * 0.170, 0.10, 0.25), 0.048, 0.042, SOCK, 0.02),
		c.ball("shin_f" + side, Vector3(s * 0.170, 0.050, 0.29), Vector3(0.064, 0.050, 0.095), SOCK, 0.025),
		c.ball("leg_b" + side, Vector3(s * 0.150, 0.77, -0.36), Vector3(0.100, 0.215, 0.170), COAT, 0.035),
		c.limb("leg_b" + side, Vector3(s * 0.175, 0.62, -0.26), Vector3(s * 0.180, 0.39, -0.46), 0.080, 0.044, COAT, 0.03),
		c.limb("shin_b" + side, Vector3(s * 0.180, 0.38, -0.47), Vector3(s * 0.180, 0.10, -0.38), 0.046, 0.042, SOCK, 0.02),
		c.ball("shin_b" + side, Vector3(s * 0.180, 0.050, -0.34), Vector3(0.066, 0.050, 0.095), SOCK, 0.025),
	]
	for foot in [["shin_f" + side, 0.170, 0.365], ["shin_b" + side, 0.180, -0.265]]:
		for t in range(3):
			var toe := Vector3(s * float(foot[1]) + (t - 1) * 0.036, 0.040, float(foot[2]) - absf(t - 1.0) * 0.012)
			parts.append(c.ball(foot[0], toe, Vector3(0.024, 0.030, 0.038), SOCK, 0.010))
			c.spike(foot[0], [toe + Vector3(0, 0.004, 0.02), toe + Vector3(0, 0, 0.050), toe + Vector3(0, -0.026, 0.072)], [0.014, 0.011, 0.002], MIST.darkened(0.45), MIST, 6)
	for p in parts:
		p.leg = 1.0
	# Feathering behind the elbows and hocks.
	for i in range(3):
		c.tuft("leg_f" + side, Vector3(s * 0.165, 0.66 - i * 0.07, 0.20), Vector3(s * 0.2, -0.5, -1), 0.13, 0.030, DEEP, COAT)
		c.tuft("leg_b" + side, Vector3(s * 0.175, 0.64 - i * 0.07, -0.36 - i * 0.03), Vector3(s * 0.25, -0.5, -1), 0.14, 0.034, DEEP, COAT)


static func _head(c: Sculpt) -> void:
	var parts: Array[Sculpt.Blob] = [
		c.ball("head", Vector3(0, 1.285, 0.55), Vector3(0.185, 0.155, 0.175), COAT, 0.05),
		c.limb("head", Vector3(0, 1.235, 0.66), Vector3(0, 1.196, 0.905), 0.095, 0.042, COAT.lerp(MIST, 0.22), 0.05),
		c.limb("jaw", Vector3(0, 1.150, 0.66), Vector3(0, 1.138, 0.865), 0.058, 0.032, MIST, 0.010),
		c.ball("head", Vector3(0, 1.218, 0.945), Vector3(0.034, 0.027, 0.028), Color(0.06, 0.06, 0.09), 0.008),
	]
	for s in [-1.0, 1.0]:
		var side := "_l" if s < 0.0 else "_r"
		parts.append(c.ball("head", Vector3(s * 0.112, 1.212, 0.625), Vector3(0.070, 0.060, 0.080), MIST, 0.03))
		parts.append(c.ball("lip" + side, Vector3(s * 0.066, 1.168, 0.745), Vector3(0.026, 0.024, 0.034), MIST, 0.018))
		parts.append(c.limb("brow" + side, Vector3(s * 0.155, 1.365, 0.655), Vector3(s * 0.060, 1.338, 0.715), 0.022, 0.017, DEEP, 0.022))
	for p in parts:
		p.soft = 0.020
	var mouth := c.box("head", Vector3(0, 1.166, 0.84), Vector3(0.095, 0.005, 0.135), 0.004, Color(0.34, 0.08, 0.14), 0.008, Vector3(8, 0, 0))
	mouth.cut = true
	mouth.kind = Sculpt.WET
	c.orb("head", Vector3(0, 1.165, 0.70), Vector3(0.060, 0.045, 0.060), Color(0.10, 0.03, 0.06), Sculpt.WET)
	c.orb("jaw", Vector3(0, 1.153, 0.80), Vector3(0.026, 0.012, 0.070), Color(0.62, 0.26, 0.34), Sculpt.WET)
	for s in [-1.0, 1.0]:
		CreatureEyes.sculpted(c, "ember", "head", s, Vector3(s * EYE.x, EYE.y, EYE.z), 0.040, COAT, 0.50, true, WISP)
		c.spike("head", [Vector3(s * 0.032, 1.180, 0.868), Vector3(s * 0.033, 1.160, 0.876), Vector3(s * 0.031, 1.132, 0.874)], [0.011, 0.009, 0.002], MIST, Color(0.96, 0.96, 0.90), 6, Sculpt.WET)
		# Ears as long as its face.
		var ear := "ear_l" if s < 0.0 else "ear_r"
		var e := Vector3(s * 0.112, 1.37, 0.50)
		var tip := Vector3(s * 0.235, 1.90, 0.42)
		c.spike(ear, [e, e.lerp(tip, 0.45) + Vector3(s * 0.022, 0, 0), tip], [0.086, 0.098, 0.062, 0.004], COAT, SOCK, 8, Sculpt.HIDE)
		c.spike(ear, [e + Vector3(0, 0.03, 0.045), e.lerp(tip, 0.42) + Vector3(s * 0.014, 0, 0.054), e.lerp(tip, 0.85) + Vector3(0, 0, 0.022)], [0.042, 0.058, 0.034, 0.003], MIST.darkened(0.35), MIST, 6, Sculpt.HIDE)
		for t in range(4):
			c.tuft("head", Vector3(s * 0.145, 1.265 - t * 0.040, 0.57), Vector3(s, -0.10 - t * 0.30, -0.45), 0.20 - t * 0.02, 0.040, MIST.darkened(0.12), MIST.lightened(0.15))
		c.tuft(ear, e + Vector3(s * -0.03, 0.03, 0.05), Vector3(s * 0.1, 1, 0.5), 0.15, 0.024, MIST, MIST.lightened(0.2), 0.0)


static func _tail(c: Sculpt) -> void:
	var rows := 26
	for i in range(rows):
		var t := i / (rows - 1.0)
		var at := "tail" if t < 0.42 else "tail_tip"
		var p := c._curve(TAIL, t)
		var along := (c._curve(TAIL, minf(t + 0.03, 1.0)) - c._curve(TAIL, maxf(t - 0.03, 0.0))).normalized()
		# Thin at the root, full in the middle, drawn to a point.
		var fat := 0.030 + 0.088 * sin(PI * clampf(t * 0.95 + 0.06, 0.0, 1.0))
		var shade := COAT.lerp(MIST, smoothstep(0.62, 1.0, t))
		if i < rows - 1:
			var core := c.limb(at, p, c._curve(TAIL, (i + 1) / (rows - 1.0)), fat * 0.72, fat * 0.72, shade, 0.03)
			core.fur = 1.0
		for k in range(6):
			var out := Vector3.RIGHT.rotated(along, TAU * (k + 0.5 * (i % 2)) / 6.0)
			c.tuft(at, p + out * fat * 0.45, out * 0.42 + along, fat * 1.9, fat * 0.36, shade.darkened(0.18), shade.lerp(MIST, 0.28), 0.05)
	_lantern(c)


static func _lantern(c: Sculpt) -> void:
	var at := "lantern"
	var k := 0.70
	var p := HANG - Vector3(0, 0.36, 0)
	c.hoop(at, HANG - Vector3(0, 0.055, 0), Vector3.RIGHT, 0.046, 0.012, IRON.lightened(0.15))
	c.spike(at, [p - Vector3(0, 0.17, 0) * k, p + Vector3(0, 0.17, 0) * k], [0.155 * k, 0.125 * k], FLAME, Color(1.0, 0.56, 0.14), 6, Sculpt.GLOW)
	for i in range(6):
		var a := TAU * i / 6.0
		c.spike(at, [p + Vector3(cos(a) * 0.165, -0.19, sin(a) * 0.165) * k, p + Vector3(cos(a) * 0.135, 0.19, sin(a) * 0.135) * k], [0.017 * k, 0.017 * k], IRON, IRON, 5, Sculpt.PLATE)
	c.spike(at, [p + Vector3(0, 0.165, 0) * k, p + Vector3(0, 0.24, 0) * k, p + Vector3(0, 0.37, 0) * k], [0.20 * k, 0.11 * k, 0.025 * k], IRON, IRON.lightened(0.1), 6, Sculpt.PLATE)
	c.spike(at, [p - Vector3(0, 0.165, 0) * k, p - Vector3(0, 0.25, 0) * k], [0.20 * k, 0.01 * k], IRON, IRON, 6, Sculpt.PLATE)
	c.hoop(at, p + Vector3(0, 0.165, 0) * k, Vector3.UP, 0.185 * k, 0.022 * k, IRON.lightened(0.12))
	c.hoop(at, p - Vector3(0, 0.165, 0) * k, Vector3.UP, 0.195 * k, 0.024 * k, IRON.lightened(0.12))


static func _coat(c: Sculpt) -> void:
	# A ruff in two rows, and a ridge down the neck.
	for ring in range(3):
		for i in range(9):
			var a := PI * (1.02 + 0.96 * i / 8.0)
			var x := cos(a)
			c.tuft("body", Vector3(x * 0.125, 1.07 - ring * 0.085 + sin(a) * 0.05, 0.40 + (1.0 - absf(x)) * 0.06 - ring * 0.01), Vector3(x * 0.75, -0.9, 0.5 + 0.35 * absf(sin(a))), 0.21, 0.046, MIST.darkened(0.20), MIST.lightened(0.12))
	for i in range(7):
		c.tuft("body", Vector3(0, 1.27 - i * 0.065, 0.37 - i * 0.055), Vector3(0, 0.5, -1), 0.16, 0.042, DEEP, COAT.lightened(0.08))
	for s in [-1.0, 1.0]:
		# Shoulder and haunch fur lying backwards.
		for p in [[0.98, 0.22], [0.90, 0.16], [0.82, 0.13], [0.96, -0.40], [0.88, -0.48], [0.80, -0.50]]:
			var hit := c.touch(Vector3(s, p[0], p[1]), Vector3(0, float(p[0]) - 0.03, p[1]))
			c.tuft("body", hit[0] - hit[1] * 0.02, Vector3(s * 0.28, -0.25, -1), 0.15, 0.040, COAT.darkened(0.10), COAT.lightened(0.10))
		# Glowing spots, large on the flank and small towards the ends.
		for d in [[0.97, 0.06, 0.022], [0.90, -0.04, 0.027], [0.98, -0.12, 0.020], [0.88, -0.17, 0.023], [0.96, -0.25, 0.026], [0.86, -0.30, 0.017], [0.82, 0.03, 0.016], [1.03, 0.16, 0.015], [0.73, -0.34, 0.019], [0.66, -0.29, 0.013]]:
			var hit := c.touch(Vector3(s, d[0], d[1]), Vector3(0, float(d[0]) - 0.03, d[1]))
			c.orb("leg_b" + ("l" if s < 0.0 else "r") if d[0] < 0.75 else "body", hit[0], Vector3.ONE * d[2], WISP, Sculpt.GLOW)
