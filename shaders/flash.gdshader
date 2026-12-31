shader_type canvas_item;
render_mode unshaded;
// The hit flash. Swapped in for a few frames rather than blended per actor, so a
// crowd costs exactly two materials. The ink survives: a pure white silhouette
// loses the shape, and the shape is how you know what you hit.
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float ink = smoothstep(0.20, 0.34, max(t.r, max(t.g, t.b)));
	COLOR = vec4(mix(t.rgb, vec3(1.0, 0.99, 0.95), ink), t.a);
}
