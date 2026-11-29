# La Catedral de Talca (Catedral de San Agustín), en el lado poniente de la plaza, mirando al oriente, con el detalle
# que pide una cámara a 1,7 m. Reemplaza el hito de la página (capa «hitos» del glb dentro de su planta).
#
# Lo medido está en su ficha, config/hitos/catedral.json, que lee también el hito de la página
# (src/js/hitos/catedral.js): los ids de OSM, el marco (v corre a lo largo de la nave hacia el ábside, al poniente, y u
# hacia 1 Norte), la planta, los colores, las medidas de cada pieza y, en `f`, las fotos de Commons que respaldan cada
# una (c2024, c2022, c2018, c2017a–c: `python3 pipeline/hitos_spec.py catedral` las lista con su fecha y licencia), con
# lo aproximado. Aquí queda solo el dibujo: cada función es la pieza de su nombre en la ficha (todas «propias»), y
# modelos/entorno/hito.gd las arma en ese orden. Los vanos (ventana de arco con parteluces, puerta, arquivolta) y el
# techo de dos aguas son de modelos/entorno/partes.gd.
extends "res://modelos/entorno/hito.gd"

# los paños de color de los vitrales del frontis (c2024: de afuera se ven oscuros, con azules, rojos y ámbar)
const VITRALES := [Color("2f3f63"), Color("6a2a2a"), Color("8a6a2e"), Color("2f4a4f"), Color("3a3350")]

# de la ficha: el frontis (sus extremos, su eje y sus arcos: centro u, ancho, clave), la nave y el tramo de las naves
var FU0: float
var FU1: float
var FM: float
var ARCOS: Array
var NU0: float
var NU1: float
var BAY: float


func antes() -> void:
	var fr: Dictionary = P["frontis"]
	FU0 = fr["u"][0]
	FU1 = fr["u"][1]
	FM = fr["eje"]
	ARCOS = fr["arcos"]
	NU0 = P["nave"]["u"][0]
	NU1 = P["nave"]["u"][1]
	var la: Dictionary = P["naves_laterales"]
	BAY = (la["v"][1] - la["v"][0]) / la["tramos"]


func V2(u: float, v: float) -> Vector2:
	return Vector2(u, v)


# ---------------------------------------------------------------- piezas

# la escalinata (OSM w799225255): un descanso y dos peldaños de 0,2 m de piedra gris a lo ancho de la fachada
func escalinata() -> void:
	var e: Dictionary = P["escalinata"]
	m.caja(f, e["u"][0], e["v"][2], e["u"][1], e["fondo"], 0.0, e["h"][2], K["peldano"], "granito")
	m.caja(f, e["u"][0], e["v"][1], e["u"][1], e["v"][2], 0.0, e["h"][1], K["peldano"], "granito")
	m.caja(f, e["u"][0], e["v"][0], e["u"][1], e["v"][1], 0.0, e["h"][0], K["peldano"], "granito")
	# maceteros de hormigón con arbustos delante de los machones del frontis (fotos 05, 07)
	for u in [-2.0, 11.0, -9.0, 15.2]:
		m.caja(f, u - 0.35, -32.9, u + 0.35, -32.2, 0.9, 1.45, K["zocalo"], "granito")
		m.cilindro(f, u, -32.55, 0.32, 1.45, 1.95, Color("3f5a2c"), "liso", 7)


