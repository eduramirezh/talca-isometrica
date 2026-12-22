"""Prueba la secuencia entera de un conteo, del CSV al informe, con números SINTÉTICOS y en una copia fuera del repositorio.

    transito/.venv/bin/python transito/sim/ensayo.py 2n-34o [--rapido] [--csv conteo.csv ...] [--dejar]
    python3 transito/sim/ensayo.py 2n-34o --solo-csv ensayo.csv [--alternado]     # solo un CSV sintético

Copia transito/ (sin .venv, redes ni tmp) a un directorio temporal, hace un conteo inventado (el escenario `tarde` del
JSON por --factor, con giros cambiados y llegadas de Poisson, marcado «# sintetico: si»), y corre ahí conteo.py
--escribir, build.py, experiments.py, anim.py y pack.py. Con --csv usa ese archivo (por ejemplo, uno exportado por el
contador en modo de ensayo). ~3 min con el equipo libre (6 con la carga en 50); --rapido no repite el barrido. Al final compara lo medido con lo inventado,
revisa que los datos del repositorio no cambiaron y borra la copia (--dejar la conserva, para ver el informe).
"""
import argparse
import hashlib
import json
import os
import random
import shutil
import subprocess
import sys
import tempfile
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import conteo  # noqa: E402
import esquina  # noqa: E402

AZAR = {"W": {"L": 0.18, "T": 0.70, "R": 0.12}, "E": {"L": 0.10, "T": 0.80, "R": 0.10},
        "S": {"L": 0.35, "T": 0.25, "R": 0.40}, "N": {"L": 0.30, "T": 0.40, "R": 0.30}}


def poisson(rnd, m):
    n, t = 0, rnd.expovariate(1)
    while t < m:
        n, t = n + 1, t + rnd.expovariate(1)
    return n


def csv_sintetico(E, vol, giros=AZAR, fecha="2026-04-14", inicio=18 * 60, intervalo=15, cuantos=4, alternado=False,
                  pesados=0.06, semilla=1, cola=None):
    """el texto de un CSV de conteo inventado, marcado como sintético"""
    rnd = random.Random(semilla)
    out = [f"# esquina: {E['id']}", "# quien: ensayo", "# metodo: inventado por ensayo.py", "# sintetico: si",
           "# nota: números inventados para probar la secuencia; no son de la esquina", ",".join(conteo.CAMPOS)]
    q = dict.fromkeys(esquina.CLAVES, 0)
    for i in range(cuantos):
        ramas = E["principal"] if alternado and i % 2 == 0 else E["secundaria"] if alternado else list(esquina.CLAVES)
        for k in esquina.CLAVES:
            q0, q[k] = q[k], q[k] + (cola or {}).get(k, 0)
            c = [""] * 7
            if k in ramas:
                c = [poisson(rnd, vol[k] * intervalo / 60 * giros[k][conteo.MOV[m]] * (pesados if t == "pes" else 1 - pesados))
                     for m in conteo.MOV for t in ("liv", "pes")] + [poisson(rnd, 40 * intervalo / 60)]
            colas = [q0, q[k]] if k in E["secundaria"] else ["", ""]
            if k in ramas or k in E["secundaria"]:
                out.append(",".join(map(str, [fecha, conteo.hhmm(inicio + i * intervalo), intervalo, k] + c + colas)))
    return "\n".join(out) + "\n"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("esquina")
    ap.add_argument("--csv", nargs="+")
    ap.add_argument("--solo-csv", metavar="SALIDA")
    ap.add_argument("--alternado", action="store_true", help="una persona sola: 5 min cada calle, por turnos")
    ap.add_argument("--factor", type=float, default=0.8)
    ap.add_argument("--rapido", action="store_true")
    ap.add_argument("--dejar", action="store_true")
    a = ap.parse_args()
    E = esquina.cargar(a.esquina)
    esc = "tarde" if "tarde" in E["escenarios"] else next(iter(E["escenarios"]))
    vol = {k: v * a.factor for k, v in E["escenarios"][esc]["vol"].items()}
    texto = csv_sintetico(E, vol, **(dict(alternado=True, intervalo=5, cuantos=12) if a.alternado else {}))
    if a.solo_csv:
        with open(a.solo_csv, "w", encoding="utf-8") as f:
            f.write(texto)
        return print("escrito", a.solo_csv, "(sintético)")

    def estado():
        """lo que un conteo podría ensuciar: la esquina, sus conteos, sus resultados y su informe"""
        out = {}
        for d in ("esquinas", "conteos", "resultados", "informes"):
            for r, _, fs in os.walk(os.path.join(esquina.BASE, d)):
                for f in fs:
                    if f.endswith((".json", ".csv")):
                        with open(os.path.join(r, f), "rb") as h:
                            out[os.path.join(r, f)] = hashlib.sha256(h.read()).hexdigest()
        return out
    antes = estado()
    tmp = tempfile.mkdtemp(prefix="ensayo-transito-")
    try:
        T = os.path.join(tmp, "transito")
        shutil.copytree(esquina.BASE, T, ignore=shutil.ignore_patterns(".venv", "redes", "tmp", "__pycache__"))
        paths = [os.path.abspath(p) for p in a.csv or []]
        if not paths:
            paths = [os.path.join(tmp, "sintetico.csv")]
            with open(paths[0], "w", encoding="utf-8") as f:
                f.write(texto)
        env = {**os.environ, "SIM_TMP": tmp}
        for paso in (["conteo.py", E["id"], *paths, "--escenario", esc, "--escribir"], ["build.py", E["id"]],
                     ["experiments.py", E["id"]] + (["named"] if a.rapido else []), ["anim.py", E["id"]], ["pack.py", E["id"]]):
            t = time.time()
            print(f"\n$ {' '.join(paso)}", flush=True)
            subprocess.run([sys.executable, os.path.join(T, "sim", paso[0]), *paso[1:]], check=True, env=env)
            print(f"  ({time.time() - t:.0f} s)")
        with open(os.path.join(T, "esquinas", f"{E['id']}.json")) as f:
            J = json.load(f)
        with open(os.path.join(T, "resultados", E["id"], "named.json")) as f:
            N = json.load(f)
        with open(os.path.join(T, "informes", E["id"], "data.json")) as f:
            D = json.load(f)
        s = J["escenarios"][esc]
        print(f"\n{s['label']}: contado {s['vol']}" + ("" if a.csv else f", inventado { {k: round(v) for k, v in vol.items()} }"))
        print("  demora media de todos en SUMO:", {c: round(N[esc][c]["delay"], 1) for c in N[esc]})
        assert D["scen"][esc]["origen"] == "medido" and D["scen"][esc]["vol"] == s["vol"], "data.json no trae lo contado"
        for k in esquina.CLAVES:   # SUMO simuló lo contado (Poisson: ±5 desviaciones de la media de 10 semillas)
            n, v = N[esc]["pare"][f"n_{k}"], s["vol"][k]
            assert abs(n - v) < 5 * (v / 10) ** 0.5 + 1, f"SUMO simuló {n} en {k}, no {v}"
        assert estado() == antes, "cambió la esquina, sus conteos, sus resultados o su informe en el repositorio"
        print("Bien: la secuencia corre entera y los datos del repositorio no cambiaron.")
    finally:
        if a.dejar:
            print("La copia (sintética) quedó en", tmp)
        else:
            shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
