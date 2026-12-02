"""Las fichas de los hitos (config/hitos/<id>.json): lo medido de un hito, escrito una sola vez.

  python hitos_spec.py                 # las fichas: piezas, cuántas salen de datos y cuántas son propias, fuentes
  python hitos_spec.py catedral        # cada pieza con su tipo, las fotos que la respaldan (fecha y licencia) y lo aproximado
  python hitos_spec.py fuentes catedral   # sus fuentes como la línea de docs/FUENTES.md
  python hitos_spec.py difs [catedral]    # dónde la página y el 3D usan medidas distintas (pagina / m3d de cada pieza)
  python hitos_spec.py revisar         # lo que revisa make check (sale con 1 si algo falla)

Una ficha la leen los dos dibujos del hito: la página (build.py pone pagina() en DATA.hitos; src/js/hitos/<id>.js la
toma con hitoSpec('<id>')) y el modelo de cerca del 3D (modelo3d/modelos/<modelo>.gd, que extiende
modelos/entorno/hito.gd y lee la copia modelo3d/datos/hito-<id>.json, que hace `make datos3d`). Cada lado conserva su
código de dibujo; lo que comparten es esto:

  id, nombre     el id es el del archivo (y el de pois.py, si es un lugar)
  osm            {nombre: "w<id>"}: las vías, nodos o relaciones de OSM de donde sale la planta
  marco          {x, y, a (grados), de, ejes}: el marco local de `landmark.py frame`; todo lo demás va en (u, v)
  planta         [[u, v], …] antihorario: la huella (occMark en la página, el recorte en el 3D)
  colores        {nombre: "rrggbb"}: los que usan los dos; los de un solo lado, en pagina.colores o m3d.colores
  fuentes        {clave: {de, titulo | id, url, fecha, licencia, autor, muestra}}: cada foto o documento, una vez
  aproximado     lo que no tiene fuente, en una frase
  piezas         {nombre: {tipo, f, nota, aprox, osm, …medidas…, pagina: {…}, m3d: {…}}}, en el orden en que se arman
  fachadas       {nombre: {…}}: las plantillas de fachada que nombran los lados de un «cuerpo» (y su f)
  pagina, m3d    lo que es de un solo lado: colores, y en m3d el modelo (.gd), el suelo, los recortes
  vistas         {nombre: "--desde x,y --girar G …"}: dónde pararse a mirarlo (tools/modelo3d_vistas.py tomar --hito)

Las fotos siguen pegadas a lo que respaldan: cada pieza (y cada plantilla de fachada) nombra en `f` las claves de
`fuentes` de donde salió, y `aprox` dice lo que no salió de ninguna. Una pieza sin fotos lleva `f: []` y un `aprox`
que lo diga. Dentro de una pieza, `pagina` y `m3d` reemplazan las medidas que un lado dibuja distinto (la página, en
su trama de 0,5 m): así una diferencia está a la vista (`difs`) en vez de escondida en dos archivos.

Los tipos de pieza: «propia» la dibuja a mano una función con su nombre en el .gd del modelo (lo único de un hito: el
chapitel de la Catedral); las demás salen de los datos (modelos/entorno/partes.gd): «cuerpo» (un volumen sobre una
planta: muros, lados con su fachada, techo), «suelo» (un polígono plano). Sus campos, en TIPOS.

Un modelo que se dibuja entero a mano (la Plaza de Armas: plaza.gd, con sus calles en plano.gd y calles.gd) no
extiende hito.gd, que arma piezas y espera teselas: lee su ficha con `Hito.leer("<id>")` y `Hito.piezas(ficha)` (las
medidas con las del 3D encima), y todas sus piezas son «propia», cada una nombrada («"<pieza>"») en algún .gd de
modelo3d/modelos/. La ficha guarda entonces solo lo que los dos lados comparten: la planta, dónde va cada pieza, sus
medidas; el dibujo sigue en el código de cada lado.
"""
import json, re, sys, urllib.parse
from pathlib import Path
import cli
from common import ROOT, CONFIG

DIR = CONFIG / 'hitos'
LADOS = ('pagina', 'm3d')
TEXTO = ('_', 'nota', 'aprox', 'f')   # lo que la página no necesita de una pieza
CLAVES = ('_', 'id', 'nombre', 'osm', 'marco', 'planta', 'colores', 'fuentes', 'aproximado', 'piezas', 'fachadas', 'pagina',
          'm3d', 'vistas')   # las de la ficha (el docstring); la página recibe solo las de pagina()
