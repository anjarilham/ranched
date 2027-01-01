class_name DrumHopperShape
extends RefCounted
## The Drum hopper: a happy jumper with drums for feet and a drum for a belly,
## so every landing and every cheer is a beat. Faces +z, feet at y = 0. Its arms
## are the front legs. After a change, run tools/bake_creatures.gd.

const COAT := Color(0.20, 0.56, 0.54)
const DEEP := Color(0.11, 0.34, 0.38)
const CREAM := Color(0.93, 0.83, 0.62)
const PATCH := Color(0.66, 0.84, 0.74)
const BLUSH := Color(0.94, 0.56, 0.44)
const WOOD := Color(0.62, 0.20, 0.17)
const GOLD := Color(0.86, 0.62, 0.22)
const SKIN := Color(0.90, 0.82, 0.66)

const EYE := Vector3(0.128, 1.435, 0.292)


static func bones() -> Array:
	var b := [
		["body", -1, Vector3(0, 0.80, 0)],
		["head", 0, Vector3(0, 1.16, 0.04)],
		["jaw", 1, Vector3(0, 1.225, 0.18)],
		["tail", 0, Vector3(0, 0.54, -0.28)],
		["tail_tip", 3, Vector3(0, 0.34, -0.66)],
	]
	for l in [["fl", -0.28, 1.00, 0.04, 0.47, 0.78, 0.08], ["fr", 0.28, 1.00, 0.04, 0.47, 0.78, 0.08], ["bl", -0.23, 0.62, 0.00, 0.30, 0.42, 0.06], ["br", 0.23, 0.62, 0.00, 0.30, 0.42, 0.06]]:
		b.append(["leg_" + l[0], 0, Vector3(l[1], l[2], l[3])])
		b.append(["shin_" + l[0], b.size() - 1, Vector3(signf(l[1]) * l[4], l[5], l[6])])
	CreatureEyes.add_bones(b, 1, EYE, 0.36, Vector3(0.14, 1.545, 0.26), Vector3(0, 1.225, 0.40))
	for s in [-1.0, 1.0]:
		b.append(["ear_l" if s < 0.0 else "ear_r", 1, Vector3(s * 0.16, 1.57, 0.04)])
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.ball("body", Vector3(0, 0.78, -0.06), Vector3(0.345, 0.390, 0.310), COAT, 0.08)
	c.ball("body", Vector3(0, 1.05, -0.01), Vector3(0.245, 0.200, 0.220), COAT, 0.10)
	c.limb("tail", Vector3(0, 0.60, -0.24), Vector3(0, 0.33, -0.64), 0.190, 0.115, COAT, 0.09)
	c.limb("tail_tip", Vector3(0, 0.33, -0.64), Vector3(0, 0.42, -0.90), 0.115, 0.075, DEEP, 0.05)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	_head(c)
	for b in c.blobs:
		b.fur = 1.0
	_drums(c)
	_fur(c)
	return c


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	var parts: Array[Sculpt.Blob] = [
		c.limb("leg_f" + side, Vector3(s * 0.27, 1.00, 0.03), Vector3(s * 0.46, 0.79, 0.07), 0.092, 0.068, COAT, 0.04),
		c.limb("shin_f" + side, Vector3(s * 0.47, 0.77, 0.08), Vector3(s * 0.435, 0.80, 0.33), 0.070, 0.060, COAT, 0.03),
		# Mitts as good as drumsticks.
		c.ball("shin_f" + side, Vector3(s * 0.425, 0.815, 0.425), Vector3(0.092, 0.082, 0.098), CREAM, 0.025),
		c.ball("shin_f" + side, Vector3(s * 0.345, 0.855, 0.415), Vector3(0.036, 0.034, 0.050), CREAM, 0.012),
		c.ball("leg_b" + side, Vector3(s * 0.235, 0.58, 0.00), Vector3(0.185, 0.235, 0.235), COAT, 0.05),
		c.limb("shin_b" + side, Vector3(s * 0.29, 0.44, 0.04), Vector3(s * 0.315, 0.25, 0.09), 0.125, 0.110, COAT, 0.04),
	]
	for t in range(3):
		parts.append(c.ball("shin_f" + side, Vector3(s * (0.375 + t * 0.050), 0.800, 0.505 - absf(t - 1.0) * 0.012), Vector3(0.028, 0.038, 0.034), CREAM, 0.010))
	for p in parts:
		p.leg = 1.0


