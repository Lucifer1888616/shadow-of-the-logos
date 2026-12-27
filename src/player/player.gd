class_name Player
extends CharacterBody3D
## Moshe Reed. The body origin is at the middle of the capsule.

enum S { GROUND, AIR, SWING, WALL, CEILING, ZIP, ACT, DODGE, HURT, DEAD, MANTLE }

signal died
signal message(text: String)

const HALF := 0.85
const RADIUS := 0.34
const GRAVITY := 22.0
const RUN := 8.5
const SPRINT := 12.5
const JUMP := 10.5

var level: Level
var model: Humanoid
var rig: CameraRig
var strand := Fx.Strand.new()
var strand2 := Fx.Strand.new()
var shadow: MeshInstance3D
var barrier: MeshInstance3D

var state: int = S.AIR
var hp := 100.0
var max_hp := 100.0
var energy := 100.0
var facing := Vector3(0, 0, -1)
var normal := Vector3.UP
var anchor := Vector3.ZERO
var rope := 0.0
var swing_hand := false
var zip_to := Vector3.ZERO
var zip_normal := Vector3.UP
var zip_time := 0.0
var lock_target: Enemy
var coyote := 0.0
var invuln := 0.0
var barrier_t := 0.0
var danger := 0.0
var swing_cool := 0.0
var cling_cool := 0.0
var act := ""
var act_t := 0.0
var act_len := 0.0
var act_hit_at := 0.0
var act_done := false
var combo := 0
var combo_t := 0.0
var queued := ""
var counter_t := 0.0
var step_t := 0.0
var controls_enabled := true
## Movement feel: buffered jump, jump cut, landing, somersaults, ledge climbs.
var buffer_t := 0.0
var jumping := false
var land_t := 0.0
var roll_t := 0.0
var flip_t := 0.0
var ascend_t := 0.0
var attach_t := 0.0
var mantle_t := 0.0
var mantle_from := Vector3.ZERO
var mantle_to := Vector3.ZERO
var turn_lean := 0.0
var swing_phase := 0.0
## Hit chain, the Seven Leaves charge and mission statistics.
var chain := 0
var chain_t := 0.0
var best_chain := 0
var bloom := 0.0
var hurt_total := 0.0
var zip_foe: Enemy
var reticle := Vector3.INF
var _reticle_t := 0.0
## False until the relic is touched in mission 1.
var has_filament := true
var strand_t := 0.0
var strand_end := Vector3.ZERO
var prompt := ""
## Counts of moves performed, used by tutorial objectives and tests.
var stats := {}

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.3
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = HALF * 2.0
	shape.shape = cap
	add_child(shape)
	set_costume(Game.progress.costume)
	add_child(strand)
	add_child(strand2)
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	q.orientation = PlaneMesh.FACE_Y
	shadow = MeshKit.inst(q, Mats.get_mat("white", false, Color(0, 0, 0, 0.55)), Vector3.ZERO, self)
	shadow.top_level = true
	barrier = MeshKit.inst(MeshKit.prism(Vector2(1.1, 1.1), Vector2(1.1, 1.1), 2.1, 8, false),
		Mats.get_mat("white", false, Color(0.22, 0.55, 0.12, 0.45)), Vector3(0, 1.1, 0), self)
	barrier.visible = false

func set_costume(id: String) -> void:
	if model:
		model.queue_free()
	model = Humanoid.new().build(id, 1.04)
	model.position.y = -HALF
	model.brighten(1.0 if id == "suit_kemetic" else 1.3)
	add_child(model)

func toast(text: String) -> void:
	message.emit(text)

func note(what: String) -> void:
	stats[what] = stats.get(what, 0) + 1

func ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(q)

func teleport(pos: Vector3, yaw := 0.0) -> void:
	global_position = pos + Vector3(0, HALF, 0)
	velocity = Vector3.ZERO
	state = S.AIR
	normal = Vector3.UP
	facing = Vector3(-sin(yaw), 0, -cos(yaw))
	lock_target = null
	if rig:
		rig.yaw = yaw
		rig.pitch = -0.25
		rig.snap()

# --- input helpers ------------------------------------------------------------

func wish() -> Vector3:
	if not controls_enabled:
		return Vector3.ZERO
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var f := rig.forward()
	var r := Vector3(-f.z, 0, f.x)
	return (r * v.x - f * v.y).limit_length(1.0)

func pressed(a: String) -> bool:
	return controls_enabled and Input.is_action_just_pressed(a)

func held(a: String) -> bool:
	return controls_enabled and Input.is_action_pressed(a)

# --- main loop ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	invuln = maxf(0.0, invuln - delta)
	coyote = maxf(0.0, coyote - delta)
	combo_t = maxf(0.0, combo_t - delta)
	counter_t = maxf(0.0, counter_t - delta)
	swing_cool = maxf(0.0, swing_cool - delta)
	cling_cool = maxf(0.0, cling_cool - delta)
	strand_t = maxf(0.0, strand_t - delta)
	buffer_t = 0.13 if pressed("jump") else maxf(0.0, buffer_t - delta)
	land_t = maxf(0.0, land_t - delta)
	roll_t = maxf(0.0, roll_t - delta)
	flip_t = maxf(0.0, flip_t - delta)
	attach_t += delta
	chain_t = maxf(0.0, chain_t - delta)
	if chain_t <= 0.0:
		chain = 0
	_reticle_t -= delta
	if _reticle_t <= 0.0:
		_reticle_t = 0.1
		_aim_reticle()
	if combo_t <= 0.0:
		combo = 0
	energy = minf(100.0, energy + delta * (16.0 if state in [S.GROUND, S.WALL, S.CEILING] else 7.0))
	if barrier_t > 0.0:
		barrier_t -= delta
		barrier.visible = true
		barrier.rotate_y(delta * 5.0)
	else:
		barrier.visible = false
	if state != S.DEAD:
		_common_actions()
	match state:
		S.GROUND: _ground(delta)
		S.AIR: _air(delta)
		S.SWING: _swing(delta)
		S.WALL: _wall(delta)
		S.CEILING: _ceiling(delta)
		S.ZIP: _zip(delta)
		S.MANTLE: _mantle(delta)
		S.ACT: _act(delta)
		S.DODGE: _dodge(delta)
		S.HURT: _hurt(delta)
		S.DEAD:
			velocity.y -= GRAVITY * delta
			velocity.x *= 0.9
			velocity.z *= 0.9
			move_and_slide()
	if global_position.y < level.kill_y and state != S.DEAD:
		level.fell(self)
	_visuals(delta)

