# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Menús — Parte M5 (Opciones) COMPLETA (26 nov 2026), falta la prueba a mano del usuario
Plan: `plan_implementacion_menus_M5.md`. Commits: `29538fc` (Opciones) · `7b55167` (arreglos de la revisión).
Rama `claude/read-instructions-context-22082c`, sin pasar a `main`.

## Qué hay
- **Pantalla `menu_screen_options()`** (scr_menu_screens): pestañas Audio / Pantalla / Accesibilidad / Idioma; las filas
  se rearman al cambiar de pestaña (`refresh`). Abajo, "Restaurar valores (mantener)" (solo la pestaña actual) y
  "Volver". Se abre desde el menú principal (placas en PC, placas en el celular) y desde la pausa (menú de la tele).
  - Audio: Volumen general (`audio_master_gain` en vivo), Música (en vivo: `audio_music_play/refresh/fade` en
    scr_audio; el show la usa), Efectos.
  - Pantalla: Modo (solo PC, `window_apply`), Tamaño de interfaz (PC 100/200 %; celular 100/150/200 %), Margen (0–8 %).
  - Accesibilidad: Reducir destellos (`fx_flash_alpha`: cortina del canal y flash de La Gaceta a 20 %, sin flashes del
    público), Puntitos de munición.
  - Idioma: Español (único).
- **Componentes nuevos** (scr_ui_widgets): `ui_tabs` (izq/der, Q/E, LB/RB desde cualquier fila vía `on_tab`, confirmar
  = siguiente, tocar = esa), `ui_hold_button` (se arma con una apretada nueva y hay que mantener `UI_HOLD_FRAMES`),
  `on_change` en deslizador / selector / interruptor; barra de nivel en los deslizadores con placas.
- **Guardado:** cada cambio se guarda al momento (`ui_widget_changed` → `settings_save`); nunca por frame.
- Motor: `nav.confirm_held`, `nav.clicked` (+ posición del toque para el ítem).
- Sin opción de sacudida: el juego no tiene sacudida de cámara (el ajuste `shake` queda guardado).

## Bugs encontrados y resueltos (revisión)
- Tocar una pestaña no hacía nada (en el celular solo se podía usar Audio).
- Los cambios se perdían si se cerraba la pausa con Start / ⏸ / cambio de room con Opciones abierto.
- 150 % no cambiaba nada en PC (`floor(1 × 1.5) = 1`).
- "Restaurar" se podía disparar arrastrando el dedo o llegando con Enter apretado.

## Pendiente, no bloqueante (minors de la revisión)
- Al restaurar Audio también se reacomoda la ventana (`settings_apply` llama `window_apply`).
- El foco se conserva por número de fila al cambiar de pestaña (p. ej. de Restaurar a Volver).
- Mantener ←/→ en "Modo" alterna la ventana en ráfaga (una vez por repetición).
- Posible vaivén al arrastrar el margen (cambia el ancho de la columna). Sin verificar.
- Las ayudas de abajo no mencionan Q/E ni LB/RB.
- Suena "confirmar" al apretar Restaurar aunque recién actúa al segundo.

## Aviso
- El `.yyp` del worktree tiene `IDEVersion 2026.1.1.34` (se abrió con un IDE que no es el LTS 2026.0.0.16). No se
  commiteó ese cambio.

## Verificaciones
- `SELFTEST: 128 OK, 0 FALLAS`; capturas de la ventana: Opciones en PC, con táctil y en la pausa (menú de la tele).

## Siguiente paso: M6 — Controles en PC (reasignar teclas y botones del mando)
