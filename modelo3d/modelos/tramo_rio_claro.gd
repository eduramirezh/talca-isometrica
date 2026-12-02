# El Río Claro junto al extremo poniente de la Alameda, de cerca: del puente antiguo al norte del Parque Río Claro y de
# orilla a orilla, con agua de verdad. Lo medido y lo aproximado está en su ficha (config/hitos/tramo-rio-claro.json);
# aquí, cómo se arma.
#
# Las teselas dibujan el río como la página: una lámina a 0,17 m sobre el relieve, que es plano donde hay agua (trampa
# «Los ríos están nivelados»): no tiene hondura. Este modelo recorta de las teselas el agua de OSM (el anillo de
# datos/plano.json que contiene «dentro», con sus islas) más una franja de «orilla» m a cada lado, entre dos líneas de y
# (recortes(): sale de los datos, trampa «El recorte sale de los datos, no del relieve»), y lo arma de nuevo en una
# grilla de «paso» m:
#   - el fondo: bajo el nivel del agua, tan hondo como dice «lecho» a lo largo del río, y desde cada orilla más hondo
#     hacia el centro en el «bajo» de su tipo (orillas: natural, playa, ripio, enrocado, isla); bajo los puentes los
#     brazos son bajos y asoman bancos de ripio;
#   - las orillas: del agua sube una playa de «ancho» m hasta «alto» sobre el agua, y desde ahí hasta el borde del
#     recorte, donde toma la altura de la tesela (suelo.gd E(), justo afuera: trampa «Un modelo que recorta el terreno
#     no puede leerlo ahí»); sus colores van de los de su tipo al de la tesela en ese punto;
#   - el agua: una lámina propia (shaders/rio.gdshader), sin colisión, con la hondura de cada vértice, plana en la poza
#     y con un rápido bajo el puente antiguo; en las dos puntas se funde en «fundido» m con el agua y el fondo de las
#     teselas, que siguen igual afuera.
# El fondo y las orillas tienen colisión: se camina por la playa, se entra al agua y se sale por cualquier orilla; el
# agua no la tiene. Lo que va sobre el agua o la orilla (los puentes, los muelles del parque) son otros modelos, que
# esperan a este (listo) y se apoyan en tierra(x, y).
#
# Lo que da a los demás (lo usa agua.gd, la API del agua de mundo.gd):
#   agua(x, y) -> Vector2(nivel, fondo)   # en metros de grilla; Vector2(NAN, NAN) donde no hay agua de este modelo
#   tierra(x, y) -> float                 # la altura del suelo (fondo u orilla); NAN fuera del recorte
#   caja() -> Rect2                       # la caja de grilla del recorte
# Se arma lejos de la plaza: espera sus teselas (hito.gd). `--sin rio` lo apaga (para comparar con --fps).
extends "res://modelos/entorno/hito.gd"

const Args := preload("res://args.gd")
const Mat := preload("res://materiales.gd")
const Arboles := preload("res://modelos/plaza/arboles.gd")
const Piezas := preload("res://modelos/plaza/piezas.gd")

const CUBO := 20.0  # m: las celdas en que se anotan los tramos de orilla
const RADIO := 60.0  # m: hasta dónde se busca la orilla más cercana (más lejos, el fondo ya llegó a su hondura)
const TROZO := 65.0  # m: el recorte va en trozos de este alto en y (cajas chicas para recorte.gd)
const FALDON := 0.6  # m: el faldón bajo el borde del recorte, que tapa las rendijas con el suelo de las teselas

var apagado := false
var recs := []
var cortes := []  # PackedVector2Array: los trozos del recorte
var aguas := []  # PackedVector2Array: el agua de OSM dentro de la franja
var islas := []  # PackedVector2Array
var segs := []  # [a: Vector2, b: Vector2, lado: int]  (0 poniente, 1 oriente, 2 isla)
var cubos := {}  # Vector2i -> PackedInt32Array de segs
var caja_ := Rect2()
var y0 := 0.0
var y1 := 0.0
var M := 18.0
var paso := 2.5
var fund := 90.0
var eje := PackedVector2Array()  # el eje del río (para saber de qué lado está cada orilla)

# la grilla: vértice (i, j) en (gx + i paso, gy + j paso)
var gx := 0.0
var gy := 0.0
var nx := 0
var ny := 0
var H := PackedFloat32Array()  # el suelo
var L := PackedFloat32Array()  # el nivel del agua
var dentro := PackedByteArray()  # 1: el vértice está en el recorte
var C := PackedColorArray()
var arriba := PackedByteArray()  # 1: orilla alta (maleza), 0: lecho y playa (tierra)

# las puntas: muestras cada paso a lo largo de x, en y0 y en y1
var ex0 := 0.0
var en_n := PackedFloat32Array()  # el agua de las teselas al norte
var en_s := PackedFloat32Array()
var et_n := PackedFloat32Array()  # su suelo
var et_s := PackedFloat32Array()
var Lp := 0.0  # la poza
var Ls := 0.0  # aguas abajo del rápido

