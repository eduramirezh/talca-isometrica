# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow==13.0.0"]
# ///
"""El tono de una superficie en una foto o en una captura, medido contra una referencia neutra de la misma imagen
(una solera pintada de blanco, un muro blanco), no en valores absolutos: la exposición y el balance de blancos de cada
cámara se cancelan, y lo que queda se puede comparar entre una foto y una captura del 3D a la misma hora.

  uv run tools/tono.py foto.jpg ref=0.61,0.78,0.66,0.80 baldosa=0.30,0.85,0.60,0.95 franja=0.36,0.72,0.42,0.73
      cada recuadro es nombre=x0,y0,x1,y1 en fracciones del ancho y del alto (0–1; así sirven para la misma foto en
      otro tamaño), o en píxeles con --px. El primero es la referencia (o el que se llame «ref»). De cada uno imprime:
      el color medio (sRGB, 0–255), su luminancia lineal, la luminancia relativa a la referencia (rel), y el color
      que tendría si la referencia fuera un blanco de sRGB 235 (norm: cada canal lineal dividido por el de la
      referencia): eso es lo que se compara entre imágenes
  uv run tools/tono.py foto.jpg ref=… baldosa=… --dibujo shots/x.jpg
      además, la imagen con los recuadros dibujados, para revisar que cada uno cae donde se quiso
  uv run tools/tono.py foto.jpg sol:ref=… sol:baldosa=… sombra:ref=… sombra:baldosa=…
      con un grupo antes de «:», cada grupo tiene su referencia (una al sol, otra a la sombra): una superficie se
      compara con una referencia que recibe la misma luz y, si se puede, mira hacia el mismo lado (la cara de arriba
      de la solera con el suelo; no su cara vertical)
  uv run tools/tono.py foto.jpg ref=… baldosa=… --json
      lo mismo en JSON, para juntar varias imágenes

La media se toma en luz lineal (sRGB sin su curva): es lo que se ve de lejos, con las juntas y el dibujo de la baldosa
adentro. Lo que no cancela: la curva de contraste de cada cámara (y la del 3D, AgX), que estira o encoge la razón
entre un gris y un blanco; por eso una sola foto no decide, y se miran varias cámaras. Una referencia quemada (algún
canal sobre 250) se avisa: su razón queda corta. Así se comparó en diciembre de 2026 la baldosa de la Plaza de Armas
con sus fotos de 2014, 2017, 2018 y 2024 (docs/METODOLOGIA.md §9.8; las medidas, en el CHANGELOG).
"""
import argparse, json, sys
from pathlib import Path


def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb(v):
    v = max(0.0, min(1.0, v))
    return round(255 * (v * 12.92 if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055))


LIN = [lin(c) for c in range(256)]


def medir(im, caja):
    """media sRGB, media lineal por canal y cuántos píxeles tienen un canal quemado (> 250), de una caja en píxeles"""
    b = im.crop(caja).tobytes()
    px = [b[i:i + 3] for i in range(0, len(b), 3)]
    n = len(px)
    if not n:
        sys.exit(f'tono.py: el recuadro {caja} no tiene píxeles')
    m = [sum(p[k] for p in px) / n for k in range(3)]
    l = [sum(LIN[p[k]] for p in px) / n for k in range(3)]
    quemados = sum(1 for p in px if max(p) > 250) / n
    return m, l, quemados, n


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('imagen')
    ap.add_argument('recuadros', nargs='+', help='[grupo:]nombre=x0,y0,x1,y1')
    ap.add_argument('--px', action='store_true', help='los recuadros van en píxeles')
    ap.add_argument('--dibujo', help='guarda la imagen con los recuadros dibujados')
    ap.add_argument('--json', action='store_true')
    a = ap.parse_args()
    from PIL import Image, ImageDraw
    im = Image.open(a.imagen).convert('RGB')
    W, H = im.size
    grupos = {}
    for r in a.recuadros:
        nombre, _, v = r.partition('=')
        g, _, nombre = nombre.rpartition(':')
        try:
            x0, y0, x1, y1 = (float(t) for t in v.split(','))
        except ValueError:
            sys.exit(f'tono.py: «{r}» no es [grupo:]nombre=x0,y0,x1,y1')
        if not a.px:
            x0, x1, y0, y1 = x0 * W, x1 * W, y0 * H, y1 * H
        caja = (round(min(x0, x1)), round(min(y0, y1)), max(round(max(x0, x1)), round(min(x0, x1)) + 1),
                max(round(max(y0, y1)), round(min(y0, y1)) + 1))
        grupos.setdefault(g, []).append((nombre, caja))
    out = {}
    dib = ImageDraw.Draw(im) if a.dibujo else None
    medidas = {g: [(n, c, medir(im, c)) for n, c in filas] for g, filas in grupos.items()}  # antes de dibujar encima
    for g, filas in medidas.items():
        ref = next((f for f in filas if f[0] == 'ref'), filas[0])
        lr = ref[2][1]
        yr = 0.2126 * lr[0] + 0.7152 * lr[1] + 0.0722 * lr[2]
        if not a.json:
            print(f'{Path(a.imagen).name}' + (f' [{g}]' if g else '') + f'  (referencia: {ref[0]})')
        for nombre, caja, (m, l, q, n) in filas:
            y = 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]
            k = lin(235)
            norm = [srgb(l[j] / lr[j] * k) for j in range(3)]
            out[(g + ':' if g else '') + nombre] = {'srgb': [round(v) for v in m], 'y': round(y, 4),
                                                   'rel': round(y / yr, 3), 'norm': norm, 'quemado': round(q, 3), 'n': n}
            if not a.json:
                aviso = f'  ¡{q:.0%} quemado!' if q > 0.02 else ''
                print(f'  {nombre:14s} sRGB ({m[0]:5.1f}, {m[1]:5.1f}, {m[2]:5.1f})  Y {y:.3f}  rel {y / yr:5.2f}  '
                      f'norm ({norm[0]}, {norm[1]}, {norm[2]})  {n} px{aviso}')
            if dib:
                dib.rectangle(caja, outline=(255, 0, 255), width=2)
                dib.text((caja[0] + 3, caja[1] - 12 if caja[1] > 14 else caja[3] + 2), (g + ':' if g else '') + nombre,
                         fill=(255, 255, 0))
    if a.json:
        print(json.dumps(out, ensure_ascii=False))
    if a.dibujo:
        Path(a.dibujo).parent.mkdir(parents=True, exist_ok=True)
        im.save(a.dibujo, quality=90)


if __name__ == '__main__':
    main()
