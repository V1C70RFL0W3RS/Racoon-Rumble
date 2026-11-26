# Plan: Menús del juego (principal, pausa, opciones, controles, créditos)

> Estado: **BORRADOR para aprobar** (25 nov 2026). No se programa nada hasta que el usuario lo apruebe.
> Base: rama al día con `main` (`e1e4618`). Decisión de arquitectura: `ADR-008-menus-como-datos.md`.
> Investigación de respaldo: `Doc/investigacion/reports/Diseño de menús y HUD multiplataforma.md`
> (las recomendaciones R1–R19 se citan como "R#").

---

## 1. Para qué y por qué

- Hoy **no hay forma de volver al menú principal** una vez que se entra a la casa (lo señaló la profesora):
  hay que cerrar la aplicación. Tampoco hay pausa.
- El menú actual (`rm_menu`, `scr_menu_main`) es texto verde suelto sobre negro: funciona con teclado, mando y
  toques, pero no se ve como el resto del juego (el canal TCTV) y no tiene Opciones, Créditos ni Salir.
- Los ajustes (`global.settings`) viven solo en memoria: se pierden al cerrar el juego.
- Los controles del teclado y del mando son fijos (`INPUT_PAD_*`, teclas en `input_read_device`); los botones
  táctiles no se pueden mover ni achicar.

**Objetivo:** un sistema de menús cómodo en PC, celular y tablet, con el estilo del canal TCTV, que sea la base
para ir agregando opciones sin tocar el motor (una opción nueva = una línea de datos).

## 2. Objetivos, no-objetivos y anti-objetivos

**Objetivos**
1. Menú principal: Jugar aquí, Crear partida LAN, Unirse a LAN, Opciones, Créditos, Salir (Salir solo en PC).
2. Pausa en la casa y en la partida: Continuar, Opciones, Controles, Volver al menú.
3. Opciones en 4 pestañas: Audio, Pantalla, Accesibilidad, Idioma (se van llenando después).
4. Controles: en PC, reasignar teclas y botones del mando; en celular, editor de botones táctiles.
5. Créditos con los nombres del equipo.
6. Ajustes guardados en un archivo que sobrevive al cerrar y a las actualizaciones.
7. Una sola navegación para teclado, mando, mouse y dedo.

**No-objetivos (por ahora)**
- Online por Internet, chat, cuentas.
- Otros idiomas además del español (queda todo **preparado**, pero solo se escribe `es`).
- Rediseñar el HUD de la partida (solo se ancla al margen seguro; el rediseño va aparte).
- Cambiar las reglas de partida: siguen en la PC de la casa y las cambia solo el host.

**Anti-objetivos (sería un fracaso aunque "funcione")**
- Que el menú tenga pantalla de carga o tarde en abrir (pedido explícito del usuario: no afectar el rendimiento).
- Que cada pantalla repita su propia navegación o su propio dibujo (va contra `Intrucciones.txt`).
- Que en el celular los botones o el texto queden chicos o debajo del notch.
- Que pausar en LAN congele a los demás jugadores.

## 3. Restricciones

- GameMaker LTS 2026 (IDE 2026.0.0.16), GML. PC (Windows) y Android; iOS quizás más adelante.
- Los **assets nuevos los crea el usuario vacíos en el IDE**; Claude escribe el código y el arte
  (`Doc/arte/...`, como hasta ahora). Ver la sección 9.
- **No hay teléfono para probar** (se rompió): lo que solo se puede verificar en el celular queda marcado
  **[PROBAR EN CELULAR]** y no bloquea las partes que se pueden probar en PC (botones táctiles con F9).
- LAN de host autoritativo (ADR-007): el cliente no decide nada de la partida.

## 4. Enfoques considerados

| Enfoque | A favor | En contra |
|---|---|---|
| **1. Menús como datos + un solo motor (ELEGIDO)** | Una opción nueva = una línea. PC y celular usan los mismos datos con distinto layout. La pausa usa el mismo motor. Crece sobre `ui_list` y `menu_option`, que ya existen. | Hay que hacer el motor antes de ver pantallas terminadas. |
| 2. UI Layers / Flex Panels del IDE | Se diseña visualmente. | API que cambió entre betas; difícil de manejar desde código. El foco con mando, la reasignación y el editor táctil igual van por código. Dos layouts duplicados (PC y celular). |
| 3. Una room y un objeto por pantalla | Fácil de entender al principio. | Repite navegación y dibujo en cada objeto. La pausa no puede ser una room. |