func _common_actions() -> void:
	if is_instance_valid(lock_target) and (lock_target.is_dead() or lock_target.global_position.distance_to(global_position) > 30.0):
		lock_target = null
	if pressed("lock"):
		lock_target = null if is_instance_valid(lock_target) else nearest_enemy(25.0, rig.aim_dir(), 0.2)
	if state in [S.HURT, S.DODGE, S.MANTLE]:
		return
	if pressed("shot"):
		shoot()
	if pressed("yank"):
		yank()
	if pressed("zip"):
		var foe := dash_target()
		if foe:
			rope_dash(foe)
		else:
			start_zip()
	if pressed("special"):
		seven_leaves()
	if pressed("barrier") and has_filament and energy >= 35.0 and barrier_t <= 0.0:
		energy -= 35.0
		barrier_t = 3.0
		Sfx.play("web", 0.6)
		note("barrier")
	if pressed("dodge"):
		if state in [S.WALL, S.CEILING]:
			state = S.AIR
			cling_cool = 0.35
			velocity = normal * 3.0
		elif state in [S.GROUND, S.ACT, S.AIR]:
			start_dodge()

## Turns the body towards a direction instead of snapping.
func turn_to(dir: Vector3, rate: float, delta: float) -> void:
	var from := atan2(-facing.x, -facing.z)
	var to := atan2(-dir.x, -dir.z)
	var next := rotate_toward(from, to, rate * delta)
	turn_lean = lerpf(turn_lean, clampf(angle_difference(from, to) * 1.4, -1.0, 1.0), minf(1.0, delta * 8.0))
	facing = Vector3(-sin(next), 0, -cos(next))

func _ground(delta: float) -> void:
	var w := wish()
	var top := SPRINT if held("sprint") else RUN
	var hv := Vector3(velocity.x, 0, velocity.z)
	# Quick to start, quicker to stop or reverse.
	var rate := 75.0 if w.length() < 0.1 or hv.dot(w) < 0.0 else 48.0
	hv = hv.move_toward(w * top, rate * delta)
	velocity = Vector3(hv.x, -1.0, hv.z)
	if w.length() > 0.1:
		turn_to(w.normalized(), 15.0, delta)
	else:
		turn_lean = move_toward(turn_lean, 0.0, delta * 5.0)
	move_and_slide()
	if is_on_floor():
		coyote = 0.12
	elif coyote <= 0.0:
		state = S.AIR
		velocity.y = 0.0
	if buffer_t > 0.0:
		jump()
	elif pressed("light"):
		attack("light")
	elif pressed("heavy"):
		attack("heavy")
	elif pressed("interact"):
		interact()
	elif pressed("swing"):
		# A hop straight into a swing.
		velocity.y = JUMP
		state = S.AIR
		coyote = 0.0
		if not start_swing():
			note("jump")
	elif is_on_wall() and w.length() > 0.4 and held("sprint"):
		try_cling(w)

func jump() -> void:
	velocity.y = JUMP * (1.25 if held("sprint") else 1.0)
	coyote = 0.0
	buffer_t = 0.0
	land_t = 0.0
	roll_t = 0.0
	jumping = true
	state = S.AIR
	Sfx.play("jump")
	note("jump")

func _air(delta: float) -> void:
	var w := wish()
	var hv := Vector3(velocity.x, 0, velocity.z)
	var cap := maxf(hv.length(), RUN * 1.15)
	hv = (hv + w * 26.0 * delta).limit_length(cap)
	velocity.x = hv.x
	velocity.z = hv.z
	# Releasing early makes a shorter hop.
	if jumping and velocity.y > 3.0 and not held("jump"):
		velocity.y *= 0.55
		jumping = false
	if velocity.y <= 0.0:
		jumping = false
	# A little hang at the top, then a heavier drop.
	var g := GRAVITY
	if absf(velocity.y) < 2.5 and held("jump"):
		g *= 0.7
	elif velocity.y < 0.0:
		g *= 1.12
	velocity.y = maxf(velocity.y - g * delta, -16.0 if held("jump") else -34.0)
	if w.length() > 0.1:
		turn_to(w.normalized(), 9.0, delta)
	var fall := velocity.y
	move_and_slide()
	if is_on_floor():
		_touch_down(fall, w)
		return
	if pressed("jump") and coyote > 0.0:
		jump()
	elif pressed("swing") or (held("swing") and velocity.y < 1.0 and swing_cool <= 0.0):
		start_swing()
	elif pressed("light"):
		attack("air")
	elif pressed("heavy"):
		attack("slam")
	elif pressed("interact"):
		interact()
	elif cling_cool <= 0.0:
		if w.length() > 0.3 and try_cling(w):
			return
		if is_on_ceiling() and held("jump"):
			var up := ray(global_position, global_position + Vector3.UP * (HALF + 0.4))
			if up:
				attach_ceiling(up)

func _touch_down(fall: float, w: Vector3) -> void:
	state = S.GROUND
	jumping = false
	flip_t = 0.0
	if fall > -9.0:
		return
	Sfx.play("land")
	var feet := global_position + Vector3(0, -HALF, 0)
	Fx.burst(level, feet, Color(0.6, 0.55, 0.5), 8 if fall > -18.0 else 16, 2.5)
	if fall < -18.0 and w.length() > 0.3:
		# Carry a hard landing into a shoulder roll.
		roll_t = 0.42
		note("roll")
	else:
		land_t = 0.26
		if fall < -18.0:
			velocity.x *= 0.3
			velocity.z *= 0.3
			rig.shake = 0.5

