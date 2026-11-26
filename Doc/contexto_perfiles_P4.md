# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Perfiles — Parte P4 (menú y pantalla de Perfil) COMPLETA (26 nov 2026), falta que el usuario la apruebe
Plan: `plan_implementacion_perfiles_P4.md`. Commits: logros y look, pantalla de Perfil (`3c7ec69`) y arreglos de la
revisión. Rama `claude/perfiles-jugador-3e044f`.

## Qué hay
- **Logros como datos** (`scr_achievements`, adelantado de P6 porque la pestaña los muestra): 10 logros
  `{ id, stat, goal, hat }`, `achievement_get`, `achievement_progress`, `achievement_done`. Textos `ach.<id>.*`.
  Desbloquearlos al repartir premios queda para P6.
- **scr_profiles:** `profile_stat` (estadística, "trophies" o "hats"), `profile_titles`, `profile_title_cycle`,
  `profile_worst_enemy`; al cargar se descartan logros que no existen.
- **`racoon_draw_look(color, gorro, …)`** (scr_show): un mapache con un look sin ser jugador; `show_draw_racoon`
  la usa.
- **Pantalla de Perfil** (`scr_menu_profile`, `menu_screen_profile`): "Ficha del vecino" con pestañas Resumen
  (mapache con tu look, nombre, título, monedas, trofeos, gorros x/18, logros x/10; botones Título < >, Cambiar
  perfil, Nuevo, Renombrar, Borrar manteniendo, Volver), Estadísticas (con "tu peor enemigo"), Logros (con
  progreso, conseguidos en dorado) y Gorros (colección; los que no tienes en silueta con "?", el puesto con marco).
  La columna se achica para entrar (`fit`) y el texto se achica o va en dos columnas para no salirse del panel.
- **Elegir perfil** (`menu_screen_profile_pick`): placas en PC, grilla de 2 en táctil.
- **Primera vez** (`menu_main_first_time`): sin perfiles, el teclado "Crea tu perfil" con un nombre al azar y sin
  Cancelar (opción `cancel: false` del teclado). También al volver al menú principal.
- **Menú principal:** botón "Perfil" (ícono nuevo `UI_ICON.PROFILE`, cabeza de mapache, en `spr_ui_icons`); la
  plaquita del jugador 1 (nombre, título, monedas, trofeos): en PC arriba a la izquierda, en el celular a la
  izquierda bajo el logo. Apretar y soltar en la plaquita (o en el mapache, en el celular) abre la ficha, nunca si
  el toque cae en un botón.
- **Tacho nuevo del menú** (`spr_menu_trashcan`, 48×56): abollado, tapa ladeada con manija, pegatina TC15 y cáscara
  de banana; el mapache del perfil (su color y su gorro) se para en la tapa (`UI_MENU_CAN_LID`).
- Motor: `text_fit_scale` (scr_ui_draw); columna con `fit: true` se achica aunque tenga `area`.

## Bugs encontrados y resueltos (revisión)
- En el celular la ficha, la lista de perfiles y los textos no entraban en la pantalla.
- La plaquita en el celular chocaba con los íconos y el mapache y robaba toques (abría la ficha al tocar Opciones).
- Foco al cambiar de pestaña y después de borrar; "Nuevo" visible con 8 perfiles; títulos de logros borrados.

## Pendiente, no bloqueante
- Con la primera vez (sin Cancelar), OK queda solo en una fila nueva del teclado (visual).
- El foco de la ficha arranca en las pestañas; "tu peor enemigo" con empate depende del orden de las claves.
- Probar en un teléfono real (M8): medidas en mm, notch.
- Tu `settings.json` tiene los botones táctiles prendidos (por eso el menú de PC se ve como el del celular: F9).

## Verificaciones
- `SELFTEST: 352 OK, 0 FALLAS`.
- Capturas de la ventana: las 4 pestañas (`RR_SMOKE_SCREEN=profile0..3`), menú de PC (`main_profile`), celular
  (`phone_profile`) y primera vez (`first_time`). Las capturas usan perfiles de ejemplo en un archivo aparte.

## Siguiente paso
- P5: casa — elegir perfil / invitado / nuevo al unirse, nombre en shows y podio, y LAN (el cliente manda su perfil).
