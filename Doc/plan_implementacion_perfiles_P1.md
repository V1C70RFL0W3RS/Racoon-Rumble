# Perfiles P1: Guardado de perfiles (`scr_profiles`) — Plan de implementación

> Ejecución nativa con autopruebas (`scr_selftest`, compilando con Igor: `.superpowers/sdd/perfiles/run_game.sh`),
> revisión independiente al final de la parte. Diseño: `plan_perfiles.md` §6.1 y `ADR-009-perfiles.md`.

**Meta:** que existan perfiles guardados en `profiles.json`, que se puedan crear, renombrar, borrar y elegir, y que
un archivo roto o un cierre a mitad de guardado nunca hagan perder el progreso. Sin pantallas todavía (P4).

**Arquitectura:** un módulo nuevo `scr_profiles` con `global.profiles` (los datos) y `global.profiles_file` (la
ruta, para que las pruebas usen otro archivo). Todo cambio pasa por sus funciones y guarda en el momento. Los
otros sistemas (casa, premios, tienda) solo llaman a estas funciones.

## Restricciones de toda la parte
- GML de GameMaker LTS 2026, estilo de los módulos actuales: comentarios `///` en español, una responsabilidad.
- `PROFILES_FILE "profiles.json"`, `PROFILES_VERSION 1`, `PROFILE_MAX 8`, `PROFILE_NAME_MAX 12` en `scr_config`
  junto a `SETTINGS_*`.
- Gorros iniciales: `PROFILE_START_HATS = ["gorra", "lana"]` (IDs de texto; el catálogo con IDs llega en P2, así
  que en P1 los IDs de gorros y logros solo se validan como texto y sin repetir).
- Nunca se guarda por frame. Las autopruebas nunca tocan el `profiles.json` real.
- No commitear el `.yyp` si quedó con `IDEVersion` 2026.1.1.34.

## Atención de la revisión (casos que el diseño implica)
1. **Archivo principal roto o ausente con `.bak` bueno** → se carga el `.bak` (el progreso no se pierde).
2. **Nombres con tildes, Ñ y minúsculas** (`"josé ñu"`) → `"JOSÉ ÑU"`; caracteres raros se quitan; máx. 12.
3. **Archivo editado a mano** (monedas negativas, tipos equivocados, IDs o nombres repetidos, claves de más) →
   se arregla al cargar sin romper ni borrar los perfiles válidos.
4. **Otra versión del archivo** → se cargan igual los campos conocidos (nunca se vuelve a cero el progreso).
5. **Borrar el perfil activo** → el activo pasa a otro; el único perfil no se puede borrar.

---

### Tarea 1: Datos, nombres y altas/bajas

**Archivos:**
- Crear: `scripts/scr_profiles/scr_profiles.gml` (+ `.yy`, registrar en el `.yyp` como los demás scripts).
- Modificar: `scripts/scr_config/scr_config.gml` (macros), `objects/obj_game_manager/Create_0.gml`
  (`profiles_init()` justo después de `text_init()`), `scripts/scr_selftest/scr_selftest.gml` (pruebas y
  proteger el archivo real).

**Interfaces (las usan P2–P7):**
- `profiles_init()` → crea `global.profiles_file = PROFILES_FILE` y `global.profiles = profiles_load()`.
- `profiles_defaults()` → `{ version: PROFILES_VERSION, next_id: 1, active: -1, list: [] }`.
- `profile_new(_id, _name)` → Profile con los valores por defecto de §6.1 (`color: 0`, `hat: ""`, `coins: 0`,
  `trophies: 0`, `hats: PROFILE_START_HATS` copiado, `achievements: []`, `title: ""`,
  `shop: { stock: [], sold: [] }`, `stats` con todos los contadores en 0 y `killed_by: {}`).
- `profile_name_clean(_s)` → String: pasa a mayúsculas (también `ñ á é í ó ú ü`), deja solo `A–Z Ñ Á É Í Ó Ú Ü
  0–9` y espacio, junta espacios repetidos, recorta los bordes y corta en `PROFILE_NAME_MAX` caracteres.
