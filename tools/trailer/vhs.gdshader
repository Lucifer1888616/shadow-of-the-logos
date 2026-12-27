shader_type canvas_item;
// A worn tape of a 2002 commercial break.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float glitch = 0.0;

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float line = floor(uv.y * 240.0);
	uv.x += (noise(vec2(line, floor(TIME * 30.0))) - 0.5) * (0.0012 + glitch * 0.09);
	uv.x += sin(uv.y * 9.0 + TIME * 3.0) * 0.0006;
	// The tracking band that crawls up the picture.
	float band = smoothstep(0.03, 0.0, abs(fract(uv.y + TIME * 0.11) - 0.5));
	uv.x += band * 0.004;
	float split = 0.0022 + glitch * 0.02;
	vec3 c = vec3(texture(screen, uv + vec2(split, 0.0)).r, texture(screen, uv).g, texture(screen, uv - vec2(split, 0.0)).b);
	c *= 0.9 + 0.1 * step(0.5, fract(uv.y * 240.0));
	c += (noise(uv * 700.0 + TIME) - 0.5) * (0.06 + glitch * 0.4) + band * 0.04;
	vec2 v = SCREEN_UV - 0.5;
	c *= 1.0 - dot(v, v) * 0.45;
	COLOR = vec4(c * 1.06, 1.0);
}
