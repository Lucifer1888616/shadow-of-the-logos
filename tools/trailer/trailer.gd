extends Node
## The commercial. Record with tools/trailer/record.sh.

const Overlay := preload("res://tools/trailer/overlay.gd")

var main: Node
var ui := Overlay.new()
var vhs := ColorRect.new()
var cam := Camera3D.new()
var voice := AudioStreamPlayer.new()
var vo_dir := ""
var rig_fn: Callable
var shot_t := 0.0

func _ready() -> void:
	vo_dir = OS.get_cmdline_user_args()[0]
	Game.SETTINGS_PATH_OVERRIDE = "user://trailer_settings.cfg"
	Game.settings.music = 0.22
	Game.settings.sfx = 0.55
	Game.settings.subtitles = false
	Game.new_progress()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.add_child(ui)
	var fx := CanvasLayer.new()
	fx.layer = 30
	add_child(fx)
	vhs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://tools/trailer/vhs.gdshader")
	vhs.material = m
	fx.add_child(vhs)
	add_child(voice)
	await run()
	DirAccess.remove_absolute(Game.SETTINGS_PATH_OVERRIDE)
	get_tree().quit()

func P() -> Player:
	return main.level.player

func _process(delta: float) -> void:
	shot_t += delta
	var m := vhs.material as ShaderMaterial
	m.set_shader_parameter("glitch", maxf(0.0, 1.0 - shot_t * 6.0))
	if main and main.level:
		# Dialogue boxes and banners stay out of the advert.
		if main.runner:
			main.runner.dialogue.clear()
		main.hud.title_t = 0.0
		if rig_fn.is_valid():
			rig_fn.call()

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func secs(s: float) -> void:
	await frames(int(s * 60.0))

## Speaks a line and waits until it has finished, plus `after` seconds.
func line(id: String, after := 0.25) -> void:
	var s := AudioStreamWAV.load_from_file("%s/%s.wav" % [vo_dir, id])
	voice.stream = s
	voice.volume_db = 2.0
	voice.play()
	await secs(s.get_length() + after)

func cut() -> void:
	ui.clear()
	shot_t = 0.0
	Sfx.play("whoosh", 1.4)

func level(mode: String, index := 0, step := 0) -> void:
	for a in Game.ACTIONS:
		Input.action_release(a)
	rig_fn = Callable()
	main.play(mode, index, step)
	main.hud.visible = false
	main.runner.over = true
	main.runner.marker.visible = false
	main.runner.target = Vector3.INF
	if cam.get_parent():
		cam.get_parent().remove_child(cam)
	main.world.add_child(cam)
	cam.current = true
	cam.fov = 60
	await frames(3)
	cam.make_current()
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	for n in get_tree().get_nodes_in_group("pickup"):
		n.queue_free()

func look(from: Vector3, at: Vector3) -> void:
	cam.make_current()
	cam.global_position = from
	cam.look_at(at)

func foe(kind: String, at: Vector3, face := Vector3(0, 0, 1), frozen := false) -> Enemy:
	var e: Enemy = main.level.enemy(kind, at + Vector3(0, 0.9, 0))
	e.facing = face
	if frozen:
		e.set_physics_process(false)
		if e.model:
			e.model.rotation.y = atan2(-face.x, -face.z)
	return e

func stand(at: Vector3, face: Vector3) -> void:
	P().teleport(at, 0.0)
	P().facing = face

