# Menús M1 + M2: Plan de implementación

> **Para quien lo ejecute (agente):** usar superpowers:subagent-driven-development o superpowers:executing-plans,
> tarea por tarea. Los pasos usan casillas (`- [ ]`).

**Meta:** dejar la base de los menús: (M1) ajustes guardados en `settings.json`, textos por clave en
`ui_es.json`; (M2) un motor de menús (pila de pantallas, foco único, layout PC/celular, escala por milímetros,
margen seguro) y el menú principal actual pasado a ese motor.

**Arquitectura:** menús como datos (ADR-008). Cada pantalla es una función que devuelve
`{ title, items, ... }`; los ítems son componentes con el mismo contrato `step`/`draw`; un solo motor
(`scr_ui_menu`) maneja la pila, la navegación y el layout. `obj_menu_controller` es su primer dueño.

**Tecnología:** GameMaker LTS 2026 (IDE 2026.0.0.16), GML, Draw GUI a tamaño real de pantalla.

**Diseño:** `Doc/plan_menus.md` (secciones 6.1–6.4, 6.9, 6.10) y `Doc/ADR-008-menus-como-datos.md`.

## Restricciones globales

- **Assets nuevos:** el usuario los crea **vacíos en el IDE** (script, objeto, sprite, archivo incluido) y Claude
  escribe el `.gml` / el contenido. Cada tarea lista qué hay que crear antes.
- **Sin repetir código:** `gamepad_*` solo en `scr_player_input`; texto solo con `fnt_title`/`fnt_body`; cargar JSON
  con `tv_data_load` y reemplazar marcas con `tv_format` (ya existen en `scr_tv_data`).
- **Rendimiento:** nada de pantallas de carga; `settings.json` se lee una vez al arrancar; nada se guarda en cada frame.
- **Escala entera** para todo lo que sea fuente pixel o sprite.
- **Margen seguro por defecto:** 4 % en celular, 0 en PC. **Tamaño de interfaz:** 100 / 150 / 200 %.
- **Archivo de ajustes:** `settings.json`, con `"version": 1`, en el área de guardado (no en `datafiles`).
- **Comentarios y textos en español**, con el estilo de los scripts existentes (`/// @file`, `/// @desc`, DECISIÓN:).
- **Commits:** en la rama de trabajo, uno por tarea; al cerrar M2 se pasa a `main` con fast-forward (flujo del
  proyecto). Mensajes terminan con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Cómo se prueba (no hay framework de tests en GameMaker)

- **Autopruebas:** `scr_selftest` (Tarea 1). Con `DEBUG_SELFTEST` en `true` (Release: `false`), al arrancar corre
  `selftest_run()` y escribe en la ventana **Output** del IDE una línea por prueba y al final
  `SELFTEST: N OK, 0 FALLAS`. Las pruebas de cada tarea son funciones `test_*` que se registran ahí.
- **Correr:** el usuario aprieta **F5** en el IDE (o Claude, si hay compilador por línea de comandos disponible) y
  copia el final de Output.
- **Pruebas a mano:** las que dependen de pantalla/input llevan una lista de comprobación; en PC el táctil se prueba
  con **F9** (botones táctiles con el mouse).

## Foco de revisión (lo que más probablemente falle y ninguna prueba "feliz" cubre)

1. **`settings.json` roto, vacío o de otra versión** → el juego arranca con los valores por defecto, sin error
   (prueba `test_settings_corrupt_file`, Tarea 2).
2. **Un ajuste guardado con tipo equivocado o una clave vieja que ya no existe** → se ignora y queda el valor por
   defecto (pruebas `test_settings_merge_*`, Tarea 2).
3. **DPI que llega como 0 o absurdo en algún celular/emulador** → `ui_scale` usa el respaldo `floor(alto/360)`
   (prueba `test_ui_scale_bad_dpi`, Tarea 4).
4. **Clic o toque que empieza en un botón y se suelta en otro** → no activa nada (prueba
   `test_menu_pointer_release_elsewhere`, Tarea 5).
5. **Ítems invisibles** ("Salir" en celular) → el foco nunca cae en ellos y el layout no deja un hueco (prueba
   `test_menu_focus_skips_hidden` y `test_layout_grid_hidden`, Tarea 5).

---

### Tarea 0: Guardar el diseño en git