# el frontis: un bloque blanco de 14 × 3,5 m que sobresale de las naves, con tres arcos hondos (1 m) que llegan casi
# al suelo; al fondo de cada uno, la puerta, una banda con relieves y el vitral; arriba el hastial con su coronación,
# el emblema y la cruz de fierro
func frontis() -> void:
	var fr: Dictionary = P["frontis"]
	var v0: float = fr["v"][0]
	var v1: float = fr["v"][1]
	var hh: float = fr["hombros"]
	var hv: float = fr["vertice"]
	var a := V2(FU0, v0)
	var b := V2(FU1, v0)
	var huecos := []
	for ar in ARCOS:
		var w: float = ar[1]
		huecos.append(Malla.arco(ar[0] - FU0, w, 0.9, ar[2] - w / 2, -1.0, 10))
	# la cara del frente con los arcos, y el hastial encima
	var cont := PackedVector2Array([Vector2(0, 0.9), Vector2(FU1 - FU0, 0.9), Vector2(FU1 - FU0, hh), Vector2(FM - FU0, hv), Vector2(0, hh)])
	m.superficie(f, a, b, cont, huecos, K["blanco"])
	m.moldura(f, a, b, 0, 14, 0.9, 1.35, 0.05, K["zocalo"])  # zócalo
	for hq in huecos:
		m.derrame(f, a, b, hq, 1.0, K["sombra"])
	# cada arco enmarcado por una arquivolta lisa que sale 0,15 m sobre jambas hasta el zócalo (fotos 00, 02)
	m.solido = false
	for ar in ARCOS:
		var w: float = ar[1]
		pt.archivolta(a, b, ar[0] - FU0, w / 2, ar[2] - w / 2, 1.35, 0.22, 0.15, K["blanco"])
	m.solido = true
	# el fondo de cada arco (a 1 m): puerta abajo, banda de relieves, vitral arriba
	for ar in ARCOS:
		var u: float = ar[0]
		var w: float = ar[1]
		var top: float = ar[2]
		var fa := V2(u - w / 2, -31.0)
		var fb := V2(u + w / 2, -31.0)
		var fondo := Malla.arco(w / 2, w, 0.9, top - w / 2, -1.0, 10)
		var pw := w - 0.9
		var ph := 3.6 if w > 3 else 3.3
		var hp := pt.puerta(fa, fb, w / 2, pw, 0.9, 0.9 + ph, 0.25, K["blanco_s"])
		var hvi := pt.ventana(fa, fb, w / 2, w - 0.7, 6.4, top - w / 2 - 0.1, 0.18, K["blanco_s"], K["vitral"], 3 if w > 3 else 2, 5, 0.0, VITRALES)
		m.superficie(f, fa, fb, fondo, [hp, hvi], K["blanco_s"])
		# los relieves de la banda (fotos 05, 07): San Agustín al medio, un escudo en cada arco lateral
		if w > 3:
			estatua(fa, fb, w / 2, 0.9 + ph + 0.15)
		else:
			var c := Malla.ngon(w / 2, 0.9 + ph + 1.0, 0.42, 10)
			var p := []
			var L := fa.distance_to(fb)
			for q in c:
				p.append(f.V(fa.x + (fb.x - fa.x) * q.x / L, -31.0 - 0.08, q.y))
			m.cara(p, K["blanco"], "liso", f.N(0, -1))
	# los costados del frontis (u = FU0 y FU1, de v -32 a -29) y su tapa con el hastial
	var lv0: float = P["naves_laterales"]["v"][0]
	m.muro(f, V2(FU0, lv0), V2(FU0, v0), 0.9, hh, K["blanco"])
	m.muro(f, V2(FU1, v0), V2(FU1, lv0), 0.9, hh, K["blanco"])
	var cara_atras := PackedVector2Array([Vector2(0, 10), Vector2(FU1 - FU0, 10), Vector2(FU1 - FU0, hh), Vector2(FM - FU0, hv), Vector2(0, hh)])
	m.superficie(f, V2(FU1, v1), V2(FU0, v1), cara_atras, [], K["blanco"])
	# la coronación del hastial: dos faldones blancos que salen 0,3 m
	for sg in [-1.0, 1.0]:
		var u0 := FU0 - 0.3 if sg < 0 else FU1 + 0.3
		var p0 := f.V(u0, -32.3, 16.85)
		var p1 := f.V(FM, -32.3, 20.25)
		var p2 := f.V(FM, -28.4, 20.25)
		var p3 := f.V(u0, -28.4, 16.85)
		m.cara([p0, p1, p2, p3], K["blanco_s"], "liso", f.N(sg * 3.4, 0, 7.0))
		m.cara([f.V(u0, -32.3, 16.6), f.V(FM, -32.3, 20.0), p1, p0], K["blanco_s"], "liso", f.N(0, -1))
	m.caja(f, FU0 - 0.3, -32.3, FU0 + 0.6, -28.4, 16.6, 17.05, K["blanco_s"])
	m.caja(f, FU1 - 0.6, -32.3, FU1 + 0.3, -28.4, 16.6, 17.05, K["blanco_s"])
	# el emblema (un ancla y una cruz en un círculo, foto 02) y la cruz de fierro
	var e := Malla.ngon(FM - FU0, 18.2, 0.42, 12)
	var p := []
	for q in e:
		p.append(f.V(FU0 + q.x, -32.06, q.y))
	m.cara(p, K["blanco_s"], "liso", f.N(0, -1))
	m.caja(f, FM - 0.06, -32.1, FM + 0.06, -32.04, 17.9, 18.55, K["fierro"], "metal")
	m.caja(f, FM - 0.22, -32.1, FM + 0.22, -32.04, 18.35, 18.45, K["fierro"], "metal")
	m.caja(f, FM - 0.1, -30.5, FM + 0.1, -30.3, 20.0, fr["cruz"], K["fierro"], "metal")
	m.caja(f, FM - 0.6, -30.5, FM + 0.6, -30.3, 21.4, 21.62, K["fierro"], "metal")


