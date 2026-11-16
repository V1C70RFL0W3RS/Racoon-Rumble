# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026, IDE 2026.0.0.16)

> Para retomar: este doc + **ADR-007 Red LAN**, `contexto_fase9_parte1.md`, `guia_documentacion_tecnica.md` y el Manual.

## Estado: LAN Parte 1 HECHA y confirmada (PC host + celular Android cliente se encuentran y se unen)

## Menú principal (`scr_menu_main`, obj_menu_controller)
- Pantallas `MENU_SCREEN`: **MAIN** (Jugar en esta pantalla / Crear partida LAN / Unirse a partida LAN) → **PLAYERS**
  (unirse + START a la casa; si es host muestra su IP) / **BROWSE** (partidas encontradas + "Escribir la IP a mano"
  con `get_string_async`, Async Dialog) → **CLIENT** (conectado: cada jugador local pide lugar).
- Todo con teclado, mando o tocando. `[ VOLVER ]` arriba a la derecha (Esc / atrás de Android / B).
- Atajos de prueba (F4) solo en la pantalla MAIN.

## Interfaz reutilizable (`scr_ui_draw`)
- `ui_list_*` (lista tocable con cursor; `ui_list_step` devuelve el índice elegido), `ui_tap`, `ui_nav_pressed`,
  `ui_confirm_pressed`, `ui_back_pressed`, `ui_corner_button_rect/tapped/draw`. Los atajos de prueba ya la usan.
- **`ui_scale()`**: en celular la interfaz se agranda en escala ENTERA (`alto / UI_MOBILE_REF_H`, 1080 → x3); en PC 1.
  La usan todas las funciones de texto de `scr_ui_draw` (títulos, cuerpo, listas, subtítulos, avisos, botones).

## Red (`scr_net`, ADR-007)
- `global.net` (`net_init` en el Create de obj_game_manager), `net_update` en su Step y `net_async` en su
  **Async - Networking** (Other_68). Roles `NET_ROLE.OFFLINE/HOST/CLIENT`.
- Mensajes TCP JSON: `welcome`, `join`, `joined`, `full`, `players` (lista + dónde está el host; hace de latido), `ping`.
  Anuncio UDP `beacon` con `nonce` (el host reconoce el suyo y aprende su IP).
- Constantes `NET_*` en `scr_config` (puertos 6510 TCP y 6512 UDP).
- `lobby_join_presses()` separa "quién apretó unirse"; `lobby_scan_join` suma a esos y a los remotos.
- `net_fill_input` todavía vacío: el mapache remoto aparece pero no se mueve (Parte 2).

## Android (`options/android`, se commitea)
- **Interpolate colours between pixels: NO** (venía en sí: botones borrosos y el shader de color del mapache no
  encontraba los colores clave). Color de pantalla 24 bits, solo horizontal, permisos INTERNET y estado de red,
  nombre "Racoon Rumble", paquete com.racoonrumble.game.
- Firewall de Windows: permitir el Runner / el .exe en **redes privadas** (la Wi-Fi tiene que estar como privada).

## Pendiente
- Parte 2: input remoto por UDP y el celular viendo el juego (marionetas).
- Parte 3: partida completa sincronizada (rondas, shows, podio, desconexiones).
- Botones táctiles que tapan el mapa: reenviado a la sesión de la Fase 9.
- Menús del ropero / PC del host (`menu_options_draw`) sin `ui_scale` todavía.
