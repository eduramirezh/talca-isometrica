# La base de un modelo de cerca que tiene ficha (config/hitos/<id>.json, copiada a datos/hito-<id>.json por `make datos3d`;
# pipeline/hitos_spec.py dice su formato). Lo medido del hito (el marco, la planta, los colores, las medidas de cada
# pieza y las fotos que las respaldan) está en la ficha, que lee también el hito de la página (src/js/hitos/<id>.js):
# el modelo no lo repite. Un modelo es un archivo de modelos/ con el nombre de su ficha (catedral.gd: «catedral»;
# mercado_central.gd: «mercado-central») que extiende este y solo trae sus piezas propias:
#
#   extends "res://modelos/entorno/hito.gd"
#   func campanario() -> void:          # la pieza «campanario» de la ficha, de tipo «propia»
#       var p: Dictionary = P["campanario"]
#       m.caja(f, …, K["blanco"])      # m: la malla; f: el marco, con su base en el suelo; K: los colores; pt: las partes
#
# Las piezas se arman en el orden de la ficha: las de datos («cuerpo», «suelo») con modelos/entorno/partes.gd, las
# propias llamando a la función de su nombre. P trae cada pieza con lo del 3D encima (su `m3d`); K, los colores de la
# ficha y los de m3d.colores. Lo del 3D en la ficha (m3d): `suelo` [x, y], el punto de grilla donde se lee la altura
# de la base (sin él, el origen del marco), `alzar` (m sobre ese suelo) y `recortes`, lo que se quita de las teselas:
# {planta: margen} (la planta de la ficha, corrida margen m hacia afuera) o {poligono: [[u, v], …]}, con sus capas.
#
# Se arma cuando están cargadas todas las teselas que toca (trampa «Un modelo propio lejos de la plaza espera su
# tesela»): junto a la plaza, en _ready(); lejos, cuando la cámara se acerca, con el relieve de todas ellas. Un modelo
# puede redefinir antes() y despues() (lo que pone alrededor: un texto, una luz).
#
# Los nombres de este archivo son del modelo también (trampa «Un modelo con ficha hereda los nombres de `hito.gd`»):
# m, f, S, K, P, pt, id, ficha, listo, marco(), planta(), recortes(), armar(), _process() y las constantes Malla, Suelo
# y Partes. Un modelo que pasa a su ficha borra los suyos de igual nombre (GDScript no deja redefinir una constante ni
# un miembro: el `marco()` de juegos_alameda.gd pasó a `marco_de()`), y una variable local con uno de ellos (un
# `var P := func…`) tapa al miembro. f tiene su base en m3d.suelo: uno que mide desde 0 lo cambia en antes()
# (`f = marco()`). _process() se apaga al armar: uno que anima algo (los columpios de juegos_alameda.gd) lo redefine,
# llama a super(dt) mientras no está `listo` y lo prende de nuevo en despues().
extends Node3D

const Malla := preload("res://malla.gd")
const Suelo := preload("res://modelos/entorno/suelo.gd")
const Partes := preload("res://modelos/entorno/partes.gd")

var id := ""
var ficha := {}
var P := {}  # las piezas, con lo del 3D encima
var K := {}  # nombre -> Color
var m := Malla.new()
var f: Malla.Marco
var S: Suelo
var pt: Partes
var listo := false


func _init() -> void:
	id = (get_script() as GDScript).resource_path.get_file().get_basename().replace("_", "-")
	ficha = leer(id)
	var m3d: Dictionary = ficha.get("m3d", {})
	for n in ficha.get("colores", {}):
		K[n] = Color(ficha["colores"][n])
	for n in m3d.get("colores", {}):
		K[n] = Color(m3d["colores"][n])
	for n in ficha.get("piezas", {}):
		var p: Dictionary = ficha["piezas"][n].duplicate()
		p.merge(p.get("m3d", {}), true)
		P[n] = p


static func leer(cual: String) -> Dictionary:
	var ruta := "res://datos/hito-%s.json" % cual
	var a := FileAccess.open(ruta, FileAccess.READ)
	if a == null:
		push_error("hito.gd: falta %s: corra `make datos3d` en la raíz de talca-isometrica" % ruta)
		return {}
	var d: Variant = JSON.parse_string(a.get_as_text())
	return d if d is Dictionary else {}


