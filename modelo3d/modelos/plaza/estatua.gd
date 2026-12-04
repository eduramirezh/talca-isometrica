# La figura de Monseñor Manuel Larraín (la estatua de la Plaza de Armas: piezas.gd larrain()) y lo que sirve para
# esculpir una figura que se mira a un metro: superficies de anillos con normales suaves sacadas de la misma malla
# (rejilla, piel), cordones de sección redonda (cordon) y perfiles suaves leídos de una tabla (curva).
#
# La figura sale de la foto de 2005 «Talca plaza armas larrain» (la ficha: larrain2005), tomada de frente y desde abajo:
# de pie, calvo y con anteojos, la cabeza algo vuelta a su izquierda; cuello romano, muceta hasta los codos abierta al
# frente con cinco botones, la cruz pectoral colgada de una cadena sobre la faja, la faja ancha con su caída al lado
# izquierdo, la sotana abotonada que se abre hacia el ruedo, los brazos a los costados (la mano derecha algo adelante,
# con los dedos recogidos) y los zapatos asomando bajo el ruedo. Aproximado: las proporciones (la foto está en escorzo:
# se usan las de un hombre, a la escala de los 2,14 m de la figura), el rostro (rasgos genéricos: la foto lo muestra
# desde abajo, a 768 px), la espalda (sin fotos: lisa) y los pliegues.
#
# El marco de la figura: el origen entre los pies, sobre su plinto; Y arriba, el frente a +Z y la izquierda de la figura
# a +X. Los ángulos t de un anillo: 0 a +X, PI/2 al frente.
extends RefCounted

const Malla := preload("res://malla.gd")

const ALTO := 2.14  # de los pies a la coronilla


# ---- esculpir ----

# Una malla de puntos P[i][j] (filas de PackedVector3Array, todas del mismo largo) como superficie suave: la normal
# de cada punto sale de sus vecinos. vuelta: las columnas se cierran (un anillo por fila); lazo: también las filas (un
# toro). Una fila cerrada en un punto (un polo) toma la normal de la fila vecina. Hacia dónde es afuera: lejos de
# `centro` (sin él, del centro de los puntos). col: un Color, o una malla de colores como P.
static func rejilla(m: Malla, P: Array, col: Variant, vuelta := true, lazo := false, centro: Variant = null) -> void:
	var nv := P.size()
	var nt: int = P[0].size()
	var c := Vector3.ZERO
	if centro is Vector3:
		c = centro
	else:
		for i in nv:
			for j in nt:
				c += P[i][j]
		c /= nv * nt
	var N := []
	var s := 0.0
	for i in nv:
		var fila := PackedVector3Array()
		fila.resize(nt)
		var i0 := (i - 1 + nv) % nv if lazo else maxi(i - 1, 0)
		var i1 := (i + 1) % nv if lazo else mini(i + 1, nv - 1)
		for j in nt:
			var j0 := (j - 1 + nt) % nt if vuelta else maxi(j - 1, 0)
			var j1 := (j + 1) % nt if vuelta else mini(j + 1, nt - 1)
			var n: Vector3 = (P[i1][j] - P[i0][j]).cross(P[i][j1] - P[i][j0])
			if n.length_squared() > 1e-22:
				n = n.normalized()
				s += n.dot(P[i][j] - c)
			else:
				n = Vector3.ZERO
			fila[j] = n
		N.append(fila)
	var sg := 1.0 if s >= 0.0 else -1.0
	for i in nv:
		for j in nt:
			N[i][j] *= sg
	# los polos (y cualquier punto sin normal): la de la fila vecina, promediada
	for i in nv:
		for j in nt:
			if N[i][j] != Vector3.ZERO:
				continue
			var suma := Vector3.ZERO
			for k in [i - 1, i + 1]:
				if k >= 0 and k < nv:
					for jj in nt:
						suma += N[k][jj]
			N[i][j] = suma.normalized() if suma.length_squared() > 1e-12 else (P[i][j] - c).normalized()
	var ni := nv if lazo else nv - 1
	var nj := nt if vuelta else nt - 1
	var liso: bool = col is Color
	for i in ni:
		var i1 := (i + 1) % nv
		for j in nj:
			var j1 := (j + 1) % nt
			var a: Vector3 = P[i][j]
			var b: Vector3 = P[i][j1]
			var d: Vector3 = P[i1][j1]
			var e: Vector3 = P[i1][j]
			var ca: Color = col if liso else col[i][j]
			var cb: Color = col if liso else col[i][j1]
			var cd: Color = col if liso else col[i1][j1]
			var ce: Color = col if liso else col[i1][j]
			if (b - a).cross(d - a).length_squared() > 1e-18:
				m.tri_n(a, b, d, N[i][j], N[i][j1], N[i1][j1], ca, cb, cd)
			if (d - a).cross(e - a).length_squared() > 1e-18:
				m.tri_n(a, d, e, N[i][j], N[i1][j1], N[i1][j], ca, cd, ce)


