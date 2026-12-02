# El Parque Río Claro, de cerca. Lo medido y lo aproximado está en su ficha (config/hitos/parque-rio-claro.json), que
# lee también el hito de la página: la misma planta de OSM, los mismos senderos, prados, juegos, edificios, palmeras,
# muelles y botes. Lo que solo ve el 3D: los muelles flotan de verdad sobre el agua de modelos/tramo_rio_claro.gd (la
# cubierta a «alto» m sobre su nivel, en módulos de flotadores de «modulo» m, con bitas y escalas que bajan al agua),
# los botes se apoyan en ella, y los juegos y edificios tienen medidas de una cámara a 1,7 m.
#
# Espera al modelo del río (un hermano con `func tierra` y `func agua`) y suma su suelo («terreno») al de las teselas:
# las capas del parque que llegan a la orilla se apoyan en la orilla nueva. Recorta de las teselas el parque de la
# página (las capas «hitos», «usos» y «patios» dentro del contorno). El bosque de eucaliptos son los árboles de la
# página (arboleda.gd). `--sin rio` lo apaga con el río.
extends "res://modelos/entorno/hito.gd"

const Args := preload("res://args.gd")
const Mat := preload("res://materiales.gd")
const Arboles := preload("res://modelos/plaza/arboles.gd")

var rio: Node
var rng := RandomNumberGenerator.new()
var lotes := {}
var cap := Malla.new()  # las capas del suelo (sin sombra)


func recortes() -> Array:
	if "rio" in Args.sin_() or ficha.is_empty():
		return []
	return [{"poligono": _corte(), "capas": ["hitos", "usos", "patios"]}]


# el contorno del parque y, hacia el río (al poniente de x = -1500), 14 m más: la página corre el suelo del parque
# hacia el agua (offShore) más allá del contorno, y lo que queda de él flotaría sobre la orilla que bajó el río
func _corte() -> PackedVector2Array:
	var r := _anillo()
	var poniente := PackedVector2Array([Vector2(-1700, 0), Vector2(-1500, 0), Vector2(-1500, 2000), Vector2(-1700, 2000)])
	for o in Geometry2D.offset_polygon(r, 14.0):
		if Geometry2D.is_polygon_clockwise(o):
			continue
		for q in Geometry2D.intersect_polygons(o, poniente):
			if Geometry2D.is_polygon_clockwise(q):
				continue
			for u in Geometry2D.merge_polygons(r, q):
				if not Geometry2D.is_polygon_clockwise(u):
					r = u
	return r


func _anillo() -> PackedVector2Array:
	var p := Malla.pol(P["recinto"]["anillo"])
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	return p


func _process(dt: float) -> void:
	if "rio" in Args.sin_():
		set_process(false)
		return
	if listo:
		set_process(false)
		return
	if rio == null:
		for c in get_parent().get_children():
			if c != self and c.has_method("tierra") and c.has_method("agua"):
				rio = c
	if rio != null and not rio.get("listo"):
		return
	super(dt)


func antes() -> void:
	rng.seed = 4131
	if rio != null:
		S.sumar(rio)
	cap.solido = false


func despues() -> void:
	cap.construir(self, "parque-rio-claro-suelo", false)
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
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if l[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mmi)


func g(x: float, y: float) -> float:
	return S.E(x, y)


# el nivel del agua (el río de cerca; si no, el de las teselas sobre el relieve)
func nivel(x: float, y: float) -> float:
	var w: Vector2 = rio.agua(x, y) if rio != null else Vector2(NAN, NAN)
	return w.x if not is_nan(w.x) else S.E(x, y) + 0.17


# una capa plana sobre el suelo, en grilla (f es la grilla: el marco de la ficha, a = 90°)
func lay(pol: PackedVector2Array, off: float, col: Color, mat := "liso") -> void:
	var q := []
	for p in pol:
		q.append([p.x, p.y])
	cap.capa(Malla.grilla(), S, q, off, col, mat)


# una línea de ancho w como polígonos (offset_polyline), apoyados en el suelo
func cinta(linea: Array, w: float, off: float, col: Color, mat := "liso") -> void:
	var pols := Geometry2D.offset_polyline(Malla.pol(linea), w / 2.0, Geometry2D.JOIN_ROUND, Geometry2D.END_SQUARE)
	for pol in pols:
		if pols.size() == 1 or not Geometry2D.is_polygon_clockwise(pol):
			lay(pol, off, col, mat)