# --- walls and ceilings ---------------------------------------------------------

func try_cling(dir: Vector3) -> bool:
	var d := dir.normalized()
	var hit := ray(global_position, global_position + d * (RADIUS + 0.45))
	if not hit or absf(hit.normal.y) > 0.3 or d.dot(-hit.normal) < 0.5:
		return false
	attach_wall(hit.normal, hit.position)
	return true

func attach_wall(n: Vector3, at: Vector3) -> void:
	normal = Vector3(n.x, 0, n.z).normalized()
	if state != S.WALL:
		attach_t = 0.0
	jumping = false
	flip_t = 0.0
	ascend_t = 0.0
	state = S.WALL
	velocity = Vector3.ZERO
	global_position = Vector3(at.x, global_position.y, at.z) + normal * (RADIUS + 0.04)
	note("wall")

func attach_ceiling(hit: Dictionary) -> void:
	normal = Vector3.DOWN
	state = S.CEILING
	velocity = Vector3.ZERO
	global_position.y = hit.position.y - HALF - 0.02
	note("ceiling")

func _wall(delta: float) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if controls_enabled else Vector2.ZERO
	var up := Vector3.UP
	var right := up.cross(normal)
	# Keep left and right matching what the camera sees.
	if right.dot(rig.cam.global_transform.basis.x) < -0.3:
		right = -right
	var run := held("sprint")
	var spd := 13.0 if run else 5.0
	var move := (up * -v.y + right * v.x).limit_length(1.0)
	if run:
		note("wallrun")
	velocity = velocity.slide(normal).move_toward(move * spd, 70.0 * delta) - normal * 1.0
	if ascend_t > 0.0:
		ascend_t -= delta
		velocity = up * 18.0 - normal * 1.0
	if pressed("jump"):
		if v.y < -0.4 and not run:
			# Rapid ascent: a burst up the wall.
			ascend()
		else:
			velocity = normal * 9.0 + up * 9.0 + right * v.x * 5.0
			facing = normal
			state = S.AIR
			jumping = false
			flip_t = 0.5
			cling_cool = 0.3
			note("walljump")
			Sfx.play("jump")
		return
	if held("swing") and pressed("swing"):
		velocity = normal * 8.0 + up * 6.0
		state = S.AIR
		cling_cool = 0.4
		start_swing()
		return
	if pressed("light"):
		velocity = normal * 7.0 + up * 2.0
		facing = normal
		state = S.AIR
		cling_cool = 0.4
		attack("air")
		return
	var chest := global_position
	# Inner corner or overhang ahead.
	if move.length() > 0.2:
		var m := move.normalized()
		var reach := HALF if absf(m.y) > 0.7 else RADIUS
		var ahead := ray(chest, chest + m * (reach + 0.25))
		if ahead:
			if ahead.normal.y < -0.7:
				attach_ceiling(ahead)
				return
			if absf(ahead.normal.y) < 0.3:
				attach_wall(ahead.normal, ahead.position)
				return
	move_and_slide()
	if is_on_floor() and v.y > 0.3:
		state = S.GROUND
		facing = -normal
		return
	var hit := ray(global_position, global_position - normal * 1.0)
	if hit and absf(hit.normal.y) < 0.3:
		global_position += normal * (RADIUS + 0.04 - (global_position - hit.position).dot(normal))
		# Ledge: nothing at head height while climbing.
		if move.y > 0.3 and not ray(global_position + up * 0.7, global_position + up * 0.7 - normal * 1.0):
			if vault():
				return
	else:
		if move.y > 0.1 and vault():
			return
		# Outer corner: look back for the adjoining face.
		if move.length() > 0.2:
			var m := move.normalized()
			var from := global_position - normal * 0.8 + m * 0.2
			var side := ray(from, from - m * 1.4)
			if side and absf(side.normal.y) < 0.3:
				attach_wall(side.normal, side.position)
				return
		state = S.AIR
		velocity = move * spd
		cling_cool = 0.2

## A burst straight up the wall.
func ascend() -> void:
	note("ascend")
	Sfx.play("jump", 1.2)
	ascend_t = 0.22

func vault() -> bool:
	var probe := global_position - normal * (RADIUS + 0.45) + Vector3(0, 2.2, 0)
	var top := ray(probe, probe + Vector3(0, -3.4, 0))
	if not top or top.normal.y < 0.7:
		return false
	mantle_from = global_position
	mantle_to = top.position + Vector3(0, HALF + 0.05, 0)
	mantle_t = 0.0
	ascend_t = 0.0
	facing = -normal
	velocity = Vector3.ZERO
	state = S.MANTLE
	note("vault")
	Sfx.play("jump", 0.9)
	return true

## Hauls the body over a ledge: up first, then forward.
func _mantle(delta: float) -> void:
	mantle_t += delta / 0.3
	var k := clampf(mantle_t, 0.0, 1.0)
	var rise := sin(minf(k / 0.7, 1.0) * PI * 0.5)
	var over := smoothstep(0.35, 1.0, k)
	global_position = Vector3(
		lerpf(mantle_from.x, mantle_to.x, over),
		lerpf(mantle_from.y, mantle_to.y, rise),
		lerpf(mantle_from.z, mantle_to.z, over))
	if k >= 1.0:
		velocity = -normal * 3.0
		state = S.GROUND
		if buffer_t > 0.0:
			jump()

