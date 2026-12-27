class_name Enemy
extends CharacterBody3D
## Ground and drone enemies. Origin at the middle of the body.

enum E { IDLE, CHASE, WINDUP, STRIKE, STAGGER, BOUND, THROWN, SUSPENDED, DEAD, DOWNED }

const KINDS := {
	"thug": {"hp": 40.0, "speed": 4.6, "dmg": 9.0, "range": 1.7, "windup": 0.5, "cloth": "thug", "bulk": 1.0},
	"gunner": {"hp": 30.0, "speed": 3.6, "dmg": 10.0, "range": 16.0, "windup": 0.8, "cloth": "gunner", "bulk": 0.95},
	"brute": {"hp": 90.0, "speed": 3.2, "dmg": 18.0, "range": 2.1, "windup": 0.85, "cloth": "brute", "bulk": 1.45},
	"burner": {"hp": 45.0, "speed": 3.4, "dmg": 9.0, "range": 13.0, "windup": 0.9, "cloth": "burner", "bulk": 1.1},
	"broker": {"hp": 210.0, "speed": 3.8, "dmg": 13.0, "range": 14.0, "windup": 0.7, "cloth": "broker", "bulk": 1.35},
	"amphi": {"hp": 55.0, "speed": 5.6, "dmg": 11.0, "range": 1.8, "windup": 0.45, "cloth": "amphi", "bulk": 1.05},
	"serpent": {"hp": 380.0, "speed": 5.5, "dmg": 14.0, "range": 2.6, "windup": 0.6, "cloth": "serpent", "bulk": 1.35},
	"mantid": {"hp": 46.0, "speed": 4.6, "dmg": 10.0, "range": 1.9, "windup": 0.5, "cloth": "mantid", "bulk": 0.92},
	"image": {"hp": 24.0, "speed": 3.6, "dmg": 8.0, "range": 2.2, "windup": 0.8, "cloth": "image", "bulk": 1.2},
	"mantis": {"hp": 420.0, "speed": 5.0, "dmg": 15.0, "range": 3.2, "windup": 0.6, "cloth": "mantis", "bulk": 1.2},
	"hollow": {"hp": 400.0, "speed": 6.5, "dmg": 13.0, "range": 2.0, "windup": 0.5, "cloth": "hollow", "bulk": 1.04},
	"sentinel": {"hp": 60.0, "speed": 3.4, "dmg": 12.0, "range": 1.9, "windup": 0.6, "cloth": "sentinel", "bulk": 1.18},
	"aion": {"hp": 520.0, "speed": 4.0, "dmg": 16.0, "range": 4.0, "windup": 0.8, "cloth": "aion", "bulk": 1.4},
	"cube": {"hp": 600.0, "speed": 0.0, "dmg": 14.0, "range": 20.0, "windup": 0.8},
	"drone": {"hp": 28.0, "speed": 5.0, "dmg": 8.0, "range": 12.0, "windup": 0.7},
	"jackal": {"hp": 320.0, "speed": 5.0, "dmg": 16.0, "range": 2.4, "windup": 0.7, "cloth": "jackal", "bulk": 1.5},
}

var kind := "thug"
var level: Level
var model: Humanoid
var drone_body: Node3D
var rotors: Array = []
var state: int = E.IDLE
var hp := 40.0
var max_hp := 40.0
var spec: Dictionary
var aware := false
var facing := Vector3(0, 0, 1)
var timer := 0.0
var cooldown := 1.0
var girth := 0.0
var home := Vector3.ZERO
var strafe := 1.0
var strand := Fx.Strand.new()
var hang_at := Vector3.ZERO
var bar: MeshInstance3D
## Lookouts walk these points and watch a cone ahead.
var patrol: Array = []
var patrol_i := 0
var sight := 16.0
var sight_dot := 0.35
var cone: MeshInstance3D
## Something this foe is here to destroy instead of Moshe.
var prey: Node3D

