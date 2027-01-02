class_name RanchLayout
extends RefCounted
## Where everything stands. Positions are written as pixels on the 1344x756
## concept view, then projected onto the ground through the "whole ranch" camera,
## so the in-game view lines up with the concept.

const CAM_TARGET := Vector3.ZERO
const CAM_OFFSET := Vector3(0.0, 32.14, 38.30)
const CAM_FOV := 34.0
const VIEW := Vector2(1344.0, 756.0)

## The player's "whole ranch" view sits a little further back than the camera the
## pixel positions are measured with, so the roomier ranch fits between the menus.
const OVERVIEW_TARGET := Vector3(0.9, 0.0, 0.0)
const OVERVIEW_OFFSET := CAM_OFFSET * 1.12

# The Rest Barn: middle of its floor in pixels, turn in degrees, and size.
const BARN_PIXEL := [424, 268]
const BARN_YAW := 14.0
const BARN_SCALE := 1.45

## Middle of each training yard, in pixels. Everything in a yard is placed
## relative to this, so a whole yard can be moved by changing one line.
const YARDS := {
	"might": [752, 205],
	"agility": [990, 188],
	"sparring": [888, 322],
	"wits": [1000, 487],
	"water": [1085, 335],
}
const RING_RADIUS := 2.8
const MAZE_SCALE := 1.25
const COURSE_SCALE := 1.12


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
	[1.5, [[668, 342], [628, 358], [560, 374], [490, 388], [430, 402], [360, 402], [280, 388], [200, 392]]],
	# the long road in from the left
	[1.9, [[-80, 528], [40, 470], [120, 432], [200, 392], [212, 345], [200, 300]]],
	# bridge to the sparring ring, in the middle of the training grounds
	[1.7, [[712, 320], [760, 312], [830, 320]]],
	# off that path up to the might yard
	[1.3, [[768, 312], [764, 250]]],
	# past the ring and out to the upper right, skirting the agility yard
	[1.7, [[888, 290], [930, 266], [1030, 264], [1110, 225], [1180, 160], [1300, 60], [1400, 0]]],
	# past the ring and out to the lower right, between the pool and the maze
	[1.5, [[888, 360], [960, 388], [1060, 402], [1150, 425], [1230, 490], [1420, 590]]],
	# down to the maze
	[1.3, [[925, 378], [945, 440]]],
	# far path behind the meadow
	[1.4, [[-80, 250], [60, 268], [170, 262], [200, 300]]],
]

## How a newcomer walks in from the city: along the long road, then to its home.
const ROAD_IN := [[-80, 528], [40, 470], [120, 432], [200, 400]]

# Bare earth: centre pixel, then half width and half height in pixels.
const DIRT_PATCHES := [
	[[754, 206], 100, 50],
	[[990, 192], 122, 54],
	[[888, 322], 90, 54],
	[[1000, 487], 138, 66],
	[[450, 352], 165, 44],
]

# Water pools: centre pixel, then half width and half height in pixels.
const PONDS := [
	[[386, 521], 60, 40],
	[[565, 434], 57, 29],
	[[1085, 335], 82, 34],
]

const STATION_PIXELS := {
	"bridge": [580, 378],
	"pond": [455, 452],
	"meadow": [455, 420],
	"pond_bank": [375, 444],
	"west_meadow": [340, 400],
	"south_meadow": [470, 560],
	"might": [752, 218],
	"agility": [986, 214],
	"sparring": [888, 322],
	"wits": [1012, 487],
	"water_course": [1005, 340],
}
