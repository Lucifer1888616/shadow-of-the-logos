extends Node
## godot --headless --path . tests/test.tscn
## Drives the real game through input actions. Mission runs move the player
## between goals by teleport, so they prove the scripting, not the platforming.

var main: Node
var fails := 0
var checks := 0

func ok(c: bool, what: String) -> void:
	checks += 1
	if c:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func tap(a: String, hold := 2) -> void:
	Input.action_press(a)
	await frames(hold)
	Input.action_release(a)
	await frames(1)

func release() -> void:
	for a in Game.ACTIONS:
		Input.action_release(a)

func P() -> Player:
	return main.level.player

func R() -> Runner:
	return main.runner

func start(mode: String, i := 0, step := 0) -> void:
	release()
	main.play(mode, i, step)
	await frames(10)

func clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.die()

func _ready() -> void:
	Engine.max_fps = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.SETTINGS_PATH_OVERRIDE = "user://test_settings.cfg"
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(5)
	for t in [test_models, test_movement, test_walls, test_camera, test_swing, test_streets, test_combat, test_moves, test_traversal, test_act_one, test_act_two, test_tower, test_act_three, test_act_four, test_missions, test_boss, test_challenges, test_saves]:
		print("== ", t.get_method())
		await t.call()
	print("\n%d checks, %d failures" % [checks, fails])
	release()
	get_tree().quit(1 if fails else 0)

func test_models() -> void:
	var h := Humanoid.new().build("suit", 1.04)
	var n := h.triangle_count()
	ok(n >= 300 and n <= 1500, "hero model has %d triangles (major character, up to 1500)" % n)
	h.free()
	for k in Humanoid.GEAR:
		var f := Humanoid.new().build(k, 1.0)
		var c := f.triangle_count()
		var limit := 1500 if k in ["jackal", "minhapi", "hollow", "aion"] or k == "unmasked" or k.begins_with("suit") else 1200
		ok(c >= 300 and c <= limit, "%s: %d triangles" % [k, c])
		f.free()
	var goddess := MinHapi.new().appear()
	ok(goddess.arm_count() == 7, "Min-Hapi has exactly seven arms")
	goddess.free()

func test_movement() -> void:
	await start("trial")
	P().teleport(Vector3(0, 0.1, 17), 0.0)
	await frames(30)
	ok(P().state == Player.S.GROUND, "lands on the street")
	var a := P().global_position
	Input.action_press("move_forward")
	await frames(30)
	release()
	ok(a.z - P().global_position.z > 2.5, "walks forward (%.1f m)" % (a.z - P().global_position.z))
	await frames(20)
	var y := P().global_position.y
	Input.action_press("jump")
	var high := 0.0
	for i in 45:
		await get_tree().physics_frame
		high = maxf(high, P().global_position.y - y)
	release()
	await frames(40)
	ok(high > 1.8, "a held jump reaches %.1f m" % high)
	Input.action_press("jump")
	await frames(3)
	release()
	var low := 0.0
	for i in 45:
		await get_tree().physics_frame
		low = maxf(low, P().global_position.y - y)
	ok(low > 0.4 and low < high * 0.7, "a tapped jump is a short hop (%.1f m)" % low)
	await frames(30)
	# Pressing jump just before touching down still jumps.
	P().teleport(Vector3(0, 1.0, 17), 0.0)
	for i in 60:
		await get_tree().physics_frame
		if P().global_position.y - Player.HALF < 0.35:
			break
	var jumps: int = P().stats.get("jump", 0)
	await tap("jump")
	await frames(12)
	ok(P().stats.get("jump", 0) == jumps + 1, "an early press is remembered on landing")
	await frames(60)
	P().teleport(Vector3(0, 22.0, 17), 0.0)
	Input.action_press("move_forward")
	for i in 120:
		await get_tree().physics_frame
		if P().stats.has("roll"):
			break
	release()
	ok(P().stats.has("roll"), "a long fall while moving ends in a roll")
	await frames(60)
	await tap("dodge")
	ok(P().state == Player.S.DODGE and P().invuln > 0, "dodge grants invulnerability")

