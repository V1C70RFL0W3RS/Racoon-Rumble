# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_fase7_parte5.md` + `plan_fase5_ragdoll_lobby_tv.md` (§6, Fase 8),
> **ADR-005 Shows como datos**, `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: Fase 8 — Partes 1 y 2 HECHAS (pruebas animadas del estadio, estadio decorado, avance rápido)

Rama de trabajo `claude/nostalgic-mcclintock-81c1bc` (worktree `.claude/worktrees/nostalgic-mcclintock-81c1bc`);
al cerrar cada parte, commit y fast-forward de `main` (sin push). No se commitean `options/<plataforma>` ni
`tilesets/*/output_tileset.png`.

---

## Pruebas del estadio (`scr_score_trials`) — reemplazan la tabla de Rocco
- **Interfaz común**: `score_trial_create(key)` arma un struct de datos con el puntaje ANTES del bloque
  (`global.match.stats.scores_before`, se guarda en `match_stats_reset_match` / `match_stats_begin_block`) y
  DESPUÉS (`global.match.scores`), la meta, `span` (= max(meta, puntaje más alto)), el orden de aparición
  (de menor a mayor) y los líderes (`match_leaders`, se llevan la corona).
- `score_trial_update(d, gain)`: el que le toca suma sus puntos de a uno (`per_point` frames por punto, entre
  `TRIAL_POINT_MIN/MAX`); foco `TRIAL_FOCUS_FRAMES`, espera `TRIAL_HOLD_FRAMES`; si no sumó, `TRIAL_NOTHING_FRAMES`.
  Sonidos opcionales por prueba: `sfx` (cada punto), `start_sfx`, `land_sfx`. Cada punto hace festejar al público
  (`tv_crowd_cheer`; al llegar a la meta, al máximo).
- `BeatScoreTrial(data)`: beat de la animación (con el cartel "JUGADOR N  +k  FALTAN x"). Las líneas de Rocco
  usan la escena `show_scene_trial` con el MISMO struct (no se reinicia entre líneas).
- `show_intermission_trial()` (en `scr_show_intermission`): Rocco abre → presenta la prueba → animación →
  líder/empate → qué sigue. Textos: `scores_*` de "intermission" y `"trials"` de `tv_es.json` (title, intro).
- **Catálogo** `score_trial_catalog()` (clave → draw, ground, sonidos) y **sorteo** `score_trial_next()` (bag
  shuffle en `global.match.trial_bag`, se vacía en `match_start`). Pool: `score_trial_pool()`.
- **Pruebas**: `tower` (Torre de basura, cajas, césped), `carts` (Carrera de carritos, estacionamiento del súper),
  `pizza` (Comer pizza, platos apilados, mesa con mantel, BURP del líder), `broom` (Lanzamiento de escoba, vuelo
  en parábola + banderita; cancha con una franja y un número por punto), `bins` (Tiro al contenedor, bolsas en
  un tubo transparente, piso de concreto). El Cohete de botella queda para la final (8.3).
- **Ayudantes** para no repetir: columnas (`score_trial_lane_w/x`, `score_trial_unit`, `score_trial_draw_floor_goal`)
  y filas (`score_trial_row_y`, `score_trial_track_x`, `score_trial_draw_field_goal`); pisos
  `score_trial_ground_*`; corona, reflector, etiqueta J1..J8. `show_draw_racoon(p, x, y, escala, frame)` en
  `scr_show` (mapache con color y gorro; lo usan la tarjeta, las pruebas y el podio).
- Agregar una prueba = una entrada en el catálogo + su función de dibujo + sus textos en `"trials"`.

## Estadio (`scr_tv`, sección ESTADIO)
- `tv_draw_stadium(f)`: cielo con estrellas, torres de luces con reflectores, 4 filas de gradas con ~180
  espectadores (`tv_draw_crowd_row`: cada uno sale de un HASH de fila y asiento — color, salto, brazos,
  cartel con el color de un competidor, bandera — sin azar ni memoria), flashes, cartel LED de publicidad
  (`tv_draw_ad_board`, textos en `"stadium_ads"` del JSON) y césped a franjas (`tv_draw_grass`, `tv_draw_shade`).
- `global.tv.cheer` (0..1) se calma solo (`TV_CHEER_DECAY`).

## Zona segura del diálogo
- `SHOW_SAFE_BOTTOM` (= `SHOW_DIALOG_Y - SHOW_NAMEPLATE_H` = y 120): todo lo importante de una escena va arriba
  (la placa con el nombre de quien habla tapa lo de abajo). De ahí salen `TRIAL_GROUND_Y` (110), el muro del
  estadio `TV_WALL_Y` (98), la tarima de Rocco y el recuadro de la repetición (`SHOW_REPLAY_*`, termina en 118).

## SKIP con avance rápido (`scr_show`)
- El runner tiene `ff_to` (beat hasta donde adelanta) y `ff`. `show_runner_skip`: antes de `ff_to` activa el
  avance rápido; después, salta al cierre como siempre. `show_runner_step` corre `SHOW_FF_SPEED` (8) ticks por
  frame, mudo (`gain` 0), con el efecto VHS (`show_draw_fast_forward`: líneas, bandas de ruido, "▶▶ x8").
- El entretiempo pone `ff_to` en el corte al estadio: 1.er SKIP adelanta hasta la prueba; los carteles bajan
  solos (obj_show_director) y un 2.º SKIP salta el resto. La música sube de tono durante el avance.
- La presentación no tiene `ff_to`: SKIP salta todo, igual que antes.

## Pendiente
- 8.3: show final (Cohete de botella, podio, botes de basura 4.º–8.º). 8.4: foto, periódico y votación.
- `match_start` desde MATCH_OVER no pone los puntajes en 0 (se arregla con la revancha en 8.4).
- Sonidos propios por prueba (hoy se reusan caja/whoosh/agarrar). Arte propio (hoy primitivas).
