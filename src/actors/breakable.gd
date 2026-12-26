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
	var metal := Mats.get_mat("metal")
	if size.x > 2.0:
		# A barred gate with a glowing seal.
		for i in 7:
			var x := -size.x * 0.5 + 0.25 + i * (size.x - 0.5) / 6.0
			MeshKit.inst(MeshKit.box(Vector3(0.22, size.y, 0.22), 2.0), metal, Vector3(x, 0, 0), self)
		for y in [-0.42, -0.1, 0.24, 0.46]:
			MeshKit.inst(MeshKit.box(Vector3(size.x, 0.24, 0.34), 2.0), metal, Vector3(0, size.y * y, 0), self)
		_mesh = MeshKit.inst(MeshKit.loft([[0.7, 0.05, 0.05], [0.0, 0.6, 0.6], [-0.7, 0.05, 0.05]], 6), Mats.color(color, 0.8), Vector3(0, 0, -0.1), self)
		return
	# A Saturnian mast: splayed feet, a tapering column, a dish and a floating cube.
	var h := size.y
	var r := size.x * 0.5
	MeshKit.inst(MeshKit.loft([[-h * 0.38, r * 0.6, r * 0.6], [-h * 0.5, r * 1.2, r * 1.2]], 6), metal, Vector3.ZERO, self)
	MeshKit.inst(MeshKit.loft([[h * 0.22, r * 0.3, r * 0.3], [-h * 0.4, r * 0.55, r * 0.55]], 6), metal, Vector3.ZERO, self)
	MeshKit.inst(MeshKit.loft([[h * 0.18, r * 1.3, r * 1.3], [h * 0.08, r * 0.35, r * 0.35]], 8), metal, Vector3.ZERO, self)
	for a in 3:
		var strut := MeshKit.inst(MeshKit.box(Vector3(0.07, h * 0.45, 0.07)), metal, Vector3.ZERO, self)
		strut.position = Vector3(cos(a * TAU / 3.0) * r * 0.8, -h * 0.26, sin(a * TAU / 3.0) * r * 0.8)
	_mesh = MeshKit.inst(MeshKit.box(Vector3.ONE * r * 0.9), Mats.color(color, 0.8), Vector3(0, h * 0.42, 0), self)
	_mesh.rotation = Vector3(0.6, 0, 0.6)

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
