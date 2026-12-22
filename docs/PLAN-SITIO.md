# Plan: el sitio sin las restricciones del artifact

Plan de octubre de 2026. Hasta entonces un solo archivo, `dist/talca.html`, servía para dos cosas: el artifact de Claude y, con su `<head>`, el sitio publicado (`dist/index.html`, talca.eduramirez.com). Por eso el sitio cargaba con todas las restricciones del artifact. **El artifact se quitó** (el 18 de octubre de 2026): el producto es el sitio, y el artifact fue solo el punto de partida. Este plan dice qué se hizo al levantar las restricciones y qué sigue.

## 1. Cómo estaba

- **Un fragmento, dos destinos.** `pipeline/build.py` unía `src/` en un fragmento HTML con los datos incrustados (`/*DATA*/`, `/*POIS*/`) y escribía `dist/talca.html` (el artifact) y `dist/index.html` (el mismo fragmento con `STANDALONE`, el póster y los archivos de `src/site/`). `tools/check.py` revisaba las restricciones del artifact sobre los dos.
- **Tamaño.** `dist/index.html` pesaba 2,5 MB (756 KB con gzip), lejos de los 16 MB. **El límite de tamaño no era lo que apretaba.** Lo que apretaba era lo demás:
  - **sin `fetch`**: todos los datos iban incrustados como un literal de JavaScript dentro del HTML, que el navegador tenía que leer entero antes de correr nada, y cualquier cambio de código invalidaba la caché de los datos (y al revés);
  - **scripts solo de cdnjs, jsdelivr o unpkg**: three.js r128 desde cdnjs, en otra conexión; desde r160 three.js no tiene versión UMD, así que actualizarlo pide módulos;
  - **un solo `<script>` en línea**: `build.py` concatena `src/js/*.js` en un solo ámbito (trampa «Un solo script en muchos archivos»), sin módulos ni minificación; en línea, además, el navegador no lo compila en segundo plano ni guarda su código compilado entre visitas;
  - **todo se genera en el navegador**, en el hilo principal: 7,5 s en un Pixel 8a, 3,8 s en un Mac; el arranque en dos etapas adelanta el primer cuadro, pero la segunda etapa mueve el mapa a tirones.
- **El relieve.** `data/elevation.json` es una grilla de 40 m (519 × 597 nodos), filtrada desde el SRTM de 30 m sobre una grilla de trabajo de 20 m (`elevation.py`, `FINE`). Varias trampas vienen de esos 40 m: la Ruta 5 no puede ir en trinchera, los pasos bajo la vía suben la vía en vez de bajar la calle, y dos explanadas a menos de 80 m comparten nodos.

## 2. Hecho: una salida, con los datos y los scripts aparte

