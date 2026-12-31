shader_type canvas_item;
render_mode unshaded;
// The void the island hangs in: two parallax nebula sheets and three depths of
// stars, all keyed to the camera so the drop reads as deep.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 dark : source_color = vec3(0.035, 0.022, 0.085);
uniform vec3 haze : source_color = vec3(0.30, 0.12, 0.52);
uniform vec3 glow : source_color = vec3(0.10, 0.42, 0.62);
uniform vec2 cam = vec2(0.0);

float stars(vec2 p, float density) {
	vec2 g = floor(p);
	vec2 r = fract(sin(vec2(dot(g, vec2(127.1, 311.7)), dot(g, vec2(269.5, 183.3)))) * 43758.5);
	float d = length(fract(p) - 0.2 - r * 0.6);
	float twinkle = 0.6 + 0.4 * sin(TIME * (1.0 + r.x * 3.0) + r.y * 40.0);
	return step(1.0 - density, fract(r.x * 13.7 + r.y * 5.1)) * (1.0 - smoothstep(0.02, 0.09, d)) * twinkle;
}

void fragment() {
	vec2 p = UV * vec2(1.777, 1.0);
	vec2 c = cam / 1080.0;
	float a = texture(noise_tex, p * 0.42 + c * 0.05 + TIME * 0.004).r;
	float b = texture(noise_tex, p * 0.95 + c * 0.11 - TIME * 0.007 + a * 0.35).r;
	vec3 col = dark;
	col += haze * smoothstep(0.42, 0.85, a * 0.6 + b * 0.5) * 0.55;
	col += glow * smoothstep(0.55, 0.95, b) * 0.42;
	col += vec3(0.75, 0.85, 1.0) * stars(p * 16.0 + c * 1.6, 0.30) * 0.45;
	col += vec3(1.0, 0.85, 1.0) * stars(p * 8.0 + c * 1.4 + 3.7, 0.22) * 1.1;
	COLOR = vec4(col, 1.0);
}
