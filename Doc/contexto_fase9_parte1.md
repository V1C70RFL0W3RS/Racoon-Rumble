# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_fase8_completa.md`, `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: Fase 9 — Parte 1 HECHA y confirmada en PC (controles táctiles + atajos de prueba)

Probado en PC con el mouse (F9). **Falta**: probar una partida completa en el CELULAR (multitouch real,
tamaños en pantallas chicas) — eso cierra la Fase 9.

---

## Controles táctiles (`scr_touch`)
- **El táctil es un DISPOSITIVO más** (`device_type "touch"`, índice 0): `touch_update()` lee hasta
  `TOUCH_MAX_FINGERS` dedos y arma `global.touch`; `get_player_input` lo copia con `touch_fill_input` al
  MISMO struct que teclado y mando. El resto del juego no sabe que existe. En un celular juega una persona.
- Orden: `touch_update()` en el **Begin Step** de `obj_game_manager` (antes de que nadie lea input) y
  `touch_draw()` en su **Draw GUI End** (arriba de toda la interfaz y del fundido).
- Prendido: siempre en celular (`touch_is_mobile`); en PC con **F9** (`TOUCH_TOGGLE_KEY`), ajuste
  `global.settings.touch_controls`.
- Unirse: tocar la pantalla en cualquier lado (`lobby_scan_join`, `global.touch.tapped`). En el menú, START
  de cualquier jugador unido va al lobby (`lobby_any_start_pressed`; antes solo Enter del teclado).
- **Cruceta** fija abajo a la izquierda, 8 direcciones (`TOUCH_DPAD_DIAG`), centro muerto; el dedo que
  empieza en ella se queda con ella aunque se salga. **Botones** abajo a la derecha (SALTAR, DISPARAR,
  AGARRAR, RAGDOLL); se puede deslizar el dedo de uno a otro. Posiciones en `touch_buttons_init` (en radios
  base desde el ancla de SALTAR); tamaños en fracción del lado corto (`TOUCH_*` en `scr_config`).
- **Modos** (`touch_mode` + `touch_button_visible`), con las MISMAS condiciones que congelan a `obj_player`:
  | Momento | Se ve |
  |---|---|
  | Menú | START (una vez unido) |
  | Lobby, partida, podio jugable | cruceta + acciones; START en el podio si el táctil es el host |
  | Zoom a la TV, foto y Gaceta del podio | nada |
  | Shows (`obj_show_director`) | SKIP, solo después de TOCAR la pantalla |
  | Votación del podio | flechas a los lados de la franja; se toca la opción |
- **SKIP en los shows**: tocar donde sea muestra el botón `TOUCH_SKIP_SHOW_FRAMES` (3 s, fundido
  `TOUCH_SKIP_FADE_FRAMES`); ese toque NO vota (la visibilidad se decide antes de leer los dedos). Tocar el
  botón = saltar (cuenta como `jump_pressed`). Ya votado: cuadro 2 (verde). Oculto en avance rápido y cierre.
- **Votación**: un dedo sobre la franja (`PODIUM_VOTE_TOP..BOTTOM`) da izquierda/derecha según la mitad
  (`touch_read_vote`); `podium_vote_update` ya vota con el cambio de `move_x`. Con táctil, los textos van sin
  `< >` y la ayuda dice "tocá una opción". Flechas: `TOUCH_VOTE_X`, `TOUCH_VOTE_H`.

## Arte de los botones (pixel art, estilo del juego)
- Botones de arcade 32×32 con contorno oscuro, brillo, labio; cuadro 0 suelto, 1 hundido:
  `spr_touch_jump` (verde, flecha), `spr_touch_fire` (rojo, la pistola del juego), `spr_touch_grab`
  (amarillo, mano), `spr_touch_ragdoll` (violeta, cabeza del mapache con ojos en X), `spr_touch_start`
  (azul, play), `spr_touch_skip` (crema con las letras del cartel SKIP; cuadro 2 = ya votó, verde),
  `spr_touch_vote` (triángulo amarillo; la izquierda es el mismo espejado).
- Cruceta `spr_touch_dpad` 48×48 + `spr_touch_dpad_press` (brazo DERECHO hundido, se dibuja girado de a 90°;
  los brazos empiezan en el borde del cuadrado central y no se pisan en diagonal).
- Se dibujan SIN suavizado y con escala ENTERA (`touch_icon_scale`). `TOUCH_ICON_FILL`: fracción del sprite que
  ocupa el botón.
- Los íconos del usuario (JPG en `Doc/art/touch/`) quedaron como `spr_touch_*_desc` (no le convencieron).
- Generadores: `Doc/arte/touch/touch_pixelart.py` (dibuja todos) y `make_gm_sprite.py` (crea el sprite de
  GameMaker y lo registra en el .yyp). Copias en `Doc/art/spr_touch_*`.

## Atajos de prueba (`scr_debug_shortcuts`)
- Solo con `DEBUG_SHORTCUTS` (true; `Release:` false). En el menú: **F4** o tocar **[ATAJOS]**.
- Lobby, presentación, partida, entretiempo, prueba del estadio, entretiempo con campeón, desempate ganado,
  podio, y podio con foto/Gaceta/votación. Cada uno: `go()` con las funciones normales del juego y `after()`
  en el Room Start siguiente (`debug_shortcuts_room_start`, encadenable con `debug_sc_after`).
- Completa con jugadores de RELLENO (`device_type "dummy"`, `lobby_is_dummy`) hasta `DEBUG_SC_PLAYERS`:
  no aprietan nada, en los shows ya votaron SKIP y en el podio votan como el host. `debug_sc_fake_block`
  inventa puntajes y estadísticas.
- Refactor: `match_final_show_begin()` (show del desempate ganado) lo usan la partida y el atajo.

## Pendiente
- Probar en el celular una partida completa solo con táctil (cierre de la Fase 9 → línea en `Memoria.txt`).
- Opcional: ajustar tamaños/posiciones con la prueba en el celular; vibración al apretar.
