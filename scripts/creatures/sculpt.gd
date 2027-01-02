class_name Sculpt
extends RefCounted
## A lump of clay. Shapes are pressed together into one smooth skin, hard bits
## such as horns and plates are set into it, and `bake` turns it all into one
## mesh bound to bones. This takes seconds, so it is done ahead of time by
## tools/bake_creatures.gd and never while the game runs.
##
## What the mesh tells beast.gdshader about each point:
##   COLOR    the paint, and in alpha how much it glows
##   CUSTOM0  where it was before any bone moved, and how deep in a crease it is
##   CUSTOM1  how much it is plate, horn and wet skin, and how much part of a leg
##            (on a horn, instead, how far along it)
##   CUSTOM2  how much it is main, second and accent colour, so that a mixed
##            creature can wear another's (only when `paint_as` was used)
##   UV       how sharp an edge it is, and how furry     TANGENT  the way the ink line grows

enum { HIDE, PLATE, HORN, WET, GLOW }

const STEP := 0.019
const BLOCK := 8


class Blob:
	var bone := 0
	var cut := false
	var kind := 0
	var leg := 0.0
	## 1 for fur: short strokes instead of pebbled skin.
	var fur := 0.0
	var col := Color.WHITE
	## Its colour slot, see `paint_as`.
	var slot := 0
	## How softly it runs into the others, and how widely its bone pulls.
	var k := 0.06
	var soft := 0.07
	## "limb" from a to b, "ball" or "box" at a.
	var type := 0
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var ra := 0.1
	var rb := 0.1
	var size := Vector3.ONE
	var inv := Basis.IDENTITY

	func dist(p: Vector3) -> float:
		if type == 0:
			var ab := b - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			return (p - a - ab * t).length() - lerpf(ra, rb, t)
		var q := inv * (p - a)
		if type == 1:
			var k0 := (q / size).length()
			var k1 := (q / (size * size)).length()
			return k0 * (k0 - 1.0) / k1 if k1 > 0.0001 else -minf(size.x, minf(size.y, size.z))
		var e := q.abs() - size + Vector3.ONE * ra
		return e.max(Vector3.ZERO).length() + minf(maxf(e.x, maxf(e.y, e.z)), 0.0) - ra


## [name, parent's index or -1, pivot]
var bones: Array = []
## How round balls under 10 cm are. Lower it for a creature with very many.
var small_sides := 24
var blobs: Array[Blob] = []

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _grow := PackedVector3Array()
var _colors := PackedColorArray()
var _rest := PackedFloat32Array()
var _kinds := PackedFloat32Array()
var _uvs := PackedVector2Array()
var _bones := PackedInt32Array()
var _weights := PackedFloat32Array()
var _index := PackedInt32Array()
var _slots := PackedFloat32Array()
var _slot := 0
var _tip_slot := 0
## How far the next point is from the first slot to the tip's.
var _along := 0.0
var _rng := RandomNumberGenerator.new()


func _init(skeleton: Array) -> void:
	bones = skeleton
	_rng.seed = 7


func bone(title: String) -> int:
	for i in range(bones.size()):
		if bones[i][0] == title:
			return i
	push_error("No bone called " + title)
	return 0


## Everything made after this belongs to a colour slot: 1 is the creature's main
## colour, 2 its second, 3 its accent, and 0 never changes (eyes, mouth, teeth).
## `tip` is the slot at the far end of spikes and tufts, when it is another one.
func paint_as(slot: int, tip: int = -1) -> void:
	_slot = slot
	_tip_slot = slot if tip < 0 else tip


# ---------------------------------------------------------------- soft shapes

func limb(at: String, a: Vector3, b: Vector3, ra: float, rb: float, col: Color, k: float = 0.06) -> Blob:
	var s := _blob(at, col, k)
	s.a = a
	s.b = b
	s.ra = ra
	s.rb = rb
	return s


func ball(at: String, c: Vector3, size: Vector3, col: Color, k: float = 0.06, turn: Vector3 = Vector3.ZERO) -> Blob:
	var s := _blob(at, col, k)
	s.type = 1
	s.a = c
	s.size = size
	s.inv = Basis.from_euler(turn * PI / 180.0).inverse()
	return s


