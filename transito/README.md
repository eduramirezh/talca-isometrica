# Estudios de tránsito de una esquina

¿Serviría mejor una rotonda que los discos PARE? Para una esquina de Talca de cuatro ramas de doble sentido, este directorio compara el control de hoy con una minirrotonda y una rotonda compacta, con dos métodos que se revisan entre sí: la microsimulación de [SUMO](https://eclipse.dev/sumo/), calibrada contra el *Highway Capacity Manual* 6, y el método analítico del mismo HCM. No es parte de la maqueta.

- El porqué de cada paso: [docs/METODOLOGIA.md §18](../docs/METODOLOGIA.md).
- Las fuentes consultadas, también las que no se pudieron usar: [docs/FUENTES.md, «Tránsito»](../docs/FUENTES.md).
- Las perillas de SUMO y las trampas: [.claude/rules/transito.md](../.claude/rules/transito.md).
- **Reemplazar los volúmenes supuestos por un conteo:** [CONTEO.md](CONTEO.md) (qué volúmenes cambiarían la respuesta, el protocolo, el contador para el teléfono y la secuencia).
- Lo que falta: [docs/PENDIENTES.md](../docs/PENDIENTES.md), «Los estudios de tránsito».

## Estructura

```
esquinas/<id>.json      la esquina: nodo de OSM, rumbo de cada rama, principal y secundaria, rotondas, giros,
                        escenarios, barrido, animación y notas (de dónde sale cada número)
CONTEO.md               cómo contar en la esquina y rehacer el estudio con lo contado
conteos/<id>/           los CSV de los conteos reales que usa una esquina (aparece con el primero)
sim/esquina.py          lee el JSON: rutas, roles (M1, M2, m1, m2), el orden del anillo, el destino de cada giro
sim/osm_esquina.py      las ramas de un nodo de OSM y un borrador del JSON (solo biblioteca estándar)
sim/build.py            las redes de SUMO -> redes/<id>/ (fuera de git)
sim/run.py              una simulación y sus métricas
sim/calibrate.py        el comportamiento en el cruce contra las capacidades del HCM 6 -> resultados/<id>/calibracion*.json
sim/experiments.py      escenarios (10 semillas) y barrido (3), y el HCM -> resultados/<id>/{named,sweep,hcm}.json
sim/hcm.py              el método del HCM 6 (cap. 20 y 22); informes/<id>/hcm.js es su copia en JavaScript
sim/anim.py, pack.py    la animación y los datos del informe -> informes/<id>/{anim,data}.json
sim/conteo.py           un conteo (CSV): lo revisa, lo lleva a la hora con su ± y lo escribe en la esquina
sim/umbrales.py         desde qué volúmenes cambia la respuesta y el margen de cada escenario
sim/ensayo.py           la secuencia entera con un conteo sintético, en una copia temporal
sim/captura.py          el informe en Chromium: errores, ancho y capturas
informes/<id>/          el informe: index.html, hcm.js, data.json, anim.json (una página sola); y contador.html, para contar
```

## Correr

```bash
uv venv transito/.venv && uv pip install --python transito/.venv/bin/python -r requirements-transito.txt
export SIM_TMP=$PWD/transito/tmp && mkdir -p $SIM_TMP
P=transito/.venv/bin/python
$P transito/sim/build.py 2n-34o
$P transito/sim/calibrate.py 2n-34o       # opcional (~2 min): ya está en resultados/2n-34o/
$P transito/sim/experiments.py 2n-34o     # ~2 min en 10 núcleos
$P transito/sim/anim.py 2n-34o && $P transito/sim/pack.py 2n-34o
python3 -m http.server -d transito/informes/2n-34o   # y abrir http://localhost:8000
```

Las semillas son fijas: con SUMO 1.29 y estos archivos, `experiments.py` da los mismos números que están en `resultados/` (se comprobó al traer el estudio al repositorio, en diciembre de 2026: diferencia 0).

## Una esquina nueva

1. Busque el nodo del cruce en openstreetmap.org («Consultar objetos») y corra `python3 transito/sim/osm_esquina.py --nodo <id> --escribir <nombre>`.
2. Revise el borrador: qué par es la principal (la que hoy tiene preferencia; el orden de `principal` y `secundaria` define los roles), los giros, los escenarios y el reparto del barrido. Escriba en `notas` de dónde sale cada número, y el `origen` de cada escenario; un conteo entra con `conteo.py`.
3. `build.py`, `calibrate.py` (la calibración de 2n-34o vale para otra esquina de una pista por sentido a 50 km/h, pero es mejor tener la propia), `experiments.py`, `anim.py`, `pack.py`.
4. El informe: copie `informes/2n-34o/index.html` y `hcm.js` a `informes/<nombre>/` y cambie los textos propios de la esquina (contexto, datos, a quién pedirlo). Los números los lee de `data.json`. Para contar ahí, copie también `contador.html` y cambie su título y su bloque «esquina».

## 2 Norte con 34 Oriente (diciembre de 2026)

Nodo 535765100 (-35,43335, -71,62148). Hoy: PARE en las dos ramas de 34 Oriente. Informe: <https://claude.ai/artifact/TdNAx8FPZaaSkSv8ptEksR> (privado; artifact de Claude).

**Los volúmenes son supuestos**: no hay conteos públicos. 2 Norte lleva 5 a 6 veces el tránsito de 34 Oriente, como lo ve quien conoce la esquina (una primera versión usaba 3 y favorecía más a la rotonda). Escenarios en veh/h, de 2 Norte desde el poniente y desde el oriente, y 34 Oriente desde el sur y desde el norte:

| Escenario | Volúmenes (O, E, S, N) | Demora media SUMO: PARE / mini / rotonda | En 34 Oriente con PARE | HCM: PARE / mini / rotonda |
|---|---|---|---|---|
| Valle | 400, 400, 80, 60 | 6,6 / 6,0 / 5,5 s | 19 s | 4,2 / 13,5 / 12,5 s |
| Punta mañana | 450, 750, 120, 100 | 34 / 8,3 / 7,6 s | 2,9 min | 23 / 17,5 / 16,5 s |
| Punta tarde | 750, 550, 150, 90 | 95 / 8,6 / 8,0 s | 9,4 min | 46 / 18 / 17 s |
| Punta tarde +20 % | 900, 660, 180, 108 | 251 / 11,6 / 10,3 s | 26 min (colapso) | 130 / 24 / 23 s |

Lo que concluye, sobre el barrido, donde coinciden los dos métodos:

- El PARE colapsa cuando 2 Norte pasa de ~1.200 veh/h, aun con solo 100–200 veh/h en 34 Oriente: los de 34 Oriente no encuentran huecos.
- Los dos métodos prefieren la rotonda desde (2 Norte, 34 Oriente) = (1.000, 250), (1.200, 200), (1.400, 200), (1.600, 150) y (1.800, 100) veh/h; con 2 Norte bajo 1.000, desde 300–500 en 34 Oriente. Con menos, uno de los dos prefiere el PARE (casi siempre el HCM) y la diferencia es de segundos.
- Con 2 Norte muy cargada, también 2 Norte gana con la rotonda (SUMO): 0–2 s con 1.400 veh/h, 2–7 s con 1.600 y 12–40 s con 1.800. En el PARE, quien dobla a la izquierda desde 2 Norte espera un hueco y tapa la única pista.
- Con poco tránsito (mediodía) es un empate: SUMO da 1 s a favor de la rotonda y el HCM 8 s a favor del PARE, que cobra a la rotonda el frenar de todos.
- La minirrotonda rinde casi como la compacta (0,5–1,3 s más de demora media en los escenarios) y ninguna de las dos se atascó en el barrido (cero teletransportes).
- Seguridad (de la literatura, no simulada): −82 % de choques con heridos al pasar de PARE a rotonda (HSM/FHWA), si el diseño es compacto.

Calibración contra el HCM 6 (error cuadrático medio relativo de la capacidad): PARE 16,5 % (`jmTimegapMinor=2`, `jmStopSignWait=0.5`, `impatience=0.3`), rotonda 14,4 % (`impatience=0.3`), minirrotonda 18,3 % (`impatience=0.6`).

Para afinarlo, lo que más pesa es un conteo de la punta de la tarde. La tarde supuesta deja de darle la ventaja a la rotonda si las dos calles traen 13 % menos, o si 34 Oriente sola trae 30 % menos; la mañana supuesta, con 5 % y 12 % menos (`umbrales.py`). Cómo contar y qué correr después: [CONTEO.md](CONTEO.md).