- `profile_name_free(_name, _except_id = -1)` → Bool: nadie más (salvo `_except_id`) tiene ese nombre limpio.
- `profile_get(_id)` → Profile o `undefined`.
- `profiles_count()` → Real.
- `profile_create(_name)` → id nuevo, o `-1` si el nombre limpio queda vacío, ya existe o hay `PROFILE_MAX`.
  Usa `next_id` y lo sube (los ids nunca se reusan). Si no había activo, queda activo. Guarda.
- `profile_rename(_id, _name)` → Bool (mismas reglas de nombre). Guarda.
- `profile_delete(_id)` → Bool. `false` si no existe o es el único. Si era el activo, el activo pasa al primero
  de la lista. Guarda.
- `profile_set_active(_id)` → Bool (`false` si no existe). Guarda.
- `profile_changed()` → guarda (`profiles_save()`); es lo que llaman los demás módulos después de tocar un perfil.

- [ ] **Paso 1: pruebas (fallan: no existe `scr_profiles`).** En `selftest_run`, antes del bucle: guardar
  `global.profiles` (clon) y `global.profiles_file`, y poner `global.profiles_file = "selftest_profiles.json"`;
  antes de cada prueba `global.profiles = profiles_defaults()`; al final restaurar ambos y borrar
  `selftest_profiles.json(.tmp/.bak)`. Pruebas nuevas en la lista, sección "Perfiles (scr_profiles)":
  - `test_profile_new_defaults`: `coins == 0`, `hats == ["gorra","lana"]`, `title == ""`, `stats.kills == 0`.
  - `test_profile_name_clean`: `"  bryan  "→"BRYAN"`, `"josé ñu"→"JOSÉ ÑU"`, `"a@b#c"→"ABC"`,
    `"MAPACHE  TURBIO"→"MAPACHE TURBIO"`, `"ABCDEFGHIJKLMNO"→"ABCDEFGHIJKL"`, `"   "→""`.
  - `test_profile_create_unique`: `create("Bryan")` ≥ 1; `create("BRYAN")` y `create("  ")` → `-1`.
  - `test_profile_max`: 8 creados con nombres distintos; el 9.º → `-1`; `profiles_count() == 8`.
  - `test_profile_ids_not_reused`: crear A (id 1), B (id 2), borrar B, crear C → id 3.
  - `test_profile_first_is_active`: el primer creado queda `active`.
  - `test_profile_delete_rules`: borrar el único → `false`; con dos, borrar el activo → `active` = el otro.
  - `test_profile_rename`: renombrar a un nombre de otro → `false`; a su mismo nombre en minúsculas → `true`.
- [ ] **Paso 2: compilar y correr.** `bash .superpowers/sdd/perfiles/run_game.sh 90` → `BUILD FALLÓ` o fallas por
  funciones que no existen.
- [ ] **Paso 3: implementar** las macros, `scr_profiles` (Interfaces de arriba) y la llamada en `obj_game_manager`.
  `profiles_load` / `profiles_save` en esta tarea pueden ser mínimas (Tarea 2 las completa).
- [ ] **Paso 4: correr.** Esperado: `SELFTEST: N OK, 0 FALLAS` (las 173 de antes + las nuevas).
- [ ] **Paso 5: commit** `Perfiles P1: datos, nombres y altas/bajas (scr_profiles)`.

### Tarea 2: Guardado seguro, carga y limpieza

**Archivos:** `scripts/scr_profiles/scr_profiles.gml`, `scripts/scr_selftest/scr_selftest.gml`.

**Interfaces:**
- `profiles_save(_file = global.profiles_file)` → Bool. Orden: escribir `_file + ".tmp"`; si existe `_file`,
  copiarlo a `_file + ".bak"` (`file_copy`, borrando el `.bak` viejo antes) y borrarlo; `file_rename(tmp, _file)`.
  Si algo falla, devuelve `false` y deja un mensaje en Output (no se cuelga ni lanza error).
