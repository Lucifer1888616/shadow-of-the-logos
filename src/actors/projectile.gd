class_name Projectile
extends Node3D
## Enemy energy bolts and Moshe's binding filament.

var velocity := Vector3.ZERO
var friendly := false
var dmg := 9.0
var life := 2.0
var level: Level

func _ready() -> void:
	var c := Color(0.03, 0.14, 0.1) if friendly else Color(1.0, 0.45, 0.15)
	MeshKit.inst(MeshKit.box(Vector3.ONE * 0.22), Mats.color(c, 0.9), Vector3.ZERO, self)
	if friendly:
		MeshKit.inst(MeshKit.box(Vector3(0.34, 0.07, 0.07)), Mats.color(Color(0.2, 0.9, 0.55), 0.9), Vector3.ZERO, self)

func _physics_process(delta: float) -> void:
	life -= delta
	var next := global_position + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, next, 1)
	if life <= 0.0 or get_world_3d().direct_space_state.intersect_ray(q):
		Fx.burst(level, global_position, Color(0.1, 0.5, 0.35) if friendly else Color(1, 0.5, 0.2), 4, 2.0)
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
		for n in get_tree().get_nodes_in_group("breakable"):
			if (n as Node3D).global_position.distance_to(global_position) < 1.2:
				(n as Breakable).hit(20.0)
				queue_free()
				return
	elif level.player and level.player.global_position.distance_to(global_position) < 0.8:
		level.player.damage(dmg, global_position - velocity)
		queue_free()
