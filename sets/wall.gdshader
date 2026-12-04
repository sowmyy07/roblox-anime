shader_type spatial;
// Painted wall with the soft vertical light gradient seen in the reference rooms.
uniform vec3 base : source_color = vec3(0.65, 0.78, 0.9);
uniform float h = 4.8;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float y = clamp(wp.y / h, 0.0, 1.0);
	ALBEDO = base * (0.86 + 0.2 * sin(y * 3.14159)) ;
	ROUGHNESS = 0.95;
}
