shader_type spatial;
// Trees and bushes: one card each, turned about its trunk to face the camera. VERTEX is the foot, UV2 the way to the corner.
render_mode unshaded, cull_disabled;

uniform sampler2D tex : filter_linear_mipmap;

varying vec3 paint;

void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - VERTEX;
	vec2 right = normalize(vec2(to_eye.z, -to_eye.x) + vec2(1e-5, 0.0));
	VERTEX += vec3(right.x * UV2.x, UV2.y, right.y * UV2.x);
	paint = COLOR.rgb * 1.6;
}

void fragment() {
	vec4 t = texture(tex, UV);
	vec3 c = t.rgb * paint;
	if (!OUTPUT_IS_SRGB) { c = pow(c, vec3(2.2)); }
	ALBEDO = c;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA = t.a;
}