# Las piezas de una ficha con lo del 3D encima (su `m3d`), como P. Para un modelo que se dibuja entero a mano y no
# extiende este (la plaza: plaza.gd, plano.gd), que lee su ficha con leer() y la usa así:
#   const Hito := preload("res://modelos/entorno/hito.gd")
#   var P := Hito.piezas(Hito.leer("plaza-de-armas"))   # P["pileta"]["r"]: el radio del 3D
static func piezas(f: Dictionary) -> Dictionary:
	var out := {}
	for n in f.get("piezas", {}):
		var p: Dictionary = f["piezas"][n].duplicate()
		p.merge(p.get("m3d", {}), true)
		out[n] = p
	return out


func marco(base := 0.0) -> Malla.Marco:
	var mc: Dictionary = ficha.get("marco", {"x": 0.0, "y": 0.0, "a": 90.0})
	return Malla.Marco.new(mc["x"], mc["y"], mc["a"] * PI / 180, base)


# la planta de la ficha en metros de grilla, antihoraria
func planta(g: Malla.Marco) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in ficha.get("planta", []):
		p.append(g.punto(q[0], q[1]))
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	return p


func recortes() -> Array:
	var g := marco()
	var out := []
	for r in ficha.get("m3d", {}).get("recortes", []):
		var p := PackedVector2Array()
		if r.has("planta"):
			p = Geometry2D.offset_polygon(planta(g), r["planta"], Geometry2D.JOIN_MITER)[0]
		else:
			for q in r["poligono"]:
				p.append(g.punto(q[0], q[1]))
			if Geometry2D.is_polygon_clockwise(p):
				p.reverse()
		out.append({"poligono": p, "capas": r.get("capas", [])})
	return out


func _ready() -> void:
	if ficha.is_empty():
		set_process(false)
		return
	_process(0.0)


# espera las teselas que tocan la planta y los recortes
func _process(_dt: float) -> void:
	if listo:
		set_process(false)
		return
	var mapa: Variant = get_parent().get("mapa")
	if mapa == null:
		return
	var ts := []
	var puntos := Array(planta(marco()))
	var en: Array = ficha.get("m3d", {}).get("suelo", [])
	if en.size() == 2:
		puntos.append(Vector2(en[0], en[1]))
	for r in recortes():
		puntos.append_array(Array(r["poligono"]))
	for q in puntos:
		var tt: Node3D = mapa.cargadas.get("%d_%d" % [floori(q.x / mapa.tam), floori(q.y / mapa.tam)])
		if tt == null or not tt.is_inside_tree():
			return
		if not tt in ts:
			ts.append(tt)
	listo = true
	set_process(false)
	armar(ts)


func armar(teselas: Array) -> void:
	var t0 := Time.get_ticks_msec()
	S = Suelo.new(teselas[0])
	for i in range(1, teselas.size()):
		S.sumar(teselas[i])
	var m3d: Dictionary = ficha.get("m3d", {})
	var g := marco()
	var en: Array = m3d.get("suelo", [g.X, g.Y])
	f = marco(S.E(en[0], en[1]) + m3d.get("alzar", 0.0))
	pt = Partes.new(m, f, K, ficha.get("fachadas", {}))
	pt.nodo = self  # los rótulos de las fachadas
	antes()
	var propias := 0
	for n in P:
		match P[n].get("tipo", ""):
			"cuerpo":
				pt.cuerpo(P[n])
			"suelo":
				pt.suelo(P[n])
			"propia":
				propias += 1
				if has_method(n):
					call(n)
				else:
					push_error("%s: la pieza «%s» es propia y el modelo no tiene func %s()" % [id, n, n])
	m.construir(self, id)
	despues()
	print("hito.gd: %s, %d piezas (%d propias), %d teselas, %d ms" % [id, P.size(), propias, teselas.size(), Time.get_ticks_msec() - t0])
	S = null


func antes() -> void:
	pass


func despues() -> void:
	pass
