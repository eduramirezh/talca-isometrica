# Los dos puentes sobre el Río Claro al final poniente de la Alameda, de cerca: el de la Ruta K-60-J y el antiguo,
# cerrado. Lo medido y lo aproximado está en su ficha (config/hitos/puentes-rio-claro.json), que lee también el hito de
# la página (deckBridge() de src/js/45-landmarks.js): los mismos ejes, anchos, alturas y pasos. Lo que solo ve el 3D:
# la cara de abajo del tablero (se ve desde el agua), la balaustrada calada del antiguo, el cabezal y las columnas de
# las pilas del nuevo hasta el lecho, la luz de los faroles (faroles.gd agregar_fijas()).
#
# Las pilas bajan hasta el lecho del río de modelos/tramo_rio_claro.gd (tierra(x, y)), que se arma antes: este modelo
# espera a que esté (un hermano con `func tierra`), y fuera de su recorte toma el suelo de las teselas. Sus pilas y su
# tablero tienen colisión: en el agua son obstáculos. Recorta de las teselas el puente de la página (la capa «hitos» a
# lo largo de cada tablero). `--sin rio` lo apaga con el río.
extends "res://modelos/entorno/hito.gd"

const Args := preload("res://args.gd")

const PASO := 2.5  # m: las estaciones a lo largo del tablero (las de deckBridge())

var rio: Node  # tramo_rio_claro.gd
var lamparas: Array[Vector3] = []


func recortes() -> Array:
	if "rio" in Args.sin_() or ficha.is_empty():
		return []
	var out := []
	var n: Dictionary = P["nuevo"]
	out.append({"poligono": _cinta(_pts(n["pts"]), n["hw"] + 1.0, 4.0), "capas": ["hitos"]})
	for t in P["antiguo"]["tramos"]:
		out.append({"poligono": _cinta(_pts(t), P["antiguo"]["hw"] + 1.0, 2.0), "capas": ["hitos"]})
	return out


static func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in a:
		out.append(Vector2(q[0], q[1]))
	return out