func test_walls() -> void:
	await start("trial")
	# Stand south of a building and walk north into it.
	var roof: Vector3 = main.level.roofs[0]
	var face_z := roof.z
	var hit := P().ray(Vector3(roof.x, 2, roof.z + 16), Vector3(roof.x, 2, roof.z))
	ok(not hit.is_empty(), "found a building face")
	face_z = hit.position.z
	P().teleport(Vector3(roof.x, 0.1, face_z + 1.5), 0.0)
	await frames(20)
	Input.action_press("move_forward")
	await tap("jump")
	await frames(30)
	ok(P().state == Player.S.WALL, "clings to a wall when jumping into it")
	var y := P().global_position.y
	await frames(40)
	ok(P().global_position.y > y + 2.0, "climbs (%.1f m)" % (P().global_position.y - y))
	Input.action_press("sprint")
	y = P().global_position.y
	await frames(20)
	ok(P().global_position.y - y > 3.0 or P().state == Player.S.GROUND, "runs up the wall")
	var step := 0.0
	var last := P().global_position
	var mantled := false
	for i in 400:
		await get_tree().physics_frame
		mantled = mantled or P().state == Player.S.MANTLE
		step = maxf(step, P().global_position.distance_to(last))
		last = P().global_position
		if P().state == Player.S.GROUND:
			break
	release()
	ok(mantled and step < 0.6, "climbs over the ledge smoothly (largest step %.2f m)" % step)
	ok(P().state == Player.S.GROUND and P().global_position.y > roof.y - 1.0 and P().stats.has("vault"),
		"vaults onto the roof (height %.1f, roof %.1f)" % [P().global_position.y, roof.y])
	# Horizontal movement and wall jump.
	P().teleport(Vector3(roof.x, 4.0, face_z + 0.6), 0.0)
	P().attach_wall(Vector3(0, 0, 1), Vector3(roof.x, 4.0, face_z))
	await frames(5)
	var x := P().global_position.x
	Input.action_press("move_right")
	await frames(30)
	release()
	ok(absf(P().global_position.x - x) > 1.5, "crawls sideways")
	await tap("jump")
	await frames(10)
	ok(P().state == Player.S.AIR and P().global_position.z > face_z + 1.0, "wall jumps away")
	# Outer corner.
	var side := P().ray(Vector3(roof.x + 16, 4, face_z - 2), Vector3(roof.x, 4, face_z - 2))
	P().attach_wall(Vector3(0, 0, 1), Vector3(side.position.x - 1.0, 4.0, face_z))
	P().global_position.y = 5.0
	P().rig.yaw = 0.0
	Input.action_press("move_right")
	await frames(45)
	release()
	ok(P().state == Player.S.WALL and P().normal.x > 0.9, "rounds an outer corner (normal %s)" % P().normal)
	# Ceiling, under the railway deck.
	P().teleport(Vector3(6, 5.4, 0.0), 0.0)
	P().attach_ceiling(P().ray(P().global_position, P().global_position + Vector3.UP * 4))
	await frames(3)
	x = P().global_position.x
	Input.action_press("move_right")
	await frames(30)
	release()
	ok(P().state == Player.S.CEILING and P().global_position.x > x + 1.0, "crawls on a ceiling")

func test_camera() -> void:
	await start("trial")
	var roof: Vector3 = main.level.roofs[0]
	var hit := P().ray(Vector3(roof.x, 2, roof.z + 16), Vector3(roof.x, 2, roof.z))
	# Standing against a wall with the camera's side of the hero inside it.
	P().teleport(Vector3(roof.x, 0.1, hit.position.z + 0.6), PI)
	await frames(40)
	var d := P().rig.cam.global_position.distance_to(P().global_position)
	ok(d > 2.0, "camera keeps %.1f m when backed against a wall" % d)

func test_swing() -> void:
	await start("trial")
	Game.settings.assisted_swing = false
	P().teleport(Vector3(0, 14.0, 60), 0.0)
	await frames(2)
	Input.action_press("swing")
	await frames(3)
	ok(P().state == Player.S.SWING, "attaches to real geometry and swings")
	var anchor := P().anchor
	ok(not P().ray(anchor + (P().global_position - anchor).normalized() * 0.3, anchor - (P().global_position - anchor).normalized() * 0.3).is_empty(),
		"anchor is on a surface")
	var stretch := 0.0
	var z := P().global_position.z
	for i in 40:
		await get_tree().physics_frame
		if P().state == Player.S.SWING:
			stretch = maxf(stretch, P().global_position.distance_to(P().anchor) - P().rope)
	ok(stretch < 1.5, "rope holds its length (stretch %.2f m)" % stretch)
	ok(z - P().global_position.z > 5.0, "carries forward %.1f m" % (z - P().global_position.z))
	release()
	await frames(3)
	ok(P().state != Player.S.SWING and Vector2(P().velocity.x, P().velocity.z).length() > 5.0, "keeps momentum on release")
	# Physical mode needs something to hold; assisted does not.
	P().teleport(Vector3(0, 80, 0), 0.0)
	await frames(2)
	P().swing_cool = 0
	ok(not P().start_swing(), "physical mode refuses empty sky")
	Game.settings.assisted_swing = true
	ok(P().start_swing(), "assisted mode swings anyway")
	P().teleport(Vector3(0, 0.1, 17), 0.0)
	await frames(10)
	var roof: Vector3 = main.level.roofs[0]
	var hit := P().ray(Vector3(roof.x, 8, roof.z + 16), Vector3(roof.x, 8, roof.z))
	P().teleport(Vector3(roof.x, 0.1, hit.position.z + 9.0), 0.0)
	await frames(10)
	ok(P().start_zip(hit.position, hit.normal), "zips toward a surface")
	await frames(60)
	ok(P().state == Player.S.WALL, "zip ends clinging to the wall")

func dummy(kind: String, offset := Vector3(0, 0, -1.6)) -> Enemy:
	var e: Enemy = main.level.enemy(kind, P().global_position + offset)
	e.facing = offset.normalized()  # back turned
	return e

func arena() -> void:
	await start("trial")
	P().teleport(Vector3(0, 0.1, 17), 0.0)
	await frames(20)
	P().facing = Vector3(0, 0, -1)

