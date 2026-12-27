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
	"suit": ["halfmask", "hemp", "bracers", "sash"], "unmasked": ["hemp", "bracers", "sash"],
	"suit_classic": ["halfmask", "hemp", "bracers", "sash"], "suit_emerald": ["halfmask", "hemp", "bracers", "pauldrons", "sash"],
	"suit_pleiadian": ["halfmask", "hemp", "bracers", "pauldrons"], "suit_kemetic": ["halfmask", "hemp", "bracers", "collar", "sash"],
	"suit_obsidian": ["halfmask", "hemp", "bracers", "pauldrons"],
	"civ_coat": ["tails", "hair"], "civ_red": ["longhair"],
	"sentinel": ["visor", "shield", "bracers"], "aion": ["visor", "pauldrons", "bracers", "pack", "cannon"],
	"mantid": ["mandibles", "bracers"], "image": ["mandibles", "pauldrons", "cloak"], "mantis": ["mandibles", "pauldrons", "cloak"],
	"hollow": ["halfmask", "hemp", "bracers", "sash"],
	"amphi": ["snout", "tail", "bracers"], "serpent": ["snout", "tail", "pauldrons"],
	"burner": ["beanie", "pack", "bracers"], "broker": ["tails", "hair", "pistol", "pauldrons"],
	"thug": ["beanie", "tails"], "gunner": ["hair", "tails", "pistol"], "brute": ["pauldrons", "bracers"],
	"jackal": ["jackal", "pauldrons", "bracers", "pack", "cannon"], "civ": ["cap"],
	"minhapi": ["garland", "longhair", "collar", "skirt", "atef", "bracers"],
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
var skeleton: Skeleton3D
var skin_mesh: MeshInstance3D
## Seconds the pose stays frozen, for the bite of an impact.
var freeze_t := 0.0
var flash_t := 0.0
var _parts: Array = []  # [joint, mesh, offset, soft]
var _joints: Array[Node3D] = []
## Every sole point, in shin space: heel and toe.
const SOLES := [Vector3(0, -0.465, 0.07), Vector3(0, -0.465, -0.18)]
## Poses in which the feet must rest on the floor.
const GROUNDED := ["idle", "ready", "walk", "run", "sprint", "land", "punch1", "punch2", "uppercut", "cast",
	"crouch", "aim", "windup", "hurt", "cower", "heavy", "kick", "bound"]

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	_joints.append(j)
	return j

## `soft` parts bend with their neighbouring joints; the rest stay rigid.
func _add(parent: Node3D, mesh: Mesh, pos := Vector3.ZERO, soft := false) -> void:
	_parts.append([parent, mesh, pos, soft])

func _tube(parent: Node3D, rings: Array, sides: int, region: Rect2, width := 1.0, pos := Vector3.ZERO, top := true, bottom := true, soft := false) -> void:
	_add(parent, MeshKit.loft(rings, sides, region, width, top, bottom), pos, soft)

func _block(parent: Node3D, corners: Array, region: Rect2) -> void:
	_add(parent, MeshKit.hexa(corners, region))

## A tapered box: `top` and `bot` are (half width, y, half depth, z centre).
func _taper(parent: Node3D, top: Vector4, bot: Vector4, region: Rect2, x := 0.0) -> void:
	_block(parent, [
		Vector3(x - top.x, top.y, top.w - top.z), Vector3(x + top.x, top.y, top.w - top.z),
		Vector3(x + top.x, top.y, top.w + top.z), Vector3(x - top.x, top.y, top.w + top.z),
		Vector3(x - bot.x, bot.y, bot.w - bot.z), Vector3(x + bot.x, bot.y, bot.w - bot.z),
		Vector3(x + bot.x, bot.y, bot.w + bot.z), Vector3(x - bot.x, bot.y, bot.w + bot.z)], region)

func build(which: String, width := 1.0) -> Humanoid:
	_construct(which, width)
	_bake()
	return self

