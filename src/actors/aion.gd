class_name Aion
extends Enemy
## AION-7, an archivist forced into a war body. Its core is open only after it
## spends itself. 1: beam sweeps and stamps. 2: wardens shield it until they
## fall. 3: it is remembering itself; tie it mid-strike and it hesitates.

signal phase_changed(n: int)

var title := "AION-7"
var phase := 1
var mode := "stalk"
var mode_t := 2.0
var beam: Node3D
var beam_left := 0.0
var wardens: Array = []
var wave := -1.0
var wave_mesh: MeshInstance3D
var wave_at := Vector3.ZERO
var wave_hit := false

func _ready() -> void:
	kind = "aion"
	super()

func warded() -> bool:
	return wardens.any(func(w): return is_instance_valid(w) and not w.is_dead())

func exposed() -> bool:
	return mode in ["rest", "held"]

func bind() -> void:
	if is_dead():
		return
	aware = true
	if mode in ["beam_up", "beam", "stamp_up"]:
		if phase == 3 or mode != "beam":
			_end_beam()
			mode = "held"
			mode_t = 3.0 if phase == 3 else 1.8
			Sfx.play("alien", 0.8)
			level.player.toast("It hesitates!")
			level.player.note("boss_interrupt")

func yanked(_p: Player) -> void:
	level.player.toast("Far too heavy")

func suspend() -> void:
	pass

func takedown() -> void:
	pass

func launch() -> void:
	pass

func about_to_strike(d: float) -> bool:
	return mode == "stamp_up" and mode_t < 0.35 and d < 12.0

func hit(dmg: float, _knock: Vector3, _heavy: bool) -> void:
	if is_dead():
		return
	aware = true
	if warded():
		level.player.toast("The wardens are shielding it")
		return
	hp -= dmg * (1.0 if exposed() else 0.2)
	model.flash()
	Fx.impact(level, global_position + Vector3(0, 0.8, 0), 1.4 if exposed() else 0.7)
	if hp <= 0.0:
		_end_beam()
		die()
		return
	if phase == 1 and hp < max_hp * 0.66:
		_phase(2)
	elif phase == 2 and hp < max_hp * 0.33:
		_phase(3)

func _phase(n: int) -> void:
	phase = n
	_end_beam()
	mode = "stalk"
	mode_t = 2.0
	if n == 2:
		for x in [-10.0, 10.0]:
			var e := level.enemy("sentinel", Vector3(x, 0.9, -4), "guards")
			e.call_deferred("alert")
			wardens.append(e)
	Sfx.play("machine", 0.6)
	phase_changed.emit(n)

func _end_beam() -> void:
	if is_instance_valid(beam):
		beam.queue_free()
	beam = null
	beam_left = 0.0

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
	var rel := p.global_position - global_position
	var flat := rel.slide(Vector3.UP)
	var move := Vector3.ZERO
	var anim := "idle"
	if wave >= 0.0:
		wave += delta * 12.0
		wave_mesh.scale = Vector3(wave, 1.0, wave)
		var d := (p.global_position - wave_at).slide(Vector3.UP).length()
		if not wave_hit and absf(d - wave) < 0.6 and p.global_position.y - Player.HALF < wave_at.y + 0.5:
			wave_hit = true
			p.damage(14.0, wave_at)
		if wave > 22.0:
			wave = -1.0
			wave_mesh.queue_free()
	match mode:
		"stalk":
			facing = flat.normalized() if flat.length() > 0.2 else facing
			if flat.length() > 6.0:
				move = facing * 0.55
				anim = "walk"
			if mode_t <= 0.0 and aware:
				Sfx.play("danger")
				if flat.length() > 4.5 and randf() < 0.6:
					mode = "beam_up"
					mode_t = 1.0
				else:
					mode = "stamp_up"
					mode_t = 0.9
				p.danger = maxf(p.danger, mode_t)
		"beam_up":
			anim = "cower"
			if mode_t <= 0.0:
				mode = "beam"
				var s := Citadel.Sweeper.new()
				s.level = level
				s.length = 22.0
				s.rate = 1.7 if phase < 3 else 2.3
				level.add_child(s)
				s.global_position = global_position + Vector3(0, -0.85, 0)
				s.rotation.y = atan2(-facing.z, facing.x) - 1.2
				beam = s
				beam_left = TAU / s.rate * 1.1
				Sfx.play("machine", 1.2)
		"beam":
			anim = "bound"
			beam_left -= delta
			if beam_left <= 0.0:
				_end_beam()
				mode = "rest"
				mode_t = 3.2
		"stamp_up":
			anim = "windup"
			if mode_t <= 0.0:
				if wave < 0.0:
					wave = 0.0
					wave_hit = false
					wave_at = global_position + Vector3(0, -0.6, 0)
					wave_mesh = MeshKit.inst(MeshKit.prism(Vector2.ONE, Vector2.ONE, 0.5, 20, false), Mats.color(Color(1.0, 0.2, 0.3), 1.0), wave_at, level)
				p.rig.shake = 0.8
				Sfx.play("boom")
				mode = "rest"
				mode_t = 2.4
		"held", "rest":
			anim = "crouch"
			if mode_t <= 0.0:
				mode = "stalk"
				mode_t = 1.0
	velocity.x = lerpf(velocity.x, move.x * 4.0, minf(1.0, delta * 6.0))
	velocity.z = lerpf(velocity.z, move.z * 4.0, minf(1.0, delta * 6.0))
	velocity.y -= 22.0 * delta
	_slide()
	model.play(anim, k)
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-facing.x, -facing.z), minf(1.0, delta * 6.0))
