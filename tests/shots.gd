extends Node
## xvfb-run godot --path . --rendering-driver opengl3 tests/shots.tscn -- <out dir>

var main: Node
var out := ""

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_window().get_texture().get_image().save_png(out + "/" + n + ".png")
	print("shot ", n, " fps=", Engine.get_frames_per_second(), " draws=",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func P() -> Player:
	return main.level.player

func view(pos: Vector3, yaw: float, pitch := -0.2) -> void:
	P().teleport(pos, yaw)
	await frames(30)
	P().rig.yaw = yaw
	P().rig.pitch = pitch
	P().rig.idle_look = 0.0
	await frames(5)

func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	Game.SETTINGS_PATH_OVERRIDE = "user://test_settings.cfg"
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(20)
	await shot("01_title")
	main.play("trial")
	await frames(10)
	main.runner.dialogue.clear()
	await view(Vector3(17, 0.1, 60), 0.0, 0.0)
	await shot("02_street")
	await view(main.level.spawn, 0.6, -0.25)
	await shot("03_rooftop")
	P().teleport(Vector3(17, 14, 60), 0.0)
	Input.action_press("swing")
	await frames(28)
	await shot("04_swing")
	Input.action_release("swing")
	var roof: Vector3 = main.level.roofs[0]
	var hit := P().ray(Vector3(roof.x, 5, roof.z + 16), Vector3(roof.x, 5, roof.z))
	await view(Vector3(roof.x, 4.0, hit.position.z + 0.5), 0.0, -0.1)
	P().attach_wall(Vector3(0, 0, 1), Vector3(roof.x, 5.0, hit.position.z))
	await frames(20)
	await shot("05_wall")
	main.play("mission", 0)
	await frames(60)
	await shot("06_undercroft")
	main.play("mission", 0, 4)
	await frames(30)
	main.runner.dialogue.clear()
	await view(Vector3(0, 0.1, -30), 0.0, -0.3)
	await shot("07_combat")
	main.play("mission", 2, 3)
	await frames(30)
	main.runner.dialogue.clear()
	await view(Vector3(0, 0.1, 13), 0.0, -0.12)
	await frames(30)
	await shot("08_boss")
	main.pause_menu()
	await frames(3)
	await shot("09_pause")
	DirAccess.remove_absolute(Game.SETTINGS_PATH_OVERRIDE)
	get_tree().quit()
