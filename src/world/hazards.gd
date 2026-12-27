class_name Hazards
## Fire and the things worth saving from it.

## A blaze: hurts to stand in, and dies to rope, barrier, slam or Seven Leaves.
class Fire extends Node3D:
	var level: Level
	var radius := 1.3
	var acid := false
	var life := -1.0  # negative: burns until put out
	var _t := 0.0
	var _flames: Array = []
	var _puff := 0.0

	func _ready() -> void:
		if life < 0.0:
			add_to_group("fire")
		add_to_group("blaze")
		var cols := [Color(1.0, 0.35, 0.05), Color(1.0, 0.65, 0.1), Color(1.0, 0.92, 0.35)]
		if acid:
			cols = [Color(0.2, 0.7, 0.1), Color(0.5, 0.95, 0.2), Color(0.85, 1.0, 0.45)]
		for i in 7:
			var h := (0.5 if acid else 2.7) - (i % 3) * (0.1 if acid else 0.55)
			var f := MeshKit.inst(MeshKit.loft([[h, 0.01, 0.01], [h * 0.45, 0.3, 0.3], [0.0, 0.46, 0.46]], 5), Mats.color(cols[i % 3], 1.0),
				Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * radius * (0.25 + 0.45 * (i % 2)), self)
			_flames.append(f)
		_t = randf() * 10.0

	func _physics_process(delta: float) -> void:
		_t += delta
		for i in _flames.size():
			(_flames[i] as Node3D).scale = Vector3(1.0, 0.75 + 0.35 * sin(_t * (9.0 + i) + i * 2.0), 1.0)
		if life > 0.0:
			life -= delta
			if life <= 0.0:
				queue_free()
				return
		var p := level.player
		if p == null:
			return
		var far := p.global_position.distance_to(global_position)
		_puff -= delta
		if _puff <= 0.0 and far < 50.0:
			_puff = 0.22
			Fx.burst(level, global_position + Vector3(0, 2.4, 0), Color(0.2, 0.18, 0.18), 1, 0.8, 0.6, 1.4, -2.0)
		var rel := p.global_position - global_position
		if p.barrier_t > 0.0 and far < radius + 1.6:
			douse()
			return
		if Vector2(rel.x, rel.z).length() < radius and rel.y > -0.5 and rel.y < 2.2:
			p.damage(7.0, global_position)

	func douse() -> void:
		if not is_in_group("blaze"):
			return
		remove_from_group("blaze")
		if is_in_group("fire"):
			remove_from_group("fire")
		Fx.burst(level, global_position + Vector3(0, 0.6, 0), Color(0.75, 0.8, 0.82), 16, 3.0, 0.3, 0.8, -1.0)
		Sfx.play("web", 0.5)
		if level.player:
			level.player.note("douse")
		queue_free()

## Puts out every blaze within reach of a point.
static func douse_near(tree: SceneTree, at: Vector3, reach: float) -> void:
	for n in tree.get_nodes_in_group("blaze"):
		var f := n as Fire
		if Vector2(f.global_position.x - at.x, f.global_position.z - at.z).length() < reach and absf(f.global_position.y - at.y) < 4.0:
			f.douse()

## The mother plant: what the burners have come for.
class Sapling extends Node3D:
	signal died
	var level: Level
	var hp := 220.0
	var max_hp := 220.0
	var relay := false

	func _ready() -> void:
		add_to_group("sapling")
		if relay:
			MeshKit.inst(MeshKit.loft([[3.0, 0.12, 0.12], [0.0, 0.5, 0.5]], 6), Mats.get_mat("metal"), Vector3.ZERO, self)
			MeshKit.inst(MeshKit.loft([[3.6, 0.9, 0.9], [3.1, 0.15, 0.15]], 10), Mats.color(Color(0.7, 0.85, 1.0), 0.5), Vector3.ZERO, self)
			MeshKit.inst(MeshKit.box(Vector3.ONE * 0.35), Mats.color(Color(0.4, 0.9, 1.0), 1.0), Vector3(0, 4.1, 0), self)
		else:
			Props.cannabis(self, Vector3.ZERO, 3.4)
		for i in 6:
			var a := i * TAU / 6.0
			MeshKit.inst(MeshKit.box(Vector3(0.7, 0.35, 0.3)), Mats.color(Color(0.62, 0.5, 0.3)), Vector3(cos(a) * 0.85, 0.17, sin(a) * 0.85), self).rotation.y = -a + PI * 0.5

	func hit(d: float) -> void:
		if hp <= 0.0:
			return
		hp -= d * Game.damage_scale()
		Fx.burst(level, global_position + Vector3(0, 1.8, 0), Color(0.35, 0.7, 0.2), 8, 3.0)
		Sfx.play("hurt", 1.5)
		if hp <= 0.0:
			died.emit()

## A caged grower who walks free once the bars are broken.
class Captive extends Node3D:
	var model: Humanoid
	var free_t := -1.0

	func _ready() -> void:
		model = Humanoid.new().build(["civ", "civ_coat", "civ_red"][randi() % 3], 0.95)
		add_child(model)
		model.play("cower")

	func release() -> void:
		free_t = 4.0
		model.play("walk")

	func _process(delta: float) -> void:
		if free_t < 0.0:
			return
		free_t -= delta
		model.rotation.y = 0.0
		position.z += -1.6 * delta if free_t > 3.0 else 0.0
		if free_t <= 3.0:
			model.play("idle")
		if free_t <= 0.0:
			Fx.burst(get_parent(), global_position + Vector3(0, 1, 0), Color(0.6, 1.0, 0.4), 14)
			queue_free()