# una silueta de santo en relieve (la estatua de San Agustín sobre la puerta central, fotos 05 y 07): peana, túnica
# que se ensancha hacia abajo, hombros, cabeza con mitra y báculo
func estatua(a: Vector2, b: Vector2, s: float, h0: float) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / L
	var o := Vector2(d.y, -d.x)
	var c: Color = K["blanco"].darkened(0.04)
	m.moldura(f, a, b, s - 0.35, s + 0.35, h0, h0 + 0.25, 0.25, c)
	var cuerpo := [[0.36, 0.25], [0.3, 1.2], [0.24, 1.5]]
	for i in 2:
		var w0: float = cuerpo[i][0]
		var w1: float = cuerpo[i + 1][0]
		var y0: float = h0 + cuerpo[i][1]
		var y1: float = h0 + cuerpo[i + 1][1]
		var q := [f.V(a.x + d.x * (s - w0) + o.x * 0.2, a.y + d.y * (s - w0) + o.y * 0.2, y0),
			f.V(a.x + d.x * (s + w0) + o.x * 0.2, a.y + d.y * (s + w0) + o.y * 0.2, y0),
			f.V(a.x + d.x * (s + w1) + o.x * 0.18, a.y + d.y * (s + w1) + o.y * 0.18, y1),
			f.V(a.x + d.x * (s - w1) + o.x * 0.18, a.y + d.y * (s - w1) + o.y * 0.18, y1)]
		m.cara(q, c, "liso", f.N(o.x, o.y))
		for sg in [-1.0, 1.0]:
			m.cara([f.V(a.x + d.x * (s + sg * w0), a.y + d.y * (s + sg * w0), y0), f.V(a.x + d.x * (s + sg * w0) + o.x * 0.2, a.y + d.y * (s + sg * w0) + o.y * 0.2, y0),
				f.V(a.x + d.x * (s + sg * w1) + o.x * 0.18, a.y + d.y * (s + sg * w1) + o.y * 0.18, y1), f.V(a.x + d.x * (s + sg * w1), a.y + d.y * (s + sg * w1), y1)],
				c.darkened(0.05), "liso", f.N(d.x * sg, d.y * sg))
	m.moldura(f, a, b, s - 0.11, s + 0.11, h0 + 1.5, h0 + 1.78, 0.2, c)
	m.moldura(f, a, b, s - 0.08, s + 0.08, h0 + 1.78, h0 + 1.98, 0.17, c)
	m.moldura(f, a, b, s + 0.38, s + 0.43, h0 + 0.3, h0 + 2.0, 0.22, c)  # el báculo


