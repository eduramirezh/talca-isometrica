# El Liceo Abate Molina, en la Alameda entre 5 y 6 Oriente, con el detalle que pide una cámara a 1,7 m: el edificio
# histórico (sus crujías alrededor de dos patios de luz por ala y el pabellón de la entrada), la zona nueva de
# 2012–2015, las canchas techadas y la piscina al norte, el antepatio con su reja y la estatua del Abate Molina en la
# vereda. Reemplaza el hito de la página (las capas «hitos», «edificios» y «ciudad» del glb dentro del recinto).
#
# Casi todo sale de su ficha, config/hitos/liceo-abate-molina.json, que lee también el hito de la página
# (src/js/hitos/liceo-abate-molina.js): las crujías, el pabellón, la zona nueva, las canchas, la piscina y los
# pavimentos son piezas «cuerpo» y «suelo», sus frentes plantillas de fachada y sus techos a cuatro aguas detrás del
# pretil (modelos/entorno/partes.gd las dibuja; modelos/entorno/hito.gd las arma). Las fotos que respaldan cada pieza,
# con su fecha y su licencia, están en la ficha (`python3 pipeline/hitos_spec.py liceo-abate-molina`). Aquí queda lo
# único de este liceo: los peldaños, el mástil y el letrero del pabellón, la multicancha, la reja del antepatio con el
# arco de fierro del portón, y la estatua.
#
# Está a ~800 m de la plaza: hito.gd lo arma cuando llega su tesela.
extends "res://modelos/entorno/hito.gd"


# los peldaños a la puerta (c2024b: cuatro), el mástil con la bandera chilena sobre el pretil y el letrero «Liceo de
# Hombres» (una franja de letras, sin el texto) en el paño de arriba del pabellón
func portada() -> void:
	var p: Dictionary = P["portada"]
	var pe: Dictionary = p["peldanos"]
	var v1: float = P["pabellon"]["caja"][1]
	var n := int(pe["n"])
	for k in n:
		var v: float = pe["v"] + (v1 - pe["v"]) * k / n
		m.caja(f, pe["u"][0], v, pe["u"][1], v1, -0.3, pe["paso"] * (k + 1), K["zocalo"], "hormigon")
	var ms: Dictionary = p["mastil"]
	var mu: float = ms["en"][0]
	var mv: float = ms["en"][1]
	var h0: float = P["pabellon"]["h"][1]
	var h1: float = h0 + ms["alto"]
	m.cilindro(f, mu, mv, 0.12, h0, h0 + 0.3, K["blanco"], "liso", 8)
	m.cilindro(f, mu, mv, 0.05, h0 + 0.3, h1, K["mastil"], "metal", 8)
	# la bandera, de 2,25 × 1,5 m, tendida al oriente: el cuadro azul con la estrella junto al mástil, blanco arriba y
	# rojo abajo
	var era := m.solido
	m.solido = false
	var b0 := h1 - 1.7
	var tela := [[mu + 0.05, mu + 0.8, b0 + 0.75, b0 + 1.5, K["azul"]], [mu + 0.8, mu + 2.3, b0 + 0.75, b0 + 1.5, K["blanco"]],
		[mu + 0.05, mu + 2.3, b0, b0 + 0.75, K["rojo"]]]
	for t in tela:
		var a := Vector2(t[0], mv)
		var b := Vector2(t[1], mv)
		m.panel(f, a, b, 0.0, t[1] - t[0], t[2], t[3], 0.0, t[4], "pintura")
		m.panel(f, b, a, 0.0, t[1] - t[0], t[2], t[3], 0.0, t[4], "pintura")
	m.panel(f, Vector2(mu, mv), Vector2(mu + 1, mv), 0.36, 0.5, b0 + 1.06, b0 + 1.2, -0.01, K["blanco"], "pintura")
	m.solido = era
	# el letrero: una franja de letras en relieve, del color de la faja, en el paño blanco de arriba
	var cj: Array = P["pabellon"]["caja"]
	var a := Vector2(cj[0], cj[1])
	var b := Vector2(cj[2], cj[1])
	var L := a.distance_to(b)
	var s := L / 2 - 1.9
	m.solido = false
	while s < L / 2 + 1.9:
		m.moldura(f, a, b, s, s + 0.18, 10.5, 10.78, 0.05, K["crema2"])
		s += 0.26 if int(s * 10) % 7 != 0 else 0.5  # las letras y los espacios entre palabras
	m.solido = era


