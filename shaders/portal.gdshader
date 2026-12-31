shader_type canvas_item;
render_mode unshaded;
// The rift itself, for the title screen: a spiral falling into a white core.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 inner : source_color = vec3(0.35, 0.95, 1.0);
uniform vec3 outer : source_color = vec3(0.55, 0.15, 1.0);
uniform vec3 hot : source_color = vec3(1.0, 0.35, 0.75);
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318;
	float swirl = a + log(max(r, 0.02)) * 0.42 - TIME * 0.045;
	float n = texture(noise_tex, vec2(swirl, r * 0.55 - TIME * 0.05)).r;
	float m = texture(noise_tex, vec2(swirl * 2.0 + 0.3, r * 1.1 + TIME * 0.09)).r;
	float arms = smoothstep(0.42, 0.80, n * 0.65 + m * 0.45);
	float rim = 0.70 + (n - 0.5) * 0.18;
	float body = 1.0 - smoothstep(rim - 0.02, rim + 0.02, r);
	vec3 col = mix(vec3(0.015, 0.005, 0.05), outer * 0.55, smoothstep(0.75, 0.15, r));
	col += outer * arms * 0.9;
	col += hot * smoothstep(0.62, 0.95, m) * arms * 1.1;
	col += inner * (0.045 / (r * r + 0.03)) * 0.55;
	float edge = exp(-abs(r - rim) * 26.0);
	col += mix(outer, inner, 0.35 + 0.4 * m) * edge * 2.0;
	float halo = exp(-max(r - rim, 0.0) * 7.5) * (1.0 - smoothstep(0.85, 1.0, r));
	COLOR = vec4(mix(outer * 0.8, col, body + edge * 0.6), max(body, halo * 0.62));
}