func box(at: String, c: Vector3, half: Vector3, edge: float, col: Color, k: float = 0.06, turn: Vector3 = Vector3.ZERO) -> Blob:
	var s := ball(at, c, half, col, k, turn)
	s.type = 2
	s.ra = edge
	return s


func _blob(at: String, col: Color, k: float) -> Blob:
	var s := Blob.new()
	s.bone = bone(at)
	s.col = col
	s.slot = _slot
	s.k = k
	blobs.append(s)
	return s


static func _field(p: Vector3, some: Array[Blob]) -> float:
	var d := 9.0
	for s in some:
		var e := s.dist(p)
		if s.cut:
			var h := maxf(s.k - absf(d + e), 0.0) / s.k
			d = maxf(d, -e) + h * h * s.k * 0.25
		else:
			var h := maxf(s.k - absf(d - e), 0.0) / s.k
			d = minf(d, e) - h * h * s.k * 0.25
	return d


static func _slope(p: Vector3, some: Array[Blob], e: float = 0.008) -> Vector3:
	var way := Vector3(
		_field(p + Vector3(e, 0, 0), some) - _field(p - Vector3(e, 0, 0), some),
		_field(p + Vector3(0, e, 0), some) - _field(p - Vector3(0, e, 0), some),
		_field(p + Vector3(0, 0, e), some) - _field(p - Vector3(0, 0, e), some))
	# In a pinched spot every way is level, and a zero normal draws as a glare.
	return way.normalized() if way.length() > 0.00001 else Vector3.UP


## The point where a line from `from` first meets the skin, and the way the skin faces there.
func touch(from: Vector3, towards: Vector3) -> Array:
	var way := (towards - from).normalized()
	var p := from
	for i in range(80):
		var d := _field(p, blobs)
		if d < 0.002:
			break
		p += way * d * 0.7
	return [p, _slope(p, blobs)]


# ---------------------------------------------------------------- hard bits

## A horn, claw, tooth or thorn through these points, thinner towards the end.
func spike(at: String, points: Array, radii: Array, col: Color, tip: Color, sides: int = 9, kind: int = HORN) -> void:
	var rings := (points.size() - 1) * 5
	var first := _verts.size()
	var side := Vector3.ZERO
	var far := 0.0
	for r in range(rings + 1):
		var t := float(r) / rings
		var p := _curve(points, t)
		far += p.distance_to(_curve(points, maxf(0.0, t - 1.0 / rings)))
		var along := (_curve(points, minf(t + 0.02, 1.0)) - _curve(points, maxf(t - 0.02, 0.0))).normalized()
		side = along.cross(Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.UP).normalized() if r == 0 else (side - along * side.dot(along)).normalized()
		var f := t * (radii.size() - 1)
		var wide := lerpf(radii[int(f)], radii[mini(int(f) + 1, radii.size() - 1)], f - int(f))
		# Growth rings: each one a little step in the horn.
		if kind == HORN and wide > 0.03:
			wide *= 1.0 + 0.07 * (r % 2)
		_along = smoothstep(0.1, 0.9, t)
		for i in range(sides):
			var n := side.rotated(along, TAU * i / sides)
			_point(at, p + n * wide, n, n, col.lerp(tip, smoothstep(0.1, 0.9, t)), kind, smoothstep(-0.10, 0.28, t), 0.25 if i % 2 == 0 else 0.0)
			_kinds[-1] = far
	_along = 0.0
	for r in range(rings):
		for i in range(sides):
			var a := first + r * sides + i
			var b := first + r * sides + (i + 1) % sides
			_quad(a, b, b + sides, a + sides)


func _curve(points: Array, t: float) -> Vector3:
	var f := t * (points.size() - 1)
	var i := mini(int(f), points.size() - 2)
	var p0: Vector3 = points[maxi(i - 1, 0)]
	var p3: Vector3 = points[mini(i + 2, points.size() - 1)]
	return (points[i] as Vector3).cubic_interpolate(points[i + 1], p0, p3, f - i)


