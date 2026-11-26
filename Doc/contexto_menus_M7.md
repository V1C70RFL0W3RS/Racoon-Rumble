# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Menús — Parte M7 (editor de botones táctiles) COMPLETA (26 nov 2026), falta probar en un celular real
Plan: `plan_implementacion_menus_M7.md`. Commits: `89e611c` (editor) y el de arreglos de la revisión.
Rama `claude/read-instructions-context-22082c`, sin pasar a `main`.

## Qué hay
- **scr_touch:** `touch_layout()` = `touch_layout_compute(global.touch_layout)`. `global.touch_layout = { alpha, items:
  { dpad, jump, fire, grab, ragdoll: { x, y, s } } }` o `undefined` (el layout de siempre). `x, y` relativos al
  rectángulo seguro; `s` × el tamaño de siempre (0,75–1,5). SKIP sigue a SALTAR; START queda arriba al centro.
  Ningún botón con menos de 10 mm (`touch_min_radius`), también en el layout de siempre. Transparencia elegida
  (`touch_alpha`). Se carga validado (`touch_layout_load`) y se guarda en `settings.json`.
- Funciones: `touch_norm_from`, `touch_mirror`, `touch_resize`, `touch_overlaps` (entre botones y con START / ⏸),
  `touch_clamp_center` (el botón entero dentro de la pantalla).
- **Editor `menu_screen_touch_editor()`** (scr_menu_screens), a pantalla completa: barra arriba (Tamaño − / +,
  Opac. − / +, Diestro/Zurdo, Restaurar, Cancelar, Guardar); tocar un botón lo elige (aro amarillo), arrastrarlo lo
  mueve; encimados en rojo con aviso; START y el ⏸ atenuados. Edita una copia; Guardar la aplica y guarda.
- **Dónde:** Opciones › Controles › "Botones táctiles" (se ve con táctil: celular o F9 en PC; "Reasignar controles"
  se ve solo en PC) y la pausa del celular › Controles. El ⏸ invisible solo cierra la pausa en su pantalla raíz.

## Bugs encontrados y resueltos (revisión)
- Tocar la barra del editor en la pausa la cerraba sin guardar (zona del ⏸).
- La cruceta o un botón podían quedar medio fuera de la pantalla.
- El mínimo de 10 mm solo valía con un layout guardado.
- Un botón podía quedar sobre START o el ⏸ sin aviso.

## Pendiente, no bloqueante (minors de la revisión)
- "Restaurar" + Guardar guarda posiciones (no "el de siempre"): si cambia la proporción de la pantalla, se estira.
- La zona de toque de la cruceta en la partida (×1,45) es más grande que el aro del editor (×1,25).
- Al empezar a arrastrar, el centro salta al dedo.
- Con un mando como dueño de la pausa del celular, el editor no se puede usar (solo volver).

## Verificaciones
- `SELFTEST: 173 OK, 0 FALLAS`; capturas del editor en PC con táctil.
- **[PROBAR EN CELULAR]** con el teléfono: tamaños reales, arrastrar con el dedo, notch.

## Siguiente paso
- M8: pruebas en dispositivos (celular, tablet) cuando haya teléfono. Antes: que el usuario pruebe todo en PC y pasar
  la rama a `main`.