static func centro(q: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in q:
		c += p
	return c / q.size()


static func achicar(q: PackedVector2Array, k: float) -> PackedVector2Array:
	var c := centro(q)
	var o := PackedVector2Array()
	for p in q:
		o.append(c + (p - c) * k)
	return o


# un rectángulo en grilla: centro, medio largo a lo largo de ang, medio ancho
static func rr(c: Vector2, l: float, w: float, ang: float) -> PackedVector2Array:
	var d := Vector2(cos(ang), sin(ang))
	var n := Vector2(-d.y, d.x)
	return PackedVector2Array([c - d * l - n * w, c + d * l - n * w, c + d * l + n * w, c - d * l + n * w])


func caja(q: PackedVector2Array, h0: float, h1: float, col: Color, mat := "liso", tapa := true) -> void:
	m.prisma(Malla.grilla(), q, h0, h1, col, mat, tapa)


# ---------------------------------------------------------------- las piezas (en el orden de la ficha)

# el suelo del parque, que se detiene «orilla» m antes del agua (la orilla de tramo_rio_claro.gd sigue)
func recinto() -> void:
	var r: Dictionary = P["recinto"]
	var grd := _anillo()
	if rio != null:
		for q in rio.get("aguas"):
			for o in Geometry2D.offset_polygon(q, r["orilla"], Geometry2D.JOIN_ROUND):
				if Geometry2D.is_polygon_clockwise(o):
					continue
				var mejor := PackedVector2Array()
				for pz in Geometry2D.clip_polygons(grd, o):
					if not Geometry2D.is_polygon_clockwise(pz) and Malla.area(pz) > Malla.area(mejor):
						mejor = pz
				if mejor.size() >= 3:
					grd = mejor
	lay(grd, 0.13, K["suelo"], "maleza")
	set_meta("grd", grd)


func senderos() -> void:
	for l in P["senderos"]["lineas"]:
		cinta(l[2], l[0], 0.18, K[l[1]], "baldosa" if l[1] == "adoquin" else ("hormigon" if l[1] == "placas" else "tierra"))


func ciclovia() -> void:
	var c: Dictionary = P["ciclovia"]
	cinta(c["linea"], c["ancho"], 0.19, K["ciclovia"], "asfalto")
	cinta(c["linea"], 0.1, 0.2, K["linea"], "pintura")


func prados() -> void:
	var pr: Dictionary = P["prados"]
	for q in pr["poligonos"]:
		var pol := Malla.pol(q)
		if Geometry2D.is_polygon_clockwise(pol):
			pol.reverse()
		# franjas de corte a lo largo del lado más largo
		var dir := Vector2.RIGHT
		var lmax := 0.0
		for i in pol.size():
			var d := pol[(i + 1) % pol.size()] - pol[i]
			if d.length() > lmax:
				lmax = d.length()
				dir = d.normalized()
		var n := Vector2(-dir.y, dir.x)
		var k0 := INF
		var k1 := -INF
		for p in pol:
			k0 = minf(k0, p.dot(dir))
			k1 = maxf(k1, p.dot(dir))
		var w: float = pr["franjas"]
		var k := k0
		var i := 0
		while k < k1:
			var banda := PackedVector2Array([dir * k - n * 1e4, dir * (k + w) - n * 1e4, dir * (k + w) + n * 1e4, dir * k + n * 1e4])
			for pz in Geometry2D.intersect_polygons(pol, banda):
				if not Geometry2D.is_polygon_clockwise(pz):
					lay(pz, 0.15, K["pasto" if i % 2 == 0 else "pasto2"], "maleza")
			k += w
			i += 1


func canteros() -> void:
	var c: Dictionary = P["canteros"]
	for q in c["poligonos"]:
		_flores(Malla.pol(q))
	var r: Array = c["redondo"]
	_flores(Malla.ngon(r[0], r[1], r[2], int(r[3])))


func _flores(q: PackedVector2Array) -> void:
	if Geometry2D.is_polygon_clockwise(q):
		q.reverse()
	lay(q, 0.17, K["tierra_cantero"], "tierra")
	# matas de flores: arbustos bajos con el color de las flores
	var arb: RefCounted = Arboles.comun()
	var c := centro(q)
	var r := 0.0
	for p in q:
		r = maxf(r, p.distance_to(c))
	for i in int(r * r * 0.8):
		var p := c + Vector2(rng.randf_range(-r, r), rng.randf_range(-r, r))
		if Geometry2D.is_point_in_polygon(p, q):
			var esp := "agapanto"
			var v := rng.randi()
			_lote(arb.malla(esp, v), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.0)), Malla.P(p.x, p.y, g(p.x, p.y) + 0.15)), false)


