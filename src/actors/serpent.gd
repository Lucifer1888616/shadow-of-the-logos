class_name Serpent
extends Enemy
## The Pale Serpent: an Amphibinoid infiltrator whose wounds close as you watch.
## 1: tie it to stop the healing. 2: it spits acid and drinks from three tanks -
## break them. 3: it fades from sight; Seven Leaves or a slam shows it again.

signal phase_changed(n: int)

var title := "THE PALE SERPENT"
var phase := 1
var mode := "stalk"
var mode_t := 1.5
var bound_t := 0.0
var seen_t := 0.0
var tanks: Array = []
var lunge := Vector3.ZERO
var _faded := false
var _ghost: ShaderMaterial

func _ready() -> void:
	kind = "serpent"
	super()
	_ghost = Mats.get_mat("white", false, Color(0.75, 1.0, 0.9, 0.16), 0.5)

func healing() -> float:
	var rate := 0.0 if bound_t > 0.0 else 5.0
	if tanks.any(func(t): return is_instance_valid(t) and t.is_in_group("breakable")):
		rate += 14.0
	return rate

func about_to_strike(d: float) -> bool:
	return mode in ["lunge", "sweep_up"] and d < 5.0

func bind() -> void:
	if is_dead():
		return
	aware = true
	bound_t = 5.0
	reveal()
	mode = "held"
	mode_t = 1.6
	Sfx.play("web", 0.7)
	level.player.toast("The wounds stop closing!")
	level.player.note("boss_bind")

func reveal() -> void:
	seen_t = 5.0

func yanked(_p: Player) -> void:
	level.player.toast("It slips the rope")

func suspend() -> void:
	pass

func takedown() -> void:
	pass

func launch() -> void:
	pass

func hit(dmg: float, _knock: Vector3, _heavy: bool) -> void:
	if is_dead():
		return
	aware = true
	hp -= dmg * (1.0 if bound_t > 0.0 else 0.7)
	model.flash()
	model.freeze_t = 0.05
	Fx.impact(level, global_position + Vector3(0, 0.8, 0), 1.1)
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
	mode_t = 1.2
	Sfx.play("alien", 0.5)
	phase_changed.emit(n)

func _physics_process(delta: float) -> void:
	var p := level.player
	if p == null:
		return
	if is_dead():
		model.skin_mesh.material_override = model.mat
		super(delta)
		return
	var k := level.foe_time()
	delta *= k
	bound_t = maxf(0.0, bound_t - delta)
	seen_t = maxf(0.0, seen_t - delta)
	mode_t -= delta
	hp = minf(max_hp * [1.0, 0.66, 0.33][phase - 1], hp + healing() * delta)
	var rel := p.global_position - global_position
	var flat := rel.slide(Vector3.UP)
	var move := Vector3.ZERO
	var anim := "ready"
	match mode:
		"stalk":
			facing = flat.normalized() if flat.length() > 0.2 else facing
			if flat.length() > 2.6:
				move = facing
				anim = "run"
			if mode_t <= 0.0 and aware:
				_choose(flat.length())
		"held":
			anim = "bound"
			if mode_t <= 0.0:
				_rest(0.3)
		"lunge_up":
			anim = "crouch"
			facing = flat.normalized()
			if mode_t <= 0.0:
				mode = "lunge"
				mode_t = 0.7
				lunge = flat.normalized()
				velocity.y = 6.0
		"lunge":
			move = lunge * 2.6
			anim = "airkick"
			if flat.length() < 1.6 and absf(rel.y) < 1.8:
				p.damage(14.0, global_position)
				_rest(1.3)
			elif mode_t <= 0.0:
				_rest(1.0)
		"sweep_up":
			anim = "windup"
			if mode_t <= 0.0:
				# The tail goes all the way round, low: jump it.
				if flat.length() < 4.2 and p.global_position.y - Player.HALF < global_position.y - 0.4:
					p.damage(13.0, global_position)
				Fx.burst(level, global_position + Vector3(0, -0.6, 0), Color(0.5, 0.9, 0.7), 24, 9.0, 0.12, 0.35, 0.0)
				Sfx.play("whoosh", 0.6)
				_rest(1.2)
		"spit":
			anim = "aim"
			facing = flat.normalized()
			if mode_t <= 0.0:
				for off in [-0.3, 0.0, 0.3]:
					var b := Projectile.new()
					b.level = level
					b.bomb = true
					b.acid = true
					b.dmg = 9.0
					var goal := global_position + flat.rotated(Vector3.UP, off)
					var from := global_position + Vector3(0, 0.8, 0)
					var time := 0.85
					b.velocity = (goal - from) / time + Vector3(0, 0.5 * Projectile.DROP * time, 0)
					b.life = 3.0
					level.add_child(b)
					b.global_position = from
				Sfx.play("alien", 1.4)
				_rest(1.6)
	velocity.x = lerpf(velocity.x, move.x * 5.5, minf(1.0, delta * 9.0))
	velocity.z = lerpf(velocity.z, move.z * 5.5, minf(1.0, delta * 9.0))
	velocity.y -= 22.0 * delta
	_slide()
	model.play(anim, k)
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-facing.x, -facing.z), minf(1.0, delta * 10.0))
	# In the last phase it is only clearly seen when it strikes or is caught.
	var faded := phase == 3 and seen_t <= 0.0 and mode in ["stalk", "lunge_up", "spit"]
	if faded != _faded:
		_faded = faded
		model.skin_mesh.material_override = _ghost if faded else model.mat

func _rest(t: float) -> void:
	mode = "stalk"
	mode_t = t

func _choose(d: float) -> void:
	Sfx.play("danger")
	if d < 3.6:
		mode = "sweep_up"
		mode_t = 0.65
	elif phase >= 2 and randf() < 0.45:
		mode = "spit"
		mode_t = 0.75
	else:
		mode = "lunge_up"
		mode_t = 0.6
	level.player.danger = maxf(level.player.danger, mode_t)
