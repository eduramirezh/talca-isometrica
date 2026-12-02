// La lámina de un río con hondura (modelos/tramo_rio_claro.gd): el agua turbia de los ríos de la precordillera, café
// verdosa, que deja ver el fondo donde es baja (cerca de la orilla, en los bancos de ripio) y se vuelve opaca y oscura
// donde es honda. La hondura de cada vértice (m) viene en UV.x: el color y la transparencia la siguen como la luz en
// el agua (Beer-Lambert: 1 − e^(−hondura / escala)). Ondas que se mueven con la corriente (`corriente`, en el plano
// XZ: el río baja hacia el sur, +Z), más tranquilas en la poza, y reflejos del cielo. Sin colisión y de dos caras:
// desde abajo (una cámara bajo el agua) se ve su cara de abajo, del color del agua honda. En las puntas del tramo
// (UV.y, de 0 a 1) se funde con el color del agua de las teselas, que sigue afuera.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform vec3 color : source_color = vec3(0.31, 0.32, 0.21);
uniform vec3 hondo : source_color = vec3(0.15, 0.165, 0.12);
uniform vec3 teselas : source_color = vec3(0.31, 0.56, 0.65);  // el agua de las teselas, a la que se funde en las puntas (UV.y: 1 en ellas)
uniform float escala = 0.9;  // m: la hondura a la que el agua tapa ~63 % del fondo
uniform float alfa_min = 0.35;  // en el borde (hondura 0)
uniform vec2 corriente = vec2(0.0, 0.25);  // m/s
uniform float ondas = 1.0;

varying vec3 wp;
varying float h;
varying float fin;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	h = UV.x;
	fin = UV.y;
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
	vec2 p = wp.xz - corriente * TIME;
	float t = TIME;
	// dos escalas de ondas: las largas del viento y las chicas que se ven de cerca; de lejos (fwidth) se apagan
	vec2 g = vec2(
		sin(p.x * 0.9 + t * 0.7) * 0.5 + sin(p.y * 0.7 - t * 0.9) * 0.4 + (ruido(p * 1.6 + t * 0.3) - 0.5) * 1.2,
		cos(p.y * 0.8 + t * 0.6) * 0.5 + cos(p.x * 0.6 + t * 1.1) * 0.4 + (ruido(p * 1.6 - t * 0.3) - 0.5) * 1.2);
	vec2 g2 = vec2(ruido(p * 7.0 + t), ruido(p * 7.0 - t + 3.1)) - 0.5;
	float lejos = smoothstep(0.05, 0.6, length(fwidth(wp.xz)));
	g = (g * 0.05 + g2 * 0.08 * (1.0 - lejos)) * ondas;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g.x, 0.0, g.y, 0.0)).xyz);
	float k = 1.0 - exp(-max(h, 0.0) / escala);
	if (FRONT_FACING) {
		ALBEDO = mix(mix(color, hondo, k), teselas * 0.5, fin);  // las teselas: la mitad de su color (capa.gdshaderinc, C_AGUA)
		ALPHA = mix(mix(alfa_min, 0.96, k), 1.0, fin);
		ROUGHNESS = 0.06;
		SPECULAR = 0.6;
	} else {
		// desde abajo: la cara de abajo de la lámina, casi opaca
		ALBEDO = hondo * 1.2;
		ALPHA = 0.85;
		ROUGHNESS = 0.5;
		SPECULAR = 0.2;
	}
	METALLIC = 0.0;
}