func juegos() -> void:
	var j: Dictionary = P["juegos"]
	var i := 0
	for q in j["poligonos"]:
		var pol := Malla.pol(q)
		if Geometry2D.is_polygon_clockwise(pol):
			pol.reverse()
		lay(pol, 0.19, K["caucho2" if i else "caucho"], "liso")
		lay(achicar(pol, 0.55), 0.2, K["caucho" if i else "caucho2"], "liso")
		i += 1
	for e in j["equipos"]:
		var c := Vector2(e[1], e[2])
		var a: float = e[3]
		var h := g(c.x, c.y) + 0.2
		if e[0] == "torre":
			_torre(c, a, h, K[e[4]])
		else:
			_columpio(c, a, h)


# una torre de juegos: cuatro postes, una plataforma a 1,2 m con barandas, un techo de pirámide y un tobogán
func _torre(c: Vector2, a: float, h: float, col: Color) -> void:
	var d := Vector2(cos(a), sin(a))
	var n := Vector2(-d.y, d.x)
	for s in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var p: Vector2 = c + d * s.x * 1.0 + n * s.y * 1.0
		caja(rr(p, 0.06, 0.06, a), h, h + 2.6, K["madera"], "liso")
	caja(rr(c, 1.1, 1.1, a), h + 1.15, h + 1.25, K["madera2"], "liso")
	for s in [-1.0, 1.0]:
		caja(rr(c + n * s * 1.05, 1.1, 0.03, a), h + 1.25, h + 2.0, K["amarillo"], "liso")
	caja(rr(c - d * 1.05, 0.03, 1.1, a), h + 1.25, h + 2.0, K["amarillo"], "liso")
	m.piramide(Malla.grilla(), rr(c, 1.25, 1.25, a), h + 2.6, h + 3.6, c.x, c.y, col, "liso")
	# el tobogán, del borde de la plataforma al suelo, hacia d
	var p0 := c + d * 1.1
	var p1 := c + d * 3.6
	for s in [-1.0, 1.0]:
		m.cara([Malla.P(p0.x + n.x * s * 0.35, p0.y + n.y * s * 0.35, h + 1.25), Malla.P(p1.x + n.x * s * 0.35, p1.y + n.y * s * 0.35, h + 0.2),
			Malla.P(p1.x + n.x * s * 0.35, p1.y + n.y * s * 0.35, h + 0.5), Malla.P(p0.x + n.x * s * 0.35, p0.y + n.y * s * 0.35, h + 1.55)], K["amarillo"], "liso")
	m.cara([Malla.P(p0.x - n.x * 0.35, p0.y - n.y * 0.35, h + 1.25), Malla.P(p1.x - n.x * 0.35, p1.y - n.y * 0.35, h + 0.2),
		Malla.P(p1.x + n.x * 0.35, p1.y + n.y * 0.35, h + 0.2), Malla.P(p0.x + n.x * 0.35, p0.y + n.y * 0.35, h + 1.25)], K["amarillo"], "liso", Vector3.UP)


# columpios: un marco de dos patas en A y un travesaño rojo, con dos asientos colgando
func _columpio(c: Vector2, a: float, h: float) -> void:
	var d := Vector2(cos(a), sin(a))
	var n := Vector2(-d.y, d.x)
	var fg := Malla.grilla()
	for s in [-2.2, 2.2]:
		var p: Vector2 = c + d * s
		for t in [-0.8, 0.8]:
			var pie: Vector2 = p + n * t
			m.tubo(Malla.P(pie.x, pie.y, h), Malla.P(p.x, p.y, h + 2.4), 0.05, 0.05, 6, K["acero"], K["acero"])
	m.tubo(Malla.P(c.x - d.x * 2.3, c.y - d.y * 2.3, h + 2.4), Malla.P(c.x + d.x * 2.3, c.y + d.y * 2.3, h + 2.4), 0.06, 0.06, 6, K["rojo"], K["rojo"])
	for s in [-1.0, 1.0]:
		var p: Vector2 = c + d * s
		for t in [-0.22, 0.22]:
			var q: Vector2 = p + d * t
			m.tubo(Malla.P(q.x, q.y, h + 2.4), Malla.P(q.x, q.y, h + 0.55), 0.01, 0.01, 4, K["acero"], K["acero"])
		m.prisma(fg, rr(p, 0.25, 0.12, a), h + 0.5, h + 0.55, K["bita"], "liso")