func _construct(which: String, width: float) -> void:
	outfit = which
	bulk = width
	# An image of Mantis Prime wears its master's skin.
	mat = Mats.get_mat("body_" + ("mantis" if which == "image" else which))
	var gear: Array = GEAR.get(which, [])
	var b := width
	hips = _joint(self, Vector3(0, 0.95, 0))
	_tube(hips, [[0.1, 0.14, 0.098], [0.02, 0.168, 0.118], [-0.06, 0.155, 0.11], [-0.12, 0.07, 0.07]], 8, PELVIS, b, Vector3.ZERO, false, true, true)
	torso = _joint(hips, Vector3(0, 0.06, 0))
	# Neck, shoulders, chest, ribs, waist.
	_tube(torso, [[0.57, 0.062, 0.058], [0.53, 0.13, 0.078], [0.47, 0.235, 0.112], [0.37, 0.238, 0.15, -0.012],
		[0.27, 0.192, 0.128, -0.006], [0.14, 0.138, 0.1], [0.0, 0.147, 0.108]], 10, TORSO, b, Vector3.ZERO, false, false, true)
	head = _joint(torso, Vector3(0, 0.55, 0))
	_tube(head, [[0.08, 0.052, 0.055], [-0.02, 0.064, 0.064]], 6, SKIN, 1.0 + (b - 1.0) * 1.5, Vector3.ZERO, false, false)
	_tube(head, [[0.285, 0.03, 0.035], [0.265, 0.085, 0.095], [0.205, 0.112, 0.122], [0.14, 0.11, 0.118],
		[0.085, 0.096, 0.108, -0.006], [0.045, 0.058, 0.07, -0.028]], 10, HEAD)
	# Nose and ears give the head a profile.
	_block(head, [Vector3(-0.012, 0.16, -0.112), Vector3(0.012, 0.16, -0.112), Vector3(0.012, 0.16, -0.1), Vector3(-0.012, 0.16, -0.1),
		Vector3(-0.024, 0.11, -0.142), Vector3(0.024, 0.11, -0.142), Vector3(0.024, 0.105, -0.1), Vector3(-0.024, 0.105, -0.1)],
		HAIR if "halfmask" in gear else SKIN)
	for s in [-1.0, 1.0]:
		_taper(head, Vector4(0.012, 0.17, 0.022, 0.012), Vector4(0.008, 0.11, 0.014, 0.012), SKIN, s * 0.114)
		_build_arm(s, gear)
		_build_leg(s, gear)
	_dress(gear)

## The share of a neighbouring joint in a vertex near a bend: a half at the
## joint itself, fading out over `reach` metres.
func _blend(joint: Node3D, v: Vector3) -> Array:
	var reach := 0.09
	var parent := joint.get_parent() as Node3D
	# Near this joint's own pivot, share with the parent.
	if joint in [fore_l, fore_r, shin_l, shin_r, torso]:
		var k := 0.5 * clampf(1.0 - absf(v.y) / reach, 0.0, 1.0)
		if k > 0.0:
			return [parent, k]
	# Near a child's pivot, share with the child.
	for child in [fore_l, fore_r, shin_l, shin_r, torso]:
		if child.get_parent() == joint:
			var k := 0.5 * clampf(1.0 - absf(v.y - child.position.y) / reach, 0.0, 1.0)
			if k > 0.0:
				return [child, k]
	return []