**Archivos:** `Doc/plan_menus.md`, `Doc/ADR-008-menus-como-datos.md`, `Doc/investigacion/**`,
`Doc/plan_implementacion_menus_M1_M2.md`, `.gitignore` (ya escritos).

- [ ] **Paso 1:** `git status` debe mostrar solo esos archivos.
- [ ] **Paso 2:** commit `Menús: plan, ADR-008 e investigación de diseño de menús y HUD`.

---

### Tarea 1: Autopruebas

**El usuario crea antes:** script vacío `scr_selftest`.

**Archivos:**
- Crear: `scripts/scr_selftest/scr_selftest.gml`
- Modificar: `scripts/scr_config/scr_config.gml` (sección de depuración, junto a `DEBUG_TOOLS`)
- Modificar: `objects/obj_game_manager/Create_0.gml` (última línea antes de `room_goto(rm_menu)`)

**Interfaces:**
- Produce: `#macro DEBUG_SELFTEST true` / `#macro Release:DEBUG_SELFTEST false`;
  `selftest_check(_name: String, _ok: Bool, _detail: String = "")`;
  `selftest_eq(_name: String, _got: Any, _expected: Any)` (compara con `==`; arrays/structs por `json_stringify`);
  `selftest_run()` (llama en orden a las funciones de `selftest_list()` y escribe el resumen);
  `selftest_list() -> Array<Function>` (cada tarea agrega sus `test_*` aquí).

- [ ] **Paso 1:** escribir `test_selftest_sanity()` que hace `selftest_eq("1+1", 1 + 1, 2)` y
  `selftest_eq("struct", {a: 1}, {a: 1})`.
- [ ] **Paso 2:** implementar `selftest_*`. Cada línea: `SELFTEST OK  <nombre>` o
  `SELFTEST FALLA <nombre>: esperado <x>, llegó <y>`; resumen `SELFTEST: N OK, M FALLAS`.
  En `obj_game_manager` Create: `if (DEBUG_SELFTEST) selftest_run();` después de `debug_shortcuts_init()`.
- [ ] **Paso 3:** F5 → Output termina con `SELFTEST: 2 OK, 0 FALLAS`.
- [ ] **Paso 4:** commit `Autopruebas: scr_selftest con resumen en Output`.

---

### Tarea 2: Ajustes guardados en `settings.json`

**Archivos:**
- Modificar: `scripts/scr_settings/scr_settings.gml` (todo el archivo)
- Modificar: `scripts/scr_config/scr_config.gml` (sección nueva `AJUSTES`)
- Modificar: `scripts/scr_selftest/scr_selftest.gml` (registrar pruebas)

**Interfaces:**
- Produce:
  - `#macro SETTINGS_FILE "settings.json"`, `#macro SETTINGS_VERSION 1`
  - `settings_defaults() -> Struct` — los de hoy (`show_ammo_pips`, `sfx_volume`, `music_volume`,
    `display_mode`, `touch_controls`) **más**: `master_volume: 1`, `ui_size: 1` (1 / 1.5 / 2),
    `safe_margin: touch_is_mobile() ? 0.04 : 0`, `shake: 1` (0 a 1), `reduce_flashes: false`, `language: "es"`.
  - `settings_merge(_base: Struct, _loaded: Any) -> Struct` — devuelve `_base` con los valores de `_loaded` **solo
    para claves que existen en `_base`** y de tipo compatible (los dos `is_numeric` —incluye bool—, los dos
    `is_string`, los dos `is_array`, o los dos `is_struct`, en cuyo caso se fusiona recursivamente).
  - `settings_load(_file: String = SETTINGS_FILE) -> Struct` — defaults fusionados con `settings` del archivo;
    archivo ausente, roto o sin struct → defaults. Usa `tv_data_load`.
  - `settings_save(_file: String = SETTINGS_FILE)` — escribe `{ version, settings: global.settings }` con
    `json_stringify` y `buffer_save`. Deja lugar para `bindings` y `touch_layout` (M6, M7): si
    `global[$ "bindings"]` / `global[$ "touch_layout"]` existen, los incluye.
  - `settings_apply()` — `audio_master_gain(global.settings.master_volume)` y `window_apply()`.
  - `settings_init()` — `global.settings = settings_load(); settings_apply();` (sigue siendo lo primero del Create).
- DECISIÓN (de Claude): **no** se guarda al mandar la app al fondo. Todo lo que cambia el jugador se guarda al cerrar
  su pantalla (`on_close`), así que no queda nada pendiente; el diseño (6.9) lo mencionaba como extra.

