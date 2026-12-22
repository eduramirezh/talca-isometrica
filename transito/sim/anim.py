"""Trazas para la animación del informe: la geometría de cada red y la posición de cada vehículo cada 0,5 s.

    python transito/sim/anim.py 2n-34o      # -> transito/informes/<esquina>/anim.json

Toma animacion.escenario del JSON con la misma semilla en todos los controles (los mismos autos llegan a las tres
esquinas), desde animacion.desde_s después del calentamiento, por ventana_s, recortado a ±recorte_m del centro.
Coordenadas en metros con origen en el centro del cruce, x al oriente, y al norte; ángulo de SUMO (grados desde el
norte, en el sentido del reloj); velocidad en dm/s.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

import sumolib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build  # noqa: E402
import esquina  # noqa: E402
import run  # noqa: E402


def geometry(net_path):
    n = sumolib.net.readNet(net_path, withInternal=True)
    ox, oy = n.getLocationOffset()

    def loc(p):
        return [round(p[0] - ox, 1), round(p[1] - oy, 1)]
    lanes = [{"w": ln.getWidth(), "s": [loc(p) for p in ln.getShape()], "i": e.getFunction() == "internal"}
             for e in n.getEdges(withInternal=True) for ln in e.getLanes()]
    junc = [[loc(p) for p in nd.getShape()] for nd in n.getNodes() if nd.getShape() and len(nd.getShape()) > 2]
    return {"lanes": lanes, "junctions": junc}, (ox, oy)


def traces(E, control, offset):
    A = E["animacion"]
    E = esquina.para(E, A["escenario"])
    t0, win, crop = run.WARM + A["desde_s"], A["ventana_s"], A["recorte_m"]
    tmp = tempfile.mkdtemp(dir=os.environ.get("SIM_TMP"))
    try:
        fl = run.movements(E, E["escenarios"][A["escenario"]]["vol"])
        run.write_routes(os.path.join(tmp, "r.rou.xml"), fl, E.get("pesados", 0.05), beh=run.beh(E, control))
        subprocess.run([run.SUMO, "-n", run.net_path(E, control), "-r", "r.rou.xml", "--seed", str(A["semilla"]),
                        "--end", str(t0 + win), "--step-length", "0.5",
                        "--time-to-teleport", "120", "--time-to-impatience", "100000",
                        "--fcd-output", "fcd.xml", "--fcd-output.attributes", "x,y,angle,type,speed",
                        "--no-step-log", "true", "--no-warnings", "true"], cwd=tmp, check=True, capture_output=True)
        veh = {}
        for ts in ET.parse(os.path.join(tmp, "fcd.xml")).getroot().iter("timestep"):
            t = float(ts.get("time"))
            if t < t0:
                continue
            k = int(round((t - t0) * 2))
            for v in ts.iter("vehicle"):
                x, y = float(v.get("x")) - offset[0], float(v.get("y")) - offset[1]
                if abs(x) > crop or abs(y) > crop:
                    continue
                d = veh.setdefault(v.get("id"), {"t": k, "h": v.get("type") == "heavy", "p": []})
                while d["t"] + len(d["p"]) // 4 < k:   # salió y volvió a entrar al recorte: repite la última
                    d["p"] += d["p"][-4:]
                d["p"] += [round(x * 10), round(y * 10), round(float(v.get("angle"))), round(float(v.get("speed")) * 10)]
        return list(veh.values()), t0, win
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def main(nombre):
    E = esquina.cargar(nombre)
    out = {"dt": 0.5, "scenario": E["escenarios"][E["animacion"]["escenario"]]["label"], "controls": {}}
    for c in build.controles(E):
        geo, off = geometry(run.net_path(E, c))
        veh, out["t0"], out["win"] = traces(E, c, off)
        out["controls"][c] = {"geo": geo, "veh": veh}
        print(c, len(veh), "vehículos")
    p = os.path.join(esquina.dirs(E)["inf"], "anim.json")
    with open(p, "w") as f:
        json.dump(out, f, separators=(",", ":"))
    print(p, os.path.getsize(p) // 1024, "KB")


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        raise SystemExit(__doc__)
    main(sys.argv[1])
