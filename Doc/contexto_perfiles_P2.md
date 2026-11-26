# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Perfiles — Parte P2 (gorros, ropero, piso y tacho del mapa) COMPLETA (26 nov 2026), falta que el usuario la apruebe
Plan: `plan_implementacion_perfiles_P2.md`. Commits: `f9744fc` (catálogo y ropero), `071340b` (arte, piso, tacho),
`a6f6e72` (arreglos de la revisión). Rama `claude/perfiles-jugador-3e044f`.

## Qué hay
- **Catálogo (`scr_hats`):** `global.hats[i] = { id, rarity, source }`, `i` = frame de `spr_hats` (19 cuadros:
  0 sin gorro … 18). IDs: gorra, sombrero, corona_dorada, lana, cono, bolsa, fiesta, bandana, helice, vikingo,
  pirata, chef, casco_obra, copa, mago, corona_lata, calavera, tapa_tacho. Origen: `start` (gorra, lana), `shop`
  (12), `achievement` (corona_dorada, corona_lata, calavera, tapa_tacho). Precios `HAT_PRICE_*` 60 / 120 / 200.
  Nombres en `ui_es.json` (`hat.<id>`, `hat.none`).
- **Funciones:** `hat_id(i)`, `hat_index_of(id)`, `hat_get_name(i)`, `hat_price(i)`, `hats_with_source(src)`,
  `hats_indices_of(ids)`, `hats_owned_by(entrada)`, `player_owned_hats(i)`, `hat_cycle(lista, actual, dir)`.
- **Gorros de cada jugador:** perfil de este dispositivo → sus `hats`; jugador remoto (`device_type "net"`) → solo
  `owned_hats` (lo mandará su equipo en P5); invitado → iniciales. El ropero solo pasa por esa lista. Hasta P5
  nadie tiene perfil en la casa: todos ven Sin gorro, Gorra y Gorro de lana.
- Perfiles: al cargar se descartan IDs de gorros que no existen.
- **Piso:** no aparecen gorros (solo con `DEBUG_SHORTCUTS`, `spawn_items_init(_with_hats)`); "Gorro aleatorio" da
  equipo. Las rooms ya no lo usan; la lista del editor del spawner no tiene gorros.
- **Tacho del mapa** (`spr_trashcan`): 24×16, abierto, origen (12, 16); el spawner lo dibuja detrás de los objetos
  y el objeto sale por la boca (`y - sprite_height`) y cae. Spawners de los sandbox a escala 1.
- **Menú del celular:** usa `spr_menu_trashcan` (por ahora una copia del tacho viejo; el arte nuevo va en P4).
- **Arte:** `Doc/arte/perfiles/perfiles_pixelart.py` (gorros y tacho como dibujos en texto) y
  `Doc/arte/replace_gm_sprite.py` (reemplaza cuadros de un sprite existente sin el IDE).
- `NET_VERSION` 10.

## Bugs encontrados y resueltos (revisión)
- El menú del celular seguía usando `spr_trashcan` y el tacho quedó chiquito.
- Un jugador remoto con `profile_id` iba a recibir los gorros de un perfil de otro dispositivo.
- `NET_VERSION` sin subir con el catálogo nuevo.
- Caja de choque de `spr_hats` (manual) más chica que los gorros altos.
- Radio del spawner con poco margen ahora que el objeto sale 16 px más arriba (20 → 32).

## Pendiente, no bloqueante
- Revisar a mano en el IDE que cada spawner de los sandbox esté apoyado en el piso.
- La caja guardada de `spr_trashcan` no coincide con el dibujo (el IDE la recalcula al abrirlo).

## Verificaciones
- `SELFTEST: 252 OK, 0 FALLAS`.
- Capturas de la ventana: la casa con los 18 gorros (`RR_SMOKE_SCREEN=hats`), una ronda en un mapa con los tachos
  (`map`) y el menú del celular (`phone`).

## Siguiente paso
- P3: teclado en pantalla y nombre al azar.
