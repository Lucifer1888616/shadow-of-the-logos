class_name Humanoid
extends Node3D
## Jointed low-poly figure with procedural animation. Feet at the origin, facing -Z.
## Each outfit is one 256x256 atlas, assets/tex/body_<outfit>.png.

# Atlas regions in UV space.
const TORSO := Rect2(0, 0, 0.5, 0.5)
const ARM_UP := Rect2(0.5, 0, 0.25, 0.27)
const ARM_LOW := Rect2(0.5, 0.27, 0.25, 0.23)
const LEG_UP := Rect2(0.75, 0, 0.25, 0.27)
const LEG_LOW := Rect2(0.75, 0.27, 0.25, 0.23)
const HEAD := Rect2(0, 0.5, 1.0, 0.3125)
const PELVIS := Rect2(0, 0.8125, 0.5, 0.1875)
const BOOT := Rect2(0.5, 0.8125, 0.25, 0.1875)
const GLOVE := Rect2(0.75, 0.8125, 0.25, 0.09)
const SKIN := Rect2(0.755, 0.91, 0.05, 0.08)
const HAIR := Rect2(0.82, 0.91, 0.05, 0.08)
const ACCENT := Rect2(0.88, 0.91, 0.05, 0.08)
const DARK := Rect2(0.945, 0.91, 0.04, 0.08)

## What each outfit wears over the body.
const GEAR := {
	"suit": ["hair", "bracers", "sash"], "unmasked": ["hair", "bracers", "sash"],
	"suit_classic": ["hood", "bracers", "sash"], "suit_emerald": ["hair", "bracers", "pauldrons", "sash"],
	"suit_pleiadian": ["helm", "bracers", "pauldrons"], "suit_kemetic": ["nemes", "bracers", "collar", "sash"],
	"suit_obsidian": ["hood", "bracers", "pauldrons"],
	"thug": ["beanie", "tails"], "gunner": ["hair", "tails", "pistol"], "brute": ["pauldrons", "bracers"],
	"jackal": ["jackal", "pauldrons", "bracers", "pack", "cannon"], "civ": ["cap"],
	"minhapi": ["longhair", "collar", "skirt", "atef", "bracers"],
}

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
## -1..1: how far through a swing, or how hard a run is being turned.
var sway := 0.0
var bulk := 1.0
var outfit := "suit"
var mat: ShaderMaterial
var _meshes: Array[MeshInstance3D] = []
var _phase := 0.0

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j