# Una superficie esculpida: anillos (vs: el parámetro de cada uno, de un extremo al otro; ts: los ángulos de una
# vuelta, sin repetir el primero) cuyos puntos da f(v, t) -> Vector3, en el marco xf
static func piel(m: Malla, xf: Transform3D, vs: Array, ts: Array, f: Callable, col: Color, centro: Variant = null) -> void:
	var P := []
	for v in vs:
		var fila := PackedVector3Array()
		for t in ts:
			fila.append(xf * (f.call(v, t) as Vector3))
		P.append(fila)
	rejilla(m, P, col, true, false, centro)


# Un cordón de sección redonda por una línea de puntos (rs: un radio, o uno por punto), con k lados y marcos que no se
# tuercen de un punto al otro; sus puntas se cierran con un casquete (un dedo, una cadena) salvo en un lazo
static func cordon(m: Malla, xf: Transform3D, pts: Array, rs: Variant, k: int, col: Color, lazo := false) -> void:
	var n := pts.size()
	var tg := []
	for i in n:
		var a: Vector3 = pts[(i - 1 + n) % n] if lazo else pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[(i + 1) % n] if lazo else pts[mini(i + 1, n - 1)]
		tg.append((b - a).normalized())
	var ref := Vector3.RIGHT if absf(tg[0].x) < 0.9 else Vector3.UP
	var u: Vector3 = (ref - tg[0] * ref.dot(tg[0])).normalized()
	var P := []
	var radio := func(i: int) -> float: return rs[i] if rs is Array else rs
	if not lazo:  # el casquete del comienzo: un polo y un anillo a medio radio
		var r0: float = radio.call(0)
		P.append(_anillo(xf, pts[0] - tg[0] * r0, u, tg[0], 0.0, k))
		P.append(_anillo(xf, pts[0] - tg[0] * r0 * 0.7, u, tg[0], r0 * 0.7, k))
	for i in n:
		u = (u - tg[i] * u.dot(tg[i])).normalized()
		P.append(_anillo(xf, pts[i], u, tg[i], radio.call(i), k))
	if not lazo:
		var r1: float = radio.call(n - 1)
		P.append(_anillo(xf, pts[n - 1] + tg[n - 1] * r1 * 0.7, u, tg[n - 1], r1 * 0.7, k))
		P.append(_anillo(xf, pts[n - 1] + tg[n - 1] * r1, u, tg[n - 1], 0.0, k))
	rejilla(m, P, col, true, lazo)


static func _anillo(xf: Transform3D, c: Vector3, u: Vector3, w: Vector3, r: float, k: int) -> PackedVector3Array:
	var q := w.cross(u)
	var o := PackedVector3Array()
	for j in k:
		var t := TAU * j / k
		o.append(xf * (c + (u * cos(t) + q * sin(t)) * r))
	return o