func juegos_agua() -> void:
	for q in P["juegos_agua"]["poligonos"]:
		var pol := Malla.pol(q)
		if Geometry2D.is_polygon_clockwise(pol):
			pol.reverse()
		lay(pol, 0.19, K["losa_agua"], "hormigon")
		var c := centro(pol)
		lay(Malla.ngon(c.x, c.y, 2.6, 16), 0.2, K["mojado"], "liso")
		var h := g(c.x, c.y)
		for k in 6:
			var p := c + Vector2.from_angle(TAU * k / 6) * 1.7
			m.cilindro(Malla.grilla(), p.x, p.y, 0.12, h + 0.2, h + 0.35, K["acero"], "metal", 8)


func piletas() -> void:
	for q in P["piletas"]["poligonos"]:
		var pol := Malla.pol(q)
		if Geometry2D.is_polygon_clockwise(pol):
			pol.reverse()
		var h := INF
		for p in pol:
			h = minf(h, g(p.x, p.y))
		var hb := -INF
		for p in pol:
			hb = maxf(hb, g(p.x, p.y))
		# el borde de piedra: una caja de 0,4 m por lado, afuera del agua; el fondo oscuro, 0,35 m más abajo
		for k in pol.size():
			var a := pol[k]
			var b := pol[(k + 1) % pol.size()]
			var d := b - a
			var fuera := Vector2(d.y, -d.x).normalized() * 0.2
			m.prisma(Malla.grilla(), rr((a + b) / 2 + fuera, d.length() / 2 + 0.4, 0.2, d.angle()), h - 0.3, hb + 0.45, K["piedra"], "granito")
		m.plano(pol, hb + 0.05, K["fondo_pileta"])
		var agua := MeshInstance3D.new()
		var mw := Malla.new()
		mw.plano(pol, hb + 0.3, Color.WHITE)
		agua.mesh = mw.malla(Mat.plaza("agua", {}))
		add_child(agua)


func estacionamiento() -> void:
	var q := Malla.pol(P["estacionamiento"]["poligono"])
	if Geometry2D.is_polygon_clockwise(q):
		q.reverse()
	lay(q, 0.19, K["asfalto"], "asfalto")
	var c0 := Malla.pol(P["estacionamiento"]["poligono"])
	var t := 0.12
	while t < 0.95:
		var a := c0[0].lerp(c0[3], t)
		var b := c0[1].lerp(c0[2], t)
		var p := a * 0.7 + b * 0.3
		lay(rr(p, 2.5, 0.06, (b - a).angle()), 0.2, K["linea"], "pintura")
		t += 0.11


func banos() -> void:
	_pabellon(P["banos"])


func edificio() -> void:
	_pabellon(P["edificio"])


# un pabellón de un piso: muros, una franja blanca arriba, techo plano gris, puertas a lo largo y una ventana en cada
# punta (como la página)
func _pabellon(b: Dictionary) -> void:
	var fp := Malla.pol(b["planta"])
	if Geometry2D.is_polygon_clockwise(fp):
		fp.reverse()
	var lmax := 0.0
	var ang := 0.0
	for i in fp.size():
		var d := fp[(i + 1) % fp.size()] - fp[i]
		if d.length() > lmax:
			lmax = d.length()
			ang = d.angle()
	var c := centro(fp)
	var mc := Malla.Marco.new(c.x, c.y, ang + PI / 2, 0.0)  # u a lo largo del lado más largo
	var u1 := 0.0
	var v1 := 0.0
	for p in fp:
		var l := mc.L(p.x, p.y)
		u1 = maxf(u1, absf(l.x))
		v1 = maxf(v1, absf(l.y))
	var h0 := INF
	for p in fp:
		h0 = minf(h0, g(p.x, p.y))
	var f2 := Malla.Marco.new(c.x, c.y, ang + PI / 2, h0)
	var h: float = b["alto"]
	var col: Color = K[b["color"]]
	m.caja(f2, -u1, -v1, u1, v1, -0.5, h - 0.03, col, "hormigon")
	m.caja(f2, -u1 - 0.12, -v1 - 0.12, u1 + 0.12, v1 + 0.12, h - 0.5, h + 0.1, K["blanco"], "hormigon")
	for s in [1.0, -1.0]:
		for v in b["puertas"]:
			m.cara([f2.V(s * (u1 + 0.03), v - 0.5, 0.0), f2.V(s * (u1 + 0.03), v + 0.5, 0.0), f2.V(s * (u1 + 0.03), v + 0.5, 2.1), f2.V(s * (u1 + 0.03), v - 0.5, 2.1)],
				K["puerta"], "liso", f2.N(s, 0))
		m.cara([f2.V(-u1 * 0.6, s * (v1 + 0.03), 1.0), f2.V(u1 * 0.6, s * (v1 + 0.03), 1.0), f2.V(u1 * 0.6, s * (v1 + 0.03), 2.1), f2.V(-u1 * 0.6, s * (v1 + 0.03), 2.1)],
			K["vidrio"], "vidrio", f2.N(0, s))


