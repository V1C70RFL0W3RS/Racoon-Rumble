# Perfiles P2: Gorros como datos, 14 gorros nuevos, ropero, sin gorros en el piso y tacho del mapa — Plan

> Ejecución nativa con autopruebas (`.superpowers/sdd/perfiles/run_game.sh`) y capturas de la ventana del juego
> (`RR_SMOKE_SCREEN`, PrintWindow). Revisión independiente al final. Diseño: `plan_perfiles.md` §6.7 y §6.11.

**Meta:** que cada gorro tenga ID, rareza, origen y precio como datos; que existan los 18 gorros; que el ropero
solo ofrezca los gorros que el jugador tiene; que en el piso ya no aparezcan gorros; y que el tacho del spawner
del mapa sea nuevo y a escala.

## Decisiones
- **Catálogo** `global.hats[i] = { id, rarity, source }` con `i` = frame de `spr_hats` (0 = sin gorro, `id ""`).
  Se mantiene `hat_index` numérico en `players_joined` y en la red (ya viaja así); los perfiles guardan el `id`.
  Orden: 0 sin gorro, 1 `gorra`, 2 `sombrero`, 3 `corona_dorada` (la Corona actual), 4 `lana`, y los nuevos
  5 `cono`, 6 `bolsa`, 7 `fiesta`, 8 `bandana`, 9 `helice`, 10 `vikingo`, 11 `pirata`, 12 `chef`, 13 `casco_obra`,
  14 `copa`, 15 `mago`, 16 `corona_lata`, 17 `calavera`, 18 `tapa_tacho`.
- `enum HAT_RARITY { NONE, COMMON, RARE, LEGENDARY }`; `source ∈ "start" | "shop" | "achievement"`.
  Iniciales: gorra, lana. Tienda común: sombrero, cono, bolsa, fiesta, bandana, helice. Rara: vikingo, pirata,
  chef, casco_obra. Legendaria: copa, mago. Logro: corona_dorada, corona_lata, calavera, tapa_tacho.
- Precios en `scr_config`: `HAT_PRICE_COMMON 60`, `HAT_PRICE_RARE 120`, `HAT_PRICE_LEGENDARY 200`.
- Nombres por clave `hat.<id>` en `ui_es.json` (y `hat.none` = "Sin gorro").
- **Gorros de cada jugador** (`player_owned_hats(i)` → índices, empieza con 0): si el jugador tiene `profile_id` y
  el perfil existe en este dispositivo → sus `hats`; si trae `owned_hats` (la red, P5) → esos; si no (invitado) →
  los iniciales. El ropero (`lobby_set_hat`) pasa solo por esa lista. Hasta P5 nadie tiene perfil en la casa, así
  que todos ven los iniciales.
- Al cargar perfiles se descartan los IDs de gorro que no están en el catálogo.
- **Piso:** los gorros salen del catálogo de spawners salvo con `DEBUG_SHORTCUTS` (para probar); los spawners de
  `rm_lobby` y `rm_map_sandbox*` que decían "Gorro aleatorio" pasan a "Equipo aleatorio"; la lista del editor de
  `obj_item_spawner` pierde las opciones de gorros.
- **Tacho del mapa** (`spr_trashcan`, mismo nombre: lo usa `obj_item_spawner`): 24×16, abierto y sin tapa,
  origen abajo al centro (12, 16). El objeto aparece en la boca: `spawn_item` crea en `y - sprite_height`.
- **Arte:** `Doc/arte/perfiles/perfiles_pixelart.py` dibuja los 14 gorros (16×16, contorno `(20,16,20)`, 3 tonos,
  apoyados en la fila 15 como los actuales) y el tacho. `Doc/arte/replace_gm_sprite.py` reemplaza los cuadros de
  un sprite existente (conserva carpeta y colisión; tamaño y origen opcionales).

## Tareas
1. **Catálogo y ropero.** Pruebas: `test_hats_catalog` (18 + sin gorro, IDs únicos, `hat_index_of("lana") == 4`,
   precio de `mago` 200, `corona_dorada` sin precio), `test_hats_owned_guest` (invitado → `[0, 1, 4]`),
   `test_hats_owned_profile` (jugador con perfil que tiene `cono` → incluye 5), `test_lobby_hat_cycles_owned`
   (desde 0, `+1` → 1, `+1` → 4, `+1` → 0, `-1` → 4), `test_profiles_unknown_hat_dropped`.
2. **Arte de gorros.** Script, 19 cuadros en `spr_hats`, lámina de vista previa; captura del ropero / de la vista.
3. **Piso y tacho del mapa.** Prueba `test_spawn_no_hats` (sin `DEBUG_SHORTCUTS` el grupo de gorros está vacío —
   se prueba la función que arma la lista con un parámetro); rooms; sprite nuevo; captura de un mapa.
4. Revisión independiente, arreglos, `contexto_perfiles_P2.md`, Memoria, commit.