- **Sin artifact.** `build.py` arma solo el sitio. `src/page.html` es el documento entero, con el `<head>` que antes ponía `STANDALONE`, y el póster va escrito en él. `tools/check.py` ya no revisa las restricciones del artifact; en su lugar revisa que cada archivo que pide la página esté en `dist/` y que `dist/assets/` no tenga sobrantes.
- **Los datos, en archivos.** Un archivo por fuente (`geometry` con los usos de suelo, `elevation`, `ruta5`, `edificios`, `golf`, `pois`), en `dist/assets/` con un hash de su contenido en el nombre. El `<head>` los pide con `fetch` antes que nada (`window.__data`), así que bajan mientras llegan three.js y el script, y `00-start.js` los espera (la función que envuelve el script es `async`) y arma `DATA` y `PD` como antes: nada más en `src/js/` cambió.
- **El script, en su archivo** (`assets/app.<hash>.js`). Chrome compila en segundo plano un script externo mientras baja y guarda su código compilado para la visita siguiente; con uno en línea no hace ninguna de las dos cosas. `build.py --where app.<hash>.js:N` traduce sus líneas, y `tools/profile.py` también.
- **three.js del mismo origen** (`assets/three-r128.<hash>.js`, copiado de `node_modules`): sin la conexión aparte a cdnjs. `make build` necesita `npm install`.
- **Caché.** `src/site/_headers` le dice a Cloudflare Pages que `assets/*` no cambia nunca (`immutable`, un año): una publicación que toca el código no vuelve a bajar los ~1,9 MB de datos ni three.js. `index.html` (26 KB) se revalida en cada visita.
- **Las herramientas** sirven `dist/` en un puerto local (`serve()` de `tools/screenshot.py`; `fetch` no funciona desde `file://`), y `TALCA_DIST=<directorio>` sirve otro, para comparar con una copia de antes de un cambio.
- **El mismo mapa.** `tools/regress.py --against`: las 14 vistas, idénticas píxel a píxel, y las mismas estadísticas.
- **El póster primero.** Con los datos y los scripts pedidos desde el `<head>`, en una red lenta le quitaban el ancho de banda al póster, que llegaba después del mapa (9,5 s en vez de 4,7 s). Ahora se piden cuando el póster llegó (`window.__go`; sin póster, de inmediato), y `build.py` agrega los dos scripts desde JS en ese momento.
- **Lo que se midió** (§4): en una red móvil lenta y sin caché, el póster aparece a los 2,5 s en vez de 4,7 s y el primer cuadro llega igual (~8,8 s); al recargar, igual que antes. En local, sin red, no hay diferencia medible. Lo que más cambia no se ve en una carga: después de una publicación que toca solo el código se bajan ~215 KB (el script) en vez de ~750 KB (la página entera con los datos), y una que toca un dato baja solo ese archivo. Queda por medir en el teléfono, publicado (§3.0).

### Lo que no se hizo, y por qué

- **Datos binarios** (la etapa 3.2 del plan anterior): `JSON.parse` de los seis archivos tarda ~7 ms en total en un Mac (node; elevation, 2 ms), y comprimidos pesan ~506 KB con gzip (elevation, 131 KB). Pasarlos a `Int16Array` ahorraría unos ms de análisis y poco de descarga, a cambio de un formato propio en el pipeline y en la página. No vale la pena ahora; se vuelve a mirar si el relieve se hace más fino (§3.6).
- **Partir los datos por zonas** (lo que la primera vista no usa, pedido durante `rest()`): con la caché de `assets/`, solo cuenta en la primera visita, y casi todos los datos los lee la etapa 0 (`edificiosPlan`, `usosPlan`, el relieve entero). Medir en el teléfono antes.

## 3. Lo que sigue

Cada etapa se puede publicar sola y deja el mapa idéntico, píxel a píxel, salvo 3.4 y 3.5. Antes de cada una: `tools/regress.py --save`; después, `--against`, y `tools/perf.py --android --arranque 3` antes y después.

### 3.0 Medir en el teléfono, ya publicado

Hecho en el Pixel 8a por wifi (§4): el mapa llega igual que antes y el póster antes. Falta en una red móvil de verdad (con el teléfono fuera del wifi, `tools/perf.py --android --arranque 3 --url https://talca.eduramirez.com/`), en una segunda visita después de una publicación que cambie solo el código, en un iPhone (depuración de Safari) y en un Android de gama baja (docs/PENDIENTES.md, «Rendimiento»).

### 3.1 Las fuentes, del mismo origen (hecho, diciembre de 2026)

Las fuentes de Google eran lo único que quedaba de otro origen, y costaban más que el primer pintado: su hoja de estilos bloqueaba también el script en línea del póster, el que suelta los datos y el script (`__go`), así que el mapa entero esperaba a Google (§4). Ahora los nueve `woff2` (subconjunto latino, ~153 KB; el navegador baja solo los que usa) van en `src/site/fonts/`, con su licencia, y su `@font-face` en `src/style.css`: `tools/fuentes.py` los baja una vez. Los archivos son los mismos de Google: la página se ve igual.

