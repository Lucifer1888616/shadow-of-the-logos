shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

global uniform float ps1_jitter;
global uniform float ps1_affine;
global uniform vec2 ps1_snap;
global uniform vec4 ps1_fog_color;
global uniform float ps1_fog_near;
global uniform float ps1_fog_far;
global uniform vec3 ps1_sun;
global uniform vec3 ps1_ambient;

uniform sampler2D albedo : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float dynamic_light = 1.0;
uniform float glow = 0.0;
uniform float fog_amount = 1.0;

varying vec2 uv_affine;
varying float w_affine;
varying float fog_f;
varying vec3 light;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * view;
	if (clip.w > 0.1) {
		vec2 ndc = clip.xy / clip.w;
		ndc = mix(ndc, round(ndc * ps1_snap * 0.5) / (ps1_snap * 0.5), ps1_jitter);
		clip.xy = ndc * clip.w;
	}
	POSITION = clip;
	// Clamped so that triangles crossing the near plane cannot blow up the UVs.
	w_affine = max(clip.w, 0.6);
	uv_affine = UV * w_affine;
	fog_f = clamp((length(view.xyz) - ps1_fog_near) / (ps1_fog_far - ps1_fog_near), 0.0, 1.0) * fog_amount;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 lit = ps1_ambient + vec3(0.75, 0.68, 0.55) * max(dot(n, normalize(ps1_sun)), 0.0);
	light = mix(vec3(1.0), lit, dynamic_light);
}

void fragment() {
	vec2 uv = mix(UV, uv_affine / w_affine, ps1_affine);
	vec4 tex = texture(albedo, uv) * tint;
	if (tex.a < 0.99) {
		// Screen-door transparency.
		int x = int(FRAGCOORD.x) % 2;
		int y = int(FRAGCOORD.y) % 2;
		float threshold = x == y ? (x == 0 ? 0.125 : 0.375) : (x == 0 ? 0.875 : 0.625);
		if (tex.a < threshold) { discard; }
	}
	vec3 c = tex.rgb * mix(COLOR.rgb * light, vec3(1.0), glow);
	ALBEDO = mix(c, ps1_fog_color.rgb, fog_f * (1.0 - glow * 0.5));
}
