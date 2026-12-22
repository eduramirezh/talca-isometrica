"""Los experimentos de una esquina: escenarios, barrido y el HCM para los mismos casos.

    python transito/sim/experiments.py 2n-34o [named] [sweep]   # ~2 min en 10 núcleos (2n-34o: 840 corridas)

  named   cada escenario del JSON x cada control x 10 semillas (media e intervalo de 95 %)
  sweep   barrido.principal x barrido.secundaria (totales de ambos sentidos, repartidos con barrido.reparto)
          x cada control x 3 semillas
  hcm     el método analítico (hcm.py) en los mismos casos, siempre
Salida: transito/resultados/<esquina>/named.json, sweep.json, hcm.json. Después: anim.py y pack.py.
"""
import itertools
import json
import os
import sys
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build  # noqa: E402
import esquina  # noqa: E402
import hcm  # noqa: E402
import run  # noqa: E402


def job(a):
    E, kind, key, control, vol, seed = a
    r = run.simulate(E, control, run.movements(E, vol), seed=seed)
    r.update(kind=kind, key=key, control=control, seed=seed)
    return r


def agg(rows):
    out = {}
    for k in rows[0]:
        if isinstance(rows[0][k], (int, float)) and k != "seed":
            a = np.array([r[k] for r in rows], dtype=float)
            out[k] = float(a.mean())
            out[k + "_ci"] = float(1.96 * a.std(ddof=1) / np.sqrt(len(a))) if len(a) > 1 else 0.0
    return out


def guardar(path, obj):
    with open(path, "w") as f:
        json.dump(obj, f, indent=0, separators=(",", ":"))


def main(nombre, which=("named", "sweep")):
    E = esquina.cargar(nombre)
    out = esquina.dirs(E)["res"]
    ctl = build.controles(E)
    jobs = []
    if "named" in which:
        for (k, s), c, seed in itertools.product(E["escenarios"].items(), ctl, range(1, 11)):
            jobs.append((esquina.para(E, k), "named", k, c, s["vol"], seed))
    if "sweep" in which:
        B = E["barrido"]
        for M, m, c, seed in itertools.product(B["principal"], B["secundaria"], ctl, range(1, 4)):
            jobs.append((E, "sweep", f"{M}_{m}", c, esquina.barrido(E, M, m), seed))
    with Pool(min(10, os.cpu_count() or 2)) as p:
        rows = p.map(job, jobs, chunksize=1)
    groups = {}
    for r in rows:
        groups.setdefault((r["kind"], r["key"], r["control"]), []).append(r)
    res = {"named": {}, "sweep": {}}
    for (kind, key, c), g in groups.items():
        res[kind].setdefault(key, {})[c] = agg(g)
    for kind in which:
        guardar(os.path.join(out, f"{kind}.json"), res[kind])
    H = {"named": {k: hcm.todos(esquina.para(E, k), s["vol"]) for k, s in E["escenarios"].items()},
         "sweep": {f"{M}_{m}": hcm.todos(E, esquina.barrido(E, M, m))
                   for M, m in itertools.product(E["barrido"]["principal"], E["barrido"]["secundaria"])}}
    guardar(os.path.join(out, "hcm.json"), H)


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        raise SystemExit(__doc__)
    main(sys.argv[1], tuple(sys.argv[2:]) or ("named", "sweep"))