# los ángulos de una vuelta: cada `paso`, y más juntos en las zonas [t0, t1, paso fino] (dentro de 0..TAU)
static func angulos(paso: float, zonas := []) -> Array:
	var ts := []
	var t := 0.0
	while t < TAU - paso * 0.3:
		ts.append(t)
		var p := paso
		for z in zonas:
			if t >= z[0] - 1e-9 and t < z[1] - 1e-9:
				p = minf(p, z[2])
		t += p
	return ts


# de a hasta b (los dos incluidos) cada `paso`, más o menos
static func tramo(a: float, b: float, paso: float) -> Array:
	var n := maxi(int(round(absf(b - a) / paso)), 1)
	var o := []
	for i in n + 1:
		o.append(lerpf(a, b, float(i) / n))
	return o


# la columna c de una tabla de filas [y, …] ordenadas por y, en y: un cúbico de Hermite por tramos (suave en y)
static func curva(tabla: Array, y: float, c: int) -> float:
	var n := tabla.size()
	if y <= tabla[0][0]:
		return tabla[0][c]
	if y >= tabla[n - 1][0]:
		return tabla[n - 1][c]
	var i := 0
	while y > tabla[i + 1][0]:
		i += 1
	var h: float = tabla[i + 1][0] - tabla[i][0]
	var u: float = (y - tabla[i][0]) / h
	var m0 := _pendiente(tabla, i, c)
	var m1 := _pendiente(tabla, i + 1, c)
	var u2 := u * u
	var u3 := u2 * u
	return (2 * u3 - 3 * u2 + 1) * tabla[i][c] + (u3 - 2 * u2 + u) * h * m0 + (-2 * u3 + 3 * u2) * tabla[i + 1][c] + (u3 - u2) * h * m1


static func _pendiente(tabla: Array, i: int, c: int) -> float:
	var n := tabla.size()
	var a := 0.0
	var k := 0
	if i > 0:
		a += (tabla[i][c] - tabla[i - 1][c]) / (tabla[i][0] - tabla[i - 1][0])
		k += 1
	if i < n - 1:
		a += (tabla[i + 1][c] - tabla[i][c]) / (tabla[i + 1][0] - tabla[i][0])
		k += 1
	return a / k


# una elipse más cuadrada (n > 2) de semiejes rx, rz en el ángulo t
static func _super(rx: float, rz: float, t: float, n: float) -> Vector2:
	var c := cos(t)
	var s := sin(t)
	return Vector2(rx * signf(c) * pow(absf(c), 2.0 / n), rz * signf(s) * pow(absf(s), 2.0 / n))


# ---- la figura ----

# [y, rx, rz, dz]: el alto, los semiejes (a lo ancho y de frente) y el avance del centro
const SOTANA := [[0.10, 0.345, 0.295, 0.0], [0.2, 0.33, 0.282, 0.0], [0.5, 0.29, 0.236, -0.005], [0.95, 0.246, 0.196, -0.015],
	[1.2, 0.226, 0.176, -0.02], [1.34, 0.226, 0.17, -0.02], [1.5, 0.236, 0.165, -0.015]]
const MUCETA := [[1.36, 0.384, 0.206, 0.0], [1.42, 0.378, 0.203, 0.0], [1.52, 0.362, 0.197, 0.0], [1.61, 0.338, 0.187, -0.002],
	[1.68, 0.305, 0.171, -0.006], [1.73, 0.262, 0.149, -0.01], [1.77, 0.196, 0.121, -0.012], [1.795, 0.118, 0.093, -0.012],
	[1.812, 0.075, 0.08, -0.01]]
# [y, cx, cz, rx, rz]: las mangas, del puño al hombro (el brazo izquierdo; el derecho lleva el antebrazo más adelante)
const MANGA_IZQ := [[1.03, 0.312, 0.04, 0.064, 0.068], [1.1, 0.312, 0.03, 0.062, 0.066], [1.2, 0.31, 0.008, 0.067, 0.071],
	[1.34, 0.3, -0.014, 0.074, 0.079], [1.5, 0.288, -0.01, 0.079, 0.082]]
