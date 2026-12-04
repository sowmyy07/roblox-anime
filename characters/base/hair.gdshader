// Hair in the reference style: darker underneath and at the roots, lighter streaks running down
// each lock, glossy highlight.
shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.2, 0.15, 0.1, 1.0);
uniform vec3 half_size = vec3(0.5);
uniform float roughness_value = 0.35;

varying vec3 local_pos;

float h1(float x) { return fract(sin(x * 91.17) * 43758.5453); }

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float v = clamp(local_pos.y / max(half_size.y, 0.001) * 0.5 + 0.5, 0.0, 1.0);
	float across = (local_pos.x + local_pos.z) * 9.0;
	float streak = h1(floor(across)) * smoothstep(0.0, 0.5, fract(across)) * (1.0 - smoothstep(0.5, 1.0, fract(across)));
	vec3 col = base_color.rgb * mix(0.62, 1.12, v) * (1.0 + 0.28 * streak);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	SPECULAR = mix(0.6, 0.25, smoothstep(0.4, 0.6, roughness_value));
}
