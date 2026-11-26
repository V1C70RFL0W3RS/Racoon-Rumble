# Perfiles P3: Teclado en pantalla y nombre al azar — Plan de implementación

> Ejecución nativa con autopruebas y captura de la ventana (`RR_SMOKE_SCREEN=keyboard`). Revisión independiente al
> final. Diseño: `plan_perfiles.md` §6.4.

**Meta:** una pantalla de teclado que sirva con mando, mouse, dedo y teclado físico, con botón de nombre al azar,
lista para que P4 (crear / renombrar perfil en el menú) y P5 (crear perfil en la casa, con `owner`) la usen.

## Decisiones
- **Layout nuevo del motor: `"grid"`** (`ui_layout_grid(items, area, cols, row_h, gap)`): celdas de igual ancho,
  `cols` columnas, un ítem puede ocupar varias (`span`). La navegación del motor ya funciona por posición, así que
  arriba/abajo/izquierda/derecha andan solas. También sirve para la tienda y la grilla de logros/gorros (P4, P7).
- **Pantalla `menu_screen_keyboard(opts)`** (scr_menu_screens). `opts = { title, value, on_ok(m, nombre) → "" o
  clave de error, on_cancel(m) }`. Teclas:
  ```
  A B C D E F G H I J
  K L M N Ñ O P Q R S
  T U V W X Y Z [ ESPACIO ]
  [ ⌫ ] [ 🎲 AL AZAR ] [ CANCELAR ] [ OK ]
  ```
  Arriba el nombre con cursor y, si OK falló, el error en rojo. `ui_button` gana la opción `raw` (dibuja la
  etiqueta tal cual, sin `text()`) para las letras.
- **Teclado físico** (si el dueño del menú no es un mando): lo escrito (`keyboard_string`) se agrega y el foco salta
  a OK (así Enter confirma); Retroceso borra (no cierra la pantalla). En ese frame no se navega (W/S/espacio no
  mueven el foco). Esc / B / atrás = Cancelar.
- **Lógica pura (scr_profiles):** `keyboard_append(valor, caracter)` (mayúsculas, Ñ y tildes, sin espacio al
  principio ni doble, máx. `PROFILE_NAME_MAX`), `keyboard_backspace(valor)`,
  `profile_name_error(nombre, except_id = -1, creando = false)` → `""`, `"profile.err_empty"`,
  `"profile.err_taken"` o `"profile.err_full"` (resuelve el minor de P1: la UI sabe por qué falló),
  `profile_random_name(except_id = -1)` → nombre libre de ≤ 12 letras armado con `names.a` + `names.b` de
  `ui_es.json` (o solo `names.a` si no entra), `""` si no queda ninguno.

## Tareas
1. **Grilla + lógica.** Pruebas: `test_layout_grid` (2 columnas, un `span 2` ocupa la fila), `test_keyboard_append`,
   `test_keyboard_backspace`, `test_profile_name_error`, `test_profile_random_name` (≤ 12, no vacío, libre aunque
   haya perfiles), `test_keyboard_screen` (apretar A, B, OK → `on_ok` recibe "AB"; error → la pantalla sigue con el
   error), `test_keyboard_grid_nav` (abajo desde A → K; derecha desde J no se sale).
2. **Pantalla, textos y humo.** `menu_screen_keyboard`, claves `keyboard.*`, `profile.err_*`, `names.*`;
   `RR_SMOKE_SCREEN=keyboard` y captura.
3. Revisión independiente, arreglos, contexto, Memoria, commit.
