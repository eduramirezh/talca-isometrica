"""La geometría de una esquina desde OpenStreetMap, para empezar su JSON (solo biblioteca estándar).

    python transito/sim/osm_esquina.py --nodo 535765100                       # las ramas del nodo
    python transito/sim/osm_esquina.py --nodo 535765100 --escribir 2n-34o     # y un borrador de esquinas/2n-34o.json

Baja con la API `map` de OSM una caja de ±170 m alrededor del nodo (no Overpass: trampa «Overpass puede no
responder», pipeline.md) y, por cada calle que sale del nodo, sigue su trazado (pasando a la vía siguiente del mismo
nombre si la primera es corta) hasta 40 m o más: el rumbo de ese punto es el de la rama. Imprime rumbo, nombre,
categoría (highway), pistas, velocidad máxima y sentido. Las ramas se nombran N, E, S, W por el punto cardinal más
cercano a su rumbo; la principal es el par de categoría más alta.

El borrador lleva lo medido y valores de partida para lo demás (rotondas de Ø19 y Ø28 m, giros, escenarios, barrido):
revíselos y anote en «notas» de dónde sale cada número; los volúmenes, sin conteos, son supuestos. El nodo se
encuentra en openstreetmap.org (botón «Consultar objetos» sobre el cruce).
"""
import argparse
import json
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "pipeline"))
import esquina  # noqa: E402
import net  # noqa: E402  (pipeline/net.py: User-Agent y reintentos)

API = "https://api.openstreetmap.org/api/0.6"
VEHICULAR = {"motorway", "trunk", "primary", "secondary", "tertiary", "unclassified", "residential",
             "living_street", "motorway_link", "trunk_link", "primary_link", "secondary_link", "tertiary_link"}
RANGO = ["living_street", "residential", "unclassified", "tertiary", "secondary", "primary", "trunk", "motorway"]
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def metros(a, b):
    k = 111320 * math.cos(math.radians(a[0]))
    return (b[1] - a[1]) * k, (b[0] - a[0]) * 111320


def ramas(nodo):
    n = net.get_json(f"{API}/node/{nodo}.json")["elements"][0]
    c = (n["lat"], n["lon"])
    d = 0.0015
    caja = f"{c[1] - d * 1.25:.6f},{c[0] - d:.6f},{c[1] + d * 1.25:.6f},{c[0] + d:.6f}"
    els = net.get_json(f"{API}/map.json?bbox={caja}")["elements"]
    pos = {e["id"]: (e["lat"], e["lon"]) for e in els if e["type"] == "node"}
    vias = [e for e in els if e["type"] == "way" and e.get("tags", {}).get("highway") in VEHICULAR]
    out = []
    for w in vias:
        nds = w["nodes"]
        for i in [i for i, x in enumerate(nds) if x == nodo]:
            for paso in (1, -1):
                if not 0 <= i + paso < len(nds):
                    continue
                camino, via, j, usadas = [nodo], w, i, {w["id"]}
                largo, p = 0.0, None
                while True:
                    j += paso
                    if not 0 <= j < len(via["nodes"]):        # la vía terminó: la siguiente del mismo nombre
                        fin = camino[-1]
                        sig = next((v for v in vias if v["id"] not in usadas and fin in v["nodes"]
                                    and v.get("tags", {}).get("name") == w.get("tags", {}).get("name")), None)
                        if not sig:
                            break
                        usadas.add(sig["id"])
                        k = sig["nodes"].index(fin)
                        via, paso = sig, (1 if k == 0 else -1)
                        j = k
                        continue
                    q = via["nodes"][j]
                    if q not in pos:
                        break
                    dx, dy = metros(pos[camino[-1]], pos[q])
                    largo += math.hypot(dx, dy)
                    camino.append(q)
                    p = q
                    if largo >= 40:
                        break
                if p is None:
                    continue
                dx, dy = metros(c, pos[p])
                t = w.get("tags", {})
                out.append({"rumbo": round(math.degrees(math.atan2(dx, dy)) % 360, 1), "a_m": round(math.hypot(dx, dy)),
                            "calle": t.get("name", "(sin nombre)"), "highway": t["highway"], "lanes": t.get("lanes"),
                            "maxspeed": t.get("maxspeed"), "oneway": t.get("oneway"), "junction": t.get("junction"),
                            "via": w["id"], "vias": sorted(usadas)})
    return c, out


