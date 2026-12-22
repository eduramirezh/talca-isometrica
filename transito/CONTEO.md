# Contar el tránsito de la esquina

El estudio de 2 Norte con 34 Oriente usa volúmenes supuestos. Esta es la forma de reemplazarlos por un conteo: qué contar, cuánto, con qué anotarlo y cómo rehacer el estudio. Los comandos se corren desde la raíz del repositorio.

## Qué decide el conteo

Tres números, en este orden (`python3 transito/sim/umbrales.py 2n-34o` los calcula del barrido ya corrido):

1. **Cuántos vehículos por hora llegan por cada calle en la punta.** La rotonda gana con los dos métodos desde estos volúmenes, sumando los dos sentidos de cada calle:

   | 2 Norte | 34 Oriente, desde | Parte de 2 Norte |
   |---|---|---|
   | 800 | 315 | 39 % |
   | 1.000 | 250 | 25 % |
   | 1.200 | 195 | 16 % |
   | 1.400 | 150 | 11 % |
   | 1.600 | 120 | 8 % |
   | 1.800 | 100 | 6 % |

   Con menos, los métodos no coinciden: SUMO da un empate o una ventaja de segundos a la rotonda y el HCM prefiere el PARE, por 20 s a lo más.

2. **Cuántos doblan a la izquierda desde 2 Norte.** Son los que tapan la única pista. Si casi nadie lo hace, el borde sube unos 90 veh/h (con 1.200 en 2 Norte, de 195 a 290 en 34 Oriente); con 15 de cada 100 más, baja unos 60 (a 135). Es la cuenta del HCM. Por eso no basta el total de cada calle.
3. **Cuántos vehículos esperan en la fila de 34 Oriente.** Con lo supuesto para la tarde, el modelo da colas que crecen toda la hora y minutos de espera. Si en la esquina hay dos o tres autos, los volúmenes o las brechas que supone el modelo están mal, y eso se ve en cinco minutos.

**Cuánta precisión hace falta.** Depende de qué tan lejos del borde esté la esquina:

| Escenario supuesto | 2 Norte / 34 Oriente | Deja de ganar la rotonda si las dos calles traen | …o solo 34 Oriente |
|---|---|---|---|
| Punta mañana | 1.200 / 220 | 5 % menos | 12 % menos |
| Punta tarde | 1.300 / 240 | 13 % menos | 30 % menos |
| Punta tarde +20 % | 1.560 / 288 | 28 % menos | 58 % menos |

Si la tarde es como se supuso, una hora bien contada de un solo día acierta la respuesta en unos 9 de cada 10 casos, y tres días en casi todos. La mañana supuesta está casi en el borde: ningún conteo la va a separar con claridad, y ahí lo honesto es decir que da lo mismo. Mediodía (800 / 140) no llega al borde ni con 40 % más.

## Cuándo

- **Martes, miércoles o jueves**, sin lluvia, feriado ni corte de calle.
- **De 18:00 a 19:00** primero. Si puede, de 17:45 a 19:15: `conteo.py` elige la hora con más tránsito. Después, otro día, de 7:30 a 8:30.
- **Desde mediados de marzo.** Entre mediados de diciembre y principios de marzo no hay clases en la UCM ni en los colegios. Un conteo de verano sirve como piso: si ya cae donde gana la rotonda, en marzo con más razón; si no cae, no prueba nada.
- **Tres días de una hora valen más que uno de tres.** Lo que más varía es el día, no el cuarto de hora.

## Dónde pararse

En la vereda, detrás de la solera, donde se vean las cuatro llegadas y la fila de 34 Oriente. En la imagen satelital la esquina más despejada es la suroriente, junto al estacionamiento; véalo al llegar, porque no se comprobó en terreno. No cruce para mirar mejor ni cuente desde la calzada.

## Cuánta gente y cuánto rato

El ± es el intervalo de 95 % con los volúmenes supuestos de la tarde: primero, para esa misma hora; después, para un día hábil cualquiera.

| Cómo | 2 Norte | 34 Oriente |
|---|---|---|
| Un cuarto de hora, las cuatro ramas | ±16 % / ±26 % | ±26 % / ±32 % |
| **Una persona, una hora, una calle a la vez cada 5 min** | ±11 % / ±22 % | ±16 % / ±25 % |
| Dos personas (o un video), la hora entera | ±6 % / ±20 % | ±6 % / ±20 % |
| **Una persona, tres días, por turnos** | ±8 % / ±14 % | ±10 % / ±15 % |
| Dos personas, tres días | ±6 % / ±13 % | ±6 % / ±13 % |

