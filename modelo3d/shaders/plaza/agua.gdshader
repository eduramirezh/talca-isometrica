// El agua de las piletas: una lámina poco profunda y algo transparente (deja ver el fondo pintado de azul) con ondas
// que se mueven y reflejos del cielo. `cae` > 0 la vuelve el agua que rebalsa de un plato (UV.x la vuelta, UV.y los
// metros de caída, hasta `largo`): una lámina en el borde que se separa en `hilos` hilos, que se adelgazan y se cortan
// en gotas al caer; de lejos, donde un hilo mide menos de un píxel, queda una cortina pareja. `espuma` > 0 (el ancho de
// un anillo, en UV.y): la espuma donde esa agua cae.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform vec3 color : source_color = vec3(0.35, 0.55, 0.62);
uniform float alfa = 0.55;
uniform float cae = 0.0;
uniform float hilos = 60.0;
uniform float largo = 1.0;
uniform float espuma = 0.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	if (espuma > 0.0) {
		float y = clamp(UV.y / espuma, 0.0, 1.0);
		float n = ruido(wp.xz * 38.0 + vec2(TIME * 3.1, -TIME * 2.3)) * 0.6 + ruido(wp.xz * 90.0 - TIME * 5.0) * 0.4;
		ALBEDO = vec3(0.93, 0.96, 0.97);
		ALPHA = 4.0 * y * (1.0 - y) * smoothstep(0.3, 0.7, n) * 0.85;
		ROUGHNESS = 0.6;
	} else if (cae > 0.0) {
		float u = UV.x * hilos;
		float id = floor(u);
		float v = clamp(UV.y / largo, 0.0, 1.0);
		float r1 = hash(vec2(id, 1.7));
		float f = fract(u) - 0.5 + 0.12 * sin(v * 7.0 + r1 * 6.28 + TIME * 2.0);
		float ancho = mix(0.36, 0.17, v) * (0.6 + 0.8 * r1);  // el hilo se adelgaza al caer
		float hilo = 1.0 - smoothstep(ancho * 0.5, ancho, abs(f));
		float gotas = ruido(vec2(id * 3.7, UV.y * 16.0 - TIME * (5.0 + 2.0 * r1) * cae));
		hilo *= mix(1.0, smoothstep(0.3, 0.55, gotas), smoothstep(0.15, 0.8, v));
		float lamina = (1.0 - smoothstep(0.0, 0.12, v)) * 0.5;  // sobre el borde del plato, antes de separarse
		hilo = mix(max(hilo, lamina), 0.4, smoothstep(0.35, 1.2, fwidth(u)));
		float brillo = ruido(vec2(u * 3.0, UV.y * 30.0 - TIME * 9.0 * cae));
		ALBEDO = mix(vec3(0.72, 0.84, 0.9), vec3(1.0), brillo);
		ALPHA = clamp(hilo, 0.0, 1.0) * (0.55 + 0.4 * brillo) * smoothstep(0.0, 0.03, v);
		ROUGHNESS = 0.08;
		SPECULAR = 0.6;
		EMISSION = vec3(0.04);
	} else {
		vec2 p = wp.xz;
		float t = TIME;
		vec2 g = vec2(
			sin(p.x * 3.1 + t * 1.3) + sin(p.y * 2.3 - t * 1.7) * 0.6 + (ruido(p * 4.0 + t) - 0.5) * 1.5,
			cos(p.y * 2.9 + t * 1.1) + cos(p.x * 2.1 + t * 1.9) * 0.6 + (ruido(p * 4.0 - t) - 0.5) * 1.5);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g.x * 0.05, 0.0, g.y * 0.05, 0.0)).xyz);
		ALBEDO = color;
		ALPHA = alfa;
		ROUGHNESS = 0.04;
		SPECULAR = 0.7;
		METALLIC = 0.0;
	}
}
