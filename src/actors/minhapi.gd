class_name MinHapi
extends Humanoid
## The Goddess as she appears in a vision: emerald skin, white linen, the Atef
## crown, a wreath of her seven-leaved herb and exactly seven arms - three
## symmetrical pairs and one central.

var extra: Array[Node3D] = []
var life := 16.0
## Seven, unless this is one of the false ones.
var arms := 7
var _t := 0.0

func appear() -> MinHapi:
	_construct("minhapi", 0.95)
	# The pair built with the body is the middle one; add one above and one below.
	for pair in [[0.5, 2.15, 0.35], [0.36, 0.75, 0.2]]:
		for s in [-1.0, 1.0]:
			_extra_arm(Vector3(s * 0.2, pair[0], 0.06), Vector3(0.1, 0, s * pair[1]), s * pair[2])
	# The central arm rises behind the crown. False images miss it, or add more.
	if arms == 7:
		_extra_arm(Vector3(0, 0.48, 0.17), Vector3(-0.12, 0, PI), 0.0)
	elif arms == 8:
		for s in [-1.0, 1.0]:
			_extra_arm(Vector3(s * 0.07, 0.48, 0.17), Vector3(-0.12, 0, PI + s * 0.22), 0.0)
	_bake()
	arm_l.rotation = Vector3(0.3, 0, -0.5)
	arm_r.rotation = Vector3(0.3, 0, 0.5)
	brighten(1.35)
	play("hover")
	return self

func _extra_arm(at: Vector3, rot: Vector3, bend: float) -> void:
	var arm := _joint(torso, at)
	arm.rotation = rot
	arm.set_meta("rest", rot)
	# The central arm reaches past the crown, so that all seven can be counted.
	var reach := 2.15 if absf(absf(rot.z) - PI) < 0.3 else 1.0
	_tube(arm, [[0.04, 0.04, 0.042], [-0.05, 0.062, 0.064], [-0.3, 0.046, 0.048]], 7, ARM_UP)
	var fore := _joint(arm, Vector3(0, -0.29 * reach, 0))
	fore.rotation.z = bend
	_tube(fore, [[0.02, 0.046, 0.048], [-0.1, 0.05, 0.05], [-0.25, 0.03, 0.028]], 7, ARM_LOW)
	_taper(fore, Vector4(0.022, -0.245, 0.032, 0.0), Vector4(0.03, -0.35, 0.044, 0.0), GLOVE)
	if reach > 1.0:
		_tube(arm, [[-0.26, 0.047, 0.049], [-0.29 * reach, 0.047, 0.049]], 7, ARM_UP)
	extra.append(arm)

func arm_count() -> int:
	return 2 + extra.size()

func _process(delta: float) -> void:
	super(delta)
	_t += delta
	for i in extra.size():
		var rest: Vector3 = extra[i].get_meta("rest")
		extra[i].rotation = rest + Vector3(sin(_t * 1.1 + i) * 0.07, 0, sin(_t * 0.8 + i * 1.7) * 0.06)
	if life > 0.0:
		life -= delta
		if life <= 0.0:
			Fx.burst(get_parent(), global_position + Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.35), 60, 4.0, 0.2, 1.6, -0.5)
			queue_free()
