#!/usr/bin/env python3
"""Las tipografías del sitio en src/site/fonts/ (woff2, el subconjunto latino, los archivos de Google Fonts sin tocar) y su
@font-face para src/style.css. Solo la biblioteca estándar.

  python3 tools/fuentes.py             # baja las que faltan y escribe el bloque de @font-face de src/style.css
  python3 tools/fuentes.py --revisar   # sin red: los archivos de src/site/fonts/ están enteros y son los que pide style.css

Hasta diciembre de 2026 la página las pedía a Google Fonts: una hoja de estilos de otro servidor que bloqueaba el primer
pintado y el script en línea que parte los datos y el script, así que una respuesta lenta de Google detenía el mapa
entero (docs/PLAN-SITIO.md §3.1). FAMILIAS es la lista: para agregar un peso, súmelo ahí y corra esta herramienta. El
nombre de cada archivo lleva la versión de Google (alegreya-sc-v28-700.woff2): src/site/_headers los guarda en la caché
sin vencimiento, así que un archivo distinto tiene que llamarse distinto. La licencia (SIL Open Font License 1.1) va con
ellos, en src/site/fonts/OFL.txt. El subconjunto latino alcanza para el español; un carácter fuera de él (≈, ẞ) sale con
la fuente del sistema (unicode-range).
"""
import re, struct, sys, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FONTS, STYLE = ROOT / 'src' / 'site' / 'fonts', ROOT / 'src' / 'style.css'
FAMILIAS = ['Alegreya+SC:wght@500;700;800', 'Alegreya+Sans:ital,wght@0,400;0,500;0,700;1,400', 'IBM+Plex+Mono:wght@400;500']
# Google Fonts answers with woff2 and subsets only to a browser that it knows takes them
UA = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/153.0.0.0 Safari/537.36'
INI, FIN = '/* ---------- fonts (tools/fuentes.py) ---------- */\n', '/* ---------- end of fonts ---------- */\n'

def bajar(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': UA}), timeout=60) as r: return r.read()

def entero(b):
    """A whole woff2: its signature, and the length its header gives (a cut download has fewer bytes)."""
    return len(b) > 12 and b[:4] == b'wOF2' and struct.unpack('>I', b[8:12])[0] == len(b)

def actualizar():
    css = bajar('https://fonts.googleapis.com/css2?family=' + '&family='.join(FAMILIAS) + '&display=swap').decode()
    FONTS.mkdir(parents=True, exist_ok=True); reglas, van = [], set()
    for sub, cuerpo in re.findall(r'/\* ([\w-]+) \*/\n@font-face \{(.*?)\}', css, re.S):
        if sub != 'latin': continue
        g = lambda p: re.search(p, cuerpo).group(1)
        fam, est, peso, url, rango = g(r"font-family: '(.*?)'"), g(r'font-style: (\w+)'), g(r'font-weight: (\d+)'), g(r'url\((.*?)\)'), g(r'unicode-range: (.*?);')
        f = FONTS / f"{fam.lower().replace(' ', '-')}-{re.search(r'/(v[0-9]+)/', url).group(1)}-{peso}{'i' if est == 'italic' else ''}.woff2"
        if not f.exists() or not entero(f.read_bytes()):
            b = bajar(url)
            if not entero(b): raise SystemExit(f'fuentes: {url} llegó cortado; vuelva a correrlo')
            f.write_bytes(b)
        van.add(f.name); print('->', f.relative_to(ROOT), f'{f.stat().st_size / 1000:.1f} KB')
        reglas.append(f'@font-face{{font-family:"{fam}";font-style:{est};font-weight:{peso};font-display:swap;'
                      f'src:url("fonts/{f.name}") format("woff2");unicode-range:{rango.replace(", ", ",")}}}\n')
    for f in FONTS.glob('*.woff2'):
        if f.name not in van: f.unlink(); print('quitado', f.name)
    t = STYLE.read_text(); a, b = t.index(INI) + len(INI), t.index(FIN)
    STYLE.write_text(t[:a] + ''.join(reglas) + t[b:]); print('->', STYLE.relative_to(ROOT), f'({len(reglas)} @font-face)')

def revisar(fail):
    """What is wrong with src/site/fonts/ against the @font-face of src/style.css and src/site/404.html (make check)."""
    pide = lambda f, pre: set(re.findall(r'url\("' + pre + r'fonts/([^"]+)"\)', f.read_text())) if f.exists() else set()
    est, hay = pide(STYLE, ''), {f.name for f in FONTS.glob('*.woff2')}
    for n in sorted(est | pide(ROOT / 'src' / 'site' / '404.html', '/')):
        if n not in hay: fail(f'src/site/fonts/{n} no existe y lo pide el CSS: python3 tools/fuentes.py')
        elif not entero((FONTS / n).read_bytes()): fail(f'src/site/fonts/{n}: woff2 cortado: bórrelo y corra python3 tools/fuentes.py')
    for n in sorted(hay - est): fail(f'src/site/fonts/{n}: src/style.css no lo pide')
    if not (FONTS / 'OFL.txt').exists(): fail('src/site/fonts/OFL.txt: falta la licencia de las tipografías')

if __name__ == '__main__':
    if '-h' in sys.argv or '--help' in sys.argv: raise SystemExit(__doc__)
    if '--revisar' in sys.argv:
        bad = []; revisar(bad.append)
        for m in bad: print('FALLA:', m)
        print(f'fuentes: {len(bad)} fallas' if bad else 'fuentes: ok'); sys.exit(1 if bad else 0)
    actualizar()
