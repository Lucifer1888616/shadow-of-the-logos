class_name Breakable
extends Node3D
## Pylons, sealed gates and machinery that can be struck or shot.

signal broke
var hp := 40.0
var size := Vector3(0.8, 2.0, 0.8)
var color := Color(0.75, 0.2, 0.85)
var _mesh: MeshInstance3D

func _ready() -> void:
	add_to_group("breakable")
	MeshKit.inst(MeshKit.box(size, 2.0), Mats.get_mat("metal"), Vector3.ZERO, self)
	_mesh = MeshKit.inst(MeshKit.box(Vector3(size.x * 1.1, size.y * 0.25, size.z * 1.1)), Mats.color(color, 0.8), Vector3(0, size.y * 0.3, 0), self)

func _process(delta: float) -> void:
	_mesh.rotate_y(delta * 3.0)

func hit(d: float) -> void:
	hp -= d
	Fx.burst(get_parent(), global_position, color, 6, 4.0)
	Sfx.play("machine", 1.6)
	if hp <= 0.0 and is_in_group("breakable"):
		remove_from_group("breakable")
		Fx.burst(get_parent(), global_position, color, 30, 7.0, 0.3, 0.8)
		Sfx.play("boom")
		broke.emit()
		queue_free()
