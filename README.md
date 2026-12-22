# Talca Isométrica

Maqueta isométrica interactiva de Talca (Región del Maule, Chile) que destaca los lugares del ámbito jurídico (tribunales, fiscalías, defensorías, notarías, registros, academia y la historia legal de la ciudad) junto a sus hitos urbanos. Cubre toda la comuna de Talca (232 km²), recortada por su límite: la ciudad y el campo que la rodea. Está hecha sobre datos reales: las manzanas del Censo 2017 de la comuna y la red vial de OpenStreetMap.

**Verla en línea: [talca.eduramirez.com](https://talca.eduramirez.com/)** · En 3D: [talca.eduramirez.com/3d](https://talca.eduramirez.com/3d/) · Código: [github.com/eduramirezh/talca-isometrica](https://github.com/eduramirezh/talca-isometrica) · Un proyecto de [Edu Ramírez](https://eduramirez.com/).

![Vista del barrio judicial de la Alameda](docs/img/barrio-judicial.jpg)

- **55 lugares** en 8 categorías, cada uno con dirección y fuente; en los datos (`data/pois.csv`), también sus coordenadas y el nivel de confianza de la ubicación.
- **Dos recorridos guiados:** la Ruta de la Justicia y Talca icónica.
- **~89.000 edificios:** ~3.900 de OpenStreetMap con su planta (todo el centro, y supermercados, colegios, torres y villas en el resto de la comuna), ~67.000 huellas de Microsoft y Google (vía Overture Maps) donde OSM no los tiene, con pisos de Google Open Buildings 2.5D, ~18.000 generados en el navegador frente a cada calle real en los frentes que quedan libres, con alturas según la densidad del censo, y 24 hitos con modelo propio, sobre su planta real.
- **Relieve real** del modelo de elevación Copernicus GLO-30: los cerros del poniente y las terrazas de la ciudad hacia sus ríos, con exageración logarítmica.
- **Vistas:** pixel art (píxeles de 0,5 m con contorno), modo noche, giro de la vista en 90°, tema claro y oscuro, y diseño para móvil.
- **Nada de otro servidor:** la página, el script, three.js, los datos y las tipografías salen del mismo sitio (~1,5 MB comprimidos la primera vez, más el póster; después, solo lo que cambió).

## Inicio rápido

No hace falta descargar nada para ver o modificar la página: los datos procesados ya están en `data/`.

```bash
npm install         # una vez: three.js r128, que make build copia a dist/, acorn (quita los comentarios del script publicado) y ESLint (package.json, versiones fijas)
make build          # -> dist/: index.html y assets/ (el script, three.js y los datos)
make serve          # sirve en http://localhost:8765 y lo abre en el navegador (desde file:// no carga: pide sus datos con fetch)
make check          # revisión rápida (<1 s): JSON, marcadores, hitos, node --check, los archivos que pide la página; make hooks la deja en el pre-commit
make smoke          # carga la página en Chromium y falla si hay errores o la generación sale vacía (~1 min)
```

La maqueta en 3D (Godot 4.7, `modelo3d/`) sin armarla, con las teselas del sitio:

```bash
python3 tools/bajar_mapa.py                 # modelo3d/mapa/ y datos/ de talca.eduramirez.com/3d/ (~170 MB, ~600 MB en disco)
godot --headless --path modelo3d --import   # la primera vez
godot --path modelo3d                       # el visor: arrastrar gira, rueda acerca, WASD mueve
```

Para regenerar todo desde las fuentes originales:

```bash
make fetch          # descarga manzanas del Censo, grafo vial OSM y elevación (Copernicus y SRTM) a raw/ (~117 MB, requiere git y curl)
make osm            # la API de OpenStreetMap sobre la comuna: caminos rurales, Ruta 5 y vía (~240 cajas, ~35 MB)
make all            # geometría -> lugares -> HTML
make validate       # compara cada lugar con su dirección en la grilla
```

Requisitos: Python 3.9+ (el pipeline usa solo la biblioteca estándar). Opcionales:

- `pip install -r requirements.txt` para los paneles de diagnóstico y las capturas (o, sin instalar, `uv run tools/x.py`, que lee el encabezado del archivo). Las versiones van fijas y las sube Dependabot (`.github/dependabot.yml`; CLAUDE.md, «Dependencias»); `requirements-geo.txt`, las de `tools/ml_buildings.py` y `tools/sentinel.py`.
- `python -m playwright install chromium` y `npm install` para las capturas sin conexión.

### En Linux

Probado en Linux Mint 22.3 (base Ubuntu 24.04, X11) con una GTX 1650, en noviembre de 2026: la página, las capturas, `make modelo3d` y `make cine`. Lo mismo que en el Mac, con estas diferencias:

- Node, Python, make y ffmpeg de la distribución sirven (`apt install nodejs npm python3 make ffmpeg`); [uv](https://docs.astral.sh/uv/) para las herramientas de `tools/`.
- El Chromium de las capturas, una vez: `uv run --with "playwright==1.63" python -m playwright install chromium-headless-shell` (queda en `~/.cache/ms-playwright/`). En una distribución que no es Ubuntu ni Debian, Playwright avisa y baja la versión de Ubuntu 24.04, que funciona.
- La GPU en las herramientas de Playwright: `--gl gpu` usa la NVIDIA si está su driver propietario, o si no la GPU por omisión por EGL (`--gl nvidia` y `--gl egl` eligen una). La carga del mapa es de la CPU (~14 s con cualquiera), pero dibujar un cuadro de toda la comuna pasa de ~5 s con SwiftShader a 70 ms en una Intel UHD 630 y 15 ms en la GTX 1650: lo notan `video.py` (la usa por omisión), `gif.py` y `perf.py`. `regress.py` y `hitos.py` comparan contra referencias tomadas con SwiftShader: ahí no cambie el `--gl`.
- La maqueta en 3D: Godot 4.7 de [godotengine.org](https://godotengine.org/download/linux/) como `godot` o `godot4` en el PATH (el `Makefile` lo busca ahí; si no, `make modelo3d GODOT=<ruta>`), y para mirarla `godot --path modelo3d`. `tools/godot_oculto.sh` lo corre en una pantalla virtual (`apt install xvfb`), sin abrir ventanas ni quitarle el teclado a nadie. Dibuja con la GPU solo con el driver propietario de NVIDIA (Vulkan de Mesa no puede presentar en Xvfb; `GODOT_OCULTO_VK=lavapipe` dibuja por CPU, ~15 veces más lento), y ahí `--fps` mide también la copia a la pantalla virtual.

## Publicar

El sitio [talca.eduramirez.com](https://talca.eduramirez.com/) es `dist/` en Cloudflare Pages (proyecto `talca-isometrica`): `index.html` y `assets/`, y en `3d/` la maqueta en 3D para el navegador (`make web3d`: Godot exportado a la web, con las plantillas de exportación web de Godot 4.7 instaladas, y las teselas de `modelo3d/mapa/` en gzip, ~180 MB):

```bash
make deploy DRY_RUN=1   # arma dist/ y lista lo que se subiría, sin subir nada
make deploy             # make build + make web3d + wrangler pages deploy (el de scripts/deploy/, versión fija; una vez: scripts/deploy/node_modules/.bin/wrangler login)
python3 tools/web3d.py servir   # dist/ en http://localhost:8765 con las cabeceras del sitio (/3d/ las necesita)
```

Sin `modelo3d/mapa/` (`make modelo3d` o `tools/bajar_mapa.py`) la publicación se detiene, porque `/3d/` desaparecería del sitio; `TALCA_SIN_3D=1` publica igual.

Con `make hooks`, un `git push` que actualiza `main` en `origin` (GitHub) publica solo (`.githooks/pre-push`). Nunca bloquea el push: si la publicación falla, avisa y el push sigue; tampoco publica si hay cambios sin commit. Para saltarlo: `git push --no-verify` o `TALCA_SKIP_DEPLOY=1 git push`.

## Estructura

```
config/
  grid_lines.json        posición de cada calle numerada (revisada a mano; el mapa ya no la usa)
  manzanas.json          manzanas «sin información» del Censo que están construidas, y manzanas con datos que son parques (revisadas en imagen satelital)
  trazados.json          ríos (de OpenStreetMap), vía férrea y Ruta 5, con su procedencia
  usos.json              usos de suelo de los terrenos en blanco del Censo (industria, cementerios, colegios, canchas, eriazos…), con su fuente
  usos-ciren.json        huertos del Catastro Frutícola 2024 de CIREN–ODEPA (especie, año de plantación, conducción)
  usos-censo2024.json    manzanas del Censo 2024 construidas desde 2017 (CC BY-SA 4.0, INE)
  usos-minvu.json        plazas y parques del Catastro Nacional de Áreas Verdes 2023 (MINVU–INE)
  rutas.json             nombres de rutas de OSM que corrige el rol de la Dirección de Vialidad (MOP)
  edificios.json         dónde se dibujan los edificios reales de OpenStreetMap en vez de los generados o junto a ellos (áreas, umbrales de cobertura, correcciones)
  techos.json            la familia del techo (teja, óxido, zinc, claro…) de cada edificio de OSM, clasificada con la imagen satelital (y, en "ml", de las huellas de aprendizaje automático de unas cajas: techos --ml)
  copas.json             las cajas de los barrios arbolados donde pipeline/copas.py lee las copas de los árboles de la imagen satelital
  hitos/<id>.json        la ficha de un hito: lo medido una sola vez (ids de OSM, marco, planta, colores, las medidas de cada pieza y las fotos que las respaldan, con fecha y licencia), para su dibujo de la página y su modelo de cerca en 3D (la Catedral, el Mercado Central, la Plaza de Armas, la Municipalidad), y sus vistas, que son también las estaciones del video
  autos.json             los vehículos de 157 fotos de Mapillary de la ciudad, clasificados por tipo y color: cuántos autos de cada tipo y color dibujan la página y el 3D
  perfiles.json          la sección de las avenidas medidas en fotos (la Avenida Las Rastras): pistas, bandejón, ciclovías, soleras, veredas, postes, paraderos e hileras de árboles a lo largo de su eje
pipeline/
  common.py              rutas, proyección (origen en la Plaza de Armas, grilla girada 5°) y el límite de la comuna (OSM)
  geom.py                geometría compartida: codificación en delta, punto en polígono, segmentos, Douglas–Peucker, Web Mercator
  osm.py, net.py, cli.py los JSON de OSM por id; las descargas (un User-Agent, reintentos); la línea de comandos de cada script
  fetch_sources.sh       descarga las fuentes a raw/ (commits fijados; fuentes.sha256: las sumas de lo que dio los datos de hoy)
  process_geometry.py    manzanas + calles + trazados -> data/geometry.json
  elevation.py           elevación Copernicus GLO-30 -> data/elevation.json (--srtm: la de antes, para comparar)
  geotiff.py             lector de GeoTIFF de elevación (float32, DEFLATE, predictores 1–3) con la biblioteca estándar
  gis.py                 las capas a un GeoPackage y un proyecto de QGIS en metros de grilla (sistema de referencia exacto), y de vuelta los usos editados ahí
  pois.py                catálogo de lugares y recorridos -> data/pois.json + pois.csv
  geocode.py             geocodificador de la numeración de Talca y validador
  grilla.py              el giro de la grilla de una ciudad (el rumbo dominante de sus calles alrededor de la plaza), para otra comuna
  wikidata.py            cruce de los lugares con Wikidata: distancias, fechas, patrimonio y fotos que faltan, candidatos
  build.py               plantilla + datos -> dist/; --where traduce una línea de dist/ a su archivo de src/
  sin_comentarios.js     quita los comentarios del script al armar, sin mover ninguna línea (lo corre build.py, con node y acorn)
  diagnostics.py         paneles PNG para revisar trazados contra las manzanas
  satellite.py           imagen satelital con las manzanas y los usos de suelo encima (qué hay de verdad en cada una); `marco`: la imagen girada al marco local de un hito;
                         --fecha: de cuándo es la imagen; Esri Wayback: --release, `historia` (versiones de una tesela), `tiempo` (una caja en cada captura)
  usos.py                usos de suelo: importación desde OSM, revisión de lo que falta y de config/usos.json
  edificios.py           los edificios de OSM (manzanas enteras y mixtas) y las huellas de aprendizaje automático -> data/edificios.json; panel de cobertura; techos
  golf.py                la imagen de Esri sobre el Talca Country Club -> data/golf.json (pasto cortado y copas)
  copas.py               la imagen de Esri en las cajas de config/copas.json -> data/copas.json (las copas de los barrios arbolados)
  perfiles.py            config/perfiles.json y config/cruces.json + el eje de OSM + las calles del mapa -> data/perfiles.json y
                         data/cruces.json (los perfiles de calles medidos en fotos y sus cruces, para la página y el 3D);
                         panel (la imagen enderezada a lo largo de un eje) y plano (un cruce sobre la imagen)
  fuentes_cl.py          fuentes públicas chilenas (CIREN, CONAF, INE Censo 2024, MINVU, MINEDUC, DEIS): descarga a raw/cl/, lectura y paneles sobre la imagen satelital
  cobertura.py           la cobertura vegetal de CONAF 2024 -> data/cobertura.json (una clase cada 40 m)
  rutas.py               los nombres de las rutas del mapa contra los roles de la Red Vial del MOP
  hitos_spec.py          las fichas de los hitos (config/hitos/): su formato, lo que revisa make check, DATA.hitos para build.py; las piezas de una con sus fuentes, su línea para FUENTES.md y dónde la página y el 3D difieren
  landmark.py            insumos para modelar un hito: planta OSM, marco local, fotos (Commons por nombre, ubicación o
                         categoría; Panoramax; Mapillary y Flickr con clave)
  mapillary.py           Mapillary: la clave, las fotos de la comuna (teselas vectoriales), qué lugares tienen fotos que los miran, una muestra de los vehículos de la ciudad (autos)
                         y lo que dejan ver de un punto las panorámicas lejanas (mirar);
                         la búsqueda y la elección (una por pasada, de frente) que usa landmark.py photos --mapillary;
                         una foto por tramo y sentido a lo largo del eje de un perfil (eje);
                         fachada y punto: las fotos de un edificio o un punto con su planta y una regla dibujadas encima;
                         postes y cruce: ubicar por rumbos lo que no tiene fotos de cerca (los juegos tras una reja)
  traces.py              revisión de trazados contra OSM (cruces, puentes, manzanas en el agua), paneles satelitales, líneas de OSM;
                         la API map de OSM por cajas (tiles, tiles-comuna);
                         cruces, calzadas y ramales de la Ruta 5 -> data/ruta5.json
  sentidos.py            el sentido del tránsito de las calles de un sentido de OSM -> data/sentidos.json (las flechas de los letreros de las calles en 3D)
  plano.py               las calles, el agua, la vía, la Ruta 5 y la red de calles (planarizada), para mapas y caminos en 3D -> modelo3d/datos/plano.json
  railway.py             la vía férrea y el ramal desde OSM: cruces bajo la vía o a nivel, catenaria y señales -> config/trazados.json
src/                     toda la aplicación (CSS, UI y motor three.js r128), en fuentes que build.py une en la página y su script:
  page.html              la página entera: <head>, cargador de los datos (/*DATA*/), DOM, póster y <!--SCRIPTS-->; el marcador /*STYLE*/
  style.css              estilos de la interfaz (tokens de tema en :root)
  js/NN-<sección>.js     el script por secciones (terreno, ciudad, Ruta 5, vía, trenes, usos…), unidas en orden de número
  js/hitos/<id>.js       un hito por archivo, dentro de buildModels (marcador /*HITOS*/ de js/45-landmarks.js)
  js/hitos/ORDER         el orden de los hitos (importa: explanadas vecinas, ayudantes de la plaza)
  site/                  lo que el sitio publicado lleva junto a index.html: favicon.svg, apple-touch-icon.png, og.jpg, los pósters del arranque (poster-movil y poster-escritorio, .avif y .webp), fonts/ (las tipografías), 404.html, robots.txt, sitemap.xml y _headers (la caché de assets/ y fonts/ en Cloudflare Pages)
data/                    datos procesados (versionados)
.claude/rules/           la guía de Claude Code por tema (CLAUDE.md es el índice); tools/check.py (guide) revisa que sigan calzando
.claude/skills/          procedimientos para Claude Code (modelar-hito)
dist/                    resultado (no versionado: `make build`): index.html, assets/ (app.<hash>.js, three-r128.<hash>.js y un .json con hash por fuente de datos) y los archivos de src/site/
tools/page.py            lo que comparten las herramientas de Playwright: Map (sirve dist/, abre Chromium, espera a window.__idle()), --size --dpr --gl --init, diff()
tools/screenshot.py      capturas con Chromium sin interfaz
tools/variants.py        hoja de comparación: varias vistas por varias variantes de render (--diff: píxeles distintos)
tools/site_assets.py     la imagen de Open Graph, el ícono y los pósters del arranque de src/site/, desde el mapa (make site-assets)
tools/fuentes.py         las tipografías del sitio (src/site/fonts/, los woff2 de Google Fonts) y su @font-face en src/style.css
tools/gif.py             un GIF animado para mostrar el mapa: se acerca, gira de día, pasa a la noche y vuelve al comienzo
tools/video.py           el mismo paseo como video vertical de alta calidad para una historia de Instagram (MP4, 1080x1920)
tools/hitos.py           los hitos uno por uno: ms de cada uno y una huella exacta de lo que dibuja y cambia (--save/--against)
tools/probe.py           evalúa expresiones JS en el mapa cargado (window.__rail, __trains…) e imprime el resultado
tools/perf.py            lo que cuesta un cuadro (ms, llamadas de dibujo, triángulos, mapas de sombra, ms de CPU, ms entre cuadros al arrastrar) en varias vistas, y el arranque (--arranque N: ms hasta el primer cuadro; --red, una red móvil emulada; --frio, sin caché); --android en un teléfono por USB
tools/relieve.py         qué mueve un cambio de data/elevation.json: alturas sobre la plaza por zona, matorral por pendiente, puntos de referencia (--png: mapa)
tools/sentinel.py        Sentinel-2 L2A (uv run tools/sentinel.py): escenas sin nubes, recorte en color y NDVI de una caja, usos de suelo que hoy se ven construidos o pelados
tools/tono.py            el tono de una superficie contra una referencia blanca de la misma foto o captura, en luz lineal (fotos contra el 3D)
tools/regress.py         ¿sale el mismo mapa?: capturas fijas y __stats de referencia (--save) y comparación píxel a píxel (--against)
tools/profile.py         perfil de CPU del arranque: ms por función de src/ (propio, total, --callers), en Chromium o en el teléfono (--android); por etapa (--etapa) y las tareas largas de la segunda (--tareas)
tools/heap.py            la memoria del arranque: el montón de JS por fase (window.__mem), su pico, lo que queda tras un GC y quién asigna o retiene más (MB por función de src/)
tools/lint.py            ESLint sobre el script unido (make lint; reglas en tools/eslint.config.mjs), con el archivo y la línea de src/
.github/                 workflows/revision.yml: make check, make lint y make smoke en cada PR y cada push a main; dependabot.yml: las versiones nuevas de las dependencias
scripts/deploy-cloudflare.sh  publica dist/ en Cloudflare Pages (make deploy); .githooks/pre-push lo corre al empujar main
scripts/deploy/          package.json y package-lock.json de Wrangler (versión fija), que deploy-cloudflare.sh instala con npm ci
tools/ml_buildings.py    huellas de edificios de Overture (Microsoft, Google) y alturas de Google 2.5D Temporal -> raw/edificios-ml/, para edificios.py (make edificios-ml)
tools/export.py          la maqueta generada a glTF (Blender, Godot; --teselas: un archivo por tesela, con --instancias, --lejos, --medio y --liviano para modelo3d/) y a STL cerrado para impresión 3D (tools/export.js corre en la página)
tools/blender_ver.py     abre en Blender un glb o STL exportado, con sus colores y encuadrado (-b --png: una vista sin ventana)
tools/preparar.sh        un worktree listo para trabajar: raw/, node_modules/ y las teselas de modelo3d/ enlazados a los de la copia principal (lo corre el hook WorktreeCreate de .claude/settings.json: .claude/hooks/)
tools/godot_oculto.sh    corre Godot lanzado oculto (en el Mac con open -j -g; en Linux en Xvfb), sin quitarle el teclado a quien trabaja: así lo revisan las sesiones de Claude
tools/godot/             proyecto de Godot que carga un glb exportado (ver.gd: cámara ortográfica, colores por vértice; --png); comparar.gd: dos exportaciones de teselas en lo que Godot guarda, vértice por vértice
tools/web3d.py           la maqueta en 3D en el navegador: armar (dist/3d/: Godot exportado, el wasm y las teselas en gzip; make web3d), servir (dist/ con las cabeceras de _headers) y probar (Chromium: carga, captura y cuadros por segundo)
tools/bajar_mapa.py      baja modelo3d/mapa/ y datos/ del sitio, para abrir la maqueta en 3D con Godot sin el pipeline
tools/video3d.py         un video de la maqueta en 3D por un recorrido de cámara escrito como datos (config/video3d.json; make video3d): cada toma con Movie Maker de Godot (modelo3d/recorrido.gd), los textos y los fundidos -> shots/video3d/talca-3d.mp4 (1920x1080); --cuadros: cuadros sueltos para encuadrar
tools/juego_osm.py       las plantas y los nodos de la calle de OSM alrededor de la plaza para modelo3d/modelos/ y la página (data/plaza-osm.json)
tools/modelo3d_vistas.py   vistas de la maqueta en 3D frente a las fachadas de la ciudad: dónde pararse frente a un edificio (punto, buscar), las capturas con el visor (tomar; --hito: las vistas de la ficha de un hito), la huella exacta de los modelos de cerca (huellas) y una hoja antes/después (hoja)
modelo3d/                la maqueta en 3D en Godot 4.7: la comuna entera en teselas de 500 m (make modelo3d exporta modelo3d/mapa/), con la Plaza de Armas y sus calles, la Catedral, el Edificio Raíces y la Torre Talca de cerca; Godot --path modelo3d
modelo3d/ver.gd          el visor: una cámara que orbita (arrastrar gira, rueda acerca, WASD mueve, Q/E bajan y suben; --desde, --girar, --mirar, --camara, --png)
modelo3d/mundo.gd        el mundo, sobre el nodo que lo extiende: las teselas, el cielo, los modelos de cerca y sus recortes, la captura (--png); la base de ver.gd y de cualquier proyecto que use la maqueta
modelo3d/mapa.gd, arboleda.gd   las teselas alrededor de la cámara (en hilos, con los edificios solos hasta 3 km, lo de lejos y la colisión cercana; cuantizado.gd: el formato liviano) y los árboles de la página como los de la plaza; recorte.gd: los recortes de los modelos sobre cada tesela; pasos.gd: los pasos bajo la Ruta 5 en la colisión
modelo3d/ambiente.gd     el cielo, el sol y la luna de Talca a cualquier hora y día, las nubes, la niebla, la noche y el posproceso (--hora, --dia, --reloj, --calidad, --sin)
modelo3d/autos.gd, faroles.gd   los autos de la página, de cerca con el modelo de su tipo (modelos/entorno/auto.gd: sedán, hatchback, SUV, camionetas de cabina doble y simple, colectivo, furgones, camión liviano y camión, en las proporciones y colores de config/autos.json), y los faroles de las calles de noche: postes, brillo y las luces más cercanas
modelo3d/recorrido.gd    una toma de video: la cámara sigue las claves de una toma de config/video3d.json, con su hora, después de cargar todo su camino (--recorrido toma.json; --instantes: cuadros sueltos)
modelo3d/vitrina.gd      los vehículos de auto.gd en fila, para revisarlos sin exportar el mapa (tools/godot_oculto.sh --path modelo3d -s res://vitrina.gd -- --png x.png)
modelo3d/fachadas_ciudad.gd   las fachadas de cerca de los edificios de toda la comuna, por tipo (casa antigua, población, pareada, block…), de modelo3d/mapa/f_<i>_<j>.json (tools/export.py --fachadas): a la calle, un muro grueso con los vanos hundidos y el repertorio de las fachadas medidas alrededor de la plaza; aleros en los techos inclinados
modelo3d/letreros.gd     los letreros con el nombre de las calles en los cruces de la comuna (tools/export.py --letreros): poste, placas con la numeración de la cuadra y la flecha del sentido; el texto, en los más cercanos
modelo3d/modelos/plaza.gd   la Plaza de Armas en detalle (árboles, quiosco, piletas, faroles, escaños; plaza/: árboles, piezas, la figura de la estatua y texturas en código); calles.gd, catedral.gd y fachadas.gd: sus calles (con las islas peatonales de las esquinas), la Catedral y los edificios de alrededor
modelo3d/modelos/entorno/hito.gd, partes.gd   la base de un modelo de cerca con ficha (config/hitos/<id>.json, copiada a datos/ por make datos3d): hito.gd lee la ficha, recorta, espera sus teselas y arma las piezas; partes.gd dibuja las que salen de datos (cuerpos sobre su planta, plantillas de fachada con bahías, vanos, zócalo, pilastras, cornisa y pretil, techos) y los vanos que comparten los modelos
modelo3d/modelos/mercado_central.gd   el Mercado Central de cerca, casi todo desde su ficha: aquí solo los áticos curvos de las esquinas y el mural de 1 Norte
modelo3d/modelos/municipalidad.gd   la Municipalidad de cerca, desde su ficha: aquí solo la escalera, el alero con su techo, la palmera y la bandera
modelo3d/huella.gd        la huella exacta de cada modelo de cerca (--huellas; tools/modelo3d_vistas.py huellas), para un cambio que no debe mover nada
modelo3d/agua.gd          el nivel, el fondo y la hondura del agua en un punto (nivel, fondo, profundidad, hundido, en_agua: el encabezado de mundo.gd), del río de cerca o de las teselas, y el velo de bajo el agua (shaders/bajo_agua.gdshader); ver.gd --agua lo imprime
modelo3d/modelos/raices.gd  el Edificio Raíces (3 Oriente 1645) de cerca: balcones con baranda de vidrio, ventanas hundidas, hall, azoteas, jardín y reja; se arma cuando llega su tesela
modelo3d/modelos/juegos_alameda.gd   los juegos de la Alameda entre 3 y 4 Oriente y su tramo: plataformas con escaleras, toboganes (sus canaletas llevan la meta «tobogan»), columpios que se mecen, faroles; se arma cuando llegan sus dos teselas
modelo3d/modelos/torre_talca.gd   la Torre Talca de cerca, desde su ficha (la torre es un cuerpo con una plantilla por pisos en cada cara): aquí los equipos de aire, la planta baja vidriada, la sala de máquinas y el letrero
modelo3d/modelos/escuelas_concentradas.gd   las Escuelas Concentradas de cerca, casi todo desde su ficha: aquí las gradas del anfiteatro de la plaza, el reloj de la torre y el letrero del bloque bajo
modelo3d/modelos/perfiles.gd   las calles medidas en fotos y sus cruces de cerca (data/perfiles.json, data/cruces.json): entorno/perfil.gd, cada calle (demarcación, bandejón, ciclovías, soleras, postes con sus cables, paraderos, resaltos y semáforos), por tramos a medida que llegan sus teselas; entorno/cruce.gd, cada cruce (asfalto, esquinas, isla, pintura, semáforos, letreros, palmeras, cierros); entorno/mobiliario.gd, las piezas de los dos
modelo3d/modelos/trinchera_ruta5.gd   la Ruta 5 en trinchera bajo los pasos de 2 Norte, San Miguel (el Cruce Varoli) y 8 Sur, que la página no puede dibujar: entorno/trinchera.gd arma cada tramo de las calzadas de data/ruta5.json (muros de moldaje, taludes de pasto seco, cierros de malla, defensas, postes de dos brazos, los ramales que suben a las caleteras, los pasos con su losa, pilas y baranda, unos autos) y lo recorta de las teselas
modelo3d/modelos/tramo_rio_claro.gd   el Río Claro entre el puente antiguo y el norte del Parque Río Claro, con hondura: lecho, orillas por tipo (playa, ripio, enrocado, natural, isla) con piedras y árboles, y el agua (shaders/rio.gdshader) sin colisión; puentes_rio_claro.gd, parque_rio_claro.gd (muelles flotantes y botes sobre el agua) y viejas_cochinas.gd, sus vecinos de cerca (config/hitos/; .claude/rules/modelo3d-rio.md)
modelo3d/malla.gd, materiales.gd   el constructor de mallas y los materiales de todos los modelos (shaders/: capa, patron, follaje, cielo, brillo, rio, bajo_agua, plaza/)
modelo3d/fuente.gd, bajada.gd, web.gd   en el navegador: todo lo de mapa/ se lee por fuente.gd (del disco, o en gzip bajado por HTTP con bajada.gd); web.gd arranca el visor (el # de la dirección: un lugar, x,y, girar=, hora=…)
modelo3d/web/shell.html, export_presets.cfg   la página de talca.eduramirez.com/3d/ (controles, vuelta al mapa, cómo correrla en el computador) y la exportación al navegador
modelo3d/args.gd, fps.gd, glb.gd   las banderas de la línea de comandos (más las de res://banderas.gd del proyecto que use la maqueta), el arnés de --fps y lo que tools/export.py escribe en modelo3d/mapa/indice.json (capas, luces, lugares, teselas)
tools/check.py           revisión rápida del repo (make check), con las trampas de config/ y data/ que se pueden comprobar; .githooks/pre-commit la corre antes de cada commit (make hooks)
tools/datadiff.py        qué cambió en los data/*.json (de una línea): claves, tamaños y elementos distintos contra HEAD u otra versión
tests/                   pruebas del pipeline que corre make check (test_pipeline.py: huellas en Python y en la plantilla, geometría, línea de comandos; test_preparar.py: tools/preparar.sh rehace los enlaces rotos de un worktree) y golden.py (make golden: la salida de cada comando del pipeline, antes y después de un cambio)
transito/                estudios de tránsito de una esquina, fuera de la maqueta: esquinas/<id>.json (la esquina), sim/ (SUMO calibrado contra el HCM 6, y el HCM), resultados/ e informes/ (2 Norte con 34 Oriente: PARE o rotonda); CONTEO.md, cómo contar en la esquina y rehacer el estudio (el contador para el teléfono, conteo.py, umbrales.py); requirements-transito.txt
docs/                    metodología, fuentes, investigación de proyectos similares
```

## Correcciones y contribuciones

¿Un lugar mal ubicado, una dirección vieja, un dato que no calza? Use «Reportar un error en este lugar» en su ficha, que abre un [issue en GitHub](https://github.com/eduramirezh/talca-isometrica/issues) con el lugar ya escrito, o abra uno a mano con el lugar (su nombre o el `#id` de su enlace), qué está mal y una fuente: una página oficial, una foto fechada o el objeto de OpenStreetMap. Las correcciones de OSM conviene hacerlas también en [OpenStreetMap](https://www.openstreetmap.org), de donde salen calles, ríos y plantas.

Los cambios de código o de datos de otras personas se reciben como pull request en GitHub (los de Edu se unen a `main` en su equipo: [CLAUDE.md](CLAUDE.md), «Flujo de trabajo»). GitHub corre en cada uno `make check`, `make lint` y `make smoke` (`.github/workflows/revision.yml`). Antes de enviarlo: `make hooks` una vez (deja `make check` antes de cada commit y avisa si el asunto del mensaje es muy largo: unos 70 caracteres, y el detalle en el cuerpo) y, si el cambio se ve, una captura con `tools/screenshot.py`. Los lugares van en `pipeline/pois.py` con fuente y confianza honesta, y los textos en español de Chile; las convenciones y las trampas conocidas están en [CLAUDE.md](CLAUDE.md) y [docs/METODOLOGIA.md](docs/METODOLOGIA.md). Quien envía un cambio autoriza a publicarlo como parte del proyecto, bajo su licencia ([LICENSE](LICENSE), cláusula 6).

## Documentación

- [docs/METODOLOGIA.md](docs/METODOLOGIA.md): cómo se construyó, paso a paso, con las decisiones y lo que es aproximado.
- [docs/ESTETICA.md](docs/ESTETICA.md): criterios visuales de los hitos hechos a mano (pixel art, paleta, revisión).
- [docs/FUENTES.md](docs/FUENTES.md): fuentes de datos, licencias y atribuciones.
- [docs/PROYECTOS-SIMILARES.md](docs/PROYECTOS-SIMILARES.md): Isopolis, Isometric NYC y las ideas que se tomaron de ellos.
- [docs/PLAN-TREN.md](docs/PLAN-TREN.md): la vía férrea completa y sus puentes (hechos) y el plan del tren en movimiento.
- [docs/PLAN-SITIO.md](docs/PLAN-SITIO.md): el sitio sin las restricciones del artifact de Claude: datos aparte y three.js propio (hechos); empaquetador, Worker, primera vista generada al armar, three.js nuevo y relieve más fino.
- [docs/PLAN-COMUNAS.md](docs/PLAN-COMUNAS.md): qué de Talca está fijo en el código y un plan para hacer la maqueta de otra comuna (Curicó como prueba).
- [CLAUDE.md](CLAUDE.md): guía para seguir trabajando con Claude Code. Corta, porque se carga en cada sesión: lo que vale para todo el repo, la arquitectura en una tabla y el índice de las trampas conocidas.
- [.claude/rules/](.claude/rules/): el detalle de la guía, un archivo por tema (la generación, los hitos, la ciudad, los edificios, los usos de suelo, ríos y vías, el pipeline, la página, la maqueta en 3D, las herramientas, los estudios de tránsito), con sus comandos y sus trampas. Claude Code carga cada uno al tocar los archivos de su `paths:`; para una persona, son la referencia de cada parte.
- [.claude/skills/modelar-hito/](.claude/skills/modelar-hito/SKILL.md): el procedimiento para modelar un hito, paso a paso (`/modelar-hito` en Claude Code).
- [transito/README.md](transito/README.md): los estudios de tránsito de una esquina (¿rotonda o PARE?), con SUMO y el HCM 6; el primero, 2 Norte con 34 Oriente.
- [docs/PENDIENTES.md](docs/PENDIENTES.md): ideas pendientes, con lo medido y lo probado.
- [CHANGELOG.md](CHANGELOG.md): cambios.

## Licencia

- **Código y modelos hechos a mano** (`pipeline/`, `tools/`, `src/`, `modelo3d/`, incluidos los hitos de `src/js/hitos/` y los modelos de cerca de `modelo3d/modelos/`): la Licencia de Talca Isométrica, en [LICENSE](LICENSE). Se puede bajar, correr, estudiar y cambiar para uso privado (una persona con su familia y sus conocidos, o una organización puertas adentro), gratis y sin avisar. Publicar algo hecho con ellos (otro sitio, un juego, la maqueta de otra ciudad, un impreso) requiere permiso: pídalo con un [issue](https://github.com/eduramirezh/talca-isometrica/issues) o a hola@eduramirez.com, diciendo qué quiere hacer y dónde. Mostrarla en una clase, enlazarla y publicar capturas o videos cortos con atribución no lo requieren. Las versiones anteriores a noviembre de 2026 se publicaron con la licencia MIT y siguen bajo ella para quien las tenga.
- **Datos derivados de OpenStreetMap** (`data/geometry.json`, `data/ruta5.json`, `data/sentidos.json`, `data/edificios.json` y las partes de OSM de `config/trazados.json`, `config/usos.json` y las coordenadas de los lugares): ODbL 1.0, © colaboradores de OpenStreetMap, en [LICENSE-DATA](LICENSE-DATA). Toda publicación debe mantener la atribución (está en la pestaña «Acerca»). La maqueta en 3D exportada (`modelo3d/mapa/`, `modelo3d/datos/`) es parte de estos datos.
- **Textos de las fichas y de `docs/`:** obra propia de Edu Ramírez; se pueden citar con atribución (ver [LICENSE-DATA](LICENSE-DATA)).
- **Huellas de edificios de aprendizaje automático** (en `data/edificios.json`): Microsoft y Google vía Overture Maps Foundation, ODbL 1.0; alturas de Google Open Buildings 2.5D Temporal (elegida bajo ODbL; contiene datos modificados de Copernicus Sentinel-2). Ver [LICENSE-DATA](LICENSE-DATA).
- **Manzanas:** Censo de Población y Vivienda 2017, Instituto Nacional de Estadísticas de Chile; las construidas desde 2017 (`config/usos-censo2024.json`), del Censo 2024 del INE, bajo CC BY-SA 4.0.
- **Relieve** (`data/elevation.json`): producido con Copernicus WorldDEM-30 © DLR e.V. 2010-2014 y © Airbus Defence and Space GmbH 2014-2018, provisto bajo COPERNICUS por la Unión Europea y la ESA; aviso y frase de responsabilidad en [LICENSE-DATA](LICENSE-DATA).
- **Huertos, cobertura vegetal y plazas:** CIREN–ODEPA (`config/usos-ciren.json`), CONAF (`data/cobertura.json`) y MINVU–INE (`config/usos-minvu.json`), información pública del Estado; ver [LICENSE-DATA](LICENSE-DATA).
- **Imagen satelital:** las teselas de Esri World Imagery que baja `pipeline/satellite.py` se usan solo para revisar a mano; nada de ellas se redistribuye.

Cada fuente, su licencia y para qué se usó: [docs/FUENTES.md](docs/FUENTES.md).
