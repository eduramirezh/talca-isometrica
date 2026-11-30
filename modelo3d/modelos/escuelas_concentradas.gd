# Las Escuelas Concentradas (1939–1941, Monumento Histórico 2013), la mitad norte de la manzana de 3 y 4 Oriente, con
# la Plaza Cienfuegos delante, hacia 1 Sur; cerradas desde el terremoto de 2010. Reemplaza el hito de la página (capas
# «hitos», «edificios» y «ciudad» de las teselas dentro de su planta).
#
# Casi todo sale de su ficha, config/hitos/escuelas-concentradas.json, que lee también el hito de la página
# (src/js/hitos/escuelas-concentradas.js): las cinco alas de la U, el bloque bajo de la esquina redonda y la torre
# son piezas «cuerpo», con sus frentes en plantillas de fachada (el de 1 Sur rojo hasta el piso alto, los de las
# calles Oriente, el patio, los testeros de 1 Norte); la plaza, el pasto, el patio y sus canchas, piezas «suelo»
# (modelos/entorno/partes.gd las dibuja; modelos/entorno/hito.gd las arma). Las fotos que respaldan cada pieza, con su
# fecha y su licencia, están en la ficha (`python3 pipeline/hitos_spec.py escuelas-concentradas`). Aquí queda lo único
# de este edificio: las gradas del anfiteatro de la plaza, el reloj de la torre y el letrero del bloque bajo.
extends "res://modelos/entorno/hito.gd"


# las gradas del anfiteatro: medio círculo de anillos de `paso` m que suben `alto` m cada uno desde el escenario (al
# sur, a la altura de la plaza) hacia el edificio, con su contrahuella, su muro de atrás y sus cabezas
func anfiteatro() -> void:
	var p: Dictionary = P["anfiteatro"]
	var cu: float = p["centro"][0]
	var cv: float = p["centro"][1]
	var n := int(p["n"])
	var ng := int(p["gradas"])
	var piso: float = P["plaza"]["h"]
	var Q := func(t: float, r: float, h: float) -> Vector3: return f.V(cu + cos(t) * r, cv + sin(t) * r, h)
	for k in ng:
		var r0: float = p["r"] - k * p["paso"]
		var r1: float = r0 - p["paso"]
		var h: float = piso + (ng - k) * p["alto"]
		var hb: float = piso + (ng - k - 1) * p["alto"]  # la grada de adentro (o el escenario)
		var col: Color = K["baldosa2"] if k % 2 else K["baldosa"]
		for i in n:
			var t0 := PI * i / n
			var t1 := PI * (i + 1) / n
			var tm := (t0 + t1) / 2
			m.cara([Q.call(t0, r0, h), Q.call(t1, r0, h), Q.call(t1, r1, h), Q.call(t0, r1, h)], col, "baldosa", Vector3.UP)
			m.cara([Q.call(t0, r1, h), Q.call(t1, r1, h), Q.call(t1, r1, hb), Q.call(t0, r1, hb)], K["blanco"].darkened(0.1), "hormigon",
				f.N(-cos(tm), -sin(tm)))
			if k == 0:
				m.cara([Q.call(t0, r0, piso), Q.call(t1, r0, piso), Q.call(t1, r0, h), Q.call(t0, r0, h)], K["blanco"].darkened(0.1), "hormigon",
					f.N(cos(tm), sin(tm)))
		for t in [0.0, PI]:  # las cabezas, mirando al sur
			m.cara([Q.call(t, r1, piso), Q.call(t, r0, piso), Q.call(t, r0, h), Q.call(t, r1, h)], K["blanco"].darkened(0.1), "hormigon", f.N(0, -1))


# el reloj redondo en lo alto de la torre (un aro oscuro, la esfera clara y sus punteros) y el letrero de la coronación
func reloj() -> void:
	var p: Dictionary = P["reloj"]
	var t: Array = P["torre"]["caja"]
	var v0: float = t[1]
	var s: float = p["s"]
	var h: float = p["h"]
	var r: float = p["r"]
	var era := m.solido
	m.solido = false
	for capa in [[r + 0.12, 0.04, K["oscuro"]], [r, 0.07, K["esfera"]]]:
		var q := []
		for i in 16:
			var a := TAU * i / 16
			q.append(f.V(s + cos(a) * capa[0], v0 - capa[1], h + sin(a) * capa[0]))
		m.cara(q, capa[2], "liso", f.N(0, -1))
	m.caja(f, s - 0.03, v0 - 0.1, s + 0.03, v0 - 0.07, h - 0.04, h + r * 0.8, K["oscuro"], "metal")
	m.caja(f, s - 0.03, v0 - 0.1, s + r * 0.6, v0 - 0.07, h - 0.03, h + 0.03, K["oscuro"], "metal")
	var l: Array = p["letrero"]
	m.caja(f, l[0], v0 - 0.15, l[1], v0, l[2], l[3], K["letrero"], "pintura")
	m.solido = era


# «Escuela Superior de Hombres» en letras crema sobre el frente del bloque bajo (e2013)
func letras() -> void:
	var p: Dictionary = P["letras"]
	var v: float = P["bloque"]["planta"][0][1]
	var lb := Label3D.new()
	lb.text = p["texto"]
	lb.font_size = 64
	lb.pixel_size = 0.012
	lb.modulate = K["crema"]
	lb.outline_size = 0
	lb.double_sided = false
	var n := f.N(0, -1)
	lb.position = f.V(p["s"], v - 0.03, p["h"])
	lb.basis = Basis.looking_at(-n, Vector3.UP)
	add_child(lb)