### 3.2 Empaquetador y módulos

- esbuild (con `npx`, como ya se usa Wrangler) en vez de concatenar. Primer paso sin cambiar el código: el resultado de `script()` minificado, con mapa de fuentes (`app.<hash>.js.map`); `build.py --where` y `tools/profile.py` pasan a leer el mapa.
- Los comentarios ya no se publican (diciembre de 2026, `pipeline/sin_comentarios.js`: de 286 a 179 KB con gzip, en las mismas líneas, sin mapa de fuentes): lo que falta por medir de minificar son los nombres y los espacios.
- Después, sección por sección, `src/js/NN-*.js` pasan a ser módulos con `import`/`export`. Los hitos se quedan como están: son trozos del cuerpo de `buildModels` que comparten sus variables locales (`C`, `at`, `reserve`, `palmS`…), y volverlos módulos es un trabajo aparte.
- Ganancia: desaparece la trampa «Un solo script en muchos archivos», hay errores por archivo y el script baja de ~580 KB (~180 KB con brotli, mucho de ello comentarios: medir cuánto queda minificado). Es requisito de 3.5.

### 3.3 La segunda etapa en un Worker

- Lo que hoy hace `rest()` en tajadas entre cuadros (`sliced()`) pasa a un Worker. Los constructores (`GB`) ya escriben arreglos tipados (posición Float32, normal Int8, color Uint8): el Worker los transfiere sin copiar y el hilo principal solo crea las mallas (`tiledParts`, `canon()`).
- Se descartó en octubre de 2026 (docs/PENDIENTES.md, «Rendimiento»): no adelanta el primer cuadro, la CPU total es la misma y crear y subir las mallas sigue en el hilo principal. Vuelve a tener sentido solo si el teléfono muestra tirones de la segunda etapa que las tajadas no resuelven (`tools/profile.py --android --tareas 8 --gesto`).
- Primero, revisar qué funciones de la generación tocan `T` (three.js) o el DOM. Requisito: el mapa terminado igual, píxel a píxel (trampa «El arranque en dos etapas»).

### 3.4 La primera vista generada al armar

- La generación es determinista (`rng` con semilla). Al armar el sitio, Chromium sin interfaz (como `tools/screenshot.py`) carga la página, corre la etapa 0 y la primera, y guarda los arreglos de los constructores de la caja de `STAGE` en `dist/assets/stage-*.bin`, junto con el estado que la segunda etapa lee (`occ`, `LOTS`, `PT`). No hace falta reescribir el generador en otro lenguaje.
- El sitio carga esos arreglos y dibuja; la segunda etapa sigue en el navegador. Si falta un archivo o su hash no calza con el de los datos, genera como hoy.
- Costos: un paso más en `make build` (alrededor de un minuto con SwiftShader, como `make smoke`), más descarga en la primera visita (medir: puede ser más lento que generar en un teléfono con mala red), y el estado que lee la segunda etapa tiene que poder guardarse y leerse. El de `occ` (un `Grid` en bloques) es el más delicado. Con el póster, el primer cuadro ya no es lo primero que se ve: medir si vale la pena después de 3.0.
- `tools/regress.py --against` con el arranque normal como referencia: la imagen tiene que ser idéntica.

### 3.5 three.js nuevo

- Después de 3.2. Lo que da: `BatchedMesh` (muchas mallas en una llamada; hoy son ~1.000 llamadas en la vista de la comuna), recorte de `InstancedMesh` por su esfera (r128 nunca los recorta: `instTiled` lo resuelve a mano) y el renderizador de WebGPU, más adelante.
- Lo que cuesta: el manejo del color y las luces cambió en r152 (todas las capturas de referencia quedan viejas y la paleta hay que reajustarla a ojo contra ESTETICA.md), `winMat()` reemplaza trozos del sombreador con `onBeforeCompile` (`#include <tonemapping_fragment>`, `#include <project_vertex>`) que cambiaron, y `treeGeo()` supone que `IcosahedronGeometry` viene sin índice.
- Plan propio cuando llegue: es la etapa que más cambia la imagen.