func ping_pong() -> void:
	for q in P["ping_pong"]["plantas"]:
		var fp := Malla.pol(q)
		if Geometry2D.is_polygon_clockwise(fp):
			fp.reverse()
		var h := INF
		for p in fp:
			h = minf(h, g(p.x, p.y))
		for p in achicar(fp, 0.85):
			m.cilindro(Malla.grilla(), p.x, p.y, 0.08, h, h + 2.9, K["acero"], "metal", 8)
		m.prisma(Malla.grilla(), fp, h + 2.9, h + 3.1, K["blanco"], "metal")
		lay(fp, 0.19, K["losa_agua"], "hormigon")
		var c := centro(fp)
		var a := (fp[1] - fp[0]).angle()
		for o in [-2.3, 2.3]:
			var t: Vector2 = c + Vector2(cos(a), sin(a)) * o
			for s in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var pie: Vector2 = t + Vector2(cos(a), sin(a)) * s.x * 1.1 + Vector2(-sin(a), cos(a)) * s.y * 0.6
				m.cilindro(Malla.grilla(), pie.x, pie.y, 0.04, h, h + 0.74, K["acero"], "metal", 6)
			m.prisma(Malla.grilla(), rr(t, 1.37, 0.76, a), h + 0.74, h + 0.77, K["mesa"], "pintura")
			m.prisma(Malla.grilla(), rr(t, 0.02, 0.8, a), h + 0.77, h + 0.92, K["blanco"], "tela")


func palmeras() -> void:
	var arb: RefCounted = Arboles.comun()
	var i := 0
	for e in P["palmeras"]["lista"]:
		var v := i % Arboles.VARIANTES
		var mesh: ArrayMesh = arb.malla("palmera", v)
		var alto := mesh.get_aabb().end.y
		var k: float = maxf(4.0, e[2]) / maxf(alto, 0.1)
		var xf := Transform3D(Basis(Vector3.UP, i * 0.7).scaled(Vector3.ONE * k), Malla.P(e[0], e[1], g(e[0], e[1])))
		_lote(mesh, xf, false)
		_lote(arb.sombra("palmera", v), xf, true)
		i += 1


# los muelles flotantes: la cubierta de tablas «alto» m sobre el agua, en módulos de «modulo» m (dos tonos de madera,
# una junta entre ellos), sobre flotadores oscuros que asoman 0,25 m; un borde de madera; bitas en las puntas y una
# escala que baja al agua en cada una
func muelles() -> void:
	var mu: Dictionary = P["muelles"]
	var alto: float = mu["alto"]
	for nombre in ["principal", "norte"]:
		var q := Malla.pol(mu[nombre])
		if Geometry2D.is_polygon_clockwise(q):
			q.reverse()
		_cubierta(q, alto, mu["modulo"])
	var puntas := []
	for a in mu["dedos"]:
		var p := Malla.pol(a)
		for i in p.size() - 1:
			var l := p[i].distance_to(p[i + 1])
			var q := rr((p[i] + p[i + 1]) / 2, l / 2 + 0.5, 1.0, (p[i + 1] - p[i]).angle())
			_cubierta(q, alto, mu["modulo"])
		puntas.append([p[-1], (p[-1] - p[-2]).normalized()])
	for b in mu["bitas"]:
		_bita(Vector2(b[0], b[1]), alto)
	for e in puntas:
		_bita(e[0] - e[1] * 0.6 + Vector2(-e[1].y, e[1].x) * 0.7, alto)
		_escala(e[0] + e[1] * 0.5, e[1], alto)
	# la escala del mirador del principal
	var pr := Malla.pol(mu["principal"])
	var lejos := pr[0]
	for p in pr:
		if p.distance_to(pr[0]) > lejos.distance_to(pr[0]):
			lejos = p
	_escala(lejos, (lejos - centro(pr)).normalized(), alto)


