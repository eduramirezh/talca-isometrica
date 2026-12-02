# El plano del entorno de la plaza, en metros de grilla (x al oriente, y al norte; en Godot X = x, Z = -y): el
# borde de la plaza, las calzadas, las veredas y los edificios de OSM (datos/plaza-osm.json: data/plaza-osm.json de
# tools/juego_osm.py, copiado por `make modelo3d`). Lo comparten
# calles.gd, fachadas.gd y catedral.gd.
#
# Las medidas: las fachadas, de las plantas de OSM (las cuatro caras: 1 Poniente x = -67, 1 Norte y = 69,
# 1 Oriente x = 71, 1 Sur y = -72,5); el borde de la plaza, la planta de su ficha (config/hitos/plaza-de-armas.json,
# el parque w479529034: la comparte con el hito de la página), que es la solera del lado de la plaza: la plaza va a
# E + 0,30 y la calzada a E + 0,12; hasta dónde siguen las calles (lejos()), su pieza «calles». La solera del lado de las manzanas, de la imagen de Esri (satellite.py punto …
# --rejilla=5) y de los árboles de vereda de OSM en 1 Norte (y = 66,5–67,4): veredas de 2,5 m en 1 Poniente, 3,5 m
# en 1 Norte y 1 Oriente y 4 m en 1 Sur. Las calles del mapa de la página son más anchas que las reales (11 m,
# centradas en el eje del grafo): aquí la calzada va de solera a solera. Lo aproximado: el ancho de las veredas
# (±1 m), las calles que siguen más allá de las esquinas (un ancho fijo sobre el eje de OSM). Las islas peatonales de
# las cuatro esquinas (islas()): la pieza «islas» de la ficha, con sus fuentes y lo aproximado (±2 m).
extends RefCounted

const Hito := preload("res://modelos/entorno/hito.gd")
const OSM := "res://datos/plaza-osm.json"
const ALTO_CALZADA := 0.12
const ALTO_VEREDA := 0.30

# líneas de fachada y soleras de las cuatro calles que rodean la plaza
const FACHADA := {"O": -67.0, "N": 69.0, "E": 71.0, "S": -72.5}
const SOLERA := {"O": -64.5, "N": 65.5, "E": 67.5, "S": -68.5}

static var _osm := {}
static var _ficha := {}
static var _islas := []


# la ficha de la plaza (datos/hito-plaza-de-armas.json, de `make datos3d`) y sus piezas, con lo del 3D encima
static func ficha() -> Dictionary:
	if _ficha.is_empty():
		_ficha = Hito.leer("plaza-de-armas")
	return _ficha


static func pieza(n: String) -> Dictionary:
	return Hito.piezas(ficha()).get(n, {})


# el contorno de la plaza: la planta de la ficha (antihoraria) al revés, en el orden en que lo dibujan los dos lados
# desde que se copió de OSM (otro orden cambia los triángulos de la plaza, de las calles y de las fachadas)
static func pz() -> PackedVector2Array:
	var o := PackedVector2Array()
	for q in ficha().get("planta", []):
		o.append(Vector2(q[0], q[1]))
	o.reverse()
	return o


# hasta dónde siguen las calles más allá de las esquinas (la pieza «calles» de la ficha; la página: calles-plaza.js)
static func lejos() -> float:
	return pieza("calles").get("hasta", 0.0)


# las islas peatonales de las esquinas (la pieza «islas» de la ficha): de cada una, {nombre, pol: su planta
# antihoraria con las puntas redondeadas, alto: m sobre la calzada, d: lo demás de la ficha (solera, palmera, semaforo,
# ceda, totem, cebra)}. No son calzada ni vereda: calles.gd las saca de la calzada y las dibuja
static func islas() -> Array:
	if _islas.is_empty():
		var p := pieza("islas")
		var esq: Dictionary = p.get("esquinas", {})
		for n in esq:
			var q := PackedVector2Array()
			for v in esq[n]["planta"]:
				q.append(Vector2(v[0], v[1]))
			if Geometry2D.is_polygon_clockwise(q):
				q.reverse()
			_islas.append({"nombre": n, "pol": redondear(q, p.get("radio", 0.8)), "alto": float(p.get("alto", 0.15)), "d": esq[n]})
	return _islas


# la isla que contiene a p (o {})
static func isla_en(p: Vector2) -> Dictionary:
	for i in islas():
		if Geometry2D.is_point_in_polygon(p, i["pol"]):
			return i
	return {}


