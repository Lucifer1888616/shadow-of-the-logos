class_name Construct
extends Level
## A Mantid artificial world: islands over nothing, some moving, some not there.

## A platform that glides between two places and carries whoever stands on it.
class Mover extends AnimatableBody3D:
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var period := 6.0
	var t := 0.0
	func _physics_process(delta: float) -> void:
		t += delta
		position = a.lerp(b, 0.5 - 0.5 * cos(t * TAU / period))

## A platform that is only sometimes true. It flickers before it goes.
class Phantom extends StaticBody3D:
	var t := 0.0
	var shape: CollisionShape3D
	func _physics_process(delta: float) -> void:
		t += delta
		var k := fmod(t, 6.0)
		var solid := k < 4.0
		shape.disabled = not solid
		visible = solid and (k < 3.0 or int(k * 10.0) % 2 == 0)

var arena := false
var safe := Vector3(0, 0.1, 40)

func build() -> void:
	rng.seed = 909
	has_sky = false
	kill_y = -22.0
	music = "music_boss" if arena else "music_sanctuary"
	fog = [Color(0.16, 0.05, 0.24), 30.0, 120.0]
	ambient = Vector3(0.66, 0.55, 0.78)
	if arena:
		_island(Vector3(0, 0, -4), Vector2(48, 48))
		for x in [-19.0, 19.0]:
			for z in [-23.0, 15.0]:
				block(Vector3(x, 8, z), Vector3(3, 16, 3), "temple_green", 3.0, Color(0.85, 0.6, 1.1))
		spawn = Vector3(0, 0.1, 16)
		points["arena"] = Vector3(0, 0, -8)
	else:
		_island(Vector3(0, 0, 40), Vector2(20, 18))
		_island(Vector3(0, 0, 8), Vector2(18, 14))
		_island(Vector3(22, 4, -18), Vector2(16, 16))
		_island(Vector3(-6, 8, -46), Vector2(20, 16))
		_island(Vector3(0, 8, -86), Vector2(28, 24))
		_mover(Vector3(0, -0.5, 27), Vector3(0, -0.5, 19), 5.0)
		_mover(Vector3(8, 1.5, -2), Vector3(14, 3.5, -10), 6.0)
		_phantom(Vector3(12, 5.5, -30))
		_phantom(Vector3(4, 7.0, -36))
		_mover(Vector3(-4, 7.5, -58), Vector3(-2, 7.5, -70), 7.0)
		spawn = Vector3(0, 0.1, 42)
		points["second"] = Vector3(0, 0, 8)
		points["third"] = Vector3(22, 4, -18)
		points["last"] = Vector3(0, 8, -86)
	# Monoliths hanging in the air to swing from, and debris of a half-made city.
	for i in 26:
		var p := Vector3(rng.randf_range(-34, 34), rng.randf_range(20, 34), rng.randf_range(-110, 50))
		block(p, Vector3(rng.randf_range(2, 6), rng.randf_range(3, 12), rng.randf_range(2, 6)), "office_blue" if i % 2 == 0 else "brick_dark", 4.0, Color(0.9, 0.6, 1.2), false)
	for i in 30:
		var p := Vector3(rng.randf_range(-60, 60), rng.randf_range(-40, -18), rng.randf_range(-120, 60))
		block(p, Vector3.ONE * rng.randf_range(3, 9), "brownstone", 4.0, Color(0.5, 0.35, 0.8), false, false)
	for i in 3:
		scroll("%s%d" % ["a" if arena else "d", i], (Vector3(-19 + i * 19, 17.0, -23) if arena else [Vector3(-7, 1.0, 46), Vector3(27, 5.0, -23), Vector3(10, 9.0, -92)][i]))
	health(Vector3(-4, 0.8, 4) if not arena else Vector3(-18, 0.8, 8))
	health(Vector3(-10, 8.8, -46) if not arena else Vector3(18, 0.8, -18))
	finish()

func _island(at: Vector3, size: Vector2) -> void:
	block(at + Vector3(0, -1.5, 0), Vector3(size.x, 3, size.y), "sidewalk", 4.0, Color(0.95, 0.75, 1.2), false)
	block(at + Vector3(0, -5, 0), Vector3(size.x * 0.6, 4, size.y * 0.6), "brick_dark", 4.0, Color(0.7, 0.5, 1.0), false)

func _slab(body: CollisionObject3D, size: Vector3, color: Color) -> CollisionShape3D:
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	MeshKit.inst(MeshKit.box(size, 3.0), Mats.get_mat("metal", true, color, 0.25), Vector3.ZERO, body)
	return cs

func _mover(a: Vector3, b: Vector3, period: float) -> void:
	var m := Mover.new()
	m.a = a
	m.b = b
	m.period = period
	_slab(m, Vector3(6, 1.0, 6), Color(0.6, 1.0, 0.9))
	m.position = a
	add_child(m)

func _phantom(at: Vector3) -> void:
	var p := Phantom.new()
	p.shape = _slab(p, Vector3(6, 1.0, 6), Color(1.0, 0.6, 1.0))
	p.t = rng.randf_range(0.0, 1.0)
	p.position = at
	add_child(p)

func _physics_process(delta: float) -> void:
	super(delta)
	if player and player.state == Player.S.GROUND and player.is_on_floor() and player.get_slide_collision_count() > 0:
		var on := player.get_slide_collision(0).get_collider()
		if on is StaticBody3D and not on is Phantom and not on is AnimatableBody3D:
			var p := player.global_position
			# Keep the respawn point away from edges.
			if not player.ray(p + Vector3(2, 0, 0), p + Vector3(2, -2, 0)).is_empty() and not player.ray(p - Vector3(2, 0, 0), p - Vector3(2, 2, 0)).is_empty():
				safe = p - Vector3(0, Player.HALF - 0.1, 0)

func fell(p: Player) -> void:
	p.teleport(safe)
	p.damage(10.0, p.global_position, true)
	p.toast("It was not there. Back you go.")
