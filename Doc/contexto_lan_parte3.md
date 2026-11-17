# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_lan_parte1.md` + `contexto_lan_parte2.md` + **ADR-007 Red LAN**,
> ADR-005 (shows), ADR-006 (mejores momentos), `guia_documentacion_tecnica.md` y el Manual.

## Estado: LAN COMPLETA (Parte 3 confirmada): una partida entera PC ↔ celular, de la casa al podio

## Shows iguales en los dos equipos (`net_show_create`, scr_net)
- El host elige una SEMILLA, manda antes los datos de la partida (`net_host_send_match`: todo `global.match` menos
  `players_joined`, `lobby_settings` y el registro de eventos, + `hl_clips`) y la semilla (`{ t: "show", tag, seed }`),
  y arma el show con ella. El cliente arma el MISMO show con la misma semilla y datos (`net_client_show_started`,
  un case por show: "intro", "intermission", "final"; "gaceta" la arma el podio).
- `obj_show_director` tiene `net_tag`; en el cliente es una marioneta (raíz de la foto: `skip_votes`, `hand_shake`)
  que toma `net_show_runner(tag)` y sigue al host con `net_show_step`: alcanza su beat, copia el AVANCE RÁPIDO (ff)
  y NUNCA pasa de beat antes que el host (si no, se comía beats cortos: la estática de corte).
- `net_show_beat(tag, runner, extra)` avisa beat, extra y ff. Tag "" = show sin red (no avisa).
- La TV del lobby usa lo mismo (charla elegida por el host en `extra`).

## Casa
- `lobby_begin_intro` usa `net_show_create("intro", ...)`; el cliente lo llama al llegar la semilla (zoom de cámara incluido).
- `obj_lobby_controller` (fase, cuenta) e interactuables (`users`, tipo "R") van en la foto; el jugador lleva
  `using`, `menu_cursor`, `seat`: el cliente ve su menú del ropero / PC y el sofá.
- La lista de jugadores ("players") lleva apodo y TODOS los ajustes del host.

## Partida
- La cabecera de la foto lleva `state`, `timer`, `winner`: cuenta regresiva y "Gana J…" en el cliente. El cliente NO
  corre `match_update` (obj_game_manager Step).
- `net_call(fn, args)`: el cliente hace la misma llamada (TCP, en orden). Usada por los mejores momentos
  (`highlights_begin_round/end_block/clear`, y cada evento vía `net_on_match_event` → `highlights_on_event`) y por
  `screen_fade_from_black`.
- MEJORES MOMENTOS: cada equipo graba SU pantalla. `highlights_align_to_host(eventos)` deja los clips en el mismo
  orden y cantidad que el host (un clip no grabado = hueco gris en `highlight_clip_draw`).

## Podio
- `obj_podium_controller` va en la foto (fase, flash, paper_t, continue_timer, votes, vote_timer). En el cliente su
  Step solo arma La Gaceta con la semilla del host ("gaceta") y SU foto (Post Draw la saca aunque llegue tarde).
- **Bug resuelto**: el cliente borraba el podio de la room DESPUÉS de crear la marioneta y su Clean Up volvía a prender
  el dibujo normal (sin efecto de TV). Ahora `net_client_read_snapshot` borra primero lo que trae la room.

## Desconexiones
- `lobby_is_dummy` también es true para un jugador `left` (vota SKIP y en el podio como el host).
- `lobby_count_present` (la casa no espera a los desconectados); `lobby_remove_left` al volver a la casa.

## Otros
- `NET_VERSION` 7. Con YYC, si falla con `kVARID_global____struct___N`: **Clean** (Ctrl+F7) y compilar de nuevo.
- `audio_play_sfx(..., _net)`: false en los sonidos de los shows (cada equipo los hace solo).

## Pendiente / mejoras
- Predicción local del propio jugador (si los controles se sienten tardíos).
- Celular de host con poco margen de CPU (~92 de 60 en YYC).
- Online (fuera de la LAN): misma capa, falta NAT/relay.
