# ADR-005: Los shows de la TV son datos (director de beats) y los textos van en un archivo

## Estado
Aceptada (Fase 7, Parte 2)

## Contexto
La Fase 7 agrega varios "shows" en la TV: la charla del lobby, la presentación de competidores, el
entretiempo con los mejores momentos y la final en el estadio. Todos son secuencias de cosas que pasan
una detrás de otra (alguien habla, se espera, se muestra una placa, se cambia de escena) y todos se
tienen que poder saltar. Hay muchos textos (diálogos, noticias, apodos) que conviene escribir y corregir
sin tocar código, y a futuro traducir.

## Alternativas consideradas
- **Un objeto o un script distinto por show** con su propia máquina de estados: cada show nuevo repite
  la lógica de "esperar, avanzar, saltar".
- **Sequences del IDE** para todo: buenas para animaciones, pero los textos con {marcas} y la lógica
  (elegir frases según lo que pasó en la partida) quedan incómodos.
- **Director de beats (elegida)**: un show es una lista de beats; un runner los ejecuta de a uno.

## Decisión
- `scr_show`: **runner** (`show_runner_create/step/next/draw`) + **beats** (constructores con `start`,
  `step` → terminó, `draw`). Hoy: `BeatSay` (presentador habla, máquina de escribir y voz) y
  `BeatProgram` (muestra un programa de `scr_tv` un rato). Un tipo nuevo = un constructor nuevo.
- `show_runner_next` es también el "saltar escena" (Parte 7.3).
- El runner dibuja con la misma forma que un programa de `scr_tv` (`function(info)`), así cualquier show
  se ve en la TV del lobby o a pantalla completa sin cambios.
- **Textos en `datafiles/tv_es.json`** (Archivos Incluidos): presentadores (nombre, rol, frame del
  sprite, voz, lugar en el estudio), noticias y charlas. `{marcas}` se reemplazan con `tv_format`.
- Las charlas se eligen con **bag shuffle** (no se repiten hasta agotarlas), como los mapas.

## Consecuencias
### Positivas
- Escribir una charla nueva = agregar líneas al JSON. Un show nuevo = una lista de beats.
- El juego no conoce la TV: le pasa un struct con datos (tokens / info).
- Preparado para red: el host decide qué beat corre; los clientes solo necesitan "beat N empezó".

### Negativas / trade-offs aceptados
- Si el JSON tiene un error, el canal usa textos de emergencia y avisa por consola (no se rompe, pero
  hay que mirar el mensaje).
- El texto que se va escribiendo puede saltar de línea a mitad de palabra mientras aparece (la palabra
  baja de renglón al completarse). Se acepta por simplicidad.