## Welds every part into one skinned mesh, so bends are smooth and a figure
## costs a single draw.
func _bake() -> void:
	skeleton = Skeleton3D.new()
	add_child(skeleton)
	var rest := {}
	for i in _joints.size():
		var j := _joints[i]
		var up := j.get_parent() as Node3D
		skeleton.add_bone("b%d" % i)
		if up != self:
			skeleton.set_bone_parent(i, _joints.find(up))
		skeleton.set_bone_rest(i, j.transform)
		skeleton.set_bone_pose(i, j.transform)
		rest[j] = (rest[up] if up != self else Transform3D.IDENTITY) * j.transform
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for part in _parts:
		var joint: Node3D = part[0]
		var a: Array = (part[1] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = PackedInt32Array(range(v.size()))
		if a[Mesh.ARRAY_INDEX] != null and (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
			order = a[Mesh.ARRAY_INDEX]
		var xf: Transform3D = rest[joint]
		for i in order:
			var local: Vector3 = v[i] + part[2]
			verts.append(xf * local)
			normals.append(xf.basis * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i])
			uvs.append((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[i])
			colors.append(Color.WHITE)
			var other := _blend(joint, local) if part[3] else []
			var share: float = other[1] if other else 0.0
			bones.append_array([_joints.find(joint), _joints.find(other[0]) if other else 0, 0, 0])
			weights.append_array([1.0 - share, share, 0.0, 0.0])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	skin_mesh = MeshKit.inst(mesh, mat, Vector3.ZERO, skeleton)
	skin_mesh.skin = skeleton.create_skin_from_rest_transforms()
	skin_mesh.skeleton = NodePath("..")
	skin_mesh.custom_aabb = AABB(Vector3(-2, -1.5, -2), Vector3(4, 4.5, 4))
	_parts.clear()

func _build_arm(s: float, gear: Array) -> void:
	var b := bulk
	var arm := _joint(torso, Vector3(s * 0.262 * b, 0.45, 0))
	# The deltoid overlaps the chest so no seam shows when the arm lifts.
	_tube(arm, [[0.07, 0.035, 0.04], [0.035, 0.08, 0.086], [-0.05, 0.08, 0.084], [-0.13, 0.068, 0.074],
		[-0.22, 0.058, 0.063], [-0.29, 0.052, 0.056]], 6, ARM_UP, b, Vector3.ZERO, true, false, true)
	var fore := _joint(arm, Vector3(0, -0.29, 0))
	_tube(fore, [[0.0, 0.052, 0.056], [-0.07, 0.06, 0.065], [-0.16, 0.046, 0.05], [-0.24, 0.033, 0.03]], 6, ARM_LOW, b, Vector3.ZERO, false, false, true)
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
	_tube(leg, [[0.05, 0.062, 0.074], [-0.03, 0.096, 0.112], [-0.18, 0.088, 0.104], [-0.34, 0.069, 0.08], [-0.44, 0.063, 0.072]], 7, LEG_UP, b, Vector3.ZERO, false, false, true)
	var shin := _joint(leg, Vector3(0, -0.44, 0))
	_tube(shin, [[0.0, 0.063, 0.072], [-0.1, 0.07, 0.082, 0.012], [-0.2, 0.052, 0.06, 0.006], [-0.27, 0.045, 0.05]], 6, LEG_LOW, b, Vector3.ZERO, false, false, true)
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
			"hemp":
				# Coils of hemp rope at the hip, and a leaf on each shoulder.
				for k in 3:
					var y := -0.02 - k * 0.028
					_tube(hips, [[y + 0.014, 0.062, 0.03], [y - 0.01, 0.07, 0.035]], 6, DARK if k == 1 else ACCENT, 1.0, Vector3(0.16 * b, -0.07, -0.05), false, false)
				for s in [-1.0, 1.0]:
					var lf := Basis(Vector3.RIGHT, 0.15) * Basis(Vector3.BACK, -s * 1.15)
					_add(torso, _turned(Props.leaf_mesh(0.17, ACCENT), lf), Vector3(s * 0.17 * b, 0.485, -0.115))
			"garland":
				# A wreath of her leaf on the breast and in the crown.
				for k in 5:
					var a := (k - 2) * 0.46
					_add(torso, _turned(Props.leaf_mesh(0.1, PELVIS if k % 2 else ACCENT), Basis(Vector3.BACK, PI + a * 0.6)), Vector3(sin(a) * 0.2, 0.47 - cos(a) * 0.09, -0.175))
				for s in [-1.0, 1.0]:
					_add(head, _turned(Props.leaf_mesh(0.14, ACCENT), Basis(Vector3.BACK, -s * 0.8)), Vector3(s * 0.11, 0.3, -0.12))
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
			"snout":
				# A long reptile muzzle and a ridge of spines.
				_taper(head, Vector4(0.06, 0.15, 0.05, -0.135), Vector4(0.045, 0.085, 0.085, -0.14), SKIN)
				for k in 3:
					_taper(head, Vector4(0.004, 0.37 - k * 0.04, 0.008, 0.02 + k * 0.055), Vector4(0.012, 0.27 - k * 0.04, 0.028, k * 0.045), HAIR)
			"tail":
				var at := Vector3(0, -0.02, 0.1)
				for k in 4:
					var next := at + Vector3(0, -0.17 + k * 0.025, 0.2)
					var a := 0.075 - k * 0.016
					var c := 0.06 - k * 0.015
					_block(hips, [at + Vector3(-a, a, 0), at + Vector3(a, a, 0), next + Vector3(c, c, 0), next + Vector3(-c, c, 0),
						at + Vector3(-a, -a, 0), at + Vector3(a, -a, 0), next + Vector3(c, -c, 0), next + Vector3(-c, -c, 0)], SKIN)
					at = next
			"visor":
				# A flat machine face with one red bar.
				_taper(head, Vector4(0.12, 0.3, 0.12, 0.0), Vector4(0.1, 0.07, 0.11, -0.02), ACCENT)
				_taper(head, Vector4(0.1, 0.19, 0.008, -0.128), Vector4(0.095, 0.15, 0.008, -0.128), DARK)
			"shield":
				# The plate it carries in front of it.
				_taper(torso, Vector4(0.24 * b, 0.52, 0.02, -0.26), Vector4(0.18 * b, -0.18, 0.02, -0.26), ACCENT)
				_taper(torso, Vector4(0.03, 0.44, 0.012, -0.29), Vector4(0.03, -0.1, 0.012, -0.29), DARK)
			"mandibles":
				# A wedge of a head, great eyes, feelers and jaws.
				_taper(head, Vector4(0.16, 0.27, 0.07, -0.02), Vector4(0.05, 0.1, 0.06, -0.1), SKIN)
				for s in [-1.0, 1.0]:
					_taper(head, Vector4(0.035, 0.265, 0.02, -0.1), Vector4(0.02, 0.19, 0.02, -0.125), ACCENT, s * 0.125)
					_taper(head, Vector4(0.005, 0.54, 0.005, -0.05), Vector4(0.012, 0.3, 0.012, -0.02), HAIR, s * 0.06)
					_taper(head, Vector4(0.022, 0.11, 0.018, -0.13), Vector4(0.006, 0.03, 0.006, -0.16), HAIR, s * 0.035)
			"cloak":
				for s in [-1.0, 1.0]:
					_taper(torso, Vector4(0.09 * b, 0.5, 0.012, 0.14), Vector4(0.17 * b, -0.55, 0.008, 0.25), DARK, s * 0.11 * b)
			"skirt":
				_tube(hips, [[0.09, 0.155, 0.115], [-0.1, 0.185, 0.15], [-0.45, 0.19, 0.15], [-0.84, 0.23, 0.18]], 9, PELVIS, b, Vector3.ZERO, false, false)
				_taper(hips, Vector4(0.05, 0.08, 0.008, -0.125), Vector4(0.085, -0.7, 0.008, -0.185), ACCENT)
			"atef":
				# The Atef: a tall white crown between two plumes, on a golden circlet.
				_tube(head, [[0.3, 0.115, 0.125], [0.255, 0.125, 0.135]], 10, ACCENT, 1.0, Vector3.ZERO, false, false)
				_tube(head, [[0.68, 0.03, 0.03], [0.64, 0.048, 0.048], [0.56, 0.042, 0.042], [0.42, 0.085, 0.085], [0.3, 0.095, 0.1]], 8, PELVIS)
				for s in [-1.0, 1.0]:
					_taper(head, Vector4(0.02, 0.66, 0.012, 0.01), Vector4(0.032, 0.3, 0.016, 0.01), ACCENT, s * 0.105)

## A copy of a mesh with a rotation baked in.
func _turned(mesh: ArrayMesh, basis: Basis) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(mesh, 0, Transform3D(basis, Vector3.ZERO))
	return st.commit()

## Lifts a figure out of dark backgrounds, as the hero of the age was lit.
func brighten(k: float) -> void:
	mat = mat.duplicate() as ShaderMaterial
	mat.set_shader_parameter("tint", Color(k, k, k, 1.0))
	skin_mesh.material_override = mat

## A white blink when struck.
func flash() -> void:
	flash_t = 0.09
	skin_mesh.material_override = Mats.color(Color(1.0, 0.92, 0.75), 1.0)

func triangle_count() -> int:
	return (skin_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3

## Height of the lowest sole above the figure's origin.
func lowest_sole() -> float:
	var low := 9.0
	for shin in [shin_l, shin_r]:
		var xf: Transform3D = hips.transform * (shin.get_parent() as Node3D).transform * shin.transform
		for point in SOLES:
			low = minf(low, (xf * (point as Vector3)).y)
	return low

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
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0:
			skin_mesh.material_override = mat
	if freeze_t > 0.0:
		freeze_t -= delta
		return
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
		"walk":
			var f := t * 7.5
			var sw := sin(f)
			var c := cos(f)
			p.ll.x = sw * 0.45 + 0.05; p.lr.x = -sw * 0.45 + 0.05
			p.sl = -maxf(0.0, c) * 0.85 - 0.08; p.sr = -maxf(0.0, -c) * 0.85 - 0.08
			p.al = Vector3(-sw * 0.45, 0, -0.14); p.ar = Vector3(sw * 0.45, 0, 0.14)
			p.fl = 0.4; p.fr = 0.4
			p.torso = Vector3(-0.08, -sw * 0.1, sway * 0.12)
			p.hips = Vector3(0, sw * 0.09, sway * 0.06)
		"run":
			var f := t * 11.5
			var sw := sin(f)
			var c := cos(f)
			# The knee folds as the leg comes through and straightens to strike.
			p.ll.x = sw * 0.85 + 0.15; p.lr.x = -sw * 0.85 + 0.15
			p.sl = -maxf(0.0, c) * 1.9 - maxf(0.0, -sw) * 0.35 - 0.12
			p.sr = -maxf(0.0, -c) * 1.9 - maxf(0.0, sw) * 0.35 - 0.12
			p.al = Vector3(-sw * 0.95, 0, -0.17); p.ar = Vector3(sw * 0.95, 0, 0.17)
			p.fl = 1.55 - sw * 0.35; p.fr = 1.55 + sw * 0.35
			p.torso = Vector3(-0.26, -sw * 0.2, sway * 0.22)
			p.hips = Vector3(0, sw * 0.16, sway * 0.12)
			p.head = Vector3(0.17, sw * 0.08, 0)
			rate = 26.0
		"sprint":
			# Flat out: long stride, chest down, arms driving.
			var f := t * 13.0
			var sw := sin(f)
			var c := cos(f)
			p.ll.x = sw * 1.15 + 0.35; p.lr.x = -sw * 1.15 + 0.35
			p.sl = -maxf(0.0, c) * 2.25 - maxf(0.0, -sw) * 0.25 - 0.15
			p.sr = -maxf(0.0, -c) * 2.25 - maxf(0.0, sw) * 0.25 - 0.15
			p.al = Vector3(-sw * 1.5 - 0.1, 0, -0.2); p.ar = Vector3(sw * 1.5 - 0.1, 0, 0.2)
			p.fl = 1.75 - sw * 0.45; p.fr = 1.75 + sw * 0.45
			p.torso = Vector3(-0.55, -sw * 0.26, sway * 0.3)
			p.hips = Vector3(-0.08, sw * 0.2, sway * 0.16)
			p.head = Vector3(0.45, sw * 0.1, 0)
			rate = 30.0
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
		"uppercut":
			# Sink, then drive the fist up through the chin.
			var k := clampf((t - 0.1) / 0.16, 0.0, 1.0)
			var dip := clampf(t / 0.1, 0.0, 1.0) * (1.0 - k)
			p.ar = Vector3(lerpf(-0.5, 2.85, k), 0, 0.1); p.fr = lerpf(1.9, 0.35, k)
			p.al = Vector3(0.5, 0, -0.5); p.fl = 1.8
			p.torso = Vector3(-0.45 * dip + 0.3 * k, -0.6 * dip + 0.5 * k, 0)
			p.ll.x = 0.9 * dip; p.sl = -1.3 * dip - 0.1; p.lr.x = -0.2; p.sr = -0.9 * dip - 0.15
			p.head.x = 0.3 * k
			rate = 32.0
		"ko":
			# Knocked off their feet and tumbling.
			var w := sin(t * 14.0) * 0.25 * clampf(1.0 - t, 0.0, 1.0)
			p.hy = lerpf(0.95, 0.2, clampf((t - 0.12) * 2.6, 0.0, 1.0))
			p.hips.x = minf(t * 5.0, 1.45); p.torso.x = 0.35; p.head.x = 0.4
			p.al = Vector3(1.9 + w, 0, -0.9); p.ar = Vector3(1.4 - w, 0, 0.9)
			p.ll = Vector3(0.9 - w, 0, -0.2); p.sl = -0.9; p.lr = Vector3(0.45 + w, 0, 0.2); p.sr = -0.5
			rate = 16.0
		"getup":
			var k := smoothstep(0.0, 1.0, clampf(t / 0.45, 0.0, 1.0))
			p.hy = lerpf(0.25, 0.95, k); p.hips.x = lerpf(1.4, 0.0, k)
			p.torso.x = -0.7 * sin(k * PI); p.al = Vector3(0.9 * (1.0 - k), 0, -0.7); p.ar = Vector3(0.9 * (1.0 - k), 0, 0.7)
			p.ll.x = 1.5 * sin(k * PI); p.sl = -1.9 * sin(k * PI); p.lr.x = 0.5 * sin(k * PI); p.sr = -1.2 * sin(k * PI)
			rate = 22.0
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
	if anim in GROUNDED:
		# Keep the lower sole on the floor, with a little flight when running.
		var lift := 0.0
		if anim == "run":
			lift = absf(cos(anim_t * 11.5)) * 0.05
		elif anim == "sprint":
			lift = absf(cos(anim_t * 13.0)) * 0.09
		hips.position.y += lift - lowest_sole()
	for i in _joints.size():
		skeleton.set_bone_pose(i, _joints[i].transform)
