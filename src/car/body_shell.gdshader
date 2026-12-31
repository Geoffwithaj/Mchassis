shader_type spatial;
// Painted lexan shell. The mesh carries real-car millimetres in its UVs, so glass, lamps, grilles and
// panel gaps are drawn as smooth-edged shapes in real dimensions and stay sharp at any distance.
//   UV  = (Z behind front axle, Y above ground)   UV2 = (X from centreline, section position)
//   section position: 0..1 lower side, 1..2 cabin side, 2..3 hood / roof / deck
render_mode unshaded, cull_disabled;

#include "res://src/car/car_light.gdshaderinc"

const int MAX_POLY = 8;
const int MAX_DECALS = 30;
const int MAX_LINES = 12;

uniform vec3 paint; // sRGB
uniform vec3 accent;
uniform int race_number = 7;
uniform float brake_glow = 0.5;

uniform vec2 window_a[MAX_POLY];
uniform int window_a_count = 0;
uniform vec2 window_b[MAX_POLY];
uniform int window_b_count = 0;
uniform vec4 front_glass; // z at base, z at top, half width at base, half width at top
uniform vec4 rear_glass;
uniform vec2 glass_len;   // sloped length of front / rear glass

uniform vec4 decal_box[MAX_DECALS];  // centre, half size
uniform vec4 decal_kind[MAX_DECALS]; // corner radius, kind, face, outline width (0 = filled)
uniform int decal_count = 0;
uniform vec4 lines[MAX_LINES];       // side panel gaps
uniform int line_count = 0;

uniform vec4 stripes;     // two centre stripes on the upper surfaces: inner x, outer x, z from, z to
uniform vec4 side_band;   // y bottom, y top, z from, z to
uniform vec2 roof_zone;   // contrast roof: z from, z to
uniform vec2 nose_tail;   // z limits of the front / rear faces

uniform vec4 arches;      // front axle z, rear axle z, hole radius, axle height (metres, model space)
uniform float arch_trim = 0.0;
uniform vec3 creases;     // height of the bumper edge at the front and rear, and of the line along the doors

varying vec3 pos;
varying vec3 world_normal;
varying vec3 world_pos;
varying vec3 car_up;

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_poly(vec2 p, vec2 v[MAX_POLY], int n) {
	float d = dot(p - v[0], p - v[0]);
	float s = 1.0;
	int j = n - 1;
	for (int i = 0; i < n; i++) {
		vec2 e = v[j] - v[i];
		vec2 w = p - v[i];
		vec2 b = w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
		d = min(d, dot(b, b));
		bvec3 c = bvec3(p.y >= v[i].y, p.y < v[j].y, e.x * w.y > e.y * w.x);
		if (all(c) || all(not(c))) {
			s = -s;
		}
		j = i;
	}
	return s * sqrt(d);
}

