class_name MeshBatch
extends RefCounted
## Collects hand-built shapes and merges them into one mesh per surface pattern,
## so the detailed ranch stays cheap to draw. Each vertex carries its colour, a
## surface-aligned UV (in world units) and the direction the ink line grows in.

var _tools: Dictionary = {}


func _tool(kind: String) -> SurfaceTool:
	if not _tools.has(kind):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
		_tools[kind] = st
	return _tools[kind]


## A flat convex face. "outward" only has to point roughly away from the solid;
## the winding is sorted out here.
func face(kind: String, pts: Array, color: Color, uvs: Array, dirs: Array, outward: Vector3) -> void:
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	var ccw := n.dot(outward) >= 0.0
	if not ccw:
		n = -n
	var st := _tool(kind)
	for i in range(1, pts.size() - 1):
		# Godot treats clockwise triangles as front facing.
		var order := [0, i + 1, i] if ccw else [0, i, i + 1]
		for k in order:
			var d: Vector3 = (dirs[k] as Vector3).normalized()
			st.set_color(color)
			st.set_uv(uvs[k])
			st.set_normal(n)
			st.set_custom(0, Color(d.x, d.y, d.z))
			st.add_vertex(pts[k])


func box(kind: String, xf: Transform3D, size: Vector3, color: Color) -> void:
	var half := size * 0.5
	var shift := Vector2(xf.origin.x * 1.7 + xf.origin.y, xf.origin.z * 2.3)
	var sides := [
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP],
		[Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP],
		[Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
	]
	for side in sides:
		var axis: Vector3 = side[0]
		var tu: Vector3 = side[1]
		var tv: Vector3 = side[2]
		var eu := absf(tu.dot(size))
		var ev := absf(tv.dot(size))
		var pts: Array = []
		var uvs: Array = []
		var dirs: Array = []
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var local: Vector3 = (axis + tu * corner.x + tv * corner.y) * half
			var uv := Vector2(corner.x * eu * 0.5, corner.y * ev * 0.5)
			# Wood grain runs along the longer side of each face.
			if kind == "wood" and eu > ev:
				uv = Vector2(uv.y, uv.x)
			pts.append(xf * local)
			uvs.append(uv + shift)
			dirs.append(xf.basis * local.sign().normalized())
		face(kind, pts, color, uvs, dirs, xf.basis * axis)


func cylinder(kind: String, xf: Transform3D, top_r: float, bottom_r: float, height: float, segs: int, color: Color, top_color: Color = Color(0, 0, 0, 0)) -> void:
	var cap := color if top_color.a == 0.0 else top_color
	var h := height * 0.5
	var top_pts: Array = []
	var top_uvs: Array = []
	var top_dirs: Array = []
	var bottom_pts: Array = []
	var bottom_uvs: Array = []
	var bottom_dirs: Array = []
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var r0 := Vector3(cos(a0), 0.0, sin(a0))
		var r1 := Vector3(cos(a1), 0.0, sin(a1))
		var pts: Array = [
			xf * (r0 * bottom_r + Vector3(0, -h, 0)), xf * (r1 * bottom_r + Vector3(0, -h, 0)),
			xf * (r1 * top_r + Vector3(0, h, 0)), xf * (r0 * top_r + Vector3(0, h, 0)),
		]
		var u0 := a0 * maxf(top_r, bottom_r)
		var u1 := a1 * maxf(top_r, bottom_r)
		var uvs: Array = [Vector2(u0, -h), Vector2(u1, -h), Vector2(u1, h), Vector2(u0, h)]
		var dirs: Array = [
			xf.basis * (r0 + Vector3.DOWN).normalized(), xf.basis * (r1 + Vector3.DOWN).normalized(),
			xf.basis * (r1 + Vector3.UP).normalized(), xf.basis * (r0 + Vector3.UP).normalized(),
		]
		face(kind, pts, color, uvs, dirs, xf.basis * (r0 + r1).normalized())
		top_pts.append(pts[3])
		top_uvs.append(Vector2(r0.x, r0.z) * top_r)
		top_dirs.append(dirs[3])
		bottom_pts.append(pts[0])
		bottom_uvs.append(Vector2(r0.x, r0.z) * bottom_r)
		bottom_dirs.append(dirs[0])
	if top_r > 0.001:
		face(kind, top_pts, cap, top_uvs, top_dirs, xf.basis * Vector3.UP)
	face(kind, bottom_pts, color, bottom_uvs, bottom_dirs, xf.basis * Vector3.DOWN)


## An upright or tilted hoop lying in the transform's XY plane.
func torus(kind: String, xf: Transform3D, radius: float, tube: float, segs: int, sides: int, color: Color) -> void:
	for i in range(segs):
		for j in range(sides):
			var pts: Array = []
			var uvs: Array = []
			var dirs: Array = []
			var mid := Vector3.ZERO
			for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a := TAU * float(i + c.x) / float(segs)
				var b := TAU * float(j + c.y) / float(sides)
				var ring := Vector3(cos(a), sin(a), 0.0)
				var out := ring * cos(b) + Vector3(0, 0, sin(b))
				pts.append(xf * (ring * radius + out * tube))
				uvs.append(Vector2(float(j + c.y) * 0.1, a * radius))
				dirs.append(xf.basis * out)
				mid += out
			face(kind, pts, color, uvs, dirs, xf.basis * mid.normalized())


## A lumpy faceted stone, bush clump or straw mound.
func rock(kind: String, xf: Transform3D, radius: Vector3, color: Color, seed_value: int, jitter: float = 0.2) -> void:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var verts: Array[Vector3] = []
	for v in [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]:
		verts.append((v as Vector3).normalized())
	var tris := [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]
	var midpoints := {}
	var small: Array = []
	for tri in tris:
		var m: Array[int] = []
		for e in [[0, 1], [1, 2], [2, 0]]:
			var i0: int = tri[e[0]]
			var i1: int = tri[e[1]]
			var key := Vector2i(mini(i0, i1), maxi(i0, i1))
			if not midpoints.has(key):
				midpoints[key] = verts.size()
				verts.append((verts[i0] + verts[i1]).normalized())
			m.append(midpoints[key])
		small.append_array([[tri[0], m[0], m[2]], [tri[1], m[1], m[0]], [tri[2], m[2], m[1]], [m[0], m[1], m[2]]])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bumps: Array[float] = []
	for i in range(verts.size()):
		bumps.append(1.0 + rng.randf_range(-jitter, jitter))
	for tri in small:
		var pts: Array = []
		var uvs: Array = []
		var dirs: Array = []
		var mid := Vector3.ZERO
		for i in tri:
			var local: Vector3 = verts[i] * bumps[i] * radius
			pts.append(xf * local)
			uvs.append(Vector2(local.x + local.y * 0.5, local.z + local.y))
			dirs.append(xf.basis * verts[i])
			mid += verts[i]
		face(kind, pts, color.darkened(rng.randf_range(0.0, 0.07)), uvs, dirs, xf.basis * mid.normalized())


func commit_mesh(kind: String) -> ArrayMesh:
	return _tools[kind].commit()


func kinds() -> Array:
	return _tools.keys()


func commit(parent: Node3D, mats: RanchMaterials) -> void:
	for kind in _tools.keys():
		var mi := MeshInstance3D.new()
		mi.mesh = commit_mesh(kind)
		mi.material_override = mats.painted(kind)
		parent.add_child(mi)
	_tools.clear()