func _cubierta(q: PackedVector2Array, alto: float, modulo: float) -> void:
	var fg := Malla.grilla()
	# el lado más largo
	var dir := Vector2.RIGHT
	var lmax := 0.0
	for i in q.size():
		var d := q[(i + 1) % q.size()] - q[i]
		if d.length() > lmax:
			lmax = d.length()
			dir = d.normalized()
	var n := Vector2(-dir.y, dir.x)
	var k0 := INF
	var k1 := -INF
	for p in q:
		k0 = minf(k0, p.dot(dir))
		k1 = maxf(k1, p.dot(dir))
	var k := k0
	var i := 0
	while k < k1 - 0.05:
		var banda := PackedVector2Array([dir * (k + 0.02) - n * 1e4, dir * (k + modulo - 0.02) - n * 1e4, dir * (k + modulo - 0.02) + n * 1e4, dir * (k + 0.02) + n * 1e4])
		for pz in Geometry2D.intersect_polygons(q, banda):
			if Geometry2D.is_polygon_clockwise(pz):
				continue
			var c := centro(pz)
			var lv := nivel(c.x, c.y)
			m.prisma(fg, pz, lv + alto - 0.08, lv + alto, K["madera" if i % 2 == 0 else "madera2"], "liso")
			# el flotador: un cajón oscuro algo más chico, del agua hacia abajo
			var fl := Geometry2D.offset_polygon(pz, -0.12)
			if not fl.is_empty():
				m.prisma(fg, fl[0], lv - 0.35, lv + alto - 0.08, K["flotador"], "liso")
		k += modulo
		i += 1
	# el borde de madera alrededor de la cubierta
	for j in q.size():
		var a := q[j]
		var b := q[(j + 1) % q.size()]
		if a.distance_to(b) < 0.05:
			continue
		var la := nivel(a.x, a.y)
		var lb := nivel(b.x, b.y)
		var nn := Vector2((b - a).y, -(b - a).x).normalized()
		m.cara([Malla.P(a.x, a.y, la + alto - 0.25), Malla.P(b.x, b.y, lb + alto - 0.25), Malla.P(b.x, b.y, lb + alto + 0.02), Malla.P(a.x, a.y, la + alto + 0.02)],
			K["borde"], "liso", Vector3(nn.x, 0, -nn.y))


func _bita(p: Vector2, alto: float) -> void:
	var lv := nivel(p.x, p.y)
	m.cilindro(Malla.grilla(), p.x, p.y, 0.14, lv + alto, lv + alto + 0.45, K["bita"], "metal", 10)
	m.cilindro(Malla.grilla(), p.x, p.y, 0.2, lv + alto + 0.45, lv + alto + 0.52, K["bita"], "metal", 10)


# una escala de acero que baja de la cubierta al agua, por afuera del borde
func _escala(p: Vector2, d: Vector2, alto: float) -> void:
	var lv := nivel(p.x, p.y)
	var n := Vector2(-d.y, d.x)
	var base := p + d * 0.15
	for s in [-0.25, 0.25]:
		var q: Vector2 = base + n * s
		m.tubo(Malla.P(q.x, q.y, lv - 1.2), Malla.P(q.x, q.y, lv + alto + 0.9), 0.025, 0.025, 6, K["acero"], K["acero"])
	var h := lv - 1.0
	while h < lv + alto:
		m.tubo(Malla.P(base.x - n.x * 0.25, base.y - n.y * 0.25, h), Malla.P(base.x + n.x * 0.25, base.y + n.y * 0.25, h), 0.018, 0.018, 5, K["acero"], K["acero"])
		h += 0.3


