---
paths:
  - "transito/**"
  - "requirements-transito.txt"
---

# Los estudios de tránsito (transito/: SUMO y HCM)

Estudios de una esquina de Talca: el control de hoy (PARE en la secundaria) contra una o más rotondas, con dos métodos que se revisan entre sí: la microsimulación de SUMO, calibrada contra el HCM 6, y el método analítico del HCM 6. No es parte de la maqueta: no lo lee la página ni el 3D, y su Python no es solo biblioteca estándar (SUMO, numpy: `requirements-transito.txt`, en `transito/.venv`). El primero, de diciembre de 2026, es 2 Norte con 34 Oriente (`transito/README.md`, con lo que concluyó). El porqué de cada paso: docs/METODOLOGIA.md §18; las fuentes consultadas: docs/FUENTES.md, «Tránsito».

## Arquitectura

Una esquina es un JSON (`transito/esquinas/<id>.json`): el nodo de OSM, el rumbo de cada rama (N, E, S, W por el punto cardinal más cercano), cuál par es la principal, las rotondas a probar, los giros, los escenarios de demanda, el barrido, la animación y unas «notas» que dicen de dónde salió cada número. Cada escenario lleva su `origen`: `supuesto`, `medido` (con el id de su conteo en `conteos`, sus `giros` y sus `pesados`) o `derivado` (otro por un factor). Todo el código lee la esquina por `transito/sim/esquina.py` (`cargar`, `para` (la esquina con los giros y pesados de un escenario), `roles`, `anillo`, `destino`, `barrido`); ninguna rama ni calle está escrita en el código.

`osm_esquina.py` (borrador del JSON) → `build.py` (las redes de SUMO, en `transito/redes/<id>/`, fuera de git) → `calibrate.py` (opcional: `calibracion_params.json`) → `experiments.py` (`named.json`, `sweep.json`, `hcm.json` en `transito/resultados/<id>/`) → `anim.py` (`informes/<id>/anim.json`) → `pack.py` (`informes/<id>/data.json`) → el informe, `transito/informes/<id>/index.html` (una página sola, sin build: `hcm.js` es la copia en JavaScript de `hcm.py` para la calculadora de conteos). `run.py` corre una simulación y saca sus métricas; lo usan los tres de en medio.

Un conteo: el contador (`informes/<id>/contador.html`, una página sola para el teléfono) u otra planilla → un CSV → `conteo.py`, que lo revisa, lo lleva a la hora con su ± y lo escribe en el JSON (y el CSV en `transito/conteos/<id>/`) → `experiments.py` y lo que sigue. El protocolo, el formato y la secuencia: `transito/CONTEO.md`. `umbrales.py` dice desde qué volúmenes cambia la respuesta. `tests/test_transito.py` (en `make check`) revisa que lo medido salga de sus archivos, que no haya nada sintético en el repositorio y que el contador tenga los nombres de la esquina.

Roles (`esquina.roles`): M1 y M2 son las ramas de la principal, m1 y m2 las de la secundaria, en el orden del JSON; el viraje a la derecha de m1 se incorpora a la corriente que viene de M1. El anillo (`esquina.anillo`) es el orden de las ramas en el sentido de la circulación (antihorario, de rumbo mayor a menor). `calibrate.py` satura un movimiento de m1; sin su propio `calibracion_params.json`, una esquina usa lo calibrado en 2n-34o (`run.BEH`), que vale para otra esquina de una pista por sentido y 50 km/h, pero una de otra geometría se recalibra.

## Comandos

```bash
uv venv transito/.venv && uv pip install --python transito/.venv/bin/python -r requirements-transito.txt   # una vez (~150 MB)
export SIM_TMP=$PWD/transito/tmp && mkdir -p $SIM_TMP; P=transito/.venv/bin/python   # SUMO escribe sus temporales ahí, no en /tmp
python transito/sim/osm_esquina.py --nodo 535765100 [--escribir <id>]   # las ramas del nodo de OSM (rumbo a ≥40 m, categoría, pistas, velocidad); con --escribir, un borrador de transito/esquinas/<id>.json
$P transito/sim/build.py <id>                    # las redes: pare y cada rotonda del JSON
$P transito/sim/calibrate.py <id>                # ~2 min: el comportamiento en el cruce contra las capacidades del HCM 6; imprime el error de las tres mejores combinaciones
$P transito/sim/experiments.py <id> [named] [sweep]   # ~2 min en 10 núcleos (840 corridas en 2n-34o): escenarios con 10 semillas, barrido con 3, y el HCM
$P transito/sim/anim.py <id> && $P transito/sim/pack.py <id>   # el informe; pack revisa con node que hcm.js dé lo mismo que hcm.py
python3 transito/sim/umbrales.py <id>            # el borde donde gana la rotonda, el margen de cada escenario y cuánto lo mueven los giros (del barrido ya corrido; sin SUMO)
python3 transito/sim/conteo.py <id> conteo.csv [--escenario tarde --escribir]   # un conteo: revisa, resume y, con --escribir, reemplaza ese escenario
$P transito/sim/ensayo.py <id> [--rapido]        # la secuencia entera con un conteo SINTÉTICO, en una copia temporal
python3 transito/sim/hcm.py <id>                 # solo el HCM, por rama (no necesita SUMO)
uv run transito/sim/captura.py <id>              # el informe en Chromium a 1280 y 400 px: errores, ancho y capturas en transito/tmp/
```

Para ver el informe: `python3 -m http.server -d transito/informes/<id>` (pide sus JSON con `fetch`: desde `file://` no carga). Se publica como artifact de Claude con sus cuatro archivos (`index.html`, `hcm.js`, `data.json`, `anim.json`); el enlace va en `transito/README.md`.

