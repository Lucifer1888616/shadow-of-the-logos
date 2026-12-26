extends Node
## xvfb-run godot --path . --rendering-driver opengl3 tests/models.tscn -- <out dir>
## Renders every figure and prop on a plain stage, for checking models and poses.

var out := ""
var vp := SubViewport.new()
var stage := Node3D.new()
var cam := Camera3D.new()

func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	vp.size = Vector2i(768, 384)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(stage)
	vp.add_child(cam)
	cam.fov = 30
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.33, 0.33, 0.4)
	vp.add_child(we)
	RenderingServer.global_shader_parameter_set("ps1_fog_near", 200.0)
	RenderingServer.global_shader_parameter_set("ps1_fog_far", 300.0)
	RenderingServer.global_shader_parameter_set("ps1_ambient", Vector3(0.66, 0.64, 0.72))
	RenderingServer.global_shader_parameter_set("ps1_sun", Vector3(0.35, 0.6, 0.75))
	RenderingServer.global_shader_parameter_set("ps1_snap", Vector2(768, 384))
	await Sheets.render(self)
	get_tree().quit()

func clear() -> void:
	for c in stage.get_children():
		stage.remove_child(c)
		c.queue_free()

func shot(n: String, at: Vector3, look: Vector3, settle := 0.6) -> void:
	cam.position = at
	cam.look_at(look)
	await get_tree().create_timer(settle).timeout
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [out, n])
