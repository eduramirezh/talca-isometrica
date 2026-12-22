"""Una esquina a estudiar: lee transito/esquinas/<nombre>.json y da sus rutas.

Una esquina es un cruce de cuatro ramas de doble sentido, nombradas por su orientación (N, E, S, O como W), con
una calle principal (dos ramas opuestas, con preferencia hoy) y una secundaria (las otras dos, con PARE hoy). El
JSON (ver 2n-34o.json) da el rumbo de cada rama (grados desde el norte, en el sentido del reloj, medido a 40-110 m
del nodo: osm_esquina.py), las rotondas a probar, los giros, los escenarios de demanda, el barrido y la animación.

Cada escenario dice su `origen`: "supuesto", "medido" (viene de un conteo, el de su `conteo` en la lista `conteos`,
con sus propios `giros` y `pesados`) o "derivado" (otro escenario por un factor). Los escribe conteo.py.

Rutas: transito/redes/<nombre>/ (las redes de SUMO, fuera de git: las rehace build.py),
transito/resultados/<nombre>/ (los JSON de los experimentos) y transito/informes/<nombre>/ (la página).
"""
import json
import os

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLAVES = ("N", "E", "S", "W")
ORIGENES = ("supuesto", "medido", "derivado")


def ruta(*p):
    return os.path.join(BASE, *p)


def cargar(nombre):
    with open(ruta("esquinas", f"{nombre}.json")) as f:
        E = json.load(f)
    E["id"] = nombre
    if set(E["ramas"]) != set(CLAVES):
        raise SystemExit(f"{nombre}: las ramas deben ser exactamente {CLAVES}")
    if sorted(E["principal"] + E["secundaria"]) != sorted(CLAVES):
        raise SystemExit(f"{nombre}: principal y secundaria deben repartir las cuatro ramas")
    for k in CLAVES:
        for g in [E["giros"]] + [s["giros"] for s in E["escenarios"].values() if "giros" in s]:
            if abs(sum(g[k].values()) - 1) > 1e-6:
                raise SystemExit(f"{nombre}: los giros de {k} no suman 1")
    ids = {c["id"] for c in E.get("conteos", [])}
    for k, s in E["escenarios"].items():
        if s.get("origen", "supuesto") not in ORIGENES:
            raise SystemExit(f"{nombre}: el origen de {k} debe ser uno de {ORIGENES}")
        if s.get("origen") == "medido" and s.get("conteo") not in ids:
            raise SystemExit(f"{nombre}: {k} dice ser medido y su conteo no está en `conteos`")
    E["rumbos"] = {k: E["ramas"][k]["rumbo"] for k in CLAVES}
    return E


def para(E, esc):
    """la esquina con los giros y los pesados del escenario esc, si los trae (los medidos), o los generales"""
    s = E["escenarios"][esc]
    return {**E, **{k: s[k] for k in ("giros", "pesados") if k in s}}


def texto(o, sangria=0, ancho=190):
    """el JSON de una esquina como está escrito a mano: lo que cabe en una línea, en una línea"""
    una = json.dumps(o, ensure_ascii=False)
    hijos = o.values() if isinstance(o, dict) else o if isinstance(o, list) else ()
    plano = not any(isinstance(h, (dict, list)) for h in hijos)
    if not isinstance(o, (dict, list)) or not o or ((plano or sangria > 2) and sangria and len(una) + sangria <= ancho):
        return una
    p = " " * (sangria + 2)
    if isinstance(o, dict):
        f = [f"{p}{json.dumps(k, ensure_ascii=False)}: {texto(v, sangria + 2, ancho)}" for k, v in o.items()]
        return "{\n" + ",\n".join(f) + "\n" + " " * sangria + "}"
    return "[\n" + ",\n".join(p + texto(v, sangria + 2, ancho) for v in o) + "\n" + " " * sangria + "]"


def dirs(E):
    d = {k: ruta(k2, E["id"]) for k, k2 in (("red", "redes"), ("res", "resultados"), ("inf", "informes"))}
    for p in d.values():
        os.makedirs(p, exist_ok=True)
    return d


def destino(E, k):
    """las salidas de quien llega por la rama k: derecha, derecho, izquierda (por rumbo, tránsito por la derecha)"""
    b = E["rumbos"][k]

    def cerca(obj):
        return min((kk for kk in CLAVES if kk != k), key=lambda kk: abs((E["rumbos"][kk] - obj + 180) % 360 - 180))
    return {"R": cerca(b - 90), "T": cerca(b + 180), "L": cerca(b + 90)}


def roles(E):
    """M1, M2 (principal) y m1, m2 (secundaria) como los usa el HCM: el viraje a la derecha de m1 se suma a la
    corriente que sigue derecho desde M1 (y el de m2 a la de M2)"""
    m1, m2 = E["secundaria"]
    rt = destino(E, m1)["R"]
    M1 = next(M for M in E["principal"] if destino(E, M)["T"] == rt)
    M2 = next(M for M in E["principal"] if M != M1)
    return {"M1": M1, "M2": M2, "m1": m1, "m2": m2}


def anillo(E):
    """las ramas en el orden en que las recorre una rotonda con tránsito por la derecha (antihorario)"""
    return sorted(CLAVES, key=lambda k: -E["rumbos"][k])


def barrido(E, total_p, total_s):
    r = E["barrido"]["reparto"]
    return {k: (total_p if k in E["principal"] else total_s) * r[k] for k in r}