# los campos de cada tipo de pieza que sale de datos (además de los comunes): los lee modelos/entorno/partes.gd
COMUNES = {'tipo', 'f', 'nota', 'aprox', 'osm', 'pagina', 'm3d'}
TIPOS = {
    'propia': None,   # cualquier medida: la lee su función
    'cuerpo': {'planta', 'caja', 'h', 'muro', 'mat', 'lados', 'techo'},
    'suelo': {'planta', 'caja', 'h', 'color', 'mat'},
}
FACHADA = {'f', 'nota', 'aprox', 'bahia', 'n', 'alto', 'grueso', 'zocalo', 'pilastras', 'bandas', 'vanos', 'cornisa',
           'color', 'mat', 'remate',
           'toldos', 'letreros', 'rotulos', 'balaustrada', 'muro_cortina',   # las partes de las fachadas de la plaza
           'pisos', 'vidrios', 'encendidas',   # por pisos (la Torre Talca): partes.gd fachada_pisos()
           'bajo',   # [alto, color]: el muro de otro color hasta ese alto (las Escuelas Concentradas): partes.gd muro_bajo()
           'panos'}   # [[s0, s1, z0, z1, color], …]: revoques de otro color (el Liceo Abate Molina): partes.gd panos()
VANOS = ('ventana', 'puerta', 'cortina', 'reja', 'hueco', 'persiana',
         'vitrina',   # las partes de las fachadas de la plaza (con reja: true o balcon: m, en cualquier vano)
         'cinta')   # una cinta de ventanas de un piso, con montantes (la Torre Talca)
TECHOS = ('plano', 'dos_aguas', 'perfil',
          'azotea',   # plano, detrás de un pretil (la Torre Talca)
          'cuatro_aguas')   # con alero o tras un pretil, cumbrera y limatesas (el Liceo Abate Molina)
HEX = re.compile(r'[0-9a-fA-F]{6}$')
FECHA = re.compile(r'\d{4}(-\d\d(-\d\d)?)?$')


def specs():
    """{id: ficha} of config/hitos/*.json, by file name."""
    return {f.stem: json.load(open(f)) for f in sorted(DIR.glob('*.json'))} if DIR.is_dir() else {}


def lado(spec, cual):
    """The spec as one side reads it: its colours over the shared ones and, in each piece, its measures over the shared."""
    otro = [l for l in LADOS if l != cual][0]
    propio = spec.get(cual, {})
    out = {k: v for k, v in spec.items() if k not in LADOS}
    out['colores'] = {**spec.get('colores', {}), **propio.get('colores', {})}
    out['piezas'] = {n: {**{k: v for k, v in p.items() if k not in LADOS}, **p.get(cual, {})}
                     for n, p in spec.get('piezas', {}).items()}
    out[cual] = {k: v for k, v in propio.items() if k != 'colores'}
    out.pop(otro, None)
    return out


def pagina(spec):
    """What the page gets (DATA.hitos[id]): frame, footprint, colours and each piece's measures, without the prose."""
    s = lado(spec, 'pagina')
    return {'marco': {k: s['marco'][k] for k in ('x', 'y', 'a')}, 'planta': s['planta'], 'colores': s['colores'],
            'piezas': {n: {k: v for k, v in p.items() if k not in TEXTO} for n, p in s['piezas'].items()},
            'fachadas': {n: {k: v for k, v in p.items() if k not in TEXTO} for n, p in s.get('fachadas', {}).items()},
            **s['pagina']}


def _area(q):
    return sum(q[i][0] * q[(i + 1) % len(q)][1] - q[(i + 1) % len(q)][0] * q[i][1] for i in range(len(q))) / 2


def _colores(o, donde, tiene, fail):
    """Every "color"-like value under o names a colour of the spec (or is a hex)."""
    if isinstance(o, dict):
        for k, v in o.items():
            if k in ('color', 'muro', 'marco', 'vidrio', 'tapa', 'fondo') and isinstance(v, str) and not HEX.match(v) and v not in tiene:
                fail(f'{donde}: el color «{v}» ({k}) no está en colores ni en m3d.colores')
            _colores(v, donde, tiene, fail)
    elif isinstance(o, list):
        for v in o: _colores(v, donde, tiene, fail)