- [ ] **Paso 1: pruebas que fallan**
  - `test_settings_merge_unknown_key`: `settings_merge({a: 1}, {a: 2, b: 3})` → `{a: 2}`.
  - `test_settings_merge_wrong_type`: `settings_merge({a: 1}, {a: "x"})` → `{a: 1}`.
  - `test_settings_merge_bool`: `settings_merge({f: false}, {f: true}).f == true`.
  - `test_settings_merge_nested`: `settings_merge({s: {x: 1, y: 2}}, {s: {x: 5}})` → `{s: {x: 5, y: 2}}`.
  - `test_settings_roundtrip`: cambiar `global.settings.music_volume = 0.3`, `settings_save("selftest_settings.json")`,
    `settings_load("selftest_settings.json").music_volume == 0.3`; restaurar el valor y borrar el archivo.
  - `test_settings_corrupt_file`: escribir `"{ no es json"` en `selftest_bad.json`;
    `settings_load("selftest_bad.json").master_volume == 1`; borrar el archivo.
  - `test_settings_missing_file`: `settings_load("no_existe.json").language == "es"`.
- [ ] **Paso 2:** F5 → esas 7 en FALLA (o error de función inexistente).
- [ ] **Paso 3:** implementar según Interfaces.
- [ ] **Paso 4:** F5 → el resumen termina en `0 FALLAS`. A mano: el juego arranca igual que antes (ventana, sonido).
- [ ] **Paso 5:** commit `Ajustes: settings.json con versión, fusión con valores por defecto y volumen general`.

---

### Tarea 3: Textos por clave (`scr_text`, `ui_es.json`)

**El usuario crea antes:** script vacío `scr_text`. El archivo `datafiles/ui_es.json` lo escribe Claude; si el IDE no
lo muestra en **Included Files**, el usuario lo agrega desde ahí (como `tv_es.json`).

**Archivos:**
- Crear: `scripts/scr_text/scr_text.gml`, `datafiles/ui_es.json`
- Modificar: `objects/obj_game_manager/Create_0.gml` (`text_init()` justo después de `settings_init()`)
- Modificar: `scr_selftest` (registrar pruebas)

**Interfaces:**
- Consume: `tv_data_load`, `tv_format` (scr_tv_data), `global.settings.language`.
- Produce:
  - `text_init()` — carga `"ui_" + global.settings.language + ".json"` en `global.ui_text`; si falla, carga
    `ui_es.json`; si también falla, `{}`.
  - `text(_key: String, _info: Struct = undefined) -> String` — frase de `global.ui_text` por clave con
    puntos (`"menu.play"` → `global.ui_text.menu.play`), con `tv_format(_, _info)`; si falta, devuelve `_key`.
- Contenido inicial de `ui_es.json` (todas las frases que hoy están escritas en `scr_menu_main`, por clave), p. ej.
  `menu.play: "Jugar en esta pantalla"`, `menu.host: "Crear partida LAN"`, `menu.join: "Unirse a partida LAN"`,
  `menu.options: "Opciones"`, `menu.credits: "Créditos"`, `menu.quit: "Salir"`, `menu.soon: "Próximamente"`,
  `common.back: "Volver"`, `hint.keyboard: "[W/S] mover   [ENTER] elegir   [ESC] volver"`,
  `hint.gamepad: "(A) elegir   (B) volver"`, `hint.touch: "Tocá una opción"`, y las de las pantallas de unirse,
  buscar y cliente (con marcas: `"browse.game": "Partida en {name}  ({players}/{max})  {ip}"`).

- [ ] **Paso 1: pruebas que fallan**
  - `test_text_existing`: `text("menu.options") == "Opciones"`.
  - `test_text_missing`: `text("no.existe") == "no.existe"`.
  - `test_text_marks`: `text("browse.game", {name: "PC", players: 1, max: 8, ip: "1.2.3.4"}) == "Partida en PC  (1/8)  1.2.3.4"`.
- [ ] **Paso 2:** F5 → las 3 fallan.
- [ ] **Paso 3:** implementar `scr_text` y escribir `ui_es.json`.
- [ ] **Paso 4:** F5 → el resumen termina en `0 FALLAS`.
- [ ] **Paso 5:** commit `Textos: scr_text y ui_es.json (frases de los menús por clave)`.

---

### Tarea 4: Escala por milímetros y margen seguro

