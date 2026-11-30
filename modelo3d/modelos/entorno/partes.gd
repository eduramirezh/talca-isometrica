# Las partes de un edificio modelado de cerca, sobre malla.gd: los vanos (ventana de arco con parteluces, puerta de
# dos hojas, arquivolta, cortina metálica, reja de fierro, persiana), el techo de dos aguas y, desde la ficha del hito
# (config/hitos/<id>.json; pipeline/hitos_spec.py dice sus campos), lo que no hace falta escribir a mano: un «cuerpo»
# (un volumen sobre su planta, con cada lado liso o con una plantilla de fachada: bahías, vanos por bahía, zócalo,
# bandas, pilastras, cornisa, remate, paños) y su techo (plano, de dos aguas, a cuatro aguas o de perfil repetido: un
# diente de sierra, una linterna). Las usa modelos/entorno/hito.gd, la base de los modelos con ficha; un modelo llama
# además a las partes sueltas desde sus piezas propias (modelos/catedral.gd). Al final, las partes de las fachadas de
# la plaza (vitrina, balcón, baranda, toldo, enrejado, balaustrada, letreros, muro cortina, techo de teja, palmera y
# bandera), que dibujan también modelos/fachadas.gd y, por su nombre, una ficha (vano «vitrina»; reja y balcon en un
# vano; toldos, letreros, rotulos, balaustrada y muro_cortina en una plantilla). Al final, las de la Torre Talca y las
# Escuelas Concentradas: la fachada por pisos (`pisos`: vanos y bandas repetidos en cada piso, en `c`, la coordenada
# del marco), el techo «azotea» (tras un pretil) y el muro en dos colores (`bajo`); y las del Liceo Abate Molina: el
# techo a cuatro aguas y los paños de una plantilla (`panos`).
#
#   var pt := Partes.new(m, f, K, ficha.get("fachadas", {}))   # la malla, el marco y los colores (nombre -> Color)
#   pt.ventana(a, b, s, 1.2, 3.0, 5.2, 0.3, K["ladrillo2"])    # en el muro a -> b (afuera a la derecha), en s
#   pt.cuerpo(pieza)                                           # una pieza «cuerpo» de la ficha
#
# Las alturas son las del marco (sobre su base); s corre a lo largo del muro desde a. Los colores que una parte usa
# sin que se los den salen de K por su nombre (blanco, fierro, vitral, puerta, teja…) y, si la ficha no lo tiene, de
# DEF. Lo que es detalle (molduras, barrotes, parteluces) no va a la colisión; los muros y los derrames, sí.
extends RefCounted

const Malla := preload("res://malla.gd")

const DEF := {"blanco": "e9e5dc", "fierro": "2e2d2b", "vitral": "5b4a3a", "vidrio": "33404c", "puerta": "4a3a2c",
	"teja": "7d5a4a", "teja_cum": "9a4a33", "ladrillo": "a65640", "oscuro": "1d1b19", "cortina": "9a9b9b",
	"techo": "8d8a84"}

var m: Malla
var f: Malla.Marco
var K: Dictionary
var plantillas: Dictionary


func _init(malla: Malla, marco: Malla.Marco, colores: Dictionary, fachadas := {}) -> void:
	m = malla
	f = marco
	K = colores
	plantillas = fachadas


# un color: el de la ficha con ese nombre, el de DEF, o el propio texto como rrggbb
func c(n: Variant) -> Color:
	if n is Color:
		return n
	if K.has(n):
		return K[n]
	return Color(DEF.get(n, n))


# ---------------------------------------------------------------- vanos (de modelos/catedral.gd, noviembre de 2026)

# una ventana de arco hundida en un muro a -> b: hueco de ancho w desde h0 hasta el arranque ha (arco de medio
# punto encima), derrame de prof m, vitral al fondo con parteluces (nv verticales y nh horizontales)
func ventana(a: Vector2, b: Vector2, s: float, w: float, h0: float, ha: float, prof: float, col_derrame: Color,
		vidrio: Variant = null, nv := 1, nh := 2, marco := 0.0, colores := []) -> PackedVector2Array:
	var hq := Malla.arco(s, w, h0, ha, -1.0, 8)
	m.derrame(f, a, b, hq, prof, col_derrame, "liso", c("vitral") if vidrio == null else vidrio, "vidrio")
	var L := a.distance_to(b)
	var d := (b - a) / L
	var o := Vector2(d.y, -d.x)
	# parteluces: listones finos justo delante del vidrio
	var pin := prof - 0.02
	for i in range(1, nv + 1):
		var si := s - w / 2 + w * i / (nv + 1)
		m.moldura(f, a - o * pin, b - o * pin, si - 0.03, si + 0.03, h0, ha + sqrt(max(0.0, (w / 2) ** 2 - (si - s) ** 2)) - 0.02, 0.025, c("fierro"), "metal")
	for j in range(1, nh + 1):
		var hj := h0 + (ha - h0) * j / (nh + 1)
		m.moldura(f, a - o * pin, b - o * pin, s - w / 2, s + w / 2, hj - 0.03, hj + 0.03, 0.025, c("fierro"), "metal")
	if not colores.is_empty():
		# los paños de color entre los parteluces (solo bajo el arranque del arco), un pelo delante del vidrio
		var W := func(su: float, h: float) -> Vector3:
			return f.V(a.x + d.x * su - o.x * (prof - 0.008), a.y + d.y * su - o.y * (prof - 0.008), h)
		for i in nv + 1:
			var s0 := s - w / 2 + w * i / (nv + 1) + 0.05
			var s1 := s - w / 2 + w * (i + 1) / (nv + 1) - 0.05
			for j in nh + 1:
				if (i + j) % 2 == 1:
					continue
				var h0j := h0 + (ha - h0) * j / (nh + 1) + 0.05
				var h1j := h0 + (ha - h0) * (j + 1) / (nh + 1) - 0.05
				var cc: Color = colores[(i * 3 + j * 2) % colores.size()]
				m.cara([W.call(s0, h0j), W.call(s1, h0j), W.call(s1, h1j), W.call(s0, h1j)], cc, "vidrio", f.N(o.x, o.y))
	if marco > 0:
		# un marco blanco plano alrededor del hueco (el de las puertas de las naves laterales)
		m.moldura(f, a, b, s - w / 2 - marco, s - w / 2, h0, ha, 0.06, c("blanco"))
		m.moldura(f, a, b, s + w / 2, s + w / 2 + marco, h0, ha, 0.06, c("blanco"))
		m.moldura(f, a, b, s - w / 2 - marco, s + w / 2 + marco, ha, ha + marco, 0.06, c("blanco"))
	# el alféizar
	m.moldura(f, a, b, s - w / 2 - 0.08, s + w / 2 + 0.08, h0 - 0.1, h0, 0.1, c("blanco"))
	return hq


# una arquivolta: el anillo de un arco de medio punto (centro s, arranque ha, radio r) de ancho e, que sale sal m del
# muro a -> b, con su intradós y su borde; y las jambas que bajan hasta h0
func archivolta(a: Vector2, b: Vector2, s: float, r: float, ha: float, h0: float, e: float, sal: float, col: Color, n := 10) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / L
	var o := Vector2(d.y, -d.x)
	var W := func(su: float, h: float, p: float) -> Vector3:
		return f.V(a.x + d.x * su + o.x * p, a.y + d.y * su + o.y * p, h)
	for i in n:
		var t0 := PI * i / n
		var t1 := PI * (i + 1) / n
		var c0 := Vector2(cos(t0), sin(t0))
		var c1 := Vector2(cos(t1), sin(t1))
		var i0 := Vector2(s, ha) + c0 * r
		var i1 := Vector2(s, ha) + c1 * r
		var e0 := Vector2(s, ha) + c0 * (r + e)
		var e1 := Vector2(s, ha) + c1 * (r + e)
		m.cara([W.call(i1.x, i1.y, sal), W.call(i0.x, i0.y, sal), W.call(e0.x, e0.y, sal), W.call(e1.x, e1.y, sal)], col, "liso", f.N(o.x, o.y))
		var cm := (c0 + c1) / 2
		m.cara([W.call(e1.x, e1.y, 0), W.call(e1.x, e1.y, sal), W.call(e0.x, e0.y, sal), W.call(e0.x, e0.y, 0)], col.darkened(0.06), "liso",
			f.N(d.x * cm.x, d.y * cm.x, cm.y))
		m.cara([W.call(i0.x, i0.y, 0), W.call(i0.x, i0.y, sal), W.call(i1.x, i1.y, sal), W.call(i1.x, i1.y, 0)], col.darkened(0.1), "liso",
			f.N(-d.x * cm.x, -d.y * cm.x, -cm.y))
	m.moldura(f, a, b, s - r - e, s - r, h0, ha, sal, col)
	m.moldura(f, a, b, s + r, s + r + e, h0, ha, sal, col)


# un vano rectangular (puerta) con hoja de madera al fondo y tableros
func puerta(a: Vector2, b: Vector2, s: float, w: float, h0: float, h1: float, prof: float, col_derrame: Color) -> PackedVector2Array:
	var hq := PackedVector2Array([Vector2(s - w / 2, h0), Vector2(s + w / 2, h0), Vector2(s + w / 2, h1), Vector2(s - w / 2, h1)])
	m.derrame(f, a, b, hq, prof, col_derrame, "liso", c("puerta"), "pintura")
	hojas(a, b, s, w, h0, h1, prof)
	return hq


