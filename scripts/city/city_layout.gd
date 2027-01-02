class_name CityLayout
extends RefCounted
## Where everything stands in the city. Positions are pixels of the 1280 x 720
## opening view, turned into world spots by at(), much as the ranch does it.

const CITY_NAME := "Willowford"
const PLAZA := Vector2(620, 448)
const PLAZA_RADIUS := 5.6
const ARENA := Vector2(735, 188)
const HILL_RADIUS := 7.9

## spot: front of the building. box: size of the part that reacts to the mouse,
## standing on the spot and reaching away from the viewer. sign: its name board.
## scale: how much larger than the kit's own size it is built.
const PLACES := {
	"market": {"name": "Market Square", "key": "1", "open": true, "scale": 1.25, "spot": Vector2(620, 562), "box": Vector3(11.0, 1.5, 11.0), "sign": Vector2(620, 574)},
	"arena": {"name": "Cup Arena", "key": "2", "open": true, "scale": 1.5, "spot": Vector2(735, 306), "box": Vector3(13.4, 4.2, 13.8), "sign": Vector2(735, 318)},
	"hall": {"name": "Creature Hall", "key": "3", "open": true, "scale": 1.35, "spot": Vector2(1040, 500), "box": Vector3(7.6, 4.4, 3.8), "sign": Vector2(1040, 524)},
	"road": {"name": "Ranch Road", "key": "4", "open": true, "scale": 1.3, "spot": Vector2(160, 606), "box": Vector3(4.7, 3.6, 1.6), "sign": Vector2(160, 646)},
	"healer": {"name": "Healer's Cottage", "open": false, "scale": 1.25, "spot": Vector2(176, 330), "box": Vector3(4.0, 2.9, 2.4), "sign": Vector2(176, 352)},
	"carpenter": {"name": "Carpenter", "open": false, "scale": 1.0, "spot": Vector2(868, 650), "box": Vector3(3.8, 2.3, 1.9), "sign": Vector2(868, 674)},
	"library": {"name": "Old Library", "open": false, "scale": 1.5, "spot": Vector2(1092, 262), "box": Vector3(6.2, 5.6, 3.3), "sign": Vector2(1092, 286)},
	"tavern": {"name": "Tavern", "open": false, "scale": 1.1, "spot": Vector2(508, 672), "box": Vector3(3.5, 3.5, 2.3), "sign": Vector2(508, 696)},
}

## Where creatures without a home wait, in front of the Creature Hall.
const WAITING := {"juggler_octopus": Vector2(862, 496), "cottage_crab": Vector2(938, 516), "grumble_cloud": Vector2(1146, 530)}
const WAITING_SIZE := 0.75

const RIVER := [[276, -120], [300, -20], [366, 110], [350, 250], [376, 400], [354, 534], [404, 660], [396, 760], [420, 900]]
## Where the road from the gate crosses the water.
const BRIDGE := [Vector2(302, 556), Vector2(408, 507)]

const ROAD_WIDTH := 1.25
const ROADS := [
	[[-330, 650], [-60, 630], [160, 612], [300, 557], [420, 502], [620, 448]],
	[[620, 448], [690, 392], [735, 326]],
	[[620, 448], [800, 506], [1000, 534], [1180, 526], [1300, 542], [1640, 566]],
	[[620, 448], [618, 580], [690, 670], [760, 760], [800, 900]],
	[[1180, 526], [1216, 420], [1112, 312], [940, 340], [735, 340]],
	[[300, 557], [216, 470], [190, 356], [238, 236], [200, 90], [150, -100]],
]

## Town houses: front middle, width, depth, which way the ridge runs, and turn.
const HOUSES := [
	[88, 236, 2.2, 1.7, "x", 8], [150, 172, 1.9, 1.8, "z", -6], [284, 196, 2.0, 1.6, "x", -10], [72, 424, 2.0, 1.8, "z", 10], [112, 500, 2.0, 1.6, "x", 4],
	[270, 398, 1.8, 1.8, "z", -12], [284, 304, 1.9, 1.6, "x", -8], [452, 130, 2.1, 1.7, "z", 12], [436, 226, 2.0, 1.7, "x", 8], [484, 306, 1.8, 1.7, "z", 14],
	[448, 384, 2.0, 1.6, "x", 10], [846, 424, 2.0, 1.7, "z", -8], [912, 448, 1.9, 1.6, "x", -6],
	[986, 128, 2.1, 1.7, "x", -8], [984, 250, 1.9, 1.7, "z", -14], [1204, 156, 2.0, 1.8, "z", -10], [1222, 262, 2.0, 1.6, "x", -12], [1268, 420, 2.0, 1.8, "z", -10],
	[752, 606, 2.0, 1.6, "x", -4], [1004, 628, 2.0, 1.7, "z", 6], [1082, 622, 1.9, 1.6, "x", 0], [1164, 634, 2.0, 1.7, "z", -6], [1030, 722, 2.0, 1.6, "x", 4],
	[1124, 726, 1.9, 1.7, "z", 0], [1236, 704, 2.1, 1.6, "x", -6], [268, 690, 2.0, 1.7, "z", 8], [58, 732, 2.1, 1.6, "x", 6], [1350, 300, 2.0, 1.6, "x", -10],
	[516, 96, 2.0, 1.7, "x", 6], [936, 386, 1.9, 1.6, "z", -8], [1262, 92, 2.0, 1.6, "x", -10], [1310, 190, 2.0, 1.7, "z", -12],
	[22, 330, 2.0, 1.6, "x", 10], [18, 556, 2.0, 1.7, "z", 12], [60, 150, 2.0, 1.6, "x", 8], [172, 728, 1.9, 1.6, "x", 4],
	[306, 84, 1.9, 1.6, "x", -6], [446, 52, 2.0, 1.6, "z", 8], [1000, 52, 2.0, 1.6, "x", -6], [120, 70, 2.0, 1.7, "z", 6],
]

const LAMPS := [[250, 556], [432, 470], [446, 540], [796, 470], [806, 536], [672, 372], [772, 372], [916, 550], [1194, 500], [642, 606], [1160, 352], [226, 446], [214, 300], [712, 660]]

## Farm plots at the edge of town: middle, width, depth, crop.
const FIELDS := [[1136, 34, 4.6, 2.6, "wheat"], [910, 16, 4.0, 2.4, "greens"], [40, 90, 4.0, 2.4, "greens"], [1362, 620, 4.0, 3.0, "wheat"], [-96, 460, 4.0, 3.0, "greens"]]


## Far houses are built larger, so the back of the town does not shrink away.
static func house_scale(v: float) -> float:
	return lerpf(1.45, 1.0, clampf(v / 560.0, 0.0, 1.0))


static func at(p: Vector2, h: float = 0.0) -> Vector3:
	var scale := RanchLayout.VIEW.x / 1280.0
	return RanchLayout.at(p.x * scale, p.y * scale, h)


static func at_xz(p: Vector2) -> Vector2:
	var w := at(p)
	return Vector2(w.x, w.z)


## A smooth run of world points through a few given pixels.
static func smooth(raw: Array, step: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for r in raw:
		pts.append(at_xz(Vector2(r[0], r[1])))
	var out := PackedVector2Array()
	for i in range(pts.size() - 1):
		var before := pts[maxi(i - 1, 0)]
		var after := pts[mini(i + 2, pts.size() - 1)]
		var steps := maxi(1, int(round(pts[i].distance_to(pts[i + 1]) / step)))
		for s in range(steps):
			out.append(pts[i].cubic_interpolate(pts[i + 1], before, after, float(s) / steps))
	out.append(pts[pts.size() - 1])
	return out
