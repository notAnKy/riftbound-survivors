shader_type canvas_item;
render_mode unshaded;
// The hit flash. Swapped in for a few frames rather than blended per actor, so
// a crowd costs exactly two materials. The outline survives: a pure white
// silhouette loses the shape, and the shape is how you know what you hit.
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float ink = smoothstep(0.02, 0.12, max(t.r, max(t.g, t.b)));
	COLOR = vec4(mix(t.rgb, flash.rgb * 1.5, ink * flash.a), t.a);
}