func _ceiling(delta: float) -> void:
	var w := wish()
	var spd := 7.0 if held("sprint") else 4.0
	velocity = w * spd + Vector3.UP * 1.0
	if w.length() > 0.1:
		facing = w.normalized()
	if pressed("jump") or pressed("light"):
		state = S.AIR
		cling_cool = 0.4
		velocity = Vector3(w.x * 6.0, -2.0, w.z * 6.0)
		if Input.is_action_pressed("light"):
			attack("slam")
		return
	move_and_slide()
	var hit := ray(global_position, global_position + Vector3.UP * (HALF + 0.5))
	if not hit:
		state = S.AIR
		cling_cool = 0.2
	else:
		global_position.y = hit.position.y - HALF - 0.02

# --- swinging -------------------------------------------------------------------

## Marks what a zip would catch.
func _aim_reticle() -> void:
	reticle = Vector3.INF
	if not has_filament or energy < 10.0 or rig == null or state == S.DEAD:
		return
	var foe := dash_target()
	if foe:
		reticle = foe.global_position + Vector3(0, 0.4, 0)
		return
	var hit := aim_hit()
	if hit and hit.position.distance_to(global_position) > 4.0:
		reticle = hit.position

## The locked foe, or one squarely under the camera's aim.
func dash_target() -> Enemy:
	if is_instance_valid(lock_target) and not lock_target.is_dead():
		return lock_target if lock_target.global_position.distance_to(global_position) > 3.0 else null
	var best: Enemy = null
	var best_dot := 0.975
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e.is_dead():
			continue
		var rel := e.global_position - rig.cam.global_position
		var d := e.global_position.distance_to(global_position)
		var dot := rel.normalized().dot(rig.aim_dir())
		if dot > best_dot and d > 3.5 and d < 24.0 and ray(global_position, e.global_position).is_empty():
			best = e
			best_dot = dot
	return best

## Reels Ganja Man into a foe, boot first.
func rope_dash(foe: Enemy) -> bool:
	if not has_filament or energy < 12.0:
		return false
	energy -= 12.0
	zip_foe = foe
	zip_to = foe.global_position
	zip_normal = Vector3.UP
	zip_time = 0.0
	state = S.ZIP
	invuln = maxf(invuln, 0.5)
	Sfx.play("web", 1.4)
	note("dash")
	return true

func _dash(delta: float) -> void:
	zip_time += delta
	if not is_instance_valid(zip_foe) or zip_foe.is_dead() or zip_time > 1.2:
		zip_foe = null
		state = S.AIR
		return
	zip_to = zip_foe.global_position
	var to := zip_to - global_position
	facing = to.slide(Vector3.UP).normalized()
	velocity = to.normalized() * minf(34.0, 18.0 + zip_time * 90.0)
	move_and_slide()
	if to.length() < 1.6 + zip_foe.girth:
		zip_foe.hit(22.0, facing * 9.0, true)
		zip_foe = null
		_scored()
		model.freeze_t = 0.1
		rig.shake = 0.7
		Sfx.play("heavy")
		velocity = -facing * 4.0 + Vector3(0, 8.0, 0)
		flip_t = 0.55
		state = S.AIR

## Fills the Seven Leaves charge.
func gain(amount: float) -> void:
	bloom = minf(100.0, bloom + amount)

func _scored(hits := 1) -> void:
	chain += hits
	chain_t = 3.0
	best_chain = maxi(best_chain, chain)
	gain(5.0 * hits + minf(chain, 10) * 0.4)

## The goddess's seven arms: rope bursts out and ties everyone close by.
func seven_leaves() -> bool:
	if not has_filament or bloom < 100.0 or state in [S.HURT, S.DEAD, S.MANTLE]:
		return false
	bloom = 0.0
	invuln = 1.2
	var centre := global_position
	for i in 7:
		var dir := Vector3(sin(i * TAU / 7.0), 0.15, cos(i * TAU / 7.0))
		var arm := Fx.Strand.new()
		level.add_child(arm)
		arm.draw(centre, centre + dir * 9.0, -0.6)
		get_tree().create_timer(0.6, false).timeout.connect(arm.queue_free)
	Fx.burst(level, centre, Color(0.45, 0.95, 0.25), 45, 11.0, 0.07, 0.7, 1.0)
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if not e.is_dead() and e.global_position.distance_to(centre) < 11.0:
			e.hit(18.0, (e.global_position - centre).slide(Vector3.UP).normalized() * 3.0, false)
			e.bind()
	for n in get_tree().get_nodes_in_group("foe_shot"):
		n.queue_free()
	Hazards.douse_near(get_tree(), centre + Vector3(0, -HALF, 0), 11.0)
	_uncover(16.0)
	rig.shake = 1.0
	Sfx.play("boom", 1.3)
	Sfx.play("alien", 0.8)
	toast("SEVEN LEAVES")
	note("special")
	if state in [S.GROUND, S.ACT]:
		_begin("cast", 0.4, 9.0)
	return true

## Shows up anything hiding nearby.
func _uncover(reach: float) -> void:
	for n in get_tree().get_nodes_in_group("enemy"):
		if n is Serpent and (n as Serpent).global_position.distance_to(global_position) < reach:
			(n as Serpent).reveal()

## True when a blow or shot is about to land.
func in_peril() -> bool:
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		var d := e.global_position.distance_to(global_position)
		if e.state == Enemy.E.WINDUP and e.timer < 0.32 and d < float(e.spec.range) + 1.5:
			return true
		if e is Jackal and (e as Jackal).mode in ["charge", "swipe_up"] and d < 5.0:
			return true
		if e is Serpent and (e as Serpent).mode in ["lunge", "sweep_up"] and d < 5.0:
			return true
	for n in get_tree().get_nodes_in_group("foe_shot"):
		var b := n as Projectile
		var rel := global_position - b.global_position
		if rel.length() < 5.0 and b.velocity.normalized().dot(rel.normalized()) > 0.9:
			return true
	return false