El usuario eligió el **1**, con la condición de que no afecte el rendimiento (sección 8).

## 5. Lo que decidió el usuario (tal como lo decidió)

- **Dos versiones, PC y celular:** mismas pantallas (mismos datos), distinto diseño. Y además la sección
  **Controles** cambia de contenido: en celular, personalizar los botones táctiles; en PC, reasignar teclas y
  botones del mando.
- **Estilo:** el **canal TCTV** (votado por el equipo), con los **botones de pixel art con relieve** del estilo
  arcade. Dentro de la tele se ve **Trash City de noche**.
- **Pausa:** mezcla de "carta de ajuste" (barras de colores, "Volvemos enseguida") con **la mano del mapache del
  color del jugador** sosteniendo un **control remoto**, cuyos botones son las opciones.
- **Reglas de pausa:**
  - Local: congela a todos; maneja el menú quien pausó.
  - LAN: no congela a nadie; el menú es solo de esa pantalla.
  - Host que vuelve al menú: cierra la sala para todos.
  - Cliente que vuelve al menú: se va él solo, con su lugar guardado por el "pase".
- **Créditos:** sí, en el menú principal.
- **Contenido de Opciones, Controles, Créditos y guardado:** "por el momento hagamos lo que propones" (sección 6).

## 6. Diseño

### 6.1 Arquitectura (ver ADR-008)

```
datos (qué hay)                 motor (cómo se maneja)              dibujo (cómo se ve)
scr_menu_screens  ──────────▶  scr_ui_menu  (pila de pantallas,  ─▶ scr_ui_widgets (botón, deslizador,
  una función por pantalla        foco, input unificado,               selector, interruptor, tecla)
  que devuelve un struct          layout PC / celular)              scr_ui_theme  (tele TCTV, Trash City,
                                                                      carta de ajuste, mano con control)
global.settings ◀── scr_settings (cargar / guardar settings.json)
global.bindings ◀── scr_input_bindings (acciones → teclas/botones; lo lee input_read_device)
global.touch_layout ◀── scr_touch_editor (posición, tamaño, opacidad de cada botón táctil)
textos ◀── scr_text: text("menu.play") lee datafiles/ui_es.json
```

- **Un solo motor, dos dueños:** `obj_menu_controller` (en `rm_menu`) y `obj_pause` (se crea encima de
  cualquier room de juego) tienen cada uno una **pila de pantallas** del mismo motor. No hay otra lógica de menús.
- **`scr_menu_main` queda como "acciones"** del menú principal (local / host / join / browse): el flujo de red
  que ya funciona no se reescribe, solo se cuelga de los ítems nuevos.
- **`scr_menu_options` (menús en el mundo: PC del host, ropero) no se toca** en esta fase. Su formato de opción
  (`label`, `get`, `step`) es la semilla de los componentes; unificarlos es un pendiente opcional.

### 6.2 Una pantalla como datos

```gml
// scr_menu_screens: cada pantalla es una función que devuelve un struct. Ejemplo (Audio):
function menu_screen_audio() {
    return {
        title: "options.audio",                 // clave de texto (ui_es.json), no texto suelto
        items: [
            ui_slider("options.master", "master_volume", 0, 1, 0.1),
            ui_slider("options.music",  "music_volume",  0, 1, 0.1),
            ui_slider("options.sfx",    "sfx_volume",    0, 1, 0.1),
        ],
        on_close: settings_save,                // guarda al salir de la pantalla, no en cada cambio
    };
}
```

- **Componentes** (`scr_ui_widgets`): `ui_button(label, act)`, `ui_slider`, `ui_choice` (< valor >),
  `ui_toggle`, `ui_bind` (tecla a reasignar), `ui_tab_bar`. Todos con el mismo contrato:
  `step(item, nav)` y `draw(item, rect, focused)`.