# las naves laterales: de ladrillo hasta 8,5 m bajo un techo de un agua que sube hasta la nave; ocho tramos con
# ventanas de arco entre pilastras blancas, zócalo y banda blancos. Sur: u -10 a -1,5; norte: u 10,5 a 16
func naves_laterales() -> void:
	var la: Dictionary = P["naves_laterales"]
	var lu0: float = la["u"][0]
	var lu1: float = la["u"][1]
	var v0: float = la["v"][0]
	var v1: float = la["v"][1]
	var ah: float = la["alto"]
	var largo := v1 - v0
	var tramos := int(la["tramos"])
	for lado in [[lu0, NU0, lu0, -1.0], [NU1, lu1, lu1, 1.0]]:
		var u0: float = lado[0]
		var u1: float = lado[1]
		var uo: float = lado[2]
		var sg: float = lado[3]
		var ui := NU0 if sg < 0 else NU1
		# el muro exterior, con una ventana por tramo
		var a := V2(uo, v1) if sg < 0 else V2(uo, v0)
		var b := V2(uo, v0) if sg < 0 else V2(uo, v1)
		var huecos := []
		for k in tramos:
			var vc := v0 + BAY * (k + 0.5)
			var s := a.distance_to(V2(uo, vc))
			huecos.append(pt.ventana(a, b, s, 1.2, 3.0, 5.2, 0.3, K["ladrillo2"], K["vitral"], 1, 2))
		m.muro_vanos(f, a, b, 0.3, ah, huecos, K["ladrillo"], "ladrillo")
		m.moldura(f, a, b, 0, largo, 0.3, 1.1, 0.04, K["zocalo"])
		m.moldura(f, a, b, 0, largo, 6.3, 6.7, 0.07, K["blanco"])
		m.moldura(f, a, b, 0, largo, 8.2, 8.55, 0.12, K["blanco"])
		# los dentículos bajo la cornisa (foto 00), como los de la nave
		m.solido = false
		var sd := 0.2
		while sd < 34.8:
			m.moldura(f, a, b, sd, sd + 0.16, 8.02, 8.2, 0.1, K["blanco_s"])
			sd += 0.45
		m.solido = true
		for k in tramos + 1:
			var s := BAY * k
			m.moldura(f, a, b, max(0.0, s - 0.3), min(largo, s + 0.3), 0.3, ah, 0.1, K["blanco"])
		# el techo de un agua, de teja, desde el alero (8,5 m, 0,5 m afuera) hasta el muro de la nave (10,2 m)
		var ue := uo + sg * 0.5
		m.cara([f.V(ue, v0, 8.4), f.V(ue, v1, 8.4), f.V(ui, v1, 10.2), f.V(ui, v0, 10.2)], K["teja"], "teja", f.N(sg * la["sube"], 0, abs(ui - ue)))
		m.cara([f.V(ue, v0, 8.36), f.V(ue, v1, 8.36), f.V(uo, v1, 8.36), f.V(uo, v0, 8.36)], K["blanco_s"], "liso", Vector3.DOWN)
		# el frente de la nave lateral (v = -29): ladrillo hasta la pendiente del techo, coronación blanca, una
		# puerta de marco blanco, el zócalo y las bandas; la pilastra blanca de la esquina
		var a0 := V2(u0, v0) if sg < 0 else V2(FU1, v0)
		var b0 := V2(FU0, v0) if sg < 0 else V2(u1, v0)
		var L := a0.distance_to(b0)
		var hi := func(u: float) -> float: return ah + la["sube"] * abs(u - uo) / (u1 - u0)
		var cont := PackedVector2Array([Vector2(0, 0.9), Vector2(L, 0.9), Vector2(L, hi.call(b0.x)), Vector2(0, hi.call(a0.x))])
		var dc := L / 2.0 + (0.4 if sg < 0 else 0.0)
		var hp := pt.puerta(a0, b0, dc, 2.3, 0.9, 4.1, 0.3, K["blanco_s"])
		m.superficie(f, a0, b0, cont, [hp], K["ladrillo"], "ladrillo")
		m.moldura(f, a0, b0, dc - 1.55, dc - 1.15, 0.9, 4.5, 0.08, K["blanco"])
		m.moldura(f, a0, b0, dc + 1.15, dc + 1.55, 0.9, 4.5, 0.08, K["blanco"])
		m.moldura(f, a0, b0, dc - 1.55, dc + 1.55, 4.1, 4.5, 0.08, K["blanco"])
		m.moldura(f, a0, b0, 0, L, 0.9, 1.3, 0.04, K["zocalo"])
		m.moldura(f, a0, b0, 0, L, 6.3, 6.7, 0.07, K["blanco"])
		var c0 := f.V(a0.x, -29.12, hi.call(a0.x) - 0.35)
		var c1 := f.V(b0.x, -29.12, hi.call(b0.x) - 0.35)
		m.cara([c0, c1, f.V(b0.x, -29.12, hi.call(b0.x) + 0.1), f.V(a0.x, -29.12, hi.call(a0.x) + 0.1)], K["blanco"], "liso", f.N(0, -1))
		var esq := uo if sg < 0 else lu1
		m.caja(f, esq - 0.45 if sg > 0 else esq, -29.15, esq if sg > 0 else esq + 0.45, -28.6, 0.9, hi.call(esq) + 0.15, K["blanco"])


# la nave: ladrillo de 10,2 a 15 m sobre los techos de las laterales, pares de ventanas de arco entre pilastras
# blancas, cornisa blanca con dentículos y techo de dos aguas de teja con cumbrera roja
func nave() -> void:
	var nv: Dictionary = P["nave"]
	var la: Dictionary = P["naves_laterales"]
	var v0: float = la["v"][0]
	var v1: float = la["v"][1]
	var tv0: float = nv["techo_v"][0]
	var nh: float = nv["alto"]
	for lado in [[NU0, -1.0], [NU1, 1.0]]:
		var u: float = lado[0]
		var sg: float = lado[1]
		var a := V2(u, v1) if sg < 0 else V2(u, tv0)
		var b := V2(u, tv0) if sg < 0 else V2(u, v1)
		var huecos := []
		for k in int(la["tramos"]):
			var vc := v0 + BAY * (k + 0.5)
			for dv in [-0.75, 0.75]:
				var s := a.distance_to(V2(u, vc + dv))
				huecos.append(pt.ventana(a, b, s, 0.8, 11.0, 13.2, 0.25, K["ladrillo2"], K["vitral"], 0, 1))
		m.muro_vanos(f, a, b, 10.0, nh, huecos, K["ladrillo"], "ladrillo")
		for k in int(la["tramos"]) + 1:
			var s := clampf(BAY * k - 0.5, 0.3, 34.2)
			m.moldura(f, a, b, s - 0.3, s + 0.3, 10.0, 14.4, 0.1, K["blanco"])
		m.moldura(f, a, b, 0, 34.5, 14.35, 14.7, 0.16, K["blanco"])
		m.moldura(f, a, b, 0, 34.5, 14.7, 15.05, 0.32, K["blanco"])
		var s := 0.15
		while s < 34.4:
			m.moldura(f, a, b, s, s + 0.14, 14.2, 14.35, 0.13, K["blanco_s"])
			s += 0.42
	pt.dos_aguas("v", NU0, nv["techo_v"][0], NU1, nv["techo_v"][1], nv["alto"], nv["cumbrera"])


