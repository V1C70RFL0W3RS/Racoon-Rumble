# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Perfiles — Parte P5 (elegir perfil en la casa, nombres y LAN) COMPLETA (26 nov 2026), falta que el usuario la apruebe
Plan: `plan_implementacion_perfiles_P5.md`. Commits: `bfb5510` (perfil en el jugador), `d58daef` (selector y LAN) y
el de arreglos de la revisión. Rama `claude/perfiles-jugador-3e044f`.

## Qué hay
- **`scr_lobby_profiles`** (nuevo):
  - `players_joined[i]` lleva `profile_id` (solo jugadores de ESTE dispositivo; -1 = invitado/remoto), `name`,
    `title` y, si es remoto, `owned_hats`.
  - `lobby_set_profile(i, info, look = true)`: único lugar donde un jugador toma un perfil (color si está libre,
    gorro si lo tiene). `profile_player_info(p)`, `profile_guest_info()`, `player_display_name(i)` ("Invitado N").
  - El ropero guarda en el perfil (`lobby_profile_remember`); con un jugador remoto, el host le avisa a su equipo
    (mensaje `look`) y ese equipo lo guarda.
  - **Menú en pantalla "¿Quién juega?"** (cambio pedido por el usuario tras ver P5: sin nombres sobre los mapaches
    ni selector sobre la cabeza): al unirse, si nadie de este equipo usa el perfil activo entra con él; si no, va a
    una FILA y, de a uno, se le abre un menú en pantalla (dueño = su control) con los perfiles libres, Invitado y
    "+ Nuevo perfil" (el teclado de P3 encima; Cancelar vuelve a la lista). Dice "Jugador N (Mando 1): elige tu
    perfil". El que está en la fila no se mueve, y 2 frames después de elegir tampoco (el confirmar no salta). El
    frame en que se abre no lee input (el botón de unirse no elige). Se cierra si su dueño se va; sin pausa mientras
    está abierto.
- **Nombres en shows y podio:** `show_player_tokens` y el podio usan `player_display_name`.
- **LAN** (`NET_VERSION` 11): cliente → host `profile { local, name, title, color, hat, hats }` (armado del perfil
  TAL COMO ESTÁ cada vez; al elegir y al recibir `joined`); el host lo valida (`net_profile_info_from`) y lo aplica;
  en plena partida (vuelta con pase) solo nombre, título y gorros. `players` lleva `name` y `title`. Host → cliente
  `look { local, color, hat }` cuando el ropero cambia el look de un remoto. El cliente manda input vacío del que
  elige y olvida sus selectores al salir o al empezar la partida.

## Bugs encontrados y resueltos (revisión)
- Al reconectar, el cliente reenviaba un perfil viejo y el host le cambiaba el look en plena ronda.
- El cliente guardaba en su perfil el look que ponía el host (color ocupado, lista que llegaba antes del perfil).
- En el cliente, el botón de unirse (= Saltar) confirmaba el selector en el mismo frame.
- El teclado de "+ Nuevo" quedaba abierto si su dueño se iba; Retroceso (borrar) hacía irse de la casa.
- Esc abría la pausa y cancelaba el teclado a la vez; con la pausa abierta el teclado seguía leyendo.
- El cliente no limpiaba selectores al salir; al empezar la partida alguien podía quedar bloqueado.
- Saltar confirmaba y también hacía saltar.

## Pendiente, no bloqueante
- Teclado 2 (de prueba) puede mover el teclado de Teclado 1.
- `owned_hats` en el host no se actualiza con gorros ganados en la sesión: en P6/P7 reenviar el perfil.
- LAN probada con autopruebas (mensajes y aplicación), sin dos equipos reales (no hay teléfono).

## Verificaciones
- `SELFTEST: 390 OK, 0 FALLAS`; mutaciones del filtro de gorros LAN y del guardado del cliente detectadas.
- `SELFTEST: 396 OK` con el menú en pantalla; el usuario lo vio aparecer en la casa (`RR_SMOKE_SCREEN=house_pick`).

## Siguiente paso
- P6: premios — monedas, trofeo, estadísticas de toda la vida, logros que se desbloquean, boleta en el podio y LAN
  (`rewards`).