## Looks for something real to attach to, ahead and above.
func find_anchor() -> Variant:
	var f := wish()
	if f.length() < 0.2:
		f = rig.forward()
	f = f.normalized()
	var best: Variant = null
	var best_score := -1e9
	for yaw in [0.0, -0.45, 0.45, -0.9, 0.9, -1.4, 1.4]:
		for pitch in [0.65, 0.95, 1.2, 0.4]:
			var d: Vector3 = f.rotated(Vector3.UP, yaw) * cos(pitch) + Vector3.UP * sin(pitch)
			var hit := ray(global_position, global_position + d * 42.0)
			if not hit:
				continue
			var rel: Vector3 = hit.position - global_position
			if rel.y < 3.5 or rel.length() < 6.0:
				continue
			var score: float = -absf(rel.length() - 20.0) - absf(yaw) * 9.0 - absf(pitch - 0.8) * 6.0
			if score > best_score:
				best_score = score
				best = hit.position
	return best

func start_swing() -> bool:
	if not has_filament or energy < 4.0 or swing_cool > 0.0:
		return false
	var a: Variant = find_anchor()
	if a == null:
		if not Game.settings.assisted_swing:
			return false
		var f := wish()
		if f.length() < 0.2:
			f = rig.forward()
		a = global_position + f.normalized() * 12.0 + Vector3(0, 17, 0)
	anchor = a
	rope = global_position.distance_to(anchor)
	energy -= 4.0
	swing_hand = not swing_hand
	attach_t = 0.0
	jumping = false
	flip_t = 0.0
	state = S.SWING
	var f := Vector3(anchor.x - global_position.x, 0, anchor.z - global_position.z).normalized()
	var hv := Vector3(velocity.x, 0, velocity.z)
	if hv.length() < 9.0:
		velocity += f * (9.0 - hv.length())
	Sfx.play("web")
	note("swing")
	return true

func _swing(delta: float) -> void:
	velocity.y -= GRAVITY * delta
	var w := wish()
	velocity += w * 13.0 * delta
	# Pumping: pushing along the swing near the bottom of the arc adds speed.
	var low := clampf((anchor - global_position).normalized().y, 0.0, 1.0)
	if w.length() > 0.2 and w.dot(velocity) > 0.0:
		velocity += velocity.normalized() * 7.0 * low * low * delta
	if Game.settings.assisted_swing:
		# Arcade help: a steady push along the direction of travel.
		var hv := Vector3(velocity.x, 0, velocity.z)
		if hv.length() < 17.0 and w.length() > 0.2:
			velocity += w.normalized() * 8.0 * delta
	velocity = velocity.limit_length(30.0)
	# Keep the feet out of the street.
	var floor_hit := ray(global_position, global_position + Vector3.DOWN * 40.0)
	if floor_hit and anchor.y > floor_hit.position.y:
		var max_len: float = maxf(4.0, anchor.y - floor_hit.position.y - HALF - 1.2)
		if rope > max_len:
			rope = move_toward(rope, max_len, 26.0 * delta)
	if held("jump"):
		rope = maxf(4.0, rope - 9.0 * delta)
	var to := global_position - anchor
	var dist := to.length()
	if dist > rope:
		var n := to / dist
		var out := velocity.dot(n)
		if out > 0.0:
			velocity -= n * out
		velocity -= n * (dist - rope) / delta * 0.35
	var hv := Vector3(velocity.x, 0, velocity.z)
	if hv.length() > 1.0:
		facing = hv.normalized()
	var toward := Vector3(anchor.x - global_position.x, 0, anchor.z - global_position.z)
	var ahead := Vector3(velocity.x, 0, velocity.z).normalized().dot(toward)
	swing_phase = clampf(-ahead / maxf(rope * 0.6, 1.0), -1.0, 1.0)
	move_and_slide()
	if is_on_floor():
		_touch_down(velocity.y, w)
		return
	if is_on_wall():
		var n := get_wall_normal()
		if absf(n.y) < 0.3:
			var hit := ray(global_position, global_position - n * 1.0)
			if hit:
				attach_wall(n, hit.position)
				return
	if pressed("light"):
		attack("air")
		return
	if pressed("heavy"):
		attack("slam")
		return
	var past_top := global_position.y > anchor.y - rope * 0.25 and velocity.y > 0.0
	if not held("swing") or past_top:
		state = S.AIR
		# Letting go on the way up throws you further.
		var rising := clampf(velocity.y / 12.0, 0.0, 1.0)
		velocity.y += 3.5 + rising * 3.0
		velocity.x *= 1.06 + rising * 0.08
		velocity.z *= 1.06 + rising * 0.08
		swing_cool = 0.22
		if rising > 0.35 and Vector2(velocity.x, velocity.z).length() > 11.0:
			flip_t = 0.55
			note("flip")

# --- zip, shot, yank ----------------------------------------------------------

func aim_hit(range_m := 45.0) -> Dictionary:
	var from := rig.cam.global_position
	var d := rig.aim_dir()
	var skip := from.distance_to(global_position)
	return ray(from + d * skip, from + d * (skip + range_m))

func start_zip(point: Variant = null, n := Vector3.UP) -> bool:
	if not has_filament or energy < 10.0:
		return false
	if point == null:
		var hit := aim_hit()
		if not hit:
			# Aim a little higher, which is what a rooftop grab wants.
			var d := rig.forward() * 0.8 + Vector3.UP * 0.6
			hit = ray(global_position, global_position + d.normalized() * 40.0)
		if not hit:
			return false
		point = hit.position
		n = hit.normal
	zip_foe = null
	zip_to = point
	zip_normal = n
	energy -= 10.0
	zip_time = 0.0
	state = S.ZIP
	Sfx.play("web", 1.2)
	note("zip")
	return true