**Archivos:**
- Modificar: `scripts/scr_ui_draw/scr_ui_draw.gml` (`ui_scale` y nuevas funciones al lado)
- Modificar: `scripts/scr_config/scr_config.gml` (`UI_*`)
- Modificar: `scripts/scr_text/scr_text.gml` (`text_init` mide `global.ui_font_h`)
- Modificar: `scr_selftest`

**Interfaces:**
- Produce:
  - `#macro UI_BODY_TARGET_MM 4.6`, `#macro UI_DPI_MIN 80`, `#macro UI_DPI_MAX 800`
  - `ui_scale_compute(_dpi: Real, _gui_h: Real, _font_h: Real, _mobile: Bool, _ui_size: Real) -> Real (entero ≥ 1)`:
    PC → `1`; celular con DPI válido (`UI_DPI_MIN..UI_DPI_MAX`) →
    `max(1, floor(UI_BODY_TARGET_MM * _dpi / 25.4 / _font_h))`; DPI inválido →
    `max(1, floor(_gui_h / UI_MOBILE_REF_H))`. Después × `_ui_size` y `floor`, mínimo 1.
  - `ui_scale()` — misma firma que hoy; llama a `ui_scale_compute(display_get_dpi_y(), display_get_gui_height(),
    global.ui_font_h, touch_is_mobile(), global.settings.ui_size)`. `global.ui_font_h` = alto de "M" en `fnt_body`,
    medido una vez en `text_init()`.
  - `ui_safe_rect() -> [x1, y1, x2, y2]` en GUI: margen `round(global.settings.safe_margin * min(w, h))` en los 4 lados.
- [ ] **Paso 1: pruebas que fallan**
  - `test_ui_scale_pc`: `ui_scale_compute(96, 1080, 20, false, 1) == 1`; con `_ui_size` 2 → `2`.
  - `test_ui_scale_phone`: `ui_scale_compute(400, 1080, 20, true, 1) == 3`; con 1.5 → `4`.
  - `test_ui_scale_bad_dpi`: `ui_scale_compute(0, 1080, 20, true, 1) == 3` y `ui_scale_compute(5000, 720, 20, true, 1) == 2`.
- [ ] **Paso 2:** F5 → fallan.
- [ ] **Paso 3:** implementar.
- [ ] **Paso 4:** F5 → el resumen termina en `0 FALLAS`. A mano: en PC el menú se ve igual que antes (escala 1).
- [ ] **Paso 5:** commit `UI: escala por milímetros con respaldo y margen seguro`.

---

### Tarea 5: Motor de menús (`scr_ui_menu`) y componentes (`scr_ui_widgets`)

**El usuario crea antes:** scripts vacíos `scr_ui_menu`, `scr_ui_widgets`; sprite `spr_ui_button` (Claude dibuja
el PNG de 3 cuadros —normal / foco / apretado— en `Doc/arte/menus/`; el usuario lo importa y activa
**Nine Slice** con los bordes que indique Claude).

**Archivos:**
- Crear: `scripts/scr_ui_menu/scr_ui_menu.gml`, `scripts/scr_ui_widgets/scr_ui_widgets.gml`
- Modificar: `scripts/scr_player_input/scr_player_input.gml` (sección MENÚS: `input_menu_dir_x`,
  `input_menu_tab_pressed`; únicos que leen mando)
- Modificar: `scr_selftest`

**Interfaces:**
- Consume: `input_menu_dir_y`, `input_menu_confirm_pressed`, `input_menu_back_pressed`, `nav_repeat`, `ui_tap`,
  `ui_scale`, `ui_safe_rect`, `text`, `touch_is_mobile`.
