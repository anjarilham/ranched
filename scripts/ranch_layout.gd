class_name RanchLayout
extends RefCounted
## Where everything stands. Positions are written as pixels on the 1344x756
## concept view, then projected onto the ground through the "whole ranch" camera,
## so the in-game view lines up with the concept.

const CAM_TARGET := Vector3.ZERO
const CAM_OFFSET := Vector3(0.0, 32.14, 38.30)
const CAM_FOV := 34.0
const VIEW := Vector2(1344.0, 756.0)


static func at(u: float, v: float, h: float = 0.0) -> Vector3:
	var eye := CAM_TARGET + CAM_OFFSET
	var forward := (-CAM_OFFSET).normalized()
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward)
	var half := tan(deg_to_rad(CAM_FOV * 0.5))
	var ray := forward \
		+ right * ((u / VIEW.x * 2.0 - 1.0) * half * VIEW.x / VIEW.y) \
		+ up * ((1.0 - v / VIEW.y * 2.0) * half)
	return eye + ray * ((h - eye.y) / ray.y)


## The reverse of at(): where a world point lands in the concept view.
static func project(p: Vector3) -> Vector2:
	var forward := (-CAM_OFFSET).normalized()
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward)
	var half := tan(deg_to_rad(CAM_FOV * 0.5))
	var rel := p - (CAM_TARGET + CAM_OFFSET)
	var depth := maxf(rel.dot(forward), 0.001)
	var nx := rel.dot(right) / depth / (half * VIEW.x / VIEW.y)
	var ny := rel.dot(up) / depth / half
	return Vector2((nx + 1.0) * 0.5 * VIEW.x, (1.0 - ny) * 0.5 * VIEW.y)


static func xz(u: float, v: float) -> Vector2:
	var p := at(u, v)
	return Vector2(p.x, p.z)


# The stream, from the far woods down to the bottom of the view.
const STREAM_PIXELS := [
	[520, -60], [548, 0], [574, 42], [592, 88], [584, 130], [598, 174], [620, 214],
	[640, 262], [662, 304], [690, 332], [724, 362], [764, 398], [800, 440],
	[826, 486], [846, 538], [862, 592], [884, 660], [905, 760], [925, 860],
]

# Dirt paths: each is a width in world units and the points it passes through.
const PATHS := [
	# bridge to the Rest Barn door and on across the meadow
	[1.5, [[668, 342], [628, 358], [560, 372], [490, 372], [430, 390], [360, 392], [280, 372], [200, 392]]],
	# the long road in from the left
	[1.9, [[-80, 528], [40, 470], [120, 432], [200, 392], [236, 352], [250, 300]]],
	# bridge into the training grounds
	[1.7, [[712, 320], [752, 300], [790, 292], [830, 290]]],
	# road leaving to the upper right
	[1.9, [[915, 250], [975, 244], [1040, 205], [1120, 140], [1200, 92], [1300, 40], [1400, 0]]],
	# road leaving to the lower right
	[1.6, [[950, 400], [1030, 452], [1120, 500], [1220, 540], [1420, 590]]],
	# far path behind the meadow
	[1.4, [[-80, 250], [60, 268], [170, 262], [250, 300]]],
]

# Bare earth: centre pixel, then half width and half height in pixels.
const DIRT_PATCHES := [
	[[765, 250], 112, 58],
	[[880, 232], 108, 52],
	[[858, 292], 98, 48],
	[[840, 362], 118, 66],
	[[925, 300], 62, 36],
	[[515, 342], 118, 36],
]

# Water pools: centre pixel, then half width and half height in pixels.
const PONDS := [
	[[386, 521], 60, 40],
	[[565, 434], 57, 29],
	[[986, 335], 72, 30],
]

const STATION_PIXELS := {
	"bridge": [580, 378],
	"pond": [455, 452],
	"meadow": [470, 418],
	"might": [738, 262],
	"agility": [872, 238],
	"sparring": [858, 292],
	"wits": [852, 372],
	"water_course": [968, 334],
}
