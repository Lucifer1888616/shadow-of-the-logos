class_name Humanoid
extends Node3D
## Segmented low-poly figure with procedural animation. Feet at the origin, facing -Z.

var hips: Node3D
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var fore_l: Node3D
var fore_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var shin_l: Node3D
var shin_r: Node3D

var anim := "idle"
var anim_t := 0.0
var speed := 1.0
var _meshes: Array[MeshInstance3D] = []

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j

func _part(parent: Node3D, r0: Vector2, r1: Vector2, length: float, mat: Material, pos := Vector3.ZERO, sides := 6) -> MeshInstance3D:
	var mi := MeshKit.inst(MeshKit.prism(r0, r1, length, sides), mat, pos, parent)
	_meshes.append(mi)
	return mi

func build(cloth: String, face: String, emblem := "", skin := Color(0.72, 0.53, 0.4), bulk := 1.0, glove := Color(0.08, 0.3, 0.22)) -> Humanoid:
	var c := Mats.get_mat(cloth)
	var g := Mats.color(glove)
	hips = _joint(self, Vector3(0, 0.95, 0))
	_part(hips, Vector2(0.17, 0.11) * bulk, Vector2(0.15, 0.1) * bulk, 0.16, c, Vector3(0, 0.08, 0))
	torso = _joint(hips, Vector3(0, 0.06, 0))
	_part(torso, Vector2(0.15, 0.1) * bulk, Vector2(0.27, 0.15) * bulk, -0.52, c, Vector3.ZERO, 8)
	if emblem != "":
		var q := QuadMesh.new()
		q.size = Vector2(0.27, 0.27)
		var e := MeshKit.inst(q, Mats.get_mat(emblem), Vector3(0, 0.33, -0.158 * bulk), torso)
		e.rotation.y = PI
		_meshes.append(e)
	head = _joint(torso, Vector3(0, 0.55, 0))
	_part(head, Vector2(0.055, 0.055), Vector2(0.06, 0.06), -0.07, Mats.color(skin), Vector3(0, -0.04, 0))
	_part(head, Vector2(0.105, 0.11), Vector2(0.13, 0.135), -0.14, Mats.get_mat(face), Vector3(0, 0.02, 0), 8)
	_part(head, Vector2(0.13, 0.135), Vector2(0.075, 0.08), -0.09, Mats.get_mat(face), Vector3(0, 0.16, 0), 8)
	for s in [-1.0, 1.0]:
		var arm := _joint(torso, Vector3(s * 0.31 * bulk, 0.46, 0))
		_part(arm, Vector2(0.085, 0.085) * bulk, Vector2(0.06, 0.06) * bulk, 0.3, c)
		var fore := _joint(arm, Vector3(0, -0.3, 0))
		_part(fore, Vector2(0.062, 0.062) * bulk, Vector2(0.048, 0.048) * bulk, 0.24, c)
		_part(fore, Vector2(0.06, 0.06) * bulk, Vector2(0.052, 0.052) * bulk, 0.14, g, Vector3(0, -0.16, 0))
		var leg := _joint(hips, Vector3(s * 0.1 * bulk, -0.05, 0))
		_part(leg, Vector2(0.1, 0.1) * bulk, Vector2(0.068, 0.068) * bulk, 0.44, c)
		var shin := _joint(leg, Vector3(0, -0.44, 0))
		_part(shin, Vector2(0.07, 0.07) * bulk, Vector2(0.05, 0.05) * bulk, 0.3, c)
		_part(shin, Vector2(0.065, 0.07) * bulk, Vector2(0.06, 0.085) * bulk, 0.18, g, Vector3(0, -0.28, -0.01))
		if s < 0:
			arm_l = arm; fore_l = fore; leg_l = leg; shin_l = shin
		else:
			arm_r = arm; fore_r = fore; leg_r = leg; shin_r = shin
	return self

## Lifts a figure out of dark backgrounds, as the hero of the age was lit.
func brighten(k: float) -> void:
	for m in _meshes:
		var mat := (m.material_override as ShaderMaterial).duplicate() as ShaderMaterial
		var t: Color = mat.get_shader_parameter("tint")
		mat.set_shader_parameter("tint", Color(t.r * k, t.g * k, t.b * k, t.a))
		m.material_override = mat