# el crucero, de brazos más allá de las naves laterales, con su techo a lo largo de u
func crucero() -> void:
	var cr: Dictionary = P["crucero"]
	var u0: float = cr["u"][0]
	var u1: float = cr["u"][1]
	var v0: float = cr["v"][0]
	var v1: float = cr["v"][1]
	var ch: float = cr["alto"]
	m.caja(f, u0, v0, u1, v1, 0.3, ch, K["ladrillo"], "ladrillo")
	for lado in [[u0, -1.0], [u1, 1.0]]:
		var u: float = lado[0]
		var sg: float = lado[1]
		var a := V2(u, v1) if sg < 0 else V2(u, v0)
		var b := V2(u, v0) if sg < 0 else V2(u, v1)
		pt.ventana(a, b, 5.5, 2.6, 4.0, 10.0, 0.4, K["ladrillo2"], K["vitral"], 2, 5)
		m.panel(f, a, b, 0, v1 - v0, 0.3, 1.1, 0.03, K["zocalo"])
		m.moldura(f, a, b, 0, 0.6, 0.3, ch, 0.1, K["blanco"])
		m.moldura(f, a, b, 10.4, v1 - v0, 0.3, ch, 0.1, K["blanco"])
		m.moldura(f, a, b, 0, v1 - v0, 13.6, 14.1, 0.2, K["blanco"])
		# el hastial del brazo
		m.cara([f.V(u, v0, ch), f.V(u, v1, ch), f.V(u, 11.5, 17.5)], K["ladrillo"], "ladrillo", f.N(sg, 0))
		m.derrame(f, a, b, Malla.arco(5.5, 1.0, 14.6, 15.3, -1.0, 6), 0.2, K["ladrillo2"], "liso", K["oscuro"], "pintura")
	# techo del crucero, a lo largo de u
	for sg in [-1.0, 1.0]:
		var ve := v0 - 0.5 if sg < 0 else v1 + 0.5
		m.cara([f.V(-18.3, ve, 13.7), f.V(24.3, ve, 13.7), f.V(24.3, 11.5, 17.5), f.V(-18.3, 11.5, 17.5)], K["teja"], "teja", f.N(0, sg * 3.8, 6.0))
	m.caja(f, -18.3, 11.32, 24.3, 11.68, 17.45, 17.65, K["teja_cum"], "teja")


# el presbiterio, un bloque más bajo con techo de cuatro aguas, y el ábside de ocho caras bajo medio cono, como en la
# página
func abside() -> void:
	var ab: Dictionary = P["abside"]
	var k: Array = ab["caja"]
	var ah: float = ab["alto_abside"]
	m.caja(f, k[0], k[1], k[2], k[3], 0.3, ab["alto"], K["ladrillo"], "ladrillo")
	m.piramide(f, m.rect(-9.4, 16.6, 13.4, 23.4), ab["alto"], 15, 2, 20, K["teja"], "teja")
	var cu: float = ab["centro"][0]
	var cv: float = ab["centro"][1]
	var r: float = ab["radio"]
	var n := int(ab["caras"])
	var arc := PackedVector2Array()
	for i in n + 1:
		var t := deg_to_rad(ab["arco"][0] + (ab["arco"][1] - ab["arco"][0]) * i / 8.0)
		arc.append(Vector2(cu + r * cos(t), cv + r * sin(t)))
	for i in n:
		var a := arc[i]
		var b := arc[i + 1]
		var hv := pt.ventana(a, b, a.distance_to(b) / 2, 0.9, 6.0, 8.8, 0.3, K["ladrillo2"], K["vitral"], 0, 2)
		m.muro_vanos(f, a, b, 0.3, ah, [hv], K["ladrillo"], "ladrillo")
		m.moldura(f, a, b, 0, a.distance_to(b), 0.3, 1.3, 0.04, K["zocalo"])
		m.moldura(f, a, b, 0, a.distance_to(b), 10.4, ah, 0.12, K["blanco"])
		m.cara([f.V(a.x, a.y, ah), f.V(b.x, b.y, ah), f.V(cu, ab["cuspide"][0], ab["cuspide"][1])], K["teja"], "teja")


