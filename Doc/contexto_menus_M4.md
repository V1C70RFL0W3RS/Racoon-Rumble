# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Menús — Parte M4 (estilo TCTV) COMPLETA (25 nov 2026), falta la prueba a mano del usuario
Diseño: `plan_menus.md` §6.5–6.6, `ADR-008`. Commits: `74ad198` (arte y sonidos) · `6fa53a8` (código) · `5f96227`
(arreglo de la revisión). Rama `claude/read-instructions-context-22082c`, sin pasar a `main`.

## Estructura nueva
- **Assets creados por Claude** (sin pasar por el IDE, como los botones táctiles de la fase 9):
  - Sprites (carpeta Sprites/UI): `spr_ui_button` (3 cuadros, nine-slice de borde 4), `spr_menu_tv_frame` (borde 14),
    `spr_trashcity_sky` (320x180), `spr_trashcity_city` (4 cuadros, origen abajo a la izquierda), `spr_pause_remote`,
    `spr_pause_hand` (pelaje en colores clave: se tiñe), `spr_touch_pause` (sin usar todavía).
    Generados con `Doc/arte/menus/menus_pixelart.py`; `Doc/arte/touch/make_gm_sprite.py` ahora acepta
    `<ancho>x<alto>[@ox,oy]` (origen a medida = origin 9).
  - Sonidos (Sounds/SFX/UI): `snd_ui_move`, `snd_ui_confirm`, `snd_ui_back`, `snd_ui_error`, `snd_ui_remote`
    (`Doc/arte/menus/menus_sfx.py`).
- `scr_ui_theme`:
  - El fondo del menú es un **programa del canal**: `tv_program_menu` (cielo, luna, reflectores, ventanas que cambian,
    un mapache que cruza con un color distinto cada vez) y `tv_program_credits` (los créditos suben). El logo TC15,
    EN VIVO, el zócalo de noticias y el CRT salen de `scr_tv` sin repetir código.
  - `menu_theme_draw` (marco de la tele a pantalla completa + la imagen del canal sin deformar), `ui_draw_nine`,
    `ui_tv_fit`, `ui_draw_logo` (dorado con sombra roja, en mayúsculas sin tildes: fnt_title no trae la É).
  - `ui_sfx(key)`: sonidos del motor (mover, confirmar, volver) y de la pausa (clic del control).
  - Pausa: `pause_remote_layout` (escala por filas y por la etiqueta más larga, con tope para que el panel entre en
    pantalla, dentro del rectángulo seguro) y `pause_remote_draw` (mano del color de quien pausó).
- Motor: pantallas con `area` (dónde van los botones), `tv` / `tv_info` (programa de fondo). Créditos:
  `menu_screen_credits` (Bryan, Victor, Abel, Mateo, Brando en `ui_es.json`).
- Depuración: `RR_SMOKE_SCREEN=credits|pause` abre esa pantalla sola, para capturar la ventana sin teclas.

## Lecciones
- **No simular teclas** para probar: la ventana perdió el foco y las teclas fueron al navegador del usuario. Capturar
  solo la ventana con `PrintWindow` (y `SetProcessDPIAware`, si no con escala 125 % sale recortada).

## Pendiente, no bloqueante (minors de la revisión)
- `tv_render` cachea por frame, no por programa. Detalles de sonidos (izq/der en botón, "Volver" suena confirm, Esc con
  `on_back` propio no suena). Costura posible de 1 px en nine-slice fraccionario. `spr_touch_pause` sin usar. En 20:9
  la tele deja franjas en vez de "más ciudad". Ver ledger.

## Verificaciones
- `SELFTEST: 83 OK, 0 FALLAS`; humo sin errores; capturas de la ventana: menú principal, créditos y pausa.
- **Falta (usuario):** mirarlo y escucharlo en su PC (incluida una ventana chica), y la lista de M1–M3.

## Siguiente paso: M5 — Opciones (Audio, Pantalla, Accesibilidad, Idioma)