### 3.6 Relieve más fino (exploratorio)

- El SRTM es de 30 m: una grilla de 20 m es lo más fino que sale de los datos actuales (`elevation.py` ya trabaja a 20 m). Más fino pide otra fuente (ALOS PALSAR a 12,5 m o un modelo nacional) y otra revisión del filtro de techos y árboles (trampa «El relieve es de superficie»).
- Lo que se busca no es más detalle del terreno, sino poder **tallar** en él: la trinchera de la Ruta 5 bajo los pasos superiores, las calles que bajan bajo la vía, explanadas vecinas sin compartir nodos. Eso se logra mejor con una grilla de 20 m más cortes a lo largo de trazados conocidos (la Ruta 5, los `railx` tipo 0) que con una grilla fina en toda la comuna.
- Costos: con 20 m son 1,24 millones de nodos (cuatro veces más): cada recorrido de nodos (trampa «Lo que recorre todos los nodos del relieve») y cada `drape()` cortan cuatro veces más; `sampleTri()` y `terrainMesh()` tienen que seguir coincidiendo. El JSON del relieve pasaría de 0,7 a ~3 MB: ahí sí conviene un binario. Medir primero, con un `elevation.json` de 20 m, cuánto crecen la generación y los triángulos.

### Otras cosas que el artifact no dejaba

- **Una postal PNG de la vista actual** (docs/PENDIENTES.md): el artifact no dejaba que la página iniciara descargas; el sitio sí.
- **Enlaces con estado**: el artifact solo aceptaba `#id` en la dirección; el sitio puede guardar la vista (`#v=x,y,zoom,giro`) o la noche en el enlace, para compartir una vista exacta.

## 4. Mediciones

Chromium con SwiftShader en un Mac, `dist/` servido en local, 1440 × 900, la mediana de tres cargas (`TALCA_DIST=<copia de antes> tools/perf.py --arranque 3 --size 1440x900 --dpr 1`); ms desde la navegación.

Chromium con SwiftShader en un Mac, 390 × 844 y densidad 2, `--red lenta` (150 ms de ida y vuelta, 1,6 Mbit/s), `dist/` servido en local como lo sirve Cloudflare (gzip; el brotli de Cloudflare pesa lo mismo, medido en diciembre de 2026) por HTTP/1.1. Mediana de tres cargas, ms desde la navegación; el 18 de octubre de 2026, con dos procesos del sistema ocupando ~2 núcleos (los ms varían ±0,5 s entre cargas).

| | antes (artifact + sitio) | ahora |
|---|---|---|
| sin caché (`--frio`): póster | 4.724 | 2.532 |
| sin caché: datos y script listos | 6.672 (llega el HTML) | 7.122 |
| sin caché: primer cuadro (`frame`) | 8.954 | 8.750 |
| sin caché: todo (`full`) | 12.314 | 12.057 |
| recarga: póster | 824 | 940 |
| recarga: primer cuadro | 2.258 | 2.361 |
| bytes de la primera visita (comprimidos) | 750 KB de página + 118 KB de three.js (cdnjs, brotli) | 9 + 215 (script) + 146 (three.js) + 528 (datos) KB, más el póster en los dos |

En el Pixel 8a (Chrome 155, Mali-G715), por su propia red (wifi), el 18 de octubre de 2026: las dos publicaciones de Cloudflare Pages, la anterior (`e951faec`, f723dd2) y esta (`7a673f0a`), con `tools/perf.py --android --arranque 3 --url <publicación>`; la primera carga es sin caché (un origen que el teléfono no había abierto) y las otras dos, recargas.

