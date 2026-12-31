shader_type spatial;
// Dirt lot and the grass round it. Vertex colour: light, grass (1) or dirt (0), wear of the racing line, distance haze.
// UV is in metres; UV2 holds the distance sideways from the racing line and how close a wall is (1 = touching).
render_mode unshaded;

uniform sampler2D ground : filter_linear_mipmap, repeat_enable; // Packed dirt, loose crumbs, grass
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform vec3 dirt;
uniform vec3 grass;
uniform vec3 haze = vec3(0.475, 0.487, 0.325); // The field in the painted horizon

varying vec3 packed;  // Colour of each kind of ground in this light, worked out once per vertex
varying vec3 loose;
varying vec3 turf;
varying vec3 mixing;  // Broad blotches, soft enough to read once per vertex: how far each point leans to crumbs, ruts and grass

void vertex() {
	float w = (textureLod(wear, UV.yx / 9.0, 3.0).r - 0.5) * 5.0;
	float l = COLOR.r * 1.6;
	vec3 light = l * mix(vec3(0.90, 0.97, 1.10), vec3(1.05, 1.00, 0.93), smoothstep(0.55, 1.15, l)); // Blue sky in the shade, warm sun
	packed = dirt * light * (1.0 + w * 0.22) * 2.0;
	loose = dirt * light * vec3(1.22, 1.20, 1.15) * 2.0;
	turf = grass * light * mix(vec3(1.0), vec3(1.35, 1.12, 0.80), clamp(0.35 + w * 0.8, 0.0, 1.0)) * 2.0;
	mixing = vec3((UV2.y + w * 0.25 - 0.95) * 2.0, UV2.x * 4.77 + w * 0.48, (COLOR.g + w * 0.35 - 0.62) * 2.8);
}

void fragment() {
	vec3 g = texture(ground, UV / 1.9, -0.5).rgb;
	float worn = COLOR.b;
	float ruts = abs(fract(mixing.y) * 4.0 - 2.0) - 1.0;
	float crumbs = clamp(mixing.x + g.g * 2.2, 0.0, 1.0);
	vec3 soil = packed * (g.r * (1.0 - worn * (0.17 + 0.07 * ruts))); // Packed dark and grooved by the cars
	soil = mix(soil, loose * g.g, max(crumbs * 0.85, 0.22 - 0.22 * worn));
	vec3 paint = mix(mix(soil, turf * g.b, clamp(mixing.z + g.g * 1.68, 0.0, 1.0)), haze, COLOR.a);
	if (!OUTPUT_IS_SRGB) { paint = pow(paint, vec3(2.2)); }
	ALBEDO = paint;
}
