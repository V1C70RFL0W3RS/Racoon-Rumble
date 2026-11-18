# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `controles_mando.md` (controles para jugadores), ADR-007 (el jugador remoto es un
> dispositivo), `contexto_fase9_parte1.md` (el táctil es un dispositivo), `contexto_lan_parte1.md`
> (`scr_ui_draw`, menú), `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: Soporte completo de mando — Partes 1-3 HECHAS y CONFIRMADAS (rama `claude/soporte-mando`, pasada a `main`)

El usuario lo probó con el mando de un compañero (18 nov 2026): "funciona el control". Se trabajó en el worktree
`.claude/worktrees/soporte-mando` (abrir ese `.yyp`, Recargar, nunca Guardar).
Principio: **el mando es un dispositivo más** (como "touch" y "net"): fuera de `scr_player_input` nadie llama a
`gamepad_*`.

## Auditoría inicial (qué había)
- En partida el mando ya andaba vía `get_player_input` (solo stick; A, X, RT, Y, Start). Ropero, PC, SKIP y
  votación del podio funcionaban porque leen el struct de input.
- `scr_ui_draw` (`ui_nav_pressed` / `ui_confirm_pressed` / `ui_back_pressed`) y `lobby_join_presses` leían el mando
  directo, con `for (g = 0; g < 12…)` copiado tres veces.
- La cruceta no movía en partida; el stick no navegaba el menú principal (ni repetía). Panel F4 sin mando.
- Sin conexión en caliente: un mando desconectado dejaba a su jugador sin input para siempre y **trababa** el
  sofá (nunca se sienta), el SKIP de los shows y la votación del podio. Al reconectarse podía volver en otra ranura.
- Nadie podía irse solo (en el menú, B borraba a todos).

## Clases implementadas / modificadas y su responsabilidad

- **`scr_config`** (sección INPUT): `INPUT_STICK_VERTICAL` (arriba/abajo piden más inclinación que los
  costados), `INPUT_GAMEPAD_SLOTS` (12), y el **esquema de botones** `INPUT_PAD_*` (JUMP, GRAB, RAGDOLL, FIRE = RT,
  FIRE_ALT = RB, START, LEAVE = Select, JOIN, CONFIRM, BACK). `DEBUG_SC_PAD` (Select abre los atajos).
  `LOBBY_LEAVE_FRAMES` (60), `LOBBY_LEAVE_BAR_W/GAP`, `UI_PAD_LOST_Y/STEP`. `NET_VERSION` 7 → 8.
- **`scr_player_input`** — único lugar que lee el mando:
  - `input_empty` suma `leave_held` y `pad_lost`. Teclado: `leave_held` = Retroceso.
  - `gamepad_fill_input(slot, input)`: el mando de un jugador; desconectado → `pad_lost = true` y nada apretado.
  - `gamepad_dir_x / gamepad_dir_y`: la cruceta manda; si no se toca, el stick con zona muerta.
  - `gamepad_any_pressed(botón)` → ranura o -1. `gamepad_rebind_lost(lista)`: reconexión (ver Decisiones).
  - Menús: `input_menu_dir_y` (mantenido, teclado + todos los mandos), `input_menu_confirm_pressed`,
    `input_menu_back_pressed`, `input_debug_shortcuts_pressed`, `input_join_presses` (antes en `scr_lobby`).
- **`scr_ui_draw`**: `nav_repeat(r, code)` — repetición al mantener, compartida por las listas del menú y por
  `menu_options_navigate` (antes cada uno tenía la suya). `ui_nav_pressed` la usa con un `static`; `ui_confirm_pressed`
  / `ui_back_pressed` delegan en la capa de input. `ui_draw_pad_lost()` dibuja "J2 (Color): mando desconectado…".
- **`scr_menu_options`**: el cursor pasa a `{ index, dir, timer }` (campos de `nav_repeat`).
- **`scr_lobby`**:
  - `lobby_is_away(p)` = `left` o `pad_lost`. `lobby_is_dummy` lo usa → un ausente cuenta como relleno (SKIP votado,
    vota como el host). `lobby_count_active` (sin ausentes) decide el sofá; `lobby_count_present` (sin `left`) decide
    el máximo, la TV y el anuncio LAN.
  - `lobby_host_index` salta a los ausentes (si el host pierde el mando, otro puede seguir desde el podio).
  - `lobby_find_device` (ignora `left`: su dispositivo queda libre para volver); `lobby_device_joined` la usa.
  - `lobby_devices_update()` — Begin Step: reconecta y anota `pad_lost` en cada jugador (host/local); en el cliente LAN
    solo reconecta a sus `local_players`.
  - `lobby_leave(i)`: marca `left`, el mapache suelta lo que tiene, sale del ropero/sofá, humo y desaparece; si
    esperaba en el tubo, sale de la fila. `lobby_scan_leave()` (casa, mantener 1 s, no en ragdoll ni para jugadores
    LAN). `player_draw_leave_bar()` y `lobby_leave_progress()`.
  - `lobby_remove_left()` ahora **renumera** los `obj_player` que existan y destruye los de quien se fue.
- **`scr_menu_main`**: `menu_main_leave()` — en la pantalla de unirse, B de un mando unido saca solo a ese jugador
  (B de un mando sin unir, Esc o `[ VOLVER ]` = volver). Línea de ayuda nueva.
- **`scr_match`**: `match_start_from_lobby` llama a `lobby_remove_left()` antes de armar puntajes.
- **`scr_net` / `scr_net_sync`**: el input del cliente lleva `pad_lost` en el bit 4 de "mantenidos"; la lista
  `players` lleva `lost` y el espejo del cliente lo copia a `pad_lost` (todos ven el aviso).
- **`scr_player_palette`**: el color de quien se fue queda libre.
- **`scr_debug_shortcuts`**: abrir/cerrar con `input_debug_shortcuts_pressed()`; cerrar también con `ui_back_pressed()`.
- **Objetos**: `obj_game_manager` Begin Step → `lobby_devices_update()`; Draw GUI End → `ui_draw_pad_lost()`.
  `obj_lobby_controller` Create → `leave_hold = []`; Step (WAIT) → `lobby_scan_leave()`; Draw GUI cuenta presentes
  y explica cómo irse. `obj_player` Draw → `player_draw_leave_bar()`.

## Bugs encontrados y resueltos
Ninguno: la prueba con mando real salió bien a la primera.

## Decisiones de diseño explícitas
- **Desconexión por consulta, no por el evento Async - System.** Cada Begin Step se mira `gamepad_is_connected` de la
  ranura de cada jugador (como mucho 8 llamadas). Igual de rápido en la práctica, funciona igual en Windows y Android,
  y no hace falta crear un evento nuevo en el IDE. El evento `gamepad discovered / lost` queda como alternativa si
  algún dispositivo no reporta bien la conexión.
- **Mando desconectado = el mapache se queda quieto** (pedido del usuario), no se pausa. Cuenta como ausente: no traba
  el sofá, el SKIP ni la votación. Mismo criterio que los desconectados de la LAN (ADR-007).
- **Reconexión sin reconocer el mando físico**: GameMaker no da un id fijo y en Windows el mando puede volver en otra
  ranura. Si vuelve en la misma ranura, es suyo solo; si no, **A en un mando libre** = "soy el que se desconectó"
  (el primer jugador con mando perdido). Ese A no une a un jugador nuevo porque la reasignación pasa en el Begin Step,
  antes de `lobby_scan_join`.
- **Salir**: en el menú, **apretar** B (sin instancias: se compacta la lista ahí mismo). En la casa, **mantener**
  Select 1 s (que no pase sin querer); el lugar queda marcado `left` y la lista se compacta al empezar la partida
  (`match_start_from_lobby`) o al volver a la casa. En partida no se sale. Reutiliza el `left` de la LAN.
- **Arriba/abajo con umbral más alto** (`INPUT_STICK_VERTICAL` 0.5 vs 0.25): correr en diagonal no agacha ni apunta
  arriba sin querer. Si se toca la cruceta, manda la cruceta.
- **RB también dispara** (pedido del usuario). El gatillo RT usa el umbral por defecto de GameMaker (0.5).
- **Esquema fijo en `INPUT_PAD_*`**: reasignar en ajustes queda para más adelante (pedido del usuario); el día que se
  haga, esas macros pasan a ser datos del jugador sin tocar el resto.
- **¿ADR-008?** No hace falta: es aplicar "el mando es un dispositivo más" (ADR-001 / ADR-007), sin decisión cara de
  revertir.

## Pendiente identificado, no bloqueante
- Si no se pasó la checklist completa: repasar en Android (USB / Bluetooth) y la parte LAN (punto 10).
- Reconexión LAN de un equipo que pierde el Wi-Fi o cierra el juego: propuesta de "pase" de reconexión
  (mismo lugar, color y puntos; reintento automático; volver a mitad de partida; pase guardado en un archivo),
  pendiente de que el usuario la apruebe. Va en su propia rama.
- Riesgo a mirar en Android: algunos mandos mandan B también como la tecla "atrás" (`vk_backspace`). En el menú no
  molesta (las dos cosas son "volver" en el mismo frame); en la casa, el **teclado** usa Retroceso para irse, pero un
  jugador de mando no lee el teclado.
- Mandos genéricos de Android con botones en otro orden: si pasa, se usaría `gamepad_get_mapping` /
  `gamepad_test_mapping` o el evento Async - System.
- Jugadores LAN: no pueden irse de la casa manteniendo Select (su equipo tendría que volver a pedir lugar) ni salir de
  la lista con B en la pantalla del cliente (B desconecta al equipo entero, como antes).
- El táctil no tiene "irse" (en el celular juega una sola persona).
- Opcional, no pedido todavía: íconos de botones según el mando (`gamepad_get_description`: Xbox / PS) y vibración
  (`gamepad_set_vibration`; verificar en qué plataformas anda).
- Reasignar botones en ajustes (más adelante, pedido del usuario).
- (Heredado de Fase 9) Probar el táctil en el celular; ajustar tamaños.
- (Heredado de LAN) Predicción local del propio jugador; online.
- (Heredado de Fase 3) `keyboard2` TEMPORAL: decidir si se retira antes de publicar.

## Verificaciones (checklist; el usuario confirmó que el mando funciona)
1. Menú principal: stick y cruceta bajan/suben, mantener repite; A elige; B vuelve.
2. Atajos de prueba: Select abre el panel, B o Select lo cierran.
3. Pantalla de unirse: A une; B de ESE mando lo saca solo a él (los demás siguen); START → casa.
4. Casa: cruceta mueve, arriba apunta, abajo agacha; ropero con la cruceta (mantener repite); RT y RB disparan.
5. Casa: mantener Select 1 s → barrita roja → el mapache desaparece con humo y suelta lo que tenía; vuelve a unirse
   con A (sale por el tubo, puede recuperar su color).
6. Desconectar un mando en la casa: aviso arriba; los demás se sientan y la partida arranca sin esperarlo.
7. Desconectar en partida: el mapache queda quieto; reconectar → vuelve a moverse. Probar también A en OTRO mando.
8. Desconectar durante un show: el SKIP de los demás alcanza. En el podio: la votación termina.
9. Teclado igual que antes; Retroceso mantenido en la casa = irse.
10. LAN: un mando del cliente que se desconecta muestra el aviso en los dos equipos.

## Configuración relevante en el editor
- Ninguna: no hay assets ni eventos nuevos (todo en scripts y eventos que ya existían).

## Siguiente paso
A definir. Propuesto: reconexión LAN con "pase" (ver Pendiente). Opcional: íconos de botones y vibración.