# la sacristía (OSM, al norte del presbiterio), de techo plano
func sacristia() -> void:
	var k: Array = P["sacristia"]["caja"]
	m.caja(f, k[0], k[1], k[2], k[3], 0.3, P["sacristia"]["alto"], K["ladrillo"], "ladrillo", K["zocalo"])
	for u in [16.0, 20.0]:
		pt.ventana(V2(k[2], k[3]), V2(k[0], k[3]), k[2] - u, 1.2, 3.0, 4.6, 0.2, K["ladrillo2"], K["vidrio"], 0, 1)
	m.moldura(f, V2(k[2], k[3]), V2(k[0], k[3]), 0, k[2] - k[0], 6.5, 7.15, 0.12, K["blanco"])
	m.moldura(f, V2(k[2], k[1]), V2(k[2], k[3]), 0, k[3] - k[1], 6.5, 7.15, 0.12, K["blanco"])


# el bautisterio redondo junto a la fachada (OSM; foto 06): tres cuartos de cilindro de ladrillo con dos ventanas de
# arco con vitral, zócalo de hormigón, banda y cornisa blancas, techo plano
func bautisterio() -> void:
	var ba: Dictionary = P["bautisterio"]
	var cu: float = ba["centro"][0]
	var cv: float = ba["centro"][1]
	var br: float = ba["radio"]
	var bh: float = ba["alto"]
	var n := 14
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := deg_to_rad(90.0 + ba["giro"] * i / n)
		pts.append(Vector2(cu + br * cos(t), cv + br * sin(t)))
	for i in n:
		var a := pts[i]
		var b := pts[i + 1]
		var L := a.distance_to(b)
		var hs := []
		if i == 4 or i == 9:
			hs.append(pt.ventana(a, b, L / 2, 0.75, 3.9, 5.3, 0.25, K["ladrillo2"], Color("8a5a2a"), 0, 3))
		m.muro_vanos(f, a, b, 0.3, bh, hs, K["ladrillo"], "ladrillo")
		m.moldura(f, a, b, -0.02, L + 0.02, 0.3, 1.5, 0.06, K["zocalo"])
		m.moldura(f, a, b, -0.02, L + 0.02, 3.2, 3.45, 0.08, K["blanco"])
		m.moldura(f, a, b, -0.02, L + 0.02, bh, ba["cornisa"], 0.25, K["blanco"])
	var tapa := pts.duplicate()
	tapa.append(Vector2(cu, cv))
	m.piso(f, tapa, ba["cornisa"], K["zocalo"])