func test_streets() -> void:
	await start("trial")
	var walkers: Array = main.level.find_children("*", "", true, false).filter(func(n): return n is Traffic.Pedestrian)
	var cars: Array = get_tree().get_nodes_in_group("traffic")
	ok(walkers.size() >= 12 and cars.size() == 6, "%d pedestrians and %d cars" % [walkers.size(), cars.size()])
	var a: Vector3 = walkers[0].position
	var z: float = cars[0].position.z
	await frames(90)
	ok(walkers[0].position.distance_to(a) > 1.0 and absf(cars[0].position.z - z) > 3.0, "they move")
	# Stand in a lane; the car must stop short.
	var car: Traffic.Car = cars[0]
	car.position.z = 0.0 - car.heading * 20.0
	P().teleport(Vector3(car.position.x, 0.1, 0.0 + 17.0), 0.0)
	car.position.z = 17.0 - car.heading * 16.0
	var full := P().hp
	await frames(240)
	ok(absf(car.position.z - 17.0) > 2.4 and P().hp == full and absf(P().global_position.x - car.position.x) < 0.5,
		"a car brakes for Moshe (gap %.1f m)" % absf(car.position.z - 17.0))

func test_combat() -> void:
	await arena()
	var e := dummy("thug")
	for i in 14:
		await tap("light")
		await frames(14)
		if not is_instance_valid(e) or e.is_dead():
			break
	ok(not is_instance_valid(e) or e.is_dead(), "punch combo defeats a thug")
	await arena()
	e = dummy("thug", Vector3(0, 0, -8))
	await tap("shot")
	await frames(30)
	ok(e.is_bound(), "filament shot binds")
	await tap("yank")
	await frames(30)
	ok(e.global_position.distance_to(P().global_position) < 6.5, "yank pulls the enemy in")
	await arena()
	e = dummy("brute")
	var hp := e.hp
	e.facing = Vector3(0, 0, 1)
	e.alert()
	await tap("light")
	await frames(12)
	ok(e.hp < hp and e.state != Enemy.E.STAGGER, "brute shrugs off a light blow")
	await arena()
	e = dummy("thug")
	e.hp = 999.0
	e.facing = Vector3(0, 0, 1)
	e.alert()
	e.cooldown = 30.0
	for i in 2:
		await tap("light")
		await frames(14)
	await tap("heavy")
	var rose := 0.0
	var y0 := e.global_position.y
	for i in 30:
		await get_tree().physics_frame
		rose = maxf(rose, e.global_position.y - y0)
	ok(P().stats.has("uppercut") and rose > 1.0, "uppercut launches (%.1f m)" % rose)
	ok(e.state == Enemy.E.DOWNED, "launched enemy is down")
	await frames(120)
	ok(e.state != Enemy.E.DOWNED, "and gets up again")
	await arena()
	e = dummy("thug")
	await tap("interact")
	await frames(3)
	ok(e.is_dead(), "takedown from behind")
	await arena()
	e = dummy("thug")
	e.facing = Vector3(0, 0, 1)
	var full := P().hp
	for i in 200:
		await get_tree().physics_frame
		if P().hp < full:
			break
	ok(P().hp < full, "enemy attacks and hurts")
	await arena()
	full = P().hp
	await tap("barrier")
	P().damage(20, P().global_position + Vector3.FORWARD)
	ok(P().hp == full, "barrier blocks damage")
	await arena()
	P().damage(9999, P().global_position + Vector3.FORWARD)
	for i in 300:
		await get_tree().process_frame
		if main.menu.visible:
			break
	ok(main.menu.visible and main.menu.title == "FALLEN", "death offers a checkpoint retry")

## No teleports: only buttons, from the first step of mission 1.
func drive(frames_max: int, done: Callable) -> bool:
	for i in frames_max:
		if done.call():
			return true
		var p := P()
		P().rig.yaw = 0.0
		P().rig.idle_look = 0.0
		Input.action_press("move_forward")
		var wall := p.ray(p.global_position, p.global_position + Vector3(0, 0, -1.2))
		if p.state == Player.S.GROUND and not wall.is_empty() and i % 20 == 0:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await get_tree().physics_frame
	return done.call()

