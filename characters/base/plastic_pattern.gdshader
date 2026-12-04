// Clothing material, in the style of the reference video's clothing textures: painted shading
// (darker toward the edges and bottom of each part, creases on trousers and sleeves, optional muscle
// grooves on the chest) over a knitted / mottled fabric (same speckle as characters/cloth.gdshader, locked to the
// body part) with an optional printed pattern that follows the mesh.
// mode 0 = plain, 1 = horizontal stripes, 2 = centre stripe on the front.
shader_type spatial;

uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 pattern_color : source_color = vec4(1.0);
uniform int mode = 0;
uniform float half_height = 1.0;
uniform float stripes = 3.0;
uniform float fabric_scale = 46.0;
uniform float fabric_amount = 0.22;
uniform float roughness_value = 0.85;
uniform vec3 half_size = vec3(1.0, 1.0, 0.5);
uniform float shade_edges = 0.32;
uniform float shade_vertical = 0.22;
uniform float wrinkles = 0.0;
uniform float muscle = 0.0;

varying vec3 local_pos;
varying vec3 local_normal;

float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	float t = 0.0;
	if (mode == 1) {
		float v = (local_pos.y + half_height) / (2.0 * half_height) * stripes;
		float f = fract(v);
		float aa = fwidth(v) * 1.5;
		t = smoothstep(0.62 - aa, 0.62 + aa, f) * (1.0 - smoothstep(0.82 - aa, 0.82 + aa, f));
	} else if (mode == 3) { // plaid: crossing bands in two widths
		vec2 q = vec2(local_pos.x + local_pos.z, local_pos.y) * 2.4;
		float bx = step(0.7, fract(q.x)) + step(0.92, fract(q.x * 3.0)) * 0.5;
		float by = step(0.7, fract(q.y)) + step(0.92, fract(q.y * 3.0)) * 0.5;
		t = clamp((bx + by) * 0.55, 0.0, 1.0);
	} else if (mode == 4) { // polka dots on a staggered grid
		vec2 q = vec2(local_pos.x + local_pos.z * 0.7, local_pos.y) * 3.2;
		q.x += step(1.0, mod(floor(q.y), 2.0)) * 0.5;
		float d = length(fract(q) - 0.5);
		float aa = fwidth(d) * 1.5;
		t = 1.0 - smoothstep(0.2 - aa, 0.2 + aa, d);
	} else if (mode == 2) {
		float aa = fwidth(local_pos.x) * 1.5;
		t = (1.0 - smoothstep(0.18 - aa, 0.18 + aa, abs(local_pos.x))) * step(0.3, local_normal.z);
	}
	vec3 col = mix(base_color.rgb, pattern_color.rgb, t);
	float n = h3(floor(local_pos * fabric_scale * vec3(1.0, 1.6, 1.0)));
	if (mode == 5) { // denim twill: fine diagonal ribs plus a faded speckle
		float rib = 0.5 + 0.5 * sin((local_pos.y + local_pos.x + local_pos.z) * 140.0);
		col *= 0.86 + 0.22 * rib;
	}
	// painted shading: edge darkening, light from above, creases
	vec3 e = abs(local_pos) / max(half_size, vec3(0.001));
	float edge = smoothstep(0.55, 1.0, max(e.x, e.z));
	float v = clamp(local_pos.y / max(half_size.y, 0.001) * 0.5 + 0.5, 0.0, 1.0);
	float shade = (1.0 - shade_edges * edge) * (1.0 - shade_vertical * (1.0 - v)) * (1.0 + 0.08 * (1.0 - edge) * v);
	// creases: thin, irregular contour lines of a stretched noise field, soft shadow beside each
	float f = n3(vec3(local_pos.x * 3.0 + local_pos.z * 3.0, local_pos.y * 5.5, local_pos.z * 2.0));
	float crease = smoothstep(0.035, 0.0, abs(f - 0.5)) ;
	float hollow = smoothstep(0.5, 0.25, f);
	shade *= 1.0 - wrinkles * (0.22 * crease + 0.1 * hollow);
	if (muscle > 0.0 && local_normal.z > 0.5) { // chest split, centre line and ab grooves
		float x = local_pos.x / half_size.x; float y = local_pos.y / half_size.y;
		float g = 0.0;
		g += (1.0 - smoothstep(0.0, 0.05, abs(x))) * step(-0.85, y);                       // centre line
		g += (1.0 - smoothstep(0.0, 0.06, abs(y - 0.12))) * step(abs(x), 0.85);           // under the pecs
		g += (1.0 - smoothstep(0.0, 0.04, abs(fract(y * 3.0 + 0.5) - 0.5))) * step(abs(x), 0.4) * step(y, 0.0); // ab rows
		g += (1.0 - smoothstep(0.0, 0.05, abs(abs(x) - 0.42))) * step(y, 0.05) * step(-0.85, y);                  // ab sides
		float pec = (1.0 - smoothstep(0.2, 0.75, length(vec2(abs(x) - 0.45, (y - 0.42) * 1.4))));
		shade *= (1.0 - muscle * 0.38 * clamp(g, 0.0, 1.0)) * (1.0 + muscle * 0.12 * pec);
	}
	ALBEDO = col * shade * (1.0 - fabric_amount * 0.6 + fabric_amount * 1.2 * n);
	ROUGHNESS = roughness_value;
}
