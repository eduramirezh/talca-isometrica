# Las partes de un edificio modelado de cerca, sobre malla.gd: los vanos (ventana de arco con parteluces, puerta de
# dos hojas, arquivolta, cortina metálica, reja de fierro, persiana), el techo de dos aguas y, desde la ficha del hito
# (config/hitos/<id>.json; pipeline/hitos_spec.py dice sus campos), lo que no hace falta escribir a mano: un «cuerpo»
# (un volumen sobre su planta, con cada lado liso o con una plantilla de fachada: bahías, vanos por bahía, zócalo,
# bandas, pilastras, cornisa, remate) y su techo (plano, de dos aguas o de perfil repetido: un diente de sierra, una
# linterna). Las usa modelos/entorno/hito.gd, la base de los modelos con ficha; un modelo llama además a las partes
# sueltas desde sus piezas propias (modelos/catedral.gd).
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
		_:  # hueco
			m.derrame(f, a, b, hq, prof, derr, "liso", c(v.get("fondo", "oscuro")), "pintura")
	m.solido = false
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
