shader_type spatial;
// Painted lexan shell with baked textures, made by tools/car_bake/bake.py. Three texture reads replace all the
// drawing body_shell.gdshader does per pixel, so it is both finer and cheaper. The textures hold the right half of the car.
render_mode unshaded, cull_disabled;

#include "res://src/car/car_light.gdshaderinc"

uniform sampler2D color_map : filter_linear_mipmap, repeat_disable;  // Fixed colours, share of paint
uniform sampler2D finish_map : filter_linear_mipmap, repeat_disable; // Accent distance, gloss, glass, openness to the light
uniform sampler2D relief_map : filter_linear_mipmap, repeat_disable; // Fine changes to the direction of the surface

uniform vec3 paint; // sRGB
uniform vec3 accent;
uniform float brake_glow = 0.5;
uniform vec4 arches; // front axle z, rear axle z, hole radius, axle height (metres)
uniform vec4 cabin;  // z of the first and last side window, y of the belt and roof (metres)
uniform float half_width = 0.08;
uniform vec4 plate;  // Door number in the texture: centre u, half width, v from, v to

varying vec3 pos;
varying vec3 normal;
varying vec3 eye;

void vertex() {
	pos = VERTEX;
	normal = NORMAL;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	// Wheel openings
	float arch = 1.0;
	if (abs(pos.x) > 0.045) {
		arch = length(vec2(min(abs(pos.z - arches.x), abs(pos.z - arches.y)), max(pos.y - arches.w, 0.0))) - arches.z;
		if (arch < 0.0) { discard; }
	}
	vec2 at = UV;
	if (pos.x < 0.0 && at.y > plate.z && at.y < plate.w && abs(at.x - plate.x) < plate.y) {
		at.x = 2.0 * plate.x - at.x; // Numbers read the right way round on both doors
	}
	vec4 base = texture(color_map, at);
	vec4 finish = texture(finish_map, UV);
	vec3 relief = texture(relief_map, UV).rgb * (255.0 / 127.0) - 128.0 / 127.0;

	float px = max(fwidth(finish.r), 0.004);
	vec3 coat = mix(to_linear(accent), to_linear(paint), smoothstep(-px, px, finish.r - 0.5));
	vec3 col = to_linear(base.rgb) + coat * base.a;
	float gloss = finish.g;
	float glass = finish.b;
	float metal = smoothstep(0.80, 1.0, gloss) * (1.0 - glass) * (1.0 - base.a);
	float occ = finish.a;
	occ *= mix(0.55, 1.0, smoothstep(0.0, 0.0016, arch)); // Cut edge of the shell

	float mud = 0.0;
	if (dirt > 0.0) {
		float low = 1.0 - smoothstep(0.008, 0.060, pos.y);
		float thrown = 1.0 - smoothstep(0.0, 0.035, arch);
		mud = smoothstep(0.3, 0.75, dirt * (0.62 * low + 0.45 * thrown + 0.75 * dirt_noise(pos.zy + vec2(0.0, abs(pos.x))) - 0.2 * glass)) * 0.9;
		col = mix(col, DIRT_COLOR, mud);
	}

	relief *= abs(relief);
	relief.x *= sign(pos.x);
	vec3 n = normalize(mat3(MODEL_MATRIX) * (normalize(normal) + relief));
	vec3 ray = normalize(pos - eye);
	vec3 c;
	if (FRONT_FACING) {
		vec3 v = -normalize(mat3(MODEL_MATRIX) * ray);
		if (glass > 0.02) { // Smoked windows: through them, light from the windows on the far side
			float reach = (half_width * 0.72 - pos.x * sign(ray.x)) / max(abs(ray.x), 0.05);
			vec3 far = pos + ray * reach;
			vec2 frame = smoothstep(vec2(0.0), vec2(0.004), vec2(min(far.z - cabin.x - (far.y - cabin.z) * 0.9, cabin.y - (far.y - cabin.z) * 0.9 - far.z), min(far.y - cabin.z, cabin.w - far.y)));
			col += vec3(0.020, 0.023, 0.026) * frame.x * frame.y * glass * (1.0 - mud);
			occ = mix(occ, 1.0, glass * 0.7);
		}
		c = light_car(col, n, v, gloss * (1.0 - mud * 0.9), metal * (1.0 - mud), occ, base.a);
		c += vec3(2.2, 0.05, 0.03) * brake_glow * max(base.r * base.r - 0.05 - base.g * 3.0, 0.0) * (1.0 - mud * 0.6); // Only the tail lamps are red here
	} else { // Inside of the shell, seen through the arches
		c = vec3(0.004);
	}
	c = to_screen(c);
	if (OUTPUT_IS_SRGB) { c = pow(c, vec3(1.0 / 2.2)); }
	ALBEDO = c;
}