def revisar(fail, root=ROOT):
    """The checks of make check on config/hitos/ (tools/check.py): `fail(msg)` for each problem."""
    fuentes_md = urllib.parse.unquote((root / 'docs' / 'FUENTES.md').read_text())
    fachadas = json.loads((root / 'config' / 'fachadas.json').read_text())
    for f in sorted((root / 'config' / 'hitos').glob('*.json')):
        d = f'config/hitos/{f.name}'
        try: s = json.load(open(f))
        except ValueError as e: fail(f'{d}: JSON inválido: {e}'); continue
        for k in ('id', 'nombre', 'osm', 'marco', 'planta', 'colores', 'fuentes', 'aproximado', 'piezas'):
            if k not in s: fail(f'{d}: falta «{k}»')
        # the page gets only some keys (pagina()): one it doesn't know is lost, and a hito that reads it (own.centro
        # outside «pagina») throws and the page never finishes loading
        for k in s:
            if k not in CLAVES: fail(f'{d}: «{k}» no es una clave de la ficha ({", ".join(CLAVES)}); lo de un solo lado va en pagina o m3d')
        if any(k not in s for k in ('marco', 'planta', 'fuentes', 'piezas')): continue
        if s.get('id') != f.stem: fail(f'{d}: su id es «{s.get("id")}» y el archivo se llama {f.stem}')
        for k in ('x', 'y', 'a', 'de'):
            if k not in s['marco']: fail(f'{d}: marco sin «{k}» (x, y en metros de grilla, a en grados, de: el comando que lo dio)')
        for n, o in s.get('osm', {}).items():
            if not re.fullmatch(r'[wnr]\d+', str(o)): fail(f'{d}: osm.{n} debe ser w<id>, n<id> o r<id>, no «{o}»')
        if len(s['planta']) < 3 or _area(s['planta']) <= 0: fail(f'{d}: la planta va en sentido antihorario en (u, v), con tres puntos o más')
        m3d, pag = s.get('m3d', {}), s.get('pagina', {})
        for donde, cs in (('colores', s.get('colores', {})), ('pagina.colores', pag.get('colores', {})), ('m3d.colores', m3d.get('colores', {}))):
            for n, c in cs.items():
                if not HEX.match(str(c)): fail(f'{d}: {donde}.{n} debe ser rrggbb, no «{c}»')
        col3d = {**s.get('colores', {}), **m3d.get('colores', {})}
        # las fuentes: cada una con fecha, licencia y enlace, citada por alguna pieza y anotada en docs/FUENTES.md
        usadas = set()
        for n, x in s['fuentes'].items():
            for k in ('de', 'url', 'fecha', 'licencia', 'muestra'):
                if not x.get(k): fail(f'{d}: la fuente «{n}» no tiene «{k}»')
            if not (x.get('titulo') or x.get('id')): fail(f'{d}: la fuente «{n}» no tiene titulo ni id')
            if x.get('fecha') and not FECHA.match(str(x['fecha'])): fail(f'{d}: la fecha de la fuente «{n}» va como AAAA[-MM[-DD]], no «{x["fecha"]}»')
            marca = str(x.get('id') or urllib.parse.unquote(x.get('url', '')))
            if marca and marca not in fuentes_md: fail(f'{d}: la fuente «{n}» no está en docs/FUENTES.md ({marca}): `python3 pipeline/hitos_spec.py fuentes {f.stem}` da la línea')
        gd = root / 'modelo3d' / 'modelos' / m3d['modelo'] if m3d.get('modelo') else None
        gd_txt = gd.read_text() if gd and gd.exists() else ''
        # el modelo extiende hito.gd (arma las piezas de datos y llama a las propias), o dibuja todo a mano y solo lee
        # la ficha con Hito.leer("<id>") (la plaza): entonces cada pieza se nombra en algún .gd de modelo3d/modelos/
        extiende = bool(re.search(r'^extends "res://modelos/entorno/hito\.gd"', gd_txt, re.M))
        lee = f'.leer("{f.stem}")' in gd_txt
        if gd and not gd_txt: fail(f'{d}: m3d.modelo nombra modelo3d/modelos/{m3d["modelo"]}, que no existe')
        elif gd and not (extiende or lee):
            fail(f'modelo3d/modelos/{m3d["modelo"]}: tiene ficha ({d}) y ni extiende modelos/entorno/hito.gd ni la lee con Hito.leer("{f.stem}")')
        if lee and not extiende:
            todos = '\n'.join(p.read_text() for p in sorted((root / 'modelo3d' / 'modelos').rglob('*.gd')))
        for grupo, items in (('piezas', s['piezas']), ('fachadas', s.get('fachadas', {}))):
            for n, p in items.items():
                pd = f'{d}: {grupo}.{n}'
                if 'f' not in p: fail(f'{pd} no tiene «f» (las fuentes que la respaldan; [] si ninguna, con su «aprox»)'); continue
                for k in p['f']:
                    if k not in s['fuentes']: fail(f'{pd} cita la fuente «{k}», que no está en fuentes')
                usadas |= set(p['f'])
                if not p['f'] and not p.get('aprox'): fail(f'{pd} no cita fuentes ni dice en «aprox» por qué')
                _colores(p, pd, col3d, fail)
                if grupo == 'fachadas':
                    for k in p:
                        if k not in FACHADA: fail(f'{pd}: campo desconocido «{k}» (hitos_spec.py FACHADA)')
                    for v in p.get('vanos', []):
                        if v.get('tipo') not in VANOS: fail(f'{pd}: vano de tipo «{v.get("tipo")}» (son: {", ".join(VANOS)})')
                    continue
                t = p.get('tipo')
                if t not in TIPOS: fail(f'{pd}: tipo «{t}» (son: {", ".join(TIPOS)})'); continue
                if p.get('osm') and p['osm'] not in s.get('osm', {}): fail(f'{pd}: osm «{p["osm"]}» no está en osm')
                if t == 'propia':
                    if extiende and not re.search(rf'^func {re.escape(n)}\(', gd_txt, re.M):
                        fail(f'{pd} es propia y modelo3d/modelos/{m3d["modelo"]} no tiene `func {n}()`')
                    elif lee and not extiende and f'"{n}"' not in todos:
                        fail(f'{pd}: ningún .gd de modelo3d/modelos/ la lee (P["{n}"]); si el 3D no la usa, va en «pagina»')
                    continue
                if lee and not extiende:
                    fail(f'{pd}: es «{t}», y modelo3d/modelos/{m3d["modelo"]} no extiende hito.gd, que la armaría: «propia»'); continue
                for k in p:
                    if k not in COMUNES | TIPOS[t]: fail(f'{pd}: campo desconocido «{k}» para un «{t}» (hitos_spec.py TIPOS)')
                if not ('planta' in p or 'caja' in p): fail(f'{pd}: un «{t}» lleva planta ([[u, v], …]) o caja ([u0, v0, u1, v1])')
                if 'planta' in p and _area(p['planta']) <= 0: fail(f'{pd}: su planta va en sentido antihorario')
                if t == 'cuerpo':
                    nl = len(p['planta']) if 'planta' in p else 4
                    if len(p.get('lados', [])) != nl: fail(f'{pd}: lados lleva uno por lado de la planta ({nl}), en su orden')
                    for l in p.get('lados', []):
                        nombre = l.get('fachada') if isinstance(l, dict) else l
                        if nombre not in ('-', 'liso') and nombre not in s.get('fachadas', {}): fail(f'{pd}: el lado «{nombre}» no es «-», «liso» ni una de fachadas')
                    if p.get('techo', {}).get('tipo', 'plano') not in TECHOS: fail(f'{pd}: techo de tipo «{p["techo"].get("tipo")}» (son: {", ".join(TECHOS)})')
        for n in s['fuentes']:
            if n not in usadas: fail(f'{d}: ninguna pieza cita la fuente «{n}» (¿qué respalda?)')
        # la página: si el hito existe, lee la ficha (y no repite el marco)
        js = root / 'src' / 'js' / 'hitos' / f'{f.stem}.js'
        if js.exists():
            t = js.read_text()
            if f"hitoSpec('{f.stem}')" not in t: fail(f'src/js/hitos/{js.name}: tiene ficha ({d}) y no la lee con hitoSpec(\'{f.stem}\')')
            if re.search(r'localFrame\(\s*-?\d', t): fail(f'src/js/hitos/{js.name}: repite el marco con números; lo da hitoSpec(\'{f.stem}\').F')
        # la copia que lee Godot, si está: la misma (make datos3d), salvo las vistas, que Godot no lee (las estaciones
        # de modelo3d_vistas.py y del video se leen de config/; así una vista nueva en un worktree no hace fallar el
        # make check de los demás, que comparten datos/)
        copia = root / 'modelo3d' / 'datos' / f'hito-{f.name}'
        def sin_vistas(b):
            try: return {k: v for k, v in json.loads(b).items() if k != 'vistas'}
            except (ValueError, AttributeError): return None
        if copia.exists() and copia.read_bytes() != f.read_bytes() and sin_vistas(copia.read_bytes()) != sin_vistas(f.read_bytes()):
            fail(f'modelo3d/datos/hito-{f.name} no es la copia de {d}: corra `make datos3d` (el 3D dibujaría la ficha anterior)')
        # la ficha gana: modelos/fachadas.gd salta los edificios de su osm (de_fichas()), así que una entrada suya en
        # config/fachadas.json ya no la lee nadie (la página dibuja el hito)
        if m3d.get('modelo'):
            for n, o in s.get('osm', {}).items():
                if o in fachadas:
                    fail(f'config/fachadas.json: {o} ({d}: osm.{n}) lo dibuja {m3d["modelo"]}, y modelos/fachadas.gd y la página no leen su entrada: quítela (lo medido va en la ficha)')



