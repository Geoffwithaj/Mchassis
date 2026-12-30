shader_type spatial;
// Soft contact shadows: black, with the strength in the vertex alpha.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = COLOR.a * COLOR.a * (3.0 - 2.0 * COLOR.a) * 0.62;
}