var SA: Suelo  # la capa «agua» de las teselas
var ST: Suelo  # su terreno, con colores (queda para tierra() en el borde)
var ruido := FastNoiseLite.new()
var stats := {}


func _ready() -> void:
	apagado = "rio" in Args.sin_()
	if apagado:
		ficha = {}
	super()


func caja() -> Rect2:
	return caja_


func recortes() -> Array:
	apagado = apagado or "rio" in Args.sin_()
	if apagado or ficha.is_empty():
		return []
	if recs.is_empty():
		_preparar()
	return recs


# mundo.gd solido(): mientras no está armado, el recorte no tiene suelo
func pendiente(p: Vector2) -> bool:
	if listo or apagado:
		return false
	if not caja_.has_point(p):
		return false
	for c in cortes:
		if Geometry2D.is_point_in_polygon(p, c):
			return true
	return false


# ---------------------------------------------------------------- el recorte, de los datos

func _preparar() -> void:
	var r: Dictionary = P["recorte"]
	y0 = r["y"][0]
	y1 = r["y"][1]
	M = r["orilla"]
	paso = r["paso"]
	fund = P["nivel"]["fundido"]
	var a := FileAccess.open("res://datos/plano.json", FileAccess.READ)
	if a == null:
		push_error("tramo_rio_claro.gd: falta datos/plano.json (make modelo3d)")
		ficha = {}
		return
	var pl: Dictionary = JSON.parse_string(a.get_as_text())
	var adentro := Vector2(r["dentro"][0], r["dentro"][1])
	var anillo := PackedVector2Array()
	for q in pl["agua"]:
		var pol := _pares(q)
		if Geometry2D.is_point_in_polygon(adentro, pol):
			anillo = pol
			break
	if anillo.is_empty():
		push_error("tramo_rio_claro.gd: ningún anillo de agua contiene %s" % adentro)
		ficha = {}
		return
	if Geometry2D.is_polygon_clockwise(anillo):
		anillo.reverse()
	# el eje: la línea de «rios» que pasa más cerca del punto de adentro
	var dmin := INF
	for rr in pl["rios"]:
		var pts := _pares(rr[1])
		for i in pts.size() - 1:
			var d := adentro.distance_to(Geometry2D.get_closest_point_to_segment(adentro, pts[i], pts[i + 1]))
			if d < dmin:
				dmin = d
				eje = pts
	var banda := PackedVector2Array([Vector2(-1e5, y0), Vector2(1e5, y0), Vector2(1e5, y1), Vector2(-1e5, y1)])
	var ancha := PackedVector2Array([Vector2(-1e5, y0 - M - RADIO), Vector2(1e5, y0 - M - RADIO),
		Vector2(1e5, y1 + M + RADIO), Vector2(-1e5, y1 + M + RADIO)])
	for q in Geometry2D.intersect_polygons(anillo, ancha):
		if not Geometry2D.is_polygon_clockwise(q):
			aguas.append(q)
	for q in pl["islas"]:
		var pol := _pares(q)
		if Geometry2D.is_point_in_polygon(pol[0], anillo) and _caja(pol).intersects(_caja(ancha).grow(0)):
			var rc := _caja(pol)
			if rc.end.y > y0 - M - RADIO and rc.position.y < y1 + M + RADIO:
				islas.append(pol)
	# los tramos de orilla, con su lado
	for w in [anillo] + islas:
		var es_isla: bool = w != anillo
		for i in w.size():
			var p0: Vector2 = w[i]
			var p1: Vector2 = w[(i + 1) % w.size()]
			if max(p0.y, p1.y) < y0 - M - RADIO or min(p0.y, p1.y) > y1 + M + RADIO:
				continue
			var lado := 2 if es_isla else (0 if (p0.x + p1.x) / 2 < _eje_x((p0.y + p1.y) / 2) else 1)
			var k := segs.size()
			segs.append([p0, p1, lado])
			var c0 := Vector2i(floori((min(p0.x, p1.x) - RADIO) / CUBO), floori((min(p0.y, p1.y) - RADIO) / CUBO))
			var c1 := Vector2i(floori((max(p0.x, p1.x) + RADIO) / CUBO), floori((max(p0.y, p1.y) + RADIO) / CUBO))
			for cx in range(c0.x, c1.x + 1):
				for cy in range(c0.y, c1.y + 1):
					var kk := Vector2i(cx, cy)
					if not cubos.has(kk):
						cubos[kk] = PackedInt32Array()
					cubos[kk].append(k)
	# el recorte: el anillo corrido M hacia afuera, entre y0 e y1, en trozos
	var ancho := Geometry2D.offset_polygon(anillo, M, Geometry2D.JOIN_ROUND)
	var capas: Array = r.get("capas", [])
	var yy := y0
	while yy < y1 - 0.01:
		var ya := minf(yy + TROZO, y1)
		var rect := PackedVector2Array([Vector2(-1e5, yy), Vector2(1e5, yy), Vector2(1e5, ya), Vector2(-1e5, ya)])
		for o in ancho:
			if Geometry2D.is_polygon_clockwise(o):
				continue
			for q in Geometry2D.intersect_polygons(o, rect):
				if Geometry2D.is_polygon_clockwise(q) or absf(Malla.area(q)) < 1.0:
					continue
				cortes.append(q)
				recs.append({"poligono": q, "capas": capas})
				caja_ = _caja(q) if caja_.size == Vector2.ZERO else caja_.merge(_caja(q))
		yy = ya
	stats["anillo"] = anillo.size()
	stats["islas"] = islas.size()
	stats["trozos"] = cortes.size()