func _add(parent: Node3D, mesh: Mesh, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshKit.inst(mesh, mat, pos, parent)
	_meshes.append(mi)
	return mi

func _tube(parent: Node3D, rings: Array, sides: int, region: Rect2, width := 1.0, pos := Vector3.ZERO, top := true, bottom := true) -> MeshInstance3D:
	return _add(parent, MeshKit.loft(rings, sides, region, width, top, bottom), pos)

func _block(parent: Node3D, corners: Array, region: Rect2) -> MeshInstance3D:
	return _add(parent, MeshKit.hexa(corners, region))

## A tapered box: `top` and `bot` are (half width, y, half depth, z centre).
func _taper(parent: Node3D, top: Vector4, bot: Vector4, region: Rect2, x := 0.0) -> MeshInstance3D:
	return _block(parent, [
		Vector3(x - top.x, top.y, top.w - top.z), Vector3(x + top.x, top.y, top.w - top.z),
		Vector3(x + top.x, top.y, top.w + top.z), Vector3(x - top.x, top.y, top.w + top.z),
		Vector3(x - bot.x, bot.y, bot.w - bot.z), Vector3(x + bot.x, bot.y, bot.w - bot.z),
		Vector3(x + bot.x, bot.y, bot.w + bot.z), Vector3(x - bot.x, bot.y, bot.w + bot.z)], region)

func build(which: String, width := 1.0) -> Humanoid:
	outfit = which
	bulk = width
	mat = Mats.get_mat("body_" + which)
	var gear: Array = GEAR.get(which, [])
	var b := width
	hips = _joint(self, Vector3(0, 0.95, 0))
	_tube(hips, [[0.1, 0.14, 0.098], [0.02, 0.168, 0.118], [-0.06, 0.155, 0.11], [-0.12, 0.07, 0.07]], 8, PELVIS, b, Vector3.ZERO, false, true)
	torso = _joint(hips, Vector3(0, 0.06, 0))
	# Neck, shoulders, chest, ribs, waist.
	_tube(torso, [[0.57, 0.062, 0.058], [0.53, 0.13, 0.078], [0.47, 0.235, 0.112], [0.37, 0.238, 0.15, -0.012],
		[0.27, 0.192, 0.128, -0.006], [0.14, 0.138, 0.1], [0.0, 0.147, 0.108]], 10, TORSO, b, Vector3.ZERO, false, false)
	head = _joint(torso, Vector3(0, 0.55, 0))
	_tube(head, [[0.08, 0.052, 0.055], [-0.02, 0.064, 0.064]], 6, SKIN, 1.0 + (b - 1.0) * 1.5, Vector3.ZERO, false, false)
	_tube(head, [[0.285, 0.03, 0.035], [0.265, 0.085, 0.095], [0.205, 0.112, 0.122], [0.14, 0.11, 0.118],
		[0.085, 0.096, 0.108, -0.006], [0.045, 0.058, 0.07, -0.028]], 10, HEAD)
	# Nose and ears give the head a profile.
	_block(head, [Vector3(-0.012, 0.16, -0.112), Vector3(0.012, 0.16, -0.112), Vector3(0.012, 0.16, -0.1), Vector3(-0.012, 0.16, -0.1),
		Vector3(-0.024, 0.11, -0.142), Vector3(0.024, 0.11, -0.142), Vector3(0.024, 0.105, -0.1), Vector3(-0.024, 0.105, -0.1)], SKIN)
	for s in [-1.0, 1.0]:
		_taper(head, Vector4(0.012, 0.17, 0.022, 0.012), Vector4(0.008, 0.11, 0.014, 0.012), SKIN, s * 0.114)
		_build_arm(s, gear)
		_build_leg(s, gear)
	_dress(gear)
	return self

func _build_arm(s: float, gear: Array) -> void:
	var b := bulk
	var arm := _joint(torso, Vector3(s * 0.262 * b, 0.45, 0))
	# The deltoid overlaps the chest so no seam shows when the arm lifts.
	_tube(arm, [[0.07, 0.035, 0.04], [0.035, 0.078, 0.082], [-0.05, 0.078, 0.078], [-0.13, 0.066, 0.068],
		[-0.21, 0.054, 0.056], [-0.3, 0.046, 0.048]], 6, ARM_UP, b, Vector3.ZERO, true, false)
	var fore := _joint(arm, Vector3(0, -0.29, 0))
	_tube(fore, [[0.025, 0.046, 0.048], [-0.06, 0.057, 0.06], [-0.16, 0.044, 0.046], [-0.24, 0.032, 0.028]], 6, ARM_LOW, b, Vector3.ZERO, true, false)
	# Hand: palm, curled fingers, thumb.
	var hb := 1.0 + (b - 1.0) * 0.8
	_taper(fore, Vector4(0.022 * hb, -0.235, 0.032 * hb, 0.0), Vector4(0.027 * hb, -0.31, 0.046 * hb, -0.004), GLOVE)
	_taper(fore, Vector4(0.026 * hb, -0.31, 0.044 * hb, -0.004), Vector4(0.02 * hb, -0.355, 0.03 * hb, -0.012), GLOVE, -s * 0.008)
	_taper(fore, Vector4(0.014, -0.245, 0.016, -0.036), Vector4(0.011, -0.3, 0.012, -0.062), GLOVE, -s * 0.016)
	if "bracers" in gear:
		_tube(fore, [[-0.09, 0.062, 0.065], [-0.12, 0.066, 0.069], [-0.22, 0.044, 0.042], [-0.235, 0.036, 0.034]], 6, ACCENT, b, Vector3.ZERO, false, false)
	if "pauldrons" in gear:
		_tube(arm, [[0.12, 0.03, 0.035], [0.09, 0.105, 0.11], [0.01, 0.125, 0.128], [-0.04, 0.095, 0.098]], 6, ACCENT, b, Vector3(s * 0.012, 0, 0), true, false)
	if "cannon" in gear and s > 0:
		_tube(fore, [[-0.04, 0.085, 0.085], [-0.2, 0.095, 0.095], [-0.36, 0.06, 0.06]], 8, ARM_LOW, b)
		_tube(fore, [[-0.34, 0.04, 0.04], [-0.46, 0.04, 0.04]], 8, ACCENT)
	if "pistol" in gear and s > 0:
		_taper(fore, Vector4(0.018, -0.31, 0.022, -0.035), Vector4(0.018, -0.46, 0.02, -0.035), DARK)
		_taper(fore, Vector4(0.015, -0.28, 0.014, -0.07), Vector4(0.015, -0.33, 0.014, -0.08), DARK)
	if s < 0:
		arm_l = arm; fore_l = fore
	else:
		arm_r = arm; fore_r = fore

func _build_leg(s: float, _gear: Array) -> void:
	var b := bulk
	var leg := _joint(hips, Vector3(s * 0.092 * b, -0.05, 0))
	_tube(leg, [[0.05, 0.06, 0.07], [-0.03, 0.095, 0.105], [-0.16, 0.088, 0.096], [-0.31, 0.068, 0.072], [-0.45, 0.054, 0.058]], 7, LEG_UP, b, Vector3.ZERO, false, false)
	var shin := _joint(leg, Vector3(0, -0.44, 0))
	_tube(shin, [[0.025, 0.055, 0.058], [-0.09, 0.066, 0.072, 0.012], [-0.2, 0.05, 0.055, 0.006], [-0.27, 0.044, 0.048]], 6, LEG_LOW, b, Vector3.ZERO, false, false)
	# Boot: a flared cuff, the ankle and a foot with a toe.
	_tube(shin, [[-0.235, 0.064, 0.07], [-0.27, 0.052, 0.056], [-0.39, 0.05, 0.058]], 6, BOOT, b, Vector3.ZERO, false, false)
	var fw := 0.056 * (1.0 + (b - 1.0) * 0.6)
	_taper(shin, Vector4(fw * 0.9, -0.37, 0.065, 0.005), Vector4(fw, -0.465, 0.085, -0.005), BOOT)
	_taper(shin, Vector4(fw * 0.8, -0.415, 0.045, -0.115), Vector4(fw * 0.95, -0.465, 0.06, -0.125), BOOT)
	if s < 0:
		leg_l = leg; shin_l = shin
	else:
		leg_r = leg; shin_r = shin

func _dress(gear: Array) -> void:
	var b := bulk
	for g in gear:
		match g:
			"hair":
				_tube(head, [[0.312, 0.03, 0.04], [0.29, 0.092, 0.108, 0.004], [0.232, 0.122, 0.134, 0.012], [0.2, 0.122, 0.11, 0.032]], 8, HAIR, 1.0, Vector3.ZERO, true, false)
				# A forelock.
				_taper(head, Vector4(0.07, 0.3, 0.035, -0.075), Vector4(0.085, 0.235, 0.012, -0.112), HAIR, 0.015)
			"longhair":
				_tube(head, [[0.31, 0.04, 0.05], [0.28, 0.115, 0.125, 0.012], [0.18, 0.138, 0.11, 0.045], [-0.06, 0.135, 0.075, 0.085], [-0.3, 0.1, 0.045, 0.115]], 8, HAIR)
			"hood":
				_tube(head, [[0.34, 0.02, 0.03, 0.02], [0.31, 0.1, 0.115, 0.012], [0.23, 0.14, 0.145, 0.026], [0.1, 0.13, 0.11, 0.055], [0.01, 0.15, 0.09, 0.05]], 8, DARK, 1.0, Vector3.ZERO, true, false)
				_taper(head, Vector4(0.09, 0.29, 0.03, -0.11), Vector4(0.12, 0.255, 0.02, -0.12), DARK)
				_tube(torso, [[0.55, 0.11, 0.09], [0.47, 0.2, 0.13, 0.04], [0.33, 0.06, 0.05, 0.13]], 8, DARK, b)
			"helm":
				_tube(head, [[0.34, 0.015, 0.02], [0.3, 0.1, 0.11], [0.22, 0.126, 0.138, 0.004], [0.17, 0.128, 0.11, 0.035]], 8, ACCENT)
				_taper(head, Vector4(0.008, 0.38, 0.02, 0.02), Vector4(0.012, 0.29, 0.11, 0.0), ACCENT)
			"nemes":
				_tube(head, [[0.33, 0.03, 0.04], [0.3, 0.11, 0.12], [0.22, 0.148, 0.13, 0.02], [0.08, 0.165, 0.08, 0.055]], 8, ACCENT, 1.0, Vector3.ZERO, true, false)
				for s in [-1.0, 1.0]:
					_taper(torso, Vector4(0.036, 0.64, 0.02, -0.055), Vector4(0.046, 0.42, 0.012, -0.135), ACCENT, s * 0.11)
			"beanie":
				_tube(head, [[0.325, 0.03, 0.04], [0.29, 0.102, 0.112], [0.23, 0.122, 0.132], [0.2, 0.124, 0.134]], 8, DARK, 1.0, Vector3.ZERO, true, false)
			"cap":
				_tube(head, [[0.318, 0.04, 0.05], [0.29, 0.105, 0.115], [0.235, 0.122, 0.132]], 8, ACCENT)
				_taper(head, Vector4(0.07, 0.25, 0.05, -0.155), Vector4(0.075, 0.235, 0.06, -0.155), ACCENT)
			"jackal":
				_tube(head, [[0.34, 0.03, 0.04], [0.3, 0.11, 0.12], [0.22, 0.135, 0.145], [0.16, 0.13, 0.12, 0.03]], 8, ACCENT)
				# Long ears and a snout.
				for s in [-1.0, 1.0]:
					_taper(head, Vector4(0.006, 0.56, 0.008, 0.02), Vector4(0.035, 0.3, 0.035, 0.0), ACCENT, s * 0.08)
				_taper(head, Vector4(0.045, 0.19, 0.06, -0.15), Vector4(0.035, 0.1, 0.075, -0.155), ACCENT)
			"collar":
				_tube(torso, [[0.565, 0.085, 0.08], [0.5, 0.2, 0.128, -0.012], [0.43, 0.248, 0.162, -0.018]], 8, ACCENT, b, Vector3.ZERO, false, false)
			"sash":
				_tube(hips, [[0.11, 0.152, 0.112], [0.045, 0.175, 0.128]], 8, ACCENT, b, Vector3.ZERO, false, false)
				_taper(hips, Vector4(0.05, 0.05, 0.012, -0.13), Vector4(0.035, -0.28, 0.008, -0.14), ACCENT)
			"tails":
				for s in [-1.0, 1.0]:
					_taper(hips, Vector4(0.085, 0.05, 0.016, 0.105), Vector4(0.1, -0.36, 0.012, 0.145), DARK, s * 0.09 * b)
				_tube(torso, [[0.55, 0.09, 0.085], [0.5, 0.15, 0.11]], 8, DARK, b, Vector3.ZERO, false, false)
			"pack":
				_taper(torso, Vector4(0.14 * b, 0.48, 0.07, 0.19), Vector4(0.11 * b, 0.16, 0.06, 0.17), ACCENT)
				for s in [-1.0, 1.0]:
					_tube(torso, [[0.62, 0.035, 0.035], [0.36, 0.055, 0.055]], 6, DARK, 1.0, Vector3(s * 0.1, 0, 0.27))
			"skirt":
				_tube(hips, [[0.09, 0.155, 0.115], [-0.1, 0.185, 0.15], [-0.45, 0.19, 0.15], [-0.84, 0.23, 0.18]], 9, PELVIS, b, Vector3.ZERO, false, false)
				_taper(hips, Vector4(0.05, 0.08, 0.008, -0.125), Vector4(0.085, -0.7, 0.008, -0.185), ACCENT)
			"atef":
				# The Atef: a tall white crown between two plumes, on a golden circlet.
				_tube(head, [[0.3, 0.115, 0.125], [0.255, 0.125, 0.135]], 10, ACCENT, 1.0, Vector3.ZERO, false, false)
				_tube(head, [[0.68, 0.03, 0.03], [0.64, 0.048, 0.048], [0.56, 0.042, 0.042], [0.42, 0.085, 0.085], [0.3, 0.095, 0.1]], 8, PELVIS)
				for s in [-1.0, 1.0]:
					_taper(head, Vector4(0.02, 0.66, 0.012, 0.01), Vector4(0.032, 0.3, 0.016, 0.01), ACCENT, s * 0.105)

## Lifts a figure out of dark backgrounds, as the hero of the age was lit.
func brighten(k: float) -> void:
	mat = mat.duplicate() as ShaderMaterial
	mat.set_shader_parameter("tint", Color(k, k, k, 1.0))
	for m in _meshes:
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
	return f.to_global(Vector3(0, -0.27, 0))

## `from` starts the clip part-way, in seconds.
func play(a: String, spd := 1.0, from := 0.0) -> void:
	if a != anim:
		anim = a
		anim_t = from
	speed = spd

# Positive x rotation swings a limb forward (towards -Z).
func _process(delta: float) -> void:
	anim_t += delta * speed
	var t := anim_t
	var p := {"hy": 0.95, "hips": Vector3.ZERO, "torso": Vector3.ZERO, "head": Vector3.ZERO,
		"al": Vector3(0.04, 0, -0.17), "ar": Vector3(0.04, 0, 0.17), "fl": 0.22, "fr": 0.22,
		"ll": Vector3(0, 0, -0.035), "lr": Vector3(0, 0, 0.035), "sl": -0.03, "sr": -0.03}
	var rate := 20.0
	match anim:
		"idle":
			var br := sin(t * 1.9)
			p.torso = Vector3(br * 0.022, sin(t * 0.47) * 0.05, 0)
			p.head = Vector3(-br * 0.018, sin(t * 0.31) * 0.14, 0)
			p.al.z = -0.19 - br * 0.02; p.ar.z = 0.19 + br * 0.02
			p.hips.z = sin(t * 0.47) * 0.018
			p.hy = 0.95 + br * 0.004
			rate = 9.0
		"ready":
			# Guard up, weight low, bouncing.
			var bn := sin(t * 6.0)
			p.hy = 0.9 + bn * 0.012
			p.ll = Vector3(0.45, 0, -0.16); p.sl = -0.55; p.lr = Vector3(-0.2, 0, 0.16); p.sr = -0.4
			p.torso = Vector3(-0.18, 0.35, 0); p.head.y = -0.3
			p.al = Vector3(0.75, 0, -0.28); p.fl = 1.75; p.ar = Vector3(0.45, 0, 0.3); p.fr = 1.9
		"run", "walk":
			var run := anim == "run"
			var f := t * (10.5 if run else 7.5)
			var s := sin(f)
			var c := cos(f)
			var k := 1.0 if run else 0.5
			# The knee folds as the leg comes through and straightens to strike.
			p.ll.x = s * 0.9 * k + 0.12 * k
			p.lr.x = -s * 0.9 * k + 0.12 * k
			p.sl = -maxf(0.0, c) * 1.9 * k - maxf(0.0, -s) * 0.35 - 0.1
			p.sr = -maxf(0.0, -c) * 1.9 * k - maxf(0.0, s) * 0.35 - 0.1
			p.al = Vector3(-s * 1.0 * k, 0, -0.16); p.ar = Vector3(s * 1.0 * k, 0, 0.16)
			p.fl = 1.5 * k + 0.2 - s * 0.35 * k; p.fr = 1.5 * k + 0.2 + s * 0.35 * k
			p.torso = Vector3(-0.28 * k, -s * 0.2 * k, sway * 0.22)
			p.hips = Vector3(0, s * 0.16 * k, sway * 0.12)
			p.head = Vector3(0.18 * k, s * 0.08 * k, 0)
			p.hy = 0.91 + absf(c) * 0.075 * k
		"jump":
			p.ll.x = 1.05; p.sl = -1.7; p.lr.x = -0.1; p.sr = -0.35
			p.al = Vector3(2.5, 0, -0.45); p.ar = Vector3(-0.35, 0, 0.75); p.fr = 0.7
			p.torso.x = 0.08
		"rise":
			p.ll.x = 0.55; p.sl = -1.0; p.lr.x = 0.25; p.sr = -0.7
			p.al = Vector3(1.0, 0, -1.0); p.ar = Vector3(1.0, 0, 1.0); p.fl = 0.6; p.fr = 0.6
		"fall":
			var fl := sin(t * 7.0)
			p.ll = Vector3(0.45 + fl * 0.08, 0, -0.12); p.sl = -0.75
			p.lr = Vector3(-0.1 - fl * 0.08, 0, 0.12); p.sr = -0.45
			p.al = Vector3(0.5, 0, -1.55 + fl * 0.12); p.ar = Vector3(0.5, 0, 1.55 - fl * 0.12)
			p.fl = 0.5; p.fr = 0.5; p.torso.x = -0.12
			rate = 12.0
		"dive":
			p.torso.x = -0.45; p.al = Vector3(-0.5, 0, -0.45); p.ar = Vector3(-0.5, 0, 0.45)
			p.ll.x = 0.1; p.lr.x = -0.25; p.sl = -0.2; p.sr = -0.5; p.head.x = 0.45
		"land":
			var k := clampf(1.0 - t * 4.0, 0.0, 1.0)
			p.hy = 0.95 - 0.36 * k
			p.ll = Vector3(1.25 * k, 0, -0.14); p.lr = Vector3(1.0 * k, 0, 0.14)
			p.sl = -2.0 * k - 0.05; p.sr = -1.7 * k - 0.05
			p.torso.x = -0.55 * k; p.al = Vector3(0.6 * k, 0, -0.7); p.ar = Vector3(0.6 * k, 0, 0.7)
			rate = 30.0
		"roll", "flip", "dodge":
			var dur: float = {"roll": 0.42, "flip": 0.55, "dodge": 0.36}[anim]
			var k := clampf(t / dur, 0.0, 1.0)
			p.hips.x = -TAU * smoothstep(0.0, 1.0, k)
			p.hy = 0.95 - sin(k * PI) * (0.55 if anim != "flip" else 0.0)
			p.ll.x = 2.0; p.lr.x = 2.0; p.sl = -2.35; p.sr = -2.35
			p.al = Vector3(1.3, 0, -0.3); p.ar = Vector3(1.3, 0, 0.3); p.fl = 1.5; p.fr = 1.5
			p.torso.x = -0.55; p.head.x = -0.3
			rate = 28.0
		"mantle":
			var k := clampf(t / 0.3, 0.0, 1.0)
			var push := smoothstep(0.35, 1.0, k)
			p.al = Vector3(lerpf(2.9, 0.2, push), 0, -0.3); p.ar = Vector3(lerpf(2.9, 0.2, push), 0, 0.3)
			p.fl = sin(k * PI) * 1.2; p.fr = sin(k * PI) * 1.2
			p.ll.x = sin(k * PI) * 1.7; p.sl = -sin(k * PI) * 2.0
			p.lr.x = 0.2; p.sr = -0.6 * sin(k * PI)
			p.torso.x = -0.5 * sin(k * PI)
			rate = 30.0
		"swing", "swing_l":
			# sway is -1 falling into the arc, +1 rising out of it.
			var hand := 1.0 if anim == "swing" else -1.0
			var up := Vector3(PI - 0.2, 0, -hand * 0.1)
			var free := Vector3(-0.4 - sway * 0.5, 0, -hand * (0.75 + 0.2 * sway))
			p.ar = up if hand > 0 else free
			p.al = up if hand < 0 else free
			p.fr = 0.15 if hand > 0 else 0.55
			p.fl = 0.15 if hand < 0 else 0.55
			var fwd := clampf(sway, -1.0, 1.0)
			p.ll.x = 0.45 + fwd * 0.75; p.lr.x = 0.15 + fwd * 0.55
			p.sl = -1.1 + fwd * 0.75; p.sr = -0.7 + fwd * 0.45
			p.torso = Vector3(0.1 + fwd * 0.22, hand * 0.18, 0)
			p.head.x = -0.1 - fwd * 0.15
			rate = 11.0
		"zip":
			p.al = Vector3(PI - 0.15, 0, 0.12); p.ar = Vector3(PI - 0.15, 0, -0.12)
			p.ll.x = -0.25; p.lr.x = 0.55; p.sr = -1.2; p.sl = -0.15; p.head.x = 0.3
		"crawl":
			# The figure is tipped so its belly faces the surface.
			var s := sin(t * 9.0)
			var c := cos(t * 9.0)
			p.al = Vector3(2.35 + s * 0.5, 0, -0.6); p.ar = Vector3(2.35 - s * 0.5, 0, 0.6)
			p.fl = 0.75 - maxf(0.0, c) * 0.5; p.fr = 0.75 - maxf(0.0, -c) * 0.5
			p.ll = Vector3(0.85 - s * 0.45, 0, -0.55); p.lr = Vector3(0.85 + s * 0.45, 0, 0.55)
			p.sl = -1.55 + s * 0.35; p.sr = -1.55 - s * 0.35
			p.torso = Vector3(0.12, s * 0.1, s * 0.07); p.head.x = 0.55
		"punch1", "punch2":
			# Wind back, snap out, recover.
			var k := clampf(t / 0.24, 0.0, 1.0)
			var out := sin(clampf((k - 0.15) / 0.75, 0.0, 1.0) * PI)
			var lead := 1.0 if anim == "punch1" else -1.0
			var hit := Vector3(1.62 * out + 0.2, 0, lead * 0.05)
			var guard := Vector3(0.6, 0, -lead * 0.3)
			p.ar = hit if lead > 0 else guard
			p.al = hit if lead < 0 else guard
			p.fr = 1.9 * (1.0 - out) if lead > 0 else 1.9
			p.fl = 1.9 * (1.0 - out) if lead < 0 else 1.9
			p.torso = Vector3(-0.2 * out, lead * (out * 0.75 - 0.15), 0)
			p.hips.y = lead * out * 0.3
			p.ll.x = 0.5 if lead > 0 else -0.35; p.lr.x = -0.35 if lead > 0 else 0.5
			p.sl = -0.45; p.sr = -0.45; p.hy = 0.91
			rate = 34.0
		"kick":
			var k := sin(clampf(t / 0.34, 0.0, 1.0) * PI)
			p.hips.y = 0.9 * k
			p.lr = Vector3(1.55 * k, 0, 0.5 * k); p.sr = -1.1 * (1.0 - k) * k * 3.0
			p.ll.x = -0.1; p.sl = -0.2
			p.torso = Vector3(0.45 * k, -0.6 * k, -0.2 * k)
			p.al = Vector3(0.5, 0, -1.2); p.ar = Vector3(-0.6, 0, 0.9)
			rate = 30.0
		"heavy":
			# A long wind-up and a rising boot.
			var w := clampf(t / 0.2, 0.0, 1.0)
			var k := sin(clampf((t - 0.14) / 0.3, 0.0, 1.0) * PI)
			p.lr.x = lerpf(-0.7 * w, 2.15, k); p.sr = -1.4 * w * (1.0 - k)
			p.ll.x = -0.15 * k; p.sl = -0.25
			p.torso = Vector3(lerpf(-0.2 * w, 0.55, k), 0.4 * w - 0.8 * k, 0)
			p.al = Vector3(0.9 * w - 1.2 * k, 0, -1.1); p.ar = Vector3(0.3, 0, 1.2)
			p.hy = 0.95 - 0.07 * w * (1.0 - k) + 0.05 * k
			rate = 28.0
		"airkick":
			p.lr.x = 1.55; p.sr = -0.05; p.ll.x = 0.9; p.sl = -2.1; p.torso = Vector3(0.55, -0.35, 0)
			p.al = Vector3(-0.6, 0, -1.3); p.ar = Vector3(0.7, 0, 1.0); p.head.x = -0.4
			rate = 30.0
		"slam":
			var k := clampf(t / 0.18, 0.0, 1.0)
			p.al = Vector3(lerpf(3.0, 0.6, k * k), 0, -0.25); p.ar = Vector3(lerpf(3.0, 0.6, k * k), 0, 0.25)
			p.ll.x = 1.3; p.sl = -2.0; p.lr.x = 0.9; p.sr = -1.9; p.torso.x = lerpf(0.4, -0.6, k)
		"cast":
			var k := sin(clampf(t / 0.22, 0.0, 1.0) * PI)
			p.ar = Vector3(1.4 + k * 0.25, 0, 0); p.fr = 0.05; p.al = Vector3(0.3, 0, -0.45); p.fl = 0.9
			p.torso = Vector3(0, 0.45, 0); p.head.y = -0.35; p.ll.x = 0.3; p.lr.x = -0.25
			rate = 30.0
		"crouch":
			p.hy = 0.62; p.ll = Vector3(1.35, 0, -0.2); p.sl = -1.9; p.lr = Vector3(0.35, 0, 0.2); p.sr = -1.45
			p.torso.x = -0.55; p.head.x = 0.4; p.al = Vector3(0.9, 0, -0.35); p.ar = Vector3(-0.3, 0, 0.5)
		"aim":
			p.ar = Vector3(1.55, 0, -0.08); p.fr = 0.02; p.al = Vector3(1.35, 0.5, 0); p.fl = 0.6
			p.torso.y = 0.15; p.ll.x = 0.3; p.lr.x = -0.3; p.sl = -0.25; p.sr = -0.25
		"windup":
			p.ar = Vector3(-1.1, 0, 0.55); p.fr = 1.7; p.torso = Vector3(0.05, -0.75, 0); p.head.y = 0.6
			p.al = Vector3(1.0, 0, -0.25); p.fl = 0.8; p.ll.x = 0.5; p.sl = -0.5; p.lr.x = -0.35; p.hy = 0.9
		"hurt":
			var k := clampf(1.0 - t * 3.0, 0.0, 1.0)
			p.torso = Vector3(0.6 * k, 0.3 * k, 0); p.head.x = 0.45 * k
			p.al = Vector3(-0.5, 0, -0.9); p.ar = Vector3(-0.3, 0, 1.0); p.fl = 0.8
			p.ll.x = 0.35; p.sl = -0.5; p.lr.x = -0.3; p.hy = 0.91
			rate = 30.0
		"down":
			p.hy = 0.17; p.hips.x = 1.52; p.al = Vector3(0.2, 0, -1.4); p.ar = Vector3(-0.1, 0, 1.2)
			p.ll = Vector3(0.1, 0, -0.2); p.lr = Vector3(0.35, 0, 0.15); p.sr = -0.7; p.head.y = 0.5
			rate = 14.0
		"bound":
			var w := sin(t * 11.0)
			p.al = Vector3(0.05, 0, 0.12); p.ar = Vector3(0.05, 0, -0.12); p.fl = 0.35; p.fr = 0.35
			p.torso = Vector3(sin(t * 7.0) * 0.14, w * 0.25, 0); p.head.x = -0.2
			p.ll.z = 0.02; p.lr.z = -0.02
		"cower":
			var sh := sin(t * 24.0) * 0.03
			p.hy = 0.55; p.ll.x = 1.65; p.sl = -2.35; p.lr.x = 1.65; p.sr = -2.35
			p.al = Vector3(2.5 + sh, 0, 0.35); p.ar = Vector3(2.5 - sh, 0, -0.35); p.fl = 1.9; p.fr = 1.9
			p.torso.x = -0.4; p.head.x = -0.3
		"hover":
			var br := sin(t * 1.4)
			p.hy = 0.95 + br * 0.04; p.al = Vector3(0.3, 0, -0.5); p.ar = Vector3(0.3, 0, 0.5)
			p.fl = 0.5; p.fr = 0.5; p.head.x = -0.08
	var w := minf(1.0, delta * rate)
	hips.position.y = lerpf(hips.position.y, p.hy, w)
	if anim in ["roll", "flip", "dodge"]:
		hips.rotation = p.hips
	else:
		# Finish any somersault the short way round.
		hips.rotation.x = lerp_angle(hips.rotation.x, p.hips.x, w)
		hips.rotation.y = lerpf(hips.rotation.y, p.hips.y, w)
		hips.rotation.z = lerpf(hips.rotation.z, p.hips.z, w)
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
