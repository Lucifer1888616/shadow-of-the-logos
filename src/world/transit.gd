class_name Transit
## Things that move people, willingly or not.

## A subway car that runs one track, over and over, with a horn before it.
class Train extends Node3D:
	var level: Level
	var x := 0.0
	var heading := 1.0
	var period := 9.0
	var wait := 4.0
	var speed := 34.0
	var running := false
	var halted := false
	var _warned := false
	var _lamp: MeshInstance3D

	func _ready() -> void:
		add_to_group("train")
		MeshKit.inst(MeshKit.box(Vector3(3.2, 3.0, 17.0), 4.0), Mats.get_mat("metal"), Vector3(0, 1.9, 0), self)
		MeshKit.inst(MeshKit.box(Vector3(3.3, 0.5, 17.1)), Mats.color(Color(0.55, 0.14, 0.12)), Vector3(0, 1.2, 0), self)
		for i in 6:
			MeshKit.inst(MeshKit.box(Vector3(3.26, 0.9, 1.8)), Mats.color(Color(1.0, 0.9, 0.6), 0.85), Vector3(0, 2.4, -6.5 + i * 2.6), self)
		for s in [-1.0, 1.0]:
			MeshKit.inst(MeshKit.box(Vector3(0.5, 0.3, 0.1)), Mats.color(Color(1, 1, 0.8), 1.0), Vector3(s, 1.0, 8.55 * heading), self)
		# A signal at the track side warns before the car arrives.
		_lamp = MeshKit.inst(MeshKit.box(Vector3(0.35, 0.35, 0.35)), Mats.color(Color(1.0, 0.1, 0.05), 1.0), Vector3.ZERO, self)
		_lamp.top_level = true
		_lamp.visible = false
		position = Vector3(x, 0, -200.0 * heading)
		visible = false

	func _physics_process(delta: float) -> void:
		var p := level.player
		if not running:
			if halted:
				_lamp.visible = false
				return
			wait -= delta
			if wait < 2.0 and p:
				if not _warned:
					_warned = true
					Sfx.play("danger", 0.6)
				_lamp.visible = int(wait * 6.0) % 2 == 0
				_lamp.global_position = Vector3(x, 0.6, p.global_position.z - heading * 9.0)
			if wait <= 0.0:
				running = true
				visible = true
				_lamp.visible = false
				position = Vector3(x, 0, -110.0 * heading + (-35.0))
				Sfx.play("machine", 0.7)
			return
		position.z += heading * speed * delta * level.foe_time()
		if p and absf(p.global_position.x - x) < 1.9 and absf(p.global_position.z - position.z) < 8.8 and p.global_position.y < 4.2:
			p.damage(22.0, Vector3(x, p.global_position.y, p.global_position.z - heading))
			p.velocity.x = signf(p.global_position.x - x + 0.01) * 14.0
			p.note("train_hit")
		if position.z * heading > 90.0 + 35.0:
			running = false
			visible = false
			_warned = false
			wait = period

## Someone to be walked to safety. Moves while Moshe is near; foes go for them.
class Escort extends Node3D:
	signal died
	var level: Level
	var model: Humanoid
	var goal := Vector3.ZERO
	var hp := 160.0
	var max_hp := 160.0
	var arrived := false

	func _ready() -> void:
		add_to_group("sapling")
		model = Humanoid.new().build("civ_coat", 0.95)
		add_child(model)
		MeshKit.inst(MeshKit.box(Vector3(0.22, 0.22, 0.22)), Mats.color(Color(0.3, 0.9, 1.0), 1.0), Vector3(0, 2.4, 0), self).rotation = Vector3(0.8, 0.8, 0)

	func hit(d: float) -> void:
		if hp <= 0.0 or arrived:
			return
		hp -= d * Game.damage_scale()
		Sfx.play("hurt", 1.3)
		model.play("hurt")
		if hp <= 0.0:
			died.emit()

	func _physics_process(delta: float) -> void:
		if arrived or hp <= 0.0 or level.player == null:
			return
		var to := (goal - position).slide(Vector3.UP)
		if to.length() < 1.0:
			arrived = true
			model.play("idle")
			return
		var near := level.player.global_position.distance_to(global_position) < 9.0
		var menaced := get_tree().get_nodes_in_group("enemy").any(func(e): return (e as Node3D).global_position.distance_to(global_position) < 4.0)
		if near and not menaced:
			position += to.normalized() * 2.6 * delta
			model.rotation.y = lerp_angle(model.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 8.0))
			model.play("walk", 1.4)
		else:
			model.play("cower" if menaced else "idle")