func _ready() -> void:
	add_to_group("enemy")
	spec = KINDS[kind]
	max_hp = spec.hp * Game.health_scale()
	hp = max_hp
	collision_layer = 4
	collision_mask = 1 | 4
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.7
	shape.shape = cap
	add_child(shape)
	if kind == "drone":
		drone_body = Node3D.new()
		add_child(drone_body)
		rotors = Props.drone(drone_body)
	elif kind != "cube":
		model = Humanoid.new().build(spec.cloth, spec.bulk)
		model.position.y = -0.85
		if kind == "brute":
			model.scale = Vector3.ONE * 1.12
			girth = 0.3
		if kind == "broker":
			model.scale = Vector3.ONE * 1.15
			girth = 0.3
		if kind in ["mantis", "image"]:
			model.scale = Vector3.ONE * 1.4
			girth = 0.45
		if kind == "aion":
			model.scale = Vector3.ONE * 1.8
			girth = 0.8
		if kind == "serpent":
			model.scale = Vector3.ONE * 1.35
			girth = 0.45
		if kind == "jackal":
			model.scale = Vector3.ONE * 1.3
			girth = 0.5
		add_child(model)
	add_child(strand)
	strand.visible = false
	home = position
	strafe = 1.0 if randf() > 0.5 else -1.0
	cooldown = randf_range(0.4, 1.6)

func is_dead() -> bool:
	return state == E.DEAD

func is_bound() -> bool:
	return state == E.BOUND

func alert() -> void:
	if aware or is_dead():
		return
	aware = true
	state = E.CHASE
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != self and e.global_position.distance_to(global_position) < 9.0:
			e.call_deferred("alert")

func _sees_player() -> bool:
	var p := level.player
	var rel := p.global_position - global_position
	if rel.length() > sight or absf(rel.y) > 6.0:
		return false
	# Sneaking up from behind works; sprinting is heard.
	var noisy := Vector2(p.velocity.x, p.velocity.z).length() > 10.0
	if rel.slide(Vector3.UP).normalized().dot(facing) < sight_dot and not (noisy and rel.length() < 7.0):
		return false
	return p.ray(global_position + Vector3(0, 0.6, 0), p.global_position).is_empty()

func _can_step(dir: Vector3) -> bool:
	var from := global_position + dir * 0.8
	return not level.player.ray(from, from + Vector3.DOWN * 2.2).is_empty()

