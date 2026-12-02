# Las banderas de la maqueta en 3D (lo que va después de `--` en la línea de comandos), en un solo lugar: cada archivo las lee
# con estas funciones en vez de buscarlas a mano, y quien la usa (ver.gd, el juego) llama a revisar() al comenzar, que avisa de una bandera
# desconocida, de una a la que le falta su valor y de un valor que no es un número.
#
#   const Args := preload("res://args.gd")
#   if Args.has("--png"): ...
#   var h := Args.num("--hora", 12.0, 0.0, 24.0)        # acotado a [0, 24], con aviso si se sale
#   var p := Args.vec2("--desde", Vector2(0, -45))
#   for s in Args.lista("--sin"): ...
#
# BANDERAS es la lista de las de la maqueta (mundo.gd, ver.gd y lo que ellos cargan), con lo que esperan y quién las
# lee: una nueva se agrega ahí. Un proyecto que use la maqueta (el juego) pone las suyas en res://banderas.gd, con sus
# propias BANDERAS y SIN en el mismo formato: banderas() y sin_todo() las suman a estas.
extends RefCounted

const EXTRA := "res://banderas.gd"  # las banderas del proyecto que usa la maqueta, si las tiene

static var _banderas := {}
static var extra := PackedStringArray()  # las del navegador, donde no hay línea de comandos (web.gd: el # de la dirección)
static var _sin := {}

# nombre -> [valor que espera ("" si ninguno), quién la lee y qué hace]
const BANDERAS := {
	"--png": ["archivo", "mundo.gd png(): guarda un cuadro cuando cargó lo que ve la cámara, y sale"],
	"--huellas": ["", "mundo.gd png(): con --png, imprime la huella exacta de cada modelo de cerca (huella.gd; tools/modelo3d_vistas.py huellas)"],
	"--desde": ["x,y", "ver.gd (y el juego): la cámara o el personaje en ese punto de grilla"],
	"--girar": ["grados", "ver.gd (y el juego): gira la vista a la izquierda (0: al norte)"],
	"--mirar": ["grados", "ver.gd (y el juego): inclina la vista (+ arriba)"],
	"--camara": ["m", "ver.gd (y el juego): la distancia de la cámara al punto (en el juego, 0: primera persona)"],
	"--alto": ["m", "ver.gd: el punto a m sobre el suelo (1,7 por omisión: los ojos), como «alto» en una clave de recorrido.gd"],
	"--fps": ["s", "fps.gd: mide los cuadros por segundo durante s segundos y sale"],
	"--render": ["escala", "fps.gd: dibuja la escena a escala² veces los píxeles (con --fps)"],
	"--sin": ["a,b,…", "ambiente.gd y modelos/plaza.gd: apaga partes (ver SIN)"],
	"--calidad": ["baja", "ambiente.gd: baja = --sin ssil,ssao,blandas"],
	"--hora": ["h", "ambiente.gd: la hora del día, quieta (sin ella, jugando, la del computador o la del anfitrión, que corre; en una captura, las 17:00; T la avanza; L, día o noche)"],
	"--dia": ["día del año", "ambiente.gd: el sol de ese día"],
	"--reloj": ["ahora|aaaa-mm-ddThh:mm", "ambiente.gd: la hora del computador también en una captura (--png, --fps, --recorrido, --cine, --trailer, --vp), o la de ese momento como si fuera la del computador"],
	"--cenital": ["x,y,lado", "modelos/calles.gd: cámara ortográfica desde arriba"],
	"--recorrido": ["toma.json", "ver.gd y recorrido.gd: la cámara sigue una toma de video y sale al terminar (con --write-movie; tools/video3d.py)"],
	"--agua": ["", "ver.gd: imprime el nivel y la hondura del agua bajo el punto (agua.gd), y con --png, donde queda la cámara"],
	"--instantes": ["s,s,…", "recorrido.gd: con --recorrido y --png x.png, solo esos segundos de la toma (x-t<s>.png) de una sola carga, y sale"],
}