static func _head(c: Sculpt) -> void:
	var nose := Color(0.22, 0.11, 0.15)
	var parts: Array[Sculpt.Blob] = [
		c.ball("head", Vector3(0, 1.375, 0.06), Vector3(0.315, 0.270, 0.275), COAT, 0.05),
		c.ball("head", Vector3(0, 1.290, 0.285), Vector3(0.190, 0.098, 0.145), CREAM.lightened(0.15), 0.050),
		c.ball("jaw", Vector3(0, 1.165, 0.265), Vector3(0.165, 0.078, 0.140), CREAM, 0.034),
		c.ball("head", Vector3(0, 1.348, 0.410), Vector3(0.050, 0.034, 0.034), nose, 0.012),
	]
	for s in [-1.0, 1.0]:
		var side := "_l" if s < 0.0 else "_r"
		# Pale rings round the eyes, and warm cheeks.
		parts.append(c.ball("head", Vector3(s * 0.132, 1.432, 0.232), Vector3(0.100, 0.098, 0.082), PATCH, 0.030))
		parts.append(c.ball("head", Vector3(s * 0.205, 1.305, 0.245), Vector3(0.062, 0.050, 0.052), BLUSH, 0.045))
		parts.append(c.ball("lip" + side, Vector3(s * 0.140, 1.240, 0.315), Vector3(0.046, 0.044, 0.046), CREAM, 0.050))
		parts.append(c.limb("brow" + side, Vector3(s * 0.190, 1.530, 0.235), Vector3(s * 0.090, 1.556, 0.265), 0.017, 0.020, DEEP, 0.030))
	for p in parts:
		p.soft = 0.020
	# A grin that is there even when it is calm.
	for k in range(7):
		var f := (k - 3) / 3.0
		var bite := c.ball("head", Vector3(f * 0.130, 1.212 + f * f * 0.052, 0.410 - f * f * 0.075), Vector3(0.034, 0.015 * (1.15 - 0.5 * f * f), 0.120), Color(0.36, 0.07, 0.11), 0.010)
		bite.cut = true
		bite.kind = Sculpt.WET
	c.orb("head", Vector3(0, 1.215, 0.235), Vector3(0.125, 0.080, 0.085), Color(0.13, 0.03, 0.05), Sculpt.WET)
	c.orb("jaw", Vector3(0, 1.192, 0.310), Vector3(0.075, 0.018, 0.075), Color(0.66, 0.27, 0.30), Sculpt.WET)
	for s in [-1.0, 1.0]:
		CreatureEyes.sculpted(c, "dark", "head", s, Vector3(s * EYE.x, EYE.y, EYE.z), 0.060, PATCH, 0.36)
		# Two front teeth.
		c.orb("head", Vector3(s * 0.025, 1.214, 0.408), Vector3(0.024, 0.034, 0.011), Color(0.94, 0.90, 0.76), Sculpt.WET)
		# Long ears that flop over.
		var ear := "ear_l" if s < 0.0 else "ear_r"
		c.spike(ear, [Vector3(s * 0.15, 1.56, 0.03), Vector3(s * 0.34, 1.82, 0.00), Vector3(s * 0.58, 1.74, 0.02), Vector3(s * 0.66, 1.44, 0.08)], [0.066, 0.088, 0.108, 0.110, 0.012], COAT, DEEP, 10, Sculpt.HIDE)
		c.tuft(ear, Vector3(s * 0.65, 1.50, 0.07), Vector3(s * 0.15, -1, 0.1), 0.20, 0.050, DEEP, GOLD, 0.0)
		c.tuft(ear, Vector3(s * 0.62, 1.52, 0.10), Vector3(s * -0.15, -1, 0.15), 0.17, 0.042, DEEP, GOLD, 0.0)


