# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Perfiles — Parte P3 (teclado en pantalla y nombre al azar) COMPLETA (26 nov 2026), falta que el usuario la apruebe
Plan: `plan_implementacion_perfiles_P3.md`. Commits: `2dae75e` (teclado) y el de arreglos de la revisión.
Rama `claude/perfiles-jugador-3e044f`.

## Qué hay
- **Layout `"grid"` del motor de menús** (`ui_layout_grid`, `ui_layout_grid_fit`): celdas iguales en `cols` columnas,
  `span` para ocupar varias; si no entra (celular bajo) las filas se achican hasta lo mínimo tocable. La
  navegación del motor anda sola. Sirve también para la tienda y las grillas de gorros/logros.
- `ui_button(..., { raw: true })`: la etiqueta se dibuja tal cual (letras del teclado).
- **`menu_screen_keyboard({ title, value, on_ok(menu, nombre) → "" o clave de error, on_cancel(menu), except_id })`**
  (scr_menu_screens): letras A–Z y Ñ, Espacio, Borrar, Al azar, Cancelar, OK; el nombre grande arriba y el error en
  rojo. `on_ok` cierra la pantalla si sale bien; si devuelve un error, la pantalla sigue y lo muestra.
- **Teclado físico** (`keyboard_physical_ok`): solo sin dueño o con dueño "keyboard", y nunca en el celular. Lo
  tecleado se agrega y el foco pasa a OK (Enter confirma); Retroceso borra; con letras apretadas no se navega
  (`keyboard_nav_filter`); lo tecleado con la pantalla tapada se descarta. Esc / B / atrás de Android = Cancelar.
- **scr_profiles:** `keyboard_append`, `keyboard_backspace`, `profile_name_error(nombre, except_id, creando)` →
  `""` / `profile.err_empty` / `profile.err_taken` / `profile.err_full`, `profile_random_name(except_id, evitar)`
  con `names.a` + `names.b` de `ui_es.json` (12 letras máx., libre, distinto del que se ve).
- Las fuentes (`fnt_body`, `fnt_title`) ya tenían Ñ y vocales con tilde.

## Bugs encontrados y resueltos (revisión)
- Mantener W/A/S/D movía el foco mientras se escribía (y Enter podía escribir otra letra).
- En el celular, el "atrás" de Android borraba letras y nunca cancelaba.
- En un celular bajo la grilla se salía por abajo.
- Teclas tecleadas con otra pantalla encima (o por Teclado 2) se colaban en el nombre.
- "Al azar" podía borrar lo escrito o repetir el mismo nombre; `on_ok` sin respuesta rompía el dibujo.

## Pendiente, no bloqueante
- El cursor "_" se ve aunque ya haya 12 letras.
- **Para P5:** mientras un jugador escribe en la casa, su personaje no tiene que leer WASD/Espacio.

## Verificaciones
- `SELFTEST: 294 OK, 0 FALLAS`.
- Capturas de la ventana (`RR_SMOKE_SCREEN=keyboard` y `keyboard_touch`).

## Siguiente paso
- P4: menú — plaquita del jugador 1, pantalla de Perfil (4 pestañas), primera vez (crear perfil) y tacho nuevo
  del menú (`spr_menu_trashcan`).
