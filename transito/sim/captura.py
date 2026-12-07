# /// script
# requires-python = ">=3.9"
# dependencies = ["playwright==1.63"]
# ///
"""Revisa el informe de una esquina en Chromium: errores de consola, ancho de la página y una captura.

    uv run transito/sim/captura.py 2n-34o [--salida transito/tmp]

Sirve transito/informes/<esquina>/ en un puerto local (la página pide data.json y anim.json con fetch, así que desde
file:// no carga), la abre a 1280 px y a 400 px, y guarda <salida>/<esquina>-{escritorio,telefono}.png (la página
entera). Sale con 1 si hubo errores o si la página se ensancha más que la ventana. Usa el Chromium de la caché de
Playwright 1.63, como tools/ (herramientas.md).
"""
import argparse
import functools
import http.server
import os
import socketserver
import sys
import threading

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("esquina")
    ap.add_argument("--salida", default=os.path.join(BASE, "tmp"))
    a = ap.parse_args()
    from playwright.sync_api import sync_playwright

    class Q(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *_):
            pass
    srv = socketserver.TCPServer(("127.0.0.1", 0), functools.partial(Q, directory=os.path.join(BASE, "informes", a.esquina)))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    os.makedirs(a.salida, exist_ok=True)
    mal = False
    with sync_playwright() as p:
        b = p.chromium.launch()
        for w, h, nombre in ((1280, 900, "escritorio"), (400, 860, "telefono")):
            pg = b.new_page(viewport={"width": w, "height": h})
            errs = []
            pg.on("console", lambda m: errs.append(m.text) if m.type == "error" else None)
            pg.on("pageerror", lambda e: errs.append(str(e)))
            pg.goto(f"http://127.0.0.1:{srv.server_address[1]}/index.html")
            pg.wait_for_timeout(4000)
            ancho = pg.evaluate("document.documentElement.scrollWidth")
            f = os.path.join(a.salida, f"{a.esquina}-{nombre}.png")
            pg.screenshot(path=f, full_page=True)
            print(f"{nombre}: {len(errs)} errores, ancho {ancho} px -> {f}")
            for e in errs:
                print("   ", e)
            mal |= bool(errs) or ancho > w
        b.close()
    srv.shutdown()
    sys.exit(1 if mal else 0)


if __name__ == "__main__":
    main()
