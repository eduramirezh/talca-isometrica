"""Empaca los resultados de una esquina para su informe: informes/<esquina>/data.json (anim.json lo escribe anim.py).

    python transito/sim/pack.py 2n-34o

data.json lleva los escenarios, el barrido (SUMO y HCM), la calibración y los roles y el orden del anillo que usa
hcm.js; de cada escenario, también su origen (supuesto, medido, derivado) y, si es medido, sus giros, sus pesados y
su conteo: con uno medido, imprime las líneas del informe que siguen diciendo «supuesto». Si hay node, revisa que hcm.js (la calculadora del informe) dé lo mismo que hcm.py en cada escenario.
Las demoras del HCM se cortan en 900 s (trampa «El HCM se dispara cerca de capacidad cero»).
"""
import json
import os
import re
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import esquina  # noqa: E402
import hcm  # noqa: E402

CAP = 900
K = esquina.CLAVES


def main(nombre):
    E = esquina.cargar(nombre)
    d = esquina.dirs(E)
    R, O = d["res"], d["inf"]

    def leer(n):
        with open(os.path.join(R, n)) as f:
            return json.load(f)
    named, sweep, H, cal = leer("named.json"), leer("sweep.json"), leer("hcm.json"), leer("calibracion.json")
    P = leer("calibracion_params.json")

    def r1(x):
        return round(min(x, CAP * 10), 1)

    def sumo_cell(r):
        ks = ["delay", "delay_major", "delay_minor", "co2_kg", "teleports", "n"]
        ks += [f"{p}_{a}" for p in ("delay", "qmax") for a in K]
        return {k: r1(r[k]) for k in ks} | {"delay_ci": round(r["delay_ci"], 1)}

    def hcm_cell(h):
        return {"delay": round(hcm.promedio(h, tope=CAP), 1),
                "delay_minor": round(hcm.promedio(h, E["secundaria"], CAP), 1),
                "delay_major": round(hcm.promedio(h, E["principal"], CAP), 1),
                **{f"delay_{a}": round(min(h[a]["d"], CAP), 1) for a in K}, **{f"los_{a}": h[a]["los"] for a in K},
                **{f"x_{a}": round(h[a]["x"], 2) for a in K}}
    calrows = [{"c": r["scenario"], "m": r["mov"], "vc": r["vc"], "sumo": r["cap"], "hcm": round(r["hcm"])}
               for r in cal if P.get(r["scenario"]) == r["beh"]]
    out = {"esquina": E["nombre"], "maj": E["barrido"]["principal"], "min": E["barrido"]["secundaria"],
           "turns": E["giros"], "pesados": E.get("pesados", hcm.PHV), "roles": esquina.roles(E), "ccw": esquina.anillo(E),
           "rot": {c: {k: p[k] for k in ("nombre", "icd", "vel_kmh")} for c, p in E["rotondas"].items()},
           "ramas": {k: E["ramas"][k]["nombre"] for k in K},
           "scen": {k: {"label": s["label"], "vol": s["vol"], "origen": s.get("origen", "supuesto"),
                        **{x: s[x] for x in ("giros", "pesados", "conteo") if x in s}}
                    for k, s in E["escenarios"].items()},
           "conteos": E.get("conteos", []),
           "named": {k: {c: sumo_cell(v[c]) for c in v} for k, v in named.items()},
           "named_hcm": {k: {c: hcm_cell(v[c]) for c in v} for k, v in H["named"].items()},
           "sweep": {k: {c: {kk: r1(v[c][kk]) for kk in ("delay", "delay_minor", "delay_major", "teleports")}
                         for c in v} for k, v in sweep.items()},
           "sweep_hcm": {k: {c: hcm_cell(v[c]) for c in v} for k, v in H["sweep"].items()},
           "cal": calrows, "params": P}
    with open(os.path.join(O, "data.json"), "w") as f:
        json.dump(out, f, separators=(",", ":"))
    print(os.path.join(O, "data.json"), os.path.getsize(os.path.join(O, "data.json")) // 1024, "KB")
    js = os.path.join(O, "hcm.js")
    if shutil.which("node") and os.path.exists(js):
        prueba = ("const H=require(process.argv[1]),D=require(process.argv[2]);let m=0;"
                  "for(const[k,s]of Object.entries(D.scen)){const t=s.giros||D.turns,p=s.pesados??D.pesados;for(const c of Object.keys(D.named_hcm[k])){"
                  "const r=c==='pare'?H.twsc(s.vol,t,D.roles,p):H.roundabout(s.vol,t,D.ccw,D.rot[c].icd,D.rot[c].vel_kmh/3.6,p);"
                  "for(const a of 'NSEW')m=Math.max(m,Math.abs(Math.min(r[a].d,900)-D.named_hcm[k][c]['delay_'+a]))}}"
                  "console.log(m.toFixed(3))")
        dif = float(subprocess.run(["node", "-e", prueba, js, os.path.join(O, "data.json")],
                                   capture_output=True, text=True, check=True).stdout)
        print(f"hcm.js contra hcm.py: diferencia máxima {dif} s")
        if dif > 0.1:
            raise SystemExit("hcm.js y hcm.py no dan lo mismo: corrija la copia en JavaScript")
    medidos = [k for k, s in E["escenarios"].items() if s.get("origen") == "medido"]
    html = os.path.join(O, "index.html")
    if medidos and os.path.exists(html):
        print(f"medidos: {', '.join(medidos)}. Revise estas líneas de {html}, que hablan de tránsito supuesto o sin conteos:")
        with open(html) as f:
            for i, ln in enumerate(f, 1):
                if re.search(r"supuest|no hay conteos", ln, re.I) and "<script" not in ln and "=>" not in ln:
                    print(f"  {i}: {re.sub(r'<[^>]+>', '', ln).strip()[:150] or ln.strip()[:150]}")


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        raise SystemExit(__doc__)
    main(sys.argv[1])
