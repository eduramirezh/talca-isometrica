"""Método analítico: el HCM 6 (Highway Capacity Manual, 6.ª ed., TRB 2016), simplificado para un cruce de cuatro
ramas con una pista por sentido, sin pendiente ni bandejón de espera. Es el segundo método del estudio: confirma a
SUMO donde coinciden y acota la incertidumbre donde no. Su copia en JavaScript (la calculadora del informe) es
transito/informes/<esquina>/hcm.js: deben dar lo mismo (pack.py lo revisa con node si está).

    python transito/sim/hcm.py 2n-34o        # demora y nivel de servicio por rama en cada escenario de la esquina

PARE (cap. 20): capacidades potenciales con tc y tf de una principal de una pista por sentido, con los pesados de la
esquina o del escenario (tc,HV = 1,0, tf,HV = 0,9), impedancias de rango 2-4, el bloqueo de la pista compartida por quien dobla a la
izquierda desde la principal (p*0) y la capacidad de la pista compartida de la secundaria.
Rotonda (cap. 22): c = 1380 exp(-1,02e-3 vc) en pc/h, con el flujo que circula frente a cada entrada.
Demora de control con la fórmula del HCM (T = 0,25 h); para comparar lo mismo, se le suma la demora geométrica: lo
que se pierde frenando para la rotonda (todos) o para doblar. El HCM da más demora a la rotonda que SUMO con poco
tránsito (trampa «El HCM y SUMO no miden la misma demora») y se dispara cerca de capacidad cero (el informe corta en
15 min: trampa «El HCM se dispara cerca de capacidad cero»).

Roles (esquina.roles): M1 y M2 son las ramas de la principal, m1 y m2 las de la secundaria; el viraje a la derecha
de m1 se suma a la corriente que sigue derecho desde M1.
"""
import math
import os
import sys

PHV = 0.05
T = 0.25


def ctrl_delay(v, c, const=5.0):
    if c <= 0:
        return 999.0
    x = v / c
    return 3600 / c + 900 * T * ((x - 1) + math.sqrt((x - 1) ** 2 + (3600 / c) * x / (450 * T))) + const * min(x, 1)


def los(d, x=0):
    if x > 1:
        return "F"
    for lim, l in ((10, "A"), (15, "B"), (25, "C"), (35, "D"), (50, "E")):
        if d <= lim:
            return l
    return "F"


def geom_loss(v_turn, path, straight, V=50 / 3.6, a=1.5, b=2.0):
    """lo que se pierde frenando de V a v_turn, recorriendo path m en vez de straight m, y acelerando de vuelta"""
    dv = V - v_turn
    return dv * dv / (2 * b * V) + dv * dv / (2 * a * V) + path / v_turn - straight / V


def cp(vc, tc, tf):
    if vc <= 0:
        return 3600 / tf
    return vc * math.exp(-vc * tc / 3600) / (1 - math.exp(-vc * tf / 3600))


