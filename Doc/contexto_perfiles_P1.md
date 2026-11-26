# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Perfiles — Parte P1 (guardado de perfiles) COMPLETA (26 nov 2026), falta que el usuario la apruebe
Diseño: `plan_perfiles.md` (aprobado) + `ADR-009-perfiles.md`. Plan: `plan_implementacion_perfiles_P1.md`.
Commits: `5f6bc43` (datos y altas/bajas), `87d2d0d` (guardado y limpieza), `c253c78` (arreglos de la revisión).
Rama `claude/perfiles-jugador-3e044f`, que sale de la rama de menús (M1–M7, sin pasar a `main`).

## Qué hay
- **`scr_profiles`** (nuevo): `global.profiles = { version, next_id, active, list }` en `profiles.json` (área de
  guardado, aparte de `settings.json`). `global.profiles_file` = la ruta (las autopruebas usan
  `selftest_profiles.json`). Se carga en `obj_game_manager` (`profiles_init()`, después de la paleta y los gorros).
- **Perfil:** `{ id, name, color, hat, coins, trophies, hats, achievements, title, shop: { stock, sold }, stats }`.
  Gorros y logros por ID de texto. Empieza con `PROFILE_START_HATS = ["gorra", "lana"]` (esos IDs los crea P2).
- **Funciones para las otras partes:** `profile_get(id)`, `profiles_count()`, `profile_create(nombre) → id | -1`,
  `profile_rename(id, nombre) → bool`, `profile_delete(id) → bool`, `profile_set_active(id) → bool`,
  `profile_name_clean(s)`, `profile_name_free(nombre, except_id)`, `profile_changed() → bool` (guarda; llamarla
  después de tocar un perfil desde otro módulo).
- **Reglas:** máx. 8 perfiles; nombre limpio en mayúsculas (A–Z, Ñ, Á É Í Ó Ú Ü, 0–9, espacios simples),
  máx. 12 letras, único; los ids nunca se reusan; no se borra el único; borrar el activo pasa el activo al primero.
- **Guardado seguro:** borra el `.tmp` viejo → escribe `.tmp` → renombra el principal a `.bak` → renombra el `.tmp`
  al principal. Carga: principal → `.tmp` → `.bak` → vacío. Una versión distinta se carga igual.
- **Limpieza al cargar** (archivo editado a mano): perfiles sin id entero (1 … 10⁹) o sin nombre se descartan,
  repetidos por id o nombre también; números a enteros ≥ 0; gorro puesto que no tiene → sin gorro; título de un
  logro que no tiene → ninguno; surtido solo texto y "vendido" del mismo largo; `active`/`next_id` corregidos.
- `tv_data_load` ya no cierra el juego si un archivo existe pero no se puede leer.

## Bugs encontrados y resueltos (revisión)
- Si no se podía hacer la copia `.bak`, igual se borraba el principal; un corte entre pasos cargaba el `.bak`
  viejo aunque el `.tmp` estaba completo. Ahora es por renombres y se carga el `.tmp`.
- Un `.tmp` viejo podía pasar por recién escrito.
- Ids o `next_id` gigantes repetían ids (precisión de los números).
- Gorro puesto, título y surtido no se validaban.
- Las pruebas de perfiles dependían del orden (archivos de la prueba anterior).

## Pendiente, no bloqueante (minors de la revisión)
- Con una versión más nueva del archivo, o con más de 8 perfiles, la limpieza descarta en silencio y el próximo
  guardado lo pisa.
- `killed_by` usa nombres: si alguien se renombra, sus bajas quedan separadas. Decidir en P6.
- `profile_create` no dice por qué falló (vacío / repetido / lleno): agregar el motivo cuando la UI lo necesite (P3/P4).
- Verificar que la fuente tenga Ñ y vocales con tilde (P3/P4).
- `file_rename` en Android: probar en el teléfono (M8).

## Verificaciones
- `SELFTEST: 228 OK, 0 FALLAS` (173 de los menús + 55 de perfiles), compilando con Igor.
- Mutaciones (sin `.bak`, sin limpieza, sin renombrar) hacen fallar las pruebas.
- Juego en modo humo con y sin `profiles.json`: arranca sin errores.

## Siguiente paso
- P2: catálogo de gorros como datos (IDs `gorra`, `lana`, …), 14 gorros nuevos, ropero solo con los propios,
  sin gorros en el piso y tacho nuevo del mapa.
