class_name TeaPotShape
extends RefCounted
## The Tea pot: round, warm and quick to boil over. Its spout is its nose, so it
## spits straight ahead. A basic creature: no GIFT, so it passes on only its
## colours. Faces +z, feet at y = 0. After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.56, 0.84, 0.78)
const SECOND := Color(0.95, 0.92, 0.84)
const ACCENT := Color(0.94, 0.45, 0.38)
const PALETTE := [MAIN, SECOND, ACCENT]

const PLAN := {
	"clean": true, "nod": 0.30,
	"nature": {"smile": 0.25, "slant": 0.10}, "down": [1.42, 0.50],
	"top": {"bone": "hatch", "at": Vector3(0, 1.235, -0.02), "size": 0.66, "tilt": 0.0},
	"juggles_at": Vector3(0.74, 0.88, 0.34), "toss": 1.4,
}


static func bones() -> Array:
	# Its lid lifts when it shouts.
	var b := [["body", -1, Vector3(0, 0.24, 0)], ["head", 0, Vector3(0, 0.30, 0)], ["jaw", 1, Vector3(0, 1.00, 0)], ["hatch", 1, Vector3(0, 1.00, -0.22)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["step_" + side, 0, Vector3(s * 0.20, 0.26, 0.0)])
		b.append(["arm_%s_0" % side, 1, Vector3(s * 0.42, 0.60, 0.05)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.60, 0.60, 0.26)])
	DrawnFace.add_bones(b, 1, Vector3(0.195, 0.790, 0.39), Vector3(0.195, 0.895, 0.33), Vector3(0, 0.470, 0.44), Vector3(0, 0.360, 0.40))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.ball("head", Vector3(0, 0.60, 0), Vector3(0.475, 0.425, 0.450), MAIN, 0.05)
	c.limb("head", Vector3(0, 0.62, 0.38), Vector3(0, 0.66, 0.54), 0.100, 0.072, MAIN, 0.05)
	c.limb("head", Vector3(0, 0.66, 0.54), Vector3(0, 0.83, 0.64), 0.072, 0.056, MAIN, 0.04)
	c.paint_as(2)
	# The rim, the lip of the spout and the lid.
	c.ball("head", Vector3(0, 0.965, 0), Vector3(0.305, 0.075, 0.295), SECOND, 0.020)
	c.limb("head", Vector3(0, 0.825, 0.637), Vector3(0, 0.858, 0.660), 0.070, 0.070, SECOND, 0.008)
	c.paint_as(1)
	c.ball("hatch", Vector3(0, 1.030, 0), Vector3(0.255, 0.115, 0.245), MAIN, 0.004)
	c.paint_as(3)
	c.ball("hatch", Vector3(0, 1.175, 0), Vector3(0.072, 0.068, 0.072), ACCENT, 0.012)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	for b in c.blobs:
		if b.bone == c.bone("hatch"):
			b.soft = 0.006
	c.paint_as(2)
	var handle := [Vector3(0, 0.88, -0.34), Vector3(0, 0.97, -0.58), Vector3(0, 0.80, -0.76), Vector3(0, 0.52, -0.68), Vector3(0, 0.36, -0.36)]
	for i in range(14):
		c.limb("head", c._curve(handle, i / 14.0), c._curve(handle, minf((i + 1) / 14.0, 0.999)), 0.056, 0.056, SECOND, 0.05)
	c.paint_as(0)
	# Dark inside the spout.
	c.orb("head", Vector3(0, 0.904, 0.690), Vector3(0.050, 0.020, 0.050), Color(0.24, 0.10, 0.06), Sculpt.WET, 1.0, Vector3(36, 0, 0))
	DrawnFace.cheeks(c, "head", 0.285, 0.655, 0.050, Color(1.0, 0.56, 0.48))
	DrawnFace.mouth(c, "head", 0.470, 0.110)
	DrawnFace.eyes(c, 0.195, 0.790, 0.048, 0.35)
	DrawnFace.brows(c, 0.195, 0.890, 0.044, 0.018, ACCENT, 3, 0.05)
	return c


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	c.paint_as(1)
	c.limb("arm_%s_0" % side, Vector3(s * 0.42, 0.60, 0.05), Vector3(s * 0.56, 0.52, 0.13), 0.060, 0.050, MAIN, 0.02)
	c.paint_as(3)
	c.limb("step_" + side, Vector3(s * 0.20, 0.26, 0.0), Vector3(s * 0.21, 0.09, 0.01), 0.072, 0.064, ACCENT, 0.02).leg = 1.0
	c.ball("step_" + side, Vector3(s * 0.215, 0.066, 0.07), Vector3(0.108, 0.066, 0.155), ACCENT, 0.02).leg = 1.0
	c.ball("arm_%s_0" % side, Vector3(s * 0.60, 0.560, 0.205), Vector3(0.082, 0.082, 0.082), ACCENT, 0.015)
