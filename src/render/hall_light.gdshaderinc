// The rows of ceiling tubes as seen in a shiny surface, worked out from where the reflected ray meets the ceiling.
uniform vec4 tube_rows; // z of each row
uniform float tube_height = 4.5;

// Light coming back along r from the point p. rough widens and dims the streaks.
float tube_shine(vec3 p, vec3 r, float rough) {
	float rise = max(r.y, 0.03);
	float reach = (tube_height - p.y) / rise;
	float wide = 0.17 + rough * reach;
	vec4 d = (vec4(p.z + r.z * reach) - tube_rows) / wide;
	vec4 fall = 1.0 / (1.0 + d * d);
	return dot(fall, fall) * 0.17 / wide * min(r.y * 10.0, 1.0) * step(0.0, r.y);
}

float grazing(vec3 n, vec3 to_eye, float straight) {
	float c = 1.0 - clamp(dot(n, to_eye), 0.0, 1.0);
	float c2 = c * c;
	return straight + (1.0 - straight) * c2 * c2 * c;
}
