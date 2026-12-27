extends Node
## Owns the low-resolution viewport, the menus and the running level.

var container := SubViewportContainer.new()
var view := SubViewport.new()
var world := Node.new()
var ui := CanvasLayer.new()
var hud := Hud.new()
var menu := Menu.new()
var level: Level
var runner: Runner
var last_mode := "mission"
var last_index := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	container.stretch = false
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var post := ShaderMaterial.new()
	post.shader = load("res://src/render/post.gdshader")
	container.material = post
	add_child(container)
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.handle_input_locally = false
	container.add_child(view)
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	view.add_child(world)
	view.add_child(ui)
	ui.add_child(hud)
	ui.add_child(menu)
	get_window().size_changed.connect(_layout)
	get_window().focus_exited.connect(func():
		if level and not menu.visible and DisplayServer.get_name() != "headless":
			pause_menu())
	Game.settings_changed.connect(_apply)
	_apply()
	title_menu()

func _apply() -> void:
	var s: Dictionary = Game.settings
	RenderingServer.global_shader_parameter_set("ps1_jitter", s.jitter)
	RenderingServer.global_shader_parameter_set("ps1_affine", s.affine)
	(container.material as ShaderMaterial).set_shader_parameter("dither", s.dither)
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if s.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
	Sfx.refresh()
	_layout()

func _layout() -> void:
	var res: Vector2i = Game.RESOLUTIONS.get(Game.settings.resolution, Vector2i(512, 384))
	view.size = res
	container.size = res
	# The coarse vertex grid stays coarse even in the high-resolution mode.
	RenderingServer.global_shader_parameter_set("ps1_snap", Vector2(res) * minf(1.0, 384.0 / res.y))
	var win := Vector2(get_window().size)
	var k := minf(win.x / res.x, win.y / res.y)
	container.scale = Vector2(k, k)
	container.position = ((win - Vector2(res) * k) * 0.5).floor()
	menu.queue_redraw()

func _mouse(captured: bool) -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE

func _unhandled_input(e: InputEvent) -> void:
	if level == null or menu.visible:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		level.player.rig.look(e.screen_relative)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_mouse(true)
	elif e.is_action_pressed("pause"):
		pause_menu()
	elif e.is_action_pressed("interact") and runner:
		runner.advance_dialogue()

# --- level lifecycle ----------------------------------------------------------

func unload() -> void:
	get_tree().paused = false
	if level:
		world.remove_child(level)
		level.queue_free()
	level = null
	runner = null
	hud.player = null
	hud.runner = null
	# Banners belong to the level that raised them.
	hud.toast_t = 0.0
	hud.title_t = 0.0

func _make_level(kind: String) -> Level:
	var l: Level
	if kind == "undercroft":
		l = Undercroft.new()
	elif kind == "harbor":
		l = Harbor.new()
	elif kind in ["subway", "lab"]:
		l = Underground.new()
		(l as Underground).lab = kind == "lab"
	elif kind.begins_with("construct"):
		l = Construct.new()
		(l as Construct).arena = kind == "construct_arena"
	elif kind.begins_with("citadel"):
		l = Citadel.new()
		(l as Citadel).hall = kind.trim_prefix("citadel").trim_prefix("_")
	elif kind == "tower":
		l = Tower.new()
	else:
		l = City.new()
		(l as City).quarter = kind.begins_with("quarter")
		(l as City).burning = kind == "quarter_fire"
	return l