## Convenciones

- **Lo supuesto se dice.** Sin conteos, los volúmenes, los giros y el reparto son supuestos: van en el JSON con una nota de dónde salen (quién conoce la esquina, la categoría de la calle, lo que atrae viajes), y el informe lo dice en su sección de datos. Un conteo real reemplaza un escenario con `conteo.py --escribir`, no a mano: así quedan su fecha, quién contó y sus archivos. Un conteo sintético no entra al repositorio.
- **Dos métodos, y el barrido.** Una recomendación se apoya en los casos donde SUMO y el HCM coinciden, y se da sobre el barrido (qué pasa con más o menos tránsito), no sobre un escenario supuesto.
- **Lo mismo para todos los controles.** La demanda, las semillas, el seguimiento vehicular (`tau`, `decel`) y la forma de medir son iguales en el PARE y en las rotondas; solo cambia el comportamiento en el cruce que se calibra.
- **Resultados en git, redes no.** `transito/resultados/<id>/` y `transito/informes/<id>/` van en git (son lo citado); `transito/redes/`, `transito/.venv/` y `transito/tmp/`, no.

## Trampas

- **Sin conteos, los volúmenes son supuestos.** No hay conteos públicos de las esquinas de Talca (diciembre de 2026): la Subsecretaría de Transportes vende los que tenga la UOCT (ChileAtiende: 7,36 UF por intersección los continuos, 0,1963 UF por hora los periódicos), SECTRA tiene mediciones a pedido, y la tesis de la UCM que midió el tramo pide la cuenta de su biblioteca (FUENTES, «Tránsito»). El resultado de un escenario vale lo que vale su supuesto; el barrido dice desde qué volúmenes cambia la respuesta, y eso es lo que se contrasta con un conteo (`umbrales.py`, `transito/CONTEO.md`).
- **El PARE de SUMO es demasiado cauto.** Sin `impatience` (su valor por omisión), la capacidad de la secundaria en un nodo `priority_stop` es una fracción de la del HCM 6: en 2n-34o, con `jmTimegapMinor=1.5`, el viraje a la derecha 0–17 %, a la izquierda 4–32 % y el derecho 67–77 % (`calibracion_ronda1.json`). Sin calibrar, el PARE parece mucho peor de lo que es: se calibra (`calibrate.py`) antes de comparar.
- **Las incorporaciones de SUMO no miran jmTimegapMinor.** Quien dobla a la derecha para sumarse a una corriente (y quien entra a una rotonda) es juzgado por la distancia segura del vehículo con preferencia, no por `jmTimegapMinor`, que solo actúa en los cruces. La perilla de las incorporaciones es `impatience`; y `--time-to-impatience 100000` la deja fija (si no, crece con la espera y la capacidad depende de la cola).
- **Calibrar con tau cambia también la calle principal.** `tau=0.8` ajustaba mejor las rotondas, pero cambia el seguimiento de todos los vehículos: los de 2 Norte también, que en el PARE no cambian. Se descartó para que la comparación sea justa; se calibran solo perillas del cruce.
- **Con el PARE saturado se cuenta la capacidad, no la demanda.** En la esquina, los que pasan por el PARE son los que caben; los demás se quedan en la fila. Por eso el conteo lleva la fila al empezar y al terminar cada intervalo, y `conteo.py` suma lo que creció. Sin eso, un PARE colapsado parece una calle con poco tránsito.
- **La calibración no depende de los giros ni de los volúmenes.** `calibrate.py` satura un movimiento a la vez contra flujos fijos (`VCS`): cambiar los `giros` o los escenarios no la cambia. Se recalibra si cambian la red, la versión de SUMO o mucho los pesados.
- **La capacidad se cuenta por llegada.** Con un movimiento saturado, contar los vehículos que querían salir en la hora mide la demanda, no la capacidad: `run.py` cuenta los que llegan a destino dentro de la ventana (`thr_<rama>`).
- **Una rotonda chica se atasca.** En una minirrotonda (Ø19 m) de SUMO, dos vehículos pueden quedar esperándose en el anillo para siempre: pasó mientras se armaba 2n-34o. `--time-to-teleport 120` saca al que lleva 120 s detenido, y los teletransportes se cuentan (`teleports`): si no son ~0, ese diseño no sirve con ese tránsito, o la red está mal. Con la red y la calibración finales de 2n-34o no hubo ninguno en las rotondas; en el PARE colapsado, sí (las colas de 34 Oriente).
- **El HCM y SUMO no miden la misma demora.** El HCM da la demora de control más la geométrica (frenar para la rotonda o para doblar), calculada para un vehículo tipo; SUMO, la pérdida de tiempo de cada vehículo en 800 m de ruta. Con poco tránsito el HCM da a la rotonda 7–8 s más que al PARE (en 2n-34o, valle: PARE 4 s, rotonda 12–13 s; SUMO, 6,6 y 5,5 s): se reporta como empate o ventaja del PARE, no como error de uno de los dos.
- **El HCM se dispara cerca de capacidad cero.** Cuando la capacidad de un movimiento tiende a cero, la fórmula de la demora da miles de segundos. `pack.py` y el informe la cortan en 900 s (15 min), y lo dicen; SUMO, con su borde de 400 m, tampoco ve colas más largas que la rama (cuenta la espera para entrar, `departDelay`, pero no lo que la cola hace más atrás).
- **Las clases de emisión son de HBEFA3.** Las clases de HBEFA4 que se probaron no las aceptó SUMO 1.29 (la simulación termina con error): `run.py` usa `HBEFA3/PC_G_EU4` y `HBEFA3/Bus`. El CO₂ es una estimación gruesa (sin pendiente, flota europea), útil solo para comparar controles.