- Un ítem puede tener `visible: function() {...}` (p. ej. "Salir" y la opción "Modo" de Pantalla solo en PC:
  `window_is_desktop()`). La **pestaña** Pantalla se ve en todas las plataformas: en el celular tiene Tamaño de
  interfaz y Margen de pantalla (el arreglo del notch).
- **Una pestaña nueva u opción nueva = una línea** en su función. El motor no cambia.

### 6.3 Navegación unificada (R6, R7)

- **Un solo foco.** Flechas/W-S, cruceta o stick lo mueven (con la repetición `nav_repeat` que ya existe);
  izquierda/derecha cambian el valor de deslizadores y selectores; LB/RB o Q/E cambian de pestaña.
- **Mouse:** pasar por encima mueve el foco; **el clic activa al soltar** (arrastrar fuera cancela).
- **Dedo:** tocar activa al soltar; en los deslizadores se arrastra.
- **Confirmar / volver:** Enter-Espacio / A, Esc / B / botón atrás de Android.
- **El foco se recuerda** al volver de una sub-pantalla.
- **"Dispositivo activo"** = el último que se usó de verdad (prioridad táctil > teclado/mouse > mando, y baja de
  prioridad tras ~5 s sin uso). Decide **qué ayudas se muestran** abajo ("[ENTER] elegir" o "(A) elegir") y si
  se dibujan los botones táctiles.
- **Red de seguridad:** flechas + Enter + Esc y cruceta + A + B navegan los menús **siempre**, aunque se hayan
  reasignado los controles de juego. Así nadie queda encerrado.

### 6.4 PC vs celular: layouts y escala (R10, R12, R13)

- **PC:** una columna de botones centrada dentro de la tele; ayudas de teclas abajo.
- **Celular / tablet:** grilla de 2 columnas de botones grandes; engranaje ⚙ arriba a la derecha; sin "Salir".
- **Escala por milímetros, no por píxeles:** `ui_scale()` pasa a calcularse con `display_get_dpi_x()`
  (meta: texto de cuerpo ≈ 4,6 mm y botones ≥ 10 mm en celular), siempre en **escala entera** (las fuentes pixel
  quedan nítidas), multiplicada por el ajuste **Tamaño de interfaz** (100 / 150 / 200 %).
  Si el DPI llega raro (0 o absurdo) se usa la fórmula actual `floor(alto/360)` como respaldo.
  **[PROBAR EN CELULAR]** que `display_get_dpi_x()` devuelve un valor real en 2 teléfonos y 1 tablet.
- **Margen seguro:** GameMaker no tiene una función nativa para el notch. Se usa un **margen simétrico** (por
  defecto 4 % en celular, 0 en PC) ajustable en Opciones › Pantalla. Los menús, el HUD y los botones táctiles se
  anclan a ese rectángulo (`ui_safe_rect()`), no al borde de la pantalla.

### 6.5 Menú principal (estilo TCTV)

**Dos capas, cada una con su escala** (decisión de Claude, tras la revisión):
- **El fondo** (marco de la tele + Trash City) es pixel art a escala entera. El **marco es nine-slice** y ocupa
  **todo el rectángulo seguro**, sea 16:9, 20:9 o 4:3: en el celular la tele "es" la pantalla, no una tele chica con
  bordes negros. Trash City se dibuja a la escala entera que mejor llena el interior y se recorta o se extiende a
  los costados (más ciudad en pantallas anchas, como la cámara del juego).
- **Botones, textos y ayudas** van encima, en la capa GUI, a **su propio tamaño físico** (`ui_scale` por
  milímetros, 6.4). No dependen de la escala del fondo. Por eso `spr_ui_button` es nine-slice y el logo se dibuja a
  la escala entera más grande que entre en su franja.

```
┌──────────────────────────── marco de la tele (spr_menu_tv_frame) ───┐
│ TC15                                                       EN VIVO  │
│        RACOON RUMBLE  (logo)                         luna           │
│  reflector ╲        [ JUGAR AQUÍ        ]         ╱ reflector       │
│                     [ CREAR PARTIDA LAN ]                           │
│   ▟▙  ▟█▙  edificios[ UNIRSE A LAN      ] ▟█▙ ventanas que se prenden│
│                     [ OPCIONES          ]                           │
│   🗑 mapache cruza   [ CRÉDITOS          ]        🗑                 │
│                     [ SALIR             ]  (solo PC)                │
│   [W/S] mover  [ENTER] elegir  [ESC] volver   (cambia según el control) │
│ ▓ ÚLTIMA HORA: mapache roba pizza entera en Trash City ···  (zócalo)│
└──────────────────────────────────────────────────────────────────────┘
```