## Builds the level, player, camera and mission.
func play(mode: String, index := 0, step := 0) -> void:
	unload()
	last_mode = mode
	last_index = index
	var kind := "city"
	if mode == "mission":
		kind = Missions.get_mission(index).level
	elif mode == "arena":
		kind = "quarter"
	level = _make_level(kind)
	world.add_child(level)
	level.build()
	RenderingServer.global_shader_parameter_set("ps1_fog_color", level.fog[0])
	RenderingServer.global_shader_parameter_set("ps1_fog_near", level.fog[1])
	RenderingServer.global_shader_parameter_set("ps1_fog_far", level.fog[2])
	RenderingServer.global_shader_parameter_set("ps1_ambient", level.ambient)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = level.fog[0]
	we.environment = env
	level.add_child(we)

	var player := Player.new()
	player.level = level
	level.player = player
	var rig := CameraRig.new()
	rig.target = player
	player.rig = rig
	level.add_child(player)
	level.add_child(rig)
	if level.has_sky:
		var sky := MeshKit.inst(MeshKit.prism(Vector2(130, 130), Vector2(130, 130), 72.0, 16, false),
			Mats.get_mat("sky", false, Color.WHITE, 1.0, 0.0), Vector3.ZERO, level)
		# Seen from inside: mirror it so the faces point inwards.
		sky.scale = Vector3(-1, 1, 1)
		sky.position.y = -10.0
		(sky.material_override as ShaderMaterial).set_shader_parameter("dynamic_light", 0.0)
		rig.sky = sky
	player.message.connect(hud.toast)

	runner = Runner.new()
	runner.mode = mode
	runner.index = index
	runner.level = level
	level.add_child(runner)
	hud.player = player
	hud.runner = runner
	runner.finished.connect(_finished)
	if mode == "mission":
		runner.data = Missions.get_mission(index)
		player.teleport(runner.checkpoint_pos(step) if step > 0 else level.spawn, level.spawn_yaw)
		hud.title_text = "%d. %s" % [index + 1, Missions.TITLES[index]]
		hud.title_t = 3.5
	else:
		player.teleport(level.spawn if mode == "trial" else Vector3(0, 0.1, 6), level.spawn_yaw)
	runner.start(step)
	Sfx.music(level.music if mode != "arena" else "music_boss")
	menu.hide()
	_mouse(true)

func _finished(success: bool) -> void:
	var ended := runner
	await get_tree().create_timer(1.2).timeout
	# Nothing to report if that run has been left or restarted meanwhile.
	if level == null or runner != ended or not is_instance_valid(ended):
		return
	_mouse(false)
	get_tree().paused = true
	var pr: Dictionary = Game.progress
	if not success:
		var at: int = runner.step
		menu.open("FALLEN", [
			["Retry from checkpoint", func(): play(last_mode, last_index, at)],
			["Restart", func(): play(last_mode, last_index)],
			["Quit to title", title_menu],
		], Callable(), runner.fail_reason)
		return
	if last_mode == "trial":
		var t := runner.clock
		if pr.best_trial <= 0.0 or t < pr.best_trial:
			pr.best_trial = t
		if t <= Runner.TRIAL_TARGET:
			pr.trial_beaten = true
		Game.save_game()
		menu.open("TRIAL COMPLETE", [["Run again", func(): play("trial")], ["Quit to title", title_menu]],
			Callable(), "Time %0.1f s. Best %0.1f s. Target %d s." % [t, pr.best_trial, Runner.TRIAL_TARGET])
		return
	pr.completed = maxi(pr.completed, last_index + 1)
	# A grade covers one unbroken run from the start of the mission.
	var graded := runner.started_at == 0
	var grade := runner.rank()
	var order := "CBAS"
	if graded and order.find(grade) > order.find(str(pr.ranks.get(str(last_index), ""))) :
		pr.ranks[str(last_index)] = grade
	elif graded and not pr.ranks.has(str(last_index)):
		pr.ranks[str(last_index)] = grade
	pr.mission = mini(last_index + 1, Missions.BUILT - 1)
	pr.checkpoint = 0
	Game.save_game()
	if last_index == Missions.TITLES.size() - 1:
		credits_menu(runner.results() if graded else "")
		return
	var items := []
	if last_index + 1 < Missions.BUILT:
		items.append(["Next mission", func(): play("mission", last_index + 1)])
	items.append(["Quit to title", title_menu])
	menu.open("MISSION COMPLETE", items, Callable(), "%s - saved.\n%s" % [Missions.TITLES[last_index],
		runner.results() if graded else "Play it through from the start to earn a grade."])

# --- menus --------------------------------------------------------------------

func title_menu() -> void:
	unload()
	_mouse(false)
	Sfx.music("music_menu")
	menu.opaque = true
	var items := [["New game", difficulty_menu, "Start the campaign from the first mission."]]
	if Game.progress.completed > 0 or Game.progress.checkpoint > 0:
		items.append(["Continue", func(): play("mission", Game.progress.mission, Game.progress.checkpoint)])
	items.append_array([
		["Load game", load_menu],
		["Missions", mission_menu],
		["Challenges", challenge_menu],
		["Costumes", costume_menu],
		["Archives", archive_menu],
		["Settings", func(): settings_menu(title_menu)],
		["Quit", func(): get_tree().quit()],
	])
	menu.open("GANJA MAN", items, Callable(), "The Pleiadian Wars: Shadow of the Logos")

