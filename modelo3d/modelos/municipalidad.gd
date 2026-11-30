# La Municipalidad de Talca (1 Norte 797, frente a la plaza), con el detalle que pide una cámara a 1,7 m. Reemplaza
# el hito de la página (capa «hitos» del glb dentro de su planta y en la explanada, salvo el Memorial Firma de la
# Independencia) y su edificio de OSM, que modelos/fachadas.gd ya no dibuja (config/fachadas.json lo marca con
# «ficha»: la ficha gana).
#
# Casi todo sale de su ficha, config/hitos/municipalidad.json, que lee también el hito de la página
# (src/js/hitos/municipalidad.js): la explanada, la terraza, los dos pisos, el último retirado, el portal y sus frentes
# (ventanas, cinta de vidrio, entrada vidriada, las letras) son piezas «suelo» y «cuerpo» y plantillas de fachada que
# dibuja modelos/entorno/partes.gd. Las fotos que respaldan cada pieza, con su fecha y su licencia, están en la ficha
# (`python3 pipeline/hitos_spec.py municipalidad`). Aquí queda lo propio: la escalera con su baranda, el alero con su
# cielo de madera y el techo, la palmera y la bandera.
extends "res://modelos/entorno/hito.gd"


# la escalera de la terraza (r2018b): peldaños de piedra de la explanada a la terraza, y la baranda de tubo en el
# borde de la terraza, a los dos lados de la escalera
func escalera() -> void:
	var p: Dictionary = P["escalera"]
	var te: Dictionary = P["terraza"]
	var z0: float = P["explanada"]["h"]
	var z1: float = te["h"][1]
	var n := int(p["peldanos"])
	var v0: float = p["v"][0]
	var v1: float = te["caja"][1]
	for k in n:
		m.caja(f, p["u"][0], v0 + (v1 - v0) * k / n, p["u"][1], v1, z0, z0 + (z1 - z0) * (k + 1) / n, K["piedra2"], "granito")
	for t in [[te["caja"][0], p["u"][0]], [p["u"][1], te["caja"][2]]]:
		var a := Vector2(t[0], v1 + 0.3)
		var b := Vector2(t[1], v1 + 0.3)
		pt.baranda(a, b, 0.1, a.distance_to(b) - 0.1, z1, 0.15)


# el alero (r2018a, r2018b): la banda blanca de canto ondulado alrededor de todo el edificio, su cielo de madera y el
# techo de cuatro aguas que la imagen muestra sobre ella
func alero() -> void:
	var p: Dictionary = P["alero"]
	var q := Partes.poligono(p)
	var h0: float = p["h"][0]
	var h1: float = p["h"][1]
	m.prisma(f, q, h0, h1, K["blanco"], "tela", false)
	m.piso(f, q, h0, K["cielo"], "liso", Callable(), true)
	var r := Partes.caja_de(q)
	m.piramide(f, q, h1, h1 + p["techo"]["alto"], r.get_center().x, r.get_center().y, K[p["techo"]["color"]], "metal")


func palmera() -> void:
	var p: Dictionary = P["palmera"]
	pt.palmera(p["u"], p["v"], P["explanada"]["h"], p["alto"])


func bandera() -> void:
	var p: Dictionary = P["bandera"]
	pt.bandera(p["u"], p["v"], p["h0"], p["alto"])
