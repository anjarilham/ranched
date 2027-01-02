class_name TreasureChestShape
extends RefCounted
## The Treasure chest: its lid is its mouth, and it does not like to share. A basic
## creature: no GIFT, so it passes on only its colours. Faces +z, feet at y = 0.
## After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.56, 0.32, 0.17)
const SECOND := Color(0.99, 0.79, 0.28)
const ACCENT := Color(0.36, 0.38, 0.46)
const PALETTE := [MAIN, SECOND, ACCENT]
## Where the lid meets the box.
const SEAM := 0.755

const PLAN := {
	"clean": true, "nod": 0.25,
	"nature": {"jaw": 0.03, "slant": 0.25}, "down": [1.42, 0.56],
	"top": {"bone": "hatch", "at": Vector3(0, 1.165, -0.02), "size": 0.80, "tilt": 0.0},
	"juggles_at": Vector3(0.84, 0.84, 0.36), "toss": 1.5,
}


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.24, 0)], ["head", 0, Vector3(0, 0.28, 0)], ["jaw", 1, Vector3(0, SEAM, -0.34)], ["hatch", 1, Vector3(0, SEAM, -0.34)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["step_" + side, 0, Vector3(s * 0.30, 0.28, 0.0)])
		b.append(["arm_%s_0" % side, 1, Vector3(s * 0.52, 0.52, 0.04)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.70, 0.52, 0.28)])
	DrawnFace.add_bones(b, 3, Vector3(0.190, 0.930, 0.36), Vector3(0.190, 1.035, 0.33))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	c.paint_as(1)
	c.box("head", Vector3(0, 0.480, 0), Vector3(0.52, 0.275, 0.350), 0.045, MAIN, 0.008)
	c.box("hatch", Vector3(0, 0.930, 0), Vector3(0.52, 0.215, 0.350), 0.120, MAIN.lightened(0.06), 0.008)
	c.paint_as(3)
	# Iron bands over the lid and down the box.
	for s in [-1.0, 1.0]:
		c.box("head", Vector3(s * 0.385, 0.475, 0), Vector3(0.062, 0.290, 0.380), 0.040, ACCENT, 0.005)
		c.box("hatch", Vector3(s * 0.385, 0.935, 0), Vector3(0.062, 0.232, 0.380), 0.060, ACCENT, 0.005)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	c.paint_as(0)
	# The gap goes right through, so that the lid can open.
	var gap := c.box("head", Vector3(0, SEAM, 0), Vector3(0.70, 0.024, 0.60), 0.004, Color(0.20, 0.07, 0.06), 0.004)
	gap.cut = true
	for b in c.blobs:
		if b.bone in [1, 3]:
			b.soft = 0.005
	# What it guards. Shut, it is all inside the lid.
	c.paint_as(2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(34):
		var a := rng.randf() * TAU
		var far := sqrt(rng.randf())
		var at := Vector3(cos(a) * far * 0.40, SEAM - 0.010 + (1.0 - far) * 0.110, sin(a) * far * 0.235)
		c.orb("head", at, Vector3(0.068, 0.018, 0.068), SECOND.darkened(0.12 * (i % 3)), Sculpt.PLATE, 1.0, Vector3(rng.randf_range(-24, 24), 0, rng.randf_range(-24, 24)))
	# The lock is its nose.
	var front: float = c.face_at(0, 0.850)[0].z
	c.block("hatch", Vector3(0, 0.835, front + 0.012), Vector3(0.074, 0.088, 0.030), SECOND)
	c.paint_as(0)
	c.orb("hatch", Vector3(0, 0.852, front + 0.042), Vector3(0.022, 0.022, 0.008), DrawnFace.INK, Sculpt.WET)
	c.block("hatch", Vector3(0, 0.820, front + 0.042), Vector3(0.009, 0.028, 0.005), DrawnFace.INK)
	# Two small teeth.
	for s in [-1.0, 1.0]:
		c.spike("hatch", [Vector3(s * 0.235, SEAM + 0.045, 0.335), Vector3(s * 0.235, SEAM - 0.055, 0.365)], [0.036, 0.004], Color(1.0, 0.97, 0.88), Color(1.0, 0.97, 0.88), 8, Sculpt.PLATE)
	DrawnFace.eyes(c, 0.190, 0.930, 0.052, 0.10)
	DrawnFace.brows(c, 0.190, 1.035, 0.050, 0.020, SECOND, 2, 0.10)
	return c


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	c.paint_as(3)
	c.limb("step_" + side, Vector3(s * 0.30, 0.26, 0.0), Vector3(s * 0.31, 0.09, 0.01), 0.085, 0.078, ACCENT, 0.02).leg = 1.0
	c.ball("step_" + side, Vector3(s * 0.315, 0.072, 0.07), Vector3(0.130, 0.072, 0.180), ACCENT, 0.02).leg = 1.0
	c.limb("arm_%s_0" % side, Vector3(s * 0.52, 0.52, 0.04), Vector3(s * 0.67, 0.43, 0.13), 0.060, 0.052, ACCENT, 0.02)
	c.ball("arm_%s_0" % side, Vector3(s * 0.70, 0.475, 0.225), Vector3(0.095, 0.095, 0.095), ACCENT, 0.02)