static func _drums(c: Sculpt) -> void:
	# The belly drum sits in the fur, its skin facing forwards.
	var z := Vector3.BACK
	var belly := Vector3(0, 0.755, 0.305)
	c.spike("body", [belly - z * 0.20, belly], [0.245, 0.262], WOOD, WOOD.lightened(0.05), 18, Sculpt.PLATE)
	c.orb("body", belly - z * 0.004, Vector3(0.255, 0.255, 0.022), SKIN, Sculpt.WET, 1.0, Vector3.ZERO, SKIN.darkened(0.18))
	c.hoop("body", belly, z, 0.262, 0.023, GOLD)
	c.hoop("body", belly - z * 0.11, z, 0.262, 0.014, GOLD.darkened(0.2))
	for s in [-1.0, 1.0]:
		var at := "shin_bl" if s < 0.0 else "shin_br"
		var foot := Vector3(s * 0.325, 0, 0.12)
		c.spike(at, [foot + Vector3(0, 0.015, 0), foot + Vector3(0, 0.13, 0), foot + Vector3(0, 0.25, 0)], [0.220, 0.242, 0.220], WOOD, WOOD.lightened(0.08), 18, Sculpt.PLATE)
		c.orb(at, foot + Vector3(0, 0.250, 0), Vector3(0.220, 0.016, 0.220), SKIN, Sculpt.WET)
		c.orb(at, foot + Vector3(0, 0.018, 0), Vector3(0.220, 0.016, 0.220), SKIN.darkened(0.3), Sculpt.PLATE)
		c.hoop(at, foot + Vector3(0, 0.246, 0), Vector3.UP, 0.226, 0.022, GOLD)
		c.hoop(at, foot + Vector3(0, 0.026, 0), Vector3.UP, 0.226, 0.022, GOLD)
		# Lacing from rim to rim.
		for k in range(10):
			var a := TAU * k / 10.0
			var half := TAU / 20.0
			var high := foot + Vector3(cos(a) * 0.234, 0.225, sin(a) * 0.234)
			for e in [-1.0, 1.0]:
				var low := foot + Vector3(cos(a + e * half) * 0.234, 0.050, sin(a + e * half) * 0.234)
				var mid := (high + low) * 0.5 + Vector3(cos(a), 0, sin(a)) * 0.014
				c.spike(at, [high, mid, low], [0.008, 0.008], SKIN, SKIN, 4, Sculpt.PLATE)


static func _fur(c: Sculpt) -> void:
	# A tuft of gold between the ears.
	for i in range(7):
		var x := (i - 3) * 0.036
		c.tuft("head", Vector3(x, 1.60, 0.07 - absf(x) * 0.3), Vector3(x * 5.0, 1, 0.35), 0.20 - absf(x) * 0.5, 0.036, DEEP, GOLD, -0.10)
	for s in [-1.0, 1.0]:
		for t in range(3):
			c.tuft("head", Vector3(s * 0.255, 1.36 - t * 0.050, 0.10), Vector3(s, -0.25 - t * 0.3, -0.2), 0.15, 0.040, COAT.darkened(0.10), COAT.lightened(0.12))
			c.tuft("leg_f" + ("l" if s < 0.0 else "r"), Vector3(s * (0.34 + t * 0.045), 0.92 - t * 0.050, 0.00), Vector3(s * 0.4, -0.4, -1), 0.13, 0.034, COAT.darkened(0.15), COAT.lightened(0.08))
			c.tuft("leg_b" + ("l" if s < 0.0 else "r"), Vector3(s * (0.34 + t * 0.02), 0.60 - t * 0.075, -0.06), Vector3(s * 0.5, -0.45, -1), 0.15, 0.044, COAT.darkened(0.15), COAT.lightened(0.08))
	# Bib above the drum, ridge down the back, and a brush of a tail.
	for i in range(5):
		var x := (i - 2) * 0.055
		c.tuft("body", Vector3(x, 1.065 - absf(x) * 0.10, 0.175 - absf(x) * 0.25), Vector3(x * 2.0, -0.9, 0.55), 0.11, 0.036, CREAM.darkened(0.15), CREAM)
	for i in range(8):
		c.tuft("body", Vector3(0, 1.16 - i * 0.075, -0.19 - sin(i / 7.0 * PI) * 0.13), Vector3(0, -0.35, -1), 0.15, 0.046, DEEP, COAT.lightened(0.05))
	for i in range(14):
		var a := TAU * i / 7.0
		c.tuft("tail_tip", Vector3(cos(a) * 0.04, 0.39 + sin(a) * 0.04, -0.82 - 0.07 * (i / 7)), Vector3(cos(a) * 0.6, sin(a) * 0.6 + 0.45, -1), 0.24, 0.046, DEEP, GOLD, 0.0)