- **Fondo dentro de la tele:** Trash City de noche en capas (cielo, luna, edificios, ventanas, basureros) a escala
  entera de 320x180, más 2 reflectores que se mueven, ventanas que se prenden al azar y un mapache que cruza
  cada tanto. Encima, las líneas de TV con el `sh_crt` que ya existe (o un sprite de líneas si el shader pesa
  en el celular).
- **Zócalo:** frases de `tv_es.json` (reutiliza el zócalo de `scr_tv`).
- **Las sub-pantallas** (unirse, LAN, opciones, créditos) **se ven dentro de la misma tele**; solo cambia el
  contenido. El fondo sigue animado.
- **Créditos:** los nombres suben como el cierre de un programa, con "Gracias por ver TC15" al final.
  Los nombres salen de `ui_es.json` (sección `credits`) para cambiarlos sin tocar código.

### 6.6 Pausa

```
LOCAL (el juego se congela y se tapa)          LAN, cliente (el juego sigue, barras al 35 %)
┌──────────────────────────────────────┐       ┌──────────────────────────────────────┐
│█ █ █ █ █ █ █  barras de colores      │       │ (partida visible detrás)             │
│ ┌────────────────┐        ✋📺        │       │ ┌────────────────┐        ✋📺        │
│ │ ❚❚ PAUSA        │   control remoto  │       │ │ ❚❚ PAUSA        │   [CONTINUAR]     │
│ │ Volvemos enseguida│ [CONTINUAR]     │       │ │ La partida sigue│   [OPCIONES]      │
│ │ Pausó: Jugador 2 │  [OPCIONES]      │       │ └────────────────┘   [SALIR]         │
│ └────────────────┘   [CONTROLES]      │       └──────────────────────────────────────┘
│                      [VOLVER AL MENÚ] │
└──────────────────────────────────────┘
```

- **Cómo se abre:** Esc (teclado), Start (mando), botón ⏸ táctil arriba al centro (dentro del margen seguro),
  botón atrás de Android.
  - Se puede pausar en **la casa**, **la partida** y **los shows**. **No en el podio** (ahí Start/Enter ya es
    "seguir" del host y el podio tiene su propia votación).
- **Mano:** `spr_pause_hand` (mano de mapache sosteniendo el control remoto), coloreada con `sh_player_tint` y el
  `color_index` de quien pausó, como el resto del mapache.
- **Quién maneja el menú en local:** solo el dispositivo que pausó (su teclado o su mando; con dedo, la pantalla).
  Los demás no pueden mover el foco. Si ese mando se desconecta, cualquiera puede continuar.
- **Cómo se congela en LOCAL** (decisión técnica, ver ADR-008): `instance_deactivate_all(true)` dejando activos
  solo `obj_game_manager`, `obj_camera_controller` y `obj_pause`, más `audio_pause_all()`. Al continuar,
  `instance_activate_all()` y `audio_resume_all()`.
  - **Por qué así y no con una variable de pausa en cada objeto:** en local las barras tapan toda la pantalla,
    así que no hace falta dibujar el mundo congelado; y no hay que tocar decenas de objetos (jugador, armas,
    cajas, proyectiles, shows). Hoy ningún objeto se desactiva a propósito, así que `instance_activate_all` no
    despierta nada que debía seguir dormido.
  - **Excepción: `obj_game_manager` sigue activo** y en su Step corre `match_update()` (cuenta regresiva, fin de
    ronda: podría cambiar de room con la pausa abierta), `tv_update()` y, en su Draw GUI, `highlights_update()`.
    Esas tres llamadas se saltan mientras `pause_is_frozen()` sea verdadero (una condición en un solo lugar).
    La red, la ventana, el tamaño de la GUI y el input táctil siguen corriendo.
  - Riesgo conocido: los `call_later` / time sources siguen corriendo. Hoy solo hay uno (centrar la ventana).
    Si aparecen más, se pausan explícitamente.
