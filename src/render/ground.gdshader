shader_type spatial;
// Dirt lot and the grass round it. Vertex colour: light, grass (1) or dirt (0), wear of the racing line, distance haze.
// UV is in metres; UV2 holds the distance sideways from the racing line and how close a wall is (1 = touching).
render_mode unshaded;

uniform sampler2D ground : filter_linear_mipmap_anisotropic, repeat_enable; // Packed dirt, loose crumbs, grass
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform vec3 dirt;
uniform vec3 grass;
uniform vec3 haze = vec3(0.62, 0.72, 0.70);

varying vec3 light;

void vertex() {
	float l = COLOR.r * 1.6;
	light = l * mix(vec3(0.90, 0.97, 1.10), vec3(1.05, 1.00, 0.93), smoothstep(0.55, 1.15, l)); // Blue sky in the shade, warm sun
}

void fragment() {
	vec3 g = texture(ground, UV / 1.2).rgb * 2.0;
	float w = (texture(wear, UV.yx / 9.0).r - 0.5) * 5.0;
	float crumbs = smoothstep(0.35, 0.95, UV2.y + (g.g - 1.0) * 0.55 + w * 0.25);
	float worn = COLOR.b;
	float ruts = sin(UV2.x * 30.0 + w * 3.0);
	vec3 soil = dirt * g.r * (1.0 + w * 0.22);
	soil *= 1.0 - worn * (0.17 + 0.07 * ruts); // Packed dark and grooved by the cars
	soil = mix(soil, dirt * vec3(1.22, 1.20, 1.15) * g.g, max(crumbs * 0.85, 0.22 * (1.0 - worn)));
	float green = smoothstep(0.28, 0.72, COLOR.g + (g.g - 1.0) * 0.30 + w * 0.35);
	vec3 turf = grass * g.b * mix(vec3(1.0), vec3(1.35, 1.12, 0.80), clamp(0.35 + w * 0.8, 0.0, 1.0));
	vec3 paint = mix(mix(soil, turf, green) * light, haze, COLOR.a);
	if (!OUTPUT_IS_SRGB) { paint = pow(paint, vec3(2.2)); }
	ALBEDO = paint;
}