float sd_glass(vec4 g, float len, float x, float z) {
	float t = (z - g.x) / (g.y - g.x);
	float hw = mix(g.z, g.w, clamp(t, 0.0, 1.0));
	return sd_box(vec2(x, (t - 0.5) * len), vec2(hw, len * 0.5), 35.0);
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

// Distance to a digit 100 wide and 180 tall made of straight strokes, as on a race plate
float sd_digit(vec2 p, int n) {
	// Strokes lit for 0 to 9: top, upper right, lower right, bottom, lower left, upper left, middle
	const int LIT[10] = int[10](63, 6, 91, 79, 102, 109, 125, 7, 127, 111);
	int bits = LIT[n];
	float d = 1e6;
	if ((bits & 1) != 0) { d = min(d, sd_box(p - vec2(0.0, 76.0), vec2(50.0, 14.0), 3.0)); }
	if ((bits & 2) != 0) { d = min(d, sd_box(p - vec2(36.0, 45.0), vec2(14.0, 45.0), 3.0)); }
	if ((bits & 4) != 0) { d = min(d, sd_box(p - vec2(36.0, -45.0), vec2(14.0, 45.0), 3.0)); }
	if ((bits & 8) != 0) { d = min(d, sd_box(p - vec2(0.0, -76.0), vec2(50.0, 14.0), 3.0)); }
	if ((bits & 16) != 0) { d = min(d, sd_box(p - vec2(-36.0, -45.0), vec2(14.0, 45.0), 3.0)); }
	if ((bits & 32) != 0) { d = min(d, sd_box(p - vec2(-36.0, 45.0), vec2(14.0, 45.0), 3.0)); }
	if ((bits & 64) != 0) { d = min(d, sd_box(p, vec2(50.0, 14.0), 3.0)); }
	return d - 4.0; // Rounded, heavier strokes
}

void vertex() {
	pos = VERTEX;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	car_up = MODEL_MATRIX[1].xyz;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float z = UV.x;
	float y = UV.y;
	float x = abs(UV2.x);
	float section = UV2.y;
	float px = max(max(fwidth(UV.x), fwidth(UV.y)), fwidth(UV2.x)) * 0.75 + 0.5;

	// Wheel openings
	float dz = min(abs(pos.z - arches.x), abs(pos.z - arches.y));
	float dy = max(pos.y - arches.w, 0.0);
	float arch = length(vec2(dz, dy)) - arches.z;
	if (section < 1.0 && abs(pos.x) > 0.045 && arch < 0.0) {
		discard;
	}

	vec3 col = paint;
	float rough = 0.22;
	float metal = 0.0;
	float coat = 1.0;
	vec3 glow = vec3(0.0);

	// Livery
	bool upper = section > 1.55;
	if (upper) {
		float s = max(max(stripes.x - x, x - stripes.y), max(stripes.z - z, z - stripes.w));
		col = mix(accent, col, smoothstep(-px, px, s));
	}
	if (section > 1.05) {
		float r = max(roof_zone.x - z, z - roof_zone.y);
		if (roof_zone.y > roof_zone.x) {
			col = mix(accent, col, smoothstep(-px, px, max(r, (1.88 - section) * 300.0)));
		}
	}
	if (section < 1.0) {
		float b = max(max(side_band.x - y, y - side_band.y), max(side_band.z - z, z - side_band.w));
		col = mix(accent, col, smoothstep(-px, px, b));
	}

	// Panel gaps
	bool side = section < 1.9 && z > nose_tail.x && z < nose_tail.y;
	if (side) {
		for (int i = 0; i < line_count; i++) {
			float l = sd_segment(vec2(z, y), lines[i].xy, lines[i].zw) - 2.5;
			col = mix(col * 0.12, col, smoothstep(-px, px, l));
		}
	}

	// Lamps, grilles, bumpers, badges
	for (int i = 0; i < decal_count; i++) {
		int face = int(decal_kind[i].z);
		vec2 p;
		if (face == 0) {
			if (z > nose_tail.x) { continue; }
			p = vec2(x, y);
		} else if (face == 1) {
			if (z < nose_tail.y) { continue; }
			p = vec2(x, y);
		} else if (face == 2) {
			if (section < 1.6) { continue; }
			p = vec2(x, z);
		} else {
			if (section > 1.0) { continue; }
			p = vec2(z, y);
		}
		// Shapes on the centreline are mirrored about x = 0
		vec2 off = abs(p - decal_box[i].xy) - decal_box[i].zw;
		if (max(off.x, off.y) > px + decal_kind[i].w) { continue; }
		float d = sd_box(p - decal_box[i].xy, decal_box[i].zw, decal_kind[i].x);
		if (decal_kind[i].w > 0.0) {
			d = abs(d) - decal_kind[i].w;
		}
		float m = 1.0 - smoothstep(-px, px, d);
		if (m <= 0.0) { continue; }
		int kind = int(decal_kind[i].y);
		vec3 c = vec3(0.02, 0.02, 0.024);
		float r = 0.6;
		float mt = 0.0;
		float ct = 0.0;
		vec3 g = vec3(0.0);
		float inner = clamp(-d / 40.0, 0.0, 1.0);
		if (kind == 1) {        // headlamp
			// Chrome bowl around a bright bulb, behind clear glass
			vec2 q = (p - decal_box[i].xy) / min(decal_box[i].z, decal_box[i].w);
			q.x -= clamp(q.x, 1.0 - decal_box[i].z / decal_box[i].w, decal_box[i].z / decal_box[i].w - 1.0) * step(decal_box[i].w, decal_box[i].z);
			float bowl = dot(q, q);
			c = mix(vec3(0.86, 0.88, 0.90), vec3(0.42, 0.46, 0.52), smoothstep(0.15, 0.85, bowl) * (0.75 - 0.35 * q.y));
			r = 0.08; ct = 1.0; g = vec3(0.55, 0.53, 0.46) * smoothstep(0.35, 0.0, bowl);
		} else if (kind == 2) { // chrome
			c = vec3(0.82, 0.84, 0.87); r = 0.16; mt = 0.85;
		} else if (kind == 3) { // indicator
			c = vec3(0.95, 0.42, 0.04); r = 0.12; ct = 1.0;
		} else if (kind == 4) { // tail / brake lamp
			c = vec3(0.62, 0.02, 0.03); r = 0.12; ct = 1.0; g = vec3(0.5, 0.012, 0.008) * brake_glow * (0.35 + 0.65 * inner);
		} else if (kind == 5) { // accent colour
			c = accent; r = 0.22; ct = 1.0;
		} else if (kind == 6) { // white (plate, reversing lamp)
			c = vec3(0.9); r = 0.4;
		} else if (kind == 7) { // glass
			c = vec3(0.06, 0.07, 0.085); r = 0.05; ct = 1.0;
		} else if (kind == 8) { // red pinstripe
			c = vec3(0.8, 0.03, 0.03); r = 0.3;
		} else if (kind == 9) { // panel gap
			c = col * 0.18;
		} else if (kind == 10) { // slatted grille
			c = mix(vec3(0.015), vec3(0.16), smoothstep(0.35, 0.65, abs(fract(y / 34.0) - 0.5) * 2.0));
		} else if (kind == 11) { // race number on a white plate
			float flip = face == 3 ? -sign(UV2.x) : 1.0;
			vec2 q = vec2(face == 3 ? p.x - decal_box[i].x : UV2.x - decal_box[i].x, p.y - decal_box[i].y) * vec2(flip, face == 2 ? -1.0 : 1.0);
			q *= 128.0 / decal_box[i].w;
			float ink = race_number > 9 ? min(sd_digit(q + vec2(64.0, 0.0), race_number / 10), sd_digit(q - vec2(64.0, 0.0), race_number % 10)) : sd_digit(q, race_number);
			c = mix(vec3(0.03), vec3(0.95), smoothstep(-px, px, ink * decal_box[i].w / 128.0));
			r = 0.3; ct = 0.6;
		}
		col = mix(col, c, m);
		rough = mix(rough, r, m);
		metal = mix(metal, mt, m);
		coat = mix(coat, ct, m);
		glow = mix(glow, g, m);
	}

	// Glass, with a black rubber surround
	float glass = 1e6;
	if (section > 1.0 && section < 2.35) {
		if (window_a_count > 2) { glass = min(glass, sd_poly(vec2(z, y), window_a, window_a_count) - 14.0); }
		if (window_b_count > 2) { glass = min(glass, sd_poly(vec2(z, y), window_b, window_b_count) - 14.0); }
	}
	if (section > 2.0) {
		if (glass_len.x > 0.0) { glass = min(glass, sd_glass(front_glass, glass_len.x, x, z)); }
		if (glass_len.y > 0.0) { glass = min(glass, sd_glass(rear_glass, glass_len.y, x, z)); }
	}
	float rubber = 1.0 - smoothstep(-px, px, glass - 13.0);
	col = mix(col, vec3(0.02), rubber);
	rough = mix(rough, 0.6, rubber);
	coat = mix(coat, 0.0, rubber);
	float pane = 1.0 - smoothstep(-px, px, glass);
	col = mix(col, vec3(0.035, 0.045, 0.055), pane);
	rough = mix(rough, 0.05, pane);
	metal = mix(metal, 0.0, pane);
	coat = mix(coat, 1.0, pane);

	// Arch lip
	float occ = 1.0;
	if (section < 1.0) {
		float trim = 1.0 - smoothstep(-0.0003, 0.0003, arch - max(arch_trim, 0.0008));
		col = mix(col, vec3(0.03), trim);
		rough = mix(rough, 0.6, trim);
		coat = mix(coat, 0.0, trim);
		occ = mix(0.62, 1.0, smoothstep(0.0, 0.007, arch)); // The panel turns in towards the wheel
	}
	occ *= mix(0.45, 1.0, smoothstep(0.0, 0.028, pos.y)); // Near the ground less light gets in
	occ = mix(occ, 1.0, pane);

	// Dirt thrown up by the wheels: thick on the sills and behind the arches, thin on top
	float mud = 0.0;
	if (dirt > 0.0) {
		float low = 1.0 - smoothstep(0.008, 0.060, pos.y);
		float thrown = (1.0 - smoothstep(0.0, 0.035, arch)) * (1.0 - smoothstep(0.8, 1.1, section));
		mud = smoothstep(0.3, 0.75, dirt * (0.62 * low + 0.45 * thrown + 0.75 * dirt_noise(pos.zy) - 0.2 * pane)) * 0.9;
	}

	float gloss = mix(1.0 - smoothstep(0.1, 0.9, rough), 1.0, coat);
	vec3 lin = mix(to_linear(col), DIRT_COLOR, mud);
	// Pressed-in lines are only light on a smooth shell: a ledge catches it, the panel below turns away from it
	float tilt = 0.0;
	if (section < 1.0 || z < nose_tail.x || z > nose_tail.y) {
		if (z < nose_tail.x || z > nose_tail.y) {
			float h = y - (z < nose_tail.x ? creases.x : creases.y);
			tilt = 0.8 * smoothstep(-px, 8.0 + px, h) * smoothstep(38.0 + px, 14.0, h) + 0.16 * smoothstep(0.0, 40.0, h) - 0.30 * smoothstep(0.0, -190.0, h);
		} else {
			float h = y - creases.z;
			tilt = 0.30 * smoothstep(-px, px, h) * smoothstep(110.0, 0.0, h) - 0.30 * smoothstep(px, -px, h) * smoothstep(-260.0, 0.0, h);
		}
	}
	vec3 n = normalize(normalize(world_normal) + car_up * tilt);
	vec3 c;
	if (FRONT_FACING) {
		c = light_car(lin, n, normalize(CAMERA_POSITION_WORLD - world_pos), gloss * (1.0 - pane * 0.35) * (1.0 - mud * 0.9), metal * (1.0 - pane) * (1.0 - mud), occ, 1.0 - pane) + glow * (1.0 - mud * 0.6);
	} else { // Inside of the shell, seen through the arches
		c = vec3(0.004);
	}
	c = to_screen(c);
	if (OUTPUT_IS_SRGB) { c = pow(c, vec3(1.0 / 2.2)); }
	ALBEDO = c;
}
