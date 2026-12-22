"""Un conteo hecho en la esquina: lo revisa, lo expande a la hora con su incertidumbre y lo escribe en su JSON.

    python3 transito/sim/conteo.py 2n-34o conteo.csv [otro.csv ...]                      # revisa y resume; no escribe
    python3 transito/sim/conteo.py 2n-34o conteo.csv --escenario tarde --escribir        # reemplaza ese escenario
        [--desde 18:00] [--hasta 19:00]     la hora a usar (si no, la de más tránsito entre las contadas)
        [--sin-giros]                       no toca los giros y pesados generales ni el reparto del barrido

Solo biblioteca estándar. Cómo contar: transito/CONTEO.md; quien anota: informes/<esquina>/contador.html.

**El archivo** (CSV, con coma o punto y coma): líneas «# clave: valor» (esquina, quien, metodo, sintetico, nota) y una
fila por intervalo y rama de llegada:
    fecha,inicio,minutos,rama,izq_liv,izq_pes,recto_liv,recto_pes,der_liv,der_pes,peatones,cola_ini,cola_fin
    2027-04-06,18:00,15,S,...
izq, recto y der son los vehículos que entraron al cruce desde esa rama, por giro (livianos y pesados; una vuelta en U es
izquierda); peatones, los que cruzaron esa rama; cola_ini y cola_fin, los vehículos detenidos al empezar y al terminar.
Vacío es «no se contó», 0 es «no pasó ninguno». Varios archivos se juntan (dos personas, varios días); la misma rama
a la misma hora en dos archivos es un error.

**La hora.** De cada rama: vehículos / minutos contados x 60, más lo que creció su cola en la hora: quien llegó y sigue
en la fila no pasó, pero es demanda (con el PARE saturado, contar los que pasan mide la capacidad, no el tránsito).

**La incertidumbre** (1 desviación, relativa) suma en cuadrados cuatro partes. La primera es estadística; las otras son
supuestos razonables, no medidos en Talca (constantes abajo):
    muestra   (1 - f)/n: contar n vehículos en una fracción f de la hora (llegadas de Poisson)
    cuartos   CV_CUARTO² x (1 - f) x 15/minutos: los cuartos de una misma hora no son iguales
    conteo    ERR_CONTEO²: equivocarse al contar
    día       CV_DIA²/días: otro día hábil no trae lo mismo
Con eso sortea SORTEOS conteos posibles y dice en qué parte de ellos gana la rotonda con los dos métodos (umbrales.py).

**Lo que escribe** (--escribir): copia los archivos a transito/conteos/<esquina>/; agrega el conteo a `conteos` (fecha,
hora, quién, método, minutos y vehículos contados, peatones, cola); el escenario queda con `origen` "medido", el id de su
conteo, sus giros y sus pesados, y guarda lo supuesto en `supuesto_antes`; los escenarios derivados de él se
recalculan; y los giros y pesados generales y el reparto del barrido pasan a los medidos, con su `giros_origen`. Los demás
escenarios siguen «supuestos». Después: experiments.py, anim.py y pack.py. Un conteo sintético (# sintetico: si) no se
escribe nunca en el repositorio: solo en una copia fuera de git (ensayo.py).
"""
import argparse
import csv
import datetime as dt
import io
import json
import math
import os
import random
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import esquina  # noqa: E402
import umbrales  # noqa: E402

MOV = {"izq": "L", "recto": "T", "der": "R"}
CUENTAS = [f"{m}_{t}" for m in MOV for t in ("liv", "pes")]
CAMPOS = ["fecha", "inicio", "minutos", "rama"] + CUENTAS + ["peatones", "cola_ini", "cola_fin"]
CV_CUARTO, ERR_CONTEO, CV_DIA = 0.10, 0.03, 0.10
SORTEOS = 1000
DIAS = ("lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo")
HORA = 60


class Malo(Exception):
    pass


def hhmm(m):
    return f"{int(m) // 60:02}:{int(m) % 60:02}"


def minutos(t):
    h, m = t.strip().split(":")[:2]
    h, m = int(h), int(m)
    if not (0 <= h < 24 and 0 <= m < 60):
        raise ValueError(t)
    return h * 60 + m