## A tooth or thorn standing on the skin where the line meets it.
func spike_on(at: String, from: Vector3, towards: Vector3, lean: Vector3, tall: float, wide: float, col: Color, tip: Color, sides: int = 7) -> void:
	var hit := touch(from, towards)
	var p: Vector3 = hit[0]
	var n: Vector3 = hit[1]
	var up := (n + lean).normalized()
	spike(at, [p - n * wide * 0.6, p + n * tall * 0.35, p + n * tall * 0.35 + up * tall * 0.65], [wide, wide * 0.72, 0.004], col, tip, sides)


## A lock of fur, or a leaf, lying along `out` with its tip falling by `droop`.
func tuft(at: String, from: Vector3, out: Vector3, long: float, wide: float, col: Color, tip: Color, droop: float = 0.20) -> void:
	out = out.normalized()
	spike(at, [from, from + out * long * 0.5, from + out * long - Vector3(0, long * droop, 0)], [wide * 0.8, wide, wide * 0.62, 0.003], col, tip, 6, HIDE)


## A flat fin, feather or leaf along a spine. `wide` is its half width from root to
## tip, and `n` the way its flat side faces.
func blade(at: String, points: Array, wide: Array, n: Vector3, col: Color, tip: Color, thick: float = 0.014, kind: int = HIDE) -> void:
	var rings := (points.size() - 1) * 6
	var first := _verts.size()
	for r in range(rings + 1):
		var t := float(r) / rings
		var p := _curve(points, minf(t, 0.9999))
		var along := (_curve(points, minf(t + 0.02, 0.9999)) - _curve(points, maxf(t - 0.02, 0.0))).normalized()
		var side := along.cross(n).normalized()
		var up := side.cross(along).normalized()
		var f := t * (wide.size() - 1)
		var w := lerpf(wide[int(f)], wide[mini(int(f) + 1, wide.size() - 1)], f - int(f))
		_along = smoothstep(0.25, 1.0, t)
		for q in [[-1.0, 0.0], [-0.5, 1.0], [0.5, 1.0], [1.0, 0.0], [0.5, -1.0], [-0.5, -1.0]]:
			var out: Vector3 = (side * q[0] * 0.5 + up * q[1]).normalized() if q[1] != 0.0 else side * q[0]
			_point(at, p + side * w * q[0] + up * thick * q[1] * (0.2 if r == rings else 1.0), out, along if r == rings else out, col.lerp(tip, _along), kind, smoothstep(-0.2, 0.2, t), 0.3 if q[1] == 0.0 else 0.0)
	_along = 0.0
	for r in range(rings):
		for i in range(6):
			_quad(first + r * 6 + i, first + r * 6 + (i + 1) % 6, first + r * 6 + 6 + (i + 1) % 6, first + r * 6 + 6 + i)


## A hard block with crisp edges: walls, beams, steps. `half` is half its size.
func block(at: String, middle: Vector3, half: Vector3, col: Color, turn: Vector3 = Vector3.ZERO, kind: int = PLATE) -> void:
	var outline := [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]
	slab(at, outline, Transform3D(Basis.from_euler(turn * PI / 180.0), middle), half.z, col, col, kind)


## A flat shape with a thickness: gables, lightning. `outline` runs anticlockwise
## in the x and y of `place`; it goes from `col` at the first point to `tip` at the top.
func slab(at: String, outline: Array, place: Transform3D, half: float, col: Color, tip: Color, kind: int = PLATE) -> void:
	var flat := PackedVector2Array(outline)
	var middle := Vector2.ZERO
	var low := INF
	var high := -INF
	for q in flat:
		middle += q / flat.size()
		low = minf(low, q.y)
		high = maxf(high, q.y)
	var n := flat.size()
	var outwards: Array[Vector2] = []
	for i in range(n):
		var a := (flat[i] - flat[(i + n - 1) % n]).normalized()
		var b := (flat[(i + 1) % n] - flat[i]).normalized()
		outwards.append((Vector2(a.y, -a.x) + Vector2(b.y, -b.x)).normalized())
	var put := func(i: int, z: float, normal: Vector3) -> void:
		var q := flat[i]
		var grow := place.basis * Vector3(outwards[i].x, outwards[i].y, z).normalized()
		_point(at, place * Vector3(q.x, q.y, z * half), (place.basis * normal).normalized(), grow, col.lerp(tip, (q.y - low) / maxf(high - low, 0.001)), kind, 1.0, 0.4)
	for z in [-1.0, 1.0]:
		var first := _verts.size()
		for i in range(n):
			put.call(i, z, Vector3(0, 0, z))
		for i in Geometry2D.triangulate_polygon(flat):
			_index.append(first + i)
	for i in range(n):
		var j := (i + 1) % n
		var along := (flat[j] - flat[i]).normalized()
		var first := _verts.size()
		for q in [[i, -1.0], [j, -1.0], [j, 1.0], [i, 1.0]]:
			put.call(q[0], q[1], Vector3(along.y, -along.x, 0))
		_quad(first, first + 1, first + 2, first + 3)


