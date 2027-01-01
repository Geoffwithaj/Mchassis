shader_type spatial;
// Wheels, wings, mirrors, lamps and whole formula bodies, merged into one mesh by CarMesh.
//   COLOR = paint, with how much it glows in alpha   UV = (gloss, metal)   UV2 = (how open to the light, how readily it gets dirty)
render_mode unshaded, cull_disabled;

#include "res://src/car/car_light.gdshaderinc"

varying vec3 world_normal;
varying vec3 world_pos;
varying vec3 pos;

void vertex() {
	pos = VERTEX;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = to_linear(COLOR.rgb);
	float mud = 0.0;
	if (dirt > 0.0) {
		mud = smoothstep(0.25, 0.75, dirt * UV2.y * (0.55 + 0.75 * dirt_noise(pos.zy)));
		col = mix(col, DIRT_COLOR, mud * 0.85);
	}
	vec3 n = normalize(world_normal);
	vec3 c = light_car(col, FRONT_FACING ? n : -n, normalize(CAMERA_POSITION_WORLD - world_pos), UV.x * (1.0 - mud * 0.9), UV.y * (1.0 - mud), UV2.x, 0.0);
	c = to_screen(c + col * COLOR.a * 1.5);
	if (OUTPUT_IS_SRGB) { c = pow(c, vec3(1.0 / 2.2)); }
	ALBEDO = c;
}
