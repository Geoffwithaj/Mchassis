// Light for everything on the car, worked out here instead of by the engine, so it looks the same in every
// renderer and a pixel costs no light, probe or texture. Colours come in as sRGB and are lit in linear light.

uniform float outdoor = 0.0; // 0 = hall with rows of ceiling lights, 1 = open sky
uniform float dirt = 0.0;    // 0 = clean, 1 = after a long run on loose dirt

const vec3 SUN = vec3(0.39, 0.83, 0.41); // Direction to the main light, up and to the front right of the hall

vec3 to_linear(vec3 c) {
	return c * c * (0.3 * c + 0.7);
}

// What a mirror facing along r would show: dark floor, walls, then lights or sky
vec3 surroundings(vec3 r) {
	float up = max(r.y, 0.0);
	vec3 floor_col = mix(vec3(0.035, 0.037, 0.042), vec3(0.12, 0.09, 0.06), outdoor);
	vec3 wall = mix(vec3(0.30, 0.29, 0.27), vec3(0.30, 0.35, 0.40), outdoor);
	vec3 top = mix(vec3(0.20, 0.21, 0.23), vec3(0.13, 0.26, 0.50), outdoor);
	vec3 c = mix(floor_col, mix(wall, top, sqrt(up)), smoothstep(-0.06, 0.10, r.y));
	// Rows of tube lights, seen in perspective on a flat ceiling
	vec2 at = r.xz / (up + 0.12);
	float row = abs(fract(at.x * 1.5 + 0.25) - 0.5);
	float gap = abs(fract(at.y * 0.45 + 0.1) - 0.5);
	float blur = fwidth(at.x) + fwidth(at.y); // Rows closer than a pixel melt into the ceiling instead of sparkling
	float tube = smoothstep(0.5, 0.15, blur) * smoothstep(0.17, 0.05, row) * smoothstep(0.44, 0.38, gap) * smoothstep(0.10, 0.40, up);
	return c + vec3(2.3, 2.3, 2.2) * tube * (1.0 - outdoor);
}

// n, v: world space normal and direction to the eye. gloss 0 = rubber, 1 = polished. occ: 0 = hidden from the light
vec3 light_car(vec3 albedo, vec3 n, vec3 v, float gloss, float metal, float occ) {
	float nv = clamp(dot(n, v), 0.0, 1.0);
	float sun = max(dot(n, SUN), 0.0);
	float strength = mix(0.80, 0.86, outdoor);
	vec3 ambient = mix(vec3(0.13, 0.125, 0.12), mix(vec3(0.56, 0.57, 0.59), vec3(0.38, 0.43, 0.50), outdoor), n.y * 0.5 + 0.5);
	vec3 c = albedo * (1.0 - metal * 0.75) * (ambient + sun * strength) * occ;

	float graze = min(1.0 - nv, 0.85); // Less than a true mirror at the very edge, which would sparkle
	graze *= graze;
	vec3 mirror = mix(vec3(0.045 + 0.60 * graze * graze), albedo, metal) * gloss;
	vec3 r = reflect(-v, n);
	c += surroundings(r) * mirror * mix(0.4, 1.0, occ);
	float spot = max(dot(r, SUN), 0.0);
	spot *= spot; spot *= spot; spot *= spot; spot *= spot;
	c += spot * spot * mix(0.10, 0.9, gloss * gloss) * (gloss + 0.05) * occ;
	return c;
}

const vec3 DIRT_COLOR = vec3(0.215, 0.118, 0.055);

float cell(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float blotches(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell(i), cell(i + vec2(1.0, 0.0)), f.x), mix(cell(i + vec2(0.0, 1.0)), cell(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Splashes about 2 cm across with finer specks on top, 0 to 1. p in metres
float dirt_noise(vec2 p) {
	return 0.6 * blotches(p * vec2(60.0, 90.0)) + 0.4 * blotches(p * 420.0);
}

// Ready for the screen: bright parts roll off instead of clipping. The Compatibility renderer shows unlit colours as they are
vec3 to_screen(vec3 c) {
	float top = max(max(c.r, c.g), c.b);
	float over = max(top - 0.75, 0.0);
	float kept = (min(top, 0.75) + 0.25 * over / (over + 0.25)) / max(top, 0.001);
	vec3 even = c * kept; // Keeps the colour of bright paint. Highlights still go white
	return mix(even, min(c, 1.0), 0.35);
}
