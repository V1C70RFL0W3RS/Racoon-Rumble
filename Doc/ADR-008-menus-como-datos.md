# ADR-008: Menús como datos con un solo motor de UI, y pausa por desactivación solo en local

## Estado
Propuesto (25 nov 2026), pendiente de aprobación junto con `plan_menus.md`.

## Contexto
- El juego necesita menú principal, pausa, opciones, controles (reasignación en PC, editor táctil en celular) y
  créditos, en PC y celular, con teclado, mando, mouse y dedo.
- Ya existen dos piezas "como datos": `ui_list` (`scr_ui_draw`, menú principal) y `menu_option`
  (`scr_menu_options`, PC del host y ropero). Cada una con su propia navegación.
- Las instrucciones del proyecto piden no repetir código y que agregar cosas nuevas no estorbe a lo viejo.
- El usuario pidió que los menús no agreguen pantallas ni tiempos de carga.
- La pausa tiene que convivir con la LAN de host autoritativo (ADR-007): en red no se puede congelar a los demás.

## Alternativas consideradas
1. **Menús como datos + un solo motor** (pila de pantallas, componentes reutilizables, layout por plataforma).
2. **UI Layers / Flex Panels** del editor de rooms. API inmadura (cambió entre betas), difícil de manejar en
   runtime; el foco con mando, la reasignación y el editor táctil igual se programan; dos layouts duplicados.
3. **Una room y un objeto por pantalla.** Repite navegación y dibujo; la pausa no puede ser una room.

Para congelar la partida en la pausa:
- a. **Variable global de pausa** que cada objeto consulta en su Step. Toca decenas de objetos y es fácil olvidar uno.
- b. **`instance_deactivate_all`** dejando activos solo los objetos de sistema. Barato y en un solo lugar, pero no
  sirve en red (el host tiene que seguir simulando y mandando fotos) y no dibuja lo desactivado.

## Decisión
- **Alternativa 1.** Cada pantalla es una función que devuelve un struct `{ title, items, on_close }`; los ítems
  son componentes (`ui_button`, `ui_slider`, `ui_choice`, `ui_toggle`, `ui_bind`, `ui_tab_bar`) con el mismo
  contrato `step` / `draw`. Un motor (`scr_ui_menu`) maneja la pila, el foco único, el input unificado y el layout
  (columna en PC, grilla en celular). Lo usan `obj_menu_controller` y `obj_pause`.
- Los textos de los menús salen de `ui_es.json` por clave; los ajustes, controles y layout táctil se guardan en
  `settings.json` con versión, fusionado con los valores por defecto.
- **Pausa:** en **local** se congela con `instance_deactivate_all(true)` + `audio_pause_all()` (la pantalla queda
  tapada por la carta de ajuste, así que no hace falta dibujar el mundo). En **LAN** no se congela nada: la pausa es
  un menú encima y el input de los jugadores de esa pantalla llega vacío mientras está abierta.

## Consecuencias
### Positivas
- Una opción o pestaña nueva = una línea de datos; el motor no cambia.
- PC y celular comparten pantallas; solo cambia el layout.
- La pausa no obliga a tocar cada objeto del juego.
- Sin costo de carga: las pantallas son structs chicos que se crean al abrirlas.

### Negativas / trade-offs aceptados
- Hay que hacer el motor antes de ver las pantallas finales (Partes M1–M2 de `plan_menus.md`).
- `obj_game_manager` queda activo durante la pausa local: `match_update`, `tv_update` y `highlights_update` se
  saltan con `pause_is_frozen()`. Es el único objeto que necesita saber de la pausa.
- `instance_activate_all` reactivaría cualquier instancia que en el futuro se desactive a propósito: si eso pasa,
  la pausa tiene que guardar la lista de lo que ya estaba desactivado. Los time sources (`call_later`) no se
  pausan solos.
- Dos sistemas de opciones conviven un tiempo (`scr_menu_options` en el mundo y los componentes nuevos) hasta que
  se unifiquen.