const MANGA_DER := [[1.05, -0.312, 0.085, 0.064, 0.068], [1.12, -0.313, 0.066, 0.062, 0.066], [1.22, -0.311, 0.03, 0.067, 0.071],
	[1.35, -0.3, -0.01, 0.074, 0.079], [1.5, -0.288, -0.01, 0.079, 0.082]]


# la sotana a la altura y, en el ángulo t: se abre hacia el ruedo con pliegues, y lleva la tapeta de los botones al frente
static func _sotana(y: float, t: float) -> Vector3:
	var rx := curva(SOTANA, y, 1)
	var rz := curva(SOTANA, y, 2)
	var k := pow(1.0 - smoothstep(0.1, 1.2, y), 1.4)
	var a := wrapf(t - PI / 2, -PI, PI)
	var pl := (0.6 * sin(5.0 * t + 0.7) + 0.4 * sin(9.0 * t + 2.1)) * (1.0 - 0.85 * exp(-pow(a / 0.32, 2.0)))
	var r := 1.0 + 0.06 * k * pl
	var tap := 0.005 * exp(-pow(rx * cos(t) / 0.026, 4.0)) if sin(t) > 0.0 else 0.0
	return Vector3(rx * r * cos(t), y, curva(SOTANA, y, 3) + (rz * r + tap) * sin(t))


# la muceta: una esclavina sobre los hombros, más cuadrada que la sotana, con la tapeta de sus botones
static func _muceta(y: float, t: float) -> Vector3:
	var q := _super(curva(MUCETA, y, 1), curva(MUCETA, y, 2), t, 2.5)
	var tap := 0.004 * exp(-pow(q.x / 0.024, 4.0)) if sin(t) > 0.0 else 0.0
	return Vector3(q.x, y, curva(MUCETA, y, 3) + q.y + tap)


# el ángulo de la muceta en que su frente pasa por x a la altura y
static func _t_muceta(y: float, x: float) -> float:
	return acos(clampf(signf(x) * pow(absf(x) / curva(MUCETA, y, 1), 1.25), -1.0, 1.0))


# La cabeza, en su marco (el origen entre las orejas): un elipsoide más angosto en la mandíbula y más largo atrás, con
# los rasgos como relieves sobre él (a: el ángulo desde el frente; cada rasgo, una campana en a y en y)
static func _cabeza(y: float, t: float) -> Vector3:
	var sv := clampf(y / 0.143, -1.0, 1.0)
	var cf := pow(maxf(1.0 - sv * sv, 0.0), 0.4)
	var a := absf(wrapf(t - PI / 2, -PI, PI))
	var ax := 0.094 * (1.0 - 0.2 * pow(clampf(-sv, 0.0, 1.0), 1.5))
	var az := 0.108 if sin(t) >= 0.0 else 0.118
	var g := func(a0: float, y0: float, sa: float, sy: float) -> float:
		return exp(-pow((a - a0) / sa, 2.0) - pow((y - y0) / sy, 2.0))
	var d := 0.0
	d += 0.031 * g.call(0.0, -0.018, 0.17, 0.019) + 0.019 * g.call(0.0, 0.012, 0.11, 0.026)   # la nariz: la punta y el dorso
	d += 0.008 * g.call(0.2, -0.026, 0.09, 0.011)                                              # sus aletas
	d += 0.007 * g.call(0.38, 0.047, 0.33, 0.011) + 0.004 * g.call(0.0, 0.045, 0.15, 0.012)    # las cejas y el entrecejo
	d += -0.011 * g.call(0.4, 0.022, 0.2, 0.013) + 0.006 * g.call(0.4, 0.02, 0.11, 0.008)      # las cuencas y los ojos
	d += 0.006 * g.call(0.72, -0.012, 0.3, 0.022) - 0.004 * g.call(0.5, -0.05, 0.2, 0.02)      # los pómulos y el surco
	d += 0.007 * g.call(0.0, -0.058, 0.3, 0.007) + 0.006 * g.call(0.0, -0.073, 0.26, 0.007)    # los labios
	d += -0.006 * g.call(0.0, -0.0655, 0.33, 0.0028)                                           # la boca
	d += 0.014 * g.call(0.0, -0.108, 0.3, 0.02) + 0.006 * g.call(1.25, -0.085, 0.3, 0.025)     # el mentón y la quijada
	d += 0.021 * g.call(1.66, 0.004, 0.14, 0.034) - 0.006 * g.call(1.56, 0.004, 0.05, 0.018)   # las orejas
	return Vector3(ax * cf * cos(t), y, az * cf * sin(t)) + Vector3(cos(t), 0.0, sin(t)) * d * minf(1.0, cf * 3.0)


