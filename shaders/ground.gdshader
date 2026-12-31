shader_type canvas_item;
render_mode unshaded;
// The island. Flat cel tones with hard edges, because the actors are drawn the
// same way and a photographic floor under cartoon characters looks like two
// games. Everything is world space, so nothing swims when the camera moves.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D cell_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.17, 0.13, 0.27);
uniform vec3 mid : source_color = vec3(0.23, 0.18, 0.36);
uniform vec3 high : source_color = vec3(0.21, 0.31, 0.40);
uniform vec3 lip : source_color = vec3(0.38, 0.75, 0.72);
uniform vec3 crack : source_color = vec3(0.75, 0.30, 1.0);
uniform vec3 cliff : source_color = vec3(0.16, 0.10, 0.26);
uniform vec4 bounds = vec4(0.0, 0.0, 2400.0, 1440.0);
uniform float energy = 1.0;
varying vec2 wp;

void vertex() { wp = VERTEX; }

float shore(vec2 at) {
	vec2 half_size = bounds.zw * 0.5 + vec2(52.0);
	vec2 d = abs(at - bounds.xy - bounds.zw * 0.5) - half_size + 130.0;
	float box = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 130.0;
	float a = textureLod(noise_tex, at / 700.0, 0.0).r;
	float b = textureLod(noise_tex, at / 190.0, 0.0).r;
	return box + (a - 0.5) * 60.0 + (b - 0.5) * 26.0;
}

float aa(float v, float edge) { float w = fwidth(v) * 0.8 + 0.0005; return smoothstep(edge - w, edge + w, v); }

void fragment() {
	float d = shore(wp);
	if (d < 0.0) {
		float n1 = texture(noise_tex, wp / 1700.0).r;
		float n2 = texture(noise_tex, wp / 520.0 + 0.37).r;
		float n3 = texture(noise_tex, wp / 120.0 + 0.71).r;
		float h = n1 * 0.62 + n2 * 0.38;
		vec3 col = mix(deep, mid, aa(h, 0.46));
		col = mix(col, mix(mid, high, 0.7), aa(h, 0.575));
		// A darker line hugging the low side of every step: a drawn edge.
		col *= 1.0 - 0.20 * (1.0 - smoothstep(0.0, 0.010, 0.46 - h)) * step(h, 0.46);
		col *= 1.0 - 0.20 * (1.0 - smoothstep(0.0, 0.010, 0.575 - h)) * step(h, 0.575);
		// Brush texture and a scatter of pebbles.
		col *= 0.95 + 0.10 * step(0.5, n3);
		vec2 g = floor(wp / 34.0);
		vec2 r = fract(sin(vec2(dot(g, vec2(127.1, 311.7)), dot(g, vec2(269.5, 183.3)))) * 43758.5);
		vec2 q = (fract(wp / 34.0) - 0.25 - r * 0.5) * 34.0;
		float peb = step(0.80, fract(r.x * 7.3 + r.y * 3.1));
		float rad = 1.6 + r.y * 3.0;
		col = mix(col, col * 0.62, peb * (1.0 - smoothstep(rad, rad + 1.0, length((q - vec2(0.0, 1.5)) * vec2(1.0, 1.3)))));
		col = mix(col, col * 1.45, peb * (1.0 - smoothstep(rad - 1.0, rad, length(q * vec2(1.0, 1.3)))));
		// Fissures, only where the ground is low, breathing out of step.
		float c = texture(cell_tex, wp / 1150.0 + (n2 - 0.5) * 0.06).r;
		float zone = 1.0 - smoothstep(0.34, 0.415, n1 * 0.5 + n2 * 0.5);
		float pulse = 0.65 + 0.35 * sin(TIME * 1.3 + wp.x * 0.006 + n1 * 12.0);
		float wide = (1.0 - smoothstep(0.035, 0.060, c)) * zone;
		float core = (1.0 - smoothstep(0.012, 0.034, c)) * zone;
		float halo = (1.0 - smoothstep(0.02, 0.24, c)) * zone;
		col = mix(col, deep * 0.35, wide);
		col += crack * (core * 1.15 * pulse + halo * 0.09 * pulse) * energy;
		// The rim: a bright turf lip with an inked edge, then a soft falloff.
		col *= 0.72 + 0.28 * smoothstep(-10.0, -210.0, d);
		col = mix(col, lip, aa(d, -15.0));
		col = mix(col, lip * 1.35, aa(d, -15.0) * (1.0 - aa(d, -10.0)));
		col = mix(col, vec3(0.010, 0.004, 0.022), aa(d, -4.5));
		COLOR = vec4(col, 1.0);
	} else {
		// Below the rim the island has a side. March up until the land is found.
		float depth = -1.0;
		for (int i = 1; i <= 12; i++) {
			float k = float(i) * 17.0;
			if (shore(wp - vec2(0.0, k)) < 0.0) { depth = k; break; }
		}
		if (depth < 0.0) { COLOR = vec4(0.0); }
		else {
			float t = depth / 204.0;
			float s = texture(noise_tex, vec2(wp.x / 210.0, wp.y / 1200.0)).r;
			float bands = step(0.5, fract(wp.y / 46.0 + s * 1.7));
			vec3 col = cliff * (1.15 - t * 0.9) * (0.82 + 0.18 * bands);
			col += crack * 0.5 * step(0.70, s) * (1.0 - t) * energy;
			float ragged = 1.0 - smoothstep(0.55, 1.0, t + (s - 0.5) * 0.9);
			COLOR = vec4(col, ragged);
		}
	}
}
