class_name DrawnFace
extends RefCounted
## The simple, bright face of the cheerful creatures: small glossy dots for eyes
## and a mouth drawn on the skin that bends and opens. CreatureFace moves it.
## Call `add_bones` from the shape's bones(), and the rest from sculpt() after the
## soft shapes, because all of it lies on the skin.

const INK := Color(0.10, 0.06, 0.09)
const LIGHT := Color(1.0, 0.98, 0.92)
## How far a wide open mouth reaches down.
const GAPE := 0.110


## `mouth` is the middle of the closed mouth and `chin` the same spot when it is
## wide open, both on the skin; leave them out for a beak or a jaw of its own.
## `eye` and `brow` are on the right.
static func add_bones(b: Array, head: int, eye: Vector3, brow: Vector3, mouth := Vector3.ZERO, chin := Vector3.ZERO) -> void:
	for s in [-1.0, 1.0]:
		var side := "_l" if s < 0.0 else "_r"
		if eye != Vector3.ZERO:
			for part in ["dot", "shut", "glee"]:
				b.append([part + side, head, Vector3(s * eye.x, eye.y, eye.z)])
		if brow != Vector3.ZERO:
			b.append(["brow" + side, head, Vector3(s * brow.x, brow.y, brow.z)])
		if mouth != Vector3.ZERO:
			b.append(["corner" + side, head, mouth])
	if mouth == Vector3.ZERO:
		return
	b.append(["mouth", head, mouth])
	b.append(["chin", head, chin])
	b.append(["tongue", head, mouth])


static func eyes(c: Sculpt, x: float, y: float, r: float, yaw: float) -> void:
	c.paint_as(0)
	for s in [-1.0, 1.0]:
		var side := "_l" if s < 0.0 else "_r"
		var look := Vector3(s * yaw, 0, 1).normalized()
		var at: Vector3 = c.face_at(s * x, y)[0] - look * r * 0.50
		c.orb("dot" + side, at, Vector3(r * 0.86, r * 1.18, r * 0.80), INK, Sculpt.WET, 1.0, Vector3(0, rad_to_deg(atan(yaw)) * s, 0))
		c.orb("dot" + side, at + look * r * 0.66 + Vector3(-r * 0.24, r * 0.50, r * 0.06), Vector3.ONE * r * 0.22, LIGHT, Sculpt.GLOW)
		# The lines of a shut eye, and of one squeezed shut with joy.
		for part in [["shut", -0.55], ["glee", 0.85]]:
			var points := []
			for i in range(7):
				var a := PI * i / 6.0
				var hit := c.face_at(s * x + cos(a) * r * 1.15, y + (sin(a) - 0.4) * r * part[1])
				points.append(hit[0] + hit[1] * 0.007)
			c.spike(part[0] + side, points, [0.008, 0.015, 0.008], INK, INK, 6, Sculpt.PLATE)


static func brows(c: Sculpt, x: float, y: float, long: float, thick: float, col: Color, slot: int, slant: float = -0.1) -> void:
	c.paint_as(slot)
	for s in [-1.0, 1.0]:
		var points := []
		for i in range(3):
			points.append(c.face_at(s * (x + (i - 1) * long), y + (i - 1) * long * slant + (0.010 if i == 1 else 0.0))[0])
		c.spike("brow_l" if s < 0.0 else "brow_r", points, [thick * 0.75, thick, thick * 0.55], col, col, 7, Sculpt.PLATE)
	c.paint_as(0)


static func cheeks(c: Sculpt, head: String, x: float, y: float, r: float, col: Color) -> void:
	c.paint_as(0)
	for s in [-1.0, 1.0]:
		c.spot(head, Vector3(s * x, y, 3.0), Vector3(s * x, y, 0), Vector2(r, r * 0.66), col)


## Made wide open, so that it lies on the skin when it opens; the face closes it.
static func mouth(c: Sculpt, head: String, y: float, wide: float, lining := Color(0.66, 0.13, 0.22)) -> void:
	c.paint_as(0)
	# An ink line all round, which is all there is to see of a closed mouth.
	for layer in [[0.011, 0.006, Color(0.20, 0.05, 0.09)], [0.0, 0.010, lining]]:
		var first := c._verts.size()
		for i in range(21):
			var f := i / 10.0 - 1.0
			for r in range(6):
				var down := (1.0 - f * f) * r / 5.0
				var hit := c.face_at(f * (wide + layer[0]), y - down * GAPE + lerpf(layer[0], -layer[0], r / 5.0))
				c._point(head, hit[0] + hit[1] * layer[1], hit[1], hit[1], layer[2], Sculpt.WET, 1.0, 0.0)
				c.share({"corner_l" if f < 0.0 else "corner_r": f * f, "chin": down})
		for i in range(20):
			for r in range(5):
				var a := first + i * 6 + r
				c._quad(a, a + 6, a + 7, a + 1)
	var first := c._verts.size()
	for r in range(5):
		for i in range(20):
			var a := TAU * i / 20.0
			var hit := c.face_at(cos(a) * wide * 0.42 * r / 4.0, y - GAPE * (0.72 - sin(a) * 0.23 * r / 4.0))
			c._point("tongue", hit[0] + hit[1] * 0.014, hit[1], hit[1], Color(1.0, 0.50, 0.55), Sculpt.WET, 1.0, 0.0)
	for r in range(4):
		for i in range(20):
			c._quad(first + r * 20 + i, first + r * 20 + (i + 1) % 20, first + r * 20 + 20 + (i + 1) % 20, first + r * 20 + 20 + i)
