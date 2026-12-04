# Contexto: jugadores con el mismo nombre (3 dic 2026)

## Cómo estaba
- **Misma PC**: no se pueden repetir nombres de perfil (`profile_name_error` → `profile.err_taken`, al crear y al
  renombrar; autopruebas "nombre: ocupado" y "perfil nuevo: nombre repetido = error").
- **Misma PC**: J2 no puede tomar el perfil de J1: `house_pick_options` saca los perfiles que usa otro jugador
  de este equipo, y al unirse solo se entra con el perfil activo si está libre.
- **LAN**: cada equipo controla solo sus nombres. Dos equipos con un "BRYAN" cada uno daban dos "BRYAN" en las
  plaquitas de la ronda, el cartel del ganador, el podio, las recompensas y los shows.

## Qué se hizo (opción A, elegida por el usuario)
- `player_display_name` (scr_lobby_profiles): si un jugador anterior en `players_joined` se llama igual, se
  muestra con número: "BRYAN (2)", "BRYAN (3)" (texto `lobby.name_dup` en ui_es.json). Los invitados no cambian.
- DECISIÓN: solo al mostrar. El nombre del perfil y lo que viaja por la red no cambian; todos los equipos ven
  `players_joined` en el mismo orden, así que numeran igual sin mensajes nuevos (NET_VERSION igual).
- Descartadas: B (el host renombra al segundo: cambia datos y el número puede variar al reconectarse) y C
  (siempre "J2 BRYAN": más texto en todos los carteles aunque no haga falta).

## Pruebas
- `test_player_display_name_dup` (7 casos). 504 autopruebas OK.
- Capturas: `RR_SMOKE_SAME_NAME=1` con los casos `round` (plaquitas) y `round_win` (gana "BRYAN (2)").
