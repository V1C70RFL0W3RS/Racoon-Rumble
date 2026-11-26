# Perfiles P5: Elegir perfil en la casa, nombres y LAN — Plan de implementación

> Ejecución nativa con autopruebas y capturas de la ventana (`RR_SMOKE_SCREEN=house_pick`). Revisión independiente al
> final. Diseño: `plan_perfiles.md` §6.2 y §6.3 (casa, LAN).

**Meta:** que en la casa cada jugador sea alguien: el primero de cada equipo entra con el perfil activo; los demás
eligen sobre su cabeza un perfil libre, "Invitado" o "+ Nuevo"; su nombre se ve en la casa, en los shows y en el
podio; en LAN el cliente manda su perfil al host.

## Decisiones
- **Datos del jugador** (`players_joined[i]`): `profile_id` (solo para jugadores de ESTE dispositivo; -1 = invitado),
  `name` y `title` (para mostrar; viajan por la red), `owned_hats` (IDs; solo jugadores remotos, lo manda su equipo).
- **`lobby_set_profile(i, info)`** (scr_lobby_profiles, host o local): `info = { profile_id, name, title, color, hat,
  hats }`. Pone el color si está libre (si no, se queda con el que tiene), el gorro si lo tiene (si no, sin gorro),
  el nombre y el título; avisa a la red y le cambia el gorro puesto si ya está en la casa. `info` de un perfil local
  sale de `profile_player_info(perfil)`; invitado = `profile_guest_info()`.
- **Nombre visible** `player_display_name(i)`: el del perfil, o "INVITADO N". Reemplaza "Jugador N" en
  `show_player_tokens` y "JUGADOR N" en el podio; en la casa se dibuja sobre cada mapache.
- **El ropero guarda en el perfil:** `lobby_set_color` / `lobby_set_hat` de un jugador con perfil local actualizan
  `perfil.color` / `perfil.hat` y guardan. El cliente LAN lo hace al recibir la lista del host
  (`net_client_sync_profiles`): si el color o el gorro de uno de sus jugadores cambió, lo guarda en su perfil.
- **Selector sobre la cabeza** (`global.house_pick`: uno por dispositivo de este equipo que se unió y todavía elige):
  - Al unirse: si ningún jugador de este equipo tiene el perfil activo, entra con él sin preguntar. Si no, se abre el
    selector con los perfiles que ningún jugador de este equipo usa + "Invitado" + "+ Nuevo" (si hay lugar).
  - Mientras elige el jugador ya está (como invitado) pero quieto: su input de juego llega vacío (en local/host en el
    Step de obj_player; en el cliente, lo que manda al host). ◀ ▶ elige, **Saltar** confirma. Se dibuja
    `◀ NOMBRE ▶` sobre su cabeza con la ayuda abajo.
  - "+ Nuevo": se abre el teclado de P3 en un menú de la casa (`global.house_menu`, `owner` = ese dispositivo) encima
    de la casa; los demás siguen jugando. Uno a la vez: si está ocupado, "+ Nuevo" dice "(espera)". OK crea el
    perfil y lo aplica; Cancelar vuelve al selector.
  - Se corre en el Step de obj_lobby_controller ANTES de la salida del cliente (el cliente también elige).
- **LAN:** cliente → host `{ t: "profile", local, name, title, color, hat, hats }` al elegir (y al volver a unirse con
  perfil). El host lo aplica con `lobby_set_profile` (sin `profile_id`) y lo reparte en `players` (`name`, `title`).
  El cliente recuerda el perfil de cada jugador local en `local_players[i].profile_id`. `NET_VERSION` 11.

## Tareas
1. **Perfil en el jugador y nombres.** Pruebas: `test_player_display_name`, `test_lobby_set_profile_local`,
   `test_lobby_set_profile_color_taken`, `test_lobby_set_profile_hat_not_owned`, `test_lobby_set_profile_guest`,
   `test_wardrobe_saves_profile`, `test_show_tokens_use_name`.
2. **Selector y + Nuevo.** Pruebas: `test_house_pick_options`, `test_house_join_auto_active`,
   `test_house_pick_confirm`, `test_house_pick_new_keyboard`, `test_house_pick_blocks_input`. Captura de la casa.
3. **LAN.** Pruebas: `test_net_profile_apply` (el host aplica lo que manda el cliente: nombre, título, gorros
   propios, sin `profile_id`), `test_client_sync_profiles` (el cliente guarda color y gorro que cambiaron).
4. Revisión independiente, arreglos, contexto, Memoria, commit.