# los botes a remo: un casco abierto con su borda, el piso de tablas, dos bancos y los remos, sobre el agua
func botes() -> void:
	var b: Dictionary = P["botes"]
	var i := 0
	for e in b["lista"]:
		var c := Vector2(e[0], e[1])
		var w: Vector2 = rio.agua(c.x, c.y) if rio != null else Vector2(NAN, NAN)
		if is_nan(w.x):
			i += 1
			continue
		_bote(c, e[2], w.x, Color("#" + b["colores"][i % b["colores"].size()]))
		i += 1


func _bote(c: Vector2, a: float, lv: float, col: Color) -> void:
	var mc := Malla.Marco.new(c.x, c.y, a + PI / 2, lv - 0.2)  # u a lo largo del bote (como la página: x de su marco)
	# secciones de popa a proa: [u, medio ancho abajo, medio ancho arriba, alto]
	var sec := [[-2.2, 0.45, 0.75, 0.75], [-1.0, 0.5, 0.78, 0.72], [0.4, 0.42, 0.72, 0.72], [1.4, 0.2, 0.55, 0.78], [2.4, 0.0, 0.05, 0.9]]
	for k in sec.size() - 1:
		var s0: Array = sec[k]
		var s1: Array = sec[k + 1]
		for sg in [-1.0, 1.0]:
			m.cara([mc.V(s0[0], sg * s0[1], 0.0), mc.V(s1[0], sg * s1[1], 0.0), mc.V(s1[0], sg * s1[2], s1[3]), mc.V(s0[0], sg * s0[2], s0[3])], col, "pintura", mc.N(0, sg, -0.3))
			# por dentro, de madera
			m.cara([mc.V(s0[0], sg * (s0[1] - 0.04), 0.06), mc.V(s0[0], sg * (s0[2] - 0.05), s0[3]), mc.V(s1[0], sg * (s1[2] - 0.05), s1[3]), mc.V(s1[0], sg * (s1[1] - 0.04), 0.06)],
				K["madera"], "liso", mc.N(0, -sg, 0.2))
		m.cara([mc.V(s0[0], -s0[1], 0.0), mc.V(s0[0], s0[1], 0.0), mc.V(s1[0], s1[1], 0.0), mc.V(s1[0], -s1[1], 0.0)], col * 0.7, "pintura", Vector3.DOWN)
		m.cara([mc.V(s0[0], -s0[1] + 0.04, 0.08), mc.V(s1[0], -s1[1] + 0.04, 0.08), mc.V(s1[0], s1[1] - 0.04, 0.08), mc.V(s0[0], s0[1] - 0.04, 0.08)], K["madera2"], "liso", Vector3.UP)
	# el espejo de popa
	var s: Array = sec[0]
	m.cara([mc.V(s[0], -s[1], 0.0), mc.V(s[0], s[1], 0.0), mc.V(s[0], s[2], s[3]), mc.V(s[0], -s[2], s[3])], col, "pintura", mc.N(-1, 0))
	# la borda: una tabla blanca arriba de cada lado
	for k in sec.size() - 1:
		for sg in [-1.0, 1.0]:
			m.cara([mc.V(sec[k][0], sg * (sec[k][2] - 0.06), sec[k][3] + 0.02), mc.V(sec[k + 1][0], sg * (sec[k + 1][2] - 0.06), sec[k + 1][3] + 0.02),
				mc.V(sec[k + 1][0], sg * sec[k + 1][2], sec[k + 1][3] + 0.02), mc.V(sec[k][0], sg * sec[k][2], sec[k][3] + 0.02)], K["blanco"], "pintura", Vector3.UP)
	# los bancos y los remos
	for u in [-1.4, 0.3]:
		m.caja(mc, u - 0.12, -0.7, u + 0.12, 0.7, 0.42, 0.47, K["madera"], "liso")
	for sg in [-1.0, 1.0]:
		m.tubo(mc.V(0.0, sg * 0.75, 0.72), mc.V(-1.4, sg * 1.7, 0.05), 0.03, 0.03, 5, K["madera"], K["madera"])


# el bosque de eucaliptos: los árboles de la página, que llegan en las teselas (arboleda.gd); nada que agregar
func bosque() -> void:
	pass


func _lote(mesh: Mesh, xf: Transform3D, solo_sombra: bool) -> void:
	var k := "%d/%s" % [mesh.get_instance_id(), solo_sombra]
	if not k in lotes:
		lotes[k] = [mesh, solo_sombra, []]
	lotes[k][2].append(xf)
