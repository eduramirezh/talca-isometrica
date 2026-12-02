# Las Viejas Cochinas, de cerca, y el camino de tierra de la terraza poniente del Río Claro. Lo medido y lo aproximado
# está en su ficha (config/hitos/viejas-cochinas.json), que lee también el hito de la página: la sala de un piso con su
# techo de zinc en paños de dos tonos, las dos alas de teja del lado del patio, las cuatro chimeneas de las estufas de
# leña y el patio de ripio. No hay fotos con licencia libre: la planta es la de la imagen y lo demás, aproximado.
#
# El camino (OSM dice surface=unpaved) es una calle del mapa con veredas, faroles y autos estacionados: se recortan en
# su franja y va de tierra, con dos huellas, sobre la calzada de las teselas. La playa, el ripio y los árboles de esta
# orilla son del río (tramo_rio_claro.gd). `--sin rio` lo apaga con el río.
extends "res://modelos/entorno/hito.gd"

const Args := preload("res://args.gd")

var cap := Malla.new()  # el camino y el patio (sin sombra ni colisión: la tienen las teselas)
var rio: Node


func recortes() -> Array:
	if "rio" in Args.sin_() or ficha.is_empty():
		return []
	var g := marco()
	var rc: Array = P["recinto"]["caja"]
	var out := [{"poligono": g_rect(g, rc), "capas": ["hitos"]}]
	for q in Geometry2D.offset_polyline(_pares(P["camino"]["linea"]), P["camino"]["franja"] / 2.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		if not Geometry2D.is_polygon_clockwise(q):
			out.append({"poligono": q, "capas": ["veredas", "autos"]})
	return out


# [[x, y], …] -> PackedVector2Array (Malla.pol() lee [x0, y0, x1, y1, …])
static func _pares(a: Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for p in a:
		o.append(Vector2(p[0], p[1]))
	return o


static func g_rect(g: Malla.Marco, r: Array) -> PackedVector2Array:
	return PackedVector2Array([g.punto(r[0], r[1]), g.punto(r[2], r[1]), g.punto(r[2], r[3]), g.punto(r[0], r[3])])


# espera al río (un hermano con `func tierra` y `func agua`): el camino va por lo alto de la orilla, que él rehízo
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
	cap.solido = false
	if rio != null:
		S.sumar(rio)
	# la base: el suelo más bajo de la planta (la página la pone en su explanada)
	var h := INF
	for p in planta(marco()):
		h = minf(h, S.E(p.x, p.y))
	f = marco(h)
	pt.f = f


func despues() -> void:
	cap.construir(self, "viejas-cochinas-suelo", false)


# la sala: muros de h[0] a h[1] con ventanas a los dos lados y en las puntas, la puerta hacia el camino, y el techo de
# zinc a dos aguas en paños de «techo»[2] m de dos tonos (como la página)
func sala() -> void:
	var s: Dictionary = P["sala"]
	var c: Array = s["caja"]
	var h: Array = s["h"]
	var t: Array = s["techo"]
	m.caja(f, c[0], c[1], c[2], c[3], -0.6, h[1], K["muro"], "hormigon")
	# zócalo
	m.caja(f, c[0] - 0.04, c[1] - 0.04, c[2] + 0.04, c[3] + 0.04, -0.6, h[0] + 0.25, K["muro2"], "hormigon")
	# los paños del techo, cada uno un dos aguas sin hastial salvo en las puntas
	var v: float = c[1]
	var i := 0
	while v < c[3] - 0.01:
		var v1: float = minf(v + t[2], c[3])
		var o := {"alero": 0.5, "vuelo": 0.0, "color": "zinc" if i % 2 == 0 else "zinc2", "mat": "metal", "cumbrera": null, "hastial": null}
		pt.dos_aguas("v", c[0], v, c[2], v1, t[0], t[1], o)
		v = v1
		i += 1
	pt.dos_aguas("v", c[0], c[1], c[2], c[3], t[0] + 0.02, t[1], {"alero": 0.0, "vuelo": 0.0, "color": "zinc2", "mat": "metal",
		"cumbrera": "zinc2", "hastial": "muro", "hastial_mat": "hormigon"})
	# ventanas: cada 4 m a lo largo, salvo donde están las alas (lado del patio, +u) y la puerta (lado del camino, -u)
	var al: Dictionary = P["alas"]
	for sg in [-1.0, 1.0]:
		var u: float = c[2] if sg > 0 else c[0]
		var vv := -17.0
		while vv <= 17.0:
			var tapada := false
			for a in al["v"]:
				if sg > 0 and vv + 0.8 > a[0] - 0.5 and vv - 0.8 < a[1] + 0.5:
					tapada = true
			if sg < 0 and absf(vv) < 2.0:
				tapada = true
			if not tapada:
				_vano(Vector2(u, vv - 0.8), Vector2(u, vv + 0.8), sg, 0.0, 1.0, 2.2, K["vidrio"])
			vv += 4.0
	_vano(Vector2(c[0], -1.1), Vector2(c[0], 1.1), -1.0, 0.0, 0.3, 2.5, K["puerta"])
	for sg in [-1.0, 1.0]:
		var vv: float = c[3] if sg > 0 else c[1]
		for a in [[-3.0, -1.2], [1.2, 3.0]]:
			_vano(Vector2(a[0], vv), Vector2(a[1], vv), 0.0, sg, 1.0, 2.2, K["vidrio"])


# un vano (vidrio o puerta) 6 cm delante del muro, con un marco blanco: de a a b en (u, v), mirando hacia (nu, nv)
func _vano(a: Vector2, b: Vector2, nu: float, nv: float, h0: float, h1: float, col: Color) -> void:
	var d := (b - a).normalized() * 0.08
	var o := Vector2(nu, nv)
	var n := f.N(nu, nv)
	var pa := a - d + o * 0.04
	var pb := b + d + o * 0.04
	m.cara([f.V(pa.x, pa.y, h0 - 0.08), f.V(pb.x, pb.y, h0 - 0.08), f.V(pb.x, pb.y, h1 + 0.08), f.V(pa.x, pa.y, h1 + 0.08)], K["blanco"], "pintura", n)
	pa = a + o * 0.06
	pb = b + o * 0.06
	m.cara([f.V(pa.x, pa.y, h0), f.V(pb.x, pb.y, h0), f.V(pb.x, pb.y, h1), f.V(pa.x, pa.y, h1)], col, "vidrio" if col == K["vidrio"] else "pintura", n)


func alas() -> void:
	var al: Dictionary = P["alas"]
	var u: Array = al["u"]
	var t: Array = al["techo"]
	for a in al["v"]:
		m.caja(f, u[0], a[0], u[1], a[1], -0.6, al["h"], K["muro2"], "hormigon")
		pt.dos_aguas("u", u[0] - 0.3, a[0], u[1], a[1], t[0], t[1], {"alero": 0.4, "vuelo": 0.3, "color": "teja", "mat": "teja",
			"cumbrera": "teja2", "hastial": "muro2", "hastial_mat": "hormigon"})
		var vm: float = (a[0] + a[1]) / 2.0
		_vano(Vector2(u[1], vm - 0.6), Vector2(u[1], vm + 0.6), 1.0, 0.0, 0.3, 2.3, K["puerta"])


func chimeneas() -> void:
	var ch: Dictionary = P["chimeneas"]
	var u: Array = ch["u"]
	var h: Array = ch["h"]
	for v in ch["v"]:
		m.caja(f, u[0], v - 0.5, u[1], v + 0.5, h[0], h[1], K["ladrillo"], "ladrillo")
		m.caja(f, u[0] - 0.15, v - 0.65, u[1] + 0.15, v + 0.65, h[1], h[1] + 0.2, K["blanco"], "hormigon")


func patio() -> void:
	var q := []
	var r: Array = P["patio"]["caja"]
	for p in [[r[0], r[1]], [r[2], r[1]], [r[2], r[3]], [r[0], r[3]]]:
		q.append(p)
	cap.capa(f, S, q, 0.16, K["ripio"], "tierra")


func recinto() -> void:
	pass


# el camino de tierra: una cinta de «ancho» m sobre la calzada del mapa, con dos huellas más oscuras
func camino() -> void:
	var c: Dictionary = P["camino"]
	var linea := _pares(c["linea"])
	var fg := Malla.grilla()
	var w: float = c["ancho"]
	_cinta(fg, linea, w, 0.2, K["tierra"])
	for d in [-0.9, 0.9]:
		var paralela := PackedVector2Array()
		for i in linea.size():
			var a := linea[maxi(i - 1, 0)]
			var b := linea[mini(i + 1, linea.size() - 1)]
			var n := (b - a).normalized().orthogonal()
			paralela.append(linea[i] + n * d)
		_cinta(fg, paralela, 0.5, 0.21, K["huella"])


func _cinta(fg: Malla.Marco, linea: PackedVector2Array, w: float, off: float, col: Color) -> void:
	var pols := Geometry2D.offset_polyline(linea, w / 2.0, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT)
	for q in pols:
		if pols.size() == 1 or not Geometry2D.is_polygon_clockwise(q):
			var a := []
			for p in q:
				a.append([p.x, p.y])
			cap.capa(fg, S, a, off, col, "tierra")