func _physics_process(delta: float) -> void:
	if level.player == null:
		return
	var k := level.foe_time()
	delta *= k
	cooldown = maxf(0.0, cooldown - delta)
	var p := level.player
	var rel := mark().global_position - global_position
	var flat := rel.slide(Vector3.UP)
	var move := Vector3.ZERO
	var anim := "idle"
	match state:
		E.IDLE:
			if (kind == "drone" and patrol.is_empty()) or prey or _sees_player():
				if rel.length() < 60.0 if prey else rel.length() < 20.0:
					alert()
			elif not patrol.is_empty():
				var goal: Vector3 = patrol[patrol_i]
				var to := (goal - global_position).slide(Vector3.UP)
				if to.length() < 0.5:
					patrol_i = (patrol_i + 1) % patrol.size()
				else:
					facing = facing.slerp(to.normalized(), minf(1.0, delta * 5.0)).normalized()
					move = facing * 0.32
					anim = "walk"
			else:
				timer -= delta
				if timer <= 0.0:
					timer = randf_range(2.0, 4.0)
					facing = facing.rotated(Vector3.UP, randf_range(-1.6, 1.6)).normalized()
		E.CHASE:
			facing = flat.normalized() if flat.length() > 0.1 else facing
			var ranged: bool = spec.range > 5.0
			if ranged:
				if flat.length() > spec.range * 0.8:
					move = facing
				elif flat.length() < 5.0:
					move = -facing
				else:
					move = facing.cross(Vector3.UP) * strafe * 0.5
			elif flat.length() > spec.range * 0.8:
				move = facing
			elif flat.length() < 3.0:
				anim = "ready"
			if kind == "amphi" and cooldown <= 0.0 and flat.length() > 3.5 and flat.length() < 9.0 and is_on_floor():
				velocity = flat.normalized() * 11.0 + Vector3(0, 7.0, 0)
				state = E.STRIKE
				timer = 0.55
				cooldown = 1.0
				p.danger = maxf(p.danger, 0.4)
				Sfx.play("alien", 1.8)
			elif cooldown <= 0.0 and flat.length() < spec.range and absf(rel.y) < 3.0 and p.state != Player.S.DEAD and _turn_free():
				if not ranged or p.ray(global_position + Vector3(0, 0.4, 0), mark().global_position + Vector3(0, 0.6, 0)).is_empty():
					state = E.WINDUP
					timer = spec.windup
					p.danger = maxf(p.danger, spec.windup)
					Sfx.play("danger")
			if move.length() > 0.1:
				anim = "run" if move.length() > 0.6 else "walk"
		E.WINDUP:
			facing = flat.normalized() if flat.length() > 0.1 else facing
			timer -= delta
			anim = "aim" if spec.range > 5.0 else "windup"
			if timer <= 0.0:
				state = E.STRIKE
				timer = 0.25
				_do_attack()
		E.STRIKE:
			timer -= delta
			anim = "aim" if spec.range > 5.0 else "punch1"
			if kind == "amphi" and not is_on_floor():
				anim = "airkick"
				move = facing * 2.0
				if flat.length() < 1.4 and timer > 0.0 and mark() == p:
					p.damage(spec.dmg, global_position)
			if timer <= 0.0:
				state = E.CHASE
				cooldown = randf_range(1.0, 2.2)
		E.STAGGER:
			timer -= delta
			anim = "hurt"
			if timer <= 0.0:
				state = E.CHASE
		E.DOWNED:
			# On their back, then up again.
			timer -= delta
			anim = "ko" if timer > 0.45 else "getup"
			if timer <= 0.0:
				state = E.CHASE
				cooldown = 0.5
		E.BOUND:
			timer -= delta
			anim = "bound"
			if timer <= 0.0:
				state = E.CHASE
				strand.visible = false
		E.THROWN:
			anim = "down"
			timer -= delta
			if (is_on_floor() and timer < 0.0) or timer < -2.0:
				hit(18.0, Vector3.ZERO, false)
				if not is_dead():
					state = E.STAGGER
					timer = 0.8
		E.SUSPENDED:
			anim = "bound"
			global_position = global_position.lerp(hang_at, delta * 5.0)
			strand.draw(global_position + Vector3(0, 0.8, 0), hang_at + Vector3(0, 2.5, 0))
			if model:
				model.play(anim, 0.3)
				model.rotation.x = PI
				model.position.y = 0.85
			return
		E.DEAD:
			anim = "ko"
			timer -= delta
			if timer <= 0.0:
				queue_free()
				return
	_extra(delta)
	if cone:
		cone.visible = not aware and state == E.IDLE
		cone.rotation.y = atan2(-facing.x, -facing.z)
	if state == E.BOUND:
		strand.draw(global_position + Vector3(0.45, -0.1, 0), global_position + Vector3(-0.45, 0.25, 0), -0.3)
	_move(move, delta)
	if model:
		model.play(anim, level.foe_time())
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-facing.x, -facing.z), minf(1.0, delta * 12.0))
	else:
		drone_body.rotation.y = atan2(-facing.x, -facing.z)
		drone_body.position.y = sin(Time.get_ticks_msec() * 0.005) * 0.12
		drone_body.rotation.x = lerpf(drone_body.rotation.x, -0.25 if move.length() > 0.1 else 0.0, delta * 4.0)
		for r in rotors:
			(r as Node3D).rotate_y(delta * (3.0 if state == E.BOUND else 34.0))
	if global_position.y < level.kill_y:
		die()

func _turn_free() -> bool:
	# Only two enemies may attack at once, so fights stay readable.
	var n := 0
	for x in get_tree().get_nodes_in_group("enemy"):
		if (x as Enemy).state == E.WINDUP:
			n += 1
	return n < 2

func _extra(_delta: float) -> void:
	pass

func _move(move: Vector3, delta: float) -> void:
	var flying := kind == "drone" and state in [E.IDLE, E.CHASE, E.WINDUP, E.STRIKE]
	if flying:
		var goal_y := level.player.global_position.y + 1.8 if aware else home.y
		velocity = velocity.lerp(move * spec.speed + Vector3(0, clampf(goal_y - global_position.y, -3.0, 3.0), 0), delta * 4.0)
	else:
		if state == E.THROWN:
			velocity.y -= 22.0 * delta
		else:
			if move.length() > 0.05 and not _can_step(move.normalized()):
				strafe = -strafe
				move = Vector3.ZERO
			var want: Vector3 = move * float(spec.speed)
			var grip := 2.5 if state in [E.STAGGER, E.DEAD, E.DOWNED] else 14.0
			velocity.x = lerpf(velocity.x, want.x, minf(1.0, delta * grip))
			velocity.z = lerpf(velocity.z, want.z, minf(1.0, delta * grip))
			velocity.y -= 22.0 * delta
	_slide()

