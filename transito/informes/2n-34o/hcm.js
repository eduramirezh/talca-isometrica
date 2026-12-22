/* HCM 6 (TRB 2016), simplificado: copia de transito/sim/hcm.py (deben dar lo mismo: pack.py lo revisa con node).
   PARE (cap. 20) y rotonda de un carril (cap. 22). Demoras en s/veh, volúmenes en veh/h, giros {R,T,L}.
   roles {M1,M2,m1,m2} (esquina.roles) y el orden del anillo (esquina.anillo) vienen en data.json. */
(function (root) {
  const PHV = 0.05, T = 0.25, V = 50 / 3.6;
  function ctrlDelay(v, c, k = 5) {
    if (c <= 0) return 999;
    const x = v / c;
    return 3600 / c + 900 * T * ((x - 1) + Math.sqrt((x - 1) ** 2 + (3600 / c) * x / (450 * T))) + k * Math.min(x, 1);
  }
  function los(d, x = 0) {
    if (x > 1) return "F";
    for (const [lim, l] of [[10, "A"], [15, "B"], [25, "C"], [35, "D"], [50, "E"]]) if (d <= lim) return l;
    return "F";
  }
  function geom(vt, path, straight, a = 1.5, b = 2.0) {
    const dv = V - vt;
    return dv * dv / (2 * b * V) + dv * dv / (2 * a * V) + path / vt - straight / V;
  }
  function cp(vc, tc, tf) {
    if (vc <= 0) return 3600 / tf;
    return vc * Math.exp(-vc * tc / 3600) / (1 - Math.exp(-vc * tf / 3600));
  }
  function split(vol, turns) {
    const m = {};
    for (const a in vol) m[a] = { R: vol[a] * turns[a].R, T: vol[a] * turns[a].T, L: vol[a] * turns[a].L };
    return m;
  }
  function twsc(vol, turns, r, phv = PHV) {
    const mm = split(vol, turns), W = mm[r.M1], E = mm[r.M2], S = mm[r.m1], N = mm[r.m2];
    const tcHV = 1.0 * phv, tfHV = 0.9 * phv;
    const c1 = cp(E.T + E.R, 4.1 + tcHV, 2.2 + tfHV), c4 = cp(W.T + W.R, 4.1 + tcHV, 2.2 + tfHV);
    const p01 = 1 - W.L / c1, p04 = 1 - E.L / c4;
    const pstar = (p0, a) => { const y = (a.T + a.R) / 1800; return y < 1 ? Math.max(0, 1 - (1 - p0) / (1 - y)) : 0; };
    const ps1 = pstar(p01, W), ps4 = pstar(p04, E);
    const vcSR = W.T + 0.5 * W.R, vcNR = E.T + 0.5 * E.R;
    const vcST = 2 * (W.L + E.L) + W.T + 0.5 * W.R + E.T + E.R;
    const vcNT = 2 * (W.L + E.L) + E.T + 0.5 * E.R + W.T + W.R;
    const vcSL = 2 * W.L + W.T + 0.5 * W.R + 2 * E.L + E.T + 0.5 * E.R + 0.5 * N.R + 0.5 * N.T;
    const vcNL = 2 * E.L + E.T + 0.5 * E.R + 2 * W.L + W.T + 0.5 * W.R + 0.5 * S.R + 0.5 * S.T;
    const cSR = cp(vcSR, 6.2 + tcHV, 3.3 + tfHV), cNR = cp(vcNR, 6.2 + tcHV, 3.3 + tfHV);
    const cST = cp(vcST, 6.5 + tcHV, 4.0 + tfHV) * ps1 * ps4, cNT = cp(vcNT, 6.5 + tcHV, 4.0 + tfHV) * ps1 * ps4;
    const pprime = p2 => 0.65 * p2 - p2 / (p2 + 3) + 0.6 * Math.sqrt(Math.max(p2, 0));
    const pST = cST > 0 ? Math.max(0, 1 - S.T / cST) : 0, pNT = cNT > 0 ? Math.max(0, 1 - N.T / cNT) : 0;
    const pSR = Math.max(0, 1 - S.R / cSR), pNR = Math.max(0, 1 - N.R / cNR);
    const cSL = cp(vcSL, 7.1 + tcHV, 3.5 + tfHV) * pprime(ps1 * ps4 * pNT) * pNR;
    const cNL = cp(vcNL, 7.1 + tcHV, 3.5 + tfHV) * pprime(ps1 * ps4 * pST) * pSR;
    const out = {};
    for (const [k, a, cs] of [[r.m1, S, [cSL, cST, cSR]], [r.m2, N, [cNL, cNT, cNR]]]) {
      const v = a.L + a.T + a.R;
      const den = [a.L, a.T, a.R].reduce((s, x, i) => s + x / Math.max(cs[i], 1e-6), 0);
      const c = den > 0 ? v / den : 1e9, d = ctrlDelay(v, c);
      out[k] = { v, c, x: v / c, d, los: los(d, v / c) };
    }
    for (const [k, a, cl, ps] of [[r.M1, W, c1, ps1], [r.M2, E, c4, ps4]]) {
      const v = a.L + a.T + a.R;
      const dLT = ctrlDelay(a.L, cl), dT = (1 - ps) * dLT;
      const g = (a.L * geom(5.5, 18, 18) + a.R * geom(5, 10, 10)) / v;
      const d = (a.L * dLT + (a.T + a.R) * dT) / v + g;
      out[k] = { v, c: cl, x: a.L / cl, d, los: los(d) };
    }
    return out;
  }
  function roundabout(vol, turns, order, icd = 28, vRing = 27 / 3.6, phv = PHV) {
    const m = split(vol, turns), steps = { R: 1, T: 2, L: 3 };
    const fpce = 1 + phv, R = icd / 2 - 3, out = {};
    order.forEach((a, i) => {
      let vc = 0;
      order.forEach((b, j) => {
        if (b === a) return;
        const k = ((i - j) % 4 + 4) % 4;
        for (const mv in steps) if (steps[mv] > k) vc += m[b][mv];
      });
      const v = vol[a], c = 1380 * Math.exp(-1.02e-3 * vc * fpce) / fpce;
      let d = ctrlDelay(v, c), g = 0;
      for (const mv in steps) {
        const st = steps[mv], ang = { 1: 90, 2: 180, 3: 270 }[st];
        const path = R * ang * Math.PI / 180 + 12, straight = { 1: 12, 2: icd, 3: icd + 6 }[st];
        g += m[a][mv] * geom(st > 1 ? vRing : Math.min(vRing, 20 / 3.6), path, straight);
      }
      d += g / v;
      out[a] = { v, c, vc, x: v / c, d, los: los(d, v / c) };
    });
    return out;
  }
  const api = { twsc, roundabout, los };
  if (typeof module !== "undefined") module.exports = api; else root.HCM = api;
})(this);