def cardinal(rs):
    """N, E, S, W para cuatro ramas: la asignación que menos se aparta de 0, 90, 180 y 270 grados"""
    import itertools
    best = min(itertools.permutations("NESW"),
               key=lambda p: sum(abs((r["rumbo"] - "NESW".index(k) * 90 + 180) % 360 - 180) for r, k in zip(rs, p)))
    return dict(zip(best, rs))


def borrador(nodo, c, R):
    pr = sorted(("NS", "EW"), key=lambda par: -max(RANGO.index(R[k]["highway"]) if R[k]["highway"] in RANGO else 0
                                                   for k in par))
    vel = next((int(R[k]["maxspeed"]) for k in pr[0] if (R[k]["maxspeed"] or "").isdigit()), 50)
    principal, secundaria = list(pr[0]), list(pr[1])
    giros = {k: ({"R": 0.1, "T": 0.8, "L": 0.1} if k in principal else {"R": 0.3, "T": 0.4, "L": 0.3}) for k in "NESW"}
    vol = {k: (500 if k in principal else 80) for k in "WESN"}
    return {
        "nombre": " con ".join(sorted({R[k]["calle"] for k in "NESW"})), "osm_nodo": nodo,
        "lat": round(c[0], 6), "lon": round(c[1], 6), "fecha": "", "control_actual": "PARE en la secundaria (revisar)",
        "ramas": {k: {"rumbo": R[k]["rumbo"], "calle": R[k]["calle"], "nombre": f"{R[k]['calle']} desde el {k}",
                      "osm": f"vías {', '.join(map(str, R[k]['vias']))}, {R[k]['highway']}, lanes={R[k]['lanes']}, "
                             f"maxspeed={R[k]['maxspeed']}, oneway={R[k]['oneway']}"} for k in "NESW"},
        "principal": principal, "secundaria": secundaria, "velocidad_kmh": vel, "largo_rama_m": 400,
        "rotondas": {"minirot": {"nombre": "Minirrotonda", "R": 7.0, "ancho": 4.5, "vel_kmh": 20, "icd": 19},
                     "rotonda": {"nombre": "Rotonda compacta", "R": 11.0, "ancho": 5.0, "vel_kmh": 27, "icd": 28}},
        "pesados": 0.05, "giros": giros,
        "escenarios": {"punta": {"label": "Punta (supuesta)", "vol": vol, "origen": "supuesto"}},
        "barrido": {"principal": [400, 600, 800, 1000, 1200, 1400, 1600, 1800],
                    "secundaria": [50, 100, 150, 200, 250, 300, 400, 500, 600, 800],
                    "reparto": {k: 0.5 for k in "WESN"}},
        "animacion": {"escenario": "punta", "semilla": 3, "desde_s": 1500, "ventana_s": 180, "recorte_m": 140},
        "notas": ["Borrador de osm_esquina.py: revise giros, escenarios y reparto; sin conteos, son supuestos."],
    }


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--nodo", type=int, required=True, help="id del nodo de OSM del cruce")
    ap.add_argument("--escribir", metavar="NOMBRE", help="escribe transito/esquinas/NOMBRE.json (no lo pisa)")
    a = ap.parse_args()
    c, rs = ramas(a.nodo)
    print(f"nodo {a.nodo} en {c[0]:.6f},{c[1]:.6f}: {len(rs)} ramas")
    for r in sorted(rs, key=lambda r: r["rumbo"]):
        print(f"  {r['rumbo']:6.1f}°  a {r['a_m']:3} m  {r['calle']:24} {r['highway']:13} pistas={r['lanes']} "
              f"max={r['maxspeed']} oneway={r['oneway']}{' ROTONDA' if r['junction'] else ''}  vías {r['vias']}")
    if a.escribir:
        if len(rs) != 4 or any(r["oneway"] in ("yes", "-1") for r in rs):
            raise SystemExit("el modelo es para cuatro ramas de doble sentido: escriba el JSON a mano")
        p = os.path.join(BASE, "esquinas", f"{a.escribir}.json")
        if os.path.exists(p):
            raise SystemExit(f"{p} ya existe")
        with open(p, "w") as f:
            f.write(esquina.texto(borrador(a.nodo, c, cardinal(rs))) + "\n")
        print("escrito", p)


if __name__ == "__main__":
    main()