func difficulty_menu() -> void:
	var items := []
	var notes := ["Enemies hit softly.", "The intended challenge.", "Enemies hit hard and endure."]
	for i in 3:
		items.append([Game.DIFFICULTY[i], func(): slot_menu(i), notes[i]])
	menu.open("DIFFICULTY", items, title_menu)

func slot_menu(difficulty: int) -> void:
	var items := []
	for i in 3:
		items.append(["Slot %d: %s" % [i + 1, Game.slot_summary(i)], func():
			Game.slot = i
			Game.new_progress(difficulty)
			Game.save_game()
			play("mission", 0), "A used slot is overwritten."])
	menu.open("CHOOSE A SAVE SLOT", items, difficulty_menu)

func load_menu() -> void:
	var items := []
	for i in 3:
		items.append(["Slot %d: %s" % [i + 1, Game.slot_summary(i)], func():
			if Game.load_game(i):
				title_menu()])
	menu.open("LOAD GAME", items, title_menu)

func mission_menu() -> void:
	var items := []
	for i in Missions.TITLES.size():
		var label := "%d. %s" % [i + 1, Missions.TITLES[i]]
		if i >= Missions.BUILT:
			items.append([label + "  -", Callable(), "Not yet built."])
		elif i <= Game.progress.completed:
			var best: String = str(Game.progress.ranks.get(str(i), ""))
			items.append([label + ("   [%s]" % best if best != "" else ""), func(): play("mission", i)])
		else:
			items.append([label + "  (locked)", Callable(), "Finish the mission before it."])
	if Game.progress.completed >= Missions.BUILT:
		items.push_front(["New Game Plus", func():
			Game.progress.ng_plus = true
			Game.save_game()
			play("mission", 0), "Start over with your unlocks. Enemies are tougher."])
	menu.open("MISSIONS", items, title_menu)

func credits_menu(grade: String) -> void:
	menu.opaque = true
	menu.open("THE END", [
		["New Game Plus", func():
			Game.progress.ng_plus = true
			Game.save_game()
			play("mission", 0), "Everything you unlocked stays. Foes are tougher."],
		["Quit to title", title_menu],
	], title_menu, "The Pleiadian Wars: Shadow of the Logos. Story after the books by the Logos.\n%s" % grade)

func challenge_menu() -> void:
	var best: float = Game.progress.best_trial
	menu.open("CHALLENGES", [
		["Rooftop time trial", func(): play("trial"), "Best: %s. Target %d s." % ["none" if best <= 0 else "%0.1f s" % best, Runner.TRIAL_TARGET]],
		["Temple arena", func(): play("arena"), "Endless waves. Best wave cleared: %d." % Game.progress.arena_best],
	], title_menu)

func costume_menu() -> void:
	var items := []
	for c in Game.COSTUMES:
		var open: bool = Game.costume_unlocked(c)
		var mark := "* " if Game.progress.costume == c.id else ""
		items.append([mark + c.name + ("" if open else "  (locked)"), func():
			if open:
				Game.progress.costume = c.id
				Game.save_game()
				costume_menu(), c.how])
	menu.open("COSTUMES", items, title_menu)

func archive_menu() -> void:
	menu.open("ARCHIVES", [
		["Character biographies", func(): entries_menu("BIOGRAPHIES", Lore.BIOS)],
		["Dossiers", func(): entries_menu("DOSSIERS", Lore.DOSSIERS)],
		["The Monad-Logos way", func(): entries_menu("THE WAY", Lore.WAY)],
		["Scrolls of Min-Hapi", func():
			var found := []
			for i in Lore.SCROLLS.size():
				var ids: Array = Game.progress.scrolls
				found.append(Lore.SCROLLS[i] if i < ids.size() else ["???", "Not yet found."])
			entries_menu("SCROLLS", found)],
	], title_menu)

