# La huella exacta de lo que arma cada modelo de cerca (modelos/*.gd): por cada malla y cada forma de colisión bajo
# él, sus triángulos y un SHA-256 de sus arreglos (posiciones, normales, colores, UV, índices y el dibujo de su
# material). Es al 3D lo que tools/hitos.py a la página: un cambio que no debe mover nada sale «igual», aunque dos
# capturas difieran por las nubes y el viento. La pide --huellas con --png (mundo.gd png()), y la guarda y compara
# `tools/modelo3d_vistas.py huellas`.
#
#   huella: catedral.gd catedral tris=41234 sha=3f9a…        # una línea por malla o colisión
#   huella: catedral.gd = nodos=2 tris=45000 sha=…           # y el total del modelo
#
# Un modelo que se arma cuando llega su tesela (raices.gd, juegos_alameda.gd, los hitos lejos de la plaza) solo sale
# si la cámara está cerca: --desde x,y. Lo que un modelo mueve o instancia (MultiMesh, las hojas de los árboles) no
# entra: solo mallas y colisiones.
extends RefCounted


static func _sha(partes: Array) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	for p in partes:
		var b := var_to_bytes(p)
		if not b.is_empty():
			h.update(b)
	return h.finish().hex_encode()


# [[nombre del nodo, triángulos, sha], …] de las mallas y colisiones bajo n, en el orden del árbol
static func de(n: Node) -> Array:
	var out := []
	var auto := RegEx.create_from_string("@(\\w+)@\\d+")  # un nodo sin nombre: @Clase@número, que cambia de una corrida a otra
	var vistas := {}
	for c in n.find_children("*", "", true, false):
		if not (c is MeshInstance3D or c is CollisionShape3D):
			continue
		var ruta := auto.sub(str(n.get_path_to(c)), "@$1", true)
		vistas[ruta] = vistas.get(ruta, 0) + 1
		if vistas[ruta] > 1:
			ruta += "#%d" % vistas[ruta]  # varios con la misma ruta: en el orden del árbol
		if c is MeshInstance3D and c.mesh != null:
			var partes := []
			var tris := 0
			for s in c.mesh.get_surface_count():
				var a: Array = c.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var idx: Variant = a[Mesh.ARRAY_INDEX]
				tris += (idx.size() if idx != null else v.size()) / 3
				for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
					if a[k] != null:
						partes.append(a[k])
				var mat: Material = c.mesh.surface_get_material(s)
				partes.append(mat.get_shader_parameter("patron") if mat is ShaderMaterial else (mat.get_class() if mat else "sin material"))
			out.append([ruta, tris, _sha(partes)])
		elif c is CollisionShape3D and c.shape is ConcavePolygonShape3D:
			var caras: PackedVector3Array = c.shape.get_faces()
			out.append([ruta, caras.size() / 3, _sha([caras])])
	return out


# imprime las huellas de los modelos (los nodos de modelos/*.gd que mundo.gd agregó)
static func imprimir(modelos: Array) -> void:
	for m in modelos:
		var archivo: String = m.get_script().resource_path.get_file()
		var hs := de(m)
		var tris := 0
		var todo := []
		for h in hs:
			print("huella: %s %s tris=%d sha=%s" % [archivo, h[0], h[1], h[2].substr(0, 16)])
			tris += h[1]
			todo.append(h[2])
		print("huella: %s = nodos=%d tris=%d sha=%s" % [archivo, hs.size(), tris, _sha(todo).substr(0, 16)])
