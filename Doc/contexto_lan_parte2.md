# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + `contexto_lan_parte1.md` + **ADR-007 Red LAN**, `guia_documentacion_tecnica.md` y el Manual.

## Estado: LAN Parte 2 HECHA y confirmada (se juega en la casa entre PC y celular, en las dos direcciones)

## Input remoto (`scr_net_sync`)
- El cliente manda por UDP (`NET_PORT_UDP` 6511) CADA FRAME lo que aprieta cada jugador de su equipo
  (`net_client_send_input`): `move_x`, lo mantenido en bits y los botones "apretado" como CONTADORES
  (`NET_PRESS_NAMES`): si se pierde un paquete, el siguiente trae el contador cambiado.
- El host (`net_host_read_input`) guarda lo último por clave; en el Begin Step (`net_host_tick_inputs`) calcula
  "apretado este frame" UNA vez; `net_fill_input` lo entrega a `get_player_input` (dispositivo "net").
- `input_read_device(type, index)` separa la lectura de un dispositivo de `get_player_input`.
- **Bug resuelto**: el host aceptaba input solo si la IP UDP == la de TCP; en Android no coincidían
  ("::ffff:..."). Ahora la foto se manda a la IP y puerto del propio paquete UDP.

## Foto del mundo y marionetas
- Host, End Step (Step_2 de obj_game_manager): cada `NET_SNAPSHOT_FRAMES` (1 = 60/s) una foto COMPLETA de
  `net_sync_roots()` (obj_player, obj_holdable y sus hijos, obj_projectile, obj_lobby_controller) con los campos
  de `net_sync_fields(obj)` (tipos F/A interpolados, f, i, b, a asset, r instancia, j JSON). Id = `real(id)` del host.
- Cliente: crea/actualiza MARIONETAS (mismos objetos, `instance_create_depth` con los valores en el struct); su Step
  no corre (`if (net_is_client()) exit;` en obj_player, obj_holdable, obj_weapon, obj_corpse_piece x2,
  obj_projectile; y en obj_item_spawner, obj_lobby_controller, obj_lobby_tube). Lo que no vino en la foto se borra
  (también lo que traía la room). Posición/ángulo se interpolan en `NET_INTERP_FRAMES` (3).
- El JSON (equipo puesto) se convierte solo si cambió (`net_json_<campo>` en la marioneta).
- El cliente sigue la room del host (mensaje TCP `room`) y no crea jugadores en su Room Start.
- Copia de `players_joined` en el cliente (mensaje `players`, con `max`): color y gorro para los Draw.

## Efectos y sonidos
- Las funciones "hoja" de `scr_fx` (humo, chispas, fogonazo, humo de cañón, casquillo, pelo, pedazos) y
  `audio_play_sfx` se anotan en el host (`net_cosmetic`) y viajan con la foto; el cliente llama a la misma función.
- `audio_play_sfx(..., _net = false)`: sonidos que cada equipo hace por su cuenta (shows, pruebas del estadio).

## Shows de TV (ADR-005)
- `net_show_beat(tag, runner, extra)` (host, avisa si cambió el beat), `net_show_target(tag)` y `net_show_follow`
  (cliente). La TV del lobby: el host elige la charla (`show_lobby_next(_chat)`, `runner.chat`) y el beat.

## Rendimiento (medido)
- Línea amarilla de diagnóstico (`net_draw_debug`, solo `DEBUG_SHORTCUTS`): fps, cpu (`fps_real`), ping, paquetes.
- Ping en LAN: ~17 ms (el host devuelve en la foto la hora del último input de cada cliente).
- **Android: compilar en YYC** (no VM). En VM el celular iba a ~44 FPS; en YYC, ~59-60 de host (cpu ~92: poco margen).
- Investigación (Gambetta, Gaffer on Games): queda como mejora la PREDICCIÓN LOCAL del propio jugador si los controles
  se sienten tardíos, y el low-latency Wi-Fi lock de Android (necesita extensión).

## Pendiente (Parte 3)
- Ropero / PC del host: el menú de color y gorro solo se ve en el equipo host.
- Zoom a la TV, shows de presentación y entretiempo, cuenta regresiva de ronda, puntajes, podio y votación en el cliente.
- Desconexiones a mitad de partida.
