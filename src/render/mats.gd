class_name Mats
## Shared PS1 materials, cached by texture and settings.

static var _cache := {}
const SHADER := preload("res://src/render/ps1.gdshader")

static func tex(name: String) -> Texture2D:
	return load("res://assets/tex/%s.png" % name)

static func get_mat(name: String, dynamic := true, tint := Color.WHITE, glow := 0.0, fog := 1.0) -> ShaderMaterial:
	var key := "%s|%s|%s|%s|%s" % [name, dynamic, tint.to_html(), glow, fog]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("albedo", tex(name))
		m.set_shader_parameter("dynamic_light", 1.0 if dynamic else 0.0)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("fog_amount", fog)
		_cache[key] = m
	return _cache[key]

static func color(c: Color, glow := 0.0) -> ShaderMaterial:
	return get_mat("white", true, c, glow)
