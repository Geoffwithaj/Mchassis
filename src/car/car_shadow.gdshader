shader_type spatial;
// The dark patch under the car, drawn on one flat square: soft at the edges, darkest where the tires touch.
render_mode unshaded, blend_mix, depth_draw_never;

uniform vec4 body;   // half width, half length, z of the middle, softness (metres)
uniform vec4 wheels; // x of the tires, front axle z, rear axle z, half tire width
uniform float strength = 1.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

float spot(vec2 p, vec2 size) {
	vec2 q = p / size;
	return max(1.0 - dot(q, q), 0.0);
}

void fragment() {
	vec2 q = abs(at - vec2(0.0, body.z)) - body.xy + body.w;
	float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - body.w;
	float a = 0.72 * smoothstep(body.w * 0.9, -body.w * 1.1, edge);
	vec2 tire = vec2(wheels.w * 1.9, 0.026);
	float x = abs(at.x) - wheels.x;
	float t = spot(vec2(x, at.y - wheels.y), tire) + spot(vec2(x, at.y - wheels.z), tire);
	ALBEDO = vec3(0.0);
	ALPHA = (a + (1.0 - a) * min(t * 1.2, 0.85)) * strength;
}
