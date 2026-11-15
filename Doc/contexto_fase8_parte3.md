# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_fase8_partes1_2.md` + `plan_fase5_ragdoll_lobby_tv.md` (§6),
> **ADR-005 Shows como datos**, `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: Fase 8 — Parte 3 HECHA y confirmada (final de la partida: podio JUGABLE + votación)

Rama `claude/nostalgic-mcclintock-81c1bc` (worktree `.claude/worktrees/nostalgic-mcclintock-81c1bc`); commit y
fast-forward de `main` al cerrar (sin push). No se commitean `options/<plataforma>` ni `tilesets/*/output_tileset.png`.

---

## Decisiones del usuario (cambian el plan §6.2-6.3)
- **Sin prueba final** (el Cohete de botella se quitó: no aportaba). Quedan 5 pruebas para los entretiempos.
- **El podio es una ROOM JUGABLE**, no una escena de TV. El campeón tiene el trofeo en la mano y todos lo pueden
  agarrar y tirar.
- **El programa no se apaga para volver a prenderse**: si alguien gana en el entretiempo, ese mismo show sigue con
  el pase al podio.
- **Para terminar, el host aprieta Enter/Start** → votación Revancha / Volver a la casa (mayoría; empate = host).
- La foto y la portada de La Gaceta de Trash City quedan **opcionales** (si se hacen, van después del Enter del host).

## Flujo
- Entretiempo con campeón (`match_champion()` ≥ 0): `show_intermission_create` agrega `show_final_beats_to_podium()`
  (Rocco + compañía, "to_podium" en `tv_es.json`) antes del cierre → `match_intermission_end` → `match_over_begin()`.
- Campeón por DESEMPATE (en un mapa): `ROUND_OVER` pasa a `MATCH_OVER` y crea un show corto `show_final_create()`
  (cortina, "tiebreak_win", pase al podio) → `match_over_begin()`.
- `match_over_begin()`: estado `MATCH_OVER`, fundido y `room_goto(rm_podium)`.
- Votación → `match_start()` (revancha: puntajes en 0, misma configuración) o `match_return_to_lobby()` (estado
  `LOBBY`, mismos jugadores, vuelven por el tubo).

## Podio (`rm_podium`, `obj_podium_controller`, `scr_podium`)
- Room de **320×180** (como la vista y la TV), cámara fija (`CAMERA_FIXED_ROOMS`). Tiles de colisión de 16 px:
  paredes en x 0-32 y 288-320, piso en y 160, escalones 1.º x 144-176 (y 112), 2.º x 176-224 (y 128), 3.º x 96-144
  (y 144). **Coinciden** con `podium_step_x/w/top`. OJO: si la room está abierta en el IDE, éste puede volver a
  activarle "Inherit Room Settings" (pasa a 1280×720); `podium_check_room()` lo avisa por consola.
- `match_final_ranking()`: ranking de competición (empatados comparten puesto; el campeón va solo arriba).
  `podium_spawn_players`: cada uno en su lugar (4.º-8.º en botes de basura a los costados) y el trofeo en la mano
  del campeón (`obj_trophy`, hijo de `obj_holdable`, `spr_trophy` 13×14; copia en `Doc/art/spr_trophy.png`).
- Dibujo: el estadio de la TV 1:1 (`tv_draw_stadium`), cartones "CAMPEON" en la tribuna, cancha en perspectiva,
  pancarta de tela que flamea atada a dos postes (anillas, banderines, trofeos, nombre y apodo), postes con volumen,
  UNA sombra bajo el podio, escalones con cara de arriba (#N, trofeo en el 1.º), botes en Draw End (delante de los
  jugadores), confeti con partículas (UN emisor por color: un emisor tiene un solo flujo).
- **"En la TV"** (prueba, `PODIUM_ON_TV`): `tv_present_world()` en el Post Draw (evento 77) muestra la
  application_surface con los agregados del canal y el CRT (`application_surface_draw_enable(false)` en Create,
  `true` en Clean Up). `tv_draw` ahora usa `tv_draw_surface` (CRT sobre cualquier superficie).
- Fases `PODIUM_PHASE.PLAY → VOTE → DONE`. `podium_locked()` congela a los jugadores al votar (obj_player).
  Votar: izquierda/derecha con un toque; con todos votados, cuenta de 3 s.
- Input nuevo: `start_pressed` (Enter sin Alt / Start del mando).

## TV y estadio
- `show_draw_racoon(p, x, y, escala, frame, brazo)`: ahora con el BRAZO (tabla de hombros del juego); cada prueba
  le da una pose (manija, salto, tiro, comer).
- Escenario de Rocco: cara de arriba + atril recto tan ancho como el busto + frente que baja hasta el piso
  (`show_draw_stage_top/front`, `show_draw_lectern`, `SHOW_STAGE_W`, `SHOW_LECTERN_*`).
- **Piso en perspectiva** reutilizable: `tv_draw_floor_perspective(y0, col_a, col_b, línea)` y `tv_draw_lawn`
  (estadio, podio y pisos de las pruebas: césped, estacionamiento, concreto; la escoba sin líneas que convergen).
- Cancha más alta (`TV_WALL_Y` 84, gradas desde `TV_STAND_TOP` 44): los mapaches de las pruebas quedan DENTRO del
  césped, con sombra (`score_trial_draw_shadow`).
- Público: especies (mapache con antifaz, ratón, gaviota, zarigüeya), 5 pelajes, 8 remeras (con raya), gorras, ojos
  en las filas de adelante, manos de espuma (`tv_draw_crowd_row`, `tv_draw_fan_head`), todo por hash.

## Textos (`datafiles/tv_es.json`)
- Más variantes en TODO (noticias, presentación, entretiempo, repeticiones, pruebas, final, cartel LED, lobby).
- `intro.open` e `intro.close` ahora son VARIANTES (listas de listas de líneas), como el resto.
- Sección `"final"`: `tiebreak_win`, `to_podium`. Solo caracteres Latin-1.

## Pendiente
- Opcional: foto + portada de La Gaceta de Trash City entre el Enter del host y la votación.
- Sonidos propios (pruebas, trofeo, confeti, votación); arte propio (hoy primitivas).
- Revisar en celular el costo del público (~180 espectadores con 6-10 primitivas c/u) y del CRT a pantalla completa.
