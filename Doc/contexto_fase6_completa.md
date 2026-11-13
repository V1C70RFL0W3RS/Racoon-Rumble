# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_fase5_parte1/2/3_completa.md` + `plan_fase5_ragdoll_lobby_tv.md`, los ADR,
> `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: Fase 6 (La Casa de los Fans — lobby) — Partes 1, 2 y 3 COMPLETAS (confirmadas por el usuario)

## Forma de trabajo (actualizada)
Se trabaja en la copia `.claude/worktrees/racoon-rumble-ragdoll-lobby-64b529` (rama
`claude/racoon-rumble-ragdoll-lobby-64b529`). Al cerrar cada parte: commit en la rama y fast-forward de `main`
en la carpeta principal (sin push a GitHub). Los archivos que el IDE genera solo (`options/<plataforma>`,
`tilesets/*/output_tileset.png`) no se commitean.

---

## Parte 6.1 — Interactables multiusuario + ropero
- `obj_interactable`: `users` (lista), `max_users`, `use_slot`, `menu`, `menu_title`, `seats`, `seat_facing`,
  `use_hint`. Draw GUI común (`interact_draw_gui`): menú de cada usuario sobre su cabeza + aviso.
- **Bug encontrado**: `obj_lobby_pc/Draw_64.gml` estaba vacío desde la Parte 9 de la Fase 4 → los menús nunca se veían.
- El **cursor** del menú es de cada jugador (`menu_cursor`, `menu_cursor_create/reset`). `MENU_CTX_USER` = el contexto
  de la opción es quien la usa. `"{jugador}"` en el título se reemplaza.
- `obj_wardrobe` (ropero, `spr_wardrobe` 24×40, cerrado/abierto): color y gorro, todos a la vez.
- `obj_lobby_pc` = solo PC del host (sin `pc_slot`).

## Parte 6.2 — Tubo de llegada
- `obj_lobby_tube` (`spr_lobby_tube` 40×40, origen en la boca): escupe a los jugadores **en ragdoll**, de a uno
  (`LOBBY_TUBE_INTERVAL`). El tramo vertical se repite hasta el techo (Draw). Espejar en el editor = escupe a la izquierda.
- `scr_lobby`: `lobby_tube_enqueue`, `lobby_tube_launch`. `lobby_scan_join` devuelve los `player_index` nuevos.
- `obj_game_manager` Room Start: si hay tubo, todos llegan por él; si no, spawn points.
- Unirse ya en el lobby funciona (sale por el tubo).

## Parte 6.3 — Sofá y arranque
- `obj_sofa` (`spr_sofa`: brazo / asiento / brazo, 16×24): tantos asientos como `lobby_get_max_players()`; se rearma
  si el host lo cambia (`sofa_set_seats`). C = sentarse, saltar = pararse.
- Asientos genéricos en `scr_interact` (`interact_free_seat_near`, `interact_seat_taken`, `player_seat_update`);
  estado `PLAYER_STATE.SEATED` (sprite de agachado, PLACEHOLDER).
- Arranque: `lobby_everyone_seated()` (todos los unidos sentados y ≥ `LOBBY_MIN_PLAYERS` = 2) → cuenta de 3 s con la
  sala oscureciéndose → `match_start_from_lobby()`. Si alguien se levanta, se cancela. ENTER solo con `DEBUG_TOOLS`.
- `lobby_respawn_dead()`: muerto en el lobby → vuelve por el tubo a los 2 s.

## Pendiente
- Sprite de mapache sentado. Sonido del tubo (`snd_tube_plop`, hoy suena el bombeo de la escopeta).
- Decoración de la sala (pared, banderines, foto del campeón XIV, lámpara, nevera): con los niveles al final.
- Zoom a la TV al arrancar → Fase 7.

## Siguiente paso: Fase 7 — Trash TV (motor de transmisión). Parte 7.1: la TV.
