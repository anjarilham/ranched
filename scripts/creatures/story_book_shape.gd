class_name StoryBookShape
extends RefCounted
## The Story book: a fat old book on two short legs that has read itself many times.
## A basic creature: no GIFT, so it passes on only its colours. Faces +z, feet at
## y = 0. After a change, run tools/bake_creatures.gd.

const MAIN := Color(0.10, 0.52, 0.54)
const SECOND := Color(0.96, 0.90, 0.72)
const ACCENT := Color(0.94, 0.68, 0.22)
const PALETTE := [MAIN, SECOND, ACCENT]
## Half its width, height and thickness, and the height of its middle.
const HALF := Vector3(0.43, 0.53, 0.235)
const MID := 0.86

const PLAN := {
	"clean": true, "nod": 0.35,
	"nature": {"lid": 0.12, "smile": 0.15, "brow": 0.10}, "down": [1.42, 0.50],
	"top": {"bone": "head", "at": Vector3(0, 1.375, 0.0), "size": 0.74, "tilt": 0.0},
	"juggles_at": Vector3(0.74, 0.90, 0.36), "toss": 1.4,
}


static func bones() -> Array:
	var b := [["body", -1, Vector3(0, 0.34, 0)], ["head", 0, Vector3(0, 0.36, 0)], ["whisk_l", 1, Vector3(-0.27, 1.35, -0.02)]]
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		b.append(["step_" + side, 0, Vector3(s * 0.19, 0.36, 0.0)])
		b.append(["arm_%s_0" % side, 1, Vector3(s * 0.43, 0.76, 0.03)])
		b.append(["hand_" + side, b.size() - 1, Vector3(s * 0.62, 0.72, 0.28)])
	DrawnFace.add_bones(b, 1, Vector3(0.150, 1.020, 0.235), Vector3(0.150, 1.130, 0.235), Vector3(0, 0.840, 0.235), Vector3(0, 0.730, 0.235))
	return b


static func sculpt() -> Sculpt:
	var c := Sculpt.new(bones())
	var middle := Vector3(0, MID, 0)
	c.paint_as(2)
	c.box("head", middle + Vector3(0.01, 0, 0), Vector3(HALF.x - 0.045, HALF.y - 0.045, HALF.z - 0.03), 0.010, SECOND, 0.006)
	c.paint_as(1)
	for z in [-1.0, 1.0]:
		c.box("head", middle + Vector3(0, 0, z * (HALF.z - 0.030)), Vector3(HALF.x, HALF.y, 0.030), 0.018, MAIN, 0.010)
	# The spine is round, and on its left: in a fight the camera sees the pages.
	c.box("head", middle + Vector3(HALF.x - 0.005, 0, 0), Vector3(0.055, HALF.y, HALF.z - 0.005), 0.050, MAIN, 0.020)
	for s in [-1.0, 1.0]:
		_limbs(c, s)
	c.paint_as(3)
	for y in [-0.34, 0.34]:
		c.block("head", middle + Vector3(HALF.x + 0.002, y, 0), Vector3(0.055, 0.026, HALF.z - 0.030), ACCENT)
	# The edges of the pages, on the side and on top.
	c.paint_as(2)
	var line := SECOND.darkened(0.24)
	for k in range(9):
		var z := (k - 4) * 0.040
		c.block("head", Vector3(-HALF.x + 0.054, MID, z), Vector3(0.004, HALF.y - 0.055, 0.0035), line)
		c.block("head", Vector3(0.01, MID + HALF.y - 0.044, z), Vector3(HALF.x - 0.065, 0.004, 0.0035), line)
	# The ribbon that remembers where it was.
	c.paint_as(3)
	c.blade("whisk_l", [Vector3(-0.27, 1.34, -0.02), Vector3(-0.40, 1.42, -0.02), Vector3(-0.50, 1.28, -0.02), Vector3(-0.52, 1.02, -0.02)], [0.040, 0.042, 0.042, 0.044], Vector3(-0.6, 0.8, 0), ACCENT, ACCENT, 0.012, Sculpt.PLATE)
	c.paint_as(0)
	DrawnFace.cheeks(c, "head", 0.255, 0.900, 0.046, Color(0.98, 0.52, 0.42))
	DrawnFace.mouth(c, "head", 0.840, 0.120)
	DrawnFace.eyes(c, 0.150, 1.020, 0.050, 0.0)
	DrawnFace.brows(c, 0.150, 1.130, 0.046, 0.018, ACCENT, 3)
	return c


static func _limbs(c: Sculpt, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	c.paint_as(1)
	var dark := MAIN.darkened(0.25)
	c.limb("step_" + side, Vector3(s * 0.19, 0.38, 0.0), Vector3(s * 0.20, 0.09, 0.01), 0.058, 0.052, dark, 0.02).leg = 1.0
	c.limb("arm_%s_0" % side, Vector3(s * 0.44, 0.76, 0.03), Vector3(s * 0.60, 0.62, 0.12), 0.050, 0.044, dark, 0.02)
	c.limb("arm_%s_0" % side, Vector3(s * 0.60, 0.62, 0.12), Vector3(s * 0.62, 0.69, 0.25), 0.044, 0.042, dark, 0.02)
	c.paint_as(3)
	c.ball("step_" + side, Vector3(s * 0.205, 0.064, 0.07), Vector3(0.105, 0.064, 0.155), ACCENT, 0.02).leg = 1.0
	c.ball("arm_%s_0" % side, Vector3(s * 0.62, 0.715, 0.285), Vector3(0.078, 0.078, 0.078), ACCENT, 0.015)