static func _pares(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size() - 1, 2):
		out.append(Vector2(a[i], a[i + 1]))
	return out


static func _caja(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	return r


func _eje_x(y: float) -> float:
	var mejor := INF
	var x := -1600.0
	for i in eje.size() - 1:
		var a: Vector2 = eje[i]
		var b: Vector2 = eje[i + 1]
		if (a.y - y) * (b.y - y) <= 0 and a.y != b.y:
			var xx := a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y)
			if absf(xx + 1600) < mejor:  # si cruza dos veces, la más cercana al tramo
				mejor = absf(xx + 1600)
				x = xx
	return x


# ---------------------------------------------------------------- la forma

func _process(dt: float) -> void:
	if apagado:
		set_process(false)
		return
	super(dt)


# las piezas de la ficha, en su orden (cada una es una función: hitos_spec.py)
func armar(teselas: Array) -> void:
	var t0 := Time.get_ticks_msec()
	if cortes.is_empty():
		return
	var cj := caja_.grow(RADIO)
	ST = Suelo.new(teselas[0], cj, true)
	SA = Suelo.new(teselas[0], cj, false, "agua")
	for i in range(1, teselas.size()):
		ST.sumar(teselas[i])
		SA.sumar(teselas[i])
	S = ST
	var rng := RandomNumberGenerator.new()
	rng.seed = 1202
	set_meta("rng", rng)
	var ms := {}
	for n in ["recorte", "nivel", "lecho", "orillas", "vegetacion"]:
		var t := Time.get_ticks_msec()
		call(n)
		ms[n] = Time.get_ticks_msec() - t
	print("tramo_rio_claro.gd: %s; grilla %d×%d; ms %s, en total %d (%d teselas)" % [
		stats, nx, ny, ms, Time.get_ticks_msec() - t0, teselas.size()])


# el recorte (recortes(), _preparar()) ya está; aquí, la grilla del suelo en él
func recorte() -> void:
	ruido.seed = 1201
	ruido.frequency = 1.0 / float(P["lecho"]["ondas"])
	ruido.fractal_octaves = 3
	gx = floorf(caja_.position.x / paso) * paso
	gy = floorf(caja_.position.y / paso) * paso
	nx = int(ceil((caja_.end.x - gx) / paso)) + 1
	ny = int(ceil((caja_.end.y - gy) / paso)) + 1


func nivel() -> void:
	_puntas()


# el fondo y las orillas (la forma de la grilla), y sus mallas: el suelo con colisión y la lámina del agua
func lecho() -> void:
	_grilla()
	var suelo := Malla.new()
	var lam := Malla.new()
	var fal := Malla.new()
	fal.solido = false
	_mallas(suelo, lam, fal)
	# «terreno», como el de las teselas: los modelos de la ribera lo suman a su suelo (S.sumar(este modelo)) y apoyan
	# en él sus capas (malla.gd capa())
	suelo.construir(self, "terreno")
	fal.construir(self, "tramo-rio-claro-faldon")
	# la lámina: con malla(), que lleva las UV (la hondura y las puntas); construir() no las lleva
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/rio.gdshader")
	sm.set_shader_parameter("color", K["agua"])
	sm.set_shader_parameter("hondo", K["agua_honda"])
	sm.set_shader_parameter("teselas", K["agua_teselas"])
	var mi := MeshInstance3D.new()
	mi.name = "tramo-rio-claro-agua"
	mi.mesh = lam.malla(sm)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.add_to_group("agua")


# el agua y el suelo de las teselas justo afuera de las dos puntas, y los niveles de la poza y de aguas abajo
func _puntas() -> void:
	ex0 = floorf(caja_.position.x / paso) * paso
	var n := int(ceil(caja_.size.x / paso)) + 2
	en_n.resize(n); en_s.resize(n); et_n.resize(n); et_s.resize(n)
	for i in n:
		var x := ex0 + i * paso
		en_n[i] = _agua_tesela(x, y1 + 0.6)
		en_s[i] = _agua_tesela(x, y0 - 0.6)
		et_n[i] = ST.E(x, y1 + 0.3)
		et_s[i] = ST.E(x, y0 - 0.3)
	_llenar(en_n)
	_llenar(en_s)
	var nv: Dictionary = P["nivel"]
	Ls = _agua_tesela(nv["sur"][0], nv["sur"][1])
	if is_nan(Ls):
		Ls = ST.E(nv["sur"][0], nv["sur"][1]) + 0.17
	Lp = Ls + nv["desnivel"]
	stats["poza"] = snappedf(Lp, 0.01)
	stats["abajo"] = snappedf(Ls, 0.01)