# la figura entera como una malla, del color `col` (el hormigón; la faja, la cruz y los zapatos, un tono más oscuros)
static func larrain(col: Color) -> Malla:
	var m := Malla.new()
	var I := Transform3D.IDENTITY
	var c2 := col * 0.94
	c2.a = 1.0
	var frente := [[PI / 2 - 0.14, PI / 2 + 0.14, 0.035]]
	var ts := angulos(TAU / 44, frente)

	# el plinto de la figura: una losa baja de canto redondeado, y los zapatos
	piel(m, I, [0, 1, 2, 3], angulos(TAU / 28), func(v: int, t: float) -> Vector3:
		var q: Vector2 = _super(0.42, 0.36, t, 4.0) * float([1.0, 1.0, 0.97, 0.0][v])
		return Vector3(q.x, float([-0.035, -0.008, 0.0, 0.0][v]), q.y + 0.03), col * 0.97)
	for s in [-1.0, 1.0]:
		piel(m, I, [0.0, 0.3, 0.55, 0.75, 0.9, 0.98, 1.0], angulos(TAU / 14), func(v: float, t: float) -> Vector3:
			var gq := pow(1.0 - v * v, 0.45)
			var largo := 0.15 if sin(t) > 0.0 else 0.11  # la punta, más larga que el talón
			return Vector3(s * 0.115 + 0.062 * gq * cos(t), 0.105 * v * (1.0 - 0.35 * maxf(sin(t), 0.0)), 0.2 + largo * gq * sin(t)), c2)

	# la sotana, cerrada por debajo del ruedo (se mira desde el suelo)
	var filas := [-3.0, -2.0, -1.0] + tramo(0.1, 0.26, 0.04) + tramo(0.34, 1.46, 0.08)
	piel(m, I, filas, ts, func(v: float, t: float) -> Vector3:
		if v < 0.0:
			var q := _sotana(0.1, t)
			var e: float = [0.955, 0.8, 0.0][int(-v) - 1]
			return Vector3(q.x * e, [0.106, 0.2, 0.23][int(-v) - 1], q.z * e)
		return _sotana(v + (0.012 * sin(3.0 * t + 1.0) if v < 0.11 else 0.0), t), col)
	# la faja, y su caída al lado izquierdo
	piel(m, I, [1.213, 1.217, 1.25, 1.3, 1.341, 1.345], ts, func(y: float, t: float) -> Vector3:
		var e := 0.0 if y < 1.215 or y > 1.343 else 0.014
		return _sotana(y, t) + Vector3(cos(t), 0.0, sin(t)) * e, c2)
	var caida := []
	for y in tramo(1.24, 0.74, 0.05):
		var fila := PackedVector3Array()
		for sc in [[-0.058, 0.0], [-0.052, 0.012], [0.0, 0.015], [0.052, 0.012], [0.058, 0.0]]:
			var t: float = PI / 2 - 0.58 + sc[0] / 0.24
			var e: float = sc[1] if y > 0.745 else 0.0
			fila.append(_sotana(y, t) + Vector3(cos(t), 0.0, sin(t)) * e)
		caida.append(fila)
	rejilla(m, caida, c2, false, false, Vector3(0.0, 1.0, 0.0))
	# los botones de la sotana, bajo la faja
	for k in 11:
		var y := 1.165 - k * 0.096
		_boton(m, _sotana(y, PI / 2), 0.0145, c2)

	# las mangas, con la vuelta del puño, y las manos
	for tabla in [MANGA_IZQ, MANGA_DER]:
		var y0: float = tabla[0][0]
		piel(m, I, [-2.0, -1.0] + tramo(y0, y0 + 0.075, 0.025) + [y0 + 0.079] + tramo(y0 + 0.12, 1.5, 0.06), angulos(TAU / 18),
			func(v: float, t: float) -> Vector3:
				var y := y0 if v < 0.0 else v
				var e := 0.007 if y < y0 + 0.077 else 0.0
				var k: float = 1.0 if v >= 0.0 else [0.8, 0.0][int(-v) - 1]
				return Vector3(curva(tabla, y, 1) + (curva(tabla, y, 3) + e) * k * cos(t), y + (0.0 if v >= 0.0 else 0.02),
					curva(tabla, y, 2) + (curva(tabla, y, 4) + e) * k * sin(t)), col)
	_mano(m, Vector3(0.312, 1.03, 0.042), 1.0, 0.012, col)
	_mano(m, Vector3(-0.312, 1.05, 0.088), -1.0, 0.05, col)

	# la muceta, cerrada por debajo, y sus cinco botones
	piel(m, I, [-3.0, -2.0, -1.0] + tramo(1.36, 1.6, 0.04) + tramo(1.63, 1.812, 0.026), ts, func(v: float, t: float) -> Vector3:
		if v < 0.0:
			var q := _muceta(1.36, t)
			var e: float = [0.965, 0.9, 0.0][int(-v) - 1]
			return Vector3(q.x * e, [1.364, 1.4, 1.41][int(-v) - 1], q.z * e)
		return _muceta(v, t), col)
	for k in 5:
		_boton(m, _muceta(1.725 - k * 0.076, PI / 2), 0.014, c2)

	# la cadena y la cruz pectoral, sobre la faja
	var zf := _sotana(1.29, PI / 2).z + 0.014
	for s in [-1.0, 1.0]:
		var pts := []
		for k in 12:
			var u := k / 11.0
			var y := lerpf(1.79, 1.372, u)
			pts.append(_muceta(y, _t_muceta(y, s * lerpf(0.066, 0.007, u))) + Vector3(0.0, 0.0, 0.004))
		pts.append(Vector3(s * 0.004, 1.35, zf + 0.012))
		cordon(m, I, pts, 0.0052, 5, c2)
	m.bloque(Vector3(0.0, 1.287, zf + 0.008), Vector3(0.03, 0.122, 0.016), c2)
	m.bloque(Vector3(0.0, 1.31, zf + 0.008), Vector3(0.086, 0.03, 0.016), c2)

	# el cuello romano y el cuello
	piel(m, I, [1.8, 1.83, 1.846, 1.848, 1.9, 1.94], angulos(TAU / 20), func(y: float, t: float) -> Vector3:
		var k := 1.0 if y < 1.847 else 0.8
		return Vector3(0.071 * k * cos(t), y, 0.005 + 0.077 * k * sin(t)), col)

	# la cabeza: algo vuelta a su izquierda y levantada, calva, con anteojos
	var xc := Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, -0.07), Vector3(0.0, 1.997, 0.012))
	var tc := angulos(0.2, [[0.0, 0.52, 0.07], [0.52, PI - 0.52, 0.045], [PI - 0.52, PI + 0.43, 0.07], [TAU - 0.43, TAU, 0.07]])
	var yc := [-0.143, -0.139, -0.132] + tramo(-0.125, 0.065, 0.005) + [0.075, 0.087, 0.1, 0.112, 0.124, 0.134, 0.14, 0.143]
	piel(m, xc, yc, tc, _cabeza, col)
	var puente := []
	for s in [1.0, -1.0]:
		var ojo := _cabeza(0.02, PI / 2 - s * 0.4)
		var nn := Vector3(s * 0.28, 0.0, 1.0).normalized()
		var lado := Vector3.UP.cross(nn).normalized()  # hacia la nariz en un ojo y hacia la oreja en el otro
		var cen := Vector3(ojo.x, 0.019, ojo.z + 0.017)
		var aro := []
		for k in 16:
			var f := TAU * k / 16
			aro.append(cen + (Vector3.UP * sin(f) + lado * cos(f)) * 0.0275)
		cordon(m, xc, aro, 0.0042, 5, c2, true)
		var afuera := cen + lado * 0.0275 * signf(lado.x * s)
		puente.append(cen - lado * 0.0275 * signf(lado.x * s))
		# la patilla: del aro a la oreja, pegada a la sien
		var sien := _cabeza(0.03, PI / 2 - s * 1.05) + Vector3(s * 0.006, 0.0, 0.0)
		var oreja := _cabeza(0.036, PI / 2 - s * 1.6) + Vector3(s * 0.004, 0.0, 0.0)
		cordon(m, xc, [afuera, sien, oreja], 0.0036, 4, c2)
	var nariz := _cabeza(0.03, PI / 2)
	cordon(m, xc, [puente[0], Vector3(0.0, 0.03, nariz.z + 0.008), puente[1]], 0.004, 4, c2)
	return m


