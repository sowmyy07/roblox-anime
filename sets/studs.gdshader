// Studded baseplate: a stud disc every `stud` units with a soft rim, and a seam every 4 studs.
shader_type spatial;

uniform vec4 base : source_color = vec4(0.62, 0.62, 0.6, 1.0);
uniform float stud = 1.0;
uniform float rough = 0.6;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 f = fract(wp.xz / stud) - 0.5;
	float d = length(f);
	float aa = fwidth(d) * 1.5;
	float disc = 1.0 - smoothstep(0.27 - aa, 0.27 + aa, d);
	float rim = (1.0 - smoothstep(0.32 - aa, 0.32 + aa, d)) - disc;
	vec2 g = abs(fract(wp.xz / (stud * 4.0)) - 0.5);
	float seam = smoothstep(0.485, 0.495, max(g.x, g.y));
	ALBEDO = base.rgb * (1.0 + disc * 0.07 - rim * 0.2 - seam * 0.14);
	ROUGHNESS = rough;
}
