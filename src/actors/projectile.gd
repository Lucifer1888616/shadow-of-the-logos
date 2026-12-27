class_name Projectile
extends Node3D
## Enemy energy bolts and Moshe's binding rope.

var velocity := Vector3.ZERO
var friendly := false
var dmg := 9.0
var life := 2.0
var level: Level
## A firebomb falls in an arc and leaves a fire where it lands.
var bomb := false
var acid := false
const DROP := 14.0

func _ready() -> void:
	add_to_group("shot" if friendly else "foe_shot")
	if not friendly:
		MeshKit.inst(MeshKit.box(Vector3.ONE * 0.22), Mats.color(Color(0.5, 1.0, 0.2) if acid else Color(1.0, 0.45, 0.15), 0.9), Vector3.ZERO, self)
		return
	# A knot of hemp trailing leaves.
	MeshKit.inst(MeshKit.loft([[0.13, 0.03, 0.03], [0.03, 0.13, 0.13], [-0.11, 0.04, 0.04]], 6), Mats.color(Color(0.62, 0.74, 0.3), 0.8), Vector3.ZERO, self)
	for k in 3:
		var leaf := MeshKit.inst(Props.leaf_mesh(0.3), Mats.color(Color(0.3, 0.72, 0.2), 0.8), Vector3.ZERO, self)
		leaf.rotation = Vector3(PI * 0.5, k * TAU / 3.0, 0)

func _physics_process(delta: float) -> void:
	if not friendly:
		delta *= level.foe_time()
	life -= delta
	if bomb:
		velocity.y -= DROP * delta
	var next := global_position + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, next, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	if bomb and wall:
		_burst_into_flame(wall.position)
		return
	if life <= 0.0 or wall:
		Fx.burst(level, global_position, Color(0.35, 0.7, 0.2) if friendly else Color(1, 0.5, 0.2), 4, 2.0)
		queue_free()
		return
	global_position = next
	rotate_y(delta * 14.0)
	if friendly:
		for n in get_tree().get_nodes_in_group("enemy"):
			var e := n as Enemy
			if not e.is_dead() and e.global_position.distance_to(global_position) < 0.9 + e.girth:
				e.bind()
				queue_free()
				return
		for n in get_tree().get_nodes_in_group("blaze"):
			var f := n as Hazards.Fire
			if Vector2(f.global_position.x - global_position.x, f.global_position.z - global_position.z).length() < f.radius + 0.4 and global_position.y - f.global_position.y < 3.0:
				Hazards.douse_near(get_tree(), f.global_position, 1.8)
				queue_free()
				return
		for n in get_tree().get_nodes_in_group("breakable"):
			if (n as Node3D).global_position.distance_to(global_position) < 1.2:
				(n as Breakable).hit(20.0)
				queue_free()
				return
		return
	if bomb:
		for n in get_tree().get_nodes_in_group("sapling"):
			if (n as Node3D).global_position.distance_to(global_position - Vector3(0, 1.0, 0)) < 1.2:
				n.call("hit", dmg)
				_burst_into_flame((n as Node3D).global_position + Vector3(1.6, 0, 1.0))
				return
	if level.player and level.player.global_position.distance_to(global_position) < 0.8:
		level.player.damage(dmg, global_position - velocity)
		queue_free()

func _burst_into_flame(at: Vector3) -> void:
	var f := Hazards.Fire.new()
	f.acid = acid
	f.level = level
	f.radius = 1.0
	f.life = 5.0
	f.position = at
	level.add_child(f)
	Sfx.play("boom", 1.8)
	queue_free()
