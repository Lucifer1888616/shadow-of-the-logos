class_name Mantis
extends Enemy
## Mantis Prime, a renegade Architect who edits the room.
## 1: spikes of false stone rise where you stand. 2: it divides into images;
## only one is it. 3: it pulls the world towards itself.

signal phase_changed(n: int)

var title := "MANTIS PRIME"
var phase := 1
var mode := "stalk"
var mode_t := 1.5
var spikes: Array = []  # [position, time, node]
var images: Array = []
var bound_t := 0.0

func _ready() -> void:
	kind = "mantis"
	super()

func bind() -> void:
	if is_dead():
		return
	aware = true
	if mode in ["cast", "pull_up", "pull"]:
		level.player.toast("The working breaks!")
		level.player.note("boss_interrupt")
	mode = "held"
	mode_t = 2.0
	bound_t = 2.0
	Sfx.play("web", 0.7)

func yanked(_p: Player) -> void:
	level.player.toast("It is rooted in this world")

func suspend() -> void:
	pass

func takedown() -> void:
	pass

func launch() -> void:
	pass

func about_to_strike(d: float) -> bool:
	return (mode == "swipe_up" and d < 5.0) or spikes.any(func(s): return s[1] < 0.3 and level.player.global_position.distance_to(s[0]) < 3.0)

func hit(dmg: float, _knock: Vector3, _heavy: bool) -> void:
	if is_dead():
		return
	aware = true
	# Held or recovering it is open; mid-working it barely notices.
	hp -= dmg * (1.0 if mode in ["held", "rest"] else 0.45)
	model.flash()
	model.freeze_t = 0.05
	Fx.impact(level, global_position + Vector3(0, 0.8, 0), 1.1)
	if hp <= 0.0:
		_clear()
		die()
		return
	if phase == 1 and hp < max_hp * 0.66:
		_phase(2)
	elif phase == 2 and hp < max_hp * 0.33:
		_phase(3)

func _phase(n: int) -> void:
	phase = n
	mode = "rest"
	mode_t = 1.4
	Sfx.play("alien", 0.4)
	if n == 2:
		for i in 3:
			var e := level.enemy("image", Vector3(-9.0 + i * 9.0, 0.9, -16.0), "guards")
			e.call_deferred("alert")
			images.append(e)
	phase_changed.emit(n)

func _clear() -> void:
	for s in spikes:
		(s[2] as Node).queue_free()
	spikes.clear()
	for e in images:
		if is_instance_valid(e) and not e.is_dead():
			e.die()

func _raise(at: Vector3, delay: float) -> void:
	var warn := MeshKit.inst(MeshKit.loft([[0.05, 1.5, 1.5], [0.0, 1.5, 1.5]], 12), Mats.get_mat("white", false, Color(1.0, 0.3, 0.9, 0.5), 1.0), at + Vector3(0, 0.05, 0), level)
	spikes.append([at, delay, warn])

func _update_spikes(delta: float) -> void:
	var p := level.player
	for s in spikes.duplicate():
		s[1] -= delta
		if s[1] <= 0.0:
			var at: Vector3 = s[0]
			(s[2] as Node).queue_free()
			spikes.erase(s)
			var spike := MeshKit.inst(MeshKit.loft([[4.0, 0.05, 0.05], [0.0, 1.2, 1.2]], 5), Mats.color(Color(0.55, 0.25, 0.7), 0.5), at, level)
			get_tree().create_timer(0.55, false).timeout.connect(spike.queue_free)
			Sfx.play("land", 0.6)
			var rel := p.global_position - at
			if Vector2(rel.x, rel.z).length() < 1.6 and rel.y < 4.2:
				p.damage(13.0, at)

func _physics_process(delta: float) -> void:
	var p := level.player
	if p == null:
		return
	if is_dead():
		super(delta)
		return
	var k := level.foe_time()
	delta *= k
	mode_t -= delta
	_update_spikes(delta)
	var rel := p.global_position - global_position
	var flat := rel.slide(Vector3.UP)
	var move := Vector3.ZERO
	var anim := "idle"
	facing = flat.normalized() if flat.length() > 0.2 else facing
	match mode:
		"stalk":
			if flat.length() > 6.0:
				move = facing * 0.6
				anim = "walk"
			if mode_t <= 0.0 and aware:
				if flat.length() < 3.6:
					mode = "swipe_up"
					mode_t = 0.6
				elif phase == 3 and randf() < 0.45:
					mode = "pull_up"
					mode_t = 0.8
				else:
					mode = "cast"
					mode_t = 0.9
					var ground := Vector3(p.global_position.x, global_position.y - 0.85, p.global_position.z)
					_raise(ground, 0.9)
					for i in phase:
						_raise(ground + Vector3(cos(i * 2.6), 0, sin(i * 2.6)) * 4.0, 1.15 + i * 0.2)
				p.danger = maxf(p.danger, mode_t)
				Sfx.play("danger")
		"cast":
			anim = "bound"
			if mode_t <= 0.0:
				mode = "rest"
				mode_t = 1.6
		"swipe_up":
			anim = "windup"
			if mode_t <= 0.0:
				if flat.length() < 4.0 and absf(rel.y) < 2.2:
					p.damage(15.0, global_position)
				Sfx.play("whoosh", 0.7)
				mode = "rest"
				mode_t = 1.2
		"pull_up":
			anim = "cower"
			if mode_t <= 0.0:
				mode = "pull"
				mode_t = 1.4
				Sfx.play("alien", 0.3)
		"pull":
			anim = "bound"
			# The floor itself leans towards it; dash or swing against it.
			if flat.length() > 2.5 and p.state != Player.S.ZIP:
				p.global_position -= flat.normalized() * 6.5 * delta
			if flat.length() < 3.2:
				p.damage(10.0, global_position)
			Fx.burst(level, p.global_position, Color(0.8, 0.4, 1.0), 1, 2.0, 0.08, 0.3, 0.0)
			if mode_t <= 0.0:
				mode = "rest"
				mode_t = 1.8
		"held", "rest":
			anim = "crouch"
			if mode_t <= 0.0:
				mode = "stalk"
				mode_t = 0.6
	velocity.x = lerpf(velocity.x, move.x * 5.0, minf(1.0, delta * 8.0))
	velocity.z = lerpf(velocity.z, move.z * 5.0, minf(1.0, delta * 8.0))
	velocity.y -= 22.0 * delta
	_slide()
	model.play(anim, k)
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-facing.x, -facing.z), minf(1.0, delta * 8.0))