func _zip(delta: float) -> void:
	if zip_foe:
		_dash(delta)
		return
	zip_time += delta
	var goal := zip_to + zip_normal * (RADIUS + 0.1 if absf(zip_normal.y) < 0.5 else HALF + 0.05)
	var to := goal - global_position
	velocity = to.normalized() * minf(40.0, 16.0 + zip_time * 90.0)
	facing = Vector3(to.x, 0, to.z).normalized() if Vector2(to.x, to.z).length() > 0.3 else facing
	var close := to.length() < 0.8
	if not close:
		move_and_slide()
	if close or zip_time > 1.6 or (get_slide_collision_count() > 0 and zip_time > 0.05):
		velocity = velocity * 0.15
		if absf(zip_normal.y) < 0.3:
			var hit := ray(global_position, global_position - zip_normal * 1.6)
			if hit:
				attach_wall(zip_normal, hit.position)
				return
		if zip_normal.y < -0.7:
			var hit := ray(global_position, global_position + Vector3.UP * 1.8)
			if hit:
				attach_ceiling(hit)
				return
		state = S.AIR
		velocity.y = 3.0

func shoot() -> void:
	if not has_filament:
		return
	if energy < 12.0:
		toast("Not enough rope")
		return
	energy -= 12.0
	var target := lock_target if is_instance_valid(lock_target) else nearest_enemy(22.0, rig.forward(), 0.5)
	var dir := rig.aim_dir()
	if is_instance_valid(target):
		dir = (target.global_position - global_position).normalized()
		facing = Vector3(dir.x, 0, dir.z).normalized()
	elif dir.y < -0.2:
		dir = rig.forward()
	var p := Projectile.new()
	p.friendly = true
	p.velocity = dir * 34.0
	p.level = level
	level.add_child(p)
	p.global_position = global_position + Vector3(0, 0.3, 0) + dir * 0.6
	Sfx.play("web", 1.35)
	note("shot")
	if state in [S.GROUND, S.ACT]:
		_begin("cast", 0.22, 9.0)

func yank() -> void:
	if not has_filament:
		return
	if energy < 14.0:
		toast("Not enough rope")
		return
	var target: Enemy = lock_target if is_instance_valid(lock_target) else nearest_enemy(20.0, rig.forward(), 0.5)
	if is_instance_valid(target):
		energy -= 14.0
		strand_end = target.global_position
		strand_t = 0.3
		target.yanked(self)
		facing = (target.global_position - global_position).slide(Vector3.UP).normalized()
		Sfx.play("web", 0.8)
		note("yank")
		if state == S.GROUND:
			_begin("cast", 0.3, 9.0)
		return
	# Retrieve distant objects.
	var best: Pickup = null
	var best_d := 25.0
	for n in get_tree().get_nodes_in_group("pickup"):
		var pk := n as Pickup
		var rel := pk.global_position - global_position
		if rel.length() < best_d and rel.normalized().dot(rig.aim_dir()) > 0.75:
			best = pk
			best_d = rel.length()
	if best:
		energy -= 6.0
		best.pulled = true
		strand_end = best.global_position
		strand_t = 0.3
		Sfx.play("web", 0.8)
		note("retrieve")

# --- combat -------------------------------------------------------------------

func nearest_enemy(range_m: float, dir := Vector3.ZERO, min_dot := -1.0) -> Enemy:
	var best: Enemy = null
	var best_s := 1e9
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e.is_dead():
			continue
		var rel := e.global_position - global_position
		var d := rel.length()
		if d > range_m:
			continue
		var dot := rel.slide(Vector3.UP).normalized().dot(dir.slide(Vector3.UP).normalized()) if dir != Vector3.ZERO else 1.0
		if dot < min_dot:
			continue
		var s := d * (2.0 - dot)
		if s < best_s:
			best_s = s
			best = e
	return best

func _begin(a: String, length: float, hit_at: float) -> void:
	act = a
	act_t = 0.0
	act_len = length
	act_hit_at = hit_at
	act_done = false
	queued = ""
	land_t = 0.0
	roll_t = 0.0
	flip_t = 0.0
	state = S.ACT

func attack(kind: String) -> void:
	var w := wish()
	if w.length() > 0.2:
		facing = w.normalized()
	var target := lock_target if is_instance_valid(lock_target) else nearest_enemy(5.0 if kind in ["light", "heavy"] else 9.0, facing, 0.0)
	if is_instance_valid(target):
		var rel := target.global_position - global_position
		if rel.slide(Vector3.UP).length() > 0.1:
			facing = rel.slide(Vector3.UP).normalized()
	match kind:
		"light":
			combo += 1
			combo_t = 0.9
			var third := combo % 3 == 0
			_begin("kick" if third else ("punch1" if combo % 3 == 1 else "punch2"), 0.36 if third else 0.24, 0.16 if third else 0.1)
		"heavy":
			# Against a restrained foe, a heavy blow becomes a throw.
			if is_instance_valid(target) and target.is_bound() and global_position.distance_to(target.global_position) < 2.6:
				_begin("throw", 0.35, 0.18)
			elif combo >= 2 and combo_t > 0.0:
				# Heavy after two quick blows: an uppercut that launches.
				_begin("uppercut", 0.42, 0.18)
				combo = 0
			else:
				_begin("heavy", 0.5, 0.24)
		"air":
			_begin("airkick", 0.4, 0.02)
			var v := facing * 13.0
			if is_instance_valid(target):
				v = (target.global_position - global_position).normalized() * 17.0
			velocity = v + Vector3(0, 1.0, 0)
		"slam":
			_begin("slam", 2.0, 9.0)
			velocity = Vector3(velocity.x * 0.2, -28.0, velocity.z * 0.2)
	Sfx.play("whoosh", 1.6)