def huerfanas(root=ROOT):
    """The copies in modelo3d/datos/ without a spec here: one of a landmark that was removed (make datos3d deletes
    nothing), or one written by another worktree, since every worktree shares the main copy's datos/ (so this is
    only a warning, never a make check failure)."""
    d = root / 'modelo3d' / 'datos'
    return [c.name for c in sorted(d.glob('hito-*.json')) if not (root / 'config' / 'hitos' / c.name[5:]).exists()] if d.is_dir() else []


def _fuente(x):
    return f"{x.get('fecha', '?')}, {x.get('licencia', '?')}" + (f", {x['autor']}" if x.get('autor') else '')


def cmd_lista():
    """Las fichas, una por línea."""
    for i, s in specs().items():
        ps = s['piezas']
        propias = [n for n, p in ps.items() if p.get('tipo') == 'propia']
        print(f"{i}: {len(ps)} piezas ({len(ps) - len(propias)} de datos, {len(propias)} propias), {len(s['fuentes'])} fuentes; "
              f"modelo {s.get('m3d', {}).get('modelo', '—')}")


def cmd_hito(i):
    """Cada pieza de una ficha con su tipo, sus fuentes y lo aproximado."""
    s = specs().get(i) or cli.fail(f'no hay config/hitos/{i}.json')
    print(f"{s['nombre']} ({i}); marco {s['marco']['x']}, {s['marco']['y']}, {s['marco']['a']}° ({s['marco']['de']})")
    for grupo in ('piezas', 'fachadas'):
        for n, p in s.get(grupo, {}).items():
            print(f"\n{n}  [{p.get('tipo', 'fachada')}]" + (f"  OSM {s['osm'][p['osm']]}" if p.get('osm') else ''))
            for k in p.get('f', []):
                x = s['fuentes'][k]
                print(f"    {k}: «{x.get('titulo') or x.get('id')}» ({_fuente(x)})")
            if not p.get('f'): print('    sin fotos')
            if p.get('aprox'): print(f"    aproximado: {p['aprox']}")
    print(f"\nAproximado en general: {s['aproximado']}")