def leer(path, E):
    """(cabecera, filas) de un CSV; Malo con todos los errores juntos"""
    with open(path, encoding="utf-8-sig") as f:
        lineas = f.read().splitlines()
    cab, datos, err = {}, [], []
    for i, ln in enumerate(lineas, 1):
        if ln.lstrip(' "').startswith("#"):
            k, _, v = ln.strip(' ";,').lstrip("#").partition(":")
            if v.strip():
                cab[k.strip().lower()] = v.strip()
        elif ln.strip(" ;,"):
            datos.append((i, ln))
    n = os.path.basename(path)
    if not datos:
        raise Malo(f"{n}: sin filas")
    sep = ";" if datos[0][1].count(";") > datos[0][1].count(",") else ","
    campos = [c.strip().lower() for c in next(csv.reader(io.StringIO(datos[0][1]), delimiter=sep))]
    falta = [c for c in CAMPOS[:10] if c not in campos]
    if falta:
        raise Malo(f"{n}: a la primera fila le faltan las columnas {', '.join(falta)}")
    if cab.get("esquina") != E["id"]:
        err.append(f"{n}: dice ser de la esquina «{cab.get('esquina', '?')}», no de {E['id']} (línea «# esquina: {E['id']}»)")
    if not cab.get("quien"):
        err.append(f"{n}: falta quién contó (línea «# quien: ...»; basta con iniciales)")
    if cab.get("sintetico", "no").lower() not in ("no", "si", "sí"):
        err.append(f"{n}: «# sintetico:» debe ser si o no")
    filas = []
    for i, ln in datos[1:]:
        c = dict(zip(campos, (x.strip() for x in next(csv.reader(io.StringIO(ln), delimiter=sep)))))
        try:
            x = {"fecha": dt.date.fromisoformat(c["fecha"]), "ini": minutos(c["inicio"]),
                 "min": float(c["minutos"].replace(",", ".")), "rama": c["rama"].upper(),
                 "archivo": n, "linea": i}
            for k in CUENTAS + ["peatones", "cola_ini", "cola_fin"]:
                x[k] = int(c[k]) if c.get(k) else None
        except (KeyError, ValueError) as e:
            err.append(f"{n}:{i}: no se entiende ({e})")
            continue
        vistas = [x[k] is not None for k in CUENTAS]
        if x["rama"] not in esquina.CLAVES:
            err.append(f"{n}:{i}: la rama «{c['rama']}» no es una de {', '.join(esquina.CLAVES)}")
        if not 0 < x["min"] <= HORA:
            err.append(f"{n}:{i}: {x['min']} minutos (un intervalo es de más de 0 y hasta 60)")
        if any(vistas) and not all(vistas):
            err.append(f"{n}:{i}: hay giros vacíos y otros con número: si no pasó ninguno, es 0")
        if any((x[k] or 0) < 0 for k in CUENTAS + ["peatones", "cola_ini", "cola_fin"]):
            err.append(f"{n}:{i}: números negativos")
        if x["fecha"] > dt.date.today():
            err.append(f"{n}:{i}: la fecha {x['fecha']} no ha llegado")
        x["n"] = sum(x[k] for k in CUENTAS) if all(vistas) else None
        if x["n"] is not None and x["n"] / x["min"] * 60 > 2000:
            err.append(f"{n}:{i}: {x['n']} vehículos en {x['min']:g} min son más de 2.000 veh/h: no caben en una pista")
        filas.append(x)
    if err:
        raise Malo("\n".join(err))
    return cab, filas


def juntar(E, paths):
    cabs, filas = [], []
    for p in paths:
        c, f = leer(p, E)
        cabs.append(c)
        filas += f
    err = []
    por = {}
    for x in sorted(filas, key=lambda x: (x["fecha"], x["rama"], x["ini"])):
        a = por.get((x["fecha"], x["rama"]))
        if a and x["ini"] < a["ini"] + a["min"] - 1.01:   # inicio va en minutos enteros
            err.append(f"{x['archivo']}:{x['linea']}: {x['rama']} a las {hhmm(x['ini'])} se cruza con {a['archivo']}:{a['linea']}")
        por[x["fecha"], x["rama"]] = x
    if len({c.get("sintetico", "no").lower() for c in cabs}) > 1:
        err.append("mezcla archivos sintéticos y reales")
    if err:
        raise Malo("\n".join(err))
    return cabs, filas


def en_ventana(filas, desde, hasta):
    return [x for x in filas if desde <= x["ini"] < hasta and x["ini"] + x["min"] <= hasta + 2]