# una cinta de medio ancho w a lo largo de una polilínea, alargada «mas» m en cada punta
static func _cinta(p: PackedVector2Array, w: float, mas: float) -> PackedVector2Array:
	var q := p.duplicate()
	q[0] += (q[0] - q[1]).normalized() * mas
	q[-1] += (q[-1] - q[-2]).normalized() * mas
	var izq := PackedVector2Array()
	var der := PackedVector2Array()
	for i in q.size():
		var d := (q[mini(i + 1, q.size() - 1)] - q[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-d.y, d.x)
		izq.append(q[i] + n * w)
		der.append(q[i] - n * w)
	der.reverse()
	var out := der + izq
	if Geometry2D.is_polygon_clockwise(out):
		out.reverse()
	return out


func _process(dt: float) -> void:
	if "rio" in Args.sin_():
		set_process(false)
		return
	if listo:
		set_process(false)
		return
	if rio == null:
		for c in get_parent().get_children():
			if c != self and c.has_method("tierra"):
				rio = c
	if rio != null and not rio.get("listo"):
		return
	super(dt)


# el suelo bajo un punto: el lecho o la orilla del río donde lo hay; si no, el de las teselas
func g(x: float, y: float) -> float:
	var h: float = rio.tierra(x, y) if rio != null else NAN
	return S.E(x, y) if is_nan(h) else h


# las estaciones de un tablero cada PASO m: [punto, dirección, normal, distancia, altura]
func _estaciones(pts: PackedVector2Array, h_en: Callable) -> Array:
	var out := []
	var d := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var l := a.distance_to(b)
		var k := maxi(1, ceili(l / PASO))
		var dir := (b - a) / l
		for j in range(0 if i == 0 else 1, k + 1):
			var p := a.lerp(b, float(j) / k)
			if not out.is_empty():
				d += p.distance_to(out[-1][0])
			var h: float = maxf(h_en.call(p), g(p.x, p.y) + 0.3)
			out.append([p, dir, Vector2(-dir.y, dir.x), d, h])
	return out


func V(e: Array, off: float, dh: float) -> Vector3:
	var p: Vector2 = e[0] + e[2] * off
	return Malla.P(p.x, p.y, e[4] + dh)


func _n(e: Array, s: float) -> Vector3:
	return Vector3(e[2].x * s, 0, -e[2].y * s)


# un tablero: arriba, la cara de abajo, la viga, los parapetos o la balaustrada, las pilas y (el nuevo) los postes
# rojos y los faroles
func _tablero(est: Array, hw: float, viga: float, pilas: float, nuevo: bool) -> void:
	var calz: float = P["nuevo"]["calzada"]
	var par := 1.05 if nuevo else 0.9
	for i in est.size() - 1:
		var a: Array = est[i]
		var b: Array = est[i + 1]
		var top := func(o0: float, o1: float, dh: float, col: Color, mat: String) -> void:
			m.cara([V(a, o0, dh), V(b, o0, dh), V(b, o1, dh), V(a, o1, dh)], col, mat, Vector3.UP)
		var lado := func(off: float, s: float, d0: float, d1: float, col: Color, mat: String) -> void:
			m.cara([V(a, off, d0), V(b, off, d0), V(b, off, d1), V(a, off, d1)], col, mat, _n(a, s))
		if nuevo:
			top.call(-calz, calz, 0.0, K["asfalto"], "asfalto")
			for s in [1.0, -1.0]:
				top.call(s * calz, s * (hw - 0.25), 0.15, K["vereda"], "hormigon")
				lado.call(s * calz, -s, 0.0, 0.15, K["vereda"], "hormigon")
		else:
			top.call(-hw + 0.25, hw - 0.25, 0.0, K["antiguo"], "hormigon")
		# la cara de abajo y la viga
		m.solido = false
		m.cara([V(a, -hw, -viga), V(b, -hw, -viga), V(b, hw, -viga), V(a, hw, -viga)], K["viga" if nuevo else "viga_antigua"], "hormigon", Vector3.DOWN)
		m.solido = true
		var cv: Color = K["viga" if nuevo else "viga_antigua"]
		var b0 := 0.15 if nuevo else 0.0
		for s in [1.0, -1.0]:
			lado.call(s * hw, s, -viga, b0, cv, "hormigon")
			if nuevo:
				lado.call(s * hw, s, b0, par, K["parapeto"], "hormigon")
				lado.call(s * (hw - 0.25), -s, b0, par, K["parapeto"], "hormigon")
				top.call(s * (hw - 0.25), s * hw, par, K["parapeto"], "hormigon")
	if not nuevo:
		_balaustrada(est, hw)
	# las pilas, los postes rojos y los faroles
	var sig_pila := pilas / 2.0
	var sig_rojo := 0.0
	var sig_farol := 10.0
	var ls := 1.0
	var fg := Malla.grilla()
	for e in est:
		var p: Vector2 = e[0]
		var dir: Vector2 = e[1]
		var nn: Vector2 = e[2]
		var h: float = e[4]
		var ang := atan2(dir.y, dir.x)
		if e[3] >= sig_pila:
			sig_pila += pilas
			var gp := g(p.x, p.y)
			if h - gp > 2.5:
				if nuevo:
					for s in [1.0, -1.0]:
						var c: Vector2 = p + nn * s * 4.0
						m.prisma(fg, Malla.ngon(c.x, c.y, 0.75, 6), minf(g(c.x, c.y), gp) - 0.5, h - viga - 0.8, K["viga"], "hormigon")
					m.prisma(fg, _rect(p, dir, 0.7, hw - 0.5), h - viga - 0.8, h - viga, K["viga"], "hormigon")
				else:
					var q := _rect(p, dir, 0.6, hw - 0.75)
					var lo := INF
					for c in q:
						lo = minf(lo, g(c.x, c.y))
					m.prisma(fg, q, lo - 0.5, h - viga, K["viga_antigua"], "hormigon")
		if nuevo and e[3] >= sig_rojo:
			sig_rojo += 4.0
			for s in [1.0, -1.0]:
				m.prisma(fg, _rect(p + nn * s * (hw - 0.12), dir, 0.175, 0.175), h + par, h + 1.35, K["rojo"], "pintura")
		if nuevo and e[3] >= sig_farol:
			sig_farol += 35.0
			ls = -ls
			var o := p + nn * ls * (hw - 0.6)
			m.prisma(fg, _rect(o, dir, 0.15, 0.15), h + par, h + 8.0, K["metal"], "metal")
			var brazo := o - nn * ls * 1.0
			m.prisma(fg, _rect2(brazo, dir, nn, 0.125, 1.1), h + 7.8, h + 8.05, K["metal"], "metal")
			var cab := o - nn * ls * 2.0
			m.prisma(fg, _rect2(cab, dir, nn, 0.3, 0.4), h + 7.55, h + 7.85, K["metal"], "metal")
			m.solido = false
			m.cara([Malla.P(cab.x - 0.25, cab.y - 0.25, h + 7.54), Malla.P(cab.x + 0.25, cab.y - 0.25, h + 7.54),
				Malla.P(cab.x + 0.25, cab.y + 0.25, h + 7.54), Malla.P(cab.x - 0.25, cab.y + 0.25, h + 7.54)], K["lampara"], "emisivo", Vector3.DOWN)
			m.solido = true
			lamparas.append(Malla.P(cab.x, cab.y, h + 7.4))
	# los estribos: un muro en cada punta, de la viga al parapeto
	for k in [0, est.size() - 1]:
		var e: Array = est[k]
		var sg := -1.0 if k == 0 else 1.0
		var d: Vector2 = e[1] * sg
		m.cara([V(e, -hw, -viga), V(e, hw, -viga), V(e, hw, 1.0), V(e, -hw, 1.0)], K["viga" if nuevo else "viga_antigua"], "hormigon", Vector3(d.x, 0, -d.y))


# la balaustrada del puente antiguo: un pasamanos sobre balaustres cada 0,5 m y una solera, a cada lado
func _balaustrada(est: Array, hw: float) -> void:
	var fg := Malla.grilla()
	for s in [1.0, -1.0]:
		for i in est.size() - 1:
			var a: Array = est[i]
			var b: Array = est[i + 1]
			var o0: float = s * (hw - 0.25)
			var o1: float = s * hw
			var caja := func(d0: float, d1: float, col: Color) -> void:
				m.cara([V(a, o1, d0), V(b, o1, d0), V(b, o1, d1), V(a, o1, d1)], col, "hormigon", _n(a, s))
				m.cara([V(a, o0, d0), V(b, o0, d0), V(b, o0, d1), V(a, o0, d1)], col, "hormigon", _n(a, -s))
				m.cara([V(a, o0, d1), V(b, o0, d1), V(b, o1, d1), V(a, o1, d1)], col, "hormigon", Vector3.UP)
				m.solido = false
				m.cara([V(a, o0, d0), V(b, o0, d0), V(b, o1, d0), V(a, o1, d0)], col, "hormigon", Vector3.DOWN)
				m.solido = true
			caja.call(0.0, 0.18, K["antiguo2"])
			caja.call(0.74, 0.9, K["antiguo"])
			# los balaustres: el tramo entre a y b
			var l: float = b[3] - a[3]
			var k := maxi(1, roundi(l / 0.5))
			for j in k:
				var t := (j + 0.5) / k
				var p: Vector2 = a[0].lerp(b[0], t) + a[2] * s * (hw - 0.125)
				var h: float = lerpf(a[4], b[4], t)
				m.prisma(fg, _rect(p, a[1], 0.07, 0.07), h + 0.18, h + 0.74, K["antiguo"], "hormigon", false)


# un rectángulo de medio largo a lo largo de dir y medio ancho al través, en grilla (antihorario)
static func _rect(c: Vector2, dir: Vector2, l: float, w: float) -> PackedVector2Array:
	var n := Vector2(-dir.y, dir.x)
	return PackedVector2Array([c - dir * l - n * w, c + dir * l - n * w, c + dir * l + n * w, c - dir * l + n * w])


static func _rect2(c: Vector2, dir: Vector2, nn: Vector2, l: float, w: float) -> PackedVector2Array:
	var n := nn
	var r := PackedVector2Array([c - dir * l - n * w, c + dir * l - n * w, c + dir * l + n * w, c - dir * l + n * w])
	if Geometry2D.is_polygon_clockwise(r):
		r.reverse()
	return r


func nuevo() -> void:
	var n: Dictionary = P["nuevo"]
	var pts := _pts(n["pts"])
	var a := pts[0]
	var b := pts[-1]
	var ha: float = S.E(a.x, a.y) + n["alzar"]
	var hb: float = S.E(b.x, b.y) + n["alzar"]
	var L := a.distance_to(b)
	var est := _estaciones(pts, func(p: Vector2) -> float: return ha + (hb - ha) * p.distance_to(a) / L)
	_tablero(est, n["hw"], n["viga"], n["pilas"], true)


func antiguo() -> void:
	var o: Dictionary = P["antiguo"]
	var a := Vector2(o["a"][0], o["a"][1])
	var b := Vector2(o["b"][0], o["b"][1])
	var ha: float = S.E(a.x, a.y) + o["alzar"]
	var hb: float = S.E(b.x, b.y) + o["alzar"]
	for t in o["tramos"]:
		var est := _estaciones(_pts(t), func(p: Vector2) -> float: return ha + (hb - ha) * (p.x - a.x) / (b.x - a.x))
		_tablero(est, o["hw"], o["viga"], o["pilas"], false)


func despues() -> void:
	var fz := get_parent().get_node_or_null("mapa/faroles")
	if fz and fz.has_method("agregar_fijas"):
		fz.agregar_fijas(lamparas)
