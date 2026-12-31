shader_type spatial;
// The painted horizon of the dirt lots.
render_mode unshaded, cull_disabled;

uniform sampler2D tex : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec3 c = textureLod(tex, UV, 0.0).rgb;
	if (!OUTPUT_IS_SRGB) { c = pow(c, vec3(2.2)); }
	ALBEDO = c;
}
