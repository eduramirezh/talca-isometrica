# La Torre Talca (1 Sur 865), en el interior de la manzana de 1 Norte, 1 Sur, 1 y 2 Oriente, con el detalle que pide
# una cámara a 1,7 m: ventanas y cintas de ventanas hundidas con su vidrio y sus montantes, las bandas blancas de las
# losas, la planta baja vidriada con su puerta, el pretil, la sala de máquinas roja y el letrero de Trifolia en el techo.
# Reemplaza el hito de la página (capa «hitos» del glb dentro de su planta).
#
# Lo medido está en su ficha, config/hitos/torre-talca.json, que lee también el hito de la página
# (src/js/hitos/torre-talca.js): la planta de OSM, los pisos, las ventanas y cintas de cada cara (plantillas de
# fachada), la sala de máquinas, el letrero y, en `f`, las fotos que respaldan cada pieza (Commons 2007, Mapillary
# 2018, Esri: `python3 pipeline/hitos_spec.py torre-talca`), con lo aproximado. Aquí queda solo el dibujo: cada función
# es la pieza de su nombre en la ficha, y modelos/entorno/hito.gd las arma en ese orden.
#
# musica.gd reconoce el techo por la planta de OSM y la altura (más de 25 m): el modelo tiene la misma planta, y su
# azotea queda a 36,3 m.
extends "res://modelos/entorno/hito.gd"

var rng := RandomNumberGenerator.new()


func antes() -> void:
	rng.seed = int(P["torre"]["aire"]["semilla"])


func despues() -> void:
	letrero_texto()


# ---------------------------------------------------------------- ayudas

func V2(u: float, v: float) -> Vector2:
	return Vector2(u, v)


func vidrio() -> Color:
	var c: Color = K["vidrio"] if rng.randf() < 0.5 else K["vidrio2"]
	c.a = 1.0 if rng.randf() < 0.35 else 0.5
	return c


# los vanos [s0, s1, z0, z1, montantes cada ~m (0: uno al medio)] de un muro a -> b (afuera a la derecha), de h0 a h1,
# hundidos 0,15 m con su vidrio, sus montantes y un alféizar blanco
func fachada(a: Vector2, b: Vector2, h0: float, h1: float, vanos: Array) -> void:
	var huecos := Malla.huecos_de(vanos)
	m.muro_vanos(f, a, b, h0, h1, huecos, K["muro"])
	for i in vanos.size():
		var w: Array = vanos[i]
		var s0: float = w[0]
		var s1: float = w[1]
		var z0: float = w[2]
		var z1: float = w[3]
		var paso: float = w[4]
		m.derrame(f, a, b, huecos[i], 0.15, K["derrame"], "liso", vidrio(), "ventana")
		m.solido = false
		var n := 2 if paso <= 0 else maxi(1, roundi((s1 - s0) / paso))
		for j in range(1, n):
			var s := s0 + (s1 - s0) * j / n
			m.moldura(f, a, b, s - 0.03, s + 0.03, z0, z1, -0.1, K["aluminio"], "metal", -0.15)
		m.moldura(f, a, b, s0 - 0.05, s1 + 0.05, z0 - 0.06, z0, 0.05, K["blanco"])
		m.solido = true


# los vanos de una plantilla con `pisos`, piso por piso: una ventana centrada en c, o una cinta de c[0] a c[1]
func vanos_por_piso(a: Vector2, b: Vector2, T: Dictionary) -> Array:
	var out := []
	var ps: Array = T["pisos"]
	var np := int(ps[2])
	for v in T.get("vanos", []):
		var cinta: bool = v["tipo"] == "cinta"
		var s0: float
		var s1: float
		if cinta:
			s0 = Malla.s_de(a, b, v["c"][0])
			s1 = Malla.s_de(a, b, v["c"][1])
		else:
			var s := Malla.s_de(a, b, v["c"])
			s0 = s - v["w"] / 2
			s1 = s + v["w"] / 2
		for k in np:
			var piso: float = ps[0] + k * ps[1]
			var h: Array = v["ultimo"] if k == np - 1 and v.has("ultimo") else v["h"]
			out.append([minf(s0, s1), maxf(s0, s1), piso + h[0], piso + h[1], v["paso"]])
	return out


# las bandas de una plantilla con `pisos` (de z0 a z1 sobre cada losa, que salen sal m), a lo largo de todo el lado
func bandas_por_piso(a: Vector2, b: Vector2, T: Dictionary) -> void:
	var ps: Array = T["pisos"]
	var L := (b - a).dot((b - a).normalized())  # = Malla.s_de(a, b, b), como las ventanas
	for bd in T.get("bandas", []):
		for k in int(ps[2]):
			var piso: float = ps[0] + k * ps[1]
			m.moldura(f, a, b, 0.0, L, piso + bd[0], piso + bd[1], bd[2], K[bd[3]])


# ---------------------------------------------------------------- piezas

# los muros de la torre, cada lado con su plantilla de fachada, y los equipos de aire de la cara sur
func torre() -> void:
	var p: Dictionary = P["torre"]
	var q: Array = p["planta"]
	for i in q.size():
		var a := V2(q[i][0], q[i][1])
		var b := V2(q[(i + 1) % q.size()][0], q[(i + 1) % q.size()][1])
		var nombre: String = p["lados"][i]
		var T: Dictionary = pt.plantillas.get(nombre, {})
		fachada(a, b, p["h"][0], p["h"][1], vanos_por_piso(a, b, T) if T.has("pisos") else [])
		if T.has("pisos"):
			bandas_por_piso(a, b, T)
		if i == 0:
			aire()


