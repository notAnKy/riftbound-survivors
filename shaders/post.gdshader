shader_type canvas_item;
render_mode unshaded;
// Laid over the finished picture: the dark at the edge of what you can see, a
// flat dimming behind menus, and a ragged red
// frame when the player is hurt. No blur and no glow; this is ink on paper.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec3 red : source_color = vec3(0.80, 0.20, 0.17);
uniform vec3 night : source_color = vec3(0.075, 0.047, 0.055);
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float dim = 0.0;
uniform float murk = 0.0;
varying vec2 px;
void vertex() { px = VERTEX; }
void fragment() {
	vec2 size = vec2(1920.0, 1080.0);
	vec2 in_from = min(px, size - px);
	float edge = min(in_from.x, in_from.y);
	float jag = texture(noise_tex, px / 420.0 + floor(TIME * 7.0) * 0.137).r;
	float deep = (hurt * 40.0 + low * (24.0 + 12.0 * sin(TIME * 6.5))) * (0.45 + jag * 1.1);
	float on = (1.0 - smoothstep(deep - 1.5, deep + 1.5, edge)) * step(0.5, deep);
	vec2 out_from = (px / size - 0.5) * vec2(1.0, 0.92);
	float gloom = smoothstep(0.34, 0.80, length(out_from)) * murk;
	COLOR = vec4(mix(night, red, on), max(on * 0.86, max(dim, gloom)));
}
