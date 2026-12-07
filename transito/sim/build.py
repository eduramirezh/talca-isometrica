"""Arma las redes de SUMO de una esquina: hoy (PARE en la secundaria) y cada rotonda de su JSON.

    python transito/sim/build.py 2n-34o            # -> transito/redes/2n-34o/{pare,minirot,rotonda}.net.xml

  pare      cruce con preferencia: la principal con prioridad 3, la secundaria 1, nodo priority_stop (PARE)
  <rotonda> anillo de un carril con radio R (eje de la pista), circulación antihoraria, ramas que ceden el paso
            (link «m»); velocidad del anillo vel_kmh; el anillo va en arcos para que SUMO frene en la curva
Cada rama: una pista por sentido de largo_rama_m, a velocidad_kmh. Las redes van fuera de git (transito/redes/).
"""
import math
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import esquina  # noqa: E402


def xy(rumbo, d):
    b = math.radians(rumbo)
    return d * math.sin(b), d * math.cos(b)


def _pare(E):
    v = E["velocidad_kmh"] / 3.6
    nodos = ['<node id="C" x="0" y="0" type="priority_stop"/>']
    aristas = []
    for k, b in E["rumbos"].items():
        x, y = xy(b, E["largo_rama_m"])
        nodos.append(f'<node id="{k}0" x="{x:.2f}" y="{y:.2f}" type="dead_end"/>')
        pr = 3 if k in E["principal"] else 1
        aristas.append(f'<edge id="in_{k}" from="{k}0" to="C" numLanes="1" speed="{v:.2f}" priority="{pr}"/>')
        aristas.append(f'<edge id="out_{k}" from="C" to="{k}0" numLanes="1" speed="{v:.2f}" priority="{pr}"/>')
    return nodos, aristas, []


def _rotonda(E, R, ancho, vel_kmh, **_):
    v = E["velocidad_kmh"] / 3.6
    nodos, aristas = [], []
    for k, b in E["rumbos"].items():
        x, y = xy(b, E["largo_rama_m"])
        rx, ry = xy(b, R)
        nodos.append(f'<node id="{k}0" x="{x:.2f}" y="{y:.2f}" type="dead_end"/>')
        nodos.append(f'<node id="R{k}" x="{rx:.2f}" y="{ry:.2f}" type="priority"/>')
        aristas.append(f'<edge id="in_{k}" from="{k}0" to="R{k}" numLanes="1" speed="{v:.2f}" priority="1"/>')
        aristas.append(f'<edge id="out_{k}" from="R{k}" to="{k}0" numLanes="1" speed="{v:.2f}" priority="1"/>')
    orden = esquina.anillo(E)
    anillo = []
    for i, k in enumerate(orden):
        sig = orden[(i + 1) % 4]
        b0, b1 = E["rumbos"][k], E["rumbos"][sig]
        if b1 > b0:
            b1 -= 360
        pts = [xy(b0, R)] + [xy(b0 + (b1 - b0) * t / 8, R) for t in range(1, 8)] + [xy(b1, R)]
        eid = f"r_{k}_{sig}"
        anillo.append(eid)
        forma = " ".join(f"{p[0]:.2f},{p[1]:.2f}" for p in pts)
        aristas.append(f'<edge id="{eid}" from="R{k}" to="R{sig}" numLanes="1" speed="{vel_kmh / 3.6:.2f}" '
                       f'priority="10" width="{ancho}" shape="{forma}"/>')
    extra = [f'<roundabout nodes="{" ".join("R" + k for k in orden)}" edges="{" ".join(anillo)}"/>']
    return nodos, aristas, extra


def controles(E):
    return ["pare"] + list(E["rotondas"])


def build(E, control):
    base = os.path.join(esquina.dirs(E)["red"], control)
    nodos, aristas, extra = _pare(E) if control == "pare" else _rotonda(E, **E["rotondas"][control])
    with open(base + ".nod.xml", "w") as f:
        f.write("<nodes>\n  " + "\n  ".join(nodos) + "\n</nodes>\n")
    with open(base + ".edg.xml", "w") as f:
        f.write("<edges>\n  " + "\n  ".join(aristas + extra) + "\n</edges>\n")
    subprocess.run([os.path.join(os.path.dirname(sys.executable), "netconvert"),
                    "-n", base + ".nod.xml", "-e", base + ".edg.xml", "-o", base + ".net.xml",
                    "--no-turnarounds", "true", "--junctions.corner-detail", "8",
                    "--default.lanewidth", "3.5", "--no-warnings", "true"], check=True, capture_output=True)
    return base + ".net.xml"


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        raise SystemExit(__doc__)
    E = esquina.cargar(sys.argv[1])
    for c in sys.argv[2:] or controles(E):
        print(build(E, c))
