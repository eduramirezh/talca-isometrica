"""Desde qué volúmenes cambia la respuesta de una esquina, y cuánta precisión necesita un conteo para decidirla.

    python3 transito/sim/umbrales.py 2n-34o [--control rotonda|minirot]     # solo biblioteca estándar: no corre SUMO

Lee el barrido ya corrido (resultados/<esquina>/sweep.json) y calcula el HCM en el momento. «Gana la rotonda» quiere
decir que los dos métodos le dan menos demora media por vehículo que al PARE; «no coinciden», que uno de los dos
prefiere el PARE (con el HCM, casi siempre por menos de 15 s). Imprime:

  1. el borde: para cada volumen de la principal, desde cuánto en la secundaria gana la rotonda con los dos métodos, y
     cuánto esperan ahí los de la secundaria con el PARE;
  2. el margen de cada escenario: cuánto tendría que bajar la secundaria, la principal o las dos juntas para dejar de
     estar en «gana la rotonda» (o subir, para entrar). Un conteo decide si su incertidumbre (conteo.py) cabe ahí;
  3. cuánto mueven el borde otros giros (solo con el HCM: el barrido de SUMO se corrió con los de la esquina).

Entre las celdas del barrido se interpola la diferencia de SUMO (bilineal); fuera de él se usa la celda del borde, y se
avisa. Lo usa conteo.py para decir de qué lado cae un conteo.
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import esquina  # noqa: E402
import hcm  # noqa: E402

GANA, NO, PARE = "gana la rotonda", "no coinciden", "gana el PARE"


def barrido(E):
    with open(esquina.ruta("resultados", E["id"], "sweep.json")) as f:
        return json.load(f)


def totales(E, vol):
    return sum(vol[k] for k in E["principal"]), sum(vol[k] for k in E["secundaria"])


def _tramo(xs, x):
    x = min(max(x, xs[0]), xs[-1])
    i = next(i for i in range(len(xs) - 1) if x <= xs[i + 1])
    return xs[i], xs[i + 1], (x - xs[i]) / (xs[i + 1] - xs[i])


def sumo(E, S, M, m, f):
    """f(celda) interpolada en (M, m)"""
    a, b, t = _tramo(E["barrido"]["principal"], M)
    c, d, u = _tramo(E["barrido"]["secundaria"], m)
    v = {(x, y): f(S[f"{x}_{y}"]) for x in (a, b) for y in (c, d)}
    return (1 - t) * ((1 - u) * v[a, c] + u * v[a, d]) + t * ((1 - u) * v[b, c] + u * v[b, d])


def dentro(E, M, m):
    p, s = E["barrido"]["principal"], E["barrido"]["secundaria"]
    return p[0] <= M <= p[-1] and s[0] <= m <= s[-1]


def dif(E, S, vol, c="rotonda"):
    """(SUMO, HCM): demora media por vehículo con la rotonda menos con el PARE, en s; negativa, ahorro"""
    M, m = totales(E, vol)
    H = hcm.todos(E, vol)
    return (sumo(E, S, M, m, lambda r: r[c]["delay"] - r["pare"]["delay"]),
            hcm.promedio(H[c]) - hcm.promedio(H["pare"]))


def veredicto(E, S, vol, c="rotonda"):
    a, b = dif(E, S, vol, c)
    return GANA if a < 0 and b < 0 else PARE if a > 0 and b > 0 else NO


def borde(E, M, c="rotonda", S=None):
    """la menor secundaria (veh/h, de 5 en 5) desde la que gana la rotonda; sin S, solo con el HCM. None: ninguna"""
    B = E["barrido"]["secundaria"]
    ult = None
    for m in range(B[-1], B[0] - 1, -5):
        vol = esquina.barrido(E, M, m)
        H = hcm.todos(E, vol)
        if hcm.promedio(H[c]) - hcm.promedio(H["pare"]) >= 0 or (S and dif(E, S, vol, c)[0] >= 0):
            break
        ult = m
    return ult


def margen(E, S, vol, ramas, c="rotonda"):
    """el factor por el que hay que multiplicar esas ramas para que cambie el veredicto; None si no cambia entre 0,3 y 2"""
    v0 = veredicto(E, S, vol, c) == GANA
    for i in range(1, 101):
        f = 1 - i * 0.01 if v0 else 1 + i * 0.01
        if f < 0.3:
            return None
        if (veredicto(E, S, {k: v * (f if k in ramas else 1) for k, v in vol.items()}, c) == GANA) != v0:
            return round(f, 2)
    return None


def mover(E, ramas, de, a, pts):
    """los giros de la esquina con pts (0-1) movidos de un giro a otro en esas ramas"""
    G = {k: dict(v) for k, v in E["giros"].items()}
    for k in ramas:
        x = min(pts, G[k][de])
        G[k][de] -= x
        G[k][a] += x
    return {**E, "giros": G}


def seg(x):
    return f"{x:.0f} s" if x < 90 else f"{x / 60:.1f} min".replace(".", ",")


def pct(f):
    return "no cambia" if f is None else f"{(f - 1) * 100:+.0f} %".replace("-", "−")


def calle(E, par):
    return E["ramas"][E[par][0]]["calle"]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("esquina")
    ap.add_argument("--control", default="rotonda")
    a = ap.parse_args()
    E, c = esquina.cargar(a.esquina), a.control
    S = barrido(E)
    P, Q = calle(E, "principal"), calle(E, "secundaria")
    print(f"1. El borde ({E['rotondas'][c]['nombre']} contra PARE), en veh/h de los dos sentidos\n")
    print(f"{P:>10}  {Q} desde   % de {P}   espera en {Q} con PARE en el borde (SUMO / HCM)")
    for M in E["barrido"]["principal"]:
        m = borde(E, M, c, S)
        if m is None:
            print(f"{M:10}  más de {E['barrido']['secundaria'][-1]}")
            continue
        w = sumo(E, S, M, m, lambda r: r["pare"]["delay_minor"])
        h = hcm.promedio(hcm.todos(E, esquina.barrido(E, M, m))["pare"], E["secundaria"])
        print(f"{M:10}  {m:12}  {100 * m / M:11.0f} %   {seg(w)} / {seg(h)}")
    print(f"\n2. El margen de cada escenario: cuánto cambia para que cambie la respuesta\n")
    print(f"{'escenario':12} {'origen':9} {P + ' / ' + Q:>24}  {'hoy da':16} solo {Q:12} solo {P:10} las dos juntas")
    for k, s in E["escenarios"].items():
        X, (M, m) = esquina.para(E, k), totales(E, s["vol"])
        f = [margen(X, S, s["vol"], r, c) for r in (E["secundaria"], E["principal"], esquina.CLAVES)]
        print(f"{k:12} {s.get('origen', 'supuesto'):9} {M:12.0f} / {m:9.0f}  {veredicto(X, S, s['vol'], c):16} "
              f"{pct(f[0]):>17} {pct(f[1]):>15} {pct(f[2]):>14}")
    print("\n3. Otros giros (solo HCM): el borde en la secundaria, en veh/h\n")
    casos = [("los de la esquina", E)]
    for par in ("secundaria", "principal"):
        for de, x, t in (("L", "R", "de izquierda a derecha"), ("T", "L", "de recto a izquierda")):
            casos.append((f"{calle(E, par)}: hasta 15 puntos {t}", mover(E, E[par], de, x, 0.15)))
    ms = [M for M in E["barrido"]["principal"] if M >= 800]
    print(f"{P:52}" + "".join(f"{M:7}" for M in ms))
    for t, X in casos:
        print(f"{t:52}" + "".join(f"{borde(X, M, c) or '—':>7}" for M in ms))


if __name__ == "__main__":
    main()