## Where the face is at this x and y, seen from the front. Near the rim it slides inwards.
func face_at(x: float, y: float) -> Array:
	var hit := touch(Vector3(x, y, 3.0), Vector3(x, y, 0))
	for i in range(40):
		if absf(hit[0].z) < 2.0 and absf(_field(hit[0], blobs)) < 0.01:
			break
		x *= 0.96
		hit = touch(Vector3(x, y, 3.0), Vector3(x, y, 0))
	return hit


## A spot of paint lying on the skin, where the line meets it.
func spot(at: String, from: Vector3, towards: Vector3, size: Vector2, col: Color, lift: float = 0.004) -> void:
	var middle := touch(from, towards)
	var n: Vector3 = middle[1]
	var across := Vector3.UP.cross(n).normalized() if absf(n.y) < 0.95 else Vector3.RIGHT
	var up := n.cross(across)
	var first := _verts.size()
	for r in range(5):
		for i in range(20):
			var a := TAU * i / 20.0
			var p: Vector3 = middle[0] + (across * cos(a) * size.x + up * sin(a) * size.y) * (r / 4.0)
			var hit := touch(p + n * 0.15, p - n * 0.1)
			_point(at, hit[0] + hit[1] * lift, hit[1], hit[1], col, HIDE, 1.0, 0.0)
	for r in range(4):
		for i in range(20):
			_quad(first + r * 20 + i, first + r * 20 + (i + 1) % 20, first + r * 20 + 20 + (i + 1) % 20, first + r * 20 + 20 + i)


## Shares the last point made between bones: {name: weight}. The rest stays with its own.
func share(with: Dictionary) -> void:
	var i := _bones.size() - 4
	var j := 1
	for title in with:
		_bones[i + j] = bone(title)
		_weights[i + j] = with[title]
		_weights[i] -= with[title]
		j += 1


## A round rim.
func hoop(at: String, middle: Vector3, axis: Vector3, radius: float, thick: float, col: Color) -> void:
	var across := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	var points := []
	# A little further than round, so no gap is left where it closes.
	for i in range(15):
		points.append(middle + across.rotated(axis, TAU * i / 13.0) * radius)
	spike(at, points, [thick, thick], col, col, 6, PLATE)


