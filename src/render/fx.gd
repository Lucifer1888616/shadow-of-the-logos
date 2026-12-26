class_name Fx
## Billboard particles and the filament strand.

class Puff extends Sprite3D:
	var vel := Vector3.ZERO
	var life := 0.4
	var grav := 6.0
	func _process(delta: float) -> void:
		life -= delta
		vel.y -= grav * delta
		position += vel * delta
		if life <= 0.0:
			queue_free()

static func burst(parent: Node, at: Vector3, color: Color, n := 8, spd := 3.0, size := 0.12, life := 0.35, grav := 6.0) -> void:
	for i in n:
		var p := Puff.new()
		p.texture = Mats.tex("white")
		p.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		p.pixel_size = size / 64.0
		p.modulate = color
		p.shaded = false
		p.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		p.vel = Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1)).normalized() * spd * randf_range(0.4, 1.0)
		p.life = life * randf_range(0.6, 1.2)
		p.grav = grav
		parent.add_child(p)
		p.global_position = at

## A four-pointed star that snaps open where a blow lands.
class Star extends Node3D:
	var life := 0.14
	var age := 0.0
	var size := 1.0
	func _ready() -> void:
		var m := Mats.color(Color(1.0, 0.92, 0.55), 1.0)
		for k in 2:
			var ray := MeshKit.inst(MeshKit.hexa([
				Vector3(-0.001, 0.55, -0.001), Vector3(0.001, 0.55, -0.001), Vector3(0.001, 0.55, 0.001), Vector3(-0.001, 0.55, 0.001),
				Vector3(-0.07, 0, -0.07), Vector3(0.07, 0, -0.07), Vector3(0.07, 0, 0.07), Vector3(-0.07, 0, 0.07)]), m, Vector3.ZERO, self)
			var back := MeshKit.inst(ray.mesh, m, Vector3.ZERO, self)
			ray.rotation = Vector3(0, 0, k * PI * 0.5 + PI * 0.25)
			back.rotation = Vector3(0, 0, k * PI * 0.5 + PI * 1.25)
	func _process(delta: float) -> void:
		age += delta
		var cam := get_viewport().get_camera_3d()
		if cam:
			global_basis = cam.global_basis
		scale = Vector3.ONE * size * (0.5 + age / life)
		if age >= life:
			queue_free()

static func impact(parent: Node, at: Vector3, size := 1.0) -> void:
	var s := Star.new()
	s.size = size
	parent.add_child(s)
	s.global_position = at

## A black, three-sided strand with emerald highlights between two moving points.
class Strand extends MeshInstance3D:
	var im := ImmediateMesh.new()
	var t := 0.0
	func _init() -> void:
		mesh = im
		material_override = Mats.get_mat("white", false)
		top_level = true
	func draw(a: Vector3, b: Vector3, slack := 0.0) -> void:
		t += 0.016
		im.clear_surfaces()
		var d := b - a
		if d.length() < 0.05:
			return
		var side := d.normalized().cross(Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT).normalized()
		var up := side.cross(d.normalized())
		var segs := 8
		var pts: Array[Vector3] = []
		for i in segs + 1:
			var f := float(i) / segs
			var wob := sin(f * 14.0 + t * 30.0) * 0.05 * sin(f * PI)
			pts.append(a + d * f + side * wob + Vector3.DOWN * slack * sin(f * PI))
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in segs:
			var r := 0.035 + 0.015 * sin(i * 2.3 + t * 20.0)
			var ring := [side, -side * 0.5 + up * 0.87, -side * 0.5 - up * 0.87]
			for k in 3:
				var col := Color(0.1, 0.75, 0.45) if k == 1 and i % 2 == 0 else Color(0.02, 0.03, 0.03)
				var q := [pts[i] + ring[k] * r, pts[i] + ring[(k + 1) % 3] * r, pts[i + 1] + ring[(k + 1) % 3] * r, pts[i + 1] + ring[k] * r]
				for v in [0, 1, 2, 0, 2, 3, 2, 1, 0, 3, 2, 0]:
					im.surface_set_normal(Vector3.UP)
					im.surface_set_uv(Vector2.ZERO)
					im.surface_set_color(col)
					im.surface_add_vertex(q[v])
		im.surface_end()
