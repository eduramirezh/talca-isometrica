"""Calibra el comportamiento de SUMO en el cruce contra las capacidades del HCM 6 (TRB, 2016).

    python transito/sim/calibrate.py 2n-34o     # ~2 min en 10 núcleos -> resultados/<esquina>/calibracion*.json

PARE (HCM 6 cap. 20): capacidad potencial de un movimiento de la secundaria
    c = vc * exp(-vc*tc/3600) / (1 - exp(-vc*tf/3600))
    principal de una pista por sentido: derecha tc=6,2 tf=3,3; derecho 6,5 / 4,0; izquierda 7,1 / 3,5
Rotonda (HCM 6 cap. 22, entrada de un carril): c = 1380 * exp(-1,02e-3 * vc)

Método: se satura un movimiento de la rama m1 de la secundaria (1500 veh/h) contra un flujo conflictivo dado y se
cuentan los vehículos de ese movimiento que salen en la hora. SUMO juzga a quien se incorpora a una corriente por la
distancia segura del que tiene preferencia, no por jmTimegapMinor (trampa «Las incorporaciones de SUMO no miran
jmTimegapMinor»), así que las perillas son:
    pare      jmTimegapMinor (cruces), jmStopSignWait (la detención), impatience (incorporaciones)
    rotondas  impatience; tau y decel quedan fijos, iguales a los del PARE (trampa «Calibrar con tau cambia también la calle principal»)
Gana la combinación con menor error cuadrático medio relativo; se escribe en calibracion_params.json, que run.py usa.
En 2n-34o (diciembre de 2026): PARE 16,5 %, rotonda 14,4 %, minirrotonda 18,3 % (la primera ronda, con otra rejilla,
quedó en calibracion_ronda1.json).
"""
import itertools
import json
import math
import os
import sys
from multiprocessing import Pool

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import esquina  # noqa: E402
import run  # noqa: E402

HCM_TWSC = {"R": (6.2, 3.3), "T": (6.5, 4.0), "L": (7.1, 3.5)}
VCS = (200, 500, 800, 1100)
REJILLA = {
    "pare": [dict(jmTimegapMinor=g, jmStopSignWait=w, impatience=i)
             for g, i, w in itertools.product((1.5, 2.0), (0.3, 0.5), (0.0, 0.5, 1.0))],
    "rotonda": [dict(impatience=i) for i in (0.0, 0.3, 0.6)],
}


def hcm_twsc(vc, mov):
    tc, tf = HCM_TWSC[mov]
    return vc * math.exp(-vc * tc / 3600) / (1 - math.exp(-vc * tf / 3600))


def hcm_rbt(vc):
    return 1380 * math.exp(-1.02e-3 * vc)


def flujos(E, control, mov, vc):
    r = esquina.roles(E)
    m1, M1, M2 = r["m1"], r["M1"], r["M2"]
    if control == "pare":
        # derecha: se suma a M1 -> M2; derecho e izquierda cruzan ambas corrientes de la principal
        fl = [(M1, M2, vc)] if mov == "R" else [(M1, M2, vc / 2), (M2, M1, vc / 2)]
    else:
        # anillo antihorario: pasa frente a la entrada m1 quien entró por la rama anterior y sale después de m1
        o = esquina.anillo(E)
        i = o.index(m1)
        fl = [(o[i - 1], o[(i + 1) % 4], vc / 2), (o[i - 1], o[(i + 2) % 4], vc / 2)]
    return fl + [(m1, esquina.destino(E, m1)[mov], 1500)]


def job(a):
    E, control, mov, vc, b = a
    r = run.simulate(E, control, flujos(E, control, mov, vc), seed=7, beh_=b)
    return dict(scenario=control, mov=mov, vc=vc, beh=b, cap=r[f"thr_{esquina.roles(E)['m1']}"])


def main(nombre):
    E = esquina.cargar(nombre)
    out = esquina.dirs(E)["res"]
    jobs = [(E, "pare", m, vc, b) for b in REJILLA["pare"] for m in "RTL" for vc in VCS]
    jobs += [(E, c, "T", vc, b) for b in REJILLA["rotonda"] for c in E["rotondas"] for vc in VCS]
    with Pool(min(10, os.cpu_count() or 2)) as p:
        res = p.map(job, jobs)
    for r in res:
        r["hcm"] = hcm_twsc(r["vc"], r["mov"]) if r["scenario"] == "pare" else hcm_rbt(r["vc"])
    with open(os.path.join(out, "calibracion.json"), "w") as f:
        json.dump(res, f, indent=0)
    best = {}
    for c in ["pare"] + list(E["rotondas"]):
        g = {}
        for r in res:
            if r["scenario"] == c:
                g.setdefault(json.dumps(r["beh"], sort_keys=True), []).append(r)
        sc = sorted((math.sqrt(sum(((x["cap"] - x["hcm"]) / x["hcm"]) ** 2 for x in v) / len(v)), k) for k, v in g.items())
        for e, k in sc[:3]:
            print(c, f"rmse={e:.3f}", k)
        best[c] = json.loads(sc[0][1])
        for x in sorted(g[sc[0][1]], key=lambda x: (x["mov"], x["vc"])):
            print(f'   {x["mov"]} vc={x["vc"]:5} sumo={x["cap"]:5} hcm={x["hcm"]:5.0f}')
    with open(os.path.join(out, "calibracion_params.json"), "w") as f:
        json.dump(best, f, indent=1)


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        raise SystemExit(__doc__)
    main(sys.argv[1])