func entries_menu(t: String, entries: Array) -> void:
	var items := []
	for e in entries:
		items.append([e[0], Callable(), e[1]])
	menu.open(t, items, archive_menu)

func pause_menu() -> void:
	if level == null:
		return
	get_tree().paused = true
	_mouse(false)
	menu.opaque = false
	menu.open("PAUSED", [
		["Resume", resume],
		["Restart from checkpoint", func(): play(last_mode, last_index, runner.step)],
		["Settings", func(): settings_menu(pause_menu)],
		["How to move", func(): controls_menu(pause_menu)],
		["Quit to title", title_menu],
	], resume, runner.objective_text())

func resume() -> void:
	get_tree().paused = false
	menu.hide()
	_mouse(true)

func settings_menu(back: Callable) -> void:
	var s: Dictionary = Game.settings
	var again := func():
		Game.apply_settings()
		settings_menu(back)
	var cycle := func(key: String, values: Array):
		s[key] = values[(values.find(s[key]) + 1) % values.size()]
		again.call()
	var onoff := func(v: bool): return "On" if v else "Off"
	var pct := func(v: float): return "%d%%" % roundi(v * 100)
	menu.open("SETTINGS", [
		["Resolution: %s" % s.resolution, func(): cycle.call("resolution", Game.RESOLUTIONS.keys())],
		["Vertex jitter: %s" % pct.call(s.jitter), func(): cycle.call("jitter", [0.0, 0.5, 1.0])],
		["Texture warping: %s" % pct.call(s.affine), func(): cycle.call("affine", [0.0, 0.4, 0.75, 1.0])],
		["Dithering: %s" % pct.call(s.dither), func(): cycle.call("dither", [0.0, 0.5, 1.0])],
		["Swinging: %s" % ("Assisted" if s.assisted_swing else "Physical"), func(): cycle.call("assisted_swing", [true, false]),
			"Assisted: the rope finds the sky when no wall is near, and pushes you along."],
		["Music: %s" % pct.call(s.music), func(): cycle.call("music", [0.0, 0.35, 0.7, 1.0])],
		["Sound: %s" % pct.call(s.sfx), func(): cycle.call("sfx", [0.0, 0.45, 0.9, 1.0])],
		["Mouse speed: %s" % pct.call(s.mouse), func(): cycle.call("mouse", [0.5, 1.0, 1.5, 2.0])],
		["Invert camera Y: %s" % onoff.call(s.invert_y), func(): cycle.call("invert_y", [false, true])],
		["Subtitles: %s" % onoff.call(s.subtitles), func(): cycle.call("subtitles", [true, false])],
		["Fullscreen: %s" % onoff.call(s.fullscreen), func(): cycle.call("fullscreen", [false, true])],
		["Controls", func(): controls_menu(func(): settings_menu(back))],
	], back)

func controls_menu(back: Callable) -> void:
	var help := {
		"move_forward": "Move. On a wall, climb.", "jump": "Jump. On a wall, leap off; holding Up, burst upward.",
		"light": "Punch combo. In the air, dive kick.", "heavy": "Kick. After two punches, uppercut. In the air, slam. Throws a bound foe.",
		"dodge": "Dodge; at the last moment it slows time. Lets go of walls.", "sprint": "Run. On walls, wall run.",
		"swing": "Hold in the air to swing on your rope. Jump reels in.", "zip": "Pull yourself to what you aim at. On a foe, a flying rope kick.",
		"shot": "Bind an enemy or strike machinery.", "yank": "Pull enemies or distant objects.",
		"barrier": "A woven hemp barrier.", "interact": "Takedown, suspend, finisher, next line.", "lock": "Lock on.", "special": "Seven Leaves: when the charge is full, tie up everyone nearby.",
	}
	var items := []
	for a in Game.ACTIONS:
		if a.begins_with("cam_"):
			continue
		items.append(["%s: %s" % [a.capitalize(), Game.binding_name(a)], func():
			menu.open("PRESS A KEY OR BUTTON", [["Waiting...", Callable()]])
			menu.capture = func(ev: InputEvent):
				Game.rebind(a, ev)
				controls_menu(back), help.get(a, "Select to rebind.")])
	menu.open("CONTROLS", items, back, "Select an action to rebind it.")