| | antes | ahora |
|---|---|---|
| sin caché: póster | 1.300 | 408 |
| sin caché: empieza el script | 693 | 664 |
| sin caché: primer cuadro | 4.666 | 4.601 |
| recarga (mediana): póster | 340 | 228 |
| recarga (mediana): primer cuadro | 3.935 | 3.866 |
| recarga (mediana): todo (`full`) | 10.978 | 10.892 |

En una red rápida el mapa llega igual (la generación, ~3,4 s, es casi todo el arranque) y el póster sale antes: la página ya no tiene que bajar 750 KB para llegar a él.

Sin red (`tools/perf.py --arranque 3 --size 1440x900 --dpr 1`), los dos arrancan igual: el primer cuadro a los ~2,4–2,5 s al recargar, ~4,1 s en frío, la mayor parte en crear el contexto WebGL.


**Diciembre de 2026: las fuentes propias, el script sin comentarios y los pósters en AVIF.** Lo que baja una primera visita del teléfono, comprimido (medido en el sitio con `curl`; brotli y gzip pesan lo mismo, porque Cloudflare comprime al vuelo con una calidad baja):

| | antes | ahora |
|---|---|---|
| página | 10 KB | 11 KB |
| script (`app.js`) | 286 | 179 |
| three.js | 150 | 150 |
| datos: edificios 635, geometry 312, elevation 118, los otros cuatro 56 | 1.121 | 1.121 |
| póster del teléfono (escritorio) | 305 (586) | 182 (359) |
| el póster del escritorio, que el teléfono bajaba al quitar el suyo | 587 | 0 |

El arranque en Chromium con SwiftShader en el Mac, 390 × 844 y densidad 2, `tools/perf.py --arranque 3 --red lenta --frio`, versiones alternadas, el 22 de diciembre, con el equipo cargado por otras sesiones (carga 15–25). La mediana de cuatro cargas, sin contar la primera de cada navegador: ahí no pinta nada hasta los ~1,9 s, lo que tarda en crear su proceso de GPU, y eso esconde lo que se gana en la red. En «antes», la hoja y las fuentes de Google salen de otro puerto local, sin el costo de conectarse a otro servidor: es el mejor caso de la versión anterior.

| ms desde la navegación | antes | sin comentarios y fuentes propias | además, pósters en AVIF |
|---|---|---|---|
| póster | 2.322 | 2.292 | 1.740 |
| datos y script listos | 10.320 | 9.802 | 9.186 |
| primer cuadro | 12.063 | 11.568 | 10.937 |
| todo (`full`) | 16.123 | 15.628 | 15.038 |

Las cuatro cargas de cada columna difieren en menos de 0,4 s en el primer cuadro. En `4g` (9 Mbit/s) la ganancia esperable es de ~0,2 s, y con wifi, nada. Sin red emulada, el arranque es el de antes: al recargar, el primer cuadro a los ~1,6 s y todo a los ~6,7.

**Google Fonts.** Con la conexión real, la hoja de Google tardó ese día entre 3 y 32 s en siete cargas sin caché, mientras la red del lugar andaba mal (con `curl`, 4 a 6 s), y nada partía antes: ni el póster, ni los datos, ni el script. Una hora después, con la red bien, 60–90 ms. Las fuentes propias no ahorran nada en una red buena; quitan ese caso.

**En un teléfono de verdad, nada de esto está medido todavía** (PENDIENTES, «Rendimiento»).

## 5. Preguntas abiertas

- **¿Node en el armado?** Desde este cambio `make build` necesita `node_modules` (three.js); con 3.2 necesitaría también esbuild.
- **¿Cuánto se puede descargar en la primera visita?** 3.4 y 3.6 cambian generación por descarga. Decidirlo con las mediciones del teléfono en una red móvil, no con las del escritorio.
- **¿Herramientas en otro lenguaje?** No hacen falta para este plan: la generación al armar (3.4) usa el mismo código de la página en Chromium. Si un paso del pipeline resulta lento (`make data`, `make edificios`), se mide ese paso antes de pensar en reescribirlo.
