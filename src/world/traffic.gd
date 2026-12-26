class_name Traffic
## The life of the street: people on the pavements and cars in the lanes.

## Walks a loop of points; crouches when violence comes near.
class Pedestrian extends Node3D:
	var level: Level
	var model: Humanoid
	var path: Array = []
	var at := 0
	var pace := 1.3
	var scared := 0.0
	var _look := 0.0

	func _ready() -> void:
		var outfits := ["civ", "civ_coat", "civ_red"]
		model = Humanoid.new().build(outfits[randi() % 3], 0.95)
		model.scale = Vector3.ONE * randf_range(0.92, 1.04)
		add_child(model)
		model.anim_t = randf() * 3.0
		pace = randf_range(1.1, 1.6)

	func _physics_process(delta: float) -> void:
		var p := level.player
		if p == null:
			return
		var far := p.global_position.distance_to(global_position)
		visible = far < 75.0
		# Distant figures are neither posed nor drawn.
		model.set_process(far < 55.0)
		_look -= delta
		if _look <= 0.0:
			_look = 0.25
			if p.state == Player.S.ACT and far < 8.0:
				scared = 3.0
			for n in get_tree().get_nodes_in_group("enemy"):
				if (n as Node3D).global_position.distance_to(global_position) < 14.0:
					scared = 3.0
		if scared > 0.0:
			scared -= delta
			model.play("cower")
			return
		var goal: Vector3 = path[at]
		var to := goal - position
		if to.length() < 0.3:
			at = (at + 1) % path.size()
			return
		position += to.normalized() * pace * delta
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 8.0))
		model.play("walk", pace / 1.5)

## Drives along one street, brakes for whatever is ahead, and wraps at the edge.
class Car extends AnimatableBody3D:
	var level: Level
	var heading := 1.0  # +1 drives towards +Z
	var speed := 9.0
	var edge := 98.0
	var _v := 0.0

	func _ready() -> void:
		add_to_group("traffic")
		collision_layer = 1
		sync_to_physics = false
		var paint := [Color(0.55, 0.1, 0.1), Color(0.15, 0.25, 0.5), Color(0.6, 0.62, 0.65), Color(0.1, 0.35, 0.25), Color(0.1, 0.1, 0.12)]
		var kinds := ["sedan", "taxi", "taxi", "van", "pickup"]
		var body := Props.car(self, kinds[randi() % kinds.size()], paint[randi() % paint.size()])
		body.rotation.y = PI if heading > 0 else 0.0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.9, 1.5, 4.3)
		cs.shape = box
		cs.position.y = 0.75
		add_child(cs)

	func _blocked(p: Vector3) -> bool:
		var ahead := (p.z - position.z) * heading
		return absf(p.x - position.x) < 1.7 and ahead > -1.0 and ahead < 8.5 and p.y < 2.6

	func _physics_process(delta: float) -> void:
		var stop := level.player != null and _blocked(level.player.global_position)
		for n in get_tree().get_nodes_in_group("traffic"):
			if n != self and _blocked((n as Node3D).position):
				stop = true
		_v = move_toward(_v, 0.0 if stop else speed, delta * (22.0 if stop else 4.0))
		position.z += heading * _v * delta
		if position.z * heading > edge:
			position.z = -edge * heading