# lo que apaga --sin (y quién lo lee)
const SIN := {
	"ssil": "ambiente.gd", "ssao": "ambiente.gd", "glow": "ambiente.gd", "niebla": "ambiente.gd",
	"sombras": "ambiente.gd", "blandas": "ambiente.gd", "lejos": "ambiente.gd", "nubes": "ambiente.gd",
	"plaza": "modelos/plaza.gd (el modelo entero: el hito del glb queda)", "arboles": "modelos/plaza.gd",
	"pasto": "modelos/plaza.gd",
	"autos": "autos.gd (los autos del mapa, de cerca y de lejos)", "luces": "faroles.gd (las luces de verdad: quedan lámparas y brillos)",
	"fachadas": "mapa.gd (las fachadas de cerca de toda la comuna, fachadas_ciudad.gd: queda la caja del glb)",
	"letreros": "letreros.gd (los de las calles de la comuna; los de calles.gd quedan)",
	"trinchera": "modelos/trinchera_ruta5.gd (el modelo entero: la Ruta 5 y los pasos de la página quedan)",
	"rio": "modelos/tramo_rio_claro.gd y los de su ribera (puentes_rio_claro.gd, parque_rio_claro.gd, viejas_cochinas.gd): queda el río de la página",
}


# BANDERAS más las de res://banderas.gd, si el proyecto lo tiene
static func banderas() -> Dictionary:
	if _banderas.is_empty():
		_banderas = BANDERAS.duplicate()
		_sin = SIN.duplicate()
		if ResourceLoader.exists(EXTRA):
			var c: Dictionary = (load(EXTRA) as GDScript).get_script_constant_map()
			_banderas.merge(c.get("BANDERAS", {}))
			_sin.merge(c.get("SIN", {}))
	return _banderas


# SIN más el de res://banderas.gd
static func sin_todo() -> Dictionary:
	banderas()
	return _sin


static func _args() -> PackedStringArray:
	return OS.get_cmdline_user_args() + extra


static func has(nombre: String) -> bool:
	return nombre in _args()


# el valor que sigue a la bandera, o def si no está o le falta (con un aviso)
static func texto(nombre: String, def := "") -> String:
	var a := _args()
	var i := a.find(nombre)
	if i < 0:
		return def
	if i + 1 >= a.size() or a[i + 1].begins_with("--"):
		push_warning("args.gd: %s espera %s" % [nombre, banderas().get(nombre, ["un valor"])[0]])
		return def
	return a[i + 1]


static func _num(nombre: String, s: String, def: float) -> float:
	if not s.is_valid_float():
		push_warning("args.gd: %s espera un número, no «%s»" % [nombre, s])
		return def
	return float(s)


# un número, acotado a [lo, hi] (con un aviso si se sale)
static func num(nombre: String, def: float, lo := -INF, hi := INF) -> float:
	var s := texto(nombre)
	if s == "":
		return def
	var v := _num(nombre, s, def)
	if v < lo or v > hi:
		push_warning("args.gd: %s %s fuera de [%s, %s]" % [nombre, s, lo, hi])
		v = clampf(v, lo, hi)
	return v


# los números de una lista separada por comas (n de ellos), o def
static func nums(nombre: String, n: int, def: Array) -> Array:
	var s := texto(nombre)
	if s == "":
		return def
	var p := s.split(",")
	if p.size() != n:
		push_warning("args.gd: %s espera %s" % [nombre, banderas().get(nombre, ["%d números" % n])[0]])
		return def
	var out := []
	for i in n:
		out.append(_num(nombre, p[i], def[i]))
	return out


static func vec2(nombre: String, def: Vector2) -> Vector2:
	var v := nums(nombre, 2, [def.x, def.y])
	return Vector2(v[0], v[1])


static func vec3(nombre: String, def: Vector3) -> Vector3:
	var v := nums(nombre, 3, [def.x, def.y, def.z])
	return Vector3(v[0], v[1], v[2])


# una lista separada por comas (vacía si no está)
static func lista(nombre: String) -> PackedStringArray:
	var s := texto(nombre)
	return PackedStringArray() if s == "" else s.split(",")


# lo que apaga --sin, más lo de --calidad baja
static func sin_() -> PackedStringArray:
	var out := lista("--sin")
	if texto("--calidad") == "baja":
		out.append_array(["ssil", "ssao", "blandas"])
	return out


# avisa de lo que no se entiende: banderas desconocidas, valores sueltos, partes de --sin que nada apaga
static func revisar() -> void:
	var a := _args()
	var i := 0
	while i < a.size():
		var s := a[i]
		if not banderas().has(s):
			push_warning("args.gd: bandera desconocida «%s» (las que hay: args.gd y res://banderas.gd, BANDERAS)" % s)
		elif banderas()[s][0] != "":
			i += 1  # su valor (texto() avisa si falta)
		i += 1
	for p in lista("--sin"):
		if not sin_todo().has(p):
			push_warning("args.gd: --sin %s no apaga nada (las que hay: %s)" % [p, ", ".join(sin_todo().keys())])
	var c := texto("--calidad")
	if c != "" and c != "baja":
		push_warning("args.gd: --calidad espera baja, no «%s»" % c)
