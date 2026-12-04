shader_type spatial;
uniform vec3 base : source_color = vec3(0.5, 0.2, 0.1);
uniform float plank_w = 0.5;
uniform float plank_l = 2.6;
uniform float rough = 0.25;
uniform float vary = 0.14;
uniform float tiles = 0.0;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	if (tiles > 0.5) {
		vec2 f = fract(p / plank_w); vec2 id = floor(p / plank_w);
		float e = clamp(step(f.x, 0.02) + step(f.y, 0.02), 0.0, 1.0);
		ALBEDO = base * (1.0 + (hash(id) - 0.5) * 0.06) * mix(1.0, 0.72, e); ROUGHNESS = rough;
	} else {
		float col = floor(p.x / plank_w); float off = hash(vec2(col, 3.0)) * plank_l;
		float row = floor((p.y + off) / plank_l); vec2 id = vec2(col, row);
		vec2 f = vec2(fract(p.x / plank_w) * plank_w, fract((p.y + off) / plank_l) * plank_l);
		float g = noise(vec2(p.x * 45.0 + hash(id) * 20.0, p.y * 1.4)) * 0.6 + noise(vec2(p.x * 110.0, p.y * 4.0)) * 0.4;
		float rings = 0.5 + 0.5 * sin(p.y * 2.2 + noise(p * vec2(6.0, 0.7) + hash(id) * 9.0) * 9.0);
		vec3 c = base * (1.0 + (hash(id) - 0.5) * 2.0 * vary) * (0.62 + 0.42 * g + 0.3 * rings);
		float e = clamp(step(f.x, 0.012) + step(f.y, 0.012), 0.0, 1.0);
		ALBEDO = c * mix(1.0, 0.4, e); ROUGHNESS = rough + 0.12 * g;
	}
	SPECULAR = 0.5;
}
