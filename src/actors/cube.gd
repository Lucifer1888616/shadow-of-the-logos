class_name CubeBoss
extends Enemy
## The Cube Incarnate. Six Faces, each a way of ruling; it can be struck only
## when it has spent itself and sunk to the floor.

signal phase_changed(n: int)

const FACES := ["Authority", "Hierarchy", "Conquest", "Assimilation", "Sacrifice", "Perpetuity"]
const COLORS := [Color(0.9, 0.2, 0.2), Color(0.95, 0.6, 0.1), Color(0.95, 0.9, 0.2), Color(0.25, 0.8, 0.4), Color(0.3, 0.5, 1.0), Color(0.75, 0.3, 0.95)]

var title := "THE CUBE INCARNATE"
var phase := 1
var mode := "hover"
var mode_t := 2.5
var body := Node3D.new()
var seal: MeshInstance3D
var home_at := Vector3.ZERO
var edges: Array[MeshInstance3D] = []
var wave := -1.0
var wave_mesh: MeshInstance3D
var wave_hit := false
var drops: Array = []  # [position, time, warning]
var thralls: Array = []
var shots := 0
var bound_t := 0.0

func _ready() -> void:
	kind = "cube"
	super()
	girth = 1.8
	add_child(body)
	MeshKit.inst(MeshKit.box(Vector3.ONE * 3.0, 3.0), Mats.get_mat("metal", true, Color(0.62, 0.52, 0.72), 0.55), Vector3.ZERO, body)
	seal = MeshKit.inst(MeshKit.box(Vector3(3.06, 0.3, 3.06)), Mats.color(COLORS[0], 1.0), Vector3.ZERO, body)
	for a in [Vector3(0, 0, 1.53), Vector3(0, 0, -1.53)]:
		var q := QuadMesh.new()
		q.size = Vector2(2.0, 2.0)
		var m := MeshKit.inst(q, Mats.get_mat("sigil_cube", false, Color.WHITE, 1.0), a, body)
		m.rotation.y = 0.0 if a.z > 0 else PI
	# Its edges burn in the colour of the ruling Face.
	for axis in 3:
		for a in [-1.52, 1.52]:
			for b in [-1.52, 1.52]:
				var size := Vector3.ONE * 0.16
				size[axis] = 3.2
				var at := Vector3.ZERO
				at[(axis + 1) % 3] = a
				at[(axis + 2) % 3] = b
				edges.append(MeshKit.inst(MeshKit.box(size), Mats.color(COLORS[0], 1.0), at, body))
	home_at = position

func _paint(color: Color) -> void:
	seal.material_override = Mats.color(color, 1.0)
	for e in edges:
		e.material_override = Mats.color(color, 1.0)

func face_name() -> String:
	return FACES[phase - 1]

func exposed() -> bool:
	return mode in ["spent", "held"]

func bind() -> void:
	if is_dead() or not exposed():
		if not is_dead():
			level.player.toast("The rope slides off while it rules")
		return
	bound_t = 5.0
	mode = "held"
	mode_t = 3.0
	level.player.note("boss_bind")

func yanked(_p: Player) -> void:
	level.player.toast("It does not move for you")

func suspend() -> void:
	pass

func takedown() -> void:
	pass

func launch() -> void:
	pass

func thrown(_v: Vector3) -> void:
	pass

func hit(dmg: float, _knock: Vector3, _heavy: bool) -> void:
	if is_dead():
		return
	aware = true
	if not exposed():
		level.player.toast("Wait until it is spent")
		return
	hp -= dmg
	Fx.impact(level, global_position, 1.8)
	_paint(Color.WHITE)
	flash_t = 0.08
	var floor_hp := max_hp * (1.0 - phase / 6.0)
	if hp <= floor_hp + 0.01:
		hp = floor_hp
		if phase >= 6:
			_clear()
			die()
		else:
			_next_face()

var flash_t := 0.0

func _next_face() -> void:
	phase += 1
	_clear()
	mode = "hover"
	mode_t = 2.4
	_paint(COLORS[phase - 1])
	Sfx.play("boom", 0.6)
	phase_changed.emit(phase)

func _clear() -> void:
	for d in drops:
		(d[2] as Node).queue_free()
	drops.clear()
	if wave >= 0.0:
		wave = -1.0
		wave_mesh.queue_free()
	for e in thralls:
		if is_instance_valid(e) and not e.is_dead():
			e.die()
	thralls.clear()

func die() -> void:
	if state == E.DEAD:
		return
	Fx.burst(level, global_position, Color(1.0, 0.95, 0.8), 80, 12.0, 0.3, 2.0, 2.0)
	Sfx.play("boom", 0.4)
	super()
	timer = 0.4

