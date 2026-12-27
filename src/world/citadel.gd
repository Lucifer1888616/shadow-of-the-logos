class_name Citadel
extends Level
## The Saturnian engine beneath the city: a stair of platforms into the dark,
## and the chambers at the bottom of it.

## A beam that sweeps round a post. Jump it, or be somewhere else.
class Sweeper extends Node3D:
	var level: Level
	var length := 7.0
	var rate := 1.3
	var stopped := false

	func _ready() -> void:
		add_to_group("sweeper")
		MeshKit.inst(MeshKit.loft([[1.2, 0.2, 0.2], [0.0, 0.5, 0.5]], 8), Mats.get_mat("metal"), Vector3.ZERO, self)
		MeshKit.inst(MeshKit.box(Vector3(length, 0.14, 0.14)), Mats.color(Color(1.0, 0.15, 0.2), 1.0), Vector3(length * 0.5, 0.7, 0), self)

	func _physics_process(delta: float) -> void:
		if stopped:
			visible = false
			return
		rotate_y(rate * delta * level.foe_time())
		var p := level.player
		if p == null:
			return
		var rel := p.global_position - global_position
		var along := rel.dot(global_basis.x)
		var off := absf(rel.dot(global_basis.z))
		var feet := rel.y - Player.HALF
		if along > 0.3 and along < length and off < 0.45 and feet < 0.75 and feet > -1.2:
			p.damage(12.0, global_position)
			p.note("beam_hit")

var hall := ""  # "", "arena" or "throne"
var safe := Vector3(0, 0.1, 30)

func build() -> void:
	rng.seed = 666
	has_sky = false
	kill_y = -75.0
	music = "music_boss" if hall != "" else "music_city"
	fog = [Color(0.05, 0.03, 0.06) if hall != "throne" else Color(0.02, 0.0, 0.03), 30.0, 110.0]
	ambient = Vector3(0.55, 0.46, 0.55)
	if hall == "":
		_descent()
	else:
		_hall()
	finish()

func _plate(at: Vector3, size: Vector2) -> void:
	block(at + Vector3(0, -1, 0), Vector3(size.x, 2, size.y), "metal", 4.0, Color(0.85, 0.75, 0.85), false)
	for s in [-1.0, 1.0]:
		deco(Vector3(size.x, 0.12, 0.2), at + Vector3(0, 0.07, s * (size.y * 0.5 - 0.1)), Mats.color(Color(0.75, 0.2, 0.85), 0.9))
	lights.append([at + Vector3(0, 5, 0), Color(0.6, 0.25, 0.8), 16.0])

func _sweep(at: Vector3, length: float, rate: float) -> void:
	var s := Sweeper.new()
	s.level = self
	s.length = length
	s.rate = rate
	s.position = at
	add_child(s)

func _descent() -> void:
	# Each plate is lower and further on than the last.
	_plate(Vector3(0, 0, 30), Vector2(16, 16))
	_plate(Vector3(0, -8, 8), Vector2(18, 18))
	_plate(Vector3(18, -17, -12), Vector2(16, 16))
	_plate(Vector3(-4, -26, -28), Vector2(20, 18))
	_plate(Vector3(-18, -36, -52), Vector2(16, 16))
	_plate(Vector3(0, -46, -74), Vector2(30, 24))
	_sweep(Vector3(0, -8, 8), 8.0, 1.2)
	_sweep(Vector3(-4, -26, -28), 9.0, -1.4)
	_sweep(Vector3(0, -46, -74), 11.0, 1.1)
	for i in 40:
		var a := i * 0.83
		var at := Vector3(cos(a) * rng.randf_range(34, 48), rng.randf_range(-60, 16), -22 + sin(a) * rng.randf_range(45, 70))
		block(at, Vector3(rng.randf_range(4, 9), rng.randf_range(10, 34), rng.randf_range(4, 9)), "metal", 6.0, Color(0.5, 0.4, 0.55))
	sign_quad("sigil_cube", Vector3(0, -34, -92), Vector2(20, 20), 0.0)
	for i in 3:
		scroll("t%d" % i, [Vector3(6, 1.0, 34), Vector3(23, -16.0, -17), Vector3(-23, -35.0, -57)][i])
	health(Vector3(6, -7.2, 14))
	health(Vector3(-10, -25.2, -34))
	spawn = Vector3(0, 0.1, 32)
	points["third"] = Vector3(18, -17, -12)
	points["floor"] = Vector3(0, -46, -74)

func _hall() -> void:
	_plate(Vector3(0, 0, -4), Vector2(46, 46))
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		block(Vector3(cos(a) * 21.0, 9, -4 + sin(a) * 21.0), Vector3(3, 18, 3), "metal", 3.0, Color(0.6, 0.45, 0.65))
	for i in 24:
		var a := i * 0.262 * 1.7
		block(Vector3(cos(a) * 45.0, rng.randf_range(-10, 30), -4 + sin(a) * 45.0), Vector3(8, rng.randf_range(12, 30), 8), "metal", 6.0, Color(0.45, 0.35, 0.5), false)
	if hall == "arena":
		sign_quad("sigil_cube", Vector3(0, 12, -27), Vector2(12, 12), 0.0)
	health(Vector3(-16, 0.8, 8))
	health(Vector3(16, 0.8, -16))
	scroll("x" + hall, Vector3(0, 12.0, -4))
	spawn = Vector3(0, 0.1, 15)
	points["centre"] = Vector3(0, 0, -4)

func fell(p: Player) -> void:
	p.teleport(safe)
	p.damage(10.0, p.global_position, true)
	p.toast("The engine has no floor. Back up.")

func _physics_process(delta: float) -> void:
	super(delta)
	if player and player.state == Player.S.GROUND and player.is_on_floor():
		var p := player.global_position
		if not player.ray(p + Vector3(3, 0, 0), p + Vector3(3, -2, 0)).is_empty() and not player.ray(p - Vector3(3, 0, 0), p - Vector3(3, 2, 0)).is_empty():
			safe = p - Vector3(0, Player.HALF - 0.1, 0)
