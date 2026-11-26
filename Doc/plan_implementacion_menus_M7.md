# Menús M7: Editor de botones táctiles — Plan de implementación

> Ejecución nativa con autopruebas (`scr_selftest`) y capturas de la ventana (en PC con los botones táctiles
> prendidos, como F9). Diseño: `plan_menus.md` §6.8 (celular).

**Meta:** que en el celular cada jugador acomode los botones de la partida a su mano: moverlos, cambiarles el tamaño
y la transparencia, elegir diestro o zurdo, y guardar.

## Decisiones
- **Se editan:** la cruceta, Saltar, Disparar, Agarrar y Ragdoll. START (arriba al centro) y SKIP (donde Saltar)
  quedan como están.
- **Datos:** `global.touch_layout = { alpha, items: { dpad, jump, fire, grab, ragdoll: { x, y, s } } }` o `undefined`
  (= el layout de siempre). `x`, `y` son la posición del centro **relativa al rectángulo seguro** (0..1), así sirve
  en cualquier pantalla; `s` = tamaño (0,75–1,5 del tamaño base). Se guarda en `settings.json` (`touch_layout`).
- **Tamaño mínimo:** ningún botón queda con menos de 10 mm de diámetro (si el DPI es válido).
- **Editor** (pantalla propia, a pantalla completa, con el mismo motor): tocar un botón lo elige; arrastrarlo lo mueve
  (no sale del rectángulo seguro); barra con Tamaño − / +, Transparencia − / +, Diestro / Zurdo (espejo), Restaurar,
  Cancelar y Guardar. Si dos botones se pisan, se marcan en rojo y aparece un aviso (igual se puede guardar).
- **Dónde:** Opciones › Controles › "Botones táctiles" (se ve con táctil: celular o F9 en PC) y en la pausa del
  celular › Controles.

## Tareas
1. Layout editable en `scr_touch`: `touch_layout()` usa `global.touch_layout` si existe; conversión px ↔ relativo;
   espejo; detección de botones encimados; transparencia; carga y guardado. Pruebas: ida y vuelta px → relativo → px,
   espejo, encimados, guardar/cargar, transparencia, tamaño con tope.
2. Pantalla del editor (`menu_screen_touch_editor`) y entradas desde Opciones y la pausa. Capturas.
3. Revisión, commit, contexto y Memoria.