# la superficie del agua de las teselas (su malla más lo que la sube el material), NAN donde no hay
func _agua_tesela(x: float, y: float) -> float:
	var h := SA.en(x, y)
	return h + Mat.ALZAR_AGUA if not is_nan(h) else NAN


# los NAN, con el valor válido más cercano
static func _llenar(a: PackedFloat32Array) -> void:
	var ult := NAN
	var pend := []
	for i in a.size():
		if is_nan(a[i]):
			pend.append(i)
		else:
			ult = a[i]
			for k in pend:
				a[k] = ult if a[k] != a[k] else a[k]
			pend.clear()
	for k in pend:
		a[k] = ult
	# los primeros sin valor a la izquierda ya tomaron el primero válido; si no hubo ninguno quedan NAN


func _punta(a: PackedFloat32Array, x: float) -> float:
	var f := clampf((x - ex0) / paso, 0, a.size() - 1.001)
	var i := int(f)
	return lerpf(a[i], a[i + 1], f - i)


# cuánto pesa este modelo frente a las teselas: 0 en las dos líneas de las puntas, 1 a «fundido» m de ellas
func _peso(y: float) -> Vector2:
	return Vector2(smoothstep(0.0, 1.0, (y - y0) / fund), smoothstep(0.0, 1.0, (y1 - y) / fund))


# cuánto toma el agua el color de la de las teselas: 1 en las líneas de las puntas, 0 a «color» m de ellas
func _color_fin(y: float) -> float:
	var c: float = P["nivel"]["color"]
	return 1.0 - smoothstep(0.0, 1.0, minf(y - y0, y1 - y) / c)


func _nivel(x: float, y: float) -> float:
	var r: Array = P["nivel"]["rapido"]
	var l := lerpf(Ls, Lp, smoothstep(r[1], r[0], y))
	var w := _peso(y)
	l = lerpf(_punta(en_s, x), l, w.x)
	return lerpf(_punta(en_n, x), l, w.y)


func _tramos(t: Array, y: float) -> float:
	if y <= t[0][0]:
		return t[0][1]
	for i in t.size() - 1:
		if y <= t[i + 1][0]:
			return lerpf(t[i][1], t[i + 1][1], (y - t[i][0]) / (t[i + 1][0] - t[i][0]))
	return t[-1][1]


# los números del tipo de orilla de un lado en y (fundidos en 20 m entre un tramo y el siguiente):
# [bajo, ancho, alto, color]
func _tipo(lado: int, y: float) -> Array:
	var o: Dictionary = P["orillas"]
	if lado == 2:
		var t: Dictionary = o["tipos"]["isla"]
		return [t["bajo"], t["ancho"], t["alto"], K[t["color"]]]
	var lista: Array = o["O" if lado == 0 else "E"]
	var out := [0.0, 0.0, 0.0, Color.BLACK]
	var wsum := 0.0
	for dy in [-10.0, 0.0, 10.0]:
		var nombre: String = lista[0][1]
		for e in lista:
			if y + dy >= e[0]:
				nombre = e[1]
		var t: Dictionary = o["tipos"][nombre]
		var w := 1.0 if dy == 0.0 else 0.5
		out[0] += t["bajo"] * w
		out[1] += t["ancho"] * w
		out[2] += t["alto"] * w
		out[3] += K[t["color"]] * w
		wsum += w
	return [out[0] / wsum, minf(out[1] / wsum, M - 4.0), out[2] / wsum, out[3] / wsum]


func tipo_en(lado: int, y: float) -> String:
	if lado == 2:
		return "isla"
	var nombre := ""
	for e in P["orillas"]["O" if lado == 0 else "E"]:
		if y >= e[0]:
			nombre = e[1]
	return nombre


# la orilla más cercana: [d (+ en el agua, − afuera), el punto de la orilla, lado]
func orilla(p: Vector2) -> Array:
	var c := Vector2i(floori(p.x / CUBO), floori(p.y / CUBO))
	var best := INF
	var q := p
	var lado := 0
	for k in cubos.get(c, PackedInt32Array()):
		var s: Array = segs[k]
		var cp := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		var d := p.distance_squared_to(cp)
		if d < best:
			best = d
			q = cp
			lado = s[2]
	var mojado := mojada(p)
	if best == INF:
		return [RADIO if mojado else -RADIO, p, 0 if p.x < _eje_x(p.y) else 1]
	var d := sqrt(best)
	return [d if mojado else -d, q, lado]


# en el agua de OSM (sin sus islas)
func mojada(p: Vector2) -> bool:
	for i in islas:
		if Geometry2D.is_point_in_polygon(p, i):
			return false
	for w in aguas:
		if Geometry2D.is_point_in_polygon(p, w):
			return true
	return false


func en_isla(p: Vector2) -> bool:
	for i in islas:
		if Geometry2D.is_point_in_polygon(p, i):
			return true
	return false


func _en_corte(p: Vector2) -> bool:
	for c in cortes:
		if Geometry2D.is_point_in_polygon(p, c):
			return true
	return false