func test_traversal() -> void:
	for assisted in [true, false]:
		Game.settings.assisted_swing = assisted
		var mode: String = "assisted" if assisted else "physical"
		await start("mission", 0)
		var up := await drive(900, func(): return R().step >= 1)
		release()
		ok(up, "%s: climbs from the start to the relic dais" % mode)
		await drive(300, func(): return P().global_position.z < 7.0)
		release()
		await frames(10)
		await tap("interact")
		await frames(5)
		ok(R().step == 2 and P().has_filament, "%s: takes the relic" % mode)
		# Run off the dais and hold swing.
		var falls := 0
		var last := P().hp
		for i in 1200:
			var p := P()
			if R().step >= 3:
				break
			p.rig.yaw = 0.0
			p.rig.idle_look = 0.0
			Input.action_press("move_forward")
			if p.global_position.z < 5.0 and p.global_position.z > -18.0 and p.state in [Player.S.AIR, Player.S.SWING]:
				Input.action_press("swing")
			else:
				Input.action_release("swing")
			if p.state == Player.S.GROUND and p.global_position.z < 5.2 and p.global_position.z > 3.5:
				Input.action_press("jump")
			else:
				Input.action_release("jump")
			if p.hp < last:
				falls += 1
			last = p.hp
			await get_tree().physics_frame
		release()
		ok(R().step >= 3, "%s: crosses the chasm (%d falls, at %s)" % [mode, falls, P().global_position.round()])
	Game.settings.assisted_swing = true
	# Past the gate, climb the shaft.
	await start("mission", 0, 6)
	P().teleport(Vector3(0, 0.1, -46), 0.0)
	var out := await drive(900, func(): return R().outro)
	release()
	ok(out, "climbs through the gate and out of the vaults")

	# Mission 2: the clock tower and the window cleaner.
	await start("trial")
	var tower: Vector3 = main.level.points["tower_base"]
	P().teleport(tower + Vector3(0, 0.1, 9), 0.0)
	await frames(10)
	var top := await drive(1500, func(): return P().state == Player.S.GROUND and P().global_position.y > 45.0)
	release()
	ok(top, "the clock tower can be climbed (reached %.0f m)" % P().global_position.y)
	await start("mission", 1, 2)
	await frames(5)
	var at: Vector3 = R().civ.global_position
	var clear := P().ray(at + Vector3(12, 1, 0), at + Vector3(0.1, 1, 0)).is_empty()
	var wall := P().ray(at + Vector3(0, 1, 0), at + Vector3(-1.5, 1, 0))
	ok(clear and not wall.is_empty(), "the window cleaner is in the open, against a wall")

func test_moves() -> void:
	# Rope dash.
	await arena()
	var e := dummy("thug", Vector3(0, 0, -12))
	e.set_physics_process(false)
	e.hp = 999.0
	P().lock_target = e
	await tap("zip")
	await frames(45)
	ok(P().stats.has("dash") and e.hp < 999.0, "rope dash reaches a locked foe and kicks")
	# Seven Leaves.
	await arena()
	var foes := [dummy("thug", Vector3(0, 0, -5)), dummy("brute", Vector3(5, 0, 0)), dummy("thug", Vector3(-4, 0, 3))]
	P().bloom = 60.0
	ok(not P().seven_leaves(), "Seven Leaves needs a full charge")
	P().bloom = 100.0
	await tap("special")
	await frames(3)
	ok(foes.all(func(f): return f.is_bound()) and P().bloom < 30.0, "Seven Leaves ties up everyone near")
	# Chain.
	await arena()
	e = dummy("thug")
	e.hp = 999.0
	for i in 3:
		await tap("light")
		await frames(14)
	ok(P().chain >= 3 and P().best_chain >= 3 and P().bloom > 0.0, "a chain of %d hits builds the charge" % P().chain)
	P().invuln = 0.0
	P().damage(5, P().global_position + Vector3.FORWARD)
	ok(P().chain == 0, "being hit breaks the chain")
	# Perfect dodge.
	await arena()
	e = dummy("thug")
	e.facing = Vector3(0, 0, 1)
	e.alert()
	e.cooldown = 0.0
	for i in 200:
		await get_tree().physics_frame
		if e.state == Enemy.E.WINDUP and e.timer < 0.25:
			break
	var full := P().hp
	await tap("dodge")
	ok(P().stats.has("perfect") and main.level.focus_t > 0.5 and P().hp == full, "a late dodge slows time")
	await frames(120)
	ok(main.level.focus_t == 0.0, "and time returns")
	# Drops.
	await arena()
	var before := get_tree().get_nodes_in_group("pickup").size()
	for i in 3:
		dummy("thug", Vector3(i * 2 - 2, 0, -6)).die()
	await frames(3)
	ok(get_tree().get_nodes_in_group("pickup").size() == before + 1, "every third foe leaves a bud")

func test_act_one() -> void:
	# Stealth: lookouts walk, and a shout brings help.
	await start("mission", 3, 1)
	var watch := get_tree().get_nodes_in_group(R().group)
	var at: Vector3 = watch[0].global_position
	P().teleport(Vector3(0, 0.1, 58))
	await frames(120)
	ok(watch.size() == 4 and watch[0].global_position.distance_to(at) > 2.0 and not R().alarmed, "four lookouts walk their beats unaware")
	var e: Enemy = watch[0]
	e.set_physics_process(false)
	e.facing = Vector3(1, 0, 0)
	P().teleport(e.global_position + Vector3(-1.6, -0.8, 0), -PI * 0.5)
	await frames(15)
	await tap("interact")
	await frames(10)
	ok(e.is_dead() and not R().alarmed, "a takedown from behind stays quiet")
	e = get_tree().get_nodes_in_group(R().group)[0]
	e.facing = Vector3(0, 0, 1)
	e.set_physics_process(false)
	P().teleport(e.global_position + Vector3(0, -0.8, 6))
	e.set_physics_process(true)
	P().invuln = 99.0
	await frames(30)
	ok(R().alarmed and get_tree().get_nodes_in_group(R().group).size() >= 6, "being seen raises the alarm")
	# The wet side of the harbor.
	await start("mission", 3, 1)
	P().teleport(Vector3(Harbor.WATER_X + 3, 1.0, 40))
	await frames(90)
	ok(P().state != Player.S.DEAD and P().global_position.x < Harbor.WATER_X, "falling in the water puts Moshe back on the quay")
	# Fire.
	await start("mission", 4, 1)
	var fires := get_tree().get_nodes_in_group("fire")
	ok(fires.size() == 6, "six fires burn")
	P().teleport(fires[0].global_position + Vector3(0, 0.1, 0))
	var full := P().hp
	await frames(10)
	ok(P().hp < full, "fire burns")
	P().teleport(fires[1].global_position + Vector3(0, 0.1, 5))
	P().rig.yaw = 0.0
	await frames(5)
	P().shoot()
	await frames(30)
	ok(get_tree().get_nodes_in_group("fire").size() <= 5, "a rope shot smothers a fire")
	P().teleport(fires[2].global_position + Vector3(0, 0.1, 2.0))
	await tap("barrier")
	await frames(5)
	ok(not is_instance_valid(fires[2]) or not fires[2].is_in_group("fire"), "so does the barrier")
	# Elders are in the open, with a drop below them.
	await start("mission", 4, 2)
	await frames(5)
	var clear := true
	for c in R().people:
		clear = clear and not P().ray(c.global_position + Vector3(0, 0.5, 0), c.global_position + Vector3(0, -20, 0)).is_empty()
		clear = clear and P().ray(c.global_position + Vector3(0, 0.6, 0), c.global_position + Vector3(0, 0.6, 3)).is_empty()
	ok(clear and R().people.size() == 3, "three elders hang in reach")
	# The Mother Plant can be lost.
	await start("mission", 4, 3)
	P().teleport(Vector3(0, 0.1, 60))
	for i in 2400:
		await get_tree().physics_frame
		if R().over:
			break
	ok(R().over and R().fail_reason == "The Mother Plant was lost", "left alone, burners destroy the plant (%s)" % R().fail_reason)

