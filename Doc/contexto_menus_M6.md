# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Menús — Parte M6 (Controles en PC) COMPLETA (26 nov 2026), falta la prueba a mano del usuario
Plan: `plan_implementacion_menus_M6.md`. Commits: `a79f67d` (Controles) y el de arreglos de la revisión.
Rama `claude/read-instructions-context-22082c`, sin pasar a `main`.

## Qué hay
- **Capa de acciones** en `scr_player_input`: `global.bindings = { keyboard1, keyboard2, gamepad }`
  (`{ acción: [códigos] }`), por defecto los de siempre (`INPUT_PAD_*` son los del perfil Mando). `input_read_device`
  y `gamepad_fill_input` leen de ahí. Se guardan en `settings.json` (`bindings`) en cada cambio; inválidos = defaults.
- **Acciones:** teclado = izquierda, derecha, arriba, abajo, saltar, disparar, agarrar/tirar, ragdoll, start. Mando =
  saltar, disparar (RT y RB), agarrar/tirar, ragdoll. Fijos: movimiento del mando, Start del mando (pausa),
  navegación de menús, irse (Retroceso / Select), unirse (Espacio / Shift / A).
- **Asignar sin cuelgues:** `bindings_try` prueba la asignación sobre una copia y `bindings_valid` exige que no haya
  teclas repetidas en el mismo dispositivo (los dos teclados juntos; Start compartido permitido) y que cada teclado
  tenga Start. `bindings_assign` aplica solo si es válido. Restaurar un teclado que choca con el otro restaura los dos.
- **Pantalla `menu_screen_controls()`:** perfiles en pestañas; fila por acción (`ui_bind`: "Saltar: Espacio");
  captura "Presioná una tecla para: Saltar" (Esc o Select cancela, 5 s; teclas reservadas ignoradas); diálogo de
  conflicto con Intercambiar / Reemplazar (solo si quedan válidos) / Cancelar, con el mismo estilo que la pantalla
  (placas o menú de la tele). Desde Opciones › Controles y la pausa; en el celular "Próximamente" (M7).
- Las listas en columna se achican para entrar en pantalla (el menú de la tele de la pausa con 12 filas).

## Bugs encontrados y resueltos (revisión)
- Bucle infinito al revisar "Reemplazar" con más de un conflicto, y al "Intercambiar" una tecla que la acción ya tenía
  o con el Enter compartido → reescrito sobre una copia, sin bucles (prueba que recorre todas las combinaciones).
- Se podían capturar Start / Select / Retroceso / F4 / F9 (rompían la pausa o "irse"). Start del mando reasignado no
  movía la pausa → Start del mando fijo.

## Pendiente, no bloqueante (minors de la revisión)
- El diálogo nombra solo uno de los conflictos (p. ej. Enter es Start de los dos teclados).
- Start del teclado asignado a Alt no funciona (Alt+Enter = pantalla completa).
- En la pausa, la captura lee todos los teclados y mandos (no solo el de quien pausó).
- El cliente LAN entra a Controles por Opciones aunque la pausa del cliente no lo muestre.

## Verificaciones
- `SELFTEST: 156 OK, 0 FALLAS`; capturas: Controles en PC, esperando una tecla, y en la pausa (menú de la tele).

## Siguiente paso: M7 — Editor de botones táctiles (celular)