**Lo recomendado: una persona, una hora por turnos, en tres días distintos.** Un cuarto de hora suelto solo sirve para saber si está lejos del borde.

- **Una persona:** el contador alterna solo, 5 minutos 2 Norte y 5 minutos 34 Oriente. Con los volúmenes supuestos, 2 Norte trae un vehículo cada 3 segundos.
- **Dos personas:** cada una con su teléfono, una en 2 Norte y otra en 34 Oriente, a la misma hora. Son dos archivos, que `conteo.py` junta.
- **Con un video:** deje el teléfono fijo grabando el cruce y cuente después en el computador, con «De un video» y las cuatro ramas. Es lo más exacto para una persona sola. No suba el video a ninguna parte (salen patentes y gente) y bórrelo al terminar.

## Con qué anotarlo

**El contador** es una página sola: [`informes/2n-34o/contador.html`](informes/2n-34o/contador.html). Un botón por giro, los pesados aparte, los peatones, la fila, «Deshacer» y el reloj de los intervalos. Guarda en el teléfono en cada toque y exporta el CSV (compartir, descargar o copiar). No manda nada a ninguna parte.

1. En el computador: `python3 -m http.server -d transito/informes/2n-34o`. En el teléfono, en la misma red wifi: `http://<IP del computador>:8000/contador.html` (la IP: `ipconfig getifaddr en0`).
2. Ábralo en casa y **no cierre la pestaña**: ya cargado funciona sin red, pero no se puede recargar sin ella. Suba el tiempo de bloqueo de la pantalla: si se apaga, el contador descuenta ese rato, pero no cuenta.
3. Practique cinco minutos con «Es un ensayo» marcado: ese archivo sale rotulado como sintético y no se puede escribir en el estudio. Después, «Borrar todo».

**En papel:** «Imprimir la hoja de papel», en el mismo contador, da una hoja por cuarto de hora. Después se pasa a un CSV como el de abajo, con «# metodo: papel».

**Qué es cada cosa.** Cuente cada vehículo cuando entra al cruce, según por dónde llegó y hacia dónde salió. Liviano: moto, auto, camioneta, colectivo. Pesado: bus, minibús, camión. Una vuelta en U es izquierda. Las bicicletas no se cuentan. La fila son los vehículos detenidos detrás del PARE; ponga la cifra al empezar y manténgala al día al cambiar de intervalo.

```
# esquina: 2n-34o
# quien: iniciales (queda en un repositorio público)
# metodo: en vivo | video | papel
# sintetico: no
# nota: clima, un choque, un corte (opcional)
fecha,inicio,minutos,rama,izq_liv,izq_pes,recto_liv,recto_pes,der_liv,der_pes,peatones,cola_ini,cola_fin
```

Una fila por intervalo y rama de llegada: `W`, 2 Norte desde el poniente; `E`, desde el oriente; `S`, 34 Oriente desde el sur; `N`, desde el norte. Vacío es «no se contó»; 0, «no pasó ninguno». También se acepta con punto y coma, como lo guarda Excel en español.

## De los minutos a la hora

Lo hace `conteo.py`: los vehículos de cada rama, divididos por los minutos que se contó esa rama y por 60, más lo que creció su fila en la hora. Lo de la fila importa: con el PARE saturado, los que pasan son los que caben, no los que quieren pasar.

