class_name Props
## Low-poly vehicles, street furniture and machines. Origins sit on the ground,
## vehicles point towards -Z.

static func _put(to: Node3D, mesh: Mesh, color: Color, pos := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	return MeshKit.inst(mesh, Mats.color(color, glow), pos, to)

## A tapered slab: half width, height and z span at the bottom and at the top.
static func _slab(to: Node3D, color: Color, bw: float, by: float, bz0: float, bz1: float, tw: float, ty: float, tz0: float, tz1: float, glow := 0.0) -> void:
	_put(to, MeshKit.hexa([
		Vector3(-tw, ty, tz0), Vector3(tw, ty, tz0), Vector3(tw, ty, tz1), Vector3(-tw, ty, tz1),
		Vector3(-bw, by, bz0), Vector3(bw, by, bz0), Vector3(bw, by, bz1), Vector3(-bw, by, bz1)]), color, Vector3.ZERO, glow)

static func _wheel(to: Node3D, at: Vector3) -> void:
	for part in [[0.36, 0.13, Color(0.06, 0.06, 0.07)], [0.19, 0.14, Color(0.6, 0.62, 0.66)]]:
		var m := _put(to, MeshKit.loft([[part[1], part[0], part[0]], [-part[1], part[0], part[0]]], 8), part[2], at)
		m.rotation.z = PI * 0.5

## kind: "sedan", "taxi", "van" or "pickup".
static func car(parent: Node3D, kind: String, paint: Color) -> Node3D:
	var c := Node3D.new()
	parent.add_child(c)
	var glass := Color(0.14, 0.2, 0.3)
	var trim := Color(0.12, 0.12, 0.13)
	if kind == "taxi":
		paint = Color(0.95, 0.72, 0.08)
	# Sills, then the body with a sloped nose and tail.
	_slab(c, trim, 0.9, 0.28, -2.12, 2.12, 0.95, 0.46, -2.18, 2.18)
	_slab(c, paint, 0.95, 0.46, -2.18, 2.18, 0.92, 0.8, -2.02, 2.1)
	_slab(c, paint, 0.92, 0.8, -2.02, -0.8, 0.86, 0.93, -1.6, -0.8)
	match kind:
		"van":
			_slab(c, paint, 0.92, 0.8, -0.8, 2.1, 0.9, 1.25, -0.9, 2.08)
			_slab(c, glass, 0.9, 1.25, -0.9, 0.1, 0.8, 1.72, -0.45, 0.1)
			_slab(c, paint, 0.91, 1.25, 0.1, 2.08, 0.84, 1.95, 0.0, 2.02)
			_slab(c, paint, 0.82, 1.72, -0.45, 0.1, 0.8, 1.82, -0.3, 0.1)
		"pickup":
			_slab(c, glass, 0.9, 0.86, -0.85, 0.55, 0.74, 1.45, -0.45, 0.45)
			_slab(c, paint, 0.76, 1.45, -0.46, 0.46, 0.7, 1.55, -0.35, 0.4)
			for s in [-0.86, 0.86]:
				_put(c, MeshKit.box(Vector3(0.12, 0.32, 1.45)), paint, Vector3(s, 0.94, 1.35))
			_put(c, MeshKit.box(Vector3(1.84, 0.32, 0.12)), paint, Vector3(0, 0.94, 2.04))
		_:
			_slab(c, glass, 0.9, 0.86, -0.9, 1.25, 0.72, 1.38, -0.3, 0.75)
			_slab(c, paint, 0.75, 1.36, -0.32, 0.78, 0.68, 1.47, -0.2, 0.68)
			_slab(c, paint, 0.92, 0.8, 1.25, 2.1, 0.86, 0.96, 1.25, 1.98)
			for s in [-0.82, 0.82]:
				_put(c, MeshKit.box(Vector3(0.05, 0.5, 0.1)), paint, Vector3(s, 1.12, 0.22))
	if kind == "taxi":
		_put(c, MeshKit.box(Vector3(0.6, 0.18, 0.28)), Color(1.0, 0.95, 0.6), Vector3(0, 1.56, 0.22), 0.8)
		for s in [-0.962, 0.962]:
			_put(c, MeshKit.box(Vector3(0.02, 0.1, 3.0)), trim, Vector3(s, 0.68, 0.1))
	for z in [-2.16, 2.16]:
		_put(c, MeshKit.box(Vector3(1.96, 0.16, 0.16)), Color(0.5, 0.52, 0.56), Vector3(0, 0.45, z))
	for x in [-0.62, 0.62]:
		_put(c, MeshKit.box(Vector3(0.34, 0.14, 0.04)), Color(1.0, 0.95, 0.72), Vector3(x, 0.68, -2.14), 1.0)
		_put(c, MeshKit.box(Vector3(0.3, 0.16, 0.04)), Color(0.9, 0.1, 0.08), Vector3(x, 0.7, 2.14), 1.0)
		_put(c, MeshKit.box(Vector3(0.22, 0.12, 0.08)), trim, Vector3(x * 1.68, 0.98, -0.85))
	_put(c, MeshKit.box(Vector3(0.6, 0.18, 0.04)), trim, Vector3(0, 0.66, -2.14))
	for x in [-0.86, 0.86]:
		for z in [-1.4, 1.4]:
			_wheel(c, Vector3(x, 0.36, z))
	return c

## A flat seven-leaflet leaf, stem at the origin, pointing up; seen from both sides.
static func leaf_mesh(size: float, region := Rect2(0, 0, 1, 1)) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv := region.get_center()
	for leaflet in [[0.0, 1.0], [-34.0, 0.88], [34.0, 0.88], [-68.0, 0.7], [68.0, 0.7], [-108.0, 0.45], [108.0, 0.45]]:
		var a := deg_to_rad(leaflet[0])
		var along := Vector3(sin(a), cos(a), 0)
		var across := Vector3(along.y, -along.x, 0)
		var length: float = size * leaflet[1]
		var mid := along * length * 0.42
		var p := [Vector3.ZERO, mid - across * length * 0.14, along * length, mid + across * length * 0.14]
		for side in [[0, 1, 2, 0, 2, 3], [2, 1, 0, 3, 2, 0]]:
			for i in side:
				st.set_normal(Vector3(0, 0.6, -0.8))
				st.set_uv(uv)
				st.set_color(Color.WHITE)
				st.add_vertex(p[i])
	return st.commit()

## A sacred herb plant in a clay pot.
static func cannabis(parent: Node3D, at: Vector3, height := 1.4) -> void:
	_put(parent, MeshKit.loft([[0.36, 0.27, 0.27], [0.0, 0.19, 0.19]], 8), Color(0.56, 0.3, 0.18), at)
	_put(parent, MeshKit.box(Vector3(0.06, height, 0.06)), Color(0.28, 0.42, 0.16), at + Vector3(0, 0.36 + height * 0.5, 0))
	var greens := [Color(0.22, 0.52, 0.16), Color(0.3, 0.64, 0.2), Color(0.18, 0.43, 0.14)]
	for tier in 4:
		var y := 0.36 + height * (0.18 + tier * 0.22)
		var spread := height * (0.42 - tier * 0.075)
		for k in 3:
			var leaf := _put(parent, leaf_mesh(spread), greens[(tier + k) % 3], at + Vector3(0, y, 0))
			leaf.rotation = Vector3(-1.05, k * TAU / 3.0 + tier * 1.1, 0)
	# The flowering head.
	_put(parent, MeshKit.loft([[0.2, 0.01, 0.01], [0.1, 0.08, 0.08], [-0.06, 0.04, 0.04]], 6), Color(0.56, 0.68, 0.28), at + Vector3(0, 0.36 + height, 0))
	_put(parent, MeshKit.box(Vector3(0.035, 0.05, 0.035)), Color(0.86, 0.5, 0.2), at + Vector3(0.05, 0.48 + height, 0.02))

static func hydrant(parent: Node3D, at: Vector3) -> void:
	var red := Color(0.72, 0.14, 0.1)
	_put(parent, MeshKit.loft([[0.75, 0.04, 0.04], [0.68, 0.14, 0.14], [0.6, 0.17, 0.17], [0.55, 0.12, 0.12], [0.08, 0.13, 0.13], [0.0, 0.18, 0.18]], 8), red, at)
	_put(parent, MeshKit.box(Vector3(0.42, 0.13, 0.13)), red, at + Vector3(0, 0.42, 0))

static func bin(parent: Node3D, at: Vector3) -> void:
	_put(parent, MeshKit.loft([[0.95, 0.3, 0.3], [0.0, 0.24, 0.24]], 8), Color(0.24, 0.3, 0.28), at)
	_put(parent, MeshKit.loft([[1.08, 0.08, 0.08], [1.0, 0.3, 0.3], [0.94, 0.33, 0.33]], 8), Color(0.36, 0.4, 0.4), at)

static func bench(parent: Node3D, at: Vector3) -> void:
	var wood := Color(0.42, 0.28, 0.16)
	_put(parent, MeshKit.box(Vector3(0.55, 0.08, 1.8)), wood, at + Vector3(0, 0.48, 0))
	_put(parent, MeshKit.box(Vector3(0.08, 0.45, 1.8)), wood, at + Vector3(-0.26, 0.82, 0))
	for z in [-0.75, 0.75]:
		_put(parent, MeshKit.box(Vector3(0.5, 0.48, 0.08)), Color(0.14, 0.14, 0.16), at + Vector3(0, 0.24, z))

static func lamp(parent: Node3D, at: Vector3) -> void:
	var iron := Color(0.2, 0.22, 0.26)
	_put(parent, MeshKit.loft([[0.5, 0.11, 0.11], [0.0, 0.2, 0.2]], 8), iron, at)
	_put(parent, MeshKit.loft([[4.9, 0.06, 0.06], [0.45, 0.1, 0.1]], 6), iron, at)
	_put(parent, MeshKit.box(Vector3(0.9, 0.09, 0.09)), iron, at + Vector3(0.38, 4.9, 0))
	_put(parent, MeshKit.loft([[4.95, 0.08, 0.08], [4.78, 0.24, 0.2]], 8), iron, at + Vector3(0.8, 0, 0))
	_put(parent, MeshKit.loft([[4.79, 0.18, 0.15], [4.66, 0.1, 0.08]], 8), Color(1.0, 0.86, 0.52), at + Vector3(0.8, 0, 0), 1.0)

static func water_tower(parent: Node3D, at: Vector3) -> void:
	var steel := Color(0.3, 0.32, 0.36)
	for x in [-1.2, 1.2]:
		for z in [-1.2, 1.2]:
			_put(parent, MeshKit.box(Vector3(0.18, 2.5, 0.18)), steel, at + Vector3(x, 1.25, z))
	var tank := MeshKit.loft([[6.0, 1.75, 1.75], [2.4, 1.85, 1.85]], 12)
	MeshKit.inst(tank, Mats.get_mat("crate"), at, parent)
	for y in [2.9, 4.2, 5.5]:
		_put(parent, MeshKit.loft([[y + 0.1, 1.9, 1.9], [y, 1.91, 1.91]], 12), steel, at)
	_put(parent, MeshKit.loft([[7.2, 0.06, 0.06], [6.0, 2.0, 2.0]], 12), Color(0.34, 0.22, 0.18), at)

## A Saturnian drone: a dished hull, one red lens and two rotor pods.
static func drone(parent: Node3D) -> Array:
	var hull := MeshKit.loft([[0.34, 0.08, 0.08], [0.26, 0.28, 0.3], [0.08, 0.46, 0.5], [-0.04, 0.4, 0.44], [-0.2, 0.14, 0.16]], 10)
	MeshKit.inst(hull, Mats.get_mat("metal"), Vector3.ZERO, parent)
	_put(parent, MeshKit.loft([[0.1, 0.48, 0.52], [0.04, 0.48, 0.52]], 10), Color(0.16, 0.14, 0.2))
	var lens := _put(parent, MeshKit.loft([[0.08, 0.06, 0.06], [0.0, 0.15, 0.15], [-0.08, 0.06, 0.06]], 8), Color(1.0, 0.16, 0.28), Vector3(0, 0.03, -0.46), 1.0)
	lens.rotation.x = PI * 0.5
	var rotors := []
	for s in [-1.0, 1.0]:
		_put(parent, MeshKit.box(Vector3(0.5, 0.07, 0.1)), Color(0.16, 0.17, 0.2), Vector3(s * 0.62, 0.06, 0))
		_put(parent, MeshKit.loft([[0.16, 0.08, 0.08], [-0.05, 0.11, 0.11]], 8), Color(0.3, 0.32, 0.38), Vector3(s * 0.86, 0.06, 0))
		var r := Node3D.new()
		r.position = Vector3(s * 0.86, 0.25, 0)
		parent.add_child(r)
		for a in 2:
			var blade := _put(r, MeshKit.box(Vector3(0.66, 0.015, 0.07)), Color(0.62, 0.66, 0.72))
			blade.rotation.y = a * PI * 0.5
		rotors.append(r)
	_put(parent, MeshKit.box(Vector3(0.025, 0.34, 0.025)), Color(0.5, 0.52, 0.56), Vector3(0.12, 0.45, 0.1))
	_put(parent, MeshKit.box(Vector3(0.07, 0.07, 0.07)), Color(0.8, 0.3, 1.0), Vector3(0.12, 0.64, 0.1), 1.0)
	for x in [-0.12, 0.12]:
		_put(parent, MeshKit.box(Vector3(0.06, 0.06, 0.34)), Color(0.14, 0.14, 0.17), Vector3(x, -0.2, -0.18))
	return rotors