# las dos hojas de una puerta y sus tableros (listones algo más oscuros), al fondo de un vano de prof m
func hojas(a: Vector2, b: Vector2, s: float, w: float, h0: float, h1: float, prof: float) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / L
	var o := Vector2(d.y, -d.x)
	var pa := a - o * (prof - 0.03)
	var pb := b - o * (prof - 0.03)
	var osc: Color = c("puerta").darkened(0.25)
	m.moldura(f, pa, pb, s - 0.03, s + 0.03, h0, h1, 0.03, osc, "pintura")
	for k in 3:
		var hk := h0 + 0.25 + (h1 - h0 - 0.5) * k / 3.0
		for sg in [-1.0, 1.0]:
			var cc: float = s + sg * w / 4
			m.moldura(f, pa, pb, cc - w / 4 + 0.15, cc + w / 4 - 0.15, hk + 0.08, hk + (h1 - h0 - 0.5) / 3.0 - 0.08, 0.02, osc, "pintura")


# ---------------------------------------------------------------- techos

# un techo de dos aguas con la cumbrera a lo largo de `eje` ("u" o "v"), sobre la caja (u0, v0)–(u1, v1): alero a h
# (que sale `alero` m, más abajo, por la pendiente; o [a un lado, al otro], y negativo: retirado, detrás de un pretil)
# y cumbrera a h + alto; vuela `vuelo` m sobre los extremos; con hastial, un triángulo de ese color (y material) en
# cada extremo
func dos_aguas(eje: String, u0: float, v0: float, u1: float, v1: float, h: float, alto: float, o := {}) -> void:
	var av := eje == "v"  # la cumbrera corre a lo largo de v, los faldones bajan hacia -u y +u
	var t0 := u0 if av else v0  # a través
	var t1 := u1 if av else v1
	var l0 := v0 if av else u0  # a lo largo
	var l1 := v1 if av else u1
	var V := func(t: float, l: float, hh: float) -> Vector3: return f.V(t, l, hh) if av else f.V(l, t, hh)
	var N := func(nt: float, nl: float, ny: float) -> Vector3: return f.N(nt, nl, ny) if av else f.N(nl, nt, ny)
	var al: Variant = o.get("alero", 0.5)
	var vu: float = o.get("vuelo", 0.3)
	var col := c(o.get("color", "teja"))
	var mat: String = o.get("mat", "teja")
	var tm := (t0 + t1) / 2
	for sg in [-1.0, 1.0]:
		var e: float = (al[0] if sg < 0 else al[1]) if al is Array else al
		var te := (t0 - e) if sg < 0 else (t1 + e)
		var he := h - alto * e / ((t1 - t0) / 2)
		m.cara([V.call(te, l0 - vu, he), V.call(te, l1 + vu, he), V.call(tm, l1 + vu, h + alto), V.call(tm, l0 - vu, h + alto)], col, mat, N.call(sg * alto, 0, (t1 - t0) / 2))
	if o.get("cumbrera", "teja_cum") != null:
		var cc := c(o.get("cumbrera", "teja_cum"))
		if av:
			m.caja(f, tm - 0.18, l0 - vu, tm + 0.18, l1 + vu, h + alto - 0.05, h + alto + 0.18, cc, mat)
		else:
			m.caja(f, l0 - vu, tm - 0.18, l1 + vu, tm + 0.18, h + alto - 0.05, h + alto + 0.18, cc, mat)
	if o.get("hastial", "ladrillo") != null:
		for l in [l0, l1]:
			var sl := -1.0 if l == l0 else 1.0
			m.cara([V.call(t0, l, h), V.call(t1, l, h), V.call(tm, l, h + alto)], c(o.get("hastial", "ladrillo")), o.get("hastial_mat", "ladrillo"), N.call(0, sl, 0))


# un techo de perfil repetido a lo largo de `eje`: `n` tramos iguales, cada uno un faldón de facetas que sube por
# `faldon` [[d, h], …] (d m desde el comienzo del tramo, h sobre la base del marco) hasta una linterna plana
# (`linterna` [ancho, h], al final del tramo) y baja de golpe en un frente vertical hasta el alto del muro (`frente`:
# su color y, con «ventanas» [paso, ancho, h0, h1], una fila de ellas). Las facetas van en los `colores`, alternados;
# la linterna, en `plano`, con sus `lucernarios` [inicio, paso, ancho, d0, d1] (franjas de vidrio de ancho m cada
# paso m, de d0 a d1 m antes del fin del tramo); los costados se cierran con `costado`. La nave del Mercado Central:
# tres tramos de faldón curvo hasta una linterna, con el frente vidriado al norte
func perfil(eje: String, u0: float, v0: float, u1: float, v1: float, h: float, o: Dictionary) -> void:
	var av := eje == "v"
	var al := float(o.get("alero", 0.3))
	var t0 := (u0 if av else v0) - al
	var t1 := (u1 if av else v1) + al
	var l0 := v0 if av else u0
	var l1 := v1 if av else u1
	var V := func(t: float, l: float, hh: float) -> Vector3: return f.V(t, l, hh) if av else f.V(l, t, hh)
	var N := func(nt: float, nl: float, ny: float) -> Vector3: return f.N(nt, nl, ny) if av else f.N(nl, nt, ny)
	var n := int(o.get("n", 1))
	var largo := (l1 - l0) / n
	var cols: Array = o.get("colores", ["techo", "techo"])
	var mat: String = o.get("mat", "metal")
	var fr: Dictionary = o.get("frente", {})
	var lin: Array = o["linterna"]
	for k in n:
		var la := l0 + k * largo
		var lb := la + largo
		var pts := []
		for q in o["faldon"]:
			pts.append(Vector2(la + q[0], q[1]))
		pts.append(Vector2(lb - lin[0], lin[1]))
		pts.append(Vector2(lb, lin[1]))
		for i in pts.size() - 1:
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[i + 1]
			var plana := absf(q.y - p.y) < 0.01
			var col := c(o.get("plano", cols[0])) if plana else c(cols[i % cols.size()])
			m.cara([V.call(t0, p.x, p.y), V.call(t1, p.x, p.y), V.call(t1, q.x, q.y), V.call(t0, q.x, q.y)], col, mat, N.call(0, -(q.y - p.y), q.x - p.x))
		if o.has("lucernarios"):
			var lu: Array = o["lucernarios"]
			var t := t0 + al + float(lu[0])
			while t + lu[2] <= t1 - al - 0.3:
				m.cara([V.call(t, lb - lu[3], lin[1] + 0.03), V.call(t + lu[2], lb - lu[3], lin[1] + 0.03), V.call(t + lu[2], lb - lu[4], lin[1] + 0.03),
					V.call(t, lb - lu[4], lin[1] + 0.03)], c("vidrio"), "vidrio", Vector3.UP)
				t += lu[1]
		# el frente: de la linterna hasta el alto del muro, mirando hacia donde avanza el eje
		var fa := Vector2(t1, lb) if av else Vector2(lb, t0)
		var fb := Vector2(t0, lb) if av else Vector2(lb, t1)
		var huecos := []
		if fr.has("ventanas"):
			var vn: Array = fr["ventanas"]
			var s: float = al + vn[0] / 2.0
			while s + vn[1] / 2.0 < fa.distance_to(fb) - al:
				var hq := PackedVector2Array([Vector2(s - vn[1] / 2.0, vn[2]), Vector2(s + vn[1] / 2.0, vn[2]),
					Vector2(s + vn[1] / 2.0, vn[3]), Vector2(s - vn[1] / 2.0, vn[3])])
				m.derrame(f, fa, fb, hq, 0.1, c(fr.get("color", "blanco")).darkened(0.1), "liso", c("vidrio"), "vidrio")
				huecos.append(hq)
				s += vn[0]
		m.muro_vanos(f, fa, fb, h, lin[1], huecos, c(fr.get("color", "blanco")), fr.get("mat", "liso"))
		# los costados: el perfil cerrado hasta el alto del muro, en el plano de cada muro
		if o.has("costado"):
			for sg in [-1.0, 1.0]:
				var tt := (t0 + al) if sg < 0 else (t1 - al)
				var lado := []
				for p in pts:
					lado.append(V.call(tt, p.x, p.y))
				lado.append(V.call(tt, lb, h))
				if pts[0].y > h + 0.001:
					lado.append(V.call(tt, la, h))
				m.cara(lado, c(o["costado"]), "liso", N.call(sg, 0, 0))


# ---------------------------------------------------------------- de la ficha

