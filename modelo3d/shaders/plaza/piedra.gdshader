// Sillares de piedra (la base del quiosco, foto de 2014: bloques gris verdoso con juntas claras) y hormigón con
// textura fina (soleras, pilas). UV de malla.gd: x a lo largo del muro, y la altura, en m. `sillar` en 0 deja solo el
// grano y las manchas (hormigón pintado). El color base es el del vértice. `patina` (0 a 1): el hormigón a la intemperie
// de una estatua, con chorreaduras oscuras que bajan y manchas en lo que mira hacia arriba; `moteado` (0 a 1): el grano
// de un granito pulido, que se apaga cuando mide menos de un píxel; `tramo` (m): una junta vertical cada tantos metros
// a lo largo (UV.x), las piezas de una solera. Con los tres en 0 sale lo mismo que antes.
shader_type spatial;

uniform vec2 sillar = vec2(0.0, 0.0);  // largo y alto de un bloque (0: sin bloques)
uniform float rugoso = 0.9;
uniform float patina = 0.0;
uniform float moteado = 0.0;
uniform float tramo = 0.0;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec3 col = COLOR.rgb;
	float h = 0.0;
	vec2 p = UV;
	if (sillar.x > 0.0) {
		vec2 q = p / sillar;
		q.x += mod(floor(q.y), 2.0) * 0.5;
		vec2 f = fract(q);
		float fw = length(fwidth(q));
		float junta = 1.0 - smoothstep(0.0, 0.03 + fw, min(min(f.x, 1.0 - f.x) * sillar.x, min(f.y, 1.0 - f.y) * sillar.y) / max(sillar.x, sillar.y) * 4.0);
		col *= 0.88 + 0.2 * hash(floor(q));
		col = mix(col, col * 1.25 + 0.05, junta * 0.7);
		h = 1.0 - junta;
	}
	vec3 m = wp * 2.3;
	float grano = ruido(m.xz + m.y) * 0.5 + ruido(m.zy * 3.0 + m.x) * 0.5;
	col *= 0.9 + 0.18 * grano;
	if (tramo > 0.0) {
		float x = UV.x / tramo;
		float dj = (0.5 - abs(fract(x) - 0.5)) * tramo;  // m a la junta más cercana
		float fj = fwidth(UV.x);
		float j = 1.0 - smoothstep(0.003, 0.0045 + fj, dj);
		col *= 1.0 - 0.5 * j * clamp(1.5 - fj * 40.0, 0.0, 1.0);
		col *= 0.96 + 0.08 * hash(vec2(floor(x), 3.0));
	}
	if (patina > 0.0) {
		float arriba = smoothstep(0.25, 0.9, wn.y);
		vec2 c = vec2(wp.x + wp.z * 1.7, wp.y);
		float chorro = ruido(c * vec2(21.0, 1.1)) * 0.65 + ruido(c * vec2(57.0, 2.6) + 7.3) * 0.35;
		float mancha = ruido(wp.xz * 5.0 + wp.y * 2.0) * 0.6 + ruido(wp.zy * 13.0 + wp.x * 9.0) * 0.4;
		col *= 1.0 - patina * (1.0 - arriba) * 0.3 * chorro;
		col *= 1.0 - patina * 0.2 * mancha * (0.4 + arriba);
		col *= 1.0 + patina * 0.08 * (ruido(wp.xy * 260.0 + wp.z * 190.0) - 0.5);
	}
	if (moteado > 0.0) {
		vec3 g = wp * 170.0;
		float fino = clamp(1.6 - length(fwidth(g)), 0.0, 1.0);
		float mo = ruido(g.xz + g.y * 1.3) * 0.6 + ruido(g.zy * 2.1 + g.x) * 0.4;
		col *= mix(1.0, 0.5 + 1.0 * mo, moteado * fino);
	}
	ALBEDO = col;
	ROUGHNESS = rugoso;
	SPECULAR = 0.3;
	float hh = h * 0.006;
	vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX);
	float dhx = dFdx(hh), dhy = dFdy(hh);
	vec3 r1 = cross(dpy, NORMAL), r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dhx * r1 + dhy * r2));
}