# un botón: un casquete bajo sobre el punto c de una superficie que mira al frente
static func _boton(m: Malla, c: Vector3, r: float, col: Color) -> void:
	var P := []
	for f in [PI / 2, PI / 3, PI / 6, 0.0]:
		var fila := PackedVector3Array()
		for j in 8:
			var t := TAU * j / 8
			fila.append(c + Vector3(r * sin(f) * cos(t), r * sin(f) * sin(t), 0.55 * r * cos(f)))
		P.append(fila)
	rejilla(m, P, col, true, false, c - Vector3(0.0, 0.0, 0.05))


# Una mano que cuelga con la palma hacia el muslo, desde la muñeca w: lado +1 la izquierda (a +X), −1 la derecha;
# recoge: cuánto se doblan los dedos hacia adelante (m en la punta)
static func _mano(m: Malla, w: Vector3, lado: float, recoge: float, col: Color) -> void:
	var I := Transform3D.IDENTITY
	var pc := w + Vector3(0.0, -0.068, 0.004)
	# la palma: un elipsoide chato, y la muñeca que entra en la manga
	piel(m, I, tramo(-1.0, 1.0, 0.25), angulos(TAU / 12), func(v: float, t: float) -> Vector3:
		var k := sqrt(maxf(1.0 - v * v, 0.0))
		return pc + Vector3(0.025 * k * cos(t), 0.072 * v, 0.047 * k * sin(t)), col)
	cordon(m, I, [w + Vector3(0.0, 0.03, 0.0), w + Vector3(0.0, -0.03, 0.002)], 0.03, 8, col)
	var largos := [0.082, 0.092, 0.085, 0.068]
	for k in 4:
		var z := 0.034 - k * 0.0215
		var b := pc + Vector3(0.0, -0.058, z)
		var l: float = largos[k]
		var adentro := -lado * 0.5
		cordon(m, I, [b, b + Vector3(adentro * 0.012, -l * 0.5, recoge * 0.35),
			b + Vector3(adentro * 0.04 - lado * recoge * 0.2, -l + recoge * 0.5, recoge)], [0.0125, 0.012, 0.0105], 6, col)
	var bp := pc + Vector3(-lado * 0.004, 0.012, 0.04)
	cordon(m, I, [bp, bp + Vector3(-lado * 0.008, -0.04, 0.02), bp + Vector3(-lado * 0.016, -0.078, 0.022 + recoge * 0.4)],
		[0.0155, 0.014, 0.012], 6, col)