- Produce (motor):
  - `ui_menu_create() -> Struct` `{ stack: [], device: "keyboard", device_time: 0, rep_y, rep_x, press_item: -1 }`.
  - `ui_menu_push(_m, _screen: Struct)` / `ui_menu_pop(_m)` (llama `_screen.on_close` si existe) /
    `ui_menu_top(_m) -> Struct | undefined` / `ui_menu_replace(_m, _screen)`.
  - Pantalla: `{ title: String (clave), items: Array, on_close?: Function, refresh?: Function(screen),
    custom_step?: Function(menu) -> Bool, custom_draw?: Function(menu), focus: Real }`. `focus` lo pone el motor y
    se recuerda al volver.
  - `ui_menu_read_nav(_m) -> Struct` `{ dy, dx, confirm, back, tab, ptr_x, ptr_y, ptr_pressed, ptr_released, ptr_moved }`
    (dy/dx con repetición `nav_repeat`). Es el ÚNICO punto que lee input en el motor (así la pausa podrá
    restringirlo a un dispositivo en M3).
  - `ui_menu_step(_m, _nav = ui_menu_read_nav(_m))` — `refresh`, `custom_step` (si devuelve true, no sigue),
    luego foco, valores, puntero y `back` (= `ui_menu_pop`, salvo que la pantalla tenga `on_back`).
  - `ui_menu_draw(_m)` — título, ítems (cada uno con su `draw`), ayudas según `device`.
  - `ui_layout_compute(_n: Real, _mobile: Bool, _area: Array[4], _row_h: Real, _gap: Real) -> Array<Array[4]>` —
    PC: una columna centrada; celular: grilla de 2 columnas (el último ítem impar va centrado). Pura, sin input.
  - **Dispositivo activo:** se actualiza con el último input real (táctil > teclado/mouse > mando; baja de prioridad
    tras `UI_DEVICE_DECAY_MS 5000` sin uso).
- Produce (componentes, contrato común `{ kind, label, visible?, step(item, nav, focused), draw(item, rect, focused, scale) }`):
  - `ui_button(_label: String, _act: Function)`
  - `ui_toggle(_label, _key)` — invierte `global.settings[$ _key]`.
  - `ui_choice(_label, _key, _values: Array, _names: Array)` — izquierda/derecha y confirmar ciclan (con vuelta).
  - `ui_slider(_label, _key, _min, _max, _step)` — izquierda/derecha suman `_step`, con `clamp`; con dedo, arrastrar.
  - (`ui_tab_bar` y `ui_bind` quedan para M5/M6.)
- Reglas de foco: el foco salta ítems con `visible()` falso; en columna da la vuelta arriba/abajo; en grilla
  `dy` mueve de a 2, `dx` de a 1 y **no** da la vuelta. Mouse: mover el puntero sobre un ítem le da el foco. Clic o
  toque: se recuerda el ítem al apretar (`press_item`) y **solo** se activa si al soltar sigue sobre el mismo.

- [ ] **Paso 1: pruebas que fallan** (usan un `_nav` armado a mano, sin teclado)
  - `test_layout_column`: `ui_layout_compute(3, false, [0,0,100,300], 20, 4)` → 3 rects con el mismo x y y crecientes.
  - `test_layout_grid`: `ui_layout_compute(4, true, [0,0,200,200], 30, 4)` → 2 filas de 2; con `_n = 3` el tercero
    centrado.
  - `test_layout_grid_hidden`: el motor pasa solo los visibles: menú con 4 ítems, uno invisible → layout de 3.
  - `test_menu_focus_wrap`: columna de 3, foco 2, `dy = 1` → foco 0.
  - `test_menu_focus_skips_hidden`: ítems [A, B invisible, C], foco 0, `dy = 1` → foco 2.
  - `test_menu_confirm_runs_act`: `ui_button` con un `act` que suma a un contador; `confirm = true` → contador 1.
  - `test_menu_back_pops`: pila de 2 pantallas, `back = true` → queda 1 y se llamó `on_close` de la de arriba.
  - `test_menu_focus_remembered`: push A, foco 2, push B, pop → foco de A sigue en 2.
  - `test_menu_pointer_release_elsewhere`: `ptr_pressed` sobre el ítem 0 y `ptr_released` sobre el 1 → no corre ningún `act`.
  - `test_widget_slider_clamp`: `ui_slider("x", "music_volume", 0, 1, 0.1)` con valor 0.95 y `dx = 1` → `1`; restaurar.
  - `test_widget_choice_wraps`: valores `[0, 1, 2]`, valor 2, `dx = 1` → `0`; restaurar.
  - `test_widget_toggle`: `show_ammo_pips` se invierte; restaurar.
- [ ] **Paso 2:** F5 → fallan.
- [ ] **Paso 3:** implementar motor y componentes. Dibujo de botón: `draw_sprite_stretched(spr_ui_button, frame, ...)`
  con el texto encima (`fnt_body`, `ui_scale()`); alto de fila = `max(alto de texto × 1.6, 10 mm en celular)`.
- [ ] **Paso 4:** F5 → el resumen termina en `0 FALLAS`.
- [ ] **Paso 5:** commit `UI: motor de menús (pila, foco único, layout PC/celular) y componentes`.

