# Perfiles P4: Menú — perfil del jugador 1, pantalla de Perfil, primera vez y tacho nuevo — Plan

> Ejecución nativa con autopruebas y capturas de la ventana (`RR_SMOKE_SCREEN=profile*`, `phone`). Revisión
> independiente al final. Diseño: `plan_perfiles.md` §6.3 (menú), §6.6 (logros, solo los datos), §6.8, §6.11.

**Meta:** que el menú muestre el perfil del jugador 1 y lleve a la pantalla de Perfil (Resumen, Estadísticas,
Logros, Gorros), con cambiar / crear / renombrar / borrar; que la primera vez se cree un perfil; y que el mapache del
celular, con tu color y tu gorro, se pare sobre un tacho nuevo.

## Decisiones
- **Logros como datos ya en P4** (`scr_achievements`, `achievements_init()`), porque la pestaña Logros los muestra
  con su progreso. P6 solo agrega el "desbloquear" al repartir premios. `{ id, stat, goal, hat }`; `stat` se lee con
  `profile_stat(perfil, clave)` (`stats.*`, `"trophies"` o `"hats"` = cantidad de gorros). Textos en `ui_es.json`
  (`ach.<id>.name`, `.title`, `.desc`).
- **Dibujar un mapache con un look** (`racoon_draw_look(color, hat, x, y, escala, frame, brazo)`, scr_show):
  `show_draw_racoon` pasa a usarla. La usan el menú y la pantalla de Perfil.
- **Pantalla de Perfil** (`menu_screen_profile()`): botones en columna a la derecha (`area`), contenido dibujado a la
  izquierda. Pestañas con `ui_tabs` (Q/E, LB/RB, tocar).
  - Resumen: título elegible (◀ ▶ entre los títulos de logros conseguidos, o "Sin título"), Cambiar perfil, Nuevo,
    Renombrar, Borrar (mantener; oculto si es el único), Volver. A la izquierda: mapache con su look, nombre,
    título, 🪙 monedas, 🏆 trofeos, 🎩 x/18, ⭐ x/10.
  - Estadísticas: lista de toda la vida + "tu peor enemigo" (más bajas en `killed_by`, o "Nadie").
  - Logros: lista con progreso (`Rey del pisotón 12/25`); conseguidos en dorado.
  - Gorros: grilla de los 18; los que no tiene en silueta con "?"; marca el puesto.
  - Se rearma cuando cambia la pestaña o el perfil (como Opciones).
- **Cambiar perfil** (`menu_screen_profile_pick()`): un botón por perfil (el activo marcado) + Nuevo + Volver.
- **Nuevo / Renombrar** con el teclado de P3 (nuevo: nombre al azar ya escrito; renombrar: el nombre actual).
- **Primera vez** (no hay perfiles): al abrir el menú se apila el teclado "Crea tu perfil" con un nombre al azar y
  **sin Cancelar** (opción `cancel: false` del teclado: no se ve el botón y atrás no hace nada).
- **Perfil en el menú principal:** botón nuevo "Perfil" (ícono nuevo `UI_ICON.PROFILE` en `spr_ui_icons`): en PC
  una placa más en la columna; en el celular un ícono redondo arriba a la derecha. Además una **plaquita** tipo
  zócalo (nombre, título, 🪙, 🏆): en PC arriba a la izquierda; en el celular arriba del mapache. Tocar / hacer clic en
  la plaquita o en el mapache también abre Perfil.
- **Tacho del menú** (`spr_menu_trashcan`): arte nuevo 48×56, tacho metálico con abolladuras, tapa algo ladeada,
  brillo, pegatina "TC15" y una cáscara asomando; origen abajo al centro. El mapache se para en la tapa
  (`UI_MENU_CAN_LID` = px desde abajo hasta la tapa).

## Tareas
1. **Logros y dibujo del look.** Pruebas: `test_achievements_catalog` (10, IDs únicos, los gorros de logro existen
   en scr_hats), `test_profile_stat` (stats, trophies, hats), `test_profile_titles` (solo de conseguidos),
   `test_profile_worst_enemy`.
2. **Pantalla de Perfil y elegir perfil.** Pruebas: `test_profile_screen_tabs` (cada pestaña arma sus ítems; Borrar
   oculto con un solo perfil), `test_profile_screen_new` (Nuevo → teclado → OK crea y activa),
   `test_profile_screen_rename`, `test_profile_screen_delete` (mantener borra y el activo pasa al otro),
   `test_profile_pick` (elegir cambia el activo), `test_profile_title_cycle`.
3. **Menú: botón, plaquita, primera vez.** Pruebas: `test_menu_first_time` (sin perfiles → teclado sin Cancelar;
   OK crea y vuelve al menú), `test_menu_has_profile_button`. Capturas PC y celular.
4. **Tacho nuevo + mapache con tu look.** Arte, sprite, captura del celular.
5. Revisión independiente, arreglos, contexto, Memoria, commit.
