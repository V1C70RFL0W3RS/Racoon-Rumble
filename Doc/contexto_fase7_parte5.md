# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_fase7_completa.md` + `plan_fase5_ragdoll_lobby_tv.md` (§5.3–5.5),
> **ADR-005 Shows como datos**, `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: Fase 7 COMPLETA — Parte 5 (registro de eventos, mejores momentos y show de entretiempo) HECHA y confirmada

Se trabaja en `.claude/worktrees/gifted-haibt-18fae0` (rama `claude/gifted-haibt-18fae0`); al cerrar cada
parte, commit y fast-forward de `main` (sin push). No se commitean `options/<plataforma>` ni
`tilesets/*/output_tileset.png` (los genera el IDE).

---

## Parte 7.5.1 — Registro de eventos y estadísticas (`scr_match_events`)
- `match_event(type, data)`: **único** punto por donde el juego avisa algo notable. Guarda el evento en
  `global.match.stats.log` (`{ type, data, time, score }`) y lo pasa a los **oyentes**
  (`global.match_listeners`; hoy las estadísticas; se suman con `match_events_listen(fn)`).
  Solo registra en `MATCH_STATE.PLAYING` (en el lobby no cuenta nada).
- `MATCH_EVENT`: `KILL {victim, killer, cause, weapon}`, `MULTI_KILL {killer, count}`, `SELF_KILL {victim, cause}`,
  `RAGDOLL {player}`, `FAKE_DEATH_WIN {winner}`, `ROUND_WIN {winner, duration}`, `ROUND_DRAW {duration}`,
  `LAST_STANDING_DEATH {victim, killer, cause}`.
- **Derivados** (solo los calcula `scr_match_events`): `MULTI_KILL` (2+ bajas en `MATCH_MULTI_KILL_MS`),
  `SELF_KILL` (sin asesino o él mismo), `FAKE_DEATH_WIN` (ganó habiéndose hecho el muerto esa ronda),
  `LAST_STANDING_DEATH` (era el último en pie y murió en la espera).
- `KILL_CAUSE`: `BULLET, CRUSH, FALL, STOMP, SPIKES`. `hit_source(cause, killer, weapon)` viaja
  `player_take_hit` → `player_die` (que emite `KILL`). Sin origen = caída sin culpable.
  - Balas: `source` guardado al nacer (`projectile_spawn`, con el nombre del arma).
  - Agarrables: `last_thrower` (se anota en `holdable_eject`); aplastar con caja = culpa de quien la lanzó.
  - Pisotón = el que pisa. Caída en ragdoll = culpa de quien lanzó las piezas.
- **Puntaje de espectáculo** (`match_event_score`, macros `MATCH_SCORE_*`): racha 100+n > caja 80 >
  último en pie 75 > muerto ganador 70 > pisotón 60 > se mató solo 45 > baja 30.
- **Estadísticas** `global.match.stats`: `block` y `total` (`MatchStats`: kills, deaths, self_kills, crushes,
  stomps, falls, multi_kills, ragdolls, fake_wins, last_deaths, round_wins, rounds, draws), `log`,
  `round_ragdoll`, `chain`. `match_stats_top(campo)` = quién tiene más (para los comentarios).
  Reinicio: `match_start` (partida), INTERMISSION → bloque nuevo, COUNTDOWN → PLAYING (ronda).

## Espera del último en pie (pedido del usuario)
- Al quedar uno solo vivo, no gana al instante: `MATCH_LAST_ALIVE_FRAMES` (3 s). Si muere en ese tiempo,
  **empate** (nadie suma) y evento `LAST_STANDING_DEATH`. `global.match.last_alive` (se reinicia por ronda).

## Parte 7.5.2 — Mejores momentos (`scr_highlights`, ADR-006)
- Búfer circular de `HL_RING` (16) superficies 320×180, una foto cada `HL_CAPTURE_EVERY` (6) frames, tomada
  en el Draw GUI de `obj_game_manager` (`highlights_update`), copiada OPACA (la application_surface tiene alfa).
  Con cada foto: vista de la cámara y posición de cada jugador (para el telestrador).
- Oyente del registro (`highlights_on_event`): puntaje ≥ `HL_MIN_SCORE` → copia del búfer (GPU→GPU) + `HL_AFTER`
  (8) fotos; un evento mejor mientras se arma mejora el mismo clip. Conversión a sprite de a una foto por
  frame; superficie perdida = clip descartado. Máximo `HL_MAX_CLIPS` (3), reemplaza al peor.
- Ciclo: `highlights_begin_round` (vacía el búfer), `highlights_end_block` (al entrar al entretiempo: completa
  el clip y libera el búfer), `highlights_clear` (bloque/partida nueva: `sprite_delete`).
- `highlight_clip_draw(clip, t, x, y, w, h)`: cámara lenta (`HL_PLAY_FRAMES`) + círculo rojo que late desde el
  momento del evento. `highlights_get_clips()` = de mejor a peor.

## Parte 7.5.3 — Show de entretiempo (`scr_show_intermission`)
- `INTERMISSION` ya no es un temporizador: `match_intermission_begin` crea `obj_show_director`
  (`instance_create_depth`, `SHOW_DIRECTOR_DEPTH`) con `show_intermission_create()`; al terminar,
  fundido desde negro + `match_intermission_end()` (otro bloque / desempate / ganador, con `match_leaders()`).
  Red de seguridad: sin director en `INTERMISSION`, se sigue igual. `MATCH_INTERMISSION_FRAMES` eliminado y
  la rama INTERMISSION de `match_draw_debug` también.
- Show: corte → estudio (Lalo/Gertrudis: apertura + resumen) → mejores momentos (`show_scene_replay`: clip en
  un recuadro 16:9 con telestrador y cartel REPETICION; las líneas del clip comparten `data` y la repetición no
  se reinicia) → pase al estadio → Rocco con la tabla (`show_scene_scores`: barras hasta la meta) → cierre.
- Resumen (`show_intermission_topics`): el de más bajas (o "quiet") + hasta `SHOW_SUMMARY_TOPICS` datos de color
  al azar entre crushes, stomps, fake_wins, last_deaths, self_kills, multi_kills, falls (claves = campos de MatchStats).
- Frase de cada clip (`show_clip_comment`): bullet, crush, stomp, thrown, multi, fake, last, fall, spikes,
  own_crate, self.
- Textos: `"intermission"` en `datafiles/tv_es.json` (variantes de listas de líneas). Marcas: {bloque}, {meta},
  {jugador}, {apodo}, {n}, {victima}, {arma}, {puntos}. `show_beats_from_lines` acepta tokens y data.
- `global.match.stats.block_num` = número de bloque.

## Pendiente
- Fase 8: el estadio con las pruebas animadas de puntaje reemplaza la tabla simple de Rocco; show final,
  podio, periódico y votación (hoy MATCH_OVER sigue con el texto de depuración).
- Arte propio para el estudio/repetición (hoy dibujado con primitivas), sonido de "repetición".
