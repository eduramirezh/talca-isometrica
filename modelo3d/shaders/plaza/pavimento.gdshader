// Las baldosas de la Plaza de Armas, dibujadas en el espacio del mundo (metros de grilla): baldosas de hormigón de 40 cm
// con dos surcos en L de esquina redonda cada una, puestas en espejo de una a la otra, de modo que los surcos siguen de
// baldosa en baldosa y se leen como cuadrados redondeados que se enlazan (rectificado de «Plaza de Armas de Talca en
// 2024 02»; el mismo dibujo en «Talca, plaza (15711413856)», de 2014). Bandas lisas de una baldosa de ancho, de un
// malva terroso, cada 6 m (la página las pone cada 6 m; el ancho y que son lisas, de las fotos de 2018 y 2024), y un
// tono distinto por baldosa con manchas de desgaste. El tono, medido contra la solera blanca de los prados y contra la
// losa del escudo en fotos de 2014, 2018 y 2024 (tools/tono.py; las medidas, en el CHANGELOG): la baldosa
// refleja la mitad que la pintura blanca, y la banda, tres cuartos de la baldosa. Aproximado: dónde van las bandas (en
// la plaza enmarcan paños que siguen los paseos, algunos de baldosa ocre) y las medidas del surco (±2 cm).
shader_type spatial;
render_mode cull_back;

uniform vec3 base_col : source_color = vec3(0.65, 0.644, 0.63);
uniform vec3 banda_col : source_color = vec3(0.63, 0.57, 0.56);
uniform float baldosa = 0.4;     // m
uniform float paso_banda = 6.0;  // m entre bandas
uniform float relieve = 1.0;
uniform float dibujo = 1.0;      // 0: sin surcos, solo las juntas (los adoquines)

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

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// distancia a un surco en L de esquina redonda dentro de una baldosa (coordenadas 0..1): baja por x = a desde el borde
// y = 0, dobla con radio r y sale por el borde x = 0 a la altura y = a
float ele(vec2 f, float a, float r) {
	float d = min(seg(f, vec2(a, 0.0), vec2(a, a - r)), seg(f, vec2(a - r, a), vec2(0.0, a)));
	vec2 c = f - vec2(a - r);
	if (c.x > 0.0 && c.y > 0.0) d = min(d, abs(length(c) - r));
	return d;
}

// los dos surcos de una baldosa: uno del borde de arriba al de la izquierda y el otro, su reflejo en la diagonal, del
// de la derecha al de abajo; se cruzan en dos puntos
float surcos(vec2 f) {
	return min(ele(f, 0.77, 0.2), ele(vec2(1.0) - f.yx, 0.77, 0.2));
}

void fragment() {
	vec2 p = vec2(wp.x, -wp.z);
	vec2 q = p / baldosa;
	vec2 id = floor(q);
	vec2 f = fract(q);
	// en espejo de una baldosa a la otra, en x y en y: los surcos calzan en las juntas
	vec2 par = mod(id, 2.0);
	if (par.x > 0.5) f.x = 1.0 - f.x;
	if (par.y > 0.5) f.y = 1.0 - f.y;
	float fw = max(length(fwidth(q)), 1e-4);
	float lejos = smoothstep(0.06, 0.25, fw);  // a lo lejos el dibujo se funde en su tono medio
	// las bandas: una baldosa lisa cada paso_banda
	float n = max(round(paso_banda / baldosa), 2.0);
	vec2 mb = mod(id, n);
	float banda = 1.0 - step(0.5, min(mb.x, mb.y));
	float ranura = (1.0 - smoothstep(0.022, 0.022 + fw * 1.5, surcos(f))) * dibujo * (1.0 - banda);
	vec2 fb = fract(q);
	float junta = 1.0 - smoothstep(0.012, 0.02 + fw, min(min(fb.x, 1.0 - fb.x), min(fb.y, 1.0 - fb.y)));

	vec3 col = mix(base_col, banda_col, banda);
	col *= 0.95 + 0.1 * hash(id);                      // cada baldosa con su tono
	float mancha = ruido(p * 0.35) * 0.6 + ruido(p * 1.7) * 0.4;
	col *= 0.9 + 0.16 * mancha;                        // desgaste y suciedad
	// el surco y la junta, con la tierra que juntan: de cerca, casi la mitad de oscuros; de lejos, su parte del tono
	// medio (los surcos cubren ~12 % de la baldosa y las juntas ~8 %)
	float medio = mix(0.094, 0.04, max(banda, 1.0 - dibujo));
	float oscuro = mix(max(ranura * 0.45, junta * 0.5), medio, lejos);
	col *= 1.0 - oscuro;
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.35;

	// bajorrelieve: el surco y la junta hundidos 4 mm (gradiente de superficie, sin textura de normales)
	float h = -max(ranura, junta) * 0.004 * relieve * (1.0 - lejos);
	vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX);
	float dhx = dFdx(h), dhy = dFdy(h);
	vec3 r1 = cross(dpy, NORMAL), r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
