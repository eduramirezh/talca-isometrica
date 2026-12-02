---
paths:
  - "modelo3d/agua.gd"
  - "modelo3d/modelos/tramo_rio_claro.gd"
  - "modelo3d/modelos/puentes_rio_claro.gd"
  - "modelo3d/modelos/parque_rio_claro.gd"
  - "modelo3d/modelos/viejas_cochinas.gd"
  - "modelo3d/shaders/rio.gdshader"
  - "modelo3d/shaders/bajo_agua.gdshader"
  - "config/hitos/tramo-rio-claro.json"
---

# El Río Claro de cerca en 3D (tramo_rio_claro.gd) y el agua (agua.gd)

En las teselas el agua es una lámina 0,17 m sobre el relieve, sin hondura (`ALZAR_AGUA`, trampa «La maqueta en 3D se carga por teselas», `modelo3d.md`). En el tramo del Río Claro entre el puente antiguo (y ≈ 505) y el norte del Parque Río Claro (y ≈ 1.090), el 3D lo rehace entero: un lecho con hondura, orillas por las que se sube, el agua como una superficie propia sin colisión, los dos puentes con sus pilas en el lecho nuevo, el parque de la orilla oriente con sus muelles flotantes y el lado de Las Viejas Cochinas. Cada uno es un modelo con ficha (`hitos.md`, «La ficha de un hito»), y `agua.gd` dice el nivel y la hondura del agua en cualquier punto.

## Arquitectura

| Archivo (`modelo3d/`) | Qué hace |
|---|---|
| `agua.gd` | El hijo «agua» de `mundo.gd` (su encabezado lo documenta): `nivel(x, y)`, `fondo(x, y)`, `profundidad(x, y)`, `hundido(p)`, `en_agua(p)`. Pregunta primero a los modelos hermanos que tienen `agua()` y `caja()` (el tramo) y si no, a la capa «agua» de la tesela (sin hondura: el fondo es el relieve). Pone el velo de bajo el agua (`shaders/bajo_agua.gdshader`) cuando la cámara activa está sumergida; `ver.gd` lo usa para no bajar la cámara al agua y con `--agua` imprime lo de bajo el punto |
| `modelos/tramo_rio_claro.gd` | Recorta las teselas en el agua de OSM más «orilla» m, por trozos de 65 m de y; arma una grilla de 2,5 m con el lecho (el perfil de hondura de su ficha, bancos, ondas y ruido), las orillas por tipo a cada lado (natural, playa, ripio, enrocado, isla: ancho, alto y color, con sus piedras y árboles) y el agua (`shaders/rio.gdshader`: la hondura en UV.x tiñe y transparenta, UV.y funde con el color de las teselas en las puntas). Su suelo se llama «terreno», como el de las teselas, para que los modelos vecinos lo sumen. Expone `tierra(x, y)`, `agua(x, y)` y `caja()` |
| `modelos/puentes_rio_claro.gd` | Los dos puentes de su ficha (la misma que `hitos/puentes-rio-claro.js`): el tablero cada 2,5 m sobre el suelo del tramo, barandas, vigas, pilas hasta el lecho nuevo, postes rojos y faroles (`faroles.gd agregar_fijas`) |
| `modelos/parque_rio_claro.gd` | El parque de su ficha (la misma que `hitos/parque-rio-claro.js`): suelo, senderos, ciclovía, prados, canteros, juegos, juegos de agua, piletas, estacionamiento, baños, edificio, ping-pong, palmeras; los muelles flotan al nivel de `agua()` en módulos con flotadores, bitas y escalas, y los botes se apoyan en el agua |
| `modelos/viejas_cochinas.gd` | El restorán de su ficha y el camino de tierra de la terraza (OSM w64624393, `surface=unpaved`), sin veredas, faroles ni autos |

`--sin rio` apaga los cuatro (para medir con `--fps`); la página no cambia.

## Comandos

```bash
python3 tools/modelo3d_vistas.py tomar shots/x --hito tramo-rio-claro   # y puentes-rio-claro, parque-rio-claro, viejas-cochinas: las vistas de cada ficha (desde el agua, bajo el agua con --alto 0.6, desde las orillas, de lo alto)
tools/godot_oculto.sh --path modelo3d -- --png shots/x.png --desde -1590,700 --camara 0.01 --agua   # imprime el nivel, el fondo y la hondura bajo el punto (y cuánto está bajo la superficie)
tools/godot_oculto.sh --path modelo3d -- --fps 6 --desde -1600,780 --girar 180 --mirar -35 --camara 260 [--sin rio]   # lo que cuestan
```

## Trampas

- **El agua de las teselas no es plana.** El relieve (Copernicus) aplana el agua en piezas a alturas distintas: en este tramo la lámina de las teselas va de −56,7 junto a los puentes a −52,7 en el norte, y una poza tomada de ahí quedaba 4 m sobre el agua de los puentes. El nivel del tramo sale del agua de las teselas en el punto «sur» de su ficha más el «desnivel» del rápido, y en las puntas se funde con el de las teselas (`fundido`, `color`): ahí el agua se inclina y cambia de color en unos metros. Otro tramo de río necesita su propio punto y desnivel.
- **`Malla.construir()` no lleva UV.** Pone los colores y normales de cada capa, no los UV: un material que lee UV (la hondura del agua en `rio.gdshader`) se arma con `Malla.malla(material)` y un `MeshInstance3D` propio, o sale opaco y del mismo color.
- **Un entrante del agua deja la orilla sin suelo de teselas.** La orilla sube hasta el suelo de las teselas a «orilla» m + 0,5 del agua, pero junto a un entrante (los muelles) ese punto cae todavía en el recorte, donde las teselas no tienen suelo y `S.E()` da 0: un pico de varios metros en la orilla (es la trampa «Un modelo que recorta el terreno no puede leerlo ahí», `modelo3d-trinchera.md`). `_vertice()` lee con `S.en()` (NAN fuera de los triángulos) y sigue hacia afuera.
- **Los modelos de la ribera esperan al río.** El tramo recorta el «terreno» de las teselas en sus orillas: lo que se apoya ahí (el suelo del parque junto al agua, el camino de Las Viejas Cochinas, que va por lo alto de la orilla) no encuentra suelo, y una capa de `Malla.capa()` sale vacía sin aviso. `parque_rio_claro.gd` y `viejas_cochinas.gd` esperan a un hermano con `tierra()` y `agua()` que esté `listo` y suman su suelo (`S.sumar(rio)`); uno nuevo en la ribera hace lo mismo.
- **El agua no tiene colisión.** Se pasa a través y se camina por el lecho, que sí la tiene. Quien necesite saber si un punto está bajo el agua lo pregunta a `agua.gd` (`en_agua()`, `hundido()`), no a la física; un `Area3D` sobre la lámina costaría un cuerpo por tesela y no daría la hondura.
