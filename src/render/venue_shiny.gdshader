shader_type spatial;
// Like venue.gdshader, for painted concrete, plastic, vinyl and glass under the hall's tubes: adds their reflections.
render_mode unshaded;

#include "res://src/render/hall_light.gdshaderinc"

uniform sampler2D tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float shine = 0.5;
uniform float rough = 0.06;
uniform float creases = 0.0;  // Above 0 the texture holds slopes in red and green, and shade in blue
uniform vec3 cloth = vec3(1.0);

varying vec3 paint;
varying vec3 at;
varying vec3 n;

void vertex() {
	paint = COLOR.rgb * 1.25;
	at = VERTEX;
	n = NORMAL;
}

void fragment() {
	vec3 t = texture(tex, UV).rgb;
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - at);
	vec3 m = normalize(n);
	vec3 c = t * paint;
	float clean = smoothstep(0.15, 0.75, t.g);
	if (creases > 0.0) {
		vec2 slope = (t.rg - 0.5) * creases;
		m = normalize(vec3(-slope.x, 1.0, -slope.y));
		c = cloth * paint * (t.b * 2.0) * (1.0 + 0.55 * slope.y - 0.25 * slope.x);
		clean = 1.0;
	}
	float back = grazing(m, to_eye, 0.05) * shine * clean;
	c += (vec3(1.0, 1.02, 1.0) * tube_shine(at, reflect(-to_eye, m), rough) * 5.0 + 0.16) * back;
	if (!OUTPUT_IS_SRGB) { c = pow(c, vec3(2.2)); }
	ALBEDO = c;
}
