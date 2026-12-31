shader_type spatial;
// Racing carpet of the club hall. `layout` was painted for the whole floor by tools/bake_carpet.py: paleness, shine, light.
// `fibre` is the pile close up: slopes in red and green, shade in blue.
render_mode unshaded;

uniform sampler2D layout : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fibre : filter_linear_mipmap, repeat_enable;
uniform vec2 half_size;
uniform vec3 dye = vec3(0.225, 0.222, 0.225);

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 big = texture(layout, UV / (half_size * 2.0) + 0.5).rgb;
	vec3 pile = texture(fibre, UV / 0.30).rgb;
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - at);
	vec2 slope = (pile.rg - 0.5) * 2.0;
	float lit = big.b * 1.6;
	float lean = 1.0 + 0.9 * dot(slope, to_eye.xz);                    // Fibres that face the eye look paler
	float low = 1.0 - to_eye.y;
	vec3 c = dye * (big.r * big.r * 4.0) * (pile.b * 2.0) * lean * (1.0 + 0.55 * low * low * low) * lit;
	c += 0.115 * big.g * low * low * low * lit; // Rubbered carpet has a dull shine at a low angle
	if (!OUTPUT_IS_SRGB) { c = pow(c, vec3(2.2)); }
	ALBEDO = c;
}