# el suelo y el agua de un vértice: [suelo, nivel, color, alta]
func _vertice(x: float, y: float) -> Array:
	var p := Vector2(x, y)
	var lv := _nivel(x, y)
	var o := orilla(p)
	var d: float = o[0]
	var q: Vector2 = o[1]
	var lado: int = o[2]
	var t := _tipo(lado, q.y)
	var h: float
	var col: Color
	var alta := 0
	var n1 := ruido.get_noise_2d(x, y)
	if d > 0:
		var s := clampf(d / t[0], 0, 1)
		s = 1.0 - (1.0 - s) * (1.0 - s)
		var hd: float = _tramos(P["lecho"]["hondo"], y) * (1.0 + P["lecho"]["ruido"] * n1)
		var D: float = hd * s
		var bancos := _tramos(P["lecho"]["bancos"], y)
		var cresta := 0.0
		if bancos > 0.0:
			var n2 := ruido.get_noise_2d(x * 1.6 + 700.0, y * 1.6)
			var b := clampf(n2 * 2.2 - 0.15, 0, 1)
			D = lerpf(D, -bancos, b * minf(1.0, d / 4.0))
			cresta = b
		h = lv - D
		var k := clampf((D - 0.15) / 1.6, 0, 1)
		var seco: Color = t[3]
		col = (seco * 0.8).lerp(K["lecho"], clampf(D / 0.5, 0, 1)).lerp(K["limo"], k)
		if cresta > 0.3 and D < 0.2:
			col = K["ripio"].lerp(K["ripio_mojado"], clampf((D + 0.1) * 4.0, 0, 1))
	else:
		var e := -d
		if lado == 2 or en_isla(p):
			var a: float = t[2] * smoothstep(0.0, 1.0, e / t[1]) * (1.0 + 0.3 * n1)
			h = lv + a
			col = K["ripio"].lerp(K["pasto"], clampf((e - 3.0) / 6.0 + n1, 0, 1))
			alta = 1 if e > 4.0 else 0
		else:
			var cresta: float = lv + t[2]
			var seco: Color = t[3]
			if e <= t[1]:
				h = lv + t[2] * e / t[1]
				col = (seco * 0.85).lerp(seco, clampf(e / 1.5, 0, 1))
			else:
				var n := (p - q).normalized() if (p - q).length() > 0.01 else Vector2.ZERO
				# el suelo de las teselas afuera del recorte. Donde el agua de OSM hace un entrante (los muelles), M + 0,5 m
				# desde el borde más cercano puede caer todavía en el recorte, donde las teselas ya no tienen suelo (y
				# ST.E() da 0: un pico de varios metros): se sigue hacia afuera, y si no hay, la cresta
				var b := q + n * (M + 0.5)
				var he := ST.en(b.x, b.y)
				var sal := 2.0
				while is_nan(he) and sal <= 30.0:
					b = q + n * (M + 0.5 + sal)
					he = ST.en(b.x, b.y)
					sal += 2.0
				if is_nan(he):
					he = cresta
				var k := smoothstep(0.0, 1.0, (e - t[1]) / (M - t[1]))
				h = lerpf(cresta, he, k)
				col = seco.lerp(ST.color(b.x, b.y), clampf(k * 1.4, 0, 1))
				alta = 1 if k > 0.35 else 0
	# las puntas: hacia el suelo de las teselas
	var w := _peso(y)
	if w.x < 1.0:
		h = lerpf(_punta(et_s, x), h, w.x)
	if w.y < 1.0:
		h = lerpf(_punta(et_n, x), h, w.y)
	return [h, lv, col, alta]


func _grilla() -> void:
	var n := nx * ny
	H.resize(n); L.resize(n); dentro.resize(n); C.resize(n); arriba.resize(n)
	var cuenta := 0
	for j in ny:
		var y := gy + j * paso
		# los trozos de esta fila
		var fila := []
		for c in cortes:
			var r := _caja(c)
			if y >= r.position.y - 0.01 and y <= r.end.y + 0.01:
				fila.append(c)
		for i in nx:
			var x := gx + i * paso
			var k := j * nx + i
			var p := Vector2(x + 0.0007, y + 0.0013)  # un poco corrido: el borde entre dos trozos no queda en ninguno
			var adentro := false
			for c in fila:
				if Geometry2D.is_point_in_polygon(p, c):
					adentro = true
					break
			dentro[k] = 1 if adentro else 0
			if not adentro:
				H[k] = NAN
				L[k] = NAN
				continue
			var v := _vertice(x, y)
			H[k] = v[0]
			L[k] = v[1]
			C[k] = v[2]
			arriba[k] = v[3]
			cuenta += 1
	stats["vertices"] = cuenta


# lo de un punto del borde del recorte: [suelo, nivel, color]
func _borde(p: Vector2) -> Array:
	return [ST.E(p.x, p.y), _nivel(p.x, p.y), ST.color(p.x, p.y)]