## A chipped slab lying on the skin where the line meets it. `size` is its half
## width and half length; `ahead` is the way its length runs.
func plate_on(at: String, from: Vector3, towards: Vector3, size: Vector2, tall: float, col: Color, ahead: Vector3 = Vector3.BACK, corners: int = 7) -> void:
	var hit := touch(from, towards)
	var up: Vector3 = hit[1]
	var across := ahead.cross(up).normalized()
	var along := up.cross(across).normalized()
	var base: Vector3 = hit[0]
	var rim: Array[Vector2] = []
	for i in range(corners):
		var a := TAU * (i + _rng.randf_range(-0.22, 0.22)) / corners
		# Between an oval and a box.
		var c := Vector2(cos(a), sin(a))
		c /= pow(pow(absf(c.x), 3.0) + pow(absf(c.y), 3.0), 1.0 / 3.0)
		rim.append(c * size * _rng.randf_range(0.90, 1.05))
	# Foot, shoulder, bevel, and a slightly domed top.
	var rings := [[0.90, -tall * 1.3, 0.15], [1.04, tall * 0.35, 0.72], [0.96, tall * 0.80, 1.0], [0.72, tall, 1.0]]
	var at_ring := func(r: int, i: int) -> Vector3:
		var c: Vector2 = rim[i % corners] * float(rings[r][0])
		var drop := (c / size).length_squared() * 0.10 * minf(size.x, size.y)
		return base + across * c.x + along * c.y + up * (float(rings[r][1]) - drop)
	var tone := col * _rng.randf_range(0.90, 1.10)
	tone.a = 0.0
	for i in range(corners):
		for r in range(3):
			var q := [at_ring.call(r, i), at_ring.call(r, i + 1), at_ring.call(r + 1, i + 1), at_ring.call(r + 1, i)]
			var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			if n.dot(q[0] - base) < 0.0:
				n = -n
			var first := _verts.size()
			for j in range(4):
				var ring := r + (1 if j > 1 else 0)
				var out: Vector3 = (q[j] - base - up * tall * 0.2).normalized()
				_point(at, q[j], n, out, tone.lightened(0.10 if r == 2 else 0.0), PLATE, rings[ring][2], 1.0 if ring == 2 else 0.1)
			_quad(first, first + 1, first + 2, first + 3)
		var first := _verts.size()
		_point(at, base + up * tall * 1.04, up, up, tone, PLATE, 1.0, 0.0)
		for j in range(2):
			var q: Vector3 = at_ring.call(3, i + j)
			_point(at, q, up, (q - base).normalized(), tone, PLATE, 1.0, 0.5)
		_index.append_array([first, first + 1, first + 2])


## A ball for eyes, or only its upper part for an eyelid. An eye fades to `rim`
## away from the way it looks.
func orb(at: String, c: Vector3, size: Vector3, col: Color, kind: int, part: float = 1.0, turn: Vector3 = Vector3.ZERO, rim: Color = col, looks: Vector3 = Vector3.BACK) -> void:
	# Small ones need fewer points.
	var big := maxf(size.x, maxf(size.y, size.z))
	var sides := small_sides if big < 0.1 else 24
	var rings := sides * 2 / 3
	var b := Basis.from_euler(turn * PI / 180.0)
	var first := _verts.size()
	for r in range(rings + 1):
		var high := PI * part * r / rings
		for i in range(sides):
			var a := TAU * i / sides
			var n := Vector3(sin(high) * cos(a), cos(high), sin(high) * sin(a))
			_point(at, c + b * (n * size), (b * (n / size)).normalized(), (b * (n / size)).normalized(), rim.lerp(col, smoothstep(0.60, 0.97, (b * n).dot(looks.normalized()))), kind, 1.0, 1.0 if part < 1.0 and r == rings else 0.0)
	for r in range(rings):
		for i in range(sides):
			var a := first + r * sides + i
			var d := first + r * sides + (i + 1) % sides
			_quad(a, d, d + sides, a + sides)


func _point(at: String, p: Vector3, n: Vector3, grow: Vector3, col: Color, kind: int, open: float, edge: float) -> void:
	_verts.append(p)
	_normals.append(n)
	_grow.append(grow)
	_colors.append(Color(col.r, col.g, col.b, 1.0 if kind == GLOW else 0.0))
	_rest.append_array([p.x, p.y, p.z, open])
	_kinds.append_array([1.0 if kind == PLATE else 0.0, 1.0 if kind == HORN else 0.0, 1.0 if kind in [WET, GLOW] else 0.0, 0.0])
	_uvs.append(Vector2(edge, 1.0 if kind == HIDE else 0.0))
	_bones.append_array([bone(at), 0, 0, 0])
	_weights.append_array([1.0, 0.0, 0.0, 0.0])
	var slots := [0.0, 0.0, 0.0, 0.0]
	slots[_slot] += 1.0 - _along
	slots[_tip_slot] += _along
	_slots.append_array([slots[1], slots[2], slots[3], 0.0])


func _quad(a: int, b: int, c: int, d: int) -> void:
	_index.append_array([a, b, c, a, c, d])


# ---------------------------------------------------------------- baking

var _low := Vector3.ZERO
var _count := Vector3i.ZERO
var _blocks: Array[Vector3i] = []
var _near: Array = []
var _sampled: Array = []
var _skin: PackedVector3Array
var _skin_block: PackedInt32Array
var _finished: Array = []
var _lock := Mutex.new()


