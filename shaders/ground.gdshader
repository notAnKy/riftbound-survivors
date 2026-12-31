shader_type canvas_item;
render_mode unshaded;
// The floor of a world, painted in three flat tones with hard edges, and the
// inked line where it stops. World space, so nothing swims under the camera.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color = vec3(0.5, 0.7, 0.4);
uniform vec3 patch_a : source_color = vec3(0.45, 0.65, 0.36);
uniform vec3 patch_b : source_color = vec3(0.55, 0.75, 0.45);
uniform vec3 wall : source_color = vec3(0.3, 0.5, 0.3);
uniform vec3 rim : source_color = vec3(0.4, 0.6, 0.35);
uniform vec3 shade : source_color = vec3(0.4, 0.6, 0.3);
uniform vec3 ink : source_color = vec3(0.169, 0.106, 0.133);
uniform vec4 bounds = vec4(0.0, 0.0, 2400.0, 1440.0);
// 0 hedge, 1 cliff, 2 snow bank, 3 lava
uniform int edge = 0;
varying vec2 wp;

void vertex() { wp = VERTEX; }

float shore(vec2 at) {
	vec2 from = at - bounds.xy - bounds.zw * 0.5;
	vec2 d = abs(from) - bounds.zw * 0.5 + 120.0;
	float box = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 134.0;
	// Both axes at once, or the line would tear at the corners.
	float along = at.x + at.y;
	float wander = (textureLod(noise_tex, at / 900.0, 0.0).r - 0.5) * 44.0;
	if (edge == 0) return box + wander - abs(sin(along * 0.052)) * 13.0 + 8.0;
	if (edge == 1) return box + wander * 0.8 + (textureLod(noise_tex, at / 220.0, 0.0).r - 0.5) * 14.0;
	if (edge == 2) return box + wander - abs(sin(along * 0.024 + 1.0)) * 11.0 + 6.0;
	return box + wander * 1.5 + (textureLod(noise_tex, at / 260.0, 0.0).r - 0.5) * 26.0;
}

float aa(float v, float at) { float w = fwidth(v) * 0.7 + 0.0001; return smoothstep(at - w, at + w, v); }

void fragment() {
	float d = shore(wp);
	float n1 = texture(noise_tex, wp / 2300.0).r;
	float n2 = texture(noise_tex, wp / 1100.0 + 0.41).r;
	vec3 floor_col = mix(base, patch_a, aa(n1 * 0.7 + n2 * 0.3, 0.56));
	floor_col = mix(patch_b, floor_col, aa(n1 * 0.4 + n2 * 0.6, 0.41));
	// The strip along the edge sits in the edge's own shadow.
	floor_col = mix(floor_col, shade, aa(d, -20.0));
	vec3 out_col = mix(rim, wall, aa(d, 26.0));
	if (edge == 3) {
		float t = TIME * 0.012;
		float a = texture(noise_tex, wp / 1250.0 + vec2(t, t * 0.6)).r;
		float b = texture(noise_tex, wp / 900.0 - vec2(t * 0.8, t)).r;
		out_col = mix(wall, rim, aa(a * 0.5 + b * 0.5, 0.63));
		out_col = mix(vec3(0.93, 0.38, 0.17), out_col, aa(a * 0.5 + b * 0.5, 0.40));
		out_col = mix(rim, out_col, aa(d, 12.0));
	}
	vec3 col = mix(floor_col, out_col, aa(d, 0.0));
	col = mix(col, ink, aa(d, -3.0) * (1.0 - aa(d, 3.0)));
	COLOR = vec4(col, 1.0);
}