func _act(delta: float) -> void:
	act_t += delta
	match act:
		"slam":
			move_and_slide()
			if is_on_floor():
				slam_land()
			elif act_t > act_len:
				state = S.AIR
			return
		"airkick":
			velocity.y -= GRAVITY * 0.3 * delta
			if not act_done and strike(1.9, -0.2, 14.0, 7.0, false):
				act_done = true
				velocity = -facing * 3.0 + Vector3(0, 7.0, 0)
		_:
			velocity.x = move_toward(velocity.x, 0, 60.0 * delta)
			velocity.z = move_toward(velocity.z, 0, 60.0 * delta)
			velocity.y = -1.0 if is_on_floor() else velocity.y - GRAVITY * delta
			var t: Enemy = nearest_enemy(3.2, facing, 0.3)
			if t and act_t < act_hit_at and global_position.distance_to(t.global_position) > 1.2:
				velocity.x = facing.x * 8.0
				velocity.z = facing.z * 8.0
			if not act_done and act_t >= act_hit_at and act_hit_at < 5.0:
				act_done = true
				_resolve_hit()
	move_and_slide()
	if pressed("light") and act in ["punch1", "punch2", "kick", "uppercut"]:
		queued = "light"
	if pressed("heavy") and act in ["punch1", "punch2", "kick"]:
		queued = "heavy"
	if pressed("jump") and is_on_floor() and act_done:
		jump()
		return
	if act_t >= act_len:
		state = S.GROUND if is_on_floor() else S.AIR
		if queued != "" and state == S.GROUND:
			attack(queued)

func _resolve_hit() -> void:
	var bonus := 1.6 if counter_t > 0.0 else 1.0
	match act:
		"punch1", "punch2":
			strike(2.1, 0.3, 9.0 * bonus, 2.5, false)
		"kick":
			strike(2.3, 0.1, 16.0 * bonus, 7.0, true)
		"heavy":
			strike(2.4, 0.2, 24.0 * bonus, 9.0, true)
		"uppercut":
			if strike(2.3, 0.2, 18.0 * bonus, 1.0, true):
				note("uppercut")
				for n in get_tree().get_nodes_in_group("enemy"):
					var e := n as Enemy
					var rel := e.global_position - global_position
					if rel.length() < 2.6 + e.girth and rel.slide(Vector3.UP).normalized().dot(facing) > 0.2:
						e.launch()
		"throw":
			var e := nearest_enemy(2.8, facing, -0.2)
			if e:
				e.thrown(facing * 14.0 + Vector3(0, 6.0, 0))
				Sfx.play("heavy")
				note("throw")
	if counter_t > 0.0:
		note("counter")
		counter_t = 0.0

## Damages every enemy in an arc. Returns true if anything was struck.
func strike(reach: float, min_dot: float, dmg: float, knock: float, heavy: bool) -> bool:
	var any := false
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e.is_dead():
			continue
		var rel := e.global_position - global_position
		if absf(rel.y) > 2.2 or rel.slide(Vector3.UP).length() > reach + e.girth:
			continue
		if rel.slide(Vector3.UP).normalized().dot(facing) < min_dot:
			continue
		# A long chain of blows lands harder.
		e.hit(dmg * (1.0 + minf(chain, 20) * 0.015), facing * knock, heavy)
		_scored()
		any = true
		note("hit")
	for n in get_tree().get_nodes_in_group("breakable"):
		var b := n as Breakable
		if global_position.distance_to(b.global_position) < reach + 0.8:
			b.hit(dmg)
			any = true
	if any:
		model.freeze_t = 0.08 if heavy else 0.045
		Sfx.play("heavy" if heavy else "punch")
		rig.shake = 0.5 if heavy else 0.2
		Fx.burst(level, global_position + facing * 1.0 + Vector3(0, 0.3, 0), Color(1.0, 0.85, 0.4), 6, 4.0, 0.14, 0.22)
	return any

func slam_land() -> void:
	strike(3.8, -1.0, 22.0, 8.0, true)
	Hazards.douse_near(get_tree(), global_position + Vector3(0, -HALF, 0), 4.0)
	_uncover(9.0)
	Sfx.play("boom", 1.4)
	rig.shake = 1.0
	Fx.burst(level, global_position + Vector3(0, -HALF, 0), Color(0.55, 0.5, 0.45), 18, 6.0, 0.2, 0.45)
	note("slam")
	_begin("crouch", 0.3, 9.0)

func start_dodge() -> void:
	var w := wish()
	var d := w.normalized() if w.length() > 0.2 else -facing
	state = S.DODGE
	act_t = 0.0
	velocity = d * 15.0 + Vector3(0, 0.0 if is_on_floor() else 3.0, 0)
	invuln = maxf(invuln, 0.4)
	# Leave it to the last moment and time itself seems to slow.
	if in_peril():
		level.focus_t = 1.4
		counter_t = 1.6
		gain(20.0)
		toast("PERFECT DODGE")
		note("perfect")
		Sfx.play("alien", 1.5)
	# Dodging while the warning sounds opens a counter.
	elif danger > 0.0:
		counter_t = 1.2
		toast("COUNTER!")
	Sfx.play("whoosh", 1.3)
	note("dodge")

func _dodge(delta: float) -> void:
	act_t += delta
	velocity.y -= GRAVITY * delta
	move_and_slide()
	if act_t > 0.36:
		velocity *= 0.4
		state = S.GROUND if is_on_floor() else S.AIR

func _hurt(delta: float) -> void:
	act_t += delta
	velocity.y -= GRAVITY * delta
	velocity.x = move_toward(velocity.x, 0, 18.0 * delta)
	velocity.z = move_toward(velocity.z, 0, 18.0 * delta)
	move_and_slide()
	if act_t > 0.3:
		state = S.GROUND if is_on_floor() else S.AIR

## Stealth takedown, suspension and finishers.
func interact() -> void:
	var e := nearest_enemy(2.6)
	if e == null or e.is_boss():
		return
	var rel := e.global_position - global_position
	facing = rel.slide(Vector3.UP).normalized()
	if not e.aware:
		e.takedown()
		note("takedown")
		toast("Silent takedown")
	elif e.is_bound() or e.hp < e.max_hp * 0.3:
		if e.is_bound() and ray(e.global_position, e.global_position + Vector3.UP * 14.0):
			e.suspend()
			note("suspend")
			toast("Suspended")
		else:
			e.takedown()
			note("finisher")
			toast("Finisher")
	else:
		return
	Sfx.play("heavy")
	_begin("heavy", 0.45, 9.0)

