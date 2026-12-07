"""Una simulación de SUMO de una esquina y sus métricas (lo usan calibrate.py, experiments.py y anim.py).

Demanda: un flujo de Poisson por movimiento (rama de llegada -> rama de salida); 1 - pesados autos, el resto buses
y camiones. Se mide a los vehículos que querían salir en [WARM, WARM + HOUR). Demora de cada uno = timeLoss (lo que
pierde frente a ir a su velocidad deseada por los 2 x largo_rama_m de su ruta) + departDelay (lo que esperó para
entrar porque la cola llegó al borde del modelo). Un vehículo detenido más de 120 s se retira (teletransporte, que se
cuenta): sin eso, un atasco de SUMO en una rotonda chica no se deshace nunca (trampa «Una rotonda chica se atasca»).

El comportamiento en el cruce (BEH) es el calibrado contra el HCM 6 en 2n-34o (calibrate.py); si la esquina tiene su
propio transito/resultados/<esquina>/calibracion_params.json, manda ese.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import esquina  # noqa: E402

SUMO = os.path.join(os.path.dirname(sys.executable), "sumo")
WARM = 900          # s de calentamiento
HOUR = 3600         # s medidos
DRAIN = 1800        # s después de que para la demanda

# calibrado en 2n-34o (transito/resultados/2n-34o/calibracion_params.json); el seguimiento (tau, decel) es el mismo
# en todos los controles a propósito (trampa «Calibrar con tau cambia también la calle principal»)
BEH = {"pare": dict(jmTimegapMinor=2.0, jmStopSignWait=0.5, impatience=0.3),
       "minirot": dict(impatience=0.6), "rotonda": dict(impatience=0.3)}


def beh(E, control):
    p = os.path.join(esquina.ruta("resultados", E["id"]), "calibracion_params.json")
    if os.path.exists(p):
        with open(p) as f:
            cal = json.load(f)
        if control in cal:
            return cal[control]
    return BEH.get(control, BEH["rotonda"])


def movements(E, vol, turns=None):
    """vol: {rama: veh/h}; turns: {rama: {R,T,L}} (por omisión los de la esquina) -> [(desde, hacia, veh/h)]"""
    turns = turns or E["giros"]
    out = []
    for k, v in vol.items():
        d = esquina.destino(E, k)
        for m, share in turns[k].items():
            if v * share > 0:
                out.append((k, d[m], v * share))
    return out


def write_routes(path, flows, heavy=0.05, beh=None):
    car = dict(length=4.5, minGap=2.0, accel=2.6, decel=4.5, sigma=0.5, tau=1.0)
    hv = dict(length=12, minGap=2.5, accel=1.0, decel=4.0, sigma=0.5, tau=1.2)
    beh = dict(beh or {})
    for k in ("decel", "tau"):  # los pesados se escalan con los autos
        if k in beh:
            hv[k] = round(hv[k] * beh[k] / car[k], 3)
            car[k] = beh.pop(k)
    jm = " ".join(f'{k}="{v}"' for k, v in beh.items())
    ca = " ".join(f'{k}="{v}"' for k, v in car.items())
    ha = " ".join(f'{k}="{v}"' for k, v in hv.items())
    lines = ['<routes>', '  <vTypeDistribution id="mix">',
             f'    <vType id="car" probability="{1 - heavy}" {ca} speedFactor="normc(1,0.1,0.8,1.2)" '
             f'emissionClass="HBEFA3/PC_G_EU4" {jm}/>',
             f'    <vType id="heavy" vClass="bus" probability="{heavy}" {ha} maxSpeed="13.9" '
             f'emissionClass="HBEFA3/Bus" {jm}/>',
             '  </vTypeDistribution>']
    for (o, d, vph) in flows:
        if vph > 0:
            lines.append(f'  <flow id="{o}{d}" type="mix" begin="0" end="{WARM + HOUR}" from="in_{o}" to="out_{d}" '
                         f'period="exp({vph / 3600:.6f})" departSpeed="max" departLane="best"/>')
    lines.append('</routes>')
    with open(path, "w") as f:
        f.write("\n".join(lines))


def write_detectors(path, net):
    import sumolib
    n = sumolib.net.readNet(net)
    lines = ['<additional>']
    for k in esquina.CLAVES:
        L = n.getEdge(f"in_{k}").getLength()
        lines.append(f'  <laneAreaDetector id="q_{k}" lane="in_{k}_0" pos="0" endPos="{L - 0.1:.2f}" '
                     f'period="60" file="det.xml" jamThreshold="5"/>')
    lines.append('</additional>')
    with open(path, "w") as f:
        f.write("\n".join(lines))


def net_path(E, control):
    return os.path.join(esquina.ruta("redes", E["id"]), f"{control}.net.xml")


def simulate(E, control, flows, seed=1, beh_=None):
    net = net_path(E, control)
    if not os.path.exists(net):
        raise SystemExit(f"falta {net}: python transito/sim/build.py {E['id']}")
    tmp = tempfile.mkdtemp(prefix=f"sim_{control}_", dir=os.environ.get("SIM_TMP"))
    try:
        write_routes(os.path.join(tmp, "r.rou.xml"), flows, E.get("pesados", 0.05),
                     beh=beh(E, control) if beh_ is None else beh_)
        write_detectors(os.path.join(tmp, "d.add.xml"), net)
        cmd = [SUMO, "-n", net, "-r", "r.rou.xml", "-a", "d.add.xml",
               "--seed", str(seed), "--begin", "0", "--end", str(WARM + HOUR + DRAIN),
               "--step-length", "0.5", "--time-to-teleport", "120", "--statistic-output", "stats.xml",
               "--time-to-impatience", "100000",
               "--tripinfo-output", "trip.xml", "--tripinfo-output.write-unfinished", "true",
               "--device.emissions.probability", "1",
               "--no-step-log", "true", "--no-warnings", "true", "--duration-log.disable", "true"]
        p = subprocess.run(cmd, cwd=tmp, capture_output=True, text=True)
        if p.returncode:
            raise RuntimeError(f"sumo falló: {p.stderr[-800:]}")
        return parse(E, tmp)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def parse(E, tmp):
    by = {k: [] for k in esquina.CLAVES}
    thr = {k: 0 for k in esquina.CLAVES}
    co2, n_all, unfinished = 0.0, 0, 0
    for ti in ET.parse(os.path.join(tmp, "trip.xml")).getroot().iter("tripinfo"):
        dep = float(ti.get("depart"))
        if dep < 0:  # nunca entró
            unfinished += 1
            continue
        arr_t = float(ti.get("arrival", -1))
        if WARM + 60 <= arr_t < WARM + HOUR + 60:  # capacidad: los que salen en la hora (no por hora deseada)
            thr[ti.get("id")[0]] += 1
        desired = dep - float(ti.get("departDelay"))
        if not (WARM <= desired < WARM + HOUR):
            continue
        if arr_t < 0:
            unfinished += 1
        d = float(ti.get("timeLoss")) + float(ti.get("departDelay"))
        by[ti.get("id")[0]].append((d, int(ti.get("waitingCount"))))
        em = ti.find("emissions")
        if em is not None:
            co2 += float(em.get("CO2_abs"))
        n_all += 1
    q = {k: [] for k in esquina.CLAVES}
    for iv in ET.parse(os.path.join(tmp, "det.xml")).getroot().iter("interval"):
        if WARM <= float(iv.get("begin")) < WARM + HOUR:
            q[iv.get("id")[2:]].append(float(iv.get("maxJamLengthInMeters")))
    tp = ET.parse(os.path.join(tmp, "stats.xml")).getroot().find("teleports")
    out = {"n": n_all, "unfinished": unfinished, "co2_kg": co2 / 1e6,
           "teleports": int(tp.get("total")) if tp is not None else 0}
    allD = []
    for k in esquina.CLAVES:
        arr = np.array([x[0] for x in by[k]]) if by[k] else np.array([0.0])
        allD += [x[0] for x in by[k]]
        out[f"delay_{k}"] = float(arr.mean())
        out[f"p95_{k}"] = float(np.percentile(arr, 95))
        out[f"n_{k}"] = len(by[k])
        out[f"thr_{k}"] = thr[k]
        out[f"stops_{k}"] = float(np.mean([x[1] for x in by[k]])) if by[k] else 0.0
        out[f"qmax_{k}"] = float(max(q[k])) if q[k] else 0.0
        out[f"qavg_{k}"] = float(np.mean(q[k])) if q[k] else 0.0
    allD = np.array(allD) if allD else np.array([0.0])
    out["delay"] = float(allD.mean())
    for grp, ks in (("major", E["principal"]), ("minor", E["secundaria"])):
        tot = sum(out[f"n_{k}"] for k in ks)
        out[f"delay_{grp}"] = sum(out[f"delay_{k}"] * out[f"n_{k}"] for k in ks) / tot if tot else 0.0
    out["veh_h_lost"] = float(allD.sum() / 3600)
    return out


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        raise SystemExit(__doc__ + "\n    python transito/sim/run.py 2n-34o [escenario]   # una semilla por control")
    E = esquina.cargar(sys.argv[1])
    sc = sys.argv[2] if len(sys.argv) > 2 else next(iter(E["escenarios"]))
    fl = movements(E, E["escenarios"][sc]["vol"])
    for c in ["pare"] + list(E["rotondas"]):
        r = simulate(E, c, fl)
        print(c, {k: round(v, 1) for k, v in r.items() if k in ("n", "delay", "delay_major", "delay_minor", "co2_kg")})