---

### Tarea 6: Menú principal sobre el motor

**Archivos:**
- Crear contenido: `scripts/scr_menu_screens/scr_menu_screens.gml` (el usuario crea el script vacío)
- Modificar: `scripts/scr_menu_main/scr_menu_main.gml` (queda solo con acciones de red y las pantallas de dibujo
  propio: unirse y cliente), `objects/obj_menu_controller/*` (Create, Step, Draw GUI, Async Dialog)

**Interfaces:**
- Consume: todo lo de la Tarea 5; `net_*`, `lobby_*`, `menu_draw_players`, `menu_draw_client`, `menu_main_dialog`.
- Produce:
  - `menu_screen_main()` — ítems: Jugar en esta pantalla, Crear partida LAN, Unirse a partida LAN, Opciones,
    Créditos, Salir (`visible: window_is_desktop`, `act: game_end`). Opciones y Créditos abren
    `menu_screen_soon(_title_key)` (una pantalla con "Próximamente" y Volver) hasta M4/M5.
  - `menu_screen_players()` — `custom_step` = la lógica de hoy de `MENU_SCREEN.PLAYERS` (unirse, salir con B, START →
    `rm_lobby`), `custom_draw` = `menu_draw_players` + botón [VOLVER].
  - `menu_screen_browse()` — `refresh` arma los ítems con los hosts encontrados + "Escribir la IP a mano" + Volver
    (lo que hoy hace `menu_browse_refresh`).
  - `menu_screen_client()` — `custom_step`/`custom_draw` como hoy `MENU_SCREEN.CLIENT`.
  - `obj_menu_controller`: `menu = ui_menu_create()`; arranca en la pantalla que corresponda con la misma regla de hoy
    (cliente conectado → client; cliente sin conexión → browse; host o con jugadores → players; si no → main).
    Step: atajos de prueba como hoy (solo con `main` arriba), luego `ui_menu_step(menu)`. Draw GUI: `ui_menu_draw(menu)`.
  - Se borran `enum MENU_SCREEN`, `menu_main_step`, `menu_main_draw`, `menu_browse_refresh` y `main_list`/`browse_list`
    (ya no se usan). `ui_list_*` **se queda** (lo usan los atajos de prueba).
- [ ] **Paso 1:** F5 → el resumen termina en `0 FALLAS` (nada se rompió).
- [ ] **Paso 2: comprobación a mano en PC** (todas deben dar OK):
  1. Teclado: W/S mueve el foco y da la vuelta; Enter en "Jugar en esta pantalla" → pantalla de unirse; Espacio une;
     Enter → la casa.
  2. Mando: cruceta y stick mueven (mantener repite); A elige; B vuelve. En la pantalla de unirse, B saca solo a ese
     jugador (como hoy).
  3. Mouse: pasar por encima cambia el foco; clic activa; apretar en un botón y soltar en otro no hace nada.
  4. F9 (táctil): los botones pasan a grilla de 2 columnas; tocar activa; "Salir" sigue visible en PC.
  5. "Crear partida LAN" muestra la IP; "Unirse" lista partidas y "Escribir la IP a mano" abre el diálogo.
  6. Opciones y Créditos muestran "Próximamente"; Esc vuelve con el foco donde estaba.
  7. "Salir" cierra el juego.
  8. F4 abre los atajos de prueba en la pantalla principal.
  9. Volver al menú desde la casa todavía no existe (es M3): se comprueba solo que entrar a la casa funciona igual.
- [ ] **Paso 3:** commit `Menú principal sobre el motor de UI (Opciones/Créditos/Salir, mismo flujo LAN)`.
- [ ] **Paso 4:** escribir `Doc/contexto_menus_M1_M2.md` (plantilla de `guia_documentacion_tecnica.md` §5.2), agregar
  una línea a `Doc/Memoria.txt` (fuera de git), commit `Docs: contexto de menús M1-M2`, y pasar la rama a `main` con
  fast-forward.

---

## Lo que NO entra en este plan (planes siguientes)

M3 pausa y volver al menú · M4 estilo TCTV, créditos, sonidos · M5 opciones (`ui_tab_bar`) · M6 reasignación
(`ui_bind`, `global.bindings`) · M7 editor táctil · M8 pruebas en celular. Cada uno tendrá su plan de implementación
cuando se cierre el anterior.
