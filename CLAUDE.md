# Racoon Rumble — guía para Claude

Juego party 2D (universidad) para **PC y Android** hecho en **GameMaker LTS 2026** (IDE 2026.0.0.16, runtime
2026.0.0.23). Inspirado en Duck Game, pero propio: no copiar nombres, arte, niveles ni música.

## Cómo trabajar con el usuario
- Hablar en **español**, guiar **paso a paso** y explicar el porqué de cada decisión.
- Antes de empezar una parte, leer `Doc/Intrucciones.txt` y `Doc/Memoria.txt` (**están en git**; la copia al
  día es la de `main`, en `C:\Users\bryan\GameMakerProjects\Racoon-Rumble\Doc`) y el `Doc/contexto_*.md` /
  `Doc/ADR-*.md` del tema. `Doc/Memoria.txt` es la memoria del proyecto: una línea por cada parte terminada.
- Prioridades: código organizado, **sin repetir**, reutilizable y que no afecte el rendimiento (carga, FPS).
- Ideas de diseño nuevas: brainstorming con 2–3 opciones y recomendación; el usuario elige (a veces vota su equipo).
- **No lanzar subagentes** (revisores, exploradores): gastan muchos tokens. Hacer autorrevisión y decirlo.

## Arquitectura (lo esencial)
- `scr_config`: **todas** las macros y enums, por secciones. Nada de números mágicos sueltos.
- `scr_player_input`: único lugar que lee teclado, mando y táctil (`input_*`, `input_menu_*`, bindings).
- Textos de interfaz por clave en `datafiles/ui_es.json` → `text(key, info)`. No escribir textos en el código.
- Menús como datos (ADR-008): pila de pantallas (structs) + widgets con contrato `step`/`draw`
  (`scr_ui_menu`, `scr_ui_widgets`, `scr_menu_screens`, `scr_ui_theme`). Las funciones guardadas en structs
  reciben el menú como argumento (`act(_m)`), no usan `self`.
- Menú de PC o de celular según el dispositivo (`touch_is_mobile()` al cargar ajustes; F9 solo prueba).
- Intro al abrir el juego: `scr_boot_intro` (cuarto oscuro, la cámara entra a la tele y muestra el menú real).
- Otros datos-como-código: shows (ADR-005), red LAN (ADR-007), equipamiento (ADR-004).
- Ajustes en `settings.json` (versionado, mezclado con valores por defecto, acotado con `settings_clamp`).
- Comentarios en español: `/// @file`, `/// @desc`, y `DECISIÓN:` cuando algo no es obvio.
- Lección GML: ningún campo de struct/objeto con el nombre de una función global (p. ej. `text`).

## Arte y sonido
- Pixel art en el estilo del juego. Claude crea los assets con scripts (no a mano en el IDE).
- Assets descartados se renombran con sufijo `_desc`, no se borran.

## Skills y herramientas de Claude
- **Skill `pixelfx`** (herramienta Skill): 244 efectos pixel art (fuego, explosiones, impactos, UI, pickups...)
  para recolorear y exportar como sprite sheet. Librería en `C:\Users\bryan\GameMakerProjects\herramientas\pixelfx`
  (`node tools/render.mjs <id> --sheet`).
- **rFXGen** (sonidos retro) en `C:\Users\bryan\GameMakerProjects\herramientas\rfxgen`
  (`rfxgen -g coin|laser|explosion|powerup|hit|jump|blip`).
- **Furnace** 0.6.8.3 (tracker chiptune, GPL; la música hecha con él es nuestra) en `C:\Users\bryan\GameMakerProjects\herramientas\furnace`: exportar sin ventana con `furnace.exe -console -nostatus -loglevel error -noreport -output x.wav cancion.fur` (más rápido que tiempo real); el equipo puede componer en su ventana (.fur). Ejemplos en `demos/`, manual en `manual.pdf`.
- `Doc/arte/importar_fx.py`: pasa efectos de pixelfx/rFXGen al proyecto como sprite/sonido de GameMaker.
- **Scribble** (textos con efectos; `herramientas\scribble`, importado con `Doc/arte/importar_scribble.py`):
  `text_fx_draw` en scr_ui_draw; en los JSON `[wave] [shake] [rainbow] [wobble] [pulse] [jitter] [blink]`.
  Un `[` suelto en un texto pasa a ser marca.
- Sprites por script (Python + Pillow): `Doc/arte/touch/make_gm_sprite.py` (crea un sprite y lo registra en el
  .yyp), `Doc/arte/replace_gm_sprite.py` (reemplaza frames) y los `*_pixelart.py` de cada tema (`menus`,
  `perfiles`, `tienda`, `armas`, `estado`, `touch`; íconos moneda/trofeo en `menus/iconos_moneda_trofeo.py`).
