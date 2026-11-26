# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Menús — Parte M3 (pausa y volver al menú) COMPLETA (25 nov 2026), falta la prueba a mano del usuario
Plan: `plan_implementacion_menus_M3.md` (con Rulings). Diseño: `plan_menus.md` §6.6, `ADR-008`.
Commits: `e4728b6` (pausa) · `82bc243` (arreglos de la revisión). Rama `claude/read-instructions-context-22082c`, sin pasar a `main`.

## Estructura nueva
- `scr_pause` (lo creó Claude copiando el `.yy` de `scr_text`): `global.pause` = `{ mode, owner, frozen, menu, age }`
  o `undefined`; lo maneja `obj_game_manager` (Step: `pause_step`; Draw GUI End: `pause_draw`).
  - Abre: Esc, Start (mando), atrás (solo celular), ⏸ táctil arriba al centro. Cierra: Continuar, volver en la primera
    pantalla, o Start del mismo mando. Se pausa en `rm_lobby`, `rm_intermission` y `rm_map_*` (no en menú ni podio).
  - **Local:** `instance_deactivate_all(true)` + `audio_pause_all()`; `match_update`, `tv_update` y `highlights_update`
    se saltan con `pause_is_frozen()`.
  - **LAN:** no congela; los controles de este equipo no aprietan nada (`input_read_device`, `input_join_presses`,
    `gamepad_rebind_lost`). Host: "Cerrar la sala" → `net_call(pause_remote_host_closed)` y a los 10 frames cierra la
    red; los clientes vuelven al menú principal con "El host cerró la partida". Cliente: "Salir de la sala".
  - Volver al menú con confirmación Sí / No: reactiva todo, corta el audio, cierra la red, `global.match = {}`,
    `lobby_reset()`, `room_goto(rm_menu)`.
  - Arte provisional: carta de ajuste (7 barras; 35 % en LAN) + oscurecido + botones del motor; "Volvemos enseguida" /
    "La partida sigue" y "Pausó: Jugador N".
- `scr_player_input`: los `input_menu_*` aceptan `_dev = [tipo, índice]` (solo maneja quien pausó); `ui_menu.owner`.

## Bugs encontrados y resueltos (revisión)
- Mando del dueño desconectado = pausa trabada → `pause_release_lost_owner` (cualquiera la maneja).
- El botón de "Continuar" llegaba al juego el mismo frame (saltar / votar SKIP) → `global.pause_hold` bloquea ese frame.
- En LAN, con la pausa abierta, Espacio / A / un toque unían a un jugador nuevo → `input_join_presses` y
  `gamepad_rebind_lost` respetan la pausa.

## Pendiente, no bloqueante (minors de la revisión)
- El aviso "mando desconectado" desaparece mientras la pausa está abierta. El ⏸ solo lee el primer dedo. Con dueño
  táctil, tocar arriba al centro cierra la pausa. En el cliente no sale "Pausó: Jugador N". El cartel RECONECTANDO queda
  debajo de la pausa. El tiempo de ronda cuenta la pausa. La cámara también se congela (sin efecto).
- Arte final (mano del mapache con control remoto, color del jugador): M4.

## Verificaciones
- `SELFTEST: 70 OK, 0 FALLAS`; humo sin errores; teclas simuladas: F4 → casa, Esc (pausa), Volver al menú → Sí → menú.
- **Falta (usuario):** lista a mano de `plan_implementacion_menus_M3.md` (dos jugadores, mando, F9, LAN, jugar otra
  partida después de volver al menú y ver que la cámara sigue a los jugadores).

## Siguiente paso: M4 — Estilo TCTV (tele, Trash City de noche, botones de pixel art, mano con control remoto, Créditos)