func _physics_process(delta: float) -> void:
	var p := level.player
	if p == null:
		return
	if is_dead():
		timer -= delta
		body.scale *= 0.9
		if timer <= 0.0:
			queue_free()
		return
	var k := level.foe_time()
	delta *= k
	mode_t -= delta
	bound_t = maxf(0.0, bound_t - delta)
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0:
			_paint(COLORS[phase - 1])
	# Perpetuity: what it loses it takes back, unless tied.
	if phase == 6 and bound_t <= 0.0:
		hp = minf(max_hp / 6.0, hp + 7.0 * delta)
	_hazards(delta)
	var height := 1.6 if exposed() else 6.5
	var ground := home_at.y - 0.9
	position.y = lerpf(position.y, ground + height + sin(Time.get_ticks_msec() * 0.002) * 0.2, minf(1.0, delta * 4.0))
	body.rotate_y(delta * (0.25 if exposed() else 1.1))
	match mode:
		"hover":
			if mode_t <= 0.0 and aware:
				_act_face()
		"act":
			if phase == 3 and shots > 0 and mode_t <= 0.0:
				shots -= 1
				mode_t = 0.22
				var b := Projectile.new()
				b.level = level
				b.dmg = 8.0
				b.velocity = (p.global_position - global_position).normalized().rotated(Vector3.UP, randf_range(-0.12, 0.12)) * 20.0
				b.life = 3.0
				level.add_child(b)
				b.global_position = global_position + (p.global_position - global_position).normalized() * 2.4
				Sfx.play("gun")
			elif phase == 4:
				var flat := (p.global_position - global_position).slide(Vector3.UP)
				if flat.length() > 2.0 and p.state != Player.S.ZIP:
					p.global_position -= flat.normalized() * 6.0 * delta
				if flat.length() < 3.0:
					p.damage(10.0, global_position)
				if mode_t <= 0.0:
					_spend()
			elif phase == 5:
				if not thralls.any(func(e): return is_instance_valid(e) and not e.is_dead()):
					_spend()
			elif mode_t <= 0.0 and drops.is_empty() and wave < 0.0:
				_spend()
		"spent", "held":
			if mode_t <= 0.0:
				mode = "hover"
				mode_t = 1.6

func _spend() -> void:
	mode = "spent"
	mode_t = 4.5
	Sfx.play("machine", 0.5)

func _act_face() -> void:
	var p := level.player
	mode = "act"
	Sfx.play("danger")
	p.danger = maxf(p.danger, 0.8)
	var floor_at := Vector3(global_position.x, home_at.y - 0.85, global_position.z)
	match phase:
		1, 6:
			wave = 0.0
			wave_hit = false
			wave_mesh = MeshKit.inst(MeshKit.prism(Vector2.ONE, Vector2.ONE, 0.5, 24, false), Mats.color(COLORS[phase - 1], 1.0), floor_at, level)
			mode_t = 1.0
			if phase == 6:
				_drop(3)
		2:
			_drop(5)
			mode_t = 1.0
		3:
			shots = 10
			mode_t = 0.8
		4:
			mode_t = 3.0
		5:
			for x in [-8.0, 8.0]:
				var e := level.enemy("sentinel", floor_at + Vector3(x, 0.9, 6), "guards")
				e.call_deferred("alert")
				thralls.append(e)
			mode_t = 1.0

## Blocks of the ruled world, dropped from above on where he stands and around.
func _drop(n: int) -> void:
	var p := level.player
	var floor_y := home_at.y - 0.85
	for i in n:
		var at := Vector3(p.global_position.x, floor_y, p.global_position.z)
		if i > 0:
			at += Vector3(cos(i * 2.2), 0, sin(i * 2.2)) * 4.5
		var warn := MeshKit.inst(MeshKit.loft([[0.05, 1.6, 1.6], [0.0, 1.6, 1.6]], 4), Mats.get_mat("white", false, Color(COLORS[phase - 1], 0.5), 1.0), at + Vector3(0, 0.05, 0), level)
		drops.append([at, 1.1 + i * 0.22, warn])

func _hazards(delta: float) -> void:
	var p := level.player
	if wave >= 0.0:
		wave += delta * 11.0
		wave_mesh.scale = Vector3(wave, 1.0, wave)
		var d := (p.global_position - wave_mesh.position).slide(Vector3.UP).length()
		if not wave_hit and absf(d - wave) < 0.6 and p.global_position.y - Player.HALF < wave_mesh.position.y + 0.5:
			wave_hit = true
			p.damage(13.0, wave_mesh.position)
		if wave > 22.0:
			wave = -1.0
			wave_mesh.queue_free()
	for d in drops.duplicate():
		d[1] -= delta
		if d[1] <= 0.0:
			var at: Vector3 = d[0]
			(d[2] as Node).queue_free()
			drops.erase(d)
			var block := MeshKit.inst(MeshKit.box(Vector3(2.4, 2.4, 2.4), 2.4), Mats.get_mat("metal", true, Color(0.3, 0.2, 0.35)), at + Vector3(0, 1.2, 0), level)
			get_tree().create_timer(0.5, false).timeout.connect(block.queue_free)
			Sfx.play("land", 0.5)
			var rel := p.global_position - at
			if absf(rel.x) < 1.5 and absf(rel.z) < 1.5 and rel.y < 3.6:
				p.damage(14.0, at)