func triangle_count() -> int:
	var n := 0
	for m in _meshes:
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var idx = a[Mesh.ARRAY_INDEX]
			n += (idx.size() if idx != null and idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n

func wrist(right: bool) -> Vector3:
	var f := fore_r if right else fore_l
	return f.to_global(Vector3(0, -0.24, 0))

func play(a: String, spd := 1.0) -> void:
	if a != anim:
		anim = a
		anim_t = 0.0
	speed = spd

# Positive x rotation swings a limb forward (towards -Z).
func _process(delta: float) -> void:
	anim_t += delta * speed
	var t := anim_t
	var p := {"hy": 0.95, "hips": Vector3.ZERO, "torso": Vector3.ZERO, "head": Vector3.ZERO,
		"al": Vector3(0, 0, -0.12), "ar": Vector3(0, 0, 0.12), "fl": 0.15, "fr": 0.15,
		"ll": Vector3.ZERO, "lr": Vector3.ZERO, "sl": 0.0, "sr": 0.0}
	match anim:
		"idle":
			p.torso.x = sin(t * 2.0) * 0.03
		"run", "walk":
			var k := 1.0 if anim == "run" else 0.55
			var s := sin(t * 10.0)
			p.ll.x = s * 0.95 * k; p.lr.x = -s * 0.95 * k
			p.sl = -maxf(0.0, cos(t * 10.0)) * 1.4 * k - 0.1
			p.sr = -maxf(0.0, -cos(t * 10.0)) * 1.4 * k - 0.1
			p.al.x = -s * 0.8 * k; p.ar.x = s * 0.8 * k
			p.fl = 1.1 * k; p.fr = 1.1 * k
			p.torso.x = -0.22 * k; p.hy = 0.93 + absf(cos(t * 10.0)) * 0.05
		"jump":
			p.ll.x = 0.9; p.sl = -1.5; p.lr.x = 0.2; p.sr = -0.7
			p.al = Vector3(2.4, 0, -0.5); p.ar = Vector3(0.4, 0, 0.9)
		"fall":
			p.ll.x = 0.35; p.sl = -0.6; p.lr.x = -0.15; p.sr = -0.3
			p.al = Vector3(0.3, 0, -1.6 + sin(t * 9.0) * 0.1); p.ar = Vector3(0.3, 0, 1.6 - sin(t * 9.0) * 0.1)
		"swing", "swing_l":
			var up := Vector3(PI - 0.25, 0, 0)
			if anim == "swing":
				p.ar = up; p.al = Vector3(-0.5, 0, -0.5)
			else:
				p.al = up; p.ar = Vector3(-0.5, 0, 0.5)
			p.ll.x = 0.9; p.sl = -1.3; p.lr.x = 0.5; p.sr = -0.9; p.torso.x = 0.15
		"zip":
			p.al = Vector3(PI - 0.1, 0, -0.1); p.ar = Vector3(PI - 0.1, 0, 0.1)
			p.ll.x = -0.2; p.lr.x = 0.5; p.sr = -0.9
		"crawl":
			# Model is tipped so its belly faces the surface.
			var s := sin(t * 9.0)
			p.al = Vector3(2.5 + s * 0.45, 0, -0.45); p.ar = Vector3(2.5 - s * 0.45, 0, 0.45)
			p.fl = 0.5; p.fr = 0.5
			p.ll = Vector3(0.8 - s * 0.4, 0, -0.35); p.lr = Vector3(0.8 + s * 0.4, 0, 0.35)
			p.sl = -1.5 + s * 0.3; p.sr = -1.5 - s * 0.3
		"punch1", "punch2":
			var k := sin(clampf(t * 4.2, 0.0, 1.0) * PI)
			var lead := 1.0 if anim == "punch1" else -1.0
			var hit := Vector3(1.6 * k, 0, 0.0)
			if anim == "punch1":
				p.ar = hit; p.fr = 1.6 * (1.0 - k); p.al = Vector3(0.7, 0, -0.2); p.fl = 1.8
			else:
				p.al = hit; p.fl = 1.6 * (1.0 - k); p.ar = Vector3(0.7, 0, 0.2); p.fr = 1.8
			p.torso.y = lead * k * 0.55; p.ll.x = 0.35; p.lr.x = -0.35; p.sr = -0.3
		"kick", "heavy":
			var k := sin(clampf(t * 2.6, 0.0, 1.0) * PI)
			p.lr.x = 1.8 * k; p.sr = -0.2 * (1.0 - k); p.torso.x = 0.4 * k
			p.al = Vector3(0.3, 0, -1.0); p.ar = Vector3(-0.3, 0, 1.0); p.torso.y = -0.3 * k
		"airkick":
			p.lr.x = 1.5; p.ll.x = 0.6; p.sl = -1.8; p.torso.x = 0.5
			p.al = Vector3(-0.5, 0, -1.2); p.ar = Vector3(-0.5, 0, 1.2)
		"slam":
			p.al = Vector3(2.8, 0, -0.3); p.ar = Vector3(2.8, 0, 0.3)
			p.ll.x = 1.0; p.sl = -1.8; p.lr.x = 1.0; p.sr = -1.8
		"cast":
			p.ar = Vector3(1.55, 0, 0); p.al = Vector3(0.3, 0, -0.3); p.torso.y = 0.3
		"dodge":
			p.hy = 0.6; p.hips.x = -t * 17.0 if t < 0.37 else 0.0
			p.ll.x = 1.8; p.sl = -2.2; p.lr.x = 1.8; p.sr = -2.2; p.al.x = 1.2; p.ar.x = 1.2
		"crouch":
			p.hy = 0.62; p.ll.x = 1.2; p.sl = -1.7; p.lr.x = 0.3; p.sr = -1.3; p.torso.x = -0.5
		"aim":
			p.ar = Vector3(1.55, 0, 0); p.al = Vector3(1.3, 0.4, 0); p.fl = 0.5
		"windup":
			p.ar = Vector3(-0.9, 0, 0.6); p.fr = 1.4; p.torso.y = -0.6; p.al = Vector3(0.9, 0, -0.2)
		"hurt":
			p.torso.x = 0.45; p.al = Vector3(-0.4, 0, -0.8); p.ar = Vector3(-0.4, 0, 0.8); p.head.x = 0.3
		"down":
			p.hy = 0.18; p.hips.x = 1.5; p.al.z = -1.3; p.ar.z = 1.3
		"bound":
			p.al = Vector3(0.1, 0, 0.1); p.ar = Vector3(0.1, 0, -0.1)
			p.torso.y = sin(t * 12.0) * 0.2
		"cower":
			p.hy = 0.55; p.ll.x = 1.6; p.sl = -2.3; p.lr.x = 1.6; p.sr = -2.3
			p.al = Vector3(2.4, 0, 0.3); p.ar = Vector3(2.4, 0, -0.3); p.fl = 1.8; p.fr = 1.8
	var w := minf(1.0, delta * 22.0)
	hips.position.y = lerpf(hips.position.y, p.hy, w)
	hips.rotation = Vector3(p.hips.x, 0, 0) if anim == "dodge" else hips.rotation.lerp(p.hips, w)
	torso.rotation = torso.rotation.lerp(p.torso, w)
	head.rotation = head.rotation.lerp(p.head, w)
	arm_l.rotation = arm_l.rotation.lerp(p.al, w)
	arm_r.rotation = arm_r.rotation.lerp(p.ar, w)
	fore_l.rotation.x = lerpf(fore_l.rotation.x, p.fl, w)
	fore_r.rotation.x = lerpf(fore_r.rotation.x, p.fr, w)
	leg_l.rotation = leg_l.rotation.lerp(p.ll, w)
	leg_r.rotation = leg_r.rotation.lerp(p.lr, w)
	shin_l.rotation.x = lerpf(shin_l.rotation.x, p.sl, w)
	shin_r.rotation.x = lerpf(shin_r.rotation.x, p.sr, w)