- **Cómo funciona en LAN (no congela):** nada se desactiva. Mientras la pausa está abierta, el input de los
  jugadores de esa pantalla llega como `input_empty()` (el mapache se queda quieto, como con el mando desconectado).
  El host además recibe en su pausa **"Cerrar la sala"** en lugar de "Volver al menú".
- **Volver al menú (con confirmación "¿Seguro?"):**
  - Local: `lobby_reset()`, se borra `global.match` y `room_goto(rm_menu)` en la pantalla principal.
  - Host LAN: confirmación fuerte ("Se cerrará la sala para todos"); avisa a los clientes y cierra la red.
    Los clientes vuelven a la pantalla de búsqueda con el motivo "El host cerró la partida" (sin reintentar).
  - Cliente LAN: confirmación ligera; se desconecta. Su "pase" queda guardado (puede volver con su lugar).
- **Botón atrás de Android en cascada** (R5): en partida/casa/show abre la pausa; en una sub-pantalla vuelve
  una; en la pausa la cierra; en el título pregunta "¿Salir del juego?".
  **[PROBAR EN CELULAR]** que el gesto atrás de Android 15+ sigue llegando como `vk_backspace`.
  Nota: en PC la tecla Retroceso sigue siendo "mantener para irse de la casa" (`leave_held`); la pausa con
  teclado es **Esc**.

### 6.7 Opciones (primera versión, se llena después)

| Pestaña | Opciones | Dónde se aplica |
|---|---|---|
| **Audio** | Volumen general · Música · Efectos | `scr_audio` (agregar `master_volume`) |
| **Pantalla** | Modo (Ventana / Sin bordes / Pantalla completa, solo PC) · Tamaño de interfaz 100/150/200 % · Margen de pantalla 0–8 % | `window_set_mode`, `ui_scale`, `ui_safe_rect` |
| **Accesibilidad** | Intensidad de sacudida 0–100 % · Reducir destellos · Puntitos de munición | `scr_camera`/`scr_fx`, `show_ammo_pips` |
| **Idioma** | Español (único por ahora; la lista sale de los `ui_*.json` que existan) | `scr_text` |

- Se aplican **en vivo** (se ve/oye el cambio al instante) y se guardan **al salir de la pantalla**.
- Cada pestaña tiene **"Restaurar valores"** (mantener confirmar 1 s, para no borrar sin querer).

### 6.8 Controles

**PC (teclado y mando) — reasignar** (R8, R9)
- **Capa de acciones:** `input_read_device` deja de tener teclas escritas a mano y lee `global.bindings`:
  `{ keyboard1: { jump: [vk_space], fire: [ord("V")], ... }, keyboard2: {...}, gamepad: {...} }`.
  Los valores por defecto son los de hoy (`INPUT_PAD_*` pasan a ser los defaults del perfil `gamepad`).
- **Perfiles por dispositivo, no por jugador:** "Teclado 1", "Teclado 2" (el `keyboard2` TEMPORAL pasa a ser
  oficial), "Mando" (todos los mandos comparten perfil en esta versión).
- **Pantalla:** lista de acciones (Saltar, Disparar, Agarrar/Tirar, Ragdoll, Arriba, Abajo, Izquierda, Derecha,
  Start) con su tecla. Elegir una → "Presiona una tecla… (Esc para cancelar)", con 5 s de tiempo.
  Si esa tecla ya la usa otra acción **de cualquier perfil de teclado** → diálogo
  **Intercambiar / Reemplazar / Cancelar**. Nunca se resuelve en silencio.
- **Ragdoll:** opción "mantener / alternar".
- **No se puede dejar sin tecla:** Start ni la navegación básica de menús (red de seguridad, 6.3).
- **[PROBAR EN CELULAR / con mandos]** qué devuelve `gamepad_get_description` para mostrar íconos Xbox o
  PlayStation; mientras tanto se muestran íconos genéricos (A/B/X/Y).

