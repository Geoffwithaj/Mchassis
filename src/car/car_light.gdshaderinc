// Light for everything on the car, worked out here instead of by the engine, so it looks the same in every
// renderer and a pixel costs one small texture instead of lights and probes. Colours are lit in linear light.

uniform sampler2D room : filter_linear_mipmap, repeat_disable, hint_default_black; // What shiny parts mirror, see tools/car_bake/rooms.py
uniform float outdoor = 0.0; // 0 = hall with rows of ceiling lights, 1 = open sky
uniform float dirt = 0.0;    // 0 = clean, 1 = after a long run on loose dirt

const vec3 SUN = vec3(0.39, 0.83, 0.41); // Direction to the main light, up and to the front right of the hall

vec3 to_linear(vec3 c) {
	return c * c * (0.3 * c + 0.7);
}

// What a mirror facing along r would show. rough 0 = sharp, 1 = only a soft glow
vec3 surroundings(vec3 r, float rough) {
	vec3 a = r / (abs(r.x) + abs(r.y) + abs(r.z));
	vec2 at = a.xz - vec2(a.x < 0.0 ? -1.0 : 1.0, a.z < 0.0 ? -1.0 : 1.0) * max(-a.y, 0.0);
	vec3 step_r = fwidth(r);
	float lod = max(log2(max(step_r.x, max(step_r.y, step_r.z)) * 100.0 + 0.001), max(rough * 5.0, 0.7));
	vec3 c = textureLod(room, at * 0.5 + 0.5, lod).rgb;
	return c * c * 6.0;
}

// n, v: world space normal and direction to the eye. gloss 0 = rubber, 1 = polished. occ: 0 = hidden from the light
// flake: how much the paint glitters like a metallic, 0 to 1
vec3 light_car(vec3 albedo, vec3 n, vec3 v, float gloss, float metal, float occ, float flake) {
	float nv = clamp(dot(n, v), 0.0, 1.0);
	float sun = max(dot(n, SUN), 0.0);
	vec3 ambient = mix(mix(vec3(0.10, 0.098, 0.095), vec3(0.17, 0.14, 0.11), outdoor), mix(vec3(0.40, 0.41, 0.42), vec3(0.34, 0.39, 0.47), outdoor), n.y * 0.5 + 0.5);
	vec3 r = reflect(-v, n);
	float spot = max(dot(r, SUN), 0.0);
	float wide = spot * spot;
	wide *= wide;
	vec3 base = albedo * mix(1.0, 0.62 + 0.36 * nv + 0.45 * wide, flake);
	float open = occ * occ;
	vec3 c = base * (1.0 - metal * 0.85) * (ambient * occ + sun * mix(0.55, 0.92, outdoor) * smoothstep(0.15, 0.75, occ));

	float graze = 1.0 - nv;
	float edge = graze * graze;
	edge *= edge * graze;
	vec3 mirror = mix(vec3(0.04 + 0.50 * edge), albedo * (1.0 - edge) + edge, metal) * gloss;
	vec3 around = surroundings(r, 1.0 - gloss);
	around *= mix(around / (around + 0.7), vec3(1.0), metal); // Lacquer shows lamps and windows, not a grey film of the walls
	c += around * mirror * mix(0.15, 1.0, open);
	spot = wide * wide;
	spot *= spot;
	c += spot * spot * spot * spot * mix(0.04, 1.3, gloss * gloss) * gloss * open;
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

// Ready for the screen: bright parts roll off instead of clipping
vec3 to_screen(vec3 c) {
	float top = max(max(c.r, c.g), c.b);
	float over = max(top - 0.75, 0.0);
	float kept = (min(top, 0.75) + 0.25 * over / (over + 0.25)) / max(top, 0.001);
	vec3 even = c * kept; // Keeps the colour of bright paint. Highlights still go white
	return mix(even, min(c, 1.0), 0.15);
}
