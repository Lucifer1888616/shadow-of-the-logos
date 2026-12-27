class_name Jackal
extends Enemy
## Iron Jackal: a mercenary in salvaged extraterrestrial armour. Three phases.
## 1: armoured; bait his charge into a pillar to crack the plating.
## 2: shielded by three pylons; break them while dodging his volleys.
## 3: overloaded; jump his shockwaves and bind him mid-wind-up.

signal phase_changed(n: int)

var title := "IRON JACKAL"
var phase := 1
var mode := "stalk"
var mode_t := 2.0
var charge_dir := Vector3.ZERO
var stun := 0.0
var pylons: Array = []
var shield: MeshInstance3D
var wave := -1.0
var wave_at := Vector3.ZERO
var wave_mesh: MeshInstance3D
var wave_hit := false
var volley := 0

func _ready() -> void:
	kind = "jackal"
	super()
	shield = MeshKit.inst(MeshKit.prism(Vector2(1.3, 1.3), Vector2(1.3, 1.3), 2.8, 8, false),
		Mats.get_mat("white", false, Color(0.8, 0.3, 1.0, 0.4), 0.8), Vector3(0, 1.4, 0), self)
	shield.visible = false

func about_to_strike(d: float) -> bool:
	return mode in ["charge", "swipe_up"] and d < 5.0

func bind() -> void:
	if phase == 3 and mode == "slam_up":
		stun = 3.5
		mode = "stunned"
		wave = -1.0
		Sfx.play("alien")
		level.player.toast("Overload interrupted!")
		level.player.note("boss_interrupt")
	else:
		level.player.toast("He tears the rope apart")

func yanked(_p: Player) -> void:
	level.player.toast("Too heavy to pull")

func suspend() -> void:
	pass

func takedown() -> void:
	pass

func hit(dmg: float, knock: Vector3, heavy: bool) -> void:
	if is_dead():
		return
	aware = true
	if shield.visible:
		level.player.toast("Shielded - break the pylons")
		return
	var mult := 1.0 if stun > 0.0 else 0.2
	if stun <= 0.0 and phase == 1:
		level.player.toast("Armour holds - make him hit a pillar")
	hp -= dmg * mult
	if stun > 0.0:
		model.flash()
		model.freeze_t = 0.07
		Fx.impact(level, global_position + Vector3(0, 0.8, 0), 1.3)
	Fx.burst(level, global_position + Vector3(0, 0.5, 0), Color(1, 0.7, 0.3), 5)
	if hp <= 0.0:
		die()
		return
	if phase == 1 and hp < max_hp * 0.66:
		_phase(2)
	elif phase == 2 and hp < max_hp * 0.33:
		_phase(3)

func _phase(n: int) -> void:
	phase = n
	stun = 0.0
	mode = "stalk"
	mode_t = 1.5
	Sfx.play("boom")
	phase_changed.emit(n)