func run() -> void:
	# 0. The warning.
	ui.card = "bars"
	shot_t = 0.0
	Sfx.music("music_boss")
	Sfx.play("danger")
	ui.say("WARNING!", Vector2(512, 360), 120, Color(1.0, 0.25, 0.15))
	ui.say("EXTREMELY RADICAL COMMERCIAL", Vector2(512, 470), 48, Color.WHITE, false, 0.0)
	await line("warn", 0.4)

	# 1. Plant thieves.
	cut()
	await level("mission", 2, 1)
	Sfx.music("music_city")
	for i in 4:
		foe("thug" if i != 2 else "brute", Vector3(-7.5 + i * 4.6, 0, 33.0), Vector3(0, 0, 1), true)
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Enemy).model.play("windup" if randf() < 0.5 else "ready")
	stand(Vector3(0, 0.1, 80), Vector3(0, 0, -1))
	rig_fn = func(): look(Vector3(-8.0 + shot_t * 3.0, 2.2, 39.5), Vector3(-2.0 + shot_t * 1.5, 1.2, 31.0))
	ui.say("PLANT THIEVES?!", Vector2(512, 140), 96, Color(1.0, 0.86, 0.1), false, -0.08)
	await line("thieves", 0.3)

	# 2. The doctor.
	cut()
	await level("mission", 2, 1)
	for i in 3:
		foe("drone", Vector3(-4.0 + i * 4.0, 2.2 + (i % 2), -2.0), Vector3(0, 0, 1), true)
	var pylon := Breakable.new()
	pylon.position = Vector3(0, 1.5, 4)
	pylon.size = Vector3(1.0, 3.0, 1.0)
	main.level.add_child(pylon)
	stand(Vector3(0, 0.1, 80), Vector3(0, 0, -1))
	rig_fn = func(): look(Vector3(sin(shot_t * 0.5) * 7.0, 1.0, 12.0 - shot_t * 1.2), Vector3(0, 2.6, 0))
	ui.say("BLACK RESIN?!", Vector2(512, 650), 100, Color(0.85, 0.4, 1.0), false, 0.07)
	await line("voss", 0.3)

	# 3. Then you need...
	cut()
	ui.card = "black"
	await line("then", 0.35)
	cut()
	await level("mission", 2, 1)
	main.level.find_children("*", "", true, false).filter(func(n): return n is Traffic.Pedestrian).map(func(n): n.queue_free())
	stand(Vector3(0, 0.1, 4), Vector3(0, 0, 1))
	await frames(10)
	Sfx.play("boom")
	rig_fn = func(): look(Vector3(sin(shot_t * 0.8) * 1.4, 0.6, 4.0 + 3.0 - minf(shot_t, 1.6) * 0.5), Vector3(0, 0.95, 4))
	Fx.burst(main.level, Vector3(0, 1.0, 4), Color(0.5, 1.0, 0.3), 60, 8.0, 0.1, 1.2, 2.0)
	ui.say("GANJA MAN!", Vector2(512, 690), 140, Color(0.55, 1.0, 0.2), false, -0.05)
	await line("name", 0.9)

	# 4. Features, up close.
	var head := func(): return P().model.head.global_position + Vector3(0, 0.15, 0)
	P().facing = Vector3(0, 0, 1)
	for f in [["head", "SHAVED HEAD!", Vector3(0.25, 0.55, 0.85), 0.07], ["eyes", "BLUE EYES!", Vector3(0.0, 0.02, 0.6), 0.02], ["skull", "HALF A SKULL!", Vector3(-0.28, -0.04, 0.72), -0.05]]:
		cut()
		var off: Vector3 = f[2]
		var lift: float = f[3]
		cam.fov = 40
		rig_fn = func(): look(head.call() + off * (1.0 - minf(shot_t, 1.0) * 0.12), head.call() + Vector3(0, lift, 0))
		ui.say(f[1], Vector2(512, 690), 90, Color.WHITE if f[0] != "eyes" else Color(0.4, 0.75, 1.0), false, 0.04)
		Sfx.play("punch")
		await line(f[0], 0.45)

	# 5. The rope.
	cut()
	await level("trial")
	Sfx.music("music_city")
	P().teleport(Vector3(34, 17, 90), 0.0)
	await frames(2)
	rig_fn = func():
		# Swing, release at the top, catch again.
		if P().velocity.y > 4.0 and P().state == Player.S.SWING and P().global_position.y > 17.0:
			Input.action_release("swing")
		else:
			Input.action_press("swing")
		var side := Vector3(3.6, 0.8, 2.6 - shot_t * 0.4)
		look(P().global_position + side, P().global_position + Vector3(0, 0.5, -0.5))
	ui.say("REAL* ROPE!", Vector2(250, 130), 72, Color.WHITE, true, -0.14)
	ui.small("*Rope is not real. Nothing here is real. Professional prophet on a closed rooftop. Do not attempt. Seriously, you have no rope wrists.")
	await line("swing", 0.5)
	ui.say("DO NOT SMOKE THE ROPE", Vector2(512, 660), 58, Color(1.0, 0.3, 0.2), false, 0.0)
	await line("smoke", 0.7)

	# 6. Fighting.
	cut()
	await level("mission", 2, 1)
	Sfx.music("music_boss")
	stand(Vector3(0, 0.1, 40), Vector3(0, 0, -1))
	await frames(5)
	var first := foe("thug", Vector3(0, 0, 38.3))
	for p in [Vector3(-4, 0, 37), Vector3(4, 0, 38), Vector3(-3, 0, 43), Vector3(3.5, 0, 43)]:
		foe("thug", p)
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Enemy).hp = 900.0
		(n as Enemy).cooldown = 30.0
		(n as Enemy).alert()
	main.hud.visible = true
	rig_fn = func():
		P().hp = P().max_hp
		P().invuln = 0.0
		look(Vector3(3.4 - shot_t * 0.3, 2.0, 41.8), Vector3(-0.2, 0.9, 39.2))
	ui.say("PUNCH GUYS!", Vector2(250, 190), 56, Color(1.0, 0.86, 0.1), false, -0.12)
	var talk := line.bind("fight", 0.2)
	talk.call()
	for kind in ["light", "light", "heavy"]:
		if is_instance_valid(first):
			P().facing = (first.global_position - P().global_position).slide(Vector3.UP).normalized()
		P().attack(kind)
		await secs(0.42)
	ui.say("KICK GUYS!", Vector2(780, 250), 56, Color(1.0, 0.6, 0.1), false, 0.1)
	P().attack("heavy")
	await secs(0.8)
	ui.say("EVERY GUY!", Vector2(512, 690), 84, Color(0.55, 1.0, 0.2), true, -0.04)
	P().state = Player.S.GROUND
	P().bloom = 100.0
	P().seven_leaves()
	await secs(1.8)

	# 7. The goddess.
	cut()
	await level("mission", 0, 1)
	var hapi := MinHapi.new().appear()
	hapi.life = 60.0
	hapi.scale = Vector3.ONE * 2.0
	hapi.rotation.y = PI
	hapi.position = Vector3(0, 9.6, -2)
	main.level.add_child(hapi)
	stand(Vector3(12, 0.1, 30), Vector3(0, 0, -1))
	Sfx.music("music_sanctuary")
	Sfx.play("alien", 0.6)
	rig_fn = func(): look(Vector3(sin(shot_t * 0.3) * 1.5, 11.2 + minf(shot_t * 0.3, 1.6), 5.0 - minf(shot_t * 0.15, 1.0)), Vector3(0, 11.9 + minf(shot_t * 0.2, 0.7), -2))
	ui.say("GODDESS MIN-HAPI!", Vector2(512, 690), 76, Color(1.0, 0.86, 0.3), false, 0.0)
	await line("goddess", 0.3)
	ui.say("7 ARMS!", Vector2(195, 190), 76, Color.WHITE, true, -0.16)
	ui.say("LEADING BRAND: 2", Vector2(815, 150), 34, Color(0.8, 0.8, 0.8), false, 0.08)
	await line("arms", 0.5)
	# The advert goes quiet for her.
	ui.clear()
	Sfx.music("music_menu")
	ui.say("\"The herb is not a throne.\"", Vector2(512, 640), 46, Color(0.7, 1.0, 0.8), false, 0.0)
	ui.say("\"The looking is yours.\"", Vector2(512, 705), 46, Color(0.7, 1.0, 0.8), false, 0.0)
	await line("throne", 0.9)
	ui.say("...whoa.", Vector2(830, 200), 54, Color.WHITE, false, 0.1)
	await line("deep", 0.6)

	# 8. The plant, four times.
	cut()
	Sfx.music("music_city")
	await level("mission", 0, 1)
	stand(Vector3(0, 0.1, 40), Vector3(0, 0, -1))
	rig_fn = func(): look(Vector3(-7.0, 2.6, 30.0 - shot_t * 3.0), Vector3(-13.0, 1.4, 22.0 - shot_t * 3.0))
	ui.say("GANJA!", Vector2(512, 400), 190, Color(0.55, 1.0, 0.2), true, -0.08)
	await line("ganja", 0.35)
	cut()
	ui.card = "end"
	ui.say("IN THE STORY!", Vector2(512, 620), 90)
	await line("g1", 0.3)
	cut()
	rig_fn = func(): look(Vector3(-6.0, 3.0, 27.0 - shot_t * 4.0), Vector3(-12.5, 1.2, 20.0 - shot_t * 4.0))
	ui.say("IN THE BASEMENT!", Vector2(512, 660), 80, Color(1.0, 0.86, 0.1), false, 0.06)
	await line("g2", 0.3)
	cut()
	await level("trial")
	var roof: Vector3 = main.level.roofs[0]
	stand(roof + Vector3(-3.7, 0.1, 7.8), Vector3(0, 0, 1))
	P().model.play("ready")
	rig_fn = func(): look(roof + Vector3(-3.7 + shot_t, 2.6, 12.5), roof + Vector3(-3.7, 0.9, 6.0))
	ui.say("ON THE ROOF!", Vector2(512, 660), 90, Color.WHITE, false, -0.06)
	await line("g3", 0.3)
	cut()
	cam.fov = 40
	rig_fn = func():
		var c := P().global_position + Vector3(0, 0.3, 0)
		look(c + Vector3(0, 0.1, 1.5 - minf(shot_t, 0.5)), c)
	ui.say("ON HIS SHIRT!", Vector2(512, 690), 90, Color(0.55, 1.0, 0.2), false, 0.05)
	await line("g4", 0.45)

	# 9. The boss.
	cut()
	await level("mission", 2, 3)
	Sfx.music("music_boss")
	for n in get_tree().get_nodes_in_group("enemy"):
		n.queue_free()
	await frames(2)
	var jackal := foe("jackal", Vector3(0, 0, 0), Vector3(0, 0, 1), true)
	jackal.model.play("windup")
	stand(Vector3(0, 0.1, 60), Vector3(0, 0, -1))
	rig_fn = func(): look(Vector3(1.8 - shot_t * 0.4, 0.7, 4.4 - shot_t * 0.4), Vector3(0, 1.4, 0))
	ui.say("IRON JACKAL!", Vector2(512, 660), 100, Color(1.0, 0.55, 0.15), false, -0.07)
	Sfx.play("machine")
	await line("boss", 0.1)
	ui.say("(he brought a scale)", Vector2(512, 725), 34, Color.WHITE, false, 0.0)
	await secs(0.9)

	# 10. Buy it.
	cut()
	ui.card = "end"
	Sfx.music("music_city")
	Sfx.play("boom")
	ui.say("GANJA MAN", Vector2(512, 440), 130, Color(0.55, 1.0, 0.2), false, 0.0)
	ui.say("THE PLEIADIAN WARS: SHADOW OF THE LOGOS", Vector2(512, 500), 34, Color.WHITE, false, 0.0)
	ui.say("AVAILABLE NOW ON GITHUB!", Vector2(512, 590), 56, Color(1.0, 0.86, 0.1), false, -0.03)
	ui.say("LINUX  +  WINDOWS", Vector2(512, 660), 36, Color.WHITE, false, 0.0)
	await line("buy", 0.6)
	ui.small("Missions 1-10 of 20. Missions 11-20 not included because they do not exist yet. Mature content: cannabis themes. For adults only. Do not operate heavy rope.")
	await line("fine", 2.2)
	cut()
	ui.card = "black"
	await secs(0.5)