# un polígono con las esquinas redondeadas con radio r: en cada vértice, un arco tangente a sus dos lados (más
# chico si un lado es corto: la tangente no pasa de 0,45 del lado)
static func redondear(p: PackedVector2Array, r: float, pasos := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var k := p.size()
	for i in k:
		var b := p[i]
		var u := (p[(i + k - 1) % k] - b)
		var v := (p[(i + 1) % k] - b)
		var ang := u.angle_to(v)
		if absf(ang) < 0.05 or absf(absf(ang) - PI) < 0.05 or r <= 0.0:
			out.append(b)
			continue
		var medio := absf(ang) / 2.0
		var t := minf(r / tan(medio), 0.45 * minf(u.length(), v.length()))
		var rr := t * tan(medio)
		var c := b + (u.normalized() + v.normalized()).normalized() * (rr / sin(medio))
		var a0 := (b + u.normalized() * t - c).angle()
		var a1 := (b + v.normalized() * t - c).angle()
		var da := wrapf(a1 - a0, -PI, PI)
		for j in pasos + 1:
			out.append(c + Vector2.from_angle(a0 + da * j / pasos) * rr)
	return out


# las calzadas: el anillo alrededor de la plaza (menos la plaza) y los ocho tramos que siguen desde las esquinas,
# [x0, y0, x1, y1]; cada tramo, con su vereda a cada lado hasta las fachadas ([x0, y0, x1, y1] de fachada a fachada)
static func tramos() -> Array:
	var L := lejos()
	return [
		# calle, calzada, fachada a fachada
		["1 Norte", [-L, 59.5, -64.5, 69.0], [-L, 57.0, -67.0, 72.5]],
		["1 Norte", [67.5, 58.0, L, 65.5], [71.0, 55.0, L, 69.5]],
		["1 Sur", [-L, -68.5, -64.5, -58.5], [-L, -75.0, -67.0, -55.0]],
		["1 Sur", [67.5, -68.5, L, -58.0], [71.0, -71.0, L, -54.5]],
		["1 Poniente", [-64.5, 65.5, -59.5, 100.0], [-68.0, 69.0, -56.0, 100.0]],
		["1 Poniente", [-64.5, -L, -57.5, -68.5], [-69.0, -L, -55.0, -72.5]],
		["1 Oriente", [59.5, 65.5, 66.0, L], [56.0, 69.0, 69.0, L]],
		["1 Oriente", [59.0, -L, 67.5, -68.5], [55.0, -L, 71.0, -72.5]],
	]


# con los nombres que leen calles.gd y fachadas.gd; se calculan al cargar este script (después de _ficha)
static var LEJOS: float = lejos()
static var TRAMOS: Array = tramos()


static func rect(r: Array) -> PackedVector2Array:
	return PackedVector2Array([Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])])


static func anillo_calzada() -> PackedVector2Array:
	return rect([SOLERA["O"], SOLERA["S"], SOLERA["E"], SOLERA["N"]])


static func anillo_fachadas() -> PackedVector2Array:
	return rect([FACHADA["O"], FACHADA["S"], FACHADA["E"], FACHADA["N"]])


static func osm() -> Dictionary:
	if _osm.is_empty():
		var f := FileAccess.open(OSM, FileAccess.READ)
		if f == null:
			push_error("plano.gd: falta %s: corra `make modelo3d`" % OSM)
		if f:
			_osm = JSON.parse_string(f.get_as_text())
	return _osm


# la planta de un edificio de OSM por su id, como PackedVector2Array antihoraria en (x, y) de grilla
static func edificio(id: int) -> PackedVector2Array:
	for b in osm().get("edificios", []):
		if int(b["id"]) == id:
			var o := PackedVector2Array()
			for p in b["anillo"]:
				o.append(Vector2(p[0], p[1]))
			if Geometry2D.is_polygon_clockwise(o):
				o.reverse()
			return o
	push_warning("plano.gd: no está el edificio w%d en plaza-osm.json" % id)
	return PackedVector2Array()


static func nodos(tipo: String) -> Array:
	return osm().get("nodos", []).filter(func(n): return n["tipo"] == tipo)


# un polígono crecido (o achicado) m metros, el primero que da offset_polygon
static func crecer(p: PackedVector2Array, m: float) -> PackedVector2Array:
	var r := Geometry2D.offset_polygon(p, m, Geometry2D.JOIN_MITER)
	return r[0] if not r.is_empty() else p