def cmd_fuentes(i):
    """Las fuentes de una ficha como la línea de docs/FUENTES.md."""
    s = specs().get(i) or cli.fail(f'no hay config/hitos/{i}.json')
    ps = list(s['piezas'].items()) + [(f'fachada {n}', p) for n, p in s.get('fachadas', {}).items()]
    out = []
    for k, x in s['fuentes'].items():
        en = ', '.join(n for n, p in ps if k in p.get('f', []))
        nombre = f"«{x['titulo']}»" if x.get('titulo') else f"{x['de']} {x['id']}"
        out.append(f"[{nombre}]({x['url']}) ({_fuente(x)}: {en})")
    print(f"- **{s['nombre']}** (`config/hitos/{i}.json`, que dice qué pieza respalda cada una): " + '; '.join(out) + '.')


def cmd_difs(i=None):
    """Las medidas que la página y el 3D dibujan distinto."""
    for k, s in specs().items():
        if i and k != i: continue
        for n, p in s['piezas'].items():
            for m in sorted(set(p.get('pagina', {})) | set(p.get('m3d', {}))):
                a, b = p.get('pagina', {}).get(m, p.get(m)), p.get('m3d', {}).get(m, p.get(m))
                if a != b and a is not None and b is not None: print(f'{k} {n}.{m}: página {json.dumps(a)}  ·  3D {json.dumps(b)}')


def cmd_revisar():
    """Lo que revisa make check."""
    bad = []
    revisar(bad.append)
    for m in bad: print('FALLA:', m)
    for n in huerfanas():
        print(f'aviso: modelo3d/datos/{n} no tiene ficha aquí (de un hito quitado, o de otro worktree: datos/ es compartida)')
    print(f'hitos_spec: {len(bad)} fallas' if bad else f'hitos_spec: ok ({len(specs())} fichas)')
    return 1 if bad else 0


if __name__ == '__main__':
    a = sys.argv[1:]
    if not a: cmd_lista()
    elif a[0] in ('fuentes', 'difs', 'revisar') or a[0].startswith('-'):
        sys.exit(cli.run({'fuentes': cmd_fuentes, 'difs': cmd_difs, 'revisar': cmd_revisar}, __doc__))
    else: cmd_hito(a[0])