func test_act_two() -> void:
	# Trains hit, warn and can be stopped.
	await start("mission", 7)
	var train: Transit.Train = get_tree().get_nodes_in_group("train")[0]
	P().teleport(Vector3(train.x, 0.1, -20))
	P().invuln = 0.0
	var full := P().hp
	train.wait = 0.1
	for i in 600:
		await get_tree().physics_frame
		if P().stats.has("train_hit"):
			break
	ok(P().hp < full and absf(P().velocity.x) > 3.0, "a train strikes and throws Moshe aside")
	for t in get_tree().get_nodes_in_group("train"):
		t.halted = true
		t.running = false
		t.wait = 0.1
	await frames(60)
	ok(not train.running, "halted trains stay away")
	# The escort walks only with company, and can be lost.
	await start("mission", 6, 1)
	var e: Transit.Escort = R().escort
	P().teleport(Vector3(34, 0.1, 90))
	var at := e.position
	await frames(60)
	ok(e.position.distance_to(at) < 0.1, "the scientist waits alone")
	P().teleport(Vector3(34, 0.1, 60))
	await frames(90)
	ok(e.position.distance_to(at) > 2.0, "and walks with Moshe near (%.1f m)" % e.position.distance_to(at))
	e.hit(9999)
	ok(R().over, "losing them fails the step")
	# Amphibinoids leap.
	await arena()
	var a := dummy("amphi", Vector3(0, 0, -7))
	a.facing = Vector3(0, 0, 1)
	a.alert()
	a.cooldown = 0.0
	var rose := 0.0
	var y := a.global_position.y
	for i in 40:
		await get_tree().physics_frame
		rose = maxf(rose, a.global_position.y - y)
	ok(rose > 0.6, "amphibinoids leap (%.1f m)" % rose)
	# The Pale Serpent.
	await start("mission", 8, 2)
	var s := R().boss as Serpent
	ok(s != null, "the Serpent appears")
	P().teleport(Vector3(0, 0.1, 30))
	s.set_physics_process(false)
	s.hit(60, Vector3.ZERO, true)
	var hurt := s.hp
	s.set_physics_process(true)
	await frames(60)
	ok(s.hp > hurt + 2.0, "its wounds close")
	s.bind()
	hurt = s.hp
	await frames(60)
	ok(s.hp <= hurt + 0.1, "binding stops the healing")
	s.hit(s.hp - s.max_hp * 0.6, Vector3.ZERO, true)
	await frames(3)
	ok(s.phase == 2 and s.tanks.size() == 3 and s.healing() >= 14.0, "phase 2 drinks from tanks")
	for t in s.tanks.duplicate():
		t.hit(999)
	await frames(3)
	ok(s.healing() < 14.0, "breaking them stops it")
	s.hit((s.hp - s.max_hp * 0.3) / 0.7 + 1.0, Vector3.ZERO, true)
	s.mode = "stalk"
	s.mode_t = 9.0
	s.bound_t = 0.0
	s.seen_t = 0.0
	await frames(5)
	ok(s.phase == 3 and s.model.skin_mesh.material_override != s.model.mat, "phase 3 fades from sight")
	P().teleport(s.global_position + Vector3(0, -0.8, 6))
	P().bloom = 100.0
	P().seven_leaves()
	await frames(5)
	ok(s.model.skin_mesh.material_override == s.model.mat, "Seven Leaves shows it")
	s.hit(9999, Vector3.ZERO, true)
	await frames(10)
	ok(s.is_dead() and R().step == 3, "defeating it ends the mission")

