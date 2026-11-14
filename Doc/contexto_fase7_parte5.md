# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_fase7_completa.md` + `plan_fase5_ragdoll_lobby_tv.md` (§5.3–5.5),
> **ADR-005 Shows como datos**, `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: Fase 7, Parte 5 — Parte 1 (registro de eventos) HECHA y confirmada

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

## Pendiente de esta parte
- Parte 7.5.2: mejores momentos por clips de superficies (ADR-006).
- Parte 7.5.3: show de entretiempo (estudio, comentarios por estadísticas, clips, pase al estadio).
- `match_draw_debug` muestra (TEMPORAL) las estadísticas del bloque en INTERMISSION.