- Sonidos de menú: `Doc/arte/menus/menus_sfx.py`.
- Música de fondo: `Doc/arte/sonidos/musica.py` (mini tracker chiptune: un tema, un arreglo por pantalla) →
  `importar_fx.py musica <snd> <wav>` (OGG en streaming). El director (`music_step` en scr_audio) elige el tema
  según el estado; temas en `music_themes()`. Si cambia la intro del título, actualizar `MUSIC_TITLE_LOOP_S`.
- Ícono del juego: original y versión limpia en `Doc/art/icono_juego_*`; Windows `options/windows/icons/icon.ico`
  (16–256), Android `options/android/icons/` y `icons_adaptive*/`. Para cambiarlo: limpiar la imagen a píxel
  (grilla, fondo transparente, paleta corta) y regenerar todos los tamaños. El .exe se llama `Racoon Rumble.exe`.
- Fuentes: los PNG horneados `fonts/*/fnt_*.png` están en alfa todo-o-nada (sin antialias) para que la letra se
  vea nítida; si GameMaker los regenera, volver a umbralizarlos (alfa ≥110 → 255, si no 0).
- Archivos con finales de línea mezclados (CRLF/LF): editar con Python detectando el salto de línea.

## Compilar y probar (sin pedirle F5 al usuario)
- Pruebas automáticas en `scr_selftest` (con `DEBUG_SELFTEST`; corren en silencio al abrir el juego en debug).
- **Compilar + autopruebas**: `bash herramientas_claude/compilar.sh 240` desde la herramienta **Bash** (desde
  PowerShell falla). Imprime `SELFTEST: N OK, M FALLAS`; logs en `.superpowers/build/` (ignorado por git).
  Con `smoke` como 2.º argumento el juego queda abierto en vez de cerrarse tras las pruebas.
- **Capturas** (solo la ventana del juego, PrintWindow):
  `RR_SMOKE_SCREEN=<caso> RR_SMOKE_PC=1 bash herramientas_claude/capturar.sh <carpeta> 9000 11000`
  (ms desde que abre; la ventana aparece a los ~8.5 s). Después mirar `<carpeta>/cap_<ms>.png` con Read.
  - Casos (`selftest_smoke_screen` en scr_selftest; agregar uno = un `case` más): main_profile, phone_profile,
    profile_click, profile_none, first_time_click, options, options_touch, controls, controls_capture,
    credits, browse, pause, pause_controls, keyboard, keyboard_touch, touch, touch_editor, phone,
    click_options, click_credits, profile_tab (con `RR_SMOKE_TAB=0..3`), shop_menu, shop_after, shop_house,
    house_pick, intro (la intro de inicio; en los demás casos se saltea).
  - `RR_SMOKE_PC=1` fuerza el menú de PC; `RR_SMOKE_LONG=1` perfiles con nombres y números enormes (peor
    caso); `RR_SMOKE_SHOP` abre la teletienda. `RR_SMOKE_SAME_NAME=1` (con `round`/`round_win`): todos se llaman "BRYAN". El humo fuerza modo ventana.
  - `RR_SMOKE_PHONE=1` + cualquier caso: como en el celular del usuario (POCO M8 Pro 20:9): ventana 1600x720,
    táctil y DPI fingido (`ui_dpi()`, `touch_is_mobile()`), así se ve el tamaño real de botones y letras.
- **Nunca** simular teclas/mouse en la PC del usuario ni capturar el escritorio.
- Celular más ancho que 16:9: `camera_aspect()` (scr_camera) da el formato de la pantalla; la cámara ve más
  mundo a los lados y la application_surface toma ese formato (sin franjas). La tele (menús, shows, podio) se
  estira a lo ancho con `tv_screen_rect` hasta `UI_TV_STRETCH_MIN`.
- Celular cómodo (guías Apple/Material/Fortnite): botones ≥ 48dp (`UI_TOUCH_MIN_MM` 8), letra a medios pasos (x1,5) según `ui_dpi()` (con guarda si Android da un DPI absurdo), todo entra en el marco (si no cabe, se achica la fila hasta 40dp) y el ítem `common.back` pasa a un botón Volver en la esquina superior izquierda en táctil.
- Ventana: el mayor 16:9 entero de 320x180 que entra en el monitor (`window_best_scale`), sin estirarse. Con
  Windows al 125%, un monitor 1920x1080 da 1280x720.

## Git
- Trabajo en worktree/rama; a `main` solo por fast-forward **después de que el usuario lo pruebe y apruebe**
  ("Probado, pasa a main"): `git merge --ff-only <rama>` desde la carpeta principal. Push a GitHub (`origin`)
  solo si el usuario lo pide.
- No commitear el cambio de `IDEVersion` del `.yyp` (aparece si se abre con otro IDE) ni `options/*` sin usar.
- Mensajes de commit en español, describiendo qué cambia para el jugador.

## Al terminar cada parte
1. Plan en `Doc/plan_implementacion_*.md` (antes) y contexto en `Doc/contexto_*.md` (después).
2. ADR nuevo si hubo una decisión de arquitectura.
3. Una línea en `Doc/Memoria.txt` (qué cambió, pedido de quién, cuántas autopruebas, si está en main).
