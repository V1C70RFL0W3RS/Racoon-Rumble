# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Perfiles — Parte P6 (premios) COMPLETA (26 nov 2026), falta que el usuario la apruebe
Plan: `plan_implementacion_perfiles_P6.md`. Commits: `6e91dd4` (premios) y el de arreglos de la revisión.
Rama `claude/perfiles-jugador-3e044f`. Antes, en esta misma vuelta, `513c219`: elegir perfil al unirse pasó a ser un
**menú en pantalla "¿Quién juega?"** (pedido del usuario; ver `contexto_perfiles_P5.md`).

## Qué hay
- **`scr_rewards`** (nuevo):
  - `profile_rewards_table()`: jugar 10, baja 2, pisotón/caja +1, doble baja 3, ronda 5, ronda haciéndose el muerto
    +5, campeón 25 y 🏆 +1.
  - `rewards_compute(total, ganador, nombres)` (pura) → por jugador `{ coins, trophy, stats, killed_by }`.
  - `rewards_apply(perfil, r)`: monedas, trofeos, estadísticas de toda la vida, `coins_earned`, "peor enemigo";
    después `achievements_check` (scr_achievements: desbloquea y da el gorro del logro). Guarda.
  - `rewards_give()`: UNA vez por partida en `match_over_begin` (host o local). Aplica a los perfiles de este
    dispositivo (aunque el mando se haya desconectado al final), arma la boleta `global.match.rewards[i] = { coins,
    trophy, ach }`, guarda en el lugar de cada remoto `pending_rewards = { id, r }` y se lo manda a su equipo.
    Partidas inventadas por los atajos de prueba (`debug_fake`): boleta sí, perfiles no.
  - `podium_rewards_draw()`: la boleta arriba a la izquierda mientras se festeja (no encima de La Gaceta), con ficha
    de color, texto claro y achicándose para entrar.
- **`MatchStats.killed_by[víctima][asesino]`** (scr_match_events): para "tu peor enemigo" (por nombre visible;
  "Invitado" si fue un invitado).
- **LAN** (`NET_VERSION` 12): host → cliente `rewards { local, id, r }` después de `match`; el cliente los valida
  (`net_rewards_clean`), los aplica una sola vez por partida (`rewards_id`), recuerda sus logros (`rewards_ach`) para
  que un `match` posterior no los borre de la boleta y le reenvía su perfil al host (gorros nuevos). Si el cliente se
  cortó al final, el host se los reenvía cuando vuelve con su pase.
- `match_start` pone `match_id` (sube en cada partida), `rewards_given = false`, `rewards = []`, `debug_fake = false`.

## Bugs encontrados y resueltos (revisión)
- En el cliente, el "¡LOGRO!" de la boleta se borraba cuando salía La Gaceta (el `match` del host lo traía vacío).
- Un equipo que se cortaba al final de la partida no recibía nunca sus premios.
- Un jugador local con el mando desconectado al final se quedaba sin premios aunque la boleta dijera que sí.
- Los atajos de prueba ("Podio"…) daban monedas, trofeos y estadísticas inventadas a los perfiles reales.
- La boleta se salía de la pantalla, quedaba encima de La Gaceta y los colores oscuros no se leían.
- El cliente no validaba los números de estadísticas y "peor enemigo".

## Pendiente, no bloqueante
- Dos perfiles con el mismo nombre se mezclan en "tu peor enemigo".
- "Coleccionista" (10 gorros) solo se revisa al terminar una partida: **en P7, revisar logros al comprar**.
- Un mando que se desconecta mientras su dueño elige perfil traba la fila del menú "¿Quién juega?" hasta que vuelve.
- En el celular con teclado conectado, un toque de otro jugador puede elegir en el menú de perfil ajeno.
- LAN probada con autopruebas, sin dos equipos reales.

## Verificaciones
- `SELFTEST: 421 OK, 0 FALLAS` (las cuentas del plan: campeón 61 = 10+6+2+3+10+5+25).
- Captura del podio con la boleta (`RR_SMOKE_SCREEN=podium_rewards`, atajo "Podio": no toca los perfiles).

## Siguiente paso
- P7: teletienda — sorteo, surtido por partida, caja sorpresa, vendedor, después de la partida ("Volver a la casa")
  y desde el menú; LAN (`shop_done`).