func bake() -> ArrayMesh:
	if not blobs.is_empty():
		_bake_skin()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	var tangents := PackedFloat32Array()
	for g in _grow:
		tangents.append_array([g.x, g.y, g.z, 1.0])
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_CUSTOM0] = _rest
	arrays[Mesh.ARRAY_CUSTOM1] = _kinds
	arrays[Mesh.ARRAY_BONES] = _bones
	arrays[Mesh.ARRAY_WEIGHTS] = _weights
	# Godot draws the side whose corners run clockwise.
	for i in range(0, _index.size(), 3):
		var a := _index[i]
		var b := _index[i + 1]
		var c := _index[i + 2]
		if (_verts[b] - _verts[a]).cross(_verts[c] - _verts[a]).dot(_normals[a] + _normals[b] + _normals[c]) > 0.0:
			_index[i + 1] = c
			_index[i + 2] = b
	arrays[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	var custom := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	for w in _slots:
		if w > 0.0:
			arrays[Mesh.ARRAY_CUSTOM2] = _slots
			custom |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
			break
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, custom)
	return mesh


func _bake_skin() -> void:
	var low := Vector3.ONE * 99.0
	var high := -low
	for s in blobs:
		if s.cut:
			continue
		var r := Vector3.ONE * (maxf(s.ra, s.rb) if s.type == 0 else s.size.length())
		low = low.min(s.a - r).min((s.b if s.type == 0 else s.a) - r)
		high = high.max(s.a + r).max((s.b if s.type == 0 else s.a) + r)
	_low = low - Vector3.ONE * STEP * 2.0
	_count = Vector3i((high - _low) / (STEP * BLOCK)) + Vector3i.ONE
	# Only the blocks the skin passes through are worth looking into.
	var half := STEP * BLOCK * 0.5
	for x in range(_count.x):
		for y in range(_count.y):
			for z in range(_count.z):
				var c := _low + Vector3(x, y, z) * half * 2.0 + Vector3.ONE * half
				if absf(_field(c, blobs)) < half * 2.9:
					var some: Array[Blob] = []
					for s in blobs:
						if s.dist(c) < half * 2.9 + 0.20:
							some.append(s)
					_blocks.append(Vector3i(x, y, z))
					_near.append(some)
	_sampled.resize(_blocks.size())
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_sample, _blocks.size()))

	# One point in every small cube the skin crosses, then a face across every
	# crossed edge.
	var spot := {}
	for i in range(_blocks.size()):
		var d: PackedFloat32Array = _sampled[i]
		var n := BLOCK + 1
		for x in range(BLOCK):
			for y in range(BLOCK):
				for z in range(BLOCK):
					var at := (x * n + y) * n + z
					var corner := [d[at], d[at + 1], d[at + n], d[at + n + 1], d[at + n * n], d[at + n * n + 1], d[at + n * n + n], d[at + n * n + n + 1]]
					var inside := 0
					for v in corner:
						inside += 1 if v < 0.0 else 0
					if inside == 0 or inside == 8:
						continue
					var sum := Vector3.ZERO
					var hits := 0
					for e in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
						var p: float = corner[e[0]]
						var q: float = corner[e[1]]
						if (p < 0.0) != (q < 0.0):
							var t := p / (p - q)
							sum += Vector3(e[0] >> 2, (e[0] >> 1) & 1, e[0] & 1).lerp(Vector3(e[1] >> 2, (e[1] >> 1) & 1, e[1] & 1), t)
							hits += 1
					var cell := _blocks[i] * BLOCK + Vector3i(x, y, z)
					spot[cell] = _skin.size()
					_skin.append(_low + (Vector3(cell) + sum / hits) * STEP)
					_skin_block.append(i)
	var first := _verts.size()
	for i in range(_blocks.size()):
		var d: PackedFloat32Array = _sampled[i]
		var n := BLOCK + 1
		for x in range(BLOCK):
			for y in range(BLOCK):
				for z in range(BLOCK):
					var at := (x * n + y) * n + z
					var here := d[at] < 0.0
					var cell := _blocks[i] * BLOCK + Vector3i(x, y, z)
					for e in [[n * n, Vector3i(0, 1, 0), Vector3i(0, 0, 1)], [n, Vector3i(1, 0, 0), Vector3i(0, 0, 1)], [1, Vector3i(1, 0, 0), Vector3i(0, 1, 0)]]:
						if (d[at + int(e[0])] < 0.0) == here:
							continue
						var u: Vector3i = e[1]
						var v: Vector3i = e[2]
						if spot.has(cell) and spot.has(cell - u) and spot.has(cell - u - v) and spot.has(cell - v):
							_quad(first + spot[cell], first + spot[cell - u], first + spot[cell - u - v], first + spot[cell - v])

	var jobs := ceili(_skin.size() / 400.0)
	_finished.resize(jobs)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_finish, jobs))
	for job in _finished:
		_verts.append_array(job[0])
		_normals.append_array(job[1])
		_grow.append_array(job[1])
		_colors.append_array(job[2])
		_rest.append_array(job[3])
		_kinds.append_array(job[4])
		_uvs.append_array(job[5])
		_bones.append_array(job[6])
		_weights.append_array(job[7])
		_slots.append_array(job[8])