**Celular — editor de botones táctiles** (R11)
- Se entra a una pantalla que muestra la partida de fondo con los botones táctiles encima.
- Tocar un botón lo **selecciona**; arrastrarlo lo **mueve** (no puede salir del margen seguro).
- Deslizadores de **tamaño** (75–150 %) y **opacidad** (20–90 %; hoy `TOUCH_ALPHA` es fijo).
- Presets **Diestro / Zurdo** (espejo) y **Restaurar**. Aviso si dos botones se pisan.
- **Guardar / Cancelar.** Las posiciones se guardan **relativas al rectángulo seguro** (sirven en otro tamaño de
  pantalla). El tamaño base del botón pasa a medirse en milímetros (≥ 10 mm), no en fracción de la pantalla.
- En PC se puede probar con F9 (botones táctiles con el mouse), como hoy.

### 6.9 Guardado de ajustes (R1)

- Archivo **`settings.json`** en el área de guardado del juego (en Windows `%localappdata%\<juego>`, en Android
  el sandbox de la app). Junto al `red.ini` del pase, que no se toca.
- Contenido: `{ "version": 1, "settings": {...}, "bindings": {...}, "touch_layout": {...} }`.
- **Al cargar:** se arma todo con los valores por defecto (`settings_init`) y encima se copian **solo las claves
  que existen y tienen el tipo correcto**. Así una actualización que agrega una opción no borra las demás, y un
  archivo roto no rompe el juego (se usan los valores por defecto).
- **Se guarda:** al salir de una pantalla de Opciones o Controles, y cuando Android manda la app al fondo.
  Nunca en cada frame.

### 6.10 Textos (preparado para otros idiomas, R17)

- `datafiles/ui_es.json` con todas las frases de los menús por clave (`"menu.play": "Jugar aquí"`).
- `text(key)` devuelve la frase; si falta, devuelve la clave (se nota en pantalla y no rompe).
- Nada de texto armado pegando pedazos ("Jugador " + n): se usan marcas como en `tv_es.json`
  (`"pause.who": "Pausó: Jugador {n}"`).
- Las fuentes ya cubren ñ, tildes, ¿ y ¡ (caracteres 32–255).

### 6.11 Sonidos de UI

Cinco sonidos cortos en el bus de efectos (`audio_play_sfx`, que ya limita repeticiones): mover, confirmar,
volver, error, y "unirse" (ya existe el momento en la pantalla de unirse). Más el "clic" del control remoto al
abrir la pausa. Los genera Claude como los demás `snd_*`; el usuario crea los assets vacíos.

## 7. Orden de implementación (por partes, cada una se prueba y se cierra con su `contexto_menus_parteN.md`)

| Parte | Qué | Se prueba en | Depende de |
|---|---|---|---|
| **M1. Base** | `scr_settings` guarda/carga `settings.json`; `scr_text` + `ui_es.json`; `master_volume`. | PC | — |
| **M2. Motor** | `scr_ui_menu` (pila, foco, input unificado, dispositivo activo), `scr_ui_widgets`, layouts PC/celular, `ui_scale` por DPI con respaldo, `ui_safe_rect`. El menú principal **actual** pasa al motor (mismas pantallas, botones nuevos, sin el arte final todavía). | PC (+ F9 para táctil) | M1 |
| **M3. Pausa y volver al menú** | `obj_pause`: local (congela), LAN cliente/host, confirmaciones, ⏸ táctil, botón atrás en cascada, "Volver al menú" desde la casa y la partida. **Resuelve lo que señaló la profesora.** Con el arte provisional (barras + caja). | PC local; LAN cuando haya teléfono/otra PC | M2 |
| **M4. Estilo TCTV** | Tele, Trash City de noche animada, zócalo, botones finales, mano con control remoto, Créditos, sonidos de UI. | PC | M2, M3 |
| **M5. Opciones** | Pestañas Audio, Pantalla, Accesibilidad, Idioma; "Restaurar valores"; sacudida y destellos conectados a `scr_camera`/`scr_fx`. | PC | M2 |
| **M6. Controles PC** | Capa de acciones (`global.bindings`), pantalla de reasignación, conflictos, perfiles Teclado 1/2 y Mando, ragdoll alternar. | PC con teclado y mando | M1, M2 |
| **M7. Controles táctiles** | Editor de botones táctiles; tamaños en milímetros; presets. | PC con F9; **[PROBAR EN CELULAR]** | M1, M2 |
| **M8. Pruebas en dispositivos** | Matriz: monitor 1080p, ventana chica, celular 20:9 con notch, tablet 4:3/16:10 (R19). Todos los **[PROBAR EN CELULAR]**. | Cuando haya teléfono | todo |

