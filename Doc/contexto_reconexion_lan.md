# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + ADR-007 (red LAN), `contexto_lan_parte3.md`, `contexto_mando.md`,
> `guia_documentacion_tecnica.md` y el Manual de Optimización.

## Estado: Reconexión LAN + íconos de estado — HECHO y CONFIRMADO (18 nov 2026, rama `claude/reconexion-lan`, pasada a `main`)

Worktree `.claude/worktrees/reconexion-lan` (abrir ese `.yyp`; Recargar, nunca Guardar). Objetivo: un equipo
cliente que pierde el Wi-Fi, o cierra el juego, vuelve a SU lugar (mismo mapache, color, gorro y puntos).
`NET_VERSION` 8 → 9 (PC y celular tienen que tener la misma compilación).

## Cómo funciona
1. **El pase** (`net_load_pass`): cada equipo inventa un código al azar la primera vez y lo guarda en
   `red.ini` (`NET_PASS_FILE`), así sobrevive a cerrar el juego. Viaja en cada `join` (`net_client_send_join`) y el
   host lo anota en el jugador (`net_pass`, en `net_host_scan_join`).
2. **El host devuelve el lugar** (`net_host_try_rejoin`): un `join` con un pase y número local que coinciden con un
   jugador marcado `left` → se le cambia la clave (socket nuevo), se le saca `left` y se le contesta `joined`. Funciona en
   la casa y en partida (no espera a `lobby_scan_join`). En el menú no hace falta: ahí un corte borra al jugador y
   vuelve a unirse normal.
   - Si el equipo vuelve ANTES de que el host note el corte (su conexión vieja todavía "vive"), el pedido espera en
     `rejoin_wait` (`net_host_rejoin_step`) hasta que se suelte; si pasan `NET_REJOIN_WAIT_MS`, entra como nuevo.
3. **El cliente reintenta solo** (`net_client_dropped` / `net_client_reconnect_step`): si la conexión se corta sin
   querer (6 s sin noticias, o el socket se cierra), NO vuelve al menú: se queda en la room con todo quieto y el cartel
   "RECONECTANDO..." (`net_draw_reconnecting`), intenta cada `NET_RECONNECT_EVERY_MS` durante `NET_RECONNECT_MS` y se
   puede cancelar ([ CANCELAR ], B, Esc o atrás). Al volver, `net_client_rejoin` pide el lugar de cada jugador local.
4. **Si cerró el juego**: al abrirlo y unirse a la misma partida, el cliente cae en la room del host (como siempre);
   un cartel dice "Tocá / A para volver a tu lugar", y ese `join` lleva el mismo pase (el del archivo).
5. Al conectarse alguien con la partida empezada, el host le manda primero los datos de la partida
   (`net_host_send_match`) y después la room.

6. **Ícono de estado sobre la cabeza** (`player_draw_status_icon`, `spr_status_icons` 15×15, origen al centro):
   cuadro 0 = mando desconectado, cuadro 1 = se cortó la conexión LAN. Titila suave (`STATUS_ICON_*`) para que se
   entienda que se lo está esperando. Lo decide `lobby_player_status` (enum `PLAYER_STATUS`; la conexión manda sobre el
   mando), y el mismo estado arma el aviso de arriba (`ui_draw_player_status`, antes `ui_draw_pad_lost`):
   "J3 (Azul): se cortó la conexión, esperando que vuelva". El host manda la marca `cut` en la lista de jugadores y el
   cliente la guarda como `conn_lost` (NO como `left`: el cliente no compacta su copia de la lista).
   - Arte: `Doc/arte/estado/estado_pixelart.py` (dibuja los PNG) + `Doc/arte/touch/make_gm_sprite.py` (crea el sprite
     y lo registra en el .yyp). Copia en `Doc/art/spr_status_icons_strip2.png`. Primero se probó una tachadura en
     diagonal: a 15 px tapaba el dibujo; quedó una X roja chica en la esquina.

## Bugs encontrados y resueltos
1. **Síntoma:** al volver la conexión (o reconectarse), el ícono de Wi-Fi tachado no se iba.
   **Causa real:** GameMaker REUTILIZA los números de socket: la conexión nueva del celular recibía el mismo número
   que la vieja (que el host había soltado). `net_host_try_rejoin` lo tomaba como "pidió dos veces" (mismo socket),
   contestaba `joined` pero nunca le sacaba la marca `left`.
   **Fix:** si el jugador está marcado `left`, se le devuelve el lugar siempre, sin mirar el número de socket; solo
   se espera ("wait") si NO está marcado y la conexión es otra. Además `get_player_input` devuelve input vacío para un
   jugador `left` (otro equipo con el socket reutilizado tendría su misma clave y le "manejaría" el mapache).

## Decisiones
- **Pase guardado en archivo** y no la IP (en el celular cambia al volver al Wi-Fi) ni el socket (cambia siempre).
- **El cliente reintenta en vez de volver al menú**: si el corte fue corto, vuelve sin que nadie toque nada y sin
  perder la room ni el show en el que estaba (el host le reenvía en qué beat va cada show).
- Si el que se cae es **el host**, no hay reconexión: el host es el único que tiene el juego "de verdad". Migrar el
  host a otro equipo es muy complejo para lo que aporta.
- El lugar se guarda **hasta volver a la casa o empezar la partida desde la casa** (`lobby_remove_left`): después,
  quien llega se une como nuevo.

## Pendiente / limitaciones conocidas
- El usuario nota mucho ping por Wi-Fi: medir (`net_draw_debug`) y ver ajustes (siguiente tema).
- Si un equipo vuelve a mitad de un show al que no vio empezar (p. ej. cerró el juego), ve estática hasta que el show
  termina (no tiene la semilla). Con el reintento automático no pasa: sigue en la misma room y con su show.
- Mientras alguien está cortado, otro puede ocupar su lugar libre en la casa; al volver puede quedar uno más que el
  máximo (raro; no se bloquea).
- Dos copias del juego en la MISMA PC comparten `red.ini` (mismo pase): la segunda tarda `NET_REJOIN_WAIT_MS` en unirse.
- (Heredado) Predicción local del propio jugador; online.

## Verificaciones (PC host + celular cliente; el usuario confirmó: "si funciona")
1. Casa: apagar el Wi-Fi del celular unos segundos → "RECONECTANDO..." → prenderlo → vuelve solo, mismo mapache y color.
2. Partida: lo mismo en medio de una ronda; los puntos se conservan.
3. Durante un show (presentación / entretiempo): cortar y volver; el show sigue en el celular.
4. Cerrar el juego del celular en partida y volver a abrirlo → Unirse → misma partida → tocar → vuelve a su lugar.
5. [ CANCELAR ] mientras reconecta → menú de búsqueda.
6. Cerrar el juego en la PC host → el celular reintenta y a los 60 s vuelve al menú con el motivo.
7. Unirse normal (sin cortes) sigue igual; dos jugadores en el mismo celular/PC cliente vuelven los dos.
8. Íconos: desconectar un mando → mandito con X sobre su cabeza (titila) + aviso arriba; cortar el Wi-Fi del
   celular → Wi-Fi con X sobre su mapache en la PC host (y en otros clientes) + "se cortó la conexión". Al volver,
   desaparecen.

## Configuración relevante en el editor
- Sprite nuevo `spr_status_icons` (carpeta UI), creado por script y registrado en el .yyp: al abrir el proyecto,
  Recargar. Sin eventos nuevos.
