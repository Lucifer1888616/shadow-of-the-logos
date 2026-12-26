extends Node
## xvfb-run godot --path . --rendering-driver opengl3 tests/strips.tscn -- <out dir>
## Film strips of movement as it plays in the game, seen from a fixed side camera.

var main: Node
var out := ""
var cam := Camera3D.new()
var look_up := 0.0

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func P() -> Player:
	return main.level.player

## Captures `count` crops, `gap` physics frames apart, following the hero.
func strip(name: String, side: Vector3, count := 8, gap := 4) -> void:
	var sheet: Image
	for i in count:
		cam.global_position = P().global_position + side
		cam.look_at(P().global_position + Vector3(0, look_up, 0))
		cam.make_current()
		await RenderingServer.frame_post_draw
		var img: Image = main.view.get_texture().get_image()
		var crop := img.get_region(Rect2i(img.get_width() / 2 - 80, img.get_height() / 2 - 112, 160, 224))
		if sheet == null:
			sheet = Image.create(160 * count, 224, false, crop.get_format())
		sheet.blit_rect(crop, Rect2i(0, 0, 160, 224), Vector2i(160 * i, 0))
		await frames(gap)
	sheet.save_png("%s/%s.png" % [out, name])

func stage() -> void:
	for a in Game.ACTIONS:
		Input.action_release(a)
	main.play("trial")
	await frames(5)
	main.runner.dialogue.clear()
	main.hud.visible = false
	cam.fov = 44
	if not cam.is_inside_tree():
		main.world.add_child(cam)
	RenderingServer.global_shader_parameter_set("ps1_ambient", Vector3(0.9, 0.88, 0.95))

func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	Game.SETTINGS_PATH_OVERRIDE = "user://test_settings.cfg"
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(10)
	var side := Vector3(5.5, 0.4, 0)

	await stage()
	P().teleport(Vector3(34, 0.1, 85), 0.0)
	await frames(30)
	Input.action_press("move_forward")
	await frames(30)
	await strip("a_run", side, 8, 3)
	Input.action_press("sprint")
	await frames(20)
	await strip("b_sprint", side, 8, 3)

	await stage()
	P().teleport(Vector3(34, 0.1, 85), 0.0)
	await frames(30)
	Input.action_press("jump")
	await strip("c_jump", side, 8, 7)

	await stage()
	P().teleport(Vector3(34, 0.1, 60), 0.0)
	await frames(30)
	for k in 3:
		get_tree().create_timer(0.02 + k * 0.28, true, true).timeout.connect(func():
			Input.action_press("light")
			await frames(2)
			Input.action_release("light"))
	await strip("d_combo", Vector3(4.0, 0.3, -1.5), 8, 5)

	await stage()
	var roof: Vector3 = main.level.roofs[0]
	var hit := P().ray(Vector3(roof.x, 4, roof.z + 16), Vector3(roof.x, 4, roof.z))
	var z: float = hit.position.z
	P().teleport(Vector3(roof.x, 3.0, z + 0.6), 0.0)
	P().attach_wall(Vector3(0, 0, 1), Vector3(roof.x, 3.0, z))
	Input.action_press("move_forward")
	await frames(8)
	await strip("e_climb", Vector3(3.5, 0.5, 3.5), 8, 4)
	P().global_position.y = 3.0
	P().global_position.x = roof.x - 6.0
	Input.action_release("move_forward")
	Input.action_press("move_right")
	Input.action_press("sprint")
	await frames(6)
	await strip("f_wallrun", Vector3(0.0, 4.5, 2.0), 8, 4)

	await stage()
	P().teleport(Vector3(-20, 5.4, 0.0), 0.0)
	P().attach_ceiling(P().ray(P().global_position, P().global_position + Vector3.UP * 4))
	Input.action_press("move_right")
	await frames(10)
	look_up = 0.4
	await strip("g_ceiling", Vector3(0, -0.6, 4.5), 8, 5)

	look_up = 0.0
	await stage()
	P().teleport(Vector3(34, 16, 90), 0.0)
	await frames(1)
	Input.action_press("swing")
	await strip("h_swing", Vector3(7.0, 0.5, 0), 8, 6)
	DirAccess.remove_absolute(Game.SETTINGS_PATH_OVERRIDE)
	get_tree().quit()