## Tower terraces are real places to climb to, not just checkpoints.
func test_tower() -> void:
	await start("mission", 9)
	P().teleport(Vector3(0, 0.1, 14), 0.0)
	await frames(10)
	var up := await drive(1500, func(): return R().step >= 1)
	release()
	ok(up, "climbs to the first terrace (%.0f m)" % P().global_position.y)
	clear_enemies()
	await frames(10)
	up = await drive(1500, func(): return R().step >= 3)
	release()
	ok(up, "climbs to the second (%.0f m)" % P().global_position.y)
	for b in get_tree().get_nodes_in_group(R().group):
		b.hit(999)
	clear_enemies()
	await frames(10)
	up = await drive(1500, func(): return R().step >= 5)
	release()
	ok(up, "and to the top (%.0f m)" % P().global_position.y)

func test_act_three() -> void:
	# Platforms that move, platforms that are not there.
	await start("mission", 10)
	var movers: Array = main.level.find_children("*", "", true, false).filter(func(n): return n is Construct.Mover)
	var m: Construct.Mover = movers[0]
	P().teleport(m.position + Vector3(0, 0.6, 0))
	await frames(30)
	var rode := P().global_position - m.position
	await frames(90)
	ok(P().state == Player.S.GROUND and (P().global_position - m.position).distance_to(rode) < 1.2, "a moving platform carries Moshe")
	var ghost: Construct.Phantom = main.level.find_children("*", "", true, false).filter(func(n): return n is Construct.Phantom)[0]
	var solid := 0
	var gone := 0
	for i in 420:
		await get_tree().physics_frame
		if ghost.shape.disabled:
			gone += 1
		else:
			solid += 1
	ok(solid > 100 and gone > 60, "a phantom platform comes and goes")
	P().teleport(Vector3(40, 0, 40))
	await frames(240)
	ok(P().state != Player.S.DEAD and P().global_position.y > -5.0, "falling out of the world returns to solid ground")
	# Discernment.
	await start("mission", 11)
	var v: Visions = R().visions
	ok(v.figures.size() == 5 and v.figures.filter(func(f): return f.arm_count() == 7).size() == 1, "one of five images has seven arms")
	var fake: MinHapi = v.figures[0]
	var before := get_tree().get_nodes_in_group("enemy").size()
	v.touch(fake)
	await frames(10)
	ok(get_tree().get_nodes_in_group("enemy").size() == before + 2 and R().step == 0, "a false image wakes its makers")
	# Mantis Prime.
	await start("mission", 11, 1)
	var mantis := R().boss as Mantis
	ok(mantis != null, "Mantis Prime appears")
	P().teleport(Vector3(0, 0.1, 6))
	mantis.aware = true
	mantis.mode = "stalk"
	mantis.mode_t = 0.05
	await frames(12)
	ok(mantis.mode == "cast" and not mantis.spikes.is_empty(), "it raises spikes under Moshe")
	var full := P().hp
	P().invuln = 0.0
	await frames(70)
	ok(P().hp < full, "they hurt if he stands there")
	mantis.bind()
	ok(mantis.mode == "held", "tying it breaks the working")
	mantis.hit(mantis.hp - mantis.max_hp * 0.6, Vector3.ZERO, true)
	await frames(10)
	ok(mantis.phase == 2 and mantis.images.size() == 3, "it divides into images")
	mantis.mode = "held"
	mantis.hit(mantis.hp - mantis.max_hp * 0.3, Vector3.ZERO, true)
	mantis.mode = "pull"
	mantis.mode_t = 1.0
	P().teleport(mantis.global_position + Vector3(0, -0.8, 12))
	var d := P().global_position.distance_to(mantis.global_position)
	await frames(30)
	ok(mantis.phase == 3 and P().global_position.distance_to(mantis.global_position) < d - 2.0, "and pulls the world in")
	mantis.hit(9999, Vector3.ZERO, true)
	await frames(10)
	ok(R().step == 2, "defeating it ends mission 12")
	# The Hollow Prophet.
	await start("mission", 12, 2)
	var h := R().boss as Hollow
	ok(h != null, "the Hollow Prophet appears")
	P().teleport(Vector3(0, 0.1, 14))
	h.aware = true
	h.mode = "stalk"
	h.mode_t = 9.0
	h.hit(h.max_hp * 0.7, Vector3.ZERO, true)
	await frames(3)
	ok(h.phase == 2 and h.shrouded, "phase 2 wraps it in black rope")
	var hp := h.hp
	h.hit(50, Vector3.ZERO, true)
	ok(h.hp == hp, "blows do not pass the shroud")
	P().teleport(h.global_position + Vector3(0, -0.8, 4))
	P().bloom = 100.0
	P().seven_leaves()
	await frames(3)
	ok(not h.shrouded, "Seven Leaves tears it")
	h.hit(9999, Vector3.ZERO, true)
	await frames(10)
	ok(R().step == 3, "defeating it ends mission 13")