def tasas(filas):
    """{rama: veh/h que pasaron} o None si falta una rama"""
    t = {}
    for k in esquina.CLAVES:
        f = [x for x in filas if x["rama"] == k and x["n"] is not None]
        if not f:
            return None
        t[k] = sum(x["n"] for x in f) / sum(x["min"] for x in f) * 60
    return t


def ventana(filas, desde=None, hasta=None):
    """la hora que se usa: la pedida, o la de más tránsito entre las que tienen las cuatro ramas"""
    if desde is not None:
        return desde, hasta if hasta is not None else desde + HORA
    fechas = {x["fecha"] for x in filas}
    mejor = None
    for d in sorted({x["ini"] for x in filas}):
        por = [en_ventana([x for x in filas if x["fecha"] == f], d, d + HORA) for f in fechas]
        ts = [tasas(p) for p in por]
        if None in ts:
            continue
        # antes el tiempo contado que el tránsito: una hora entera vale más que un cuarto suelto con más autos
        clave = (round(min(sum(x["min"] for x in p if x["n"] is not None) for p in por) / 5), sum(sum(t.values()) for t in ts))
        if mejor is None or clave > mejor[0]:
            mejor = (clave, d)
    if mejor is None:
        raise Malo("ninguna hora tiene las cuatro ramas contadas todos los días (con --desde y --hasta puede elegirla)")
    return mejor[1], mejor[1] + HORA


