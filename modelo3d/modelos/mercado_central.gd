# El Mercado Central (1890, Monumento Histórico), la manzana entre 4 y 5 Oriente, 1 Sur y 1 Norte, cerrado desde el
# terremoto de 2010, con el detalle que pide una cámara a 1,7 m. Reemplaza el hito de la página (capa «hitos» del glb
# dentro de su planta).
#
# Casi todo sale de su ficha, config/hitos/mercado-central.json, que lee también el hito de la página
# (src/js/hitos/mercado-central.js): las alas de la crujía, el galpón de 1 Norte, los pabellones de entrada y de
# esquina, el pasaje, la nave con su techo de linternas y el patio son piezas «cuerpo» y «suelo», y sus frentes,
# plantillas de fachada (modelos/entorno/partes.gd las dibuja; modelos/entorno/hito.gd las arma). Las fotos que
# respaldan cada pieza, con su fecha y su licencia, están en la ficha (`python3 pipeline/hitos_spec.py mercado-central`).
# Aquí queda lo único de este edificio: los áticos curvos de los pabellones de esquina y el mural de 1 Norte.
extends "res://modelos/entorno/hito.gd"


# el ático curvo sobre el ochavo de cada pabellón de esquina (m2013a): un frontón de arco rebajado de 0,4 m de grueso
# entre dos dados, con lo que queda de la balaustrada hacia el lado de 1 Sur
func aticos() -> void:
	var p: Dictionary = P["aticos"]
	var z0: float = p["alto"][0]
	var z1: float = p["alto"][1]
	var g := 0.4
	var era := m.solido
	m.solido = false
	for n in ["esquina_sw", "esquina_se"]:
		var e: Dictionary = P[n]
		var i: int = e["lados"].find("ochavo")
		var q: Array = e["planta"]
		var a := Vector2(q[i][0], q[i][1])
		var b := Vector2(q[(i + 1) % q.size()][0], q[(i + 1) % q.size()][1])
		var L := a.distance_to(b)
		var d := (b - a) / L
		var o := Vector2(d.y, -d.x)
		var s0: float = (L - p["ancho"]) / 2
		var s1: float = s0 + p["ancho"]
		var W := func(s: float, h: float, prof: float) -> Vector3: return f.V(a.x + d.x * s - o.x * prof, a.y + d.y * s - o.y * prof, h)
		var frente := PackedVector2Array([Vector2(s0, z0), Vector2(s1, z0)])
		var atras := PackedVector2Array([Vector2(L - s1, z0), Vector2(L - s0, z0)])
		var arco := []
		for k in 13:
			var t := PI * k / 12.0
			arco.append(Vector2((s0 + s1) / 2 + (s1 - s0) / 2 * cos(t), z1 + p["flecha"] * sin(t)))
		for c in arco:
			frente.append(c)
			atras.append(Vector2(L - c.x, c.y))
		m.superficie(f, a, b, frente, [], K["muro"])
		m.superficie(f, b - o * g, a - o * g, atras, [], K["muro"].darkened(0.08))
		for k in 12:  # el canto del arco
			var c0: Vector2 = arco[k]
			var c1: Vector2 = arco[k + 1]
			var t := PI * (k + 0.5) / 12.0
			m.cara([W.call(c0.x, c0.y, 0.0), W.call(c0.x, c0.y, g), W.call(c1.x, c1.y, g), W.call(c1.x, c1.y, 0.0)], K["blanco"], "liso",
				f.N(d.x * cos(t), d.y * cos(t), sin(t)))
		m.moldura(f, a, b, s0, s1, z1 - 0.14, z1, 0.08, K["blanco"])
		for s in [s0 - 0.5, s1]:  # los dados
			m.moldura(f, a, b, s, s + 0.5, z0, z1 + 0.25, 0.05, K["blanco"], "liso", -g - 0.05)
		# lo que queda de la balaustrada: unos balaustres y su pasamanos, desde un dado hacia la esquina
		var lado := s0 - 0.5 if n == "esquina_se" else s1 + 0.5
		var sg := -1.0 if n == "esquina_se" else 1.0
		for k in 3:
			var s: float = lado + sg * (0.2 + 0.3 * k)
			m.moldura(f, a, b, s - 0.06, s + 0.06, z0, z0 + 0.62, -0.1, K["blanco"], "liso", -0.24)
		m.moldura(f, a, b, minf(lado, lado + sg * 1.0), maxf(lado, lado + sg * 1.0), z0 + 0.62, z0 + 0.74, -0.05, K["blanco"], "liso", -0.3)
	m.solido = era


# el mural del muro de 1 Norte (m2015, mp2018): dos franjas de paños de color, como en la página, y en los paños
# anchos un arco pintado
func mural() -> void:
	var p: Dictionary = P["mural"]
	var cols := []
	for hx in p["colores"]:
		cols.append(Color(hx))
	var u0: float = p["u"][0]
	var u1: float = p["u"][1]
	var a := Vector2(u1, p["v"])  # el muro mira al norte: s corre hacia el poniente
	var b := Vector2(u0, p["v"])
	var h: Array = p["h"]
	var anchos: Array = p["anchos"]
	var era := m.solido
	m.solido = false
	var u := u0
	var k := 0
	while u < u1:
		var e := minf(u1, u + anchos[k % anchos.size()])
		m.panel(f, a, b, u1 - e, u1 - u, h[0], h[1], 0.012, cols[k % cols.size()], "pintura")
		m.panel(f, a, b, u1 - e, u1 - u, h[1], h[2], 0.012, cols[(k * 3 + 5) % cols.size()], "pintura")
		var r := (e - u) / 2 - 0.8
		if r >= 1.2:  # un arco pintado, de otro color
			var s := u1 - (u + e) / 2
			var c: Color = cols[(k * 5 + 2) % cols.size()]
			m.panel(f, a, b, s - r, s + r, h[0], h[2] - r - 0.3, 0.02, c, "pintura")
			pt.lleno(a, b, s, h[2] - r - 0.3, r, 0.02, c, "pintura")
		u = e
		k += 1
	m.solido = era