def twsc(vol, turns, r, phv=PHV):
    m = {a: {k: vol[a] * s for k, s in turns[a].items()} for a in vol}
    W, E, S, N = m[r["M1"]], m[r["M2"]], m[r["m1"]], m[r["m2"]]
    tcHV, tfHV = 1.0 * phv, 0.9 * phv
    c1 = cp(E["T"] + E["R"], 4.1 + tcHV, 2.2 + tfHV)     # izquierda desde M1, contra lo que viene de M2
    c4 = cp(W["T"] + W["R"], 4.1 + tcHV, 2.2 + tfHV)
    p01, p04 = 1 - W["L"] / c1, 1 - E["L"] / c4

    def pstar(p0, a):  # quien dobla a la izquierda tapa la única pista de la principal
        y = (a["T"] + a["R"]) / 1800
        return max(0.0, 1 - (1 - p0) / (1 - y)) if y < 1 else 0.0
    ps1, ps4 = pstar(p01, W), pstar(p04, E)
    vc_SR = W["T"] + 0.5 * W["R"]
    vc_NR = E["T"] + 0.5 * E["R"]
    vc_ST = 2 * (W["L"] + E["L"]) + W["T"] + 0.5 * W["R"] + E["T"] + E["R"]
    vc_NT = 2 * (W["L"] + E["L"]) + E["T"] + 0.5 * E["R"] + W["T"] + W["R"]
    vc_SL = 2 * W["L"] + W["T"] + 0.5 * W["R"] + 2 * E["L"] + E["T"] + 0.5 * E["R"] + 0.5 * N["R"] + 0.5 * N["T"]
    vc_NL = 2 * E["L"] + E["T"] + 0.5 * E["R"] + 2 * W["L"] + W["T"] + 0.5 * W["R"] + 0.5 * S["R"] + 0.5 * S["T"]
    cSR, cNR = cp(vc_SR, 6.2 + tcHV, 3.3 + tfHV), cp(vc_NR, 6.2 + tcHV, 3.3 + tfHV)
    cST = cp(vc_ST, 6.5 + tcHV, 4.0 + tfHV) * ps1 * ps4
    cNT = cp(vc_NT, 6.5 + tcHV, 4.0 + tfHV) * ps1 * ps4

    def pprime(p2):
        return 0.65 * p2 - p2 / (p2 + 3) + 0.6 * math.sqrt(max(p2, 0))
    pST = max(0, 1 - S["T"] / cST) if cST > 0 else 0
    pNT = max(0, 1 - N["T"] / cNT) if cNT > 0 else 0
    pSR, pNR = max(0, 1 - S["R"] / cSR), max(0, 1 - N["R"] / cNR)
    cSL = cp(vc_SL, 7.1 + tcHV, 3.5 + tfHV) * pprime(ps1 * ps4 * pNT) * pNR
    cNL = cp(vc_NL, 7.1 + tcHV, 3.5 + tfHV) * pprime(ps1 * ps4 * pST) * pSR
    out = {}
    for k, a, cs in ((r["m1"], S, (cSL, cST, cSR)), (r["m2"], N, (cNL, cNT, cNR))):
        v = a["L"] + a["T"] + a["R"]
        den = sum(x / max(c, 1e-6) for x, c in zip((a["L"], a["T"], a["R"]), cs))
        csh = v / den if den > 0 else 1e9
        d = ctrl_delay(v, csh)
        out[k] = dict(v=v, c=csh, x=v / csh, d=d, los=los(d, v / csh))
    for k, a, cl, ps in ((r["M1"], W, c1, ps1), (r["M2"], E, c4, ps4)):
        v = sum(a.values())
        dLT = ctrl_delay(a["L"], cl)
        geo = (a["L"] * geom_loss(5.5, 18, 18) + a["R"] * geom_loss(5, 10, 10)) / v
        d = (a["L"] * dLT + (a["T"] + a["R"]) * (1 - ps) * dLT) / v + geo
        out[k] = dict(v=v, c=cl, x=a["L"] / cl, d=d, los=los(d))
    return out


def roundabout(vol, turns, order, icd=28, v_ring=27 / 3.6, phv=PHV):
    """order: las ramas en el sentido de la circulación (esquina.anillo)"""
    m = {a: {k: vol[a] * s for k, s in turns[a].items()} for a in vol}
    steps = {"R": 1, "T": 2, "L": 3}          # la salida de cada movimiento, en ramas desde la entrada
    fpce = 1 + phv * (2.0 - 1)
    R = icd / 2 - 3
    out = {}
    for i, a in enumerate(order):
        vc = 0.0
        for j, b in enumerate(order):
            if b != a:
                k = (i - j) % 4                 # ramas entre la entrada de b y la de a
                vc += sum(m[b][mv] for mv, st in steps.items() if st > k)
        v = vol[a]
        c = 1380 * math.exp(-1.02e-3 * vc * fpce) / fpce
        d = ctrl_delay(v, c)
        geo = 0.0
        for mv, st in steps.items():
            path = R * math.radians({1: 90, 2: 180, 3: 270}[st]) + 2 * 6   # más las curvas de entrada y salida
            straight = {1: 12, 2: icd, 3: icd + 6}[st]
            geo += m[a][mv] * geom_loss(v_ring if st > 1 else min(v_ring, 20 / 3.6), path, straight)
        out[a] = dict(v=v, c=c, vc=vc, x=v / c, d=d + geo / v, los=los(d + geo / v, v / c))
    return out


def todos(E, vol):
    """{control: {rama: resultado}} para la esquina E (esquina.cargar; de un escenario, esquina.para)"""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import esquina
    r, o = esquina.roles(E), esquina.anillo(E)
    phv = E.get("pesados", PHV)
    out = {"pare": twsc(vol, E["giros"], r, phv)}
    for c, p in E["rotondas"].items():
        out[c] = roundabout(vol, E["giros"], o, icd=p["icd"], v_ring=p["vel_kmh"] / 3.6, phv=phv)
    return out


def promedio(res, ramas=None, tope=900):
    ks = ramas or list(res)
    vt = sum(res[a]["v"] for a in ks)
    return sum(res[a]["v"] * min(res[a]["d"], tope) for a in ks) / vt


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        raise SystemExit(__doc__)
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import esquina
    E = esquina.cargar(sys.argv[1])
    for k, s in E["escenarios"].items():
        for c, res in todos(esquina.para(E, k), s["vol"]).items():
            print(f"{k:8} {c:8}", {a: (round(x["d"], 1), x["los"], round(x["x"], 2)) for a, x in res.items()},
                  round(promedio(res), 1))
