class_name MeshKit
## Builds low-poly meshes. Triangles are wound clockwise seen from outside (Godot's front face).

static func quad(st: SurfaceTool, p: Array, uv: Array, col: Array, n: Vector3) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.set_color(col[i])
		st.add_vertex(p[i])

## Tapered prism from y=0 down to y=-length (or up if length is negative).
static func prism(r0: Vector2, r1: Vector2, length: float, sides := 6, caps := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := maxf(0.0, -length)
	var bot := minf(0.0, -length)
	var rt := r0 if length > 0 else r1
	var rb := r1 if length > 0 else r0
	var w := Color.WHITE
	for i in sides:
		# u = 0.5 is the front (-Z) of the body.
		var a0 := TAU * i / sides + PI / 2.0
		var a1 := TAU * (i + 1) / sides + PI / 2.0
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var t0 := Vector3(d0.x * rt.x, top, d0.z * rt.y)
		var t1 := Vector3(d1.x * rt.x, top, d1.z * rt.y)
		var b0 := Vector3(d0.x * rb.x, bot, d0.z * rb.y)
		var b1 := Vector3(d1.x * rb.x, bot, d1.z * rb.y)
		var u0 := float(i) / sides
		var u1 := float(i + 1) / sides
		var n := (d0 + d1).normalized()
		quad(st, [t1, t0, b0, b1], [Vector2(u1, 0), Vector2(u0, 0), Vector2(u0, 1), Vector2(u1, 1)], [w, w, w, w], n)
		if caps:
			for tri in [[Vector3(0, top, 0), t0, t1, Vector3.UP], [Vector3(0, bot, 0), b1, b0, Vector3.DOWN]]:
				for k in 3:
					st.set_normal(tri[3])
					st.set_uv(Vector2(0.5, 0.02 if k == 0 else 0.06))
					st.set_color(w)
					st.add_vertex(tri[k])
	return st.commit()

## A smooth tube through cross-sections [y, rx, rz, z_offset], listed top to bottom.
## `region` is the part of the texture it wraps in; u = 0.5 faces -Z.
static func loft(rings: Array, sides: int, region := Rect2(0, 0, 1, 1), bulk := 1.0, cap_top := true, cap_bottom := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: float = rings[0][0]
	var span: float = top - float(rings[-1][0])
	var w := Color.WHITE
	var vert := func(k: int, i: int) -> Array:
		var r: Array = rings[k]
		var a := TAU * i / sides + PI / 2.0
		var cz: float = r[3] if r.size() > 3 else 0.0
		var p := Vector3(cos(a) * r[1] * bulk, r[0], sin(a) * r[2] * bulk + cz)
		var n := Vector3(cos(a) / maxf(r[1], 0.001), 0.0, sin(a) / maxf(r[2], 0.001)).normalized()
		var uv := region.position + Vector2(float(i) / sides, (top - float(r[0])) / span) * region.size
		return [p, uv, n]
	var emit := func(v: Array) -> void:
		st.set_normal(v[2])
		st.set_uv(v[1])
		st.set_color(w)
		st.add_vertex(v[0])
	for k in rings.size() - 1:
		for i in sides:
			var t0: Array = vert.call(k, i)
			var t1: Array = vert.call(k, i + 1)
			var b0: Array = vert.call(k + 1, i)
			var b1: Array = vert.call(k + 1, i + 1)
			for v in [t1, t0, b0, t1, b0, b1]:
				emit.call(v)
	for end in [[0, cap_top, Vector3.UP], [rings.size() - 1, cap_bottom, Vector3.DOWN]]:
		if not end[1]:
			continue
		var k: int = end[0]
		var mid: Array = [Vector3(0, rings[k][0], rings[k][3] if rings[k].size() > 3 else 0.0), Vector2.ZERO, end[2]]
		for i in sides:
			var a: Array = vert.call(k, i)
			var b: Array = vert.call(k, i + 1)
			mid[1] = (a[1] + b[1]) * 0.5
			var tri := [mid, [a[0], a[1], end[2]], [b[0], b[1], end[2]]] if k == 0 else [mid, [b[0], b[1], end[2]], [a[0], a[1], end[2]]]
			for v in tri:
				emit.call(v)
	return st.commit()

## A block whose eight corners are given: top (front-left, front-right, back-right,
## back-left) then bottom in the same order. Used for feet, noses and car bodies.
static func hexa(c: Array, region := Rect2(0, 0, 1, 1)) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := Color.WHITE
	var uv := [region.position, region.position + Vector2(region.size.x, 0), region.end, region.position + Vector2(0, region.size.y)]
	var centre := Vector3.ZERO
	for p in c:
		centre += p / 8.0
	for f in [[0, 1, 2, 3], [5, 4, 7, 6], [1, 0, 4, 5], [3, 2, 6, 7], [2, 1, 5, 6], [0, 3, 7, 4]]:
		var p := [c[f[0]], c[f[1]], c[f[2]], c[f[3]]]
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[3]).normalized()
		var mid: Vector3 = (p[0] + p[1] + p[2] + p[3]) / 4.0
		var out := n.dot(mid - centre) >= 0.0
		if not out:
			n = -n
		# Godot's front faces are clockwise seen from outside.
		if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0.0:
			p.reverse()
		quad(st, p, uv, [w, w, w, w], n)
	return st.commit()

static func box(size: Vector3, uv_tile := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := Color.WHITE
	var h := size * 0.5
	for f in FACES:
		var n: Vector3 = f[0]
		var r: Vector3 = f[1]
		var u: Vector3 = f[2]
		var c := n * h
		var rr := r * h
		var uu := u * h
		var us := Vector2(1, 1)
		if uv_tile > 0:
			us = Vector2((r * size).length(), (u * size).length()) / uv_tile
		quad(st, [c - rr + uu, c + rr + uu, c + rr - uu, c - rr - uu],
			[Vector2.ZERO, Vector2(us.x, 0), us, Vector2(0, us.y)], [w, w, w, w], n)
	return st.commit()

## normal, right, up (as seen from outside)
const FACES := [
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
	[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
	[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
]

static func inst(mesh: Mesh, mat: Material, pos := Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if parent:
		parent.add_child(mi)
	return mi