# los equipos de aire acondicionado de la cara sur: uno en ~60 % de los pisos, bajo la ventana ancha
func aire() -> void:
	var ai: Dictionary = P["torre"]["aire"]
	var ps: Array = pt.plantillas["sur"]["pisos"]
	var k: Array = ai["caja"]
	for i in int(ps[2]):
		if rng.randf() < ai["p"]:
			var piso: float = ps[0] + i * ps[1]
			m.caja(f, k[0], k[1], k[2], k[3], piso + ai["h"][0], piso + ai["h"][1], K["aire"], "metal")


# la planta baja: vidriada bajo una banda blanca en todo el contorno, con la puerta al sur (la entrada desde 1 Sur)
func planta_baja() -> void:
	var g: Dictionary = P["planta_baja"]
	var p: Array = ficha["planta"]
	var mg: float = g["margen"]
	for i in p.size():
		var a := V2(p[i][0], p[i][1])
		var b := V2(p[(i + 1) % p.size()][0], p[(i + 1) % p.size()][1])
		var L := a.distance_to(b)
		m.moldura(f, a, b, 0.0, L, g["banda"][0], g["banda"][1], 0.08, K["blanco"])
		m.moldura(f, a, b, 0.0, L, g["zocalo"][0], g["zocalo"][1], 0.03, K["zocalo"], "hormigon")
		if L < 2.0:  # el escalón de 1 m de la cara oriente: sin vidrio
			continue
		var c := Color(K["vidrio2"])
		c.a = 1.0
		m.panel(f, a, b, mg, L - mg, g["vidrio"][0], g["vidrio"][1], 0.01, c, "ventana")
		m.solido = false
		var n := maxi(1, roundi((L - 2 * mg) / g["montantes"]))
		for j in range(n + 1):
			var s := mg + (L - 2 * mg) * j / n
			m.moldura(f, a, b, s - 0.04, s + 0.04, g["vidrio"][0], g["banda"][0], 0.06, K["aluminio"], "metal")
		m.moldura(f, a, b, mg, L - mg, g["travesano"][0], g["travesano"][1], 0.06, K["aluminio"], "metal")
		m.solido = true
	# la puerta: un marco oscuro y un alero sobre ella
	var pu: Dictionary = g["puerta"]
	var al: Array = pu["alero"]
	m.caja(f, al[0], al[1], al[2], al[3], al[4], al[5], K["blanco"])
	m.caja(f, pu["u"][0], al[3] - 0.04, pu["u"][1], al[3], g["vidrio"][0], pu["h"], K["aluminio"], "metal")


# la azotea (torre.techo): la losa detrás del pretil blanco, adentro `adentro` m
func azotea() -> void:
	var t: Dictionary = P["torre"]["techo"]
	var top: float = P["torre"]["h"][1]
	var h: float = top - t["pretil"]
	var p := PackedVector2Array()
	for q in ficha["planta"]:
		p.append(V2(q[0], q[1]))
	var pin := Malla.adentro(p, t["adentro"])
	m.piso(f, pin, h, K[t["color"]], t["mat"])
	for i in pin.size():
		var j := (i + 1) % pin.size()
		m.muro(f, pin[j], pin[i], h, top, K["muro"])
		m.cara([f.V(p[i].x, p[i].y, top), f.V(p[j].x, p[j].y, top), f.V(pin[j].x, pin[j].y, top), f.V(pin[i].x, pin[i].y, top)],
			K["blanco"], "liso", Vector3.UP)


# la sala de máquinas roja, con su puerta al sur
func sala_maquinas() -> void:
	var s: Dictionary = P["sala_maquinas"]
	var k: Array = s["caja"]
	var h: float = P["torre"]["h"][1] - P["torre"]["techo"]["pretil"]
	m.caja(f, k[0], k[1], k[2], k[3], h, s["alto"], K["rojo"], "liso", K["rojo2"])
	m.caja(f, s["puerta"][0], k[1] - 0.04, s["puerta"][1], k[1], h, h + s["puerta"][2], K["aluminio"], "metal")


# el letrero en el borde oriente: tres patas y sus travesaños de metal, el marco y la cara al oriente
func letrero() -> void:
	var l: Dictionary = P["letrero"]
	var h: float = P["torre"]["h"][1] - P["torre"]["techo"]["pretil"]
	var k: Array = l["caja"]
	var pa: Array = l["pata"]
	for v in l["patas"]:
		m.caja(f, pa[0], v - pa[2], pa[1], v + pa[2], h, l["h"][0], K["metal"], "metal")
		m.caja(f, pa[0] - 2.0, v - 0.12, pa[0], v + 0.12, h, h + 0.25, K["metal"], "metal")
	m.caja(f, pa[0], k[1], pa[1], k[3], l["h"][0] - 0.2, l["h"][0] + 0.1, K["metal"], "metal")
	m.caja(f, k[0], k[1], k[2], k[3], l["h"][0], l["h"][1], K["marco"], "metal")
	var L: float = k[3] - k[1]
	m.panel(f, V2(k[2], k[1]), V2(k[2], k[3]), l["cara"][0], L - l["cara"][0], l["h"][0] + l["cara"][1], l["h"][1] - l["cara"][1], 0.01, K["letrero"])


# el texto en la cara del letrero, al oriente
func letrero_texto() -> void:
	var p: Dictionary = P["letrero"]
	var k: Array = p["caja"]
	var lb := Label3D.new()
	lb.text = p["texto"]
	lb.font_size = 160
	lb.pixel_size = 0.022
	lb.modulate = K["letra"]
	lb.outline_size = 0
	lb.double_sided = false
	var n := f.N(1, 0)
	lb.position = f.V(k[2] + 0.03, (k[1] + k[3]) / 2, (p["h"][0] + p["h"][1]) / 2)
	lb.basis = Basis.looking_at(-n, Vector3.UP)
	add_child(lb)