func test_act_four() -> void:
	# A sentinel's plate.
	await arena()
	var e := dummy("sentinel", Vector3(0, 0, -1.5))
	e.facing = Vector3(0, 0, 1)
	e.aware = true
	e.set_physics_process(false)
	var hp := e.hp
	await tap("light")
	await frames(14)
	var front := hp - e.hp
	e.facing = Vector3(0, 0, -1)
	hp = e.hp
	await tap("light")
	await frames(14)
	ok(front > 0.0 and hp - e.hp > front * 3.0, "a sentinel turns blows from the front (%.1f against %.1f)" % [front, hp - e.hp])
	# Beams.
	await start("mission", 17)
	var beam: Citadel.Sweeper = get_tree().get_nodes_in_group("sweeper")[0]
	P().teleport(beam.global_position + Vector3(4, 0.1, 0))
	P().invuln = 0.0
	for i in 400:
		await get_tree().physics_frame
		if P().stats.has("beam_hit"):
			break
	ok(P().stats.has("beam_hit"), "a sweeping beam strikes")
	P().teleport(Vector3(50, 0, 50))
	await frames(300)
	ok(P().state != Player.S.DEAD and P().global_position.y > -50.0, "falling in the engine returns him to a plate")
	# AION-7.
	await start("mission", 18)
	var a := R().boss as Aion
	ok(a != null, "AION-7 appears")
	P().teleport(Vector3(0, 0.1, 14))
	a.aware = true
	a.mode = "stalk"
	a.mode_t = 99.0
	hp = a.hp
	a.hit(50, Vector3.ZERO, true)
	var closed := hp - a.hp
	a.mode = "rest"
	a.mode_t = 99.0
	hp = a.hp
	a.hit(50, Vector3.ZERO, true)
	ok(is_equal_approx(closed, 10.0) and is_equal_approx(hp - a.hp, 50.0), "its core opens only when spent")
	a.hit(a.hp - a.max_hp * 0.6, Vector3.ZERO, true)
	await frames(5)
	ok(a.phase == 2 and a.warded(), "wardens shield it in phase 2")
	for w in a.wardens:
		w.die()
	await frames(3)
	a.mode = "rest"
	a.hit(a.hp - a.max_hp * 0.3, Vector3.ZERO, true)
	a.mode = "stamp_up"
	a.mode_t = 5.0
	a.bind()
	ok(a.phase == 3 and a.mode == "held", "binding makes it hesitate")
	a.hit(9999, Vector3.ZERO, true)
	await frames(10)
	ok(R().step == 1, "freeing AION ends mission 19")
	# The Cube.
	await start("mission", 19, 1)
	var c := R().boss as CubeBoss
	ok(c != null, "the Cube appears")
	P().teleport(Vector3(0, 0.1, 10))
	c.aware = true
	hp = c.hp
	c.hit(30, Vector3.ZERO, true)
	ok(c.hp == hp, "it cannot be touched while it rules")
	var seen := []
	for face in 6:
		seen.append(c.face_name())
		P().hp = P().max_hp
		c.mode = "hover"
		c.mode_t = 0.02
		await frames(10)
		var acted := c.mode == "act"
		for t in c.thralls:
			t.die()
		c.mode = "spent"
		c.mode_t = 99.0
		await frames(60)
		ok(acted and c.global_position.y < 3.0, "face of %s acts, then sinks within reach" % c.face_name())
		c.hit(c.max_hp, Vector3.ZERO, true)
		await frames(3)
	ok(seen == CubeBoss.FACES, "all six faces in order")
	ok(R().step == 2 and R().obj.type == "release" and P().has_filament, "beaten, the throne is offered")
	P().teleport(R().target + Vector3(0, 0.1, 0))
	await frames(20)
	await tap("interact")
	await frames(10)
	ok(R().step == 2, "a tap does not let go")
	Input.action_press("interact")
	await frames(220)
	release()
	ok(R().outro and not P().has_filament, "holding on to nothing ends the story")
	for i in 60:
		R().advance_dialogue()
	for i in 200:
		await get_tree().process_frame
		if main.menu.visible:
			break
	ok(main.menu.title == "THE END", "the credits roll")

