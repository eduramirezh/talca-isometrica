# El nivel y la hondura del agua en un punto, para cualquiera que mire la maqueta: el visor (ver.gd deja la cámara
# sobre el agua y, con --agua, imprime lo que hay bajo ella) o quien ponga encima algo que flote, nade o se moje.
# mundo.gd lo crea en armar() como su hijo «agua» (mundo.agua). Todo en metros de grilla (x al oriente, y al norte) y
# en alturas de Godot (Y), como mundo.suelo():
#
#   agua.nivel(x, y) -> float        # la altura de la superficie del agua; NAN donde no hay agua (o no se sabe aún)
#   agua.fondo(x, y) -> float        # la altura del fondo bajo ella; NAN donde no hay agua
#   agua.profundidad(x, y) -> float  # nivel − fondo, en m; 0 donde no hay agua
#   agua.hundido(p: Vector3) -> float  # cuánto está un punto de Godot bajo la superficie (m); ≤ 0: sobre ella o en seco
#   agua.en_agua(p: Vector3) -> bool   # si el punto está bajo la superficie y sobre el fondo
#
# Son funciones y no un Area3D: la superficie no es plana (un rápido, las puntas de un tramo) y el agua de las teselas
# no tiene volumen; quien necesite saber cuándo entra algo lo pregunta en su _physics_process. La superficie no tiene
# colisión (un rayo de mundo.suelo() da en el fondo); las mallas de agua de los modelos están en el grupo «agua».
#
# Bajo el agua: cuando la cámara en uso está bajo la superficie (en_agua()), un velo del color del agua turbia tapa lo
# lejano (shaders/bajo_agua.gdshader, en el plano cercano de la cámara). `velo = false` lo apaga.
#
# De dónde sale, en orden:
#   1. los modelos de cerca con hondura (hermanos de este nodo con `func agua(x, y) -> Vector2`, (nivel, fondo) o
#      (NAN, NAN), y `func caja() -> Rect2`): hoy modelos/tramo_rio_claro.gd, el Río Claro junto al Parque Río Claro.
#      Dentro de su caja manda el modelo donde tiene agua; donde no, la tesela (en su recorte ya no queda la de ella).
#      Mientras no está armado (`listo`), dentro de su caja no se sabe: NAN;
#   2. fuera de ellos, la capa «agua» de las teselas cargadas (mapa.cargadas): la lámina que la página dibuja a 0,11 m
#      sobre el relieve, que el material sube Mat.ALZAR_AGUA. No tiene hondura: el fondo es el relieve, 0,17 m más
#      abajo. Donde no hay tesela cargada (lejos de la cámara, a más de mapa.CARGA), NAN.
extends Node

const Mat := preload("res://materiales.gd")
const Suelo := preload("res://modelos/entorno/suelo.gd")
const BAJO_TESELA := 0.11  # m: la lámina de las teselas sobre el relieve (Y_LAYER de la página)

var _teselas := {}  # clave de la tesela -> [id de su nodo, Suelo de su capa «agua»]
var velo := true
var _velo: MeshInstance3D


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/bajo_agua.gdshader")
	q.material = sm
	_velo = MeshInstance3D.new()
	_velo.name = "bajo-el-agua"
	_velo.mesh = q
	_velo.extra_cull_margin = 16384.0
	_velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_velo.visible = false
	add_child(_velo)


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var bajo := velo and cam != null and en_agua(cam.global_position)
	if _velo.visible != bajo:
		_velo.visible = bajo
	if bajo:
		_velo.global_position = cam.global_position


# (nivel, fondo) en (x, y) de grilla, o (NAN, NAN)
func _en(x: float, y: float) -> Vector2:
	var mundo := get_parent()
	for m in mundo.get_children():
		if m.has_method("agua") and m.has_method("caja") and m.caja().has_point(Vector2(x, y)):
			if not m.get("listo"):
				return Vector2(NAN, NAN)
			var w: Vector2 = m.agua(x, y)
			if not is_nan(w.x):
				return w
			# dentro de su caja pero fuera de su agua: puede ser agua de las teselas que el modelo no recortó (su caja
			# es más grande que su recorte)
			return _tesela(x, y)
	return _tesela(x, y)


func _tesela(x: float, y: float) -> Vector2:
	var mapa: Variant = get_parent().get("mapa")
	if mapa == null:
		return Vector2(NAN, NAN)
	var k := "%d_%d" % [floori(x / mapa.tam), floori(y / mapa.tam)]
	var t: Node3D = mapa.cargadas.get(k)
	if t == null or not is_instance_valid(t) or not t.is_inside_tree():
		return Vector2(NAN, NAN)
	var c: Array = _teselas.get(k, [])
	if c.is_empty() or c[0] != t.get_instance_id():
		c = [t.get_instance_id(), Suelo.new(t, Rect2(), false, "agua")]
		_teselas[k] = c
	var h: float = (c[1] as Suelo).en(x, y)
	if is_nan(h):
		return Vector2(NAN, NAN)
	return Vector2(h + Mat.ALZAR_AGUA, h - BAJO_TESELA)


func nivel(x: float, y: float) -> float:
	return _en(x, y).x


func fondo(x: float, y: float) -> float:
	return _en(x, y).y


func profundidad(x: float, y: float) -> float:
	var w := _en(x, y)
	return 0.0 if is_nan(w.x) else w.x - w.y


# p en coordenadas de Godot (X = x, Z = -y)
func hundido(p: Vector3) -> float:
	var w := _en(p.x, -p.z)
	return -INF if is_nan(w.x) else w.x - p.y


func en_agua(p: Vector3) -> bool:
	var w := _en(p.x, -p.z)
	return not is_nan(w.x) and p.y < w.x and p.y > w.y - 0.05
