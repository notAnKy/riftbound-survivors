shader_type canvas_item;
render_mode unshaded;
// Everything that happens to the finished picture. All of it rests at zero, so
// a quiet frame is one texture read and a vignette.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float split = 0.0;
uniform float blur = 0.0;
uniform float dim = 0.0;
uniform vec4 ripple_a = vec4(0.5, 0.5, 9.0, 0.0);
uniform vec4 ripple_b = vec4(0.5, 0.5, 9.0, 0.0);

vec2 wave(vec2 uv, vec4 r) {
	vec2 d = (uv - r.xy) * vec2(1.777, 1.0);
	float l = length(d);
	float k = (l - r.z) * 14.0;
	return -normalize(d + vec2(0.0001)) * exp(-k * k) * r.w;
}

void fragment() {
	vec2 uv = SCREEN_UV + wave(SCREEN_UV, ripple_a) + wave(SCREEN_UV, ripple_b);
	vec2 off = (uv - 0.5);
	vec3 col;
	if (blur > 0.01) {
		float lod = blur * 3.2;
		vec2 px = SCREEN_PIXEL_SIZE * exp2(lod) * 0.9;
		col = textureLod(screen, uv, lod).rgb * 0.28;
		col += textureLod(screen, uv + vec2(px.x, px.y), lod).rgb * 0.18;
		col += textureLod(screen, uv + vec2(-px.x, px.y), lod).rgb * 0.18;
		col += textureLod(screen, uv + vec2(px.x, -px.y), lod).rgb * 0.18;
		col += textureLod(screen, uv - px, lod).rgb * 0.18;
	} else if (split > 0.0005) {
		col.r = textureLod(screen, uv + off * split, 0.0).r;
		col.g = textureLod(screen, uv, 0.0).g;
		col.b = textureLod(screen, uv - off * split, 0.0).b;
	} else {
		col = textureLod(screen, uv, 0.0).rgb;
	}
	float v = dot(off, off);
	col *= 1.0 - v * 0.75;
	float beat = 0.6 + 0.4 * sin(TIME * 6.5);
	col = mix(col, vec3(0.75, 0.0, 0.07), clamp(smoothstep(0.16, 0.56, v) * (hurt * 0.75 + low * beat * 0.6), 0.0, 0.75));
	col *= 1.0 - dim;
	COLOR = vec4(col, 1.0);
}
