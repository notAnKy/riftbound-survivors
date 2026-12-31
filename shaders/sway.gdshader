shader_type canvas_item;
// Grass leans in a wind that crosses the field, and away from whoever wades
// through it.
uniform float strength = 9.0;
uniform vec2 walker_a = vec2(-9999.0);
uniform vec2 walker_b = vec2(-9999.0);

float lean(vec2 at, vec2 who) {
	vec2 off = at - who;
	float near = 1.0 - smoothstep(18.0, 62.0, length(off * vec2(1.0, 1.4)));
	return near * (off.x < 0.0 ? -34.0 : 34.0);
}

void vertex() {
	vec2 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float up = 1.0 - UV.y;
	float wind = sin(TIME * 1.7 + at.x * 0.011 + at.y * 0.017) + 0.4 * sin(TIME * 4.1 + at.x * 0.03);
	VERTEX.x += up * up * (strength * wind + lean(at, walker_a) + lean(at, walker_b)) * 1.6;
}