La incertidumbre junta cuatro partes. Contar *n* vehículos en una fracción *f* de la hora deja un error relativo de √((1−*f*)/*n*): con 60 vehículos en un cuarto de hora, 11 %. Los otros tres son supuestos, no medidos en Talca: 10 % entre cuartos de una misma hora, 3 % de error al contar y 10 % entre un día y otro, que se divide por la raíz de los días.

## Rehacer el estudio

```bash
# 1. Revisar: no escribe nada. Dice los errores del archivo, la hora, el ±, los avisos y de qué lado del borde cae
python3 transito/sim/conteo.py 2n-34o ~/Downloads/2n-34o-*.csv

# 2. Escribirlo en la esquina, en el escenario que reemplaza (valle, manana o tarde)
python3 transito/sim/conteo.py 2n-34o ~/Downloads/2n-34o-*.csv --escenario tarde --escribir

# 3. Una vez: SUMO y las redes
uv venv transito/.venv && uv pip install --python transito/.venv/bin/python -r requirements-transito.txt
export SIM_TMP=$PWD/transito/tmp && mkdir -p $SIM_TMP
P=transito/.venv/bin/python
$P transito/sim/build.py 2n-34o

# 4. Simular de nuevo (con el equipo libre, unos 3 minutos) y rehacer el informe
$P transito/sim/experiments.py 2n-34o
$P transito/sim/anim.py 2n-34o && $P transito/sim/pack.py 2n-34o

# 5. Revisar
python3 transito/sim/umbrales.py 2n-34o       # el borde con los giros medidos
uv run transito/sim/captura.py 2n-34o && make check
```

- **Lo medido y lo supuesto no se mezclan.** El escenario queda con `"origen": "medido"`, el id de su conteo, sus propios giros y pesados, y lo que se suponía en `supuesto_antes`; «+20 %» se recalcula como `derivado`; los otros siguen `supuesto`. En `conteos` quedan la fecha, la hora, quién contó, los minutos, los vehículos y el ±, y los CSV en `transito/conteos/2n-34o/`. `make check` vuelve a sacar los números desde esos archivos y falla si no calzan.
- **Los giros y pesados medidos** pasan también a ser los generales, que usan el barrido y los escenarios supuestos. Al escribir un segundo conteo (la mañana, después de la tarde) agregue `--sin-giros` para que el barrido siga con los de la tarde.
- **No hay que recalibrar por los giros ni por los volúmenes:** `calibrate.py` satura un movimiento a la vez contra flujos fijos y no lee ninguno de los dos. Se recalibra si cambian la red, la versión de SUMO o mucho los pesados (más de unos 10 %).
- **Los textos del informe** se corrigen a mano: con un escenario medido, `pack.py` lista las líneas que siguen diciendo «supuesto». Los rótulos de las tablas y los puntos del mapa cambian solos.
- **La conclusión** se escribe donde coinciden los dos métodos, como hasta ahora, y con el porcentaje que da `conteo.py`.

Toda la secuencia se prueba, con números inventados y en una copia temporal, con `transito/.venv/bin/python transito/sim/ensayo.py 2n-34o`.

## Si prefiere pedirlo

Borradores, sin enviar. Lo consultado y los precios: [docs/FUENTES.md, «Tránsito»](../docs/FUENTES.md).

**A la Subsecretaría de Transportes** (UOCT; trámite 23628 de ChileAtiende, que parte por un presupuesto). Los conteos periódicos valen 0,1963 UF por intersección y hora, y los continuos, 7,3603 UF por intersección (diciembre de 2026). La esquina no tiene semáforo, así que lo primero es saber si existe un conteo:

> Solicito saber si la UOCT tiene conteos de tránsito de la intersección 2 Norte con 34 Oriente, Talca (-35,43335, -71,62148), o de otra de 2 Norte entre 30 Oriente y 40 Oriente, desde 2022. Interesan los flujos por movimiento, cada 15 minutos y por tipo de vehículo, de un día hábil entre 7:00 y 9:00 y entre 17:30 y 19:30. Si existen, solicito un presupuesto por esas horas como conteo periódico, con la fecha de cada medición.

**A la biblioteca de la UCM**, por la tesis de David Rojas Vásquez (2018), que hizo un «análisis de flujo peatonal y vehicular» en 2 Norte entre 30 y 34 Oriente; el registro es público y el texto pide una cuenta de la universidad:

> Solicito consultar en sala, o recibir copia de las páginas con las mediciones de flujo, la tesis «Propuesta técnica y económica para el mejoramiento de circulación peatonal en calle 2 Norte, tramo 30 a 34 Oriente, Talca» (D. Rojas Vásquez, 2018, https://repositorioinstitucional.ucm.cl/handle/ucm/1820). Y, si trae mediciones de flujo vehicular, la de B. Bravo Faúndez y S. Valdés Amaro sobre el acceso peatonal de la UCM y su trayecto al Mall (2008, handle ucm/1795).
