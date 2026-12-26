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

## Cannabis rope: two braided cords of hemp, sprouting leaves, between two moving points.
class Strand extends MeshInstance3D:
	const HEMP := Color(0.72, 0.62, 0.32)
	const VINE := Color(0.26, 0.56, 0.16)
	const LEAF := Color(0.34, 0.74, 0.22)
	var im := ImmediateMesh.new()
	var t := 0.0
	func _init() -> void:
		mesh = im
		material_override = Mats.get_mat("white", false)
		top_level = true

	func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		for v in [a, b, c, c, b, a]:
			im.surface_set_normal(Vector3.UP)
			im.surface_set_uv(Vector2.ZERO)
			im.surface_set_color(col)
			im.surface_add_vertex(v)

	func draw(a: Vector3, b: Vector3, slack := 0.0) -> void:
		t += 0.016
		im.clear_surfaces()
		var d := b - a
		var length := d.length()
		if length < 0.05:
			return
		var dir := d / length
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
		var up := side.cross(dir)
		var segs := clampi(int(length * 2.5), 8, 44)
		var centre := func(f: float) -> Vector3:
			var wob := sin(f * 14.0 + t * 30.0) * 0.035 * sin(f * PI)
			return a + d * f + side * wob + Vector3.DOWN * slack * sin(f * PI)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for cord in 2:
			var last: Vector3 = centre.call(0.0)
			for i in range(1, segs + 1):
				var f := float(i) / segs
				var turn := f * length * 4.2 + cord * PI
				var p: Vector3 = centre.call(f) + (side * cos(turn) + up * sin(turn)) * 0.032 * minf(1.0, sin(f * PI) * 4.0)
				var col := HEMP if cord == 0 else VINE
				if i % 2 == 0:
					col = col.darkened(0.25)
				for axis in [side, up]:
					var w: Vector3 = axis * 0.026
					_tri(last - w, last + w, p + w, col)
					_tri(last - w, p + w, p - w, col)
				last = p
		# Leaves along the rope, alternating sides.
		var count := int(length / 1.3)
		for k in count:
			var f := (k + 0.6) / (count + 0.2)
			var at: Vector3 = centre.call(f)
			var out := (side if k % 2 == 0 else -side) + up * (0.5 if k % 3 == 0 else -0.3)
			out = out.normalized()
			for blade in [[-0.7, 0.2], [0.0, 0.3], [0.7, 0.2]]:
				var tip: Vector3 = out.rotated(dir, 0.0) * cos(blade[0]) + dir * sin(blade[0])
				var across := tip.cross(up).normalized() * 0.04
				_tri(at, at + tip * blade[1] * 0.5 + across, at + tip * blade[1], LEAF)
				_tri(at, at + tip * blade[1], at + tip * blade[1] * 0.5 - across, LEAF)
		im.surface_end()
