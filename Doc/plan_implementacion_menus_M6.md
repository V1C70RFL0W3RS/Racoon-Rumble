# Menús M6: Controles en PC (reasignar teclas y botones) — Plan de implementación

> Ejecución nativa con autopruebas (`scr_selftest`) y capturas de la ventana. Diseño: `plan_menus.md` §6.8.

**Meta:** que cada jugador pueda cambiar las teclas y los botones del mando, con perfiles por dispositivo, captura
"presiona una tecla", aviso de conflictos y guardado.

## Decisiones
- **Capa de acciones** en `scr_player_input` (el único lugar que conoce teclado y mando): `global.bindings` =
  `{ keyboard1, keyboard2, gamepad }`, cada uno `{ acción: [códigos] }`. Los valores por defecto son los de hoy
  (`INPUT_PAD_*` pasan a ser los del perfil `gamepad`). `input_read_device` lee de ahí.
- **Acciones:** teclado = izquierda, derecha, arriba, abajo, saltar, disparar, agarrar/tirar, ragdoll, start.
  Mando = saltar, disparar (RT y RB), agarrar/tirar, ragdoll, start. El movimiento del mando (stick y cruz) queda fijo.
- **Fijo, no se reasigna (red de seguridad):** la navegación de los menús (flechas / WASD / Enter / Espacio / Esc;
  cruz / stick / A / B), irse de la casa (Retroceso / Select) y unirse (Espacio / Shift / A).
- **Conflictos:** una tecla no puede tener dos acciones en el mismo teclado ni en los dos perfiles de teclado (es el
  mismo teclado físico), salvo Start (Enter es Start de los dos). Al chocar: **Intercambiar / Reemplazar / Cancelar**.
  Reemplazar no se ofrece si deja Start sin tecla.
- **Captura:** "Presioná una tecla para Saltar (Esc cancela · 5 s)"; en el perfil Mando, un botón del mando.
- **Sin "ragdoll mantener/alternar":** el ragdoll ya es una apretada (se sale saltando).
- **Dónde:** Opciones › pestaña **Controles** › "Reasignar controles" (en el celular: "Próximamente", es M7) y la
  pausa › Controles (menú de la tele). Se guarda en `settings.json` (`bindings`) en cada cambio.

## Tareas
1. Capa de acciones + nombres de teclas + conflictos/asignar/restaurar + carga y guardado.
   Pruebas: defaults, conflicto en el mismo perfil y entre teclados, Start compartido, intercambiar, reemplazar que
   dejaría Start vacío, nombres, guardar y cargar.
2. Pantalla `menu_screen_controls()` (pestañas de perfil, filas `ui_bind`, Restaurar, Volver), captura y diálogo de
   conflicto (mismo estilo que la pantalla de origen: placas o menú de la tele). Prueba: resolver una captura.
3. Entradas desde Opciones y la pausa; capturas; revisión; commit; contexto y Memoria.
