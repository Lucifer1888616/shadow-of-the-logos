class_name Level
extends Node3D
## Base level: static geometry with baked vertex lighting and shadows, plus actors.

const SUN := Vector3(0.45, 0.75, 0.48)
const CELL := 4.0

var spawn := Vector3(0, 1.0, 0)
var spawn_yaw := 0.0
var kill_y := -20.0
var music := "music_city"
var fog := [Color(0.21, 0.17, 0.29), 30.0, 105.0]
var ambient := Vector3(0.5, 0.48, 0.62)
var has_sky := true
var scrolls: Array = []
var points := {}
## Rooftop centres, for bots, civilians and collectibles.
var roofs: Array[Vector3] = []
## Baked point lights: [position, Color, radius].
var lights: Array = []

var player: Player
## While positive, foes move at a third of their speed (a last-moment dodge).
var focus_t := 0.0
var defeats := 0
var runner: Node
var rng := RandomNumberGenerator.new()

var _boxes: Array = []  # [AABB, texture, tile, tint]
var _occluders: Array[AABB] = []
## Static decorations, merged into a few meshes by finish().
var _decor := Node3D.new()
var _finished := false

func build() -> void:
	pass

func foe_time() -> float:
	return 0.3 if focus_t > 0.0 else 1.0

func _physics_process(delta: float) -> void:
	focus_t = maxf(0.0, focus_t - delta)

## Every third foe down leaves a healing bud behind.
func defeated(at: Vector3) -> void:
	defeats += 1
	if player:
		player.gain(8.0)
		if defeats % 3 == 0:
			health(at + Vector3(0, -0.2, 0))

## Called when the player drops below kill_y.
func fell(p: Player) -> void:
	p.damage(999.0, p.global_position, true)

## A solid textured block. pos is its centre.
func block(pos: Vector3, size: Vector3, tex: String, tile := 4.0, tint := Color.WHITE, shadow := true, collide := true) -> void:
	_boxes.append([AABB(pos - size * 0.5, size), tex, tile, tint])
	if shadow and size.y > 0.8:
		_occluders.append(AABB(pos - size * 0.5, size))
	if collide:
		var b := StaticBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = size
		c.shape = s
		b.add_child(c)
		b.position = pos
		add_child(b)

func _shadowed(p: Vector3) -> bool:
	var to := p + SUN.normalized() * 90.0
	for a in _occluders:
		if a.intersects_segment(p, to):
			return true
	return false

func _light(p: Vector3, n: Vector3, ground: float) -> Color:
	var d := maxf(n.dot(SUN.normalized()), 0.0)
	if d > 0.0 and _shadowed(p + n * 0.15):
		d = 0.0
	var ao := clampf(0.68 + (p.y - ground) * 0.11, 0.68, 1.0)
	var c := Color((ambient.x + 0.62 * d) * ao, (ambient.y + 0.55 * d) * ao, (ambient.z + 0.42 * d) * ao)
	for l in lights:
		var to: Vector3 = l[0] - p
		var f: float = clampf(1.0 - to.length() / l[2], 0.0, 1.0)
		if f > 0.0 and n.dot(to.normalized()) > -0.1:
			c += (l[1] as Color) * f * f * 1.6
	return c

## Merges all blocks into one mesh per texture and 40 m region, lit per vertex.
func finish() -> void:
	var tools := {}
	for b in _boxes:
		var a: AABB = b[0]
		var centre := a.get_center()
		var key := "%s|%d|%d" % [b[1], floori(centre.x / 40.0), floori(centre.z / 40.0)]
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = [st, b[1]]
		var st: SurfaceTool = tools[key][0]
		var tile: float = b[2]
		var half := a.size * 0.5
		for f in MeshKit.FACES:
			var n: Vector3 = f[0]
			if n.y < 0 and a.position.y <= 0.05:
				continue
			var r: Vector3 = f[1]
			var u: Vector3 = f[2]
			var w := (r.abs() * a.size).length()
			var h := (u.abs() * a.size).length()
			var nx := maxi(1, ceili(w / CELL))
			var ny := maxi(1, ceili(h / CELL))
			var origin := centre + n * half - r * half.abs() * r.abs() + u * half.abs() * u.abs()
			origin = centre + n * (n.abs() * half).length() - r * w * 0.5 + u * h * 0.5
			var grid: Array = []
			for j in ny + 1:
				var row: Array = []
				for i in nx + 1:
					var p := origin + r * (w * i / nx) - u * (h * j / ny)
					row.append([p, Vector2(w * i / nx, h * j / ny) / tile, _light(p, n, a.position.y) * (b[3] as Color)])
				grid.append(row)
			for j in ny:
				for i in nx:
					var q := [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
					MeshKit.quad(st, q.map(func(v): return v[0]), q.map(func(v): return v[1]), q.map(func(v): return v[2]), n)
	for key in tools:
		var m: ArrayMesh = tools[key][0].commit()
		MeshKit.inst(m, Mats.get_mat(tools[key][1], false), Vector3.ZERO, self)
	_boxes.clear()
	_merge_decor()

## Where build() should put decorations so that they get merged.
func decor() -> Node3D:
	if _finished:
		return self
	if not _decor.is_inside_tree():
		add_child(_decor)
	return _decor

func _merge_decor() -> void:
	var tools := {}
	for node in _decor.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var xf := mi.transform
		var up := mi.get_parent()
		while up != _decor:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var key := "%d|%d|%d" % [mi.material_override.get_instance_id(), floori(xf.origin.x / 50.0), floori(xf.origin.z / 50.0)]
		if not tools.has(key):
			tools[key] = [SurfaceTool.new(), mi.material_override]
		(tools[key][0] as SurfaceTool).append_from(mi.mesh, 0, xf)
	for key in tools:
		MeshKit.inst((tools[key][0] as SurfaceTool).commit(), tools[key][1], Vector3.ZERO, self)
	# Levels without decorations never added the holder.
	if _decor.get_parent() == self:
		remove_child(_decor)
	_decor.queue_free()
	_finished = true

# --- decoration and actors -------------------------------------------------

func deco(size: Vector3, pos: Vector3, mat: Material, tile := 0.0) -> MeshInstance3D:
	return MeshKit.inst(MeshKit.box(size, tile), mat, pos, decor())

func sign_quad(tex: String, pos: Vector3, size: Vector2, yaw: float) -> void:
	var q := QuadMesh.new()
	q.size = size
	var m := MeshKit.inst(q, Mats.get_mat(tex, false, Color.WHITE, 0.6), pos, self)
	m.rotation.y = yaw

func scroll(id: String, pos: Vector3) -> void:
	if id in Game.progress.scrolls:
		return
	var p := Pickup.new()
	p.kind = "scroll"
	p.id = id
	p.position = pos
	add_child(p)
	scrolls.append(p)

func health(pos: Vector3) -> void:
	var p := Pickup.new()
	p.kind = "health"
	p.position = pos
	add_child(p)

func enemy(kind: String, pos: Vector3, group := "") -> Enemy:
	var e: Enemy
	if kind == "jackal":
		e = Jackal.new()
	elif kind == "serpent":
		e = Serpent.new()
	elif kind == "mantis":
		e = Mantis.new()
	elif kind == "hollow":
		e = Hollow.new()
	elif kind == "aion":
		e = Aion.new()
	elif kind == "cube":
		e = CubeBoss.new()
	else:
		e = Enemy.new()
	e.kind = kind
	e.position = pos
	e.level = self
	if group != "":
		e.add_to_group(group)
	add_child(e)
	return e