func context_prompt() -> String:
	var key: String = Game.binding_name("interact")
	var e := nearest_enemy(2.6)
	if e and not e.is_boss():
		if not e.aware:
			return "[%s] Takedown" % key
		if e.is_bound():
			return "[%s] Suspend  -  Heavy: Throw" % key
		if e.hp < e.max_hp * 0.3:
			return "[%s] Finisher" % key
	return prompt

func damage(amount: float, from: Vector3, forced := false) -> void:
	if state == S.DEAD or (invuln > 0.0 and not forced):
		return
	if barrier_t > 0.0 and not forced:
		Sfx.play("web", 0.5)
		return
	var taken := amount * (1.0 if forced else Game.damage_scale())
	hp -= taken
	hurt_total += minf(taken, 100.0)
	chain = 0
	invuln = 0.7
	Sfx.play("hurt")
	rig.shake = 0.8
	if hp <= 0.0:
		hp = 0.0
		state = S.DEAD
		died.emit()
		return
	var away := (global_position - from).slide(Vector3.UP).normalized()
	velocity = away * 7.0 + Vector3(0, 4.0, 0)
	state = S.HURT
	act_t = 0.0

# --- presentation -------------------------------------------------------------

func _visuals(delta: float) -> void:
	var up := Vector3.UP
	var fwd := facing
	var anim := "idle"
	var spd := 1.0
	var offset := Vector3(0, -HALF, 0)
	var from := 0.0
	model.sway = 0.0
	match state:
		S.GROUND:
			var h := Vector2(velocity.x, velocity.z).length()
			if roll_t > 0.0:
				anim = "roll"
				from = 0.42 - roll_t
			elif h > 0.8:
				anim = "run" if h > 5.0 else "walk"
				spd = clampf(h / RUN, 0.6, 1.4)
				model.sway = turn_lean
				step_t -= delta * spd
				if step_t <= 0.0:
					step_t = 0.3
					Sfx.play("step")
			elif land_t > 0.0:
				anim = "land"
				from = 0.26 - land_t
			elif get_tree().get_first_node_in_group("enemy") and nearest_enemy(8.0):
				anim = "ready"
		S.AIR:
			if flip_t > 0.0:
				anim = "flip"
				from = 0.55 - flip_t
			elif velocity.y > 5.0:
				anim = "jump"
			elif velocity.y > -5.0:
				anim = "rise"
			elif velocity.y < -23.0:
				anim = "dive"
			else:
				anim = "fall"
		S.MANTLE:
			anim = "mantle"
		S.SWING:
			anim = "swing" if swing_hand else "swing_l"
			up = (anchor - global_position).normalized()
			offset = up * -HALF
			model.sway = swing_phase
		S.ZIP:
			anim = "zip"
		S.WALL:
			anim = "crawl"
			# Head towards travel, belly to the wall.
			var v := velocity.slide(normal)
			up = v.normalized() if v.length() > 1.5 else Vector3.UP
			if held("sprint") and v.length() > 6.0:
				anim = "run"
				up = normal
				fwd = v.normalized()
				offset = -normal * RADIUS
			else:
				fwd = -normal
				offset = -up * HALF - normal * 0.12
			spd = clampf(v.length() / 5.0, 0.0, 2.0)
			step_t -= delta * spd
			if step_t <= 0.0 and v.length() > 1.0:
				step_t = 0.35
				Sfx.play("climb")
		S.CEILING:
			anim = "crawl"
			up = facing
			fwd = Vector3.UP
			offset = -facing * HALF + Vector3(0, HALF - 0.2, 0)
			spd = clampf(velocity.slide(Vector3.UP).length() / 4.0, 0.0, 2.0)
		S.ACT:
			anim = act if act != "throw" else "heavy"
		S.DODGE:
			anim = "dodge"
		S.HURT:
			anim = "hurt"
		S.DEAD:
			anim = "down"
	model.play(anim, spd, from)
	# Orient the figure so that its -Z is fwd and its +Y is up.
	if absf(fwd.dot(up)) > 0.99:
		fwd = rig.forward() if state != S.SWING else Vector3.FORWARD
	var z := -(fwd - up * fwd.dot(up)).normalized()
	var x := up.cross(z).normalized()
	var want := Basis(x, up, x.cross(up)).orthonormalized()
	model.basis = Basis(model.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), minf(1.0, delta * 16.0)))
	model.position = model.position.lerp(offset, minf(1.0, delta * 25.0))
	model.visible = invuln <= 0.0 or state == S.DODGE or int(invuln * 20.0) % 2 == 0

	strand.visible = state in [S.SWING, S.ZIP]
	# The strand shoots out from the wrist rather than appearing whole.
	if state == S.SWING:
		var hand := model.wrist(swing_hand)
		strand.draw(hand, hand.lerp(anchor, clampf(attach_t / 0.09, 0.15, 1.0)))
	elif state == S.ZIP:
		var hand := model.wrist(true)
		strand.draw(hand, hand.lerp(zip_to, clampf(zip_time / 0.08, 0.15, 1.0)))
	strand2.visible = strand_t > 0.0 or state == S.ZIP
	if strand_t > 0.0:
		strand2.draw(model.wrist(true), strand_end, 0.2)
	elif state == S.ZIP:
		strand2.draw(model.wrist(false), zip_to)

	var floor_hit := ray(global_position, global_position + Vector3.DOWN * 30.0)
	shadow.visible = not floor_hit.is_empty() and state != S.CEILING
	if floor_hit:
		shadow.global_position = floor_hit.position + Vector3(0, 0.04, 0)
