shader_type spatial;
// Tarmac: stones up close, worn patches further out, and the darker line the cars take. UV is in metres.
render_mode unshaded;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D line : filter_linear, repeat_disable; // Over the whole track. Red: how much each spot is driven on, green: worn patches
uniform float grain_size = 1.5;
uniform vec2 half_size = vec2(1.0);
uniform float line_amount = 0.28;

varying vec3 paint;

void vertex() {
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	paint = COLOR.rgb * 2.5 * (1.0 + 0.6 * pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 4.0)); // Paler at a low angle
}

void fragment() {
	float g = texture(grain, UV / grain_size, -0.5).r;
	vec2 map = texture(line, UV / (half_size * 2.0) + 0.5).rg;
	float w = map.g * 2.0;
	vec3 c = paint * (g * w * (1.0 + line_amount * (0.28 - map.r) * clamp(w * 2.5 - 1.5, 0.5, 1.5))); // Dusty where nobody drives
	if (!OUTPUT_IS_SRGB) { c = pow(c, vec3(2.2)); }
	ALBEDO = c;
}
