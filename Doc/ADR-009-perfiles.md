# ADR-009: Perfiles en un archivo propio por dispositivo, premios calculados por el host al final

## Estado
Aceptado (26 nov 2026), junto con `plan_perfiles.md`.

## Contexto
- Se agregan perfiles con monedas, gorros, logros y estadísticas de toda la vida (`plan_perfiles.md`).
- Ya existe `settings.json` (ajustes, controles, layout táctil) con versión, rangos y "Restaurar".
- La LAN es de host autoritativo (ADR-007); cada jugador puede estar en otro dispositivo.
- Perder el progreso es el peor fallo posible de esta función.

## Alternativas consideradas
1. **`profiles.json` propio + módulo `scr_profiles`.**
2. Sección `profiles` dentro de `settings.json`.
3. Un archivo por perfil (`profile_<id>.json`).

Para los premios:
- a. **Calcular al final de la partida** desde `global.match.stats.total` (una vez, en el host).
- b. Un oyente de `match_event` que va sumando monedas durante la partida.

## Decisión
- **Alternativa 1.** Los ajustes y el progreso viven separados: "Restaurar ajustes" nunca toca monedas, y un
  archivo roto no se lleva todo. Con pocos perfiles por dispositivo (máx. 8), un archivo por perfil no suma.
- **Guardado seguro:** escribir `.tmp` → copiar el actual a `.bak` → renombrar. Al cargar, si el principal falla,
  se usa el `.bak`. Gorros y logros se guardan por ID de texto.
- **Premios: a.** Las estadísticas ya cuentan todo lo que da monedas; calcular una sola vez evita estados a
  mitad de partida y deja una sola tabla de valores. Solo cuentan las partidas terminadas.
- **LAN:** cada dispositivo guarda *sus* perfiles. El jugador remoto manda nombre, título y look al host; el host
  calcula los premios y manda a cada cliente un mensaje `rewards`; cada cliente aplica y guarda. Comprar en la
  teletienda es local al dispositivo (no viaja por la red), solo viaja el gorro puesto.

## Consecuencias
### Positivas
- Un módulo nuevo y chico; el gameplay no cambia (solo `MatchStats` suma `killed_by`).
- La red solo agrega tres mensajes: `profile`, `rewards`, `shop_done`.
- Agregar gorros, logros o premios = datos.

### Negativas / trade-offs aceptados
- Un jugador puede editar su archivo e inflar monedas (no hay dinero real ni ranking).
- Salir a mitad de partida no guarda nada de esa partida.
- `file_rename` en Android hay que verificarlo en el teléfono.