static func poligono(p: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if p.has("planta"):
		for q in p["planta"]:
			out.append(Vector2(q[0], q[1]))
	else:
		var k: Array = p["caja"]
		out = PackedVector2Array([Vector2(k[0], k[1]), Vector2(k[2], k[1]), Vector2(k[2], k[3]), Vector2(k[0], k[3])])
	return out


static func caja_de(q: PackedVector2Array) -> Rect2:
	var r := Rect2(q[0], Vector2.ZERO)
	for p in q:
		r = r.expand(p)
	return r


# una pieza «suelo»: un polígono plano a la altura h
func suelo(p: Dictionary) -> void:
	m.piso(f, poligono(p), p["h"], c(p.get("color", "techo")), p.get("mat", "liso"))


# una pieza «cuerpo»: los muros de su planta de h[0] a h[1], cada lado según `lados` («-»: sin muro, donde se apoya
# en otro cuerpo; «liso»; o el nombre de una plantilla de fachada, sola o en {fachada, saltar: [[s0, s1], …], alto}),
# y su techo
func cuerpo(p: Dictionary) -> void:
	var q := poligono(p)
	var h0: float = p["h"][0]
	var h1: float = p["h"][1]
	var col := c(p.get("muro", "blanco"))
	var mat: String = p.get("mat", "liso")
	var lados: Array = p.get("lados", [])
	for i in q.size():
		var l: Variant = lados[i] if i < lados.size() else "liso"
		var o: Dictionary = l if l is Dictionary else {"fachada": l}
		var nombre: String = o["fachada"]
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		if nombre == "-":
			continue
		elif nombre == "liso":
			m.muro(f, a, b, h0, o.get("alto", h1), col, mat)
		else:
			fachada(a, b, h0, h1, col, mat, plantillas[nombre], o)
	var t: Variant = p.get("techo", {"tipo": "plano"})
	if t != null:
		techo(t, q, h1)


func techo(t: Dictionary, q: PackedVector2Array, h: float) -> void:
	var r := caja_de(q).grow(-float(t.get("adentro", 0.0)))
	h += float(t.get("sobre", 0.0))
	match t.get("tipo", "plano"):
		"plano":
			m.piso(f, q, h, c(t.get("color", "techo")), t.get("mat", "hormigon"))
		"dos_aguas":
			dos_aguas(t.get("eje", "v"), r.position.x, r.position.y, r.end.x, r.end.y, h, t["alto"], t)
		"azotea":  # detrás de un pretil (la Torre Talca): su sección, al final
			azotea(t, q, h)
		"perfil":
			perfil(t.get("eje", "v"), r.position.x, r.position.y, r.end.x, r.end.y, h - float(t.get("sobre", 0.0)), t)
		"cuatro_aguas":
			cuatro_aguas(r.position.x, r.position.y, r.end.x, r.end.y, h, t["alto"], t)


# una banda horizontal (zócalo, faja, cornisa) de z0 a z1 a lo largo de a -> b, que sale sal m y se corta en los
# vanos que cruza
func banda(a: Vector2, b: Vector2, z0: float, z1: float, sal: float, col: Color, huecos: Array, mat := "liso") -> void:
	var L := a.distance_to(b)
	var tramos := [[0.0, L]]
	for hq in huecos:
		var r := caja_de(hq)
		if r.end.y <= z0 + 0.01 or r.position.y >= z1 - 0.01:
			continue
		var nuevos := []
		for t in tramos:
			if r.end.x <= t[0] or r.position.x >= t[1]:
				nuevos.append(t)
				continue
			if r.position.x > t[0]:
				nuevos.append([t[0], r.position.x])
			if r.end.x < t[1]:
				nuevos.append([r.end.x, t[1]])
		tramos = nuevos
	for t in tramos:
		if t[1] - t[0] > 0.05:
			m.moldura(f, a, b, t[0], t[1], z0, z1, sal, col, mat)


# la fachada de un lado a -> b de un cuerpo, de h0 a h1 (o al `alto` de la plantilla: un pretil sobre el alero), según
# la plantilla T: bahías de ~`bahia` m (o `n`), en cada una los `vanos` (cada uno {tipo, w, h: [z0, z1], arco, en:
# «cada» bahía, «centro» del lado o [corrimientos desde el centro]}), `zocalo` [alto, color], `bandas` [[z0, z1, sal,
# color], …], `pilastras` {w, sal, color, h} en cada eje (o `en`: a esos metros del centro), `cornisa` {h, sal, color,
# denticulos} y `remate` [[medio ancho, z0, z1], …] (un ático escalonado al medio). Si su `alto` pasa el del cuerpo, lo
# que sobra es un pretil de `grueso` m. `saltar` deja sin vanos ni pilastras los tramos de s que tapa otro cuerpo (un
# pabellón); un vano de arco con `arquivolta` lleva su anillo blanco de ese ancho
func fachada(a: Vector2, b: Vector2, h0: float, h1: float, col: Color, mat: String, T: Dictionary, o := {}) -> void:
	if T.has("pisos"):  # una fachada por pisos (la Torre Talca): su sección, al final
		fachada_pisos(a, b, h0, h1, c(T["color"]) if T.has("color") else col, T.get("mat", mat), T)
		return
	var L := a.distance_to(b)
	var top: float = T.get("alto", h1)
	if T.has("color"):
		col = c(T["color"])
	mat = T.get("mat", mat)
	if T.has("muro_cortina"):  # una fachada entera de vidrio (el Gobierno Regional): partes de las fachadas de la plaza
		muro_cortina(a, b, top, int(T["muro_cortina"]["pisos"]), T["muro_cortina"].get("hg", 5.0))
		return
	var nb: int = int(T["n"]) if T.has("n") else maxi(1, roundi(L / float(T.get("bahia", L))))
	var bw := L / nb
	var saltar: Array = o.get("saltar", [])
	var fuera := func(s: float) -> bool:
		for r in saltar:
			if s > r[0] and s < r[1]:
				return true
		return false
	var huecos := []
	for v in T.get("vanos", []):
		var en: Variant = v.get("en", "cada")
		var ss := []
		if en is Array:
			for dd in en:
				ss.append(L / 2 + dd)
		elif en == "centro":
			ss.append(L / 2)
		else:
			for k in nb:
				ss.append((k + 0.5) * bw)
		for s in ss:
			if not fuera.call(s) and s - v["w"] / 2.0 > 0.05 and s + v["w"] / 2.0 < L - 0.05:
				huecos.append(vano(a, b, v, s, col))
	if T.has("bajo"):  # el muro en dos colores (las Escuelas Concentradas): su sección, al final
		muro_bajo(a, b, h0, minf(h1, top), huecos, col, mat, T["bajo"])
	else:
		m.muro_vanos(f, a, b, h0, minf(h1, top), huecos, col, mat)
	panos(a, b, T, huecos)
	if top > h1:  # el pretil: sobre el alero, con su grueso, su cara de atrás y su canto
		m.moldura(f, a, b, 0.0, L, h1, top, 0.0, col, mat, -float(T.get("grueso", 0.3)))
	var era := m.solido
	m.solido = false
	if T.has("zocalo"):
		var z: Array = T["zocalo"]
		banda(a, b, h0, z[0], 0.05, c(z[1]), huecos, z[2] if z.size() > 2 else "liso")
	for bd in T.get("bandas", []):
		banda(a, b, bd[0], bd[1], bd[2], c(bd[3]), huecos)
	if T.has("pilastras"):
		var pl: Dictionary = T["pilastras"]
		var hw: float = pl.get("w", 0.6) / 2.0
		var ejes := []
		if pl.has("en"):  # a tantos metros del centro del lado
			for dd in pl["en"]:
				ejes.append(L / 2 + dd)
		else:
			for k in nb + 1:
				ejes.append(k * bw)
		for s in ejes:
			if fuera.call(s):
				continue
			m.moldura(f, a, b, maxf(0.0, s - hw), minf(L, s + hw), pl["h"][0], pl["h"][1], pl.get("sal", 0.12), c(pl.get("color", "blanco")))
	if T.has("cornisa"):
		var cn: Dictionary = T["cornisa"]
		var cc := c(cn.get("color", "blanco"))
		m.moldura(f, a, b, -0.05, L + 0.05, cn["h"][0], cn["h"][1], cn.get("sal", 0.3), cc)
		if cn.has("denticulos"):  # dados bajo la cornisa, cada `denticulos` m
			var s := 0.2
			while s < L - 0.2:
				m.moldura(f, a, b, s, s + 0.18, cn["h"][0] - 0.2, cn["h"][0], cn.get("sal", 0.3) * 0.55, cc.darkened(0.05))
				s += cn["denticulos"]
	for r in T.get("remate", []):
		m.moldura(f, a, b, L / 2 - r[0], L / 2 + r[0], r[1], r[2], 0.1, c(r[3] if r.size() > 3 else "blanco"), "liso", -0.7)
	adornos(a, b, T, nb, bw, fuera, col)
	m.solido = era


# un vano de la ficha en s, y lo que lleva dentro; devuelve su hueco para muro_vanos()
#   ventana   vidrio al fondo con parteluces (nv, nh) y alféizar; con abanico: n, los radios del medio punto
#   puerta    dos hojas con tableros; con arco, un montante con su abanico encima
#   cortina   la cortina metálica de un local, bajada; con arco, un tímpano con abanico encima
#   reja      una reja de fierro de dos hojas, con su friso y su abanico (el portón de 1890 del Mercado)
#   persiana  una celosía de tablillas; hueco: un vano oscuro
func vano(a: Vector2, b: Vector2, v: Dictionary, s: float, muro: Color) -> PackedVector2Array:
	var w: float = v["w"]
	var z0: float = v["h"][0]
	var z1: float = v["h"][1]
	var arco: bool = v.get("arco", false)
	var ha := z1 - w / 2 if arco else z1  # el arranque del arco
	var hq := Malla.arco(s, w, z0, ha, -1.0, 10) if arco else PackedVector2Array([Vector2(s - w / 2, z0),
		Vector2(s + w / 2, z0), Vector2(s + w / 2, z1), Vector2(s - w / 2, z1)])
	var prof: float = v.get("prof", 0.25)
	var derr: Color = c(v["derrame"]) if v.has("derrame") else muro.darkened(0.07)
	var d := (b - a).normalized()
	var o := Vector2(d.y, -d.x)
	var pa := a - o * (prof - 0.02)  # el plano de lo que va delante del fondo
	var pb := b - o * (prof - 0.02)
	var fierro := c(v.get("color", "fierro"))
	var era := m.solido
	match v["tipo"]:
		"ventana":
			m.derrame(f, a, b, hq, prof, derr, "liso", c(v.get("vidrio", "vidrio")), "vidrio")
			m.solido = false
			var marco := c(v.get("marco", "blanco"))
			var nv := int(v.get("nv", 1))
			for i in range(1, nv + 1):
				var si := s - w / 2 + w * i / (nv + 1)
				m.panel(f, pa, pb, si - 0.03, si + 0.03, z0, ha + (sqrt(maxf(0.0, (w / 2) ** 2 - (si - s) ** 2)) if arco else 0.0), 0.0, marco, "pintura")
			for j in range(1, int(v.get("nh", 1)) + 1):
				var hj := z0 + (ha - z0) * j / (int(v.get("nh", 1)) + 1)
				m.panel(f, pa, pb, s - w / 2, s + w / 2, hj - 0.03, hj + 0.03, 0.0, marco, "pintura")
			if arco:
				m.panel(f, pa, pb, s - w / 2, s + w / 2, ha - 0.04, ha + 0.04, 0.0, marco, "pintura")
				abanico(pa, pb, s, ha, w / 2, int(v.get("abanico", 0)), marco)
			m.moldura(f, a, b, s - w / 2 - 0.08, s + w / 2 + 0.08, z0 - 0.1, z0, 0.1, c("blanco"))
		"puerta":
			m.derrame(f, a, b, hq, prof, derr, "liso", c("puerta"), "pintura")
			m.solido = false
			hojas(a, b, s, w, z0, ha, prof)
			if arco:
				m.panel(f, pa, pb, s - w / 2, s + w / 2, ha - 0.08, ha + 0.08, 0.005, c("puerta").darkened(0.3), "pintura")
				abanico(pa, pb, s, ha, w / 2, int(v.get("abanico", 5)), c("puerta").darkened(0.3))
		"cortina":
			var cc := c(v.get("color", "cortina"))
			m.derrame(f, a, b, hq, prof, derr, "liso", cc, "metal")
			m.solido = false
			var zc := ha - (0.9 if arco else 0.0)  # bajo el tímpano de un arco
			var h := zc - 0.2
			while h > z0 + 0.15:  # los pliegues
				m.panel(f, pa, pb, s - w / 2 + 0.02, s + w / 2 - 0.02, h, h + 0.04, 0.0, cc.darkened(0.25), "metal")
				h -= 0.3
			m.panel(f, pa, pb, s - w / 2 + 0.02, s + w / 2 - 0.02, z0, z0 + 0.08, 0.004, cc.darkened(0.5), "metal")
			if arco:  # el tímpano: un paño del muro con el abanico en relieve
				m.panel(f, pa, pb, s - w / 2, s + w / 2, zc, ha + 0.0, 0.004, muro.darkened(0.03))
				lleno(pa, pb, s, ha, w / 2, 0.004, muro.darkened(0.03))
				m.panel(f, pa, pb, s - w / 2, s + w / 2, ha - 0.06, ha + 0.06, 0.012, muro.lightened(0.04))
				abanico(pa, pb, s, ha, w / 2, int(v.get("abanico", 7)), muro.lightened(0.04), 0.012, 0.05)
		"reja":
			m.derrame(f, a, b, hq, prof, derr, "liso", c("oscuro"), "pintura")
			m.solido = false
			var x := s - w / 2 + 0.09
			while x < s + w / 2 - 0.04:  # los barrotes, hasta el friso
				m.panel(f, pa, pb, x - 0.018, x + 0.018, z0, ha - 0.5, 0.0, fierro, "metal")
				x += 0.18
			for hh in [z0 + 0.12, z0 + (ha - 0.5 - z0) * 0.5, ha - 0.5]:
				m.panel(f, pa, pb, s - w / 2, s + w / 2, hh - 0.05, hh + 0.05, 0.004, fierro, "metal")
			m.panel(f, pa, pb, s - 0.06, s + 0.06, z0, ha - 0.5, 0.006, fierro, "metal")  # el batiente de las dos hojas
			# el friso bajo el medio punto: dos pletinas y dados entre ellas
			for hh in [ha - 0.5, ha]:
				m.panel(f, pa, pb, s - w / 2, s + w / 2, hh - 0.06, hh + 0.06, 0.008, fierro, "metal")
			x = s - w / 2 + 0.2
			while x < s + w / 2 - 0.1:
				m.panel(f, pa, pb, x - 0.07, x + 0.07, ha - 0.36, ha - 0.14, 0.008, fierro, "metal")
				x += 0.4
			if arco:
				abanico(pa, pb, s, ha, w / 2, int(v.get("abanico", 11)), fierro, 0.008, 0.035, 2)
		"persiana":
			var cc := c(v.get("color", "cortina"))
			m.derrame(f, a, b, hq, minf(prof, 0.12), derr, "liso", cc.darkened(0.45), "metal")
			m.solido = false
			var h := z0 + 0.06
			while h < z1 - 0.05:
				m.panel(f, a - o * 0.05, b - o * 0.05, s - w / 2, s + w / 2, h, h + 0.07, 0.0, cc, "metal")
				h += 0.14
		"vitrina":  # el vidrio de un local, la puerta a la derecha («der») o a la izquierda, la caja de la cortina
			vitrina(a, b, hq, s - w / 2, s + w / 2, z1, z1 + 0.15, s + w / 2 - 1.1 if v.get("puerta", "der") == "der" else s - w / 2 + 0.1, z0)
		_:  # hueco
			m.derrame(f, a, b, hq, prof, derr, "liso", c(v.get("fondo", "oscuro")), "pintura")
	m.solido = false
	adornos_vano(a, b, v, s, w, z0, z1, muro)
	if arco and v.has("arquivolta"):  # el anillo blanco del arco y sus jambas, de ese ancho
		archivolta(a, b, s, w / 2, ha, z0, v["arquivolta"], 0.08, c("blanco"))
	m.solido = era
	return hq


# el medio punto lleno de un arco (centro s, arranque ha, radio r) como un paño a `sal` m del plano a -> b
func lleno(a: Vector2, b: Vector2, s: float, ha: float, r: float, sal: float, col: Color, mat := "liso") -> void:
	var d := (b - a).normalized()
	var o := Vector2(d.y, -d.x)
	var W := func(su: float, h: float) -> Vector3: return f.V(a.x + d.x * su + o.x * sal, a.y + d.y * su + o.y * sal, h)
	var p := []
	for i in 11:
		var t := PI * i / 10.0
		p.append(W.call(s + r * cos(t), ha + r * sin(t)))
	m.cara(p, col, mat, f.N(o.x, o.y))


# el abanico de un medio punto: n radios desde el centro (s, ha) hasta casi el radio r, y `aros` arcos concéntricos,
# como pletinas de ancho e en el plano a -> b (a sal m de él)
func abanico(a: Vector2, b: Vector2, s: float, ha: float, r: float, n: int, col: Color, sal := 0.0, e := 0.03, aros := 1, mat := "metal") -> void:
	if n <= 0:
		return
	var d := (b - a).normalized()
	var o := Vector2(d.y, -d.x)
	var W := func(su: float, h: float) -> Vector3: return f.V(a.x + d.x * su + o.x * sal, a.y + d.y * su + o.y * sal, h)
	var nn := f.N(o.x, o.y)
	var r0 := r * 0.22
	for i in range(1, n + 1):
		var t := PI * i / (n + 1)
		var dir := Vector2(cos(t), sin(t))
		var lat := Vector2(-dir.y, dir.x) * e
		var p0 := Vector2(s, ha) + dir * r0
		var p1 := Vector2(s, ha) + dir * (r - 0.03)
		m.cara([W.call(p0.x - lat.x, p0.y - lat.y), W.call(p0.x + lat.x, p0.y + lat.y), W.call(p1.x + lat.x, p1.y + lat.y), W.call(p1.x - lat.x, p1.y - lat.y)], col, mat, nn)
	for k in aros:
		var rk := r0 if k == 0 else r * 0.62
		for i in 10:
			var t0 := PI * i / 10.0
			var t1 := PI * (i + 1) / 10.0
			var q0 := Vector2(cos(t0), sin(t0))
			var q1 := Vector2(cos(t1), sin(t1))
			m.cara([W.call(s + q0.x * (rk - e), ha + q0.y * (rk - e)), W.call(s + q0.x * (rk + e), ha + q0.y * (rk + e)),
				W.call(s + q1.x * (rk + e), ha + q1.y * (rk + e)), W.call(s + q1.x * (rk - e), ha + q1.y * (rk - e))], col, mat, nn)


# ---------------------------------------------------------------- las partes de las fachadas de la plaza
# (de modelos/fachadas.gd, noviembre de 2026: las dibujan las fachadas de cerca de las calles de la plaza y las nombra
# una ficha). Lo que tiene azar (el lado de la puerta de una vitrina, el aire acondicionado de una ventana, el color de
# un letrero) lo decide quien llama: estas partes no sacan números. Los colores fijos son los de las fotos del centro.

var nodo: Node3D = null  # donde van los rótulos (Label3D): el modelo que dibuja


# lo que una ficha nombra en un vano (además de su tipo; vitrina es uno): `reja` (true: el enrejado de la ventana
# colonial sobre el vano) y `balcon` (cuánto sale un balcón de fierro con su losa al pie del vano)
func adornos_vano(a: Vector2, b: Vector2, v: Dictionary, s: float, w: float, z0: float, z1: float, muro: Color) -> void:
	if v.get("reja", false):
		enrejado(a, b, s - w / 2, s + w / 2, z0, z1)
	if v.has("balcon"):
		balcon(a, b, s - w / 2 - 0.25, s + w / 2 + 0.25, z0, v["balcon"], muro.lightened(0.07))


# lo que una plantilla de fachada nombra además de sus vanos y molduras (s corre desde a; las alturas, del marco):
#   toldos       {h, color, rayado}: un toldo sobre cada bahía, colgado a h
#   letreros     [{texto, fondo, letra, h: [z0, z1], s: [s0, s1]}]: un tablero de color que sale 10 cm, con su texto
#                (sin s, a lo largo del lado; sin texto, una franja clara al medio, que de lejos se lee como uno)
#   rotulos      [{texto, h, alto, color, s, sal}]: letras sueltas sobre el muro (el nombre en un friso)
#   balaustrada  {h: [h0, h1], color}: la de un pretil, con un dado en cada eje de bahía
#   muro_cortina {pisos, hg} (en fachada(): todo el lado de vidrio, sin vanos ni molduras)
func adornos(a: Vector2, b: Vector2, T: Dictionary, nb: int, bw: float, fuera: Callable, muro: Color) -> void:
	var L := a.distance_to(b)
	if T.has("toldos"):
		var td: Dictionary = T["toldos"]
		for k in nb:
			if not fuera.call((k + 0.5) * bw):
				toldo(a, b, k * bw + 0.4, (k + 1) * bw - 0.4, td["h"], c(td.get("color", "7a2e26")), td.get("rayado", false))
	for lt in T.get("letreros", []):
		var sr: Array = lt.get("s", [0.25, L - 0.25])
		var fondo := c(lt.get("fondo", "blanco"))
		m.moldura(f, a, b, sr[0], sr[1], lt["h"][0], lt["h"][1], 0.1, fondo, "pintura")
		if lt.get("texto", "") != "":
			rotulo(a, b, (sr[0] + sr[1]) / 2, (lt["h"][0] + lt["h"][1]) / 2, 0.11, lt["texto"], c(lt.get("letra", "oscuro")), lt.get("alto", 0.42))
		else:
			var clara := fondo.lightened(0.55) if fondo.get_luminance() < 0.5 else fondo.darkened(0.6)
			var zm: float = (lt["h"][0] + lt["h"][1]) / 2
			m.panel(f, a, b, sr[0] + (sr[1] - sr[0]) * 0.2, sr[1] - (sr[1] - sr[0]) * 0.2, zm - 0.08, zm + 0.08, 0.105, clara, "pintura")
	for r in T.get("rotulos", []):
		rotulo(a, b, L / 2 + r.get("s", 0.0), r["h"], r.get("sal", 0.06), r["texto"], c(r.get("color", "oscuro")), r.get("alto", 0.4))
	if T.has("balaustrada"):
		var bl: Dictionary = T["balaustrada"]
		balaustrada(a, b, bl["h"][0], bl["h"][1], nb, bw, c(bl["color"]) if bl.has("color") else muro)


# una ventana hundida de fachada: derrame de prof m, vidrio, marco con un montante y un travesaño, alféizar; con aire,
# un equipo de aire acondicionado en el alféizar (las fotos de los Servicios Públicos y la Municipalidad los tienen)
func ventana_marco(a: Vector2, b: Vector2, hq: PackedVector2Array, s: float, w: float, h0: float, h1: float,
		marco: Color, vidrio: Color, prof := 0.2, aire := false) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / L
	var o := Vector2(d.y, -d.x)
	m.derrame(f, a, b, hq, prof, Color(0.8, 0.78, 0.74), "liso", vidrio, "vidrio")
	# el marco y los montantes: paneles planos 1 cm delante del vidrio (una moldura por listón costaría 12 triángulos)
	var pa := a - o * prof
	var pb := b - o * prof
	var t := 0.06
	var ht := h0 + (h1 - h0) * 0.7
	for r in [[s - w / 2, s + w / 2, h0, h0 + t], [s - w / 2, s + w / 2, h1 - t, h1], [s - w / 2, s - w / 2 + t, h0, h1],
			[s + w / 2 - t, s + w / 2, h0, h1], [s - 0.025, s + 0.025, h0, h1], [s - w / 2, s + w / 2, ht - 0.025, ht + 0.025]]:
		m.panel(f, pa, pb, r[0], r[1], r[2], r[3], 0.012, marco, "pintura")
	m.moldura(f, a, b, s - w / 2 - 0.08, s + w / 2 + 0.08, h0 - 0.08, h0, 0.12, Color(0.85, 0.84, 0.8))
	if aire:
		m.moldura(f, a, b, s + w / 2 - 0.65, s + w / 2 - 0.05, h0 + 0.05, h0 + 0.45, 0.45, Color(0.88, 0.88, 0.86), "metal")


# una vitrina de local: el vidrio al fondo de un derrame de 0,25 m (hq), de x0 a x1 y de z0 (0,2 m) a z1, la puerta
# desde pu (1 m de ancho), y la caja de la cortina enrollada de z1 a zc
func vitrina(a: Vector2, b: Vector2, hq: PackedVector2Array, x0: float, x1: float, z1: float, zc: float, pu: float, z0 := 0.2) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / L
	var o := Vector2(d.y, -d.x)
	var era := m.solido
	m.derrame(f, a, b, hq, 0.25, Color(0.3, 0.31, 0.32), "metal", Color("324049"), "vidrio")
	m.solido = false
	var pa := a - o * 0.25
	var pb := b - o * 0.25
	var mt := Color(0.25, 0.26, 0.27)
	var dz := z0 - 0.2  # 0 en la plaza: las alturas de antes, sin otra cuenta
	for r in [[x0, x1, z0, 0.32 + dz], [pu, pu + 0.06, z0, z1], [pu + 0.94, pu + 1.0, z0, z1], [pu, pu + 1.0, 2.25 + dz, 2.31 + dz]]:
		m.panel(f, pa, pb, r[0], r[1], r[2], r[3], 0.012, mt, "metal")
	m.moldura(f, a, b, x0 - 0.05, x1 + 0.05, z1, zc, 0.18, Color(0.55, 0.56, 0.56), "metal")
	m.solido = era


# la cortina metálica de un local, bajada de z1 a z0 delante del vidrio: un paño gris con sus pliegues y la barra de abajo
func cortina_metalica(a: Vector2, b: Vector2, x0: float, x1: float, z0: float, z1: float) -> void:
	var cc := Color(0.62, 0.63, 0.63)
	m.panel(f, a, b, x0 + 0.02, x1 - 0.02, z0, z1, 0.0, cc, "metal")
	var h := z1 - 0.3
	while h > z0 + 0.2:
		m.panel(f, a, b, x0 + 0.02, x1 - 0.02, h, h + 0.04, 0.008, cc.darkened(0.25), "metal")
		h -= 0.45
	m.panel(f, a, b, x0 + 0.02, x1 - 0.02, z0, z0 + 0.08, 0.012, Color(0.3, 0.31, 0.32), "metal")


# un balcón de fierro: la losa bajo h, que sale sal m, el pasamanos y barrotes cada 16 cm al frente y a los lados
func balcon(a: Vector2, b: Vector2, s0: float, s1: float, h: float, sal: float, losa: Color) -> void:
	var cc := Color(0.17, 0.18, 0.19)
	m.moldura(f, a, b, s0, s1, h - 0.16, h, sal, losa)
	m.moldura(f, a, b, s0, s1, h + 0.92, h + 0.97, sal, cc, "metal", sal - 0.05)
	m.moldura(f, a, b, s0, s1, h + 0.05, h + 0.09, sal - 0.01, cc, "metal", sal - 0.04)
	var x := s0 + 0.08
	while x < s1 - 0.04:
		m.panel(f, a, b, x - 0.02, x + 0.02, h, h + 0.92, sal - 0.025, cc, "metal")
		x += 0.16
	var d := (b - a).normalized()
	var o := Vector2(d.y, -d.x)
	for e in [[s0 + 0.025, -1.0], [s1 - 0.025, 1.0]]:
		var a2: Vector2 = a + d * e[0]
		var b2: Vector2 = a2 + o * sal
		var sg: float = e[1]
		m.moldura(f, a2, b2, 0.0, sal, h + 0.92, h + 0.97, 0.025, cc, "metal", -0.025)
		var y := 0.12
		while y < sal - 0.03:
			if sg > 0:
				m.panel(f, b2, a2, sal - y - 0.02, sal - y + 0.02, h, h + 0.92, 0.026, cc, "metal")
			else:
				m.panel(f, a2, b2, y - 0.02, y + 0.02, h, h + 0.92, 0.026, cc, "metal")
			y += 0.16


# una baranda de fierro (pasamanos y barrotes) delante de un muro, a sal m, de s0 a s1 desde h
func baranda(a: Vector2, b: Vector2, s0: float, s1: float, h: float, sal: float) -> void:
	var cc := Color(0.2, 0.21, 0.22)
	m.moldura(f, a, b, s0, s1, h + 0.95, h + 1.0, sal, cc, "metal", sal - 0.05)
	# los barrotes, como un panel oscuro a cada lado (de cerca se lee como fierro; 4 triángulos en vez de cientos)
	m.panel(f, a, b, s0, s1, h, h + 0.95, sal - 0.02, cc.lightened(0.05), "metal")
	var L := a.distance_to(b)
	var d := (b - a) / L
	var o := Vector2(d.y, -d.x)
	m.panel(f, b + o * (sal - 0.03) * 2, a + o * (sal - 0.03) * 2, L - s1, L - s0, h, h + 0.95, -(sal - 0.03), cc, "metal")


# el enrejado de una ventana (la casa colonial de 1 Poniente, foto 00 de la catedral): barrotes cada 16 cm y
# travesaños cada 55 cm, 6 cm delante del muro
func enrejado(a: Vector2, b: Vector2, s0: float, s1: float, h0: float, h1: float) -> void:
	var cc := Color(0.95, 0.95, 0.93)
	var s: float = s0
	while s <= s1 + 0.01:
		m.moldura(f, a, b, s - 0.015, s + 0.015, h0, h1, 0.06, cc, "metal", 0.03)
		s += 0.16
	var h := h0 + 0.3
	while h < h1:
		m.moldura(f, a, b, s0, s1, h - 0.015, h + 0.015, 0.06, cc, "metal", 0.03)
		h += 0.55


# una balaustrada de pretil (la Intendencia): dados en cada eje de las nb bahías de bw m, pasamanos y balaustres (paños
# claros sobre un fondo en sombra; de cerca se leen como balaustres, con 2 triángulos cada uno)
func balaustrada(a: Vector2, b: Vector2, h0: float, h1: float, nb: int, bw: float, col: Color) -> void:
	var L := a.distance_to(b)
	m.panel(f, a, b, 0.0, L, h0, h1 - 0.12, 0.004, col.darkened(0.35))
	for j in range(0, nb + 1):
		var s: float = clampf(j * bw, 0.3, L - 0.3)
		m.moldura(f, a, b, s - 0.3, s + 0.3, h0, h1 + 0.1, 0.12, col.lightened(0.06))
		if j == nb:
			break
		var x := s + 0.5
		while x < (j + 1) * bw - 0.5:
			m.panel(f, a, b, x - 0.07, x + 0.07, h0 + 0.05, h1 - 0.17, 0.05, col.lightened(0.04))
			x += 0.3
	m.moldura(f, a, b, 0.0, L, h1 - 0.17, h1, 0.12, col.lightened(0.06))


# una junta (banda plana de h0 a h1, a sal m del muro a -> b) que se corta 5 cm antes de cada vano que cruza: las
# juntas de un almohadillado o de un zócalo de piedra
func junta(a: Vector2, b: Vector2, h0: float, h1: float, sal: float, col: Color, huecos: Array) -> void:
	var L := a.distance_to(b)
	var tramos := [[0.0, L]]
	for hq in huecos:
		var s0 := INF
		var s1 := -INF
		var z0 := INF
		var z1 := -INF
		for p in hq:
			s0 = min(s0, p.x); s1 = max(s1, p.x); z0 = min(z0, p.y); z1 = max(z1, p.y)
		if z1 < h0 or z0 > h1:
			continue
		var nuevos := []
		for t in tramos:
			if s1 <= t[0] or s0 >= t[1]:
				nuevos.append(t)
				continue
			if s0 - 0.05 > t[0]:
				nuevos.append([t[0], s0 - 0.05])
			if s1 + 0.05 < t[1]:
				nuevos.append([s1 + 0.05, t[1]])
		tramos = nuevos
	for t in tramos:
		if t[1] - t[0] > 0.1:
			m.panel(f, a, b, t[0], t[1], h0, h1, sal, col)


# un letrero de bandera: una caja angosta perpendicular al muro, en s, desde h, con un paño claro en cada cara
func letrero_bandera(a: Vector2, b: Vector2, s: float, h: float, fondo: Color) -> void:
	var d := (b - a).normalized()
	var o := Vector2(d.y, -d.x)
	var a2 := a + d * s
	var b2 := a2 + o * 1.1
	m.moldura(f, a2, b2, 0.0, 0.25, h + 0.35, h + 0.45, 0.02, Color(0.2, 0.21, 0.22), "metal", -0.02)  # la ménsula
	m.moldura(f, a2, b2, 0.15, 1.05, h, h + 0.8, 0.05, fondo, "pintura", -0.05)
	var claro := fondo.lightened(0.6) if fondo.get_luminance() < 0.5 else fondo.darkened(0.55)
	m.panel(f, a2, b2, 0.3, 0.9, h + 0.3, h + 0.5, 0.052, claro, "pintura")
	m.panel(f, b2, a2, 0.15, 0.75, h + 0.3, h + 0.5, 0.052, claro, "pintura")


# un rótulo de texto (Label3D, en `nodo`) sobre un muro a -> b, en s, a la altura h, salido o m, de letras de alto m
func rotulo(a: Vector2, b: Vector2, s: float, h: float, o: float, texto: String, col: Color, alto := 0.4) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / L
	var ou := Vector2(d.y, -d.x)
	var p := a + d * s + ou * (o + 0.012)
	var l := Label3D.new()
	l.text = texto
	l.font_size = 96
	l.pixel_size = alto / 96.0 * 0.95
	l.modulate = col
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	nodo.add_child(l)
	l.position = f.V(p.x, p.y, h)
	l.look_at(l.position - f.N(ou.x, ou.y), Vector3.UP)


# un toldo de lona inclinado, de s0 a s1, colgado a h, que sale 1,3 m y baja 0,6 m, con faldón (liso o a listas)
func toldo(a: Vector2, b: Vector2, s0: float, s1: float, h: float, col: Color, rayado := false) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / L
	var o := Vector2(d.y, -d.x)
	var P := func(s: float, sal: float, hh: float) -> Vector3:
		var q: Vector2 = a + d * s + o * sal
		return f.V(q.x, q.y, hh)
	var antes := m.solido
	m.solido = false
	# rayado: listas de 0,5 m del color y blancas, a lo largo
	var k := maxi(1, roundi((s1 - s0) / 0.5)) if rayado else 1
	for i in k:
		var t0: float = lerpf(s0, s1, float(i) / k)
		var t1: float = lerpf(s0, s1, float(i + 1) / k)
		var cc: Color = col if i % 2 == 0 else Color("efebe0")
		m.cara([P.call(t0, 0.02, h), P.call(t1, 0.02, h), P.call(t1, 1.3, h - 0.6), P.call(t0, 1.3, h - 0.6)], cc, "tela", f.N(o.x, o.y, 2.2))
		m.cara([P.call(t0, 1.3, h - 0.6), P.call(t1, 1.3, h - 0.6), P.call(t1, 1.3, h - 0.85), P.call(t0, 1.3, h - 0.85)], cc.darkened(0.1), "tela", f.N(o.x, o.y))
	for sg in [[s0, -1.0], [s1, 1.0]]:
		m.cara([P.call(sg[0], 0.02, h), P.call(sg[0], 1.3, h - 0.6), P.call(sg[0], 1.3, h - 0.85)], col.darkened(0.15), "tela", f.N(d.x * sg[1], d.y * sg[1]))
	m.solido = antes


# un muro cortina (el Gobierno Regional): vidrio azul entre montantes cada 1,5 m y bandas en cada uno de los n pisos,
# cantos blancos de 0,5 m, y la planta baja de hg m vidriada y hundida 2 m tras sus pilares
func muro_cortina(a: Vector2, b: Vector2, H: float, n: int, hg := 5.0) -> void:
	var L := a.distance_to(b)
	var hu: float = (H - hg - 0.5) / (n - 1)
	var vid := Color("3b5f8a")
	m.panel(f, a, b, 0.5, L - 0.5, hg, H - 0.5, 0.0, vid, "vidrio")
	var s := 0.5
	while s <= L - 0.5:
		m.moldura(f, a, b, s - 0.03, s + 0.03, hg, H - 0.5, 0.06, Color("2a2f35"), "metal")
		s += 1.5
	for k in n:
		var h := hg + k * hu
		m.moldura(f, a, b, 0.5, L - 0.5, h - 0.15, h + 0.05, 0.08, Color("1f2a36"), "metal")
	m.moldura(f, a, b, 0, 0.5, -0.9, H, 0.1, Color("f0efea"))
	m.moldura(f, a, b, L - 0.5, L, -0.9, H, 0.1, Color("f0efea"))
	m.moldura(f, a, b, 0, L, H - 0.5, H, 0.1, Color("f0efea"))
	var hq := PackedVector2Array([Vector2(1.2, 0.0), Vector2(L - 1.2, 0.0), Vector2(L - 1.2, hg - 0.4), Vector2(1.2, hg - 0.4)])
	m.derrame(f, a, b, hq, 2.0, Color("d8d8d2"), "liso", Color("41505c"), "vidrio")
	m.superficie(f, a, b, PackedVector2Array([Vector2(0, -0.9), Vector2(L, -0.9), Vector2(L, hg), Vector2(0, hg)]), [hq], Color("e8e7e2"))
	var s2 := 1.2
	while s2 <= L - 1.2:
		m.moldura(f, a - Vector2((b - a).y, -(b - a).x).normalized() * 1.95, b - Vector2((b - a).y, -(b - a).x).normalized() * 1.95, s2 - 0.04, s2 + 0.04, 0.0, hg - 0.4, 0.04, Color("2a2f35"), "metal")
		s2 += 2.0


# un techo de cuatro aguas de teja sobre el rectángulo orientado (por el lado más largo) que contiene la planta p,
# con alero de 0,6 m: el alero a h - 0,25, la cumbrera alto m más arriba, el cielo del alero y la losa a h - 0,3
func techo_teja(p: PackedVector2Array, h: float, alto: float) -> void:
	var lmax := 0.0
	var d := Vector2(1, 0)
	for i in p.size():
		var e := p[(i + 1) % p.size()] - p[i]
		if e.length() > lmax:
			lmax = e.length()
			d = e.normalized()
	var n := Vector2(-d.y, d.x)
	var u0 := INF
	var u1 := -INF
	var v0 := INF
	var v1 := -INF
	for q in p:
		u0 = min(u0, q.dot(d)); u1 = max(u1, q.dot(d)); v0 = min(v0, q.dot(n)); v1 = max(v1, q.dot(n))
	u0 -= 0.6; u1 += 0.6; v0 -= 0.6; v1 += 0.6
	var P := func(u: float, v: float, hh: float) -> Vector3:
		var q := d * u + n * v
		return f.V(q.x, q.y, hh)
	var vm := (v0 + v1) / 2
	var r := (v1 - v0) / 2
	var col := Color("a24a32")
	var he := h - 0.25
	m.cara([P.call(u0, v0, he), P.call(u1, v0, he), P.call(u1 - r, vm, he + alto), P.call(u0 + r, vm, he + alto)], col, "teja", (Vector3(-n.x, 0, n.y) * alto + Vector3(0, r, 0)).normalized())
	m.cara([P.call(u1, v1, he), P.call(u0, v1, he), P.call(u0 + r, vm, he + alto), P.call(u1 - r, vm, he + alto)], col, "teja", (Vector3(n.x, 0, -n.y) * alto + Vector3(0, r, 0)).normalized())
	m.cara([P.call(u1, v0, he), P.call(u1, v1, he), P.call(u1 - r, vm, he + alto)], col.darkened(0.05), "teja", (Vector3(d.x, 0, -d.y) * alto + Vector3(0, r, 0)).normalized())
	m.cara([P.call(u0, v1, he), P.call(u0, v0, he), P.call(u0 + r, vm, he + alto)], col.darkened(0.05), "teja", (Vector3(-d.x, 0, d.y) * alto + Vector3(0, r, 0)).normalized())
	m.cara([P.call(u0, v0, he - 0.02), P.call(u1, v0, he - 0.02), P.call(u1, v1, he - 0.02), P.call(u0, v1, he - 0.02)], Color("5a3b2c"), "liso", Vector3.DOWN)
	m.piso(f, p, h - 0.3, Color("8d8a84"))


# el asta con la bandera de Chile en (x, y) del marco, desde h0, de alto m (el paño, en el plano de x)
func bandera(x: float, y: float, h0: float, alto: float) -> void:
	m.cilindro(f, x, y, 0.06, h0, h0 + alto, Color("dcdcd8"), "metal", 8)
	var t := h0 + alto - 0.2
	var paño := func(x0: float, x1: float, z0: float, z1: float, cc: Color) -> void:
		for nn in [Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			m.cara([f.V(x + x0, y, t - z1), f.V(x + x1, y, t - z1), f.V(x + x1, y, t - z0), f.V(x + x0, y, t - z0)], cc, "tela", nn)
	paño.call(0.1, 0.85, 0.0, 0.75, Color("2b4c8c"))
	paño.call(0.85, 2.3, 0.0, 0.75, Color("f2f0ea"))
	paño.call(0.1, 2.3, 0.75, 1.5, Color("c8322b"))


# una palmera canaria en (x, y) del marco, de h0 a h: tronco anillado de 0,45 m, una corona oscura y dieciséis hojas
# arqueadas
func palmera(x: float, y: float, h0: float, h: float) -> void:
	var tr := Color("6e5b48")
	var k := 0
	var z := h0
	while z < h - 0.8:
		m.cilindro(f, x, y, 0.45 if k % 2 else 0.5, z, min(z + 0.6, h - 0.8), tr if k % 2 else tr.darkened(0.1), "liso", 8)
		z += 0.6
		k += 1
	m.cilindro(f, x, y, 0.8, h - 0.8, h + 0.2, Color("5d6e34"), "liso", 8)
	var antes := m.solido
	m.solido = false
	for i in 16:
		var t := TAU * i / 16 + 0.2 * (i % 2)
		var co := cos(t)
		var si := sin(t)
		var P := func(dd: float, w: float, zz: float) -> Vector3: return f.V(x + co * dd - si * w, y + si * dd + co * w, zz)
		var col := Color("55803c") if i % 2 else Color("466f33")
		var hh := h + (0.3 if i % 2 else 0.0)
		for nn in [Vector3.UP, Vector3.DOWN]:
			var cn: Color = col if nn == Vector3.UP else col.darkened(0.2)
			m.cara([P.call(0.4, -0.25, hh), P.call(0.4, 0.25, hh), P.call(2.4, 0.6, hh + 0.7), P.call(2.4, -0.6, hh + 0.7)], cn, "liso", nn)
			m.cara([P.call(2.4, -0.6, hh + 0.7), P.call(2.4, 0.6, hh + 0.7), P.call(4.4, 0.2, hh - 0.9), P.call(4.4, -0.2, hh - 0.9)], cn, "liso", nn)
	m.solido = antes

# ---------------------------------------------------------------- por pisos (la Torre Talca, noviembre de 2026)

# una fachada por pisos: la plantilla trae `pisos` [el primero, alto de cada uno, cuántos], y cada vano se repite en
# cada piso con su h sobre la losa (`ultimo`: el h del último piso), como cada banda [z0, z1, sal, color]. Un vano va
# en `c`, la coordenada del marco a lo largo del lado (el centro de una ventana; [c0, c1], los extremos de una cinta), o
# en `en`, metros desde el centro del lado (con su ancho w). Una «ventana» o una «cinta» (una franja de ventanas de
# todo un tramo del piso) va hundida `prof` m, con su vidrio en los tonos de `vidrios` (uno por piso, alternados), una
# de cada tanto encendida de noche (`encendidas`; material «ventana»), montantes cada ~`paso` m (0: uno al medio) y un
# alféizar blanco. Los muros van de h0 a h1; un pretil, con el techo «azotea»
func fachada_pisos(a: Vector2, b: Vector2, h0: float, h1: float, col: Color, mat: String, T: Dictionary) -> void:
	var L := a.distance_to(b)
	var ps: Array = T["pisos"]
	var np := int(ps[2])
	var r := RandomNumberGenerator.new()
	r.seed = hash([a, b])
	var derr: Color = K["derrame"] if K.has("derrame") else col.darkened(0.07)
	var alu: Color = K["aluminio"] if K.has("aluminio") else c("fierro")
	var vids: Array = T.get("vidrios", ["vidrio", "vidrio2"] if K.has("vidrio2") else ["vidrio"])
	var huecos := []
	var vanos := []  # [s0, s1, z0, z1, paso, vidrio]
	for v in T.get("vanos", []):
		var s0: float
		var s1: float
		if v.has("c") and v["c"] is Array:
			s0 = minf(Malla.s_de(a, b, v["c"][0]), Malla.s_de(a, b, v["c"][1]))
			s1 = maxf(Malla.s_de(a, b, v["c"][0]), Malla.s_de(a, b, v["c"][1]))
		else:
			var s: float = Malla.s_de(a, b, v["c"]) if v.has("c") else L / 2 + float(v.get("en", 0.0))
			s0 = s - v["w"] / 2.0
			s1 = s + v["w"] / 2.0
		for k in np:
			var piso: float = ps[0] + k * ps[1]
			var h: Array = v["ultimo"] if k == np - 1 and v.has("ultimo") else v["h"]
			var vc: Color = c(vids[k % vids.size()])
			vc.a = 1.0 if r.randf() < float(T.get("encendidas", 0.35)) else 0.5
			vanos.append([s0, s1, piso + h[0], piso + h[1], float(v.get("paso", 0.0)), vc, float(v.get("prof", 0.15))])
			huecos.append(PackedVector2Array([Vector2(s0, piso + h[0]), Vector2(s1, piso + h[0]), Vector2(s1, piso + h[1]), Vector2(s0, piso + h[1])]))
	m.muro_vanos(f, a, b, h0, h1, huecos, col, mat)
	for i in vanos.size():
		var w: Array = vanos[i]
		m.derrame(f, a, b, huecos[i], w[6], derr, "liso", w[5], "ventana")
		var era := m.solido
		m.solido = false
		var n := 2 if w[4] <= 0 else maxi(1, roundi((w[1] - w[0]) / w[4]))
		for j in range(1, n):
			var s: float = w[0] + (w[1] - w[0]) * j / n
			m.moldura(f, a, b, s - 0.03, s + 0.03, w[2], w[3], -w[6] + 0.05, alu, "metal", -w[6])
		m.moldura(f, a, b, w[0] - 0.05, w[1] + 0.05, w[2] - 0.06, w[2], 0.05, c("blanco"))
		m.solido = era
	for bd in T.get("bandas", []):
		for k in np:
			var piso: float = ps[0] + k * ps[1]
			m.moldura(f, a, b, 0.0, L, piso + bd[0], piso + bd[1], bd[2], c(bd[3]))


# un techo plano detrás de un pretil: la losa `pretil` m bajo h, adentro `adentro` m de la planta, el muro interior del
# pretil (color `muro`) y su coronación (`remate`)
func azotea(t: Dictionary, q: PackedVector2Array, h: float) -> void:
	var hl: float = h - float(t.get("pretil", 0.9))
	var pin := Malla.adentro(q, float(t.get("adentro", 0.25)))
	m.piso(f, pin, hl, c(t.get("color", "techo")), t.get("mat", "hormigon"))
	for i in pin.size():
		var j := (i + 1) % pin.size()
		m.muro(f, pin[j], pin[i], hl, h, c(t.get("muro", "blanco")))
		m.cara([f.V(q[i].x, q[i].y, h), f.V(q[j].x, q[j].y, h), f.V(pin[j].x, pin[j].y, h), f.V(pin[i].x, pin[i].y, h)],
			c(t.get("remate", "blanco")), "liso", Vector3.UP)


# ---------------------------------------------------------------- un muro en dos colores (las Escuelas Concentradas)

# el muro de una plantilla con `bajo` [alto, color]: pintado de ese color hasta ese alto y del suyo encima (no una
# moldura como el zócalo, que se corta en todo el alto de cada vano). Cada vano va en la parte donde empieza; uno que
# cruce el alto del cambio no se abre en la de arriba
func muro_bajo(a: Vector2, b: Vector2, h0: float, h1: float, huecos: Array, col: Color, mat: String, bajo: Array) -> void:
	var z: float = bajo[0]
	var abajo := []
	var arriba := []
	for hq in huecos:
		(abajo if caja_de(hq).position.y < z else arriba).append(hq)
	m.muro_vanos(f, a, b, h0, z, abajo, c(bajo[1]), mat)
	m.muro_vanos(f, a, b, z, h1, arriba, col, mat)
# ---------------------------------------------------------------- techo a cuatro aguas (el Liceo Abate Molina, noviembre de 2026)

# un techo a cuatro aguas sobre la caja (u0, v0)–(u1, v1): los cuatro faldones con la misma pendiente, que pasa por
# el muro a h y llega a la cumbrera a h + alto; la cumbrera corre a lo largo del lado más largo (o de `eje`: "u" o
# "v"), y en una planta cuadrada queda en punta. `alero` m afuera de los muros (más abajo, por la pendiente), o
# negativo: retirado detrás de un pretil, más arriba. Con alero, los faldones tienen su cara de abajo (el cielo del
# alero, más oscuro). La cumbrera (`cumbrera`: su color, o null) y las limatesas (`limatesas`: su color, o null) van
# como cubrejuntas. Lo dibuja la página con facade().hipped (45-landmarks.js)
func cuatro_aguas(u0: float, v0: float, u1: float, v1: float, h: float, alto: float, o := {}) -> void:
	var e := float(o.get("alero", 0.4))
	var alU: bool = (u1 - u0 >= v1 - v0) if not o.has("eje") else o["eje"] == "u"
	var hw := ((v1 - v0) if alU else (u1 - u0)) / 2.0  # medio ancho de través: la pendiente es alto / hw
	var he := h - alto * e / hw
	var hr := h + alto
	var col := c(o.get("color", "techo"))
	var mat: String = o.get("mat", "teja")
	var E00 := f.V(u0 - e, v0 - e, he)
	var E10 := f.V(u1 + e, v0 - e, he)
	var E11 := f.V(u1 + e, v1 + e, he)
	var E01 := f.V(u0 - e, v1 + e, he)
	var R0: Vector3
	var R1: Vector3
	var caras := []
	if alU:
		var vm := (v0 + v1) / 2
		var ra := minf(u0 + hw, (u0 + u1) / 2)
		var rb := maxf(u1 - hw, (u0 + u1) / 2)
		R0 = f.V(ra, vm, hr)
		R1 = f.V(rb, vm, hr)
		caras = [[E00, E10, R1, R0], [E11, E01, R0, R1], [E01, E00, R0], [E10, E11, R1]]
	else:
		var um := (u0 + u1) / 2
		var ra := minf(v0 + hw, (v0 + v1) / 2)
		var rb := maxf(v1 - hw, (v0 + v1) / 2)
		R0 = f.V(um, ra, hr)
		R1 = f.V(um, rb, hr)
		caras = [[E10, E11, R1, R0], [E01, E00, R0, R1], [E00, E10, R0], [E11, E01, R1]]
	for q in caras:
		var n := hacia_arriba(q)
		m.cara(q, col, mat, n)
		if e > 0:
			var so := m.solido
			m.solido = false
			m.cara(q, col.darkened(0.35), "liso", -n)
			m.solido = so
	var era := m.solido
	m.solido = false
	if o.get("cumbrera", "teja_cum") != null and R0.distance_to(R1) > 0.05:
		cubrejunta(R0, R1, c(o.get("cumbrera", "teja_cum")), mat)
	if o.get("limatesas", o.get("cumbrera", "teja_cum")) != null:
		var cl := c(o.get("limatesas", o.get("cumbrera", "teja_cum")))
		for par in [[R0, E00], [R0, E01 if alU else E10], [R1, E10 if alU else E01], [R1, E11]]:
			cubrejunta(par[0], par[1], cl, mat)
	m.solido = era


# la normal de una cara de techo (los primeros tres puntos), hacia arriba
static func hacia_arriba(q: Array) -> Vector3:
	var a: Vector3 = q[0]
	var b: Vector3 = q[1]
	var d: Vector3 = q[q.size() - 1]
	var n := (b - a).cross(d - a).normalized()
	return -n if n.y < 0 else n


# un cubrejuntas de a a b (puntos del mundo): un lomo de dos caras de 0,16 m a cada lado, 0,1 m sobre la línea
func cubrejunta(a: Vector3, b: Vector3, col: Color, mat: String) -> void:
	var d := (b - a).normalized()
	var lado := d.cross(Vector3.UP).normalized() * 0.16
	var arriba := lado.cross(d).normalized()
	if arriba.y < 0:
		arriba = -arriba
	var ta := a + arriba * 0.1
	var tb := b + arriba * 0.1
	for sg in [-1.0, 1.0]:
		var q := [a + lado * sg + arriba * 0.02, b + lado * sg + arriba * 0.02, tb, ta]
		m.cara(q, col, mat, hacia_arriba(q))


# los paños de una plantilla de fachada (`panos` [[s0, s1, z0, z1, color], …], s a esos metros del centro del lado): un
# revoque de otro color 2 cm delante del muro, con los vanos que caen en él recortados (las franjas blancas del
# pabellón del Liceo Abate Molina sobre su muro crema)
func panos(a: Vector2, b: Vector2, T: Dictionary, huecos: Array) -> void:
	if not T.has("panos"):
		return
	var L := a.distance_to(b)
	var o := (b - a) / L
	o = Vector2(o.y, -o.x) * 0.02
	var era := m.solido
	m.solido = false
	for p in T["panos"]:
		var s0: float = L / 2 + p[0]
		var s1: float = L / 2 + p[1]
		m.superficie(f, a + o, b + o, PackedVector2Array([Vector2(s0, p[2]), Vector2(s1, p[2]), Vector2(s1, p[3]), Vector2(s0, p[3])]),
			huecos, c(p[4]))
	m.solido = era
