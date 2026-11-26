# Perfiles P6: Premios — monedas, trofeo, estadísticas, logros y boleta — Plan de implementación

> Ejecución nativa con autopruebas y captura de la ventana (`RR_SMOKE_SCREEN=podium_rewards`). Revisión independiente
> al final. Diseño: `plan_perfiles.md` §6.5 y §6.6.

**Meta:** que al terminar una partida cada perfil gane monedas, el campeón un trofeo, se sumen las estadísticas de
toda la vida, se desbloqueen logros (y sus gorros), y que en el podio cada uno vea su boleta.

## Decisiones
- **Cuándo:** una sola vez por partida, en `match_over_begin` (host o local), antes de ir al podio
  (`rewards_give()`, protegido con `global.match.rewards_given`). Solo partidas terminadas.
- **Cuánto** (`profile_rewards_table()`, scr_rewards): jugar 10, baja 2, baja de pisotón o con caja +1, doble baja 3,
  ronda ganada 5, ronda ganada haciéndose el muerto +5, campeón 25 y 🏆 +1.
- **`rewards_compute(total, winner, names)`** (pura) → por jugador `{ coins, trophy, stats, killed_by }`: `stats` =
  lo que se suma a la vida del perfil (`matches` 1, `wins`, `rounds`, `round_wins`, `kills`, `deaths`, `self_kills`,
  `crushes`, `stomps`, `falls`, `multi_kills`, `ragdolls`, `fake_wins`, `last_deaths`); `killed_by` = `{ NOMBRE: bajas }`
  con el nombre visible de quien lo mató ("Invitado" para los invitados).
- **"Quién mató a quién"**: `MatchStats` suma `killed_by[víctima][asesino]`.
- **`rewards_apply(perfil, r)`** → monedas, trofeos, estadísticas (y `coins_earned`), `killed_by`; después
  `achievements_check(perfil)` (logros nuevos; los que dan gorro lo agregan) y guarda. Devuelve los logros nuevos.
- **Quién aplica:** cada dispositivo a SUS perfiles. Host/local: a sus jugadores con perfil. Jugadores remotos: el host
  manda `rewards { local, r }` a su equipo; el cliente aplica a su perfil y le reenvía el perfil al host (así el ropero
  del host conoce los gorros nuevos). Invitados: nada.
- **Boleta:** `global.match.rewards[i] = { coins, trophy, ach: [IDs] }` (el host la reparte con `match`; cada equipo
  completa `ach` de sus jugadores). En el podio, arriba a la izquierda, una línea por jugador:
  `BRYAN  +61 monedas  +1 trofeo  ¡LOGRO! Rey del pisotón` (invitado: "no se guarda").
- `NET_VERSION` 12.

## Tareas
1. **Cálculo y "quién mató a quién".** Pruebas: `test_match_killed_by`, `test_rewards_compute` (los valores del plan),
   `test_rewards_guest_enemy_name`.
2. **Aplicar y logros.** Pruebas: `test_rewards_apply`, `test_achievements_check` (desbloquea una vez y da el gorro),
   `test_rewards_give_once`.
3. **Boleta y LAN.** Pruebas: `test_client_rewards_apply` (el cliente aplica a su perfil y anota los logros en la
   boleta). Captura del podio con la boleta.
4. Revisión independiente, arreglos, contexto, Memoria, commit.