func _mallas(suelo: Malla, lam: Malla, fal: Malla) -> void:
	var cs := suelo._capa("tierra")
	var cm := suelo._capa("maleza")
	var cw := lam._capa("")
	var faldon := fal._capa("tierra")
	var tri_suelo := 0
	var tri_agua := 0
	for j in ny - 1:
		for i in nx - 1:
			var ks := [j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i]
			var todos := true
			var alguno := false
			for k in ks:
				if dentro[k] == 1:
					alguno = true
				else:
					todos = false
			var x0 := gx + i * paso
			var yy0 := gy + j * paso
			var celda := PackedVector2Array([Vector2(x0, yy0), Vector2(x0 + paso, yy0), Vector2(x0 + paso, yy0 + paso), Vector2(x0, yy0 + paso)])
			var polis := []  # cada uno: [puntos, datos por punto ([suelo, nivel, color, alta]), en el borde por punto]
			if todos:
				var dd := []
				for k in ks:
					dd.append([H[k], L[k], C[k], arriba[k]])
				polis.append([celda, dd, [false, false, false, false]])
			else:
				var r := Rect2(x0, yy0, paso, paso)
				var cerca := false
				for c in cortes:
					if _caja(c).grow(0.01).intersects(r):
						cerca = true
						break
				if not cerca and not alguno:
					continue
				for c in cortes:
					if not _caja(c).intersects(r.grow(0.01)):
						continue
					for q in Geometry2D.intersect_polygons(celda, c):
						if Geometry2D.is_polygon_clockwise(q):
							continue
						var dd := []
						var bb := []
						for v in q:
							var fi := (v.x - gx) / paso
							var fj := (v.y - gy) / paso
							var ri := roundi(fi)
							var rj := roundi(fj)
							var kk := rj * nx + ri
							if absf(fi - ri) < 1e-3 and absf(fj - rj) < 1e-3 and ri >= 0 and rj >= 0 and ri < nx and rj < ny and dentro[kk] == 1 and not _en_borde(v):
								dd.append([H[kk], L[kk], C[kk], arriba[kk]])
								bb.append(false)
							else:
								var b := _borde(v)
								dd.append([b[0], b[1], b[2], 1])
								bb.append(true)
						polis.append([q, dd, bb])
			for pq in polis:
				var q: PackedVector2Array = pq[0]
				var dd: Array = pq[1]
				var bb: Array = pq[2]
				var tri := Geometry2D.triangulate_polygon(q)
				var mojada := false
				for e in dd:
					if e[0] < e[1] - 0.01:
						mojada = true
				for t in range(0, tri.size(), 3):
					var ia := tri[t]; var ib := tri[t + 1]; var ic := tri[t + 2]
					var a := Malla.P(q[ia].x, q[ia].y, dd[ia][0])
					var b := Malla.P(q[ib].x, q[ib].y, dd[ib][0])
					var c := Malla.P(q[ic].x, q[ic].y, dd[ic][0])
					var alta: bool = dd[ia][3] + dd[ib][3] + dd[ic][3] >= 2
					_tri(cm if alta else cs, a, b, c, dd[ia][2], dd[ib][2], dd[ic][2], suelo)
					tri_suelo += 1
					if mojada:
						var fin := _color_fin(q[ia].y)
						var fb := _color_fin(q[ib].y)
						var fc := _color_fin(q[ic].y)
						var wa := Malla.P(q[ia].x, q[ia].y, dd[ia][1])
						var wb := Malla.P(q[ib].x, q[ib].y, dd[ib][1])
						var wc := Malla.P(q[ic].x, q[ic].y, dd[ic][1])
						_tri(cw, wa, wb, wc, Color.WHITE, Color.WHITE, Color.WHITE, null,
							Vector2(maxf(dd[ia][1] - dd[ia][0], 0), fin), Vector2(maxf(dd[ib][1] - dd[ib][0], 0), fb),
							Vector2(maxf(dd[ic][1] - dd[ic][0], 0), fc))
						tri_agua += 1
				# el faldón bajo cada lado que va por el borde del recorte
				for s in q.size():
					var s2 := (s + 1) % q.size()
					if bb[s] and bb[s2]:
						var a := Malla.P(q[s].x, q[s].y, dd[s][0])
						var b := Malla.P(q[s2].x, q[s2].y, dd[s2][0])
						var a2 := a - Vector3(0, FALDON, 0)
						var b2 := b - Vector3(0, FALDON, 0)
						var col: Color = dd[s][2]
						_tri(faldon, a, b, b2, col, col, col, null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, true)
						_tri(faldon, a, b2, a2, col, col, col, null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, true)
	suelo.tris = tri_suelo
	lam.tris = tri_agua
	stats["suelo"] = tri_suelo
	stats["agua"] = tri_agua


# si un punto cae sobre el borde de algún trozo del recorte (ahí manda el suelo de la tesela)
func _en_borde(v: Vector2) -> bool:
	for c in cortes:
		if not _caja(c).grow(0.02).has_point(v):
			continue
		for i in c.size():
			var cp := Geometry2D.get_closest_point_to_segment(v, c[i], c[(i + 1) % c.size()])
			if cp.distance_squared_to(v) < 1e-4:
				# un borde interno entre dos trozos (y = y0 + n TROZO) no cuenta
				var a: Vector2 = c[i]
				var b: Vector2 = c[(i + 1) % c.size()]
				if absf(a.y - b.y) < 1e-3 and absf(a.y - y0) > 0.01 and absf(a.y - y1) > 0.01:
					continue
				return true
	return false


