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