func _sample(i: int) -> void:
	var some: Array[Blob] = _near[i]
	var from := _low + Vector3(_blocks[i] * BLOCK) * STEP
	var out := PackedFloat32Array()
	for x in range(BLOCK + 1):
		for y in range(BLOCK + 1):
			for z in range(BLOCK + 1):
				out.append(_field(from + Vector3(x, y, z) * STEP, some))
	_lock.lock()
	_sampled[i] = out
	_lock.unlock()


## Works out how each point faces, how deep it lies, its paint and its bones.
func _finish(job: int) -> void:
	var pos := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var rest := PackedFloat32Array()
	var kinds := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var bone_ids := PackedInt32Array()
	var weights := PackedFloat32Array()
	var slots := PackedFloat32Array()
	for i in range(job * 400, mini((job + 1) * 400, _skin.size())):
		var p := _skin[i]
		var some: Array[Blob] = _near[_skin_block[i]]
		var n := _slope(p, some)
		# Open skin has room in front of it; a crease does not.
		var open := 0.0
		for reach in [0.03, 0.07, 0.14]:
			open += clampf(_field(p + n * reach, some) / reach, 0.0, 1.0) / 3.0
		var edge := clampf(1.0 - -_field(p - n * 0.05, some) / 0.05, 0.0, 1.0)
		var nearest := 9.0
		for s in some:
			if not s.cut:
				nearest = minf(nearest, s.dist(p))
		var col := Vector3.ZERO
		var kind := [0.0, 0.0, 0.0, 0.0, 0.0]
		var leg := 0.0
		var fur := 0.0
		var total := 0.0
		var share_of := [0.0, 0.0, 0.0, 0.0]
		var pull := {}
		for s in some:
			var e := s.dist(p)
			var w := 3.0 * exp(-absf(e) / 0.012) if s.cut else exp(-(e - nearest) / 0.028)
			col += Vector3(s.col.r, s.col.g, s.col.b) * w
			kind[s.kind] += w
			share_of[s.slot] += w
			leg += s.leg * w
			fur += s.fur * w
			total += w
			if not s.cut:
				pull[s.bone] = float(pull.get(s.bone, 0.0)) + exp(-(e - nearest) / s.soft)
		col /= total
		pos.append(p)
		normals.append(n)
		colors.append(Color(col.x, col.y, col.z, kind[GLOW] / total))
		rest.append_array([p.x, p.y, p.z, open])
		kinds.append_array([kind[PLATE] / total, kind[HORN] / total, kind[WET] / total, leg / total])
		uvs.append(Vector2(edge, fur / total))
		slots.append_array([share_of[1] / total, share_of[2] / total, share_of[3] / total, 0.0])
		var order := pull.keys()
		order.sort_custom(func(x: int, y: int) -> bool: return pull[x] > pull[y])
		var sum := 0.0
		for j in range(mini(4, order.size())):
			sum += pull[order[j]]
		for j in range(4):
			bone_ids.append(order[j] if j < order.size() else 0)
			weights.append(pull[order[j]] / sum if j < order.size() else 0.0)
	_lock.lock()
	_finished[job] = [pos, normals, colors, rest, kinds, uvs, bone_ids, weights, slots]
	_lock.unlock()