# un triángulo con normal hacia arriba (o vertical, en un faldón), en una capa, con colisión si col no es null
func _tri(capa: Array, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, col: Variant,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, vertical := false) -> void:
	var g := (c - a).cross(b - a)
	if not vertical and g.y < 0:
		var t := b; b = c; c = t
		var tc := cb; cb = cc; cc = tc
		var tu := ub; ub = uc; uc = tu
		g = -g
	if g.length_squared() < 1e-10:
		return
	var nn := g.normalized()
	if vertical:
		# los faldones miran hacia afuera del recorte; de dos caras para no depender del orden
		capa[0].append_array([a, c, b])
		capa[1].append_array([-nn, -nn, -nn])
		capa[2].append_array([ca, cc, cb])
		capa[3].append_array([ua, uc, ub])
	capa[0].append_array([a, b, c])
	capa[1].append_array([nn, nn, nn])
	capa[2].append_array([ca, cb, cc])
	capa[3].append_array([ua, ub, uc])
	if col is Malla:
		(col as Malla).colision.append_array([a, b, c])


# ---------------------------------------------------------------- lo de las orillas: árboles, piedras, matas

# los árboles de las orillas naturales y de las islas, las piedras del enrocado y del ripio
func orillas() -> void:
	var rng: RandomNumberGenerator = get_meta("rng")
	var arb: RefCounted = Arboles.comun()
	var lotes := {}
	var piedras := []
	var tipos: Dictionary = P["orillas"]["tipos"]
	var arboles := 0
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var l := a.distance_to(b)
		if l < 0.5:
			continue
		var dir := (b - a) / l
		var afuera := Vector2(dir.y, -dir.x)  # el anillo es antihorario: el agua a la izquierda
		if s[2] == 2:
			afuera = -afuera if Geometry2D.is_polygon_clockwise(_isla_de(a)) else afuera
			afuera = -afuera  # en una isla, «afuera» del agua es hacia adentro de la isla
		var u := rng.randf() * 4.0
		while u < l:
			var p := a + dir * u
			var nombre := tipo_en(s[2], p.y)
			var t: Dictionary = tipos.get(nombre, {})
			var paso_arbol: float = t.get("arboles", 0.0)
			if not _en_corte(p) or p.y < y0 + 8 or p.y > y1 - 8:
				u += 4.0
				continue
			if nombre == "enrocado":
				for k in 3:
					var e := rng.randf_range(-1.2, 1.6)
					var pp := p + afuera * e + dir * rng.randf_range(-1, 1)
					var h := tierra(pp.x, pp.y)
					if not is_nan(h):
						var r := rng.randf_range(0.35, 0.8)
						piedras.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * r / 0.16), Malla.P(pp.x, pp.y, h - r * 0.25)))
			elif nombre in ["ripio", "playa", "isla"] and rng.randf() < 0.5:
				var pp := p + afuera * rng.randf_range(-1.5, 2.0)
				var h := tierra(pp.x, pp.y)
				if not is_nan(h):
					var r := rng.randf_range(0.12, 0.3)
					piedras.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * r / 0.16), Malla.P(pp.x, pp.y, h - r * 0.2)))
			if paso_arbol > 0 and rng.randf() < 1.6 / paso_arbol * 4.0 / 1.6:
				var e := rng.randf_range(1.5, 6.0)
				var pp := p + afuera * e
				var h := tierra(pp.x, pp.y)
				if not is_nan(h) and _en_corte(pp) and h > _nivel(pp.x, pp.y) + 0.1:
					var esp := "frondoso" if rng.randf() < 0.7 else ("alamo" if s[2] != 2 else "arbusto")
					var v := rng.randi()
					# inclinado hacia el agua, como los de las fotos
					var inc := Basis(Vector3(-afuera.y, 0, -afuera.x).normalized(), rng.randf_range(0.04, 0.16)) if esp == "frondoso" else Basis()
					var xf := Transform3D(inc * Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.25)), Malla.P(pp.x, pp.y, h - 0.1))
					_lote(lotes, arb.malla(esp, v), xf, true)
					_lote(lotes, arb.sombra(esp, v), xf, "solo")
					arboles += 1
			u += 4.0
	_cerrar_lotes(lotes)
	if not piedras.is_empty():
		var roca := Malla.new()
		Piezas.roca(roca, rng, Vector3.ZERO, 0.16, K["piedra"])
		var mp := StandardMaterial3D.new()
		mp.vertex_color_use_as_albedo = true
		mp.roughness = 0.92
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = roca.malla(mp)
		mm.instance_count = piedras.size()
		for i in piedras.size():
			mm.set_instance_transform(i, piedras[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "tramo-rio-claro-piedras"
		mmi.multimesh = mm
		mmi.visibility_range_end = 220.0
		add_child(mmi)
	stats["arboles"] = arboles
	stats["piedras"] = piedras.size()


# las matas de vegetación acuática junto a las orillas de los tipos de la ficha
func vegetacion() -> void:
	var rng: RandomNumberGenerator = get_meta("rng")
	var veg: Dictionary = P["vegetacion"]
	var matas := Malla.new()
	matas.solido = false
	var n := 0
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var l := a.distance_to(b)
		if l < 0.5 or s[2] == 2:
			continue
		var dir := (b - a) / l
		var adentro := Vector2(-dir.y, dir.x)  # hacia el agua
		var u := rng.randf() * 4.0
		while u < l:
			var p := a + dir * u
			u += 4.0
			if not tipo_en(s[2], p.y) in veg["tipos"] or rng.randf() >= float(veg["manchas"]) * 4.0 / 100.0:
				continue
			var pp := p + adentro * rng.randf_range(0.5, float(veg["lejos"]))
			if not _en_corte(pp) or pp.y < y0 + 8 or pp.y > y1 - 8:
				continue
			var w := agua(pp.x, pp.y)
			if not is_nan(w.x) and w.x - w.y > 0.05 and w.x - w.y < 1.2:
				_mata(matas, pp, w.x, rng)
				n += 1
	stats["matas"] = n
	if not matas.vacia():
		matas.construir(self, "tramo-rio-claro-matas", false)


func _isla_de(a: Vector2) -> PackedVector2Array:
	for i in islas:
		for q in i:
			if q == a:
				return i
	return islas[0]


# una mata de vegetación acuática: un manchón plano sobre el agua, de bordes irregulares, y unos tallos
func _mata(m: Malla, c: Vector2, lv: float, rng: RandomNumberGenerator) -> void:
	var r := rng.randf_range(1.2, 3.2)
	var pol := PackedVector2Array()
	var k := 9
	for i in k:
		var a := TAU * i / k
		pol.append(c + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.6, 1.15))
	var col: Color = K["totora"] * rng.randf_range(0.85, 1.1)
	var tri := Geometry2D.triangulate_polygon(pol)
	for t in range(0, tri.size(), 3):
		m.tri(Malla.P(pol[tri[t]].x, pol[tri[t]].y, lv + 0.03), Malla.P(pol[tri[t + 1]].x, pol[tri[t + 1]].y, lv + 0.03),
			Malla.P(pol[tri[t + 2]].x, pol[tri[t + 2]].y, lv + 0.03), col, Vector3.UP)
	for i in 10:
		var q := c + Vector2(rng.randf_range(-r, r), rng.randf_range(-r, r)) * 0.7
		var h := rng.randf_range(0.4, 1.1)
		var dx := Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
		var a := Malla.P(q.x - 0.04, q.y, lv)
		var b := Malla.P(q.x + 0.04, q.y, lv)
		var top := Malla.P(q.x + dx.x * h * 3, q.y + dx.y * h * 3, lv + h)
		m.tri(a, b, top, col * 1.15)
		m.tri(b, a, top, col * 1.15)


func _lote(lotes: Dictionary, mesh: Mesh, xf: Transform3D, sombra: Variant) -> void:
	var k := "%d/%s" % [mesh.get_instance_id(), sombra]
	if not k in lotes:
		lotes[k] = [mesh, sombra, []]
	lotes[k][2].append(xf)


func _cerrar_lotes(lotes: Dictionary) -> void:
	for k in lotes:
		var l: Array = lotes[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = l[0]
		mm.instance_count = l[2].size()
		for i in l[2].size():
			mm.set_instance_transform(i, l[2][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if l[1] is String:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mmi)


# ---------------------------------------------------------------- lo que da a los demás

# bilineal sobre los vértices del recorte (los de afuera no cuentan); NAN si no hay ninguno
func _bil(a: PackedFloat32Array, x: float, y: float) -> float:
	var fi := (x - gx) / paso
	var fj := (y - gy) / paso
	var i := floori(fi)
	var j := floori(fj)
	if i < 0 or j < 0 or i >= nx - 1 or j >= ny - 1:
		return NAN
	var u := fi - i
	var v := fj - j
	var s := 0.0
	var w := 0.0
	for e in [[0, 0, (1 - u) * (1 - v)], [1, 0, u * (1 - v)], [0, 1, (1 - u) * v], [1, 1, u * v]]:
		var k: int = (j + e[1]) * nx + i + e[0]
		if dentro[k] == 1 and e[2] > 0.0:
			s += a[k] * e[2]
			w += e[2]
	return s / w if w > 1e-6 else NAN


func tierra(x: float, y: float) -> float:
	if not listo or H.is_empty() or not caja_.has_point(Vector2(x, y)):
		return NAN
	return _bil(H, x, y)


func agua(x: float, y: float) -> Vector2:
	if H.is_empty() or not caja_.has_point(Vector2(x, y)):
		return Vector2(NAN, NAN)
	var h := _bil(H, x, y)
	var l := _bil(L, x, y)
	if is_nan(h) or is_nan(l) or l <= h:
		return Vector2(NAN, NAN)
	return Vector2(l, h)
