# ADR-007: Multijugador por LAN (host autoritativo, el jugador remoto es un dispositivo)

## Estado
Aceptada (LAN, Parte 1)

## Contexto
Racoon Rumble se pensó primero local (ADR-001: "LAN y online como extensión de la capa de entrada"). El usuario
quiere probar ya con su celular Android contra la PC por la misma red Wi-Fi, y que cualquiera de los dos (PC o
celular) pueda abrir la partida. El juego tiene mucha física sensible (ragdoll de 3 puntos, rebotes, cajas
apilables), shows de TV por beats (ADR-005) y clips de mejores momentos (ADR-006).

## Alternativas consideradas
- **Lockstep determinista** (cada equipo simula todo con los mismos inputs): poco tráfico y casi sin código por
  objeto, pero exige que la física dé igual bit a bit en Windows x86 y Android ARM. `dsin`/`dcos`/`arctan2` pueden
  diferir entre plataformas y el ragdoll amplifica cualquier diferencia: la partida se desincroniza sin arreglo.
- **Mandar la imagen** (streaming de pantalla): demasiado pesado para Wi-Fi a 60 FPS y sin herramientas en GameMaker.
- **Host autoritativo (elegida)**: un solo equipo simula; los demás mandan input y dibujan lo que reciben.

## Decisión
- **El host simula el juego de siempre.** Puede ser PC o celular (mismo código).
- **Un jugador remoto es un dispositivo más** en `global.match.players_joined`: `device_type "net"`,
  `device_index` = clave `socket * NET_KEY_LOCALS + número local`. `get_player_input` lo resuelve como un teclado o
  un mando (`net_fill_input`); el lobby, el tubo, el sofá y los votos no saben que es remoto.
- **Unirse es igual que en local**: los jugadores del cliente aprietan el botón de unirse (`lobby_join_presses`) y
  el host los suma en `lobby_scan_join` (`net_host_scan_join`), así que en la casa salen por el tubo.
- **Un equipo puede traer varios jugadores** (p. ej. una PC cliente con teclado y mando).
- **El host es el primer jugador del equipo que abrió la partida** (`lobby_host_index`), aunque un remoto entre antes.
- **Transporte**: anuncio por **broadcast UDP** (`NET_PORT_DISCOVERY`, cada `NET_BEACON_MS`) + **IP a mano** si el
  router lo bloquea; mensajes importantes por **TCP** (`NET_PORT_TCP`) como JSON `{ t, ... }` en UN búfer de salida
  reutilizado. Latido cada segundo en los dos sentidos; `NET_TIMEOUT_MS` sin noticias = desconectado.
- El host conoce su propia IP **recibiendo su propio anuncio** (GameMaker no tiene una función para eso).
- **Partes siguientes** (plan): input del cliente por UDP a 60/s (lo mantenido + contador de pulsaciones, para no
  perder un "saltó"); foto del mundo a 30/s con objetos "marioneta" que solo corren su Draw (campos por objeto
  declarados una vez); efectos y sonidos como eventos cosméticos; cambio de room avisado por el host; shows con la
  misma semilla y "beat N empezó" (ADR-005); clips propios de cada equipo (ADR-006).

## Consecuencias
### Positivas
- Nunca hay desincronización: el estado lo decide uno solo.
- Casi todo el juego no cambia: el jugador remoto entra por el mismo camino que un mando.
- El mismo código sirve con el host en PC o en celular.

### Negativas / trade-offs aceptados
- El jugador del cliente siente el viaje de ida y vuelta (en LAN, unos 60-100 ms con interpolación). Predicción local:
  solo si molesta en la prueba.
- Hay que declarar qué variables de cada objeto viajan (Parte 2) y mantenerlo al agregar objetos.
- En el menú, si un cliente se va se borran sus jugadores; ya en la casa o en partida quedan marcados `left` (sin
  input) para no correr los índices de los demás.
- El broadcast puede no llegar (routers con aislamiento de clientes, adaptadores virtuales en Windows, Android que
  filtra broadcast): queda la IP a mano.

## Actualización — Parte 2 (input remoto y marionetas)
- Implementado como estaba planeado: input por UDP cada frame (contadores de pulsaciones), foto completa a 60/s,
  marionetas con el Draw de siempre y el Step cortado, efectos "hoja" y sonidos como cosméticos, shows con
  `net_show_beat` (la TV del lobby ya va igual en los dos equipos).
- **Cambio**: el host NO compara la IP del input con la de TCP (en Android no coincidían); usa la del paquete UDP.
- **Medido**: pérdida < 2 % y ~17 ms de ping en una red de casa. El cuello de botella era la CPU del celular con la
  VM: **en Android se compila con YYC**. El celular de host queda cerca del límite (cpu ~92 de 60): optimizar antes
  de sumar cosas pesadas.

## Actualización — Parte 3 (partida completa)
- **Shows con semilla**: en vez de mandar los textos ya armados (idea original del ADR-005), el host manda los datos
  de la partida y una semilla; el cliente arma el mismo show (`net_show_create`). Mucho menos tráfico y ningún
  formato nuevo, a cambio de que armar un show sea determinista dado (semilla, datos). Regla nueva: **un show no
  puede depender de estado propio de cada equipo** (bolsas globales locales, instancias): lo que use, en `global.match`.
- **El cliente nunca adelanta al host** en un show (`net_show_step`); el avance rápido también viaja.
- **Mejores momentos**: cada equipo graba su propia pantalla (cambia ADR-006: ya no es "solo la imagen del host").
  Los clips se alinean con los del host; si falta uno, hueco.
- `net_call`: llamadas fiables host → cliente para lo que no se ve en la foto del mundo.
- Desconectados: cuentan como relleno (no bloquean votos ni el arranque) y salen al volver a la casa.
