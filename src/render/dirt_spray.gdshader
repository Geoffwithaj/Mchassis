shader_type spatial;
// Dirt thrown up by the wheels. Each copy of the quad is one clod or puff that flies by itself from the values
// DirtSpray stored in its transform: column 0 the launch velocity, column 1 birth time, life and size,
// column 2 puff (1) or clod (0), shade and spin. Nothing is updated while it is in the air.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform;

uniform float now;
uniform vec3 dirt;

varying vec4 look; // Shade, strength, puff

void vertex() {
	vec3 launch = MODEL_MATRIX[0].xyz;
	vec3 times = MODEL_MATRIX[1].xyz;
	vec3 kind = MODEL_MATRIX[2].xyz;
	float age = now - times.x;
	float t = age / max(times.y, 0.001);
	float drag = mix(1.2, 4.5, kind.x);
	float gone = (1.0 - exp(-drag * age)) / drag;
	vec3 at = MODEL_MATRIX[3].xyz + launch * gone;
	at.y -= mix(4.9, 0.25, kind.x) * age * age;
	float size = times.z * mix(1.0, 1.0 + 2.2 * t, kind.x);
	if (t < 0.0 || t >= 1.0) { size = 0.0; }
	float a = kind.z * (1.0 + age * 9.0);
	vec2 corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(corner, 0.0);
	look = vec4(kind.y, mix(1.0 - smoothstep(0.75, 1.0, t), 0.50 * (1.0 - t) * smoothstep(0.0, 0.12, t), kind.x), kind.x, 0.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float puff = max(1.0 - r, 0.0);
	vec2 q = abs(p + 0.16 * p.yx);
	float clod = 1.0 - smoothstep(0.66, 0.78, max(max(q.x * 1.25, q.y * 0.95), (q.x + q.y) * 0.72)); // A lump with corners
	ALPHA = look.y * mix(clod, puff * puff * 1.8, look.z);
	vec3 paint = dirt * look.x;
	if (!OUTPUT_IS_SRGB) { paint = pow(paint, vec3(2.2)); }
	ALBEDO = paint;
}