def resumir(E, cabs, filas, desde=None, hasta=None):
    desde, hasta = ventana(filas, desde, hasta)
    F = en_ventana(filas, desde, hasta)
    fechas = sorted({x["fecha"] for x in F})
    largo = hasta - desde
    if largo <= 0 or largo > 120:
        raise Malo(f"la hora va de {hhmm(desde)} a {hhmm(hasta)}: debe durar entre 1 y 120 minutos")
    vol, giros, sigma, n, mins, crece, espera, ped = {}, {}, {}, {}, {}, {}, {}, {}
    for k in esquina.CLAVES:
        dia = []
        for d in fechas:
            f = sorted((x for x in F if x["fecha"] == d and x["rama"] == k), key=lambda x: x["ini"])
            v = [x for x in f if x["n"] is not None]
            if not v:
                raise Malo(f"el {d} entre {hhmm(desde)} y {hhmm(hasta)} no se contó la rama {k} ({E['ramas'][k]['nombre']})")
            mm = sum(x["min"] for x in v)
            q = [c for x in f for c in (x["cola_ini"], x["cola_fin"]) if c is not None]
            t0 = next((x["ini"] for x in f if x["cola_ini"] is not None or x["cola_fin"] is not None), None)
            t1 = next((x["ini"] + x["min"] for x in reversed(f) if x["cola_fin"] is not None), None)
            cr = (q[-1] - q[0]) / (t1 - t0) * 60 if len(q) > 1 and t1 and t1 - t0 >= 5 else 0.0
            pasan = sum(x["n"] for x in v) / mm * 60
            dia.append({"n": sum(x["n"] for x in v), "min": mm, "pasan": pasan, "crece": cr, "q": q})
        tot = {m: sum(x[f"{m}_liv"] + x[f"{m}_pes"] for x in F if x["rama"] == k and x["n"] is not None) for m in MOV}
        n[k], mins[k] = sum(x["n"] for x in dia), sum(x["min"] for x in dia)
        if n[k] == 0:
            raise Malo(f"la rama {k} no tuvo ningún vehículo: sin eso no hay giros que calcular")
        vol[k] = max(1, round(sum(max(x["pasan"] + x["crece"], 0) for x in dia) / len(dia)))
        crece[k] = sum(x["crece"] for x in dia) / len(dia)
        r = {m: round(tot[m] / n[k], 3) for m in ("izq", "der")}
        giros[k] = {"R": r["der"], "T": round(1 - r["der"] - r["izq"], 3), "L": r["izq"]}
        f = min(1, mins[k] / (largo * len(fechas)))
        sigma[k] = {"muestra": math.sqrt((1 - f) / n[k]), "cuartos": CV_CUARTO * math.sqrt((1 - f) * 15 / mins[k])}
        q = [c for x in dia for c in x["q"]]
        if len(q) >= 3:
            espera[k] = {"cola_media": round(sum(q) / len(q), 1), "cola_max": max(q), "lecturas": len(q),
                         "espera_s": round(sum(q) / len(q) / max(vol[k] - max(crece[k], 0), 1) * 3600)}
        p = [x for x in F if x["rama"] == k and x["peatones"] is not None]
        if p:
            ped[k] = round(sum(x["peatones"] for x in p) / sum(x["min"] for x in p) * 60)
    pes = sum(x[f"{m}_pes"] for x in F if x["n"] is not None for m in MOV) / sum(n.values())
    cu = {}
    for x in F:   # el factor de hora punta, solo con las cuatro ramas contadas toda la hora
        if x["n"] is not None:
            cu[x["fecha"], (x["ini"] - desde) // 15] = cu.get((x["fecha"], (x["ini"] - desde) // 15), 0) + x["n"]
    completa = largo == HORA and all(mins[k] >= 0.97 * HORA * len(fechas) for k in mins) and len(cu) == 4 * len(fechas)
    fhp = None
    if completa:
        fhp = round(sum(sum(cu[d, i] for i in range(4)) / (4 * max(cu[d, i] for i in range(4))) for d in fechas) / len(fechas), 2)
    return {"desde": desde, "hasta": hasta, "fechas": fechas, "vol": vol, "giros": giros, "pesados": round(pes, 3), "n": n,
            "min": {k: round(v, 1) for k, v in mins.items()}, "sigma": sigma, "crece": crece, "espera": espera,
            "peatones": ped, "fhp": fhp, "quien": sorted({c["quien"] for c in cabs}),
            "metodo": sorted({c.get("metodo", "no dice") for c in cabs}), "nota": [c["nota"] for c in cabs if c.get("nota")],
            "sintetico": cabs[0].get("sintetico", "no").lower() != "no"}


def sorteos(R, semilla=1):
    """SORTEOS volúmenes posibles para un día hábil cualquiera a esa hora"""
    rnd = random.Random(semilla)
    comun = math.hypot(ERR_CONTEO, CV_DIA / math.sqrt(len(R["fechas"])))
    for _ in range(SORTEOS):
        g = rnd.gauss(1, comun)
        yield {k: max(1.0, v * g * rnd.gauss(1, math.hypot(*R["sigma"][k].values()))) for k, v in R["vol"].items()}


def intervalo(R, ramas, dia=True):
    """el medio ancho del intervalo de 95 % del total de esas ramas, en veh/h"""
    propia = sum((R["vol"][k] * math.hypot(*R["sigma"][k].values())) ** 2 for k in ramas)
    comun = math.hypot(ERR_CONTEO, CV_DIA / math.sqrt(len(R["fechas"])) if dia else 0)
    return 1.96 * math.sqrt(propia + (sum(R["vol"][k] for k in ramas) * comun) ** 2)


def avisos(R):
    out = []
    for d in R["fechas"]:
        if d.weekday() in (0, 4, 5, 6):
            out.append(f"{d} fue {DIAS[d.weekday()]}: para un día típico, martes a jueves")
        if d.month in (1, 2) or (d.month, d.day) >= (12, 10) or (d.month, d.day) <= (3, 14):
            out.append(f"{d} es de vacaciones (colegios y universidades): el tránsito normal es de mediados de marzo en adelante; "
                       "sirve como piso, no como la punta típica")
        elif (d.month, d.day) >= (9, 14) and (d.month, d.day) <= (9, 21):
            out.append(f"{d} es de la semana del 18 de septiembre")
        elif (d.month, d.day) >= (6, 18) and (d.month, d.day) <= (7, 20):
            out.append(f"{d}: revise que no haya sido vacaciones de invierno")
    for k in esquina.CLAVES:
        if R["n"][k] < 50:
            e = 100 * 1.96 * math.sqrt(0.25 / R["n"][k])
            out.append(f"{k}: solo {R['n'][k]} vehículos: sus giros tienen hasta ±{e:.0f} puntos")
        if R["crece"][k] > 0.1 * R["vol"][k]:
            out.append(f"{k}: la cola creció {R['crece'][k]:.0f} veh/h: el PARE no alcanzó a sacar lo que llegó; "
                       "la demanda es la suma, y no se ve lo que se fue por otra calle")
    if R["pesados"] > 0.2:
        out.append(f"{100 * R['pesados']:.0f} % de pesados es mucho: ¿se contaron colectivos o camionetas como pesados?")
    if R["fhp"] and R["fhp"] < 0.7:
        out.append(f"factor de hora punta {R['fhp']}: un cuarto muy distinto de los otros; revise si pasó algo (choque, corte)")
    return out


def informar(E, R):
    M, m = umbrales.totales(E, R["vol"])
    P, Q = umbrales.calle(E, "principal"), umbrales.calle(E, "secundaria")
    if R["sintetico"]:
        print("*** CONTEO SINTÉTICO: números inventados para probar, no dicen nada de la esquina ***\n")
    print(f"{', '.join(f'{DIAS[d.weekday()]} {d}' for d in R['fechas'])}, {hhmm(R['desde'])}–{hhmm(R['hasta'])}; "
          f"contó {', '.join(R['quien'])} ({', '.join(R['metodo'])})\n")
    print(f"{'rama':30} {'minutos':>7} {'pasaron':>7} {'cola':>6} {'veh/h':>6}   giros der/recto/izq   cola media (máx.)   espera aprox.")
    for k in esquina.CLAVES:
        g, e = R["giros"][k], R["espera"].get(k)
        print(f"{k} {E['ramas'][k]['nombre']:28} {R['min'][k]:7g} {R['n'][k]:7} {R['crece'][k]:+6.0f} {R['vol'][k]:6}   "
              f"{100 * g['R']:5.0f} / {100 * g['T']:3.0f} / {100 * g['L']:3.0f} %   "
              + (f"{e['cola_media']:8} ({e['cola_max']})   {umbrales.seg(e['espera_s']):>12}" if e else "       —"))
    print(f"\n{100 * R['pesados']:.1f} % de pesados" + (f"; factor de hora punta {R['fhp']}" if R["fhp"] else "")
          + (f"; peatones por hora que cruzan cada rama: {R['peatones']}" if R["peatones"] else ""))
    print(f"\n{'':12} veh/h   ± esa hora   ± un día hábil cualquiera   (95 %)")
    for c, v, r in ((P, M, E["principal"]), (Q, m, E["secundaria"])):
        print(f"{c:12} {v:5}   {intervalo(R, r, False):10.0f}   {intervalo(R, r):25.0f}")
    X = {**E, "giros": R["giros"], "pesados": R["pesados"]}
    S = umbrales.barrido(E)
    if not umbrales.dentro(E, M, m):
        print(f"\nOjo: ({M}, {m}) está fuera del barrido; amplíe `barrido` en el JSON antes de concluir")
    print(f"\nPrimera lectura (HCM con estos giros; SUMO, del barrido ya corrido). Demora media, rotonda menos PARE:")
    vs = list(sorteos(R))
    for c, p in E["rotondas"].items():
        a, b = umbrales.dif(X, S, R["vol"], c)
        t = [umbrales.veredicto(X, S, v, c) for v in vs]
        print(f"  {p['nombre']:18} {umbrales.veredicto(X, S, R['vol'], c)}: SUMO {a:+.0f} s, HCM {b:+.0f} s. Con la incertidumbre, "
              + ", ".join(f"{x} en {100 * t.count(x) / len(t):.0f} %" for x in (umbrales.GANA, umbrales.NO, umbrales.PARE) if x in t))
    for a in avisos(R):
        print("Ojo:", a)


def en_git(p):
    while True:
        if os.path.exists(os.path.join(p, ".git")):
            return True
        if p == os.path.dirname(p):
            return False
        p = os.path.dirname(p)


def escribir(E, R, paths, esc, giros=True):
    """actualiza el JSON de la esquina y copia los archivos; devuelve el JSON nuevo"""
    if R["sintetico"] and en_git(esquina.BASE):
        raise Malo("el conteo es sintético: no se escribe en el repositorio (para probar la secuencia: ensayo.py)")
    jp = esquina.ruta("esquinas", f"{E['id']}.json")
    with open(jp, encoding="utf-8") as f:
        J = json.load(f)
    if esc not in J["escenarios"]:
        raise Malo(f"no hay un escenario «{esc}»; hay {', '.join(J['escenarios'])}")
    cid = f"{R['fechas'][0]}-{hhmm(R['desde']).replace(':', '')}" + (f"-{len(R['fechas'])}dias" if len(R["fechas"]) > 1 else "")
    d = esquina.ruta("conteos", E["id"])
    os.makedirs(d, exist_ok=True)
    nombres = []
    for i, p in enumerate(paths, 1):
        n = f"{cid}{f'-{i}' if len(paths) > 1 else ''}.csv"
        if os.path.abspath(p) != os.path.join(d, n):
            shutil.copyfile(p, os.path.join(d, n))
        nombres.append(n)
    c = {"id": cid, "archivos": nombres, "fechas": [str(x) for x in R["fechas"]], "desde": hhmm(R["desde"]),
         "hasta": hhmm(R["hasta"]), "quien": R["quien"], "metodo": R["metodo"], "minutos": R["min"], "vehiculos": R["n"],
         "error95_un_dia_habil": {umbrales.calle(E, p): round(intervalo(R, E[p])) for p in ("principal", "secundaria")}}
    for k in ("fhp", "peatones", "espera", "nota"):
        if R[k]:
            c[k] = R[k]
    if R["sintetico"]:
        c["sintetico"] = True
    av = avisos(R)
    if av:
        c["avisos"] = av
    J["conteos"] = [x for x in J.get("conteos", []) if x["id"] != cid] + [c]
    s = J["escenarios"][esc]
    antes = s.get("supuesto_antes") or {"label": s["label"], "vol": s["vol"]}
    f = [f"{x.day}-{x.month}-{x.year}" for x in R["fechas"]]
    J["escenarios"][esc] = {
        "label": f"{antes['label'].split(' (')[0]} {'SINTÉTICA' if R['sintetico'] else 'medida'} "
                 f"({', '.join(f)}, {hhmm(R['desde'])}–{hhmm(R['hasta'])})",
        "vol": R["vol"], "origen": "medido", "conteo": cid, "pesados": R["pesados"], "giros": R["giros"], "supuesto_antes": antes}
    for x in J["escenarios"].values():
        if x.get("origen") == "derivado" and x["derivado"]["de"] == esc:
            x["vol"] = {k: round(v * x["derivado"]["factor"]) for k, v in R["vol"].items()}
            x.update(giros=R["giros"], pesados=R["pesados"])
    if giros:
        antes = J.get("giros_origen", {}).get("supuesto_antes") or {
            "giros": J["giros"], "pesados": J["pesados"], "reparto": dict(J["barrido"]["reparto"])}
        J["giros"], J["pesados"] = R["giros"], R["pesados"]
        J["giros_origen"] = {"origen": "medido", "conteo": cid, "supuesto_antes": antes}
        for p in ("principal", "secundaria"):
            a, b = E[p]
            r = round(R["vol"][a] / (R["vol"][a] + R["vol"][b]), 2)
            J["barrido"]["reparto"].update({a: r, b: round(1 - r, 2)})
    usados = {x.get("conteo") for x in J["escenarios"].values()} | {J.get("giros_origen", {}).get("conteo")}
    J["conteos"] = [x for x in J["conteos"] if x["id"] in usados]
    with open(jp, "w", encoding="utf-8") as g:
        g.write(esquina.texto(J) + "\n")
    return J


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("esquina")
    ap.add_argument("archivos", nargs="+")
    ap.add_argument("--desde", type=minutos)
    ap.add_argument("--hasta", type=minutos)
    ap.add_argument("--escenario")
    ap.add_argument("--escribir", action="store_true")
    ap.add_argument("--sin-giros", action="store_true")
    a = ap.parse_args()
    if a.escribir and not a.escenario:
        ap.error("--escribir necesita --escenario (cuál de los supuestos reemplaza)")
    if a.hasta is not None and a.desde is None:
        ap.error("--hasta necesita --desde")
    E = esquina.cargar(a.esquina)
    try:
        cabs, filas = juntar(E, a.archivos)
        R = resumir(E, cabs, filas, a.desde, a.hasta)
        informar(E, R)
        if a.escribir:
            escribir(E, R, a.archivos, a.escenario, not a.sin_giros)
            esquina.cargar(a.esquina)
            print(f"\nEscrito el escenario «{a.escenario}» de transito/esquinas/{E['id']}.json, y el conteo en transito/conteos/{E['id']}/.\n"
                  f"Ahora, con P=transito/.venv/bin/python: $P transito/sim/build.py {E['id']} && $P transito/sim/experiments.py {E['id']} && "
                  f"$P transito/sim/anim.py {E['id']} && $P transito/sim/pack.py {E['id']}")
    except Malo as e:
        raise SystemExit(str(e))


if __name__ == "__main__":
    main()
