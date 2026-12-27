class_name Visions
extends Node3D
## Several Goddesses stand before Moshe. Only the one with exactly seven arms
## is she. Touching a false one wakes its makers.

signal chosen
signal deceived(at: Vector3)

var level: Level
var figures: Array[MinHapi] = []

func setup(spots: Array, arm_counts: Array) -> void:
	for i in spots.size():
		var f := MinHapi.new()
		f.arms = arm_counts[i]
		f.appear()
		f.life = 100000.0
		f.position = spots[i]
		f.rotation.y = PI
		f.scale = Vector3.ONE * 1.7
		add_child(f)
		figures.append(f)

func near(at: Vector3) -> MinHapi:
	for f in figures:
		if f.global_position.distance_to(at - Vector3(0, Player.HALF, 0)) < 3.0:
			return f
	return null

func touch(f: MinHapi) -> void:
	figures.erase(f)
	Fx.burst(level, f.global_position + Vector3(0, 1.6, 0), Color(0.5, 1.0, 0.4) if f.arms == 7 else Color(0.8, 0.3, 1.0), 50, 6.0, 0.18, 0.9, 0.0)
	if f.arms == 7:
		Sfx.play("pickup", 0.7)
		chosen.emit()
	else:
		Sfx.play("alien", 0.5)
		deceived.emit(f.position)
		f.queue_free()
