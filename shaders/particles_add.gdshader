shader_type canvas_item;
render_mode unshaded, blend_add;
// One quad per particle; INSTANCE_CUSTOM.x picks the atlas cell.
uniform vec2 cells = vec2(4.0, 2.0);
void vertex() {
	float f = floor(INSTANCE_CUSTOM.x + 0.5);
	UV = (UV + vec2(mod(f, cells.x), floor(f / cells.x))) / cells;
}