## Moves at the pace of the level's focus time.
func _slide() -> void:
	var k := level.foe_time()
	velocity *= k
	move_and_slide()
	velocity /= k

## Bosses cannot be taken down, thrown or suspended.
func is_boss() -> bool:
	return kind in ["jackal", "serpent", "mantis", "hollow", "aion", "cube"]

## Overridden by bosses so that a late dodge can be judged.
func about_to_strike(_distance: float) -> bool:
	return false

## Who this foe is attacking: its prey, unless Moshe gets close.
func mark() -> Node3D:
	if is_instance_valid(prey) and level.player.global_position.distance_to(global_position) > 5.0:
		return prey
	return level.player

func _do_attack() -> void:
	var p := level.player
	var target := mark()
	var goal := target.global_position + (Vector3(0, 0.9, 0) if target != p else Vector3.ZERO)
	if kind == "burner":
		# A firebomb, lobbed to land where the target stands.
		var b := Projectile.new()
		b.level = level
		b.dmg = spec.dmg
		b.bomb = true
		var from := global_position + Vector3(0, 0.6, 0)
		var time := clampf(from.distance_to(goal) / 12.0, 0.5, 1.2)
		b.velocity = (goal - from) / time + Vector3(0, 0.5 * Projectile.DROP * time, 0)
		b.life = 3.0
		level.add_child(b)
		b.global_position = from
		Sfx.play("whoosh", 0.8)
	elif spec.range > 5.0:
		var aim := (goal + (p.velocity * 0.1 if target == p else Vector3.ZERO) - global_position).normalized()
		var spread := [-0.12, 0.0, 0.12] if kind == "broker" else [0.0]
		for off in spread:
			var b := Projectile.new()
			b.level = level
			b.dmg = spec.dmg
			b.velocity = aim.rotated(Vector3.UP, off) * 19.0
			level.add_child(b)
			b.global_position = global_position + Vector3(0, 0.3, 0) + aim * 0.7
		Sfx.play("gun")
	else:
		var rel := goal - global_position
		if rel.slide(Vector3.UP).length() < spec.range + 0.5 and absf(rel.y) < 2.2:
			if target == p:
				p.damage(spec.dmg, global_position)
			else:
				target.call("hit", spec.dmg)
		Sfx.play("whoosh", 1.2)

## Gives a lookout a beat to walk and a cone of sight drawn on the ground.
func keep_watch(points: Array) -> void:
	patrol = points
	sight = 10.0
	sight_dot = 0.55
	facing = ((points[0] as Vector3) - position).slide(Vector3.UP).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := acos(sight_dot)
	for i in 10:
		var a0 := -half + i * half / 5.0
		var a1 := -half + (i + 1) * half / 5.0
		for v in [Vector3.ZERO, Vector3(sin(a0), 0, -cos(a0)) * sight, Vector3(sin(a1), 0, -cos(a1)) * sight]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2.ZERO)
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	cone = MeshKit.inst(st.commit(), Mats.get_mat("white", false, Color(1.0, 0.75, 0.15, 0.3), 0.6), Vector3(0, -0.8, 0), self)

