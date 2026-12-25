shader_type canvas_item;
// Ordered dithering down to 15-bit colour at the internal resolution.
uniform float dither = 1.0;
uniform float levels = 31.0;
const float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	ivec2 p = ivec2(UV / TEXTURE_PIXEL_SIZE);
	float d = (bayer[(p.x % 4) + (p.y % 4) * 4] / 16.0 - 0.47) * dither;
	vec3 c = texture(TEXTURE, UV).rgb;
	COLOR = vec4(floor(c * levels + d + 0.5) / levels, 1.0);
}
