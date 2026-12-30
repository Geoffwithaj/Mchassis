shader_type spatial;
// Everything in the venue that never moves. The hall lighting is worked out once per vertex by VenueMesh
// and stored in the vertex colour, so each pixel costs one texture read and no lighting.
render_mode unshaded;

uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 paint;

void vertex() {
	// Stored ready for the screen. The Compatibility renderer shows unlit colours as they are; the others want linear
	paint = COLOR.rgb * 1.25;
	if (!OUTPUT_IS_SRGB) { paint = pow(paint, vec3(2.2)); }
}

void fragment() {
	ALBEDO = texture(tex, UV).rgb * paint;
}