func hit(dmg: float, knock: Vector3, heavy: bool) -> void:
	if is_dead() or state == E.SUSPENDED:
		return
	var unaware := not aware
	# A sentinel's plate turns blows from the front, unless it is tied.
	if kind == "sentinel" and aware and state != E.BOUND and knock.length() > 0.1 and knock.normalized().dot(facing) < -0.45:
		dmg *= 0.2
		level.player.toast("Its plate holds - get behind, or tie it")
		knock *= 0.2
		heavy = false
	alert()
	hp -= dmg * (2.0 if unaware else 1.0)
	_impact(heavy)
	if hp <= 0.0:
		velocity = knock * 1.4 + Vector3(0, 4, 0)
		die()
		return
	# Brutes shrug off light blows unless restrained.
	if kind in ["brute", "broker"] and not heavy and state != E.BOUND:
		return
	if state == E.BOUND:
		velocity += knock * 0.3
		return
	if kind == "mantid" and not heavy and randf() < 0.3 and level.player.ray(global_position, global_position - knock.normalized() * 3.0).is_empty():
		var back: Vector3 = level.player.global_position - level.player.facing * 2.2
		back.y = global_position.y
		if not level.player.ray(back, back + Vector3.DOWN * 2.0).is_empty():
			Fx.burst(level, global_position, Color(0.8, 0.4, 1.0), 10, 3.0)
			global_position = back
			Sfx.play("alien", 2.0)
			return
	velocity = knock + Vector3(0, 3.0 if heavy else 0.5, 0)
	if heavy and not kind in ["drone", "brute", "broker"]:
		# Heavy blows put ordinary fighters on their backs.
		state = E.DOWNED
		timer = 1.35
		facing = -knock.slide(Vector3.UP).normalized() if knock.length() > 0.5 else facing
		if model:
			model.play("hurt")
	else:
		state = E.STAGGER
		timer = 0.7 if heavy else 0.4
		if model:
			# Restart the flinch even if already reeling.
			model.play("idle")

## The white blink, the freeze and the star that sell a hit.
func _impact(heavy: bool) -> void:
	Fx.impact(level, global_position + Vector3(0, 0.5, 0), 1.4 if heavy else 0.8)
	Fx.burst(level, global_position + Vector3(0, 0.4, 0), Color(1, 0.95, 0.7), 4, 3.0, 0.1, 0.2)
	if model:
		model.flash()
		model.freeze_t = 0.1 if heavy else 0.06

## Sent into the air by an uppercut.
func launch() -> void:
	if is_dead() or state == E.SUSPENDED or kind in ["brute", "broker"]:
		return
	velocity = Vector3(0, 10.0, 0)
	state = E.DOWNED
	timer = 1.7

func bind() -> void:
	if is_dead() or state == E.SUSPENDED:
		return
	alert()
	Sfx.play("web", 0.7)
	state = E.BOUND
	timer = 2.0 if kind in ["brute", "broker"] else 4.0
	velocity = Vector3.ZERO
	strand.visible = true

func yanked(p: Player) -> void:
	if is_dead() or state == E.SUSPENDED:
		return
	alert()
	var rel := p.global_position - global_position
	if kind in ["brute", "broker"] and state != E.BOUND:
		hit(4.0, Vector3.ZERO, true)
		return
	velocity = rel.slide(Vector3.UP) * 2.4 + Vector3(0, 5.0 + rel.y * 1.5, 0)
	state = E.THROWN if kind == "drone" else E.STAGGER
	timer = 0.3 if kind == "drone" else 0.9
	if kind == "drone":
		strand.visible = false

func thrown(v: Vector3) -> void:
	alert()
	strand.visible = false
	velocity = v
	state = E.THROWN
	timer = 0.3
	global_position.y += 0.2
	# A thrown body knocks down whoever it hits.
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		var rel := e.global_position - global_position
		if e != self and not e.is_dead() and rel.length() < 6.0 and rel.normalized().dot(v.normalized()) > 0.6:
			e.hit(15.0, v * 0.5, true)

func suspend() -> void:
	hang_at = global_position + Vector3(0, 2.6, 0)
	state = E.SUSPENDED
	collision_layer = 0
	strand.visible = true
	_defeated()

func takedown() -> void:
	aware = true
	die()

func die() -> void:
	if state == E.DEAD:
		return
	state = E.DEAD
	timer = 1.6
	strand.visible = false
	collision_layer = 0
	collision_mask = 1
	if kind == "drone":
		Fx.burst(level, global_position, Color(1, 0.6, 0.2), 20, 6.0, 0.22, 0.6)
		Sfx.play("boom", 1.5)
		timer = 0.05
	_defeated()

## Removes the enemy from the counts objectives look at.
func _defeated() -> void:
	if level and is_in_group("enemy"):
		level.defeated(global_position)
	for g in get_groups():
		if not str(g).begins_with("_"):
			remove_from_group(g)
