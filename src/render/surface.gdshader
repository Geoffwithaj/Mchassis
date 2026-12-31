shader_type spatial;
// Racing surface: fine grain up close, worn patches and scuffs further out, the darker line the cars take, and the
// joins between the rolls of carpet. UV is in metres.
render_mode unshaded;

uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform float grain_size = 0.9;
uniform float wear_size = 9.0;
uniform float wear_amount = 1.0;
uniform sampler2D line : filter_linear, repeat_disable; // How much each spot is driven on, over the whole track
uniform vec2 half_size = vec2(1.0);
uniform float line_amount = 0.42;
uniform float roll_width = 0.0; // 0 = no joins

varying float sheen;
varying vec3 paint;

void vertex() {
	// Stored ready for the screen. The Compatibility renderer shows unlit colours as they are; the others want linear
	paint = COLOR.rgb * 1.25;
	if (!OUTPUT_IS_SRGB) { paint = pow(paint, vec3(2.2)); }
	// Fibre looks paler at a low angle
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	sheen = 1.0 + 0.6 * pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 4.0);
}

void fragment() {
	float g = texture(grain, UV / grain_size).r * 2.0;
	float w = texture(wear, UV / wear_size).r * 2.0;
	float worn = texture(line, UV / (half_size * 2.0) + 0.5).r;
	float shade = g * mix(1.0, w, wear_amount) * sheen;
	shade *= 1.0 + line_amount * (0.28 - worn) * clamp(1.0 + (w - 1.0) * 2.5, 0.5, 1.5); // Dusty where nobody drives
	if (roll_width > 0.0) {
		float at = UV.y / roll_width + 0.5;
		float away = abs(fract(at) - 0.5) * roll_width;
		float blur = fwidth(UV.y) + 0.001;
		shade *= 1.0 - 0.40 * min(0.010 / blur, 1.0) * (1.0 - smoothstep(0.006, 0.006 + blur, away));
	}
	ALBEDO = paint * (OUTPUT_IS_SRGB ? shade : pow(shade, 2.2));
}
