shader_type spatial;
// Knitted / mottled cloth: speckle pattern locked to the body part.
uniform vec3 base : source_color = vec3(0.6, 0.85, 0.8);
uniform float scale = 46.0;
uniform float amt = 0.22;
uniform float smooth_mix = 0.0;
uniform vec3 base2 : source_color = vec3(1.0);
uniform float split = -100.0;
uniform vec3 base3 : source_color = vec3(1.0);
uniform float split3 = -100.0;
varying vec3 lp;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 p = lp * scale;
	float n = mix(h3(floor(p * vec3(1.0, 1.6, 1.0))), n3(p), smooth_mix);
	vec3 col = base; float a = amt;
	if (lp.y < split) { col = base2; a = 0.0; }
	if (lp.y < split3) { col = base3; a = 0.0; }
	ALBEDO = col * (1.0 - a * 0.6 + a * 1.2 * n);
	ROUGHNESS = 0.92;
}