# la multicancha del patio, con sus líneas (5 cm en el 3D) y un aro en cada cabecera
func multicancha() -> void:
	var p: Dictionary = P["multicancha"]
	var c: Array = p["caja"]
	var h: float = p["h"]
	var lw: float = p["linea"]
	m.piso(f, m.rect(c[0], c[1], c[2], c[3]), h, K["multicancha"], "hormigon")
	var cm: float = (c[0] + c[2]) / 2.0
	var vm: float = (c[1] + c[3]) / 2.0
	for q in [[c[0], c[1], c[2], c[1] + lw], [c[0], c[3] - lw, c[2], c[3]], [c[0], c[1], c[0] + lw, c[3]], [c[2] - lw, c[1], c[2], c[3]],
			[cm - lw / 2, c[1], cm + lw / 2, c[3]]]:
		m.piso(f, m.rect(q[0], q[1], q[2], q[3]), h + 0.005, K["linea"], "pintura")
	for sg in [-1.0, 1.0]:  # los aros: poste, tablero blanco y aro naranjo
		var u: float = (c[0] - 1.0) if sg < 0 else (c[2] + 1.0)
		m.caja(f, u - 0.08, vm - 0.08, u + 0.08, vm + 0.08, -0.3, 3.4, K["fierro"], "metal")
		var ub: float = u - sg * 1.2
		m.caja(f, u - sg * 0.1 - 0.05, vm - 0.05, ub, vm + 0.05, 3.2, 3.3, K["fierro"], "metal")
		m.caja(f, ub - 0.03, vm - 0.9, ub + 0.03, vm + 0.9, 2.9, 3.95, K["linea"], "pintura")
		m.cilindro(f, ub - sg * 0.3, vm, 0.23, 3.05, 3.08, Color("d2602a"), "metal", 10, false)


# el cierro del antepatio a la Alameda (c2024a, c2024b): el murete blanco con su reja de barrotes y pilares cuadrados
# blancos; el portón, entre dos pilares más altos, con dos postes de celosía de fierro, sus faroles y el arco de fierro
# que lleva el nombre del liceo
func reja() -> void:
	var p: Dictionary = P["reja"]
	var v0: float = p["v"][0]
	var v1: float = p["v"][1]
	var vm := (v0 + v1) / 2
	var z0: float = p["alto"][0]
	var z1: float = p["alto"][1]
	for t in p["tramos"]:
		var a: float = t[0]
		var b: float = t[1]
		m.caja(f, a, v0, b, v1, -0.3, z0, K["blanco"], "liso", K["blanco"])
		m.caja(f, a, vm - 0.04, b, vm + 0.04, z1 - 0.06, z1, K["fierro"], "metal")
		m.caja(f, a, vm - 0.03, b, vm + 0.03, z0 + 0.12, z0 + 0.17, K["fierro"], "metal")
		var so := m.solido
		m.solido = false
		var u := a + 0.12
		while u < b - 0.05:
			m.caja(f, u - 0.012, vm - 0.012, u + 0.012, vm + 0.012, z0, z1 + 0.12, K["fierro"], "metal")
			u += 0.13
		m.solido = so
		var n := maxi(1, roundi((b - a) / p["pilares"]))
		for k in n + 1:
			var pu := a + (b - a) * k / n
			m.caja(f, pu - 0.25, vm - 0.25, pu + 0.25, vm + 0.25, -0.3, 2.3, K["blanco"])
			m.caja(f, pu - 0.3, vm - 0.3, pu + 0.3, vm + 0.3, 2.3, 2.42, K["blanco"])
	var g: Array = p["puerta"]
	for u in g:
		m.caja(f, u - 0.35, vm - 0.35, u + 0.35, vm + 0.35, -0.3, 2.9, K["blanco"])
		m.caja(f, u - 0.4, vm - 0.4, u + 0.4, vm + 0.4, 2.9, 3.05, K["blanco"])
	# los postes de celosía y sus faroles, justo adentro de los pilares
	var pa: float = g[0] + 0.6
	var pb: float = g[1] - 0.6
	var era := m.solido
	for u in [pa, pb]:
		m.caja(f, u - 0.14, vm - 0.14, u + 0.14, vm + 0.14, -0.3, 3.6, K["fierro"], "metal")
		m.solido = false
		var z := 0.3
		while z < 3.5:  # la celosía: los huecos como cuadros más claros en las caras
			for sg in [-1.0, 1.0]:  # a -> b con su cara hacia afuera a la derecha: al sur y al norte
				var ca := Vector2(u - sg * 0.14, vm + sg * 0.14)
				var cb := Vector2(u + sg * 0.14, vm + sg * 0.14)
				m.panel(f, ca, cb, 0.06, 0.22, z, z + 0.16, 0.005, K["fierro"].lightened(0.25), "metal")
			z += 0.3
		m.caja(f, u - 0.2, vm - 0.2, u + 0.2, vm + 0.2, 3.6, 4.05, K["vidrio"], "ventana")
		m.piramide(f, Malla.ngon(u, vm, 0.26, 4, PI / 4), 4.05, 4.3, u, vm, K["fierro"], "metal")
		m.solido = era
	# el arco: rebajado, de poste a poste, en dos fajas de fierro con radios entre ellas (las letras van ahí)
	m.solido = false
	var s := (pa + pb) / 2
	var R := (pb - pa) / 2
	var za := 3.3
	var arco := func(t: float, r: float, fl: float) -> Vector2: return Vector2(s + r * cos(t), za + fl * sin(t))
	var nn := 14
	for k in nn:
		var t0 := PI * k / nn
		var t1 := PI * (k + 1) / nn
		for faja in [[R, 1.0, 0.1], [R - 0.05, 0.55, 0.07]]:
			var r: float = faja[0]
			var fl: float = faja[1]
			var e: float = faja[2]
			var p0: Vector2 = arco.call(t0, r, fl)
			var p1: Vector2 = arco.call(t1, r, fl)
			for sg in [-1.0, 1.0]:
				var q := [f.V(p0.x, vm, p0.y), f.V(p1.x, vm, p1.y), f.V(p1.x, vm, p1.y - e), f.V(p0.x, vm, p0.y - e)]
				m.cara(q, K["fierro"], "metal", f.N(0, sg))
		if k > 0:  # los radios entre las dos fajas
			var q0: Vector2 = arco.call(t0, R - 0.05, 0.55)
			var q1: Vector2 = arco.call(t0, R, 1.0)
			for sg in [-1.0, 1.0]:
				var q := [f.V(q0.x - 0.02, vm, q0.y), f.V(q0.x + 0.02, vm, q0.y), f.V(q1.x + 0.02, vm, q1.y), f.V(q1.x - 0.02, vm, q1.y)]
				m.cara(q, K["fierro"], "metal", f.N(0, sg))
	m.solido = era