# el campanario (OSM w798980080, ~5,6 × 6,3 m, dibujado cuadrado): zócalo blanco con baranda; dos cuerpos de ladrillo
# entre machones blancos, cada uno de tres tramos con un par de ventanillas de arco; el retranqueo a 15 m; la
# balaustrada; el cuerpo de campanas blanco con tres arcos por lado; la cornisa y el chapitel verde de escamas a ~39 m
func campanario() -> void:
	var ca: Dictionary = P["campanario"]
	var tu: float = ca["centro"][0]
	var tv: float = ca["centro"][1]
	var caras := func(a: float) -> Array:
		return [[V2(tu - a, tv - a), V2(tu + a, tv - a)], [V2(tu + a, tv - a), V2(tu + a, tv + a)],
			[V2(tu + a, tv + a), V2(tu - a, tv + a)], [V2(tu - a, tv + a), V2(tu - a, tv - a)]]
	m.caja(f, tu - ca["zocalo"][0], tv - ca["zocalo"][0], tu + ca["zocalo"][0], tv + ca["zocalo"][0], 0.3, ca["zocalo"][1], K["blanco"])
	m.caja(f, tu - 3.35, tv - 3.35, tu + 3.35, tv + 3.35, 4.3, 4.55, K["blanco_s"])
	for cuerpo in ca["cuerpos"]:
		var h0: float = cuerpo[0]
		var h1: float = cuerpo[1]
		var a: float = cuerpo[2]
		var bandas: Array = [h0] + cuerpo[3] + [h1]
		for c in caras.call(a):
			var hs := []
			for k in bandas.size() - 1:
				var hm: float = bandas[k + 1] - 1.6
				for ds in [-0.42, 0.42]:
					var hq := Malla.arco(a + ds, 0.42, hm, hm + 0.7, -1.0, 6)
					m.derrame(f, c[0], c[1], hq, 0.25, K["blanco_s"], "liso", K["oscuro"], "pintura")
					hs.append(hq)
			m.muro_vanos(f, c[0], c[1], h0, h1, hs, K["ladrillo"], "ladrillo")
			for b in bandas.slice(1, bandas.size() - 1):
				m.moldura(f, c[0], c[1], -0.1, 2 * a + 0.1, b - 0.2, b + 0.2, 0.1, K["blanco"])
			# los machones de las esquinas, 0,9 m de ancho, salen 0,12 m
			m.moldura(f, c[0], c[1], -0.12, 0.9, h0, h1, 0.12, K["blanco"])
			m.moldura(f, c[0], c[1], 2 * a - 0.9, 2 * a + 0.12, h0, h1, 0.12, K["blanco"])
		m.caja(f, tu - a - 0.2, tv - a - 0.2, tu + a + 0.2, tv + a + 0.2, h1 - 0.4, h1, K["blanco"])
	# la balaustrada: un antepecho con balaustres cada 0,25 m entre una base y un pasamanos
	m.caja(f, tu - 3.0, tv - 3.0, tu + 3.0, tv + 3.0, 26.2, 26.45, K["blanco"])
	m.caja(f, tu - 3.05, tv - 3.05, tu + 3.05, tv + 3.05, 27.2, 27.4, K["blanco"])
	for c in caras.call(2.9):
		var L: float = c[0].distance_to(c[1])
		var s := 0.25
		while s < L - 0.1:
			var p: Vector2 = c[0] + (c[1] - c[0]) / L * s
			m.caja(f, p.x - 0.05, p.y - 0.05, p.x + 0.05, p.y + 0.05, 26.45, 27.2, K["blanco_s"])
			s += 0.27
	# el cuerpo de campanas: blanco, tres arcos por lado, con la campana al fondo
	m.caja(f, tu - 2.1, tv - 2.1, tu + 2.1, tv + 2.1, 27.4, 27.6, K["blanco"])
	for c in caras.call(2.1):
		var hs := []
		for ds in [-1.15, 0.0, 1.15]:
			var hq := Malla.arco(2.1 + ds, 0.62, 28.0, 30.3, -1.0, 6)
			m.derrame(f, c[0], c[1], hq, 0.45, K["blanco_s"], "liso", K["oscuro"], "pintura")
			hs.append(hq)
		m.muro_vanos(f, c[0], c[1], 27.6, 31.2, hs, K["blanco"])
	# la campana: un vaso que se abre en la boca, colgada de un yugo de madera
	m.solido = false
	m.cilindro(f, tu, tv, 0.62, 28.3, 28.55, K["bronce"], "metal", 10)
	m.cilindro(f, tu, tv, 0.5, 28.55, 29.2, K["bronce"], "metal", 10)
	m.cilindro(f, tu, tv, 0.32, 29.2, 29.5, K["bronce"], "metal", 8)
	m.caja(f, tu - 1.9, tv - 0.1, tu + 1.9, tv + 0.1, 29.5, 29.75, K["puerta"], "pintura")
	m.solido = true
	m.caja(f, tu - 2.45, tv - 2.45, tu + 2.45, tv + 2.45, 31.2, 31.7, K["blanco"])
	# el chapitel: una pirámide de cuatro caras algo cóncava (dos tramos) con escamas verdes (fotos 05, 07): hiladas de
	# 0,55 m en dos tonos, el borde de abajo de cada una sale 6 cm; aristas oscuras, una bola y la cruz de fierro
	m.solido = false
	var perfil: Array = ca["perfil"]  # (altura, medio ancho)
	var ancho := func(h: float) -> float:
		var k := 0 if h < 34.6 else 1
		var t: float = (h - perfil[k][0]) / (perfil[k + 1][0] - perfil[k][0])
		return lerpf(perfil[k][1], perfil[k + 1][1], t)
	var cuad := func(r: float) -> Array:
		return [V2(tu - r, tv - r), V2(tu + r, tv - r), V2(tu + r, tv + r), V2(tu - r, tv + r)]
	var hh := 31.7
	var fila := 0
	while hh < 38.9:
		var h1 := minf(hh + 0.55, 39.0)
		if hh < 34.6 and h1 > 34.6:
			h1 = 34.6
		var r0: float = ancho.call(hh) + 0.06
		var r1: float = ancho.call(h1)
		var q0: Array = cuad.call(r0)
		var q1: Array = cuad.call(r1)
		var qi: Array = cuad.call(r0 - 0.06)
		var col: Color = K["chapitel"] if fila % 2 == 0 else K["chapitel"].lightened(0.08)
		var pend := (r0 - r1) / (h1 - hh)
		for i in 4:
			var j := (i + 1) % 4
			var n: Vector2 = ((q0[i] + q0[j]) / 2 - Vector2(tu, tv)).normalized()
			m.cara([f.V(q0[i].x, q0[i].y, hh), f.V(q0[j].x, q0[j].y, hh), f.V(q1[j].x, q1[j].y, h1), f.V(q1[i].x, q1[i].y, h1)],
				col, "pizarra", f.N(n.x, n.y, pend))
			# el canto de la escama, que mira abajo
			m.cara([f.V(qi[i].x, qi[i].y, hh), f.V(qi[j].x, qi[j].y, hh), f.V(q0[j].x, q0[j].y, hh), f.V(q0[i].x, q0[i].y, hh)],
				K["chapitel2"], "pizarra", Vector3.DOWN)
		hh = h1
		fila += 1
	var qa: Array = cuad.call(ancho.call(hh))
	for i in 4:
		var j := (i + 1) % 4
		var n: Vector2 = ((qa[i] + qa[j]) / 2 - Vector2(tu, tv)).normalized()
		m.cara([f.V(qa[i].x, qa[i].y, hh), f.V(qa[j].x, qa[j].y, hh), f.V(tu, tv, 39.5)], K["chapitel"], "pizarra", f.N(n.x * 5, n.y * 5, 1))
	# las aristas: un listón oscuro en cada esquina, de la base a la punta
	var cen := Vector2(tu, tv)
	for i in 4:
		var dir: Vector2 = (cuad.call(1.0)[i] - cen).normalized()
		var t := Vector2(-dir.y, dir.x) * 0.07
		for tramo in [[2.2, 31.7, 1.25, 34.6], [1.25, 34.6, 0.0, 39.5]]:
			var e0: Vector2 = cen + dir * (tramo[0] * sqrt(2.0) + 0.1)
			var e1: Vector2 = cen + dir * (tramo[2] * sqrt(2.0) + (0.1 if tramo[2] > 0 else 0.0))
			var h0: float = tramo[1]
			var h1: float = tramo[3]
			m.cara([f.V(e0.x - t.x, e0.y - t.y, h0), f.V(e0.x + t.x, e0.y + t.y, h0), f.V(e1.x + t.x, e1.y + t.y, h1),
				f.V(e1.x - t.x, e1.y - t.y, h1)], K["chapitel2"], "pizarra", f.N(dir.x, dir.y, 0.6))
	m.cilindro(f, tu, tv, 0.2, 39.45, 39.85, K["fierro"], "metal", 8)
	m.caja(f, tu - 0.05, tv - 0.05, tu + 0.05, tv + 0.05, 39.8, 41.0, K["fierro"], "metal")
	m.caja(f, tu - 0.32, tv - 0.05, tu + 0.32, tv + 0.05, 40.45, 40.57, K["fierro"], "metal")
	m.solido = true
	# la colisión del chapitel: la pirámide simple, cuatro triángulos
	var base := m.rect(tu - 2.2, tv - 2.2, tu + 2.2, tv + 2.2)
	for i in 4:
		var a0: Vector2 = base[i]
		var a1: Vector2 = base[(i + 1) % 4]
		m.colision.append_array([f.V(a0.x, a0.y, 31.7), f.V(tu, tv, 39.5), f.V(a1.x, a1.y, 31.7)])


