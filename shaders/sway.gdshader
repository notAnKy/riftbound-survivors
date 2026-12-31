shader_type canvas_item;
// Grass and mushrooms lean in a wind that travels across the island.
uniform float strength = 7.0;
void vertex() {
	vec2 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float up = 1.0 - UV.y;
	VERTEX.x += up * up * strength * (sin(TIME * 1.7 + at.x * 0.011 + at.y * 0.017) + 0.4 * sin(TIME * 4.1 + at.x * 0.03));
}
