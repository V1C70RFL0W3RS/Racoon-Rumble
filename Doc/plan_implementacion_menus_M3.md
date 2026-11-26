# Menús M3: Pausa y "Volver al menú" — Plan de implementación

> Para quien lo ejecute: superpowers:executing-plans (nativo), tarea por tarea, con autopruebas (`scr_selftest`).

**Meta:** poder pausar en la casa, la partida y los shows, y volver al menú principal sin cerrar el juego (lo que
señaló la profesora). Arte provisional (barras y caja); la mano con el control remoto llega en M4.

**Diseño:** `Doc/plan_menus.md` §6.6 y `Doc/ADR-008-menus-como-datos.md`. Sigue sobre el motor de M2.

## Restricciones globales
- Las de M1/M2 (sin repetir código, `gamepad_*` solo en `scr_player_input`, textos por clave, sin carga extra).
- **Pausa = struct `global.pause`** manejado por `obj_game_manager`, no un objeto `obj_pause` (ver Rulings): así la
  desactivación del local deja vivo solo al manager y no hace falta un asset nuevo.
- Se pausa en `rm_lobby`, `rm_intermission` y `rm_map_*`. **No** en `rm_menu`, `rm_boot`, `rm_podium`, `rm_test`.
- Abre: **Esc** (teclado), **Start** (mando), **botón atrás** (solo en celular, `vk_backspace`), **⏸ táctil**.
- Local: congela (`instance_deactivate_all(true)` + `audio_pause_all()`); `match_update`, `tv_update` y
  `highlights_update` se saltan con `pause_is_frozen()`. LAN (host o cliente): no congela; el input de los
  dispositivos de este equipo llega vacío mientras la pausa está abierta.
- Solo el dispositivo que pausó maneja el menú (los `input_menu_*` aceptan un filtro de dispositivo).

## Rulings (decisiones del ejecutor)
- `obj_pause` → struct `global.pause` en `obj_game_manager` — evita un asset y que la propia pausa se desactive —
  costo si falla: mover el código a un objeto.
- `scr_pause` lo crea Claude (copia exacta del `.yy` de `scr_text`) — no frena al usuario — si el IDE estaba abierto,
  pide recargar.
- Host "Cerrar la sala": `net_call(pause_remote_host_closed)` y a los 10 frames cierra la red y va al menú (el
  mensaje TCP tiene que salir antes del `network_destroy`). Los clientes vuelven a la **pantalla principal** con el
  motivo en el estado de red (no a buscar partida) — más simple y se ve el aviso igual.

## Tareas

### Tarea 1: Núcleo de la pausa (`scr_pause`) + filtro de input
- `pause_room_allowed(_room) -> Bool`; `pause_mode_for(_is_host, _is_client) -> "local" | "host" | "client"`.
- `pause_open(_owner: [type, index])`, `pause_close()`, `pause_is_open()`, `pause_is_frozen()`,
  `pause_blocks_input(_type) -> Bool` (abierta y `_type` no es `"net"`/`"dummy"`).
- `pause_screen(_mode) -> screen`: local = Continuar, Opciones, Controles, Volver al menú; host = Continuar, Opciones,
  Controles, Cerrar la sala; cliente = Continuar, Opciones, Salir de la sala. Opciones/Controles → "Próximamente".
  Volver/Cerrar/Salir → pantalla de confirmación (Sí / No).
- `pause_back_to_menu()` (local y cliente) / `pause_host_close()` / `pause_remote_host_closed()` (corre en el cliente).
- `input_menu_*` con parámetro opcional `_dev = [type, index]` (sin él: todos, como hoy).
- `input_read_device`: si `pause_blocks_input(_type)` → `input_empty()`.
- **Pruebas (primero, fallando):** `test_pause_rooms`, `test_pause_mode`, `test_pause_screen_items` (local 4 / host 4
  con "Cerrar la sala" / cliente 3), `test_pause_blocks_input` (con `global.pause` abierta a mano, sin congelar:
  `input_read_device("keyboard", 0)` == `input_empty()`; `"net"` no se bloquea), `test_pause_confirm_no` (en la
  confirmación, "No" vuelve a la pausa).
- Commit `Pausa: núcleo (estado, pantallas, volver al menú, input bloqueado)`.

### Tarea 2: Abrir, congelar, dibujar y ⏸ táctil
- `pause_check_open()` en el Step de `obj_game_manager` (Esc / Start / atrás en celular / tocar ⏸), con dueño.
- `pause_step()` (Step) y `pause_draw()` (Draw GUI End, debajo de `touch_draw`): barras de 7 colores (opacas en local,
  35 % en LAN), caja "❚❚ PAUSA" + "Volvemos enseguida" / "La partida sigue" + "Pausó: Jugador N", y los botones.
- `pause_touch_button_rect()` y su dibujo cuando hay táctil, la room lo permite y la pausa está cerrada.
- Guardas en `obj_game_manager`: `match_update`, `tv_update` (Step) y `highlights_update` (Draw GUI) con
  `!pause_is_frozen()`.
- **Pruebas:** `test_pause_touch_rect_in_safe` (el ⏸ queda dentro de `ui_safe_rect`). Humo: correr y que no haya
  errores. La prueba real de congelar/volver es a mano (lista abajo).
- Commit `Pausa: abrir, congelar en local, dibujo provisional y botón táctil`.

## Prueba a mano (usuario)
1. En la casa y en una partida local: Esc / Start pausa, todo se congela (también la música), Continuar sigue.
2. Con dos jugadores: solo quien pausó mueve el menú.
3. Volver al menú → confirmación → Sí: menú principal; se puede volver a jugar sin cerrar el juego.
4. F9: aparece ⏸ arriba al centro; tocarlo pausa.
5. LAN: el host ve "Cerrar la sala" y al confirmar los clientes vuelven al menú con el aviso; un cliente que sale
   no congela al resto.
6. En el podio no se pausa (Start sigue siendo "seguir").