# el patio entre el campanario y el crucero, hacia 1 Norte: una reja de fierro roja sobre un murete blanco (foto 01)
func patio() -> void:
	var pa: Dictionary = P["patio"]
	var a := V2(pa["reja_u"], pa["v"][1])
	var b := V2(pa["reja_u"], pa["v"][0])
	var L := a.distance_to(b)
	m.moldura(f, b, a, 0, L, 0.0, 0.6, 0.25, K["blanco_s"], "liso", -0.25)
	m.moldura(f, b, a, 0, L, 1.95, 2.0, 0.04, K["reja"], "metal", -0.04)
	var s := 0.0
	while s < L:
		m.moldura(f, b, a, s, s + 0.04, 0.6, 2.05, 0.02, K["reja"], "metal", -0.02)
		s += 0.14
	# el suelo del patio: baldosa gris y un prado con arbustos junto a la nave
	m.piso(f, m.rect(16.0, -25.8, 24.1, 6.0), 0.3, Color("a8a49b"), "baldosa")
	m.caja(f, 16.3, -22.0, 19.5, 4.0, 0.3, 0.45, Color("e9e5dc"), "liso", Color("5f8a3e"))
	for v in [-19.0, -12.0, -5.0, 2.0]:
		m.cilindro(f, 17.9, v, 0.7, 0.45, 1.4, Color("3f5f2e"), "liso", 7)
	for s2 in [0.0, L / 3, 2 * L / 3, L - 0.2]:
		m.moldura(f, b, a, s2, s2 + 0.2, 0.0, 2.2, 0.1, K["blanco"], "liso", -0.1)