func _physics_process(delta: float) -> void:
	var p := level.player
	if p == null:
		return
	if is_dead():
		shield.visible = false
		super(delta)
		return
	delta *= level.foe_time()
	var rel := p.global_position - global_position
	var flat := rel.slide(Vector3.UP)
	var move := Vector3.ZERO
	var anim := "idle"
	var spd_mult := 1.0
	mode_t -= delta
	if wave >= 0.0:
		_wave(delta)
	match mode:
		"stalk":
			facing = flat.normalized() if flat.length() > 0.2 else facing
			if flat.length() > 3.0:
				move = facing * 0.7
				anim = "walk"
			if mode_t <= 0.0 and aware:
				_choose(flat.length())
		"charge_up":
			facing = flat.normalized()
			anim = "crouch"
			if mode_t <= 0.0:
				mode = "charge"
				mode_t = 1.6
				charge_dir = facing
				Sfx.play("machine")
		"charge":
			move = charge_dir
			spd_mult = 3.4
			anim = "run"
			if flat.length() < 1.9 and absf(rel.y) < 2.0:
				p.damage(spec.dmg * 1.3, global_position)
				_rest(1.2)
			elif is_on_wall():
				stun = 4.0
				mode = "stunned"
				Sfx.play("boom")
				p.rig.shake = 1.0
				p.toast("Plating cracked - strike now!")
				p.note("boss_crack")
			elif mode_t <= 0.0:
				_rest(1.0)
		"stunned":
			stun -= delta
			anim = "crouch"
			if stun <= 0.0:
				_rest(0.8)
		"swipe_up":
			facing = flat.normalized()
			anim = "windup"
			if mode_t <= 0.0:
				if flat.length() < 3.2 and absf(rel.y) < 2.0:
					p.damage(spec.dmg, global_position)
				Sfx.play("heavy")
				_rest(1.0)
		"volley":
			facing = flat.normalized()
			anim = "aim"
			if mode_t <= 0.0:
				volley -= 1
				mode_t = 0.28
				var b := Projectile.new()
				b.level = level
				b.dmg = 8.0
				b.velocity = (p.global_position - global_position).normalized().rotated(Vector3.UP, randf_range(-0.09, 0.09)) * 22.0
				level.add_child(b)
				b.global_position = global_position + Vector3(0, 0.6, 0) + facing * 1.2
				Sfx.play("gun")
				if volley <= 0:
					_rest(1.6)
		"slam_up":
			anim = "slam"
			if mode_t <= 0.0:
				wave = 0.0
				wave_at = global_position + Vector3(0, -0.6, 0)
				wave_hit = false
				wave_mesh = MeshKit.inst(MeshKit.prism(Vector2.ONE, Vector2.ONE, 0.5, 16, false),
					Mats.color(Color(1.0, 0.5, 0.1), 1.0), Vector3.ZERO, level)
				Sfx.play("boom")
				p.rig.shake = 1.0
				_rest(2.0)
	if phase == 2:
		var alive := pylons.filter(func(x): return is_instance_valid(x) and x.is_in_group("breakable"))
		shield.visible = not alive.is_empty()
		if alive.is_empty() and not pylons.is_empty():
			pylons.clear()
			stun = 6.0
			mode = "stunned"
			p.toast("Shield down!")
	velocity.x = lerpf(velocity.x, move.x * spec.speed * spd_mult, minf(1.0, delta * 8.0))
	velocity.z = lerpf(velocity.z, move.z * spec.speed * spd_mult, minf(1.0, delta * 8.0))
	velocity.y -= 22.0 * delta
	_slide()
	model.play(anim, level.foe_time())
	model.rotation.y = atan2(-facing.x, -facing.z)

func _rest(t: float) -> void:
	mode = "stalk"
	mode_t = t

func _choose(d: float) -> void:
	var p := level.player
	Sfx.play("danger")
	if d < 3.2:
		mode = "swipe_up"
		mode_t = 0.6
	elif phase == 1:
		mode = "charge_up"
		mode_t = 0.9
	elif phase == 2:
		volley = 5
		mode = "volley"
		mode_t = 0.8
	elif randf() < 0.6:
		mode = "slam_up"
		mode_t = 1.1
	else:
		mode = "charge_up"
		mode_t = 0.7
	p.danger = maxf(p.danger, mode_t)

func _wave(delta: float) -> void:
	wave += delta * 11.0
	var p := level.player
	wave_mesh.position = wave_at
	wave_mesh.scale = Vector3(wave, 1.0, wave)
	var d := (p.global_position - wave_at).slide(Vector3.UP).length()
	if not wave_hit and absf(d - wave) < 0.6 and p.global_position.y - Player.HALF < wave_at.y + 0.5:
		wave_hit = true
		p.damage(14.0, wave_at)
	if wave > 18.0:
		wave = -1.0
		wave_mesh.queue_free()