func test_missions() -> void:
	Game.new_progress()
	for m in Missions.BUILT:
		await start("mission", m)
		var guard := 0
		while not R().over and guard < 1200:
			guard += 1
			var o: Dictionary = R().obj
			P().hp = P().max_hp
			if R().outro:
				R().advance_dialogue()
			elif o.type == "reach":
				P().teleport(R().target + Vector3(0, 0.1, 0))
				await frames(20)
			elif o.type == "use":
				P().teleport(R().target + Vector3(0, 0.1, 0.5))
				await frames(20)
				await tap("interact")
			elif o.type == "stat":
				P().stats[o.stat] = P().stats.get(o.stat, 0) + o.count
			elif o.type == "defeat":
				clear_enemies()
			elif o.type == "break":
				for b in get_tree().get_nodes_in_group(R().group):
					b.hit(999)
			elif o.type == "rescue":
				P().teleport(R().civ.global_position + Vector3(0, 0.2, 0))
			elif o.type == "chase":
				R().courier.die()
			elif o.type == "boss":
				R().boss.die()
			elif o.type in ["stealth", "protect"]:
				clear_enemies()
			elif o.type == "release":
				P().teleport(R().target + Vector3(0, 0.1, 0))
				await frames(15)
				Input.action_press("interact")
				await frames(220)
				release()
			elif o.type == "discern":
				for f in R().visions.figures:
					if f.arms == 7:
						P().teleport(f.global_position + Vector3(0, 0.1, 1.0))
						break
				await frames(10)
				await tap("interact")
			elif o.type == "touch":
				if not R().spots.is_empty():
					var spot: Node3D = R().spots[0]
					P().teleport(spot.global_position - Vector3(0, 1.2, 0))
					await frames(8)
					if o.get("use", false):
						await tap("interact")
			elif o.type == "escort":
				clear_enemies()
				R().escort.position = R().escort.goal
				R().waves_left.clear()
				R().escort.arrived = true
			elif o.type == "free":
				for b in get_tree().get_nodes_in_group(R().group):
					b.hit(999)
			elif o.type == "fire":
				for f in get_tree().get_nodes_in_group("fire"):
					f.douse()
			elif o.type == "rescue_many":
				for c in R().people:
					if not c.done:
						P().teleport(c.global_position + Vector3(0, 0.2, 0))
						break
			await frames(3)
		ok(R().over and R().outro, "mission %d completes (%s)" % [m + 1, Missions.TITLES[m]])
		for i in 200:
			await get_tree().process_frame
			if main.menu.visible:
				break
		ok(Game.progress.completed >= m + 1, "mission %d is recorded" % (m + 1))
		ok(str(Game.progress.ranks.get(str(m), "")) in ["S", "A", "B", "C"], "mission %d is graded %s" % [m + 1, Game.progress.ranks.get(str(m), "?")])
	for m in Missions.BUILT:
		var count: int = Missions.get_mission(m).objectives.size()
		var bad := []
		for s in count:
			await start("mission", m, s)
			await frames(60)
			if P().state == Player.S.DEAD or P().global_position.y < R().checkpoint_pos(s).y - 4.0 or R().step != s:
				bad.append(s)
		ok(bad.is_empty(), "mission %d: all %d checkpoints are safe to load %s" % [m + 1, count, bad])
	await start("mission", 0, 1)
	ok(not P().has_filament and not P().start_swing(), "no filament before the relic")

func test_boss() -> void:
	await start("mission", 2, 3)
	var b := R().boss
	ok(b != null, "boss spawns")
	b.aware = true
	var hp := b.hp
	b.hit(20, Vector3.ZERO, true)
	ok(is_equal_approx(hp - b.hp, 4.0), "phase 1 armour takes a fifth")
	# Stand behind a pillar and let him charge.
	var a := PI / 8.0
	var pillar := Vector3(cos(a) * 16.0, 0, sin(a) * 16.0)
	P().teleport(pillar * 1.3 + Vector3(0, 0.1, 0))
	b.global_position = pillar * 0.4 + Vector3(0, 0.9, 0)
	b.mode = "charge_up"
	b.mode_t = 0.3
	for i in 200:
		await get_tree().physics_frame
		if b.mode == "stunned":
			break
	ok(b.mode == "stunned", "charging into a pillar cracks the armour")
	b.hit(b.hp - b.max_hp * 0.6, Vector3.ZERO, true)
	await frames(5)
	ok(b.phase == 2 and b.shield.visible, "phase 2 raises a shield")
	hp = b.hp
	b.hit(50, Vector3.ZERO, true)
	ok(b.hp == hp, "shield blocks damage")
	for x in b.pylons.duplicate():
		x.hit(999)
	await frames(5)
	ok(not b.shield.visible and b.mode == "stunned", "breaking the pylons drops it")
	b.hit(b.hp - b.max_hp * 0.3, Vector3.ZERO, true)
	ok(b.phase == 3, "phase 3 begins")
	b.stun = 0
	b.mode = "slam_up"
	b.mode_t = 1.0
	b.bind()
	ok(b.mode == "stunned", "binding interrupts the overload")
	b.hit(9999, Vector3.ZERO, true)
	await frames(10)
	ok(b.is_dead() and R().step == 4, "defeating him ends the mission")

func test_challenges() -> void:
	await start("trial")
	for i in R().trial_points.size():
		P().teleport(R().trial_points[i])
		await frames(8)
	ok(R().over and R().clock < Runner.TRIAL_TARGET, "time trial finishes")
	await start("arena")
	await frames(10)
	clear_enemies()
	await frames(10)
	ok(R().wave >= 2, "arena sends a second wave")

func test_saves() -> void:
	Game.slot = 2
	var keep := Game.slot_summary(2)
	var had := FileAccess.file_exists(Game.slot_path(2))
	var raw := FileAccess.get_file_as_string(Game.slot_path(2)) if had else ""
	Game.new_progress(2)
	Game.progress.completed = 2
	Game.progress.scrolls = ["c1", "u0"]
	Game.progress.checkpoint = 3
	ok(Game.save_game(), "saves")
	Game.new_progress()
	ok(Game.load_game(2) and Game.progress.completed == 2 and Game.progress.checkpoint == 3 and Game.progress.difficulty == 2 and Game.progress.scrolls.size() == 2, "loads what was saved")
	if had:
		FileAccess.open(Game.slot_path(2), FileAccess.WRITE).store_string(raw)
	else:
		DirAccess.remove_absolute(Game.slot_path(2))
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_P
	Game.rebind("jump", ev)
	ok(Game.binding_name("jump") == "P", "rebinds a key")
	InputMap.action_erase_events("jump")
	Game.load_settings()
	ok(Game.binding_name("jump") == "P", "binding survives reload")
	DirAccess.remove_absolute(Game.SETTINGS_PATH_OVERRIDE)