M3 va antes del arte a propósito: lo urgente es poder volver al menú.

## 8. Rendimiento (condición del usuario)

- **Sin pantalla de carga ni tiempo de carga extra:** las pantallas son structs chicos que se crean al abrirlas
  (microsegundos). `settings.json` se lee una vez al arrancar (un archivo de pocos KB).
- **Dibujo:** el fondo de Trash City son unas pocas capas de sprites a escala entera + 2 reflectores; los botones
  son un sprite de 9 partes (nine-slice). Del mismo orden que la TV del lobby, que ya anda bien en el celular.
- **Texturas:** los sprites del menú van en su propio **Texture Group** (`tg_menu`) para no mezclarse con los
  de la partida; la pausa usa pocos sprites y van con los de la partida.
- **Pausa local:** desactivar instancias **ahorra** trabajo mientras está abierta.
- **CRT:** si `sh_crt` sobre toda la tele baja los fps en el celular, se cambia por un sprite de líneas
  (decisión en M4 midiendo con el debug overlay).

## 9. Assets que debe crear el usuario (vacíos, en el IDE)

| Tipo | Nombre | Parte | Notas |
|---|---|---|---|
| Script | `scr_text` | M1 | |
| Archivo incluido | `ui_es.json` (Included Files) | M1 | Claude escribe el contenido en `datafiles/`; el usuario lo agrega en el IDE si no aparece |
| Script | `scr_ui_menu`, `scr_ui_widgets`, `scr_menu_screens` | M2 | |
| Sprite | `spr_ui_button` (nine-slice, 3 cuadros: normal / foco / apretado) | M2 | |
| Sprite | `spr_ui_icons` (engranaje, pausa, flechas, íconos A/B/X/Y, teclas) | M2 | |
| Objeto | `obj_pause` | M3 | sin sprite, no persistente |
| Sprite | `spr_touch_pause` (2 cuadros, como los otros `spr_touch_*`) | M3 | |
| Script | `scr_ui_theme` | M4 | |
| Sprite | `spr_menu_tv_frame`, `spr_trashcity_sky`, `spr_trashcity_city`, `spr_trashcity_props` (basureros, mapache que cruza), `spr_menu_logo`, `spr_pause_bars`, `spr_pause_hand` | M4 | Claude dibuja en `Doc/arte/menus/` |
| Sonido | `snd_ui_move`, `snd_ui_confirm`, `snd_ui_back`, `snd_ui_error`, `snd_ui_remote` | M4 | Claude los genera en `Doc/sfx/` |
| Texture Group | `tg_menu` | M4 | Game Options › Texture Groups |
| Script | `scr_input_bindings` | M6 | |
| Script | `scr_touch_editor` | M7 | |

No hace falta ninguna room nueva: el menú sigue en `rm_menu` y la pausa es un objeto encima de la room actual.

## 10. Lo que se deja al que implemente (decisiones menores, marcadas como de Claude)

- Nombres internos exactos de funciones y claves de texto.
- Tiempos de animación: cursor instantáneo con micro-movimiento de 80–150 ms, paneles 150–250 ms, "volver" más
  rápido que "avanzar"; toda animación se puede saltar (R16).
- Cada cuánto cruza un mapache por el fondo y qué frases dice el zócalo del menú.
- Si "Controles" dentro de la pausa abre la misma pantalla que Opciones › Controles (propuesta: sí, la misma).

## 11. Pendientes y riesgos

- **[PROBAR EN CELULAR]:** `display_get_dpi_x`, gesto atrás de Android 15+, margen del notch, tamaño real del
  texto a ×3, `gamepad_get_description` en Android, rendimiento de `sh_crt`.
- **Nombres para Créditos:** el usuario los tiene que pasar.
- **Unificar** `scr_menu_options` (menús en el mundo) con los componentes nuevos: opcional, después de M5.
- **HUD de partida** (indicadores de jugador con número/forma además del color, R14): fuera de este plan.
- **Notch real:** si el margen fijo no alcanza, evaluar una extensión de Android mínima que lea el recorte (R12).
