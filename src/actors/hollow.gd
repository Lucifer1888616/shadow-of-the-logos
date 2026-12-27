class_name Hollow
extends Enemy
## The Hollow Prophet: Ganja Man's shape wound from a stolen cutting. It moves
## as he moves and asks nothing.
## 1: rope shots and dashes. 2: a black rope shroud that only a slam or the
## Seven Leaves can tear. 3: it answers with seven black leaves of its own.

signal phase_changed(n: int)

var title := "THE HOLLOW PROPHET"
var phase := 1
var mode := "stalk"
var mode_t := 1.5
var dash := Vector3.ZERO
var shrouded := false
var shroud: MeshInstance3D
var shroud_t := 0.0
var ring: MeshInstance3D

func _ready() -> void:
	kind = "hollow"
	super()
	shroud = MeshKit.inst(MeshKit.prism(Vector2(1.0, 1.0), Vector2(1.0, 1.0), 2.4, 8, false),
		Mats.get_mat("white", false, Color(0.02, 0.02, 0.03, 0.7)), Vector3(0, 1.2, 0), self)
	shroud.visible = false

func bind() -> void:
	if is_dead() or shrouded:
		return
	aware = true
	mode = "held"
	mode_t = 1.8
	Sfx.play("web", 0.7)
	level.player.note("boss_bind")

func yanked(p: Player) -> void:
	if not shrouded and mode in ["rest", "held"]:
		velocity = (p.global_position - global_position).slide(Vector3.UP) * 2.0

func suspend() -> void:
	pass

func takedown() -> void:
	pass

func launch() -> void:
	pass

func tear_shroud() -> void:
	if shrouded:
		shrouded = false
		shroud.visible = false
		shroud_t = 7.0
		mode = "held"
		mode_t = 1.6
		level.player.toast("The shroud tears!")
		level.player.note("boss_crack")
		Sfx.play("boom", 1.5)

func about_to_strike(d: float) -> bool:
	return mode == "dash" and d < 6.0 or (mode == "burst_up" and mode_t < 0.3 and d < 9.0)

func hit(dmg: float, _knock: Vector3, _heavy: bool) -> void:
	if is_dead():
		return
	aware = true
	if shrouded:
		level.player.toast("The black rope holds - slam it, or Seven Leaves")
		return
	hp -= dmg * (1.0 if mode in ["held", "rest"] else 0.6)
	model.flash()
	model.freeze_t = 0.05
	Fx.impact(level, global_position + Vector3(0, 0.5, 0), 1.0)
	if hp <= 0.0:
		die()
		return
	if phase == 1 and hp < max_hp * 0.66:
		_phase(2)
	elif phase == 2 and hp < max_hp * 0.33:
		_phase(3)

func _phase(n: int) -> void:
	phase = n
	mode = "stalk"
	mode_t = 1.0
	if n >= 2:
		shrouded = true
		shroud.visible = true
	Sfx.play("alien", 0.6)
	phase_changed.emit(n)

func _physics_process(delta: float) -> void:
	var p := level.player
	if p == null:
		return
	if is_dead():
		shroud.visible = false
		super(delta)
		return
	var k := level.foe_time()
	delta *= k
	mode_t -= delta
	if not shrouded and phase >= 2:
		shroud_t -= delta
		if shroud_t <= 0.0:
			shrouded = true
			shroud.visible = true
	shroud.rotate_y(delta * 5.0)
	var rel := p.global_position - global_position
	var flat := rel.slide(Vector3.UP)
	var move := Vector3.ZERO
	var anim := "ready"
	match mode:
		"stalk":
			facing = flat.normalized() if flat.length() > 0.2 else facing
			if flat.length() > 7.0:
				move = facing
				anim = "sprint"
			else:
				move = facing.cross(Vector3.UP) * strafe * 0.6
				anim = "run"
			if mode_t <= 0.0 and aware:
				_choose(flat.length())
		"shot_up":
			facing = flat.normalized()
			anim = "cast"
			if mode_t <= 0.0:
				for off in [0.0] if phase < 3 else [-0.18, 0.0, 0.18]:
					var b := Projectile.new()
					b.level = level
					b.dmg = 9.0
					var aim := (p.global_position + p.velocity * 0.15 - global_position).normalized()
					b.velocity = aim.rotated(Vector3.UP, off) * 24.0
					level.add_child(b)
					b.global_position = global_position + Vector3(0, 0.4, 0) + aim * 0.8
				Sfx.play("web", 0.7)
				_rest(0.9)
		"dash_up":
			facing = flat.normalized()
			anim = "crouch"
			if mode_t <= 0.0:
				mode = "dash"
				mode_t = 0.5
				dash = rel.normalized()
				strand.visible = true
		"dash":
			anim = "airkick"
			velocity = dash * 26.0
			strand.draw(global_position, global_position + dash * 3.0)
			if rel.length() < 1.8:
				p.damage(14.0, global_position)
				_rest(1.1)
			elif mode_t <= 0.0:
				_rest(1.3)
			move_and_slide()
			model.play(anim, k)
			return
		"burst_up":
			anim = "cower"
			ring.scale = Vector3.ONE * (1.0 + (1.2 - mode_t) * 6.5)
			if mode_t <= 0.0:
				if flat.length() < 9.0 and absf(rel.y) < 4.0:
					p.damage(18.0, global_position)
				Fx.burst(level, global_position, Color(0.1, 0.05, 0.15), 40, 11.0, 0.12, 0.6, 1.0)
				Sfx.play("boom", 1.2)
				ring.queue_free()
				ring = null
				_rest(2.2)
		"held":
			anim = "bound"
			if mode_t <= 0.0:
				_rest(0.3)
		"rest":
			anim = "crouch"
			if mode_t <= 0.0:
				mode = "stalk"
				mode_t = 0.8
	if mode != "dash":
		strand.visible = false
	velocity.x = lerpf(velocity.x, move.x * 6.5, minf(1.0, delta * 9.0))
	velocity.z = lerpf(velocity.z, move.z * 6.5, minf(1.0, delta * 9.0))
	velocity.y -= 22.0 * delta
	_slide()
	model.play(anim, k)
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-facing.x, -facing.z), minf(1.0, delta * 12.0))

func _rest(t: float) -> void:
	mode = "rest"
	mode_t = t
	velocity = Vector3.ZERO

func _choose(d: float) -> void:
	Sfx.play("danger")
	strafe = -strafe
	if phase == 3 and ring == null and randf() < 0.4:
		mode = "burst_up"
		mode_t = 1.2
		ring = MeshKit.inst(MeshKit.loft([[0.1, 1.0, 1.0], [0.0, 1.0, 1.0]], 16, Rect2(0, 0, 1, 1), 1.0, false, false),
			Mats.color(Color(0.5, 0.1, 0.7), 1.0), Vector3(0, -0.75, 0), self)
	elif d < 5.0 or randf() < 0.5:
		mode = "dash_up"
		mode_t = 0.55
	else:
		mode = "shot_up"
		mode_t = 0.6
	level.player.danger = maxf(level.player.danger, mode_t)