- `profiles_load(_file = global.profiles_file)` → datos. Lee `_file` con `tv_data_load`; si falta o no es un
  struct con `list` array, prueba `_file + ".bak"`; si tampoco, `profiles_defaults()`. Luego `profiles_sanitize`.
- `profiles_sanitize(_data)` → datos válidos. Por cada entrada de `list`: `profile_sanitize`; descarta las
  `undefined`, ids repetidos y nombres repetidos (se queda la primera). `next_id` = máx(`next_id` cargado, máx id
  + 1). `active` inválido → id del primero, o `-1` si no hay. La versión no descarta nada (caso 4).
- `profile_sanitize(_p)` → Profile o `undefined`. `undefined` si no es struct, si `id` no es número entero ≥ 1 o
  si el nombre limpio queda vacío. Si no: `settings_merge(profile_new(id, nombre), _p)` (reusa la fusión de
  `scr_settings`: solo claves conocidas y del mismo tipo); nombre = limpio; `coins`, `trophies` y cada número de
  `stats` y `killed_by` → enteros ≥ 0 (`killed_by` se copia aparte: sus claves son nombres, no se fusiona);
  `hats` y `achievements` → solo textos, sin repetir; `color` recortado a la paleta (`0 … array_length(
  global.player_palette) - 1`).

- [ ] **Paso 1: pruebas** (sección Perfiles):
  - `test_profiles_roundtrip`: crear "BRYAN", `coins = 340`, `hats` + `"cono"`, `stats.killed_by.VICTOR = 12`,
    guardar, `profiles_load()` → mismos valores, `active` y `next_id`.
  - `test_profiles_missing_file`: `profiles_load("no_existe.json")` → `list` vacía, `active == -1`.
  - `test_profiles_corrupt_uses_bak`: guardar con coins 10, cambiar a 20 y guardar (el `.bak` tiene 10), escribir
    `"{ roto"` en el principal (`selftest_write_text`) → `profiles_load()` da coins 10.
  - `test_profiles_no_tmp_left`: tras `profiles_save()`, no existe `_file + ".tmp"` y sí existe `_file`.
  - `test_profiles_sanitize`: un archivo escrito a mano con: coins `-5` → 0; `trophies "x"` → 0; clave `"hack": 1`
    → no está; nombre `"un nombre larguisimo"` → `"UN NOMBRE LA"`; una entrada sin nombre → descartada; dos con el
    mismo id → queda una; dos con el mismo nombre → queda una; `hats ["gorra","gorra",3]` → `["gorra"]`;
    `active: 99` → id del primero.
  - `test_profiles_other_version`: archivo con `version: 99` y un perfil con coins 50 → se carga con coins 50.
- [ ] **Paso 2: correr** → fallan las nuevas.
- [ ] **Paso 3: implementar** `profiles_save`, `profiles_load`, `profiles_sanitize`, `profile_sanitize`.
- [ ] **Paso 4: correr** → `0 FALLAS`. Además, una corrida en modo humo (`run_game.sh 20 smoke`) para ver que el
  juego arranca con y sin `profiles.json` en `%LOCALAPPDATA%` (sin errores en Output).
- [ ] **Paso 5: commit** `Perfiles P1: guardado seguro, carga desde .bak y limpieza de archivos editados`.

### Tarea 3: Cierre de la parte
- [ ] Revisión independiente (subagente nuevo) de `git diff` de la parte contra `plan_perfiles.md` §6.1, ADR-009 y
  este plan; arreglar lo importante y volver a correr las autopruebas.
- [ ] `Doc/contexto_perfiles_P1.md` (estado, qué hay, interfaces, bugs de la revisión, verificaciones, siguiente).
- [ ] Una línea en `Doc/Memoria.txt` (fuera de git, en `Racoon-Rumble\Doc`).
- [ ] Commit de docs. El usuario aprueba la parte antes de empezar P2.
