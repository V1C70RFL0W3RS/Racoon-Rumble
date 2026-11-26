# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Menús — Partes M1 (base) y M2 (motor) COMPLETAS (25 nov 2026), falta la prueba a mano del usuario
Diseño: `plan_menus.md`, `ADR-008-menus-como-datos.md`. Plan ejecutado: `plan_implementacion_menus_M1_M2.md`.
Commits: `bdf7898` (diseño) · `99accb5` · `5d7c8dd` · `efd6a1b` · `e095592` · `599bcd9` · `4157a51` · `9c9e53d` (arreglos).

## Estructura nueva
- `scr_selftest` — autopruebas al arrancar (`DEBUG_SELFTEST`, Release: no). Resumen `SELFTEST: N OK, M FALLAS` en Output.
  Con la variable de entorno `RR_SELFTEST=1` el juego se cierra solo; con `RR_SMOKE=1` sigue corriendo y los errores van a
  Output. Claude compila y corre con Igor (`.superpowers/sdd/.../run_game.sh`, `-- Windows Compile` + `Runner.exe`).
- `scr_settings` — `settings.json` (versión 1) en el área de guardado: defaults + lo guardado (solo claves conocidas, del
  mismo tipo, recortadas a su rango; otra versión o archivo roto = defaults). Nuevos: `master_volume`, `ui_size`,
  `safe_margin`, `shake`, `reduce_flashes`, `language`. `settings_apply()` aplica volumen general y ventana.
- `scr_text` + `datafiles/ui_es.json` — `text("menu.play", {marcas})`; si falta la clave, devuelve la clave.
- `scr_ui_draw` — `ui_scale()` por milímetros en celular (`UI_BODY_TARGET_MM` 4,6 mm, respaldo por alto si el DPI es raro)
  × Tamaño de interfaz; `ui_safe_rect()`.
- `scr_ui_menu` (motor) — pila de pantallas, foco único (teclado, mando, mouse, dedo; activar al SOLTAR), columna en PC /
  grilla de 2 con táctil, dispositivo activo para las ayudas. Pantalla = struct `{ id, title, items, layout, on_close,
  on_back, refresh, custom_step, custom_draw, draw_extra, focus }`.
- `scr_ui_widgets` — `ui_button`, `ui_toggle`, `ui_choice`, `ui_slider`; botones provisionales con rectángulos
  (`ui_draw_button_box`) hasta el arte de M4.
- `scr_menu_screens` — main (Jugar, Crear LAN, Unirse, Opciones, Créditos, Salir solo en PC), soon (Próximamente),
  players, browse, client. `scr_menu_main` queda con el arranque, `menu_goto_main(_m)`, `menu_ask_ip`, el diálogo y
  los dibujos propios.
- `scr_player_input` — `input_menu_dir_x`, `input_menu_tab_pressed`, `input_menu_device_used`.

## Bugs encontrados y resueltos
- **Funciones miembro de un struct literal quedan ligadas al STRUCT**, no a la instancia que lo creó: `on_back`,
  `custom_step` y `refresh` no veían `menu` (crash al volver desde unirse/buscar; la IP a mano se perdía). Arreglo: el
  motor pasa el menú en el input (`_nav.menu`) y toda función de pantalla lo recibe como argumento (`act(_m)`).
- Igor con `-- Windows Run` lanza un Runner que no encuentra `game.win` y se cuelga: se usa `-- Windows Compile`.

## Decisiones (rulings del ledger)
- `window_apply()` pasó a `settings_apply()`. `ui_es.json` se registró editando el `.yyp`.
- Botones sin sprite en M2 (el `spr_ui_button` nine-slice llega en M4).
- El contrato de componente es `step(item, nav, rect)` (el rect hace falta para arrastrar el deslizador).

## Pendiente, no bloqueante
- Minors de la revisión: al volver de cliente a buscar la pila crece (usar `ui_menu_pop`); buscar partida rearma los
  botones cada frame; en grilla el texto "Partida en X (n/8) IP" no entra en media columna.
- [PROBAR EN CELULAR]: DPI real, tamaño del texto, botón atrás.

## Verificaciones
- `SELFTEST: 45 OK, 0 FALLAS`; humo 10–12 s en `rm_menu` sin errores; captura de pantalla del menú nuevo.
- **Falta (usuario):** lista a mano de la Tarea 6 (teclado, mando, mouse, F9, LAN, Opciones/Créditos, Salir, F4).

## Siguiente paso: M3 — Pausa y "Volver al menú" (lo que señaló la profesora)