# el monumento al Abate Molina (c2024c): el pedestal de piedra gris verdosa, de basa, dado y cornisa, y la figura de
# bronce de pie, con su capa, y el águila a su lado
func estatua() -> void:
	var p: Dictionary = P["estatua"]
	var su: float = p["en"][0]
	var sv: float = p["en"][1]
	var pd := func(r: float, h0: float, h1: float, col: Color) -> void:
		m.caja(f, su - r, sv - r, su + r, sv + r, h0, h1, col, "hormigon")
	pd.call(0.95, -0.3, 0.45, K["piedra2"])
	pd.call(0.85, 0.45, 0.75, K["piedra"])
	pd.call(0.7, 0.75, 3.0, K["piedra"])
	pd.call(0.82, 3.0, 3.2, K["piedra2"])
	pd.call(0.88, 3.2, 3.38, K["piedra2"])
	# la figura: un torno con la forma de un hombre de pie con levita y capa (2,3 m, más grande que el natural)
	var perfil := [Vector2(0.34, 0.0), Vector2(0.36, 0.15), Vector2(0.33, 0.9), Vector2(0.27, 1.2), Vector2(0.3, 1.5),
		Vector2(0.34, 1.68), Vector2(0.14, 1.78), Vector2(0.1, 1.84), Vector2(0.13, 1.95), Vector2(0.12, 2.12), Vector2(0.0, 2.2)]
	m.torno(f.V(su, sv + 0.1, 3.38), perfil, 10, K["bronce"], 0.0, true)
	# los brazos: uno con el libro al pecho, el otro con la pluma
	m.caja(f, su + 0.15, sv - 0.32, su + 0.45, sv - 0.12, 4.65, 4.95, K["bronce2"], "metal")
	m.caja(f, su - 0.55, sv - 0.2, su - 0.32, sv + 0.05, 4.45, 4.95, K["bronce"], "metal")
	# el águila, a su derecha (al poniente)
	m.caja(f, su - 0.7, sv - 0.25, su - 0.3, sv + 0.3, 3.38, 3.95, K["bronce2"], "metal")
	m.caja(f, su - 0.62, sv - 0.32, su - 0.42, sv - 0.12, 3.95, 4.15, K["bronce2"], "metal")
