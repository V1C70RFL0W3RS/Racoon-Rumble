# Contexto del proyecto — Racoon Rumble (GameMaker LTS 2026)

## Estado: Perfiles — Parte P7 (teletienda) COMPLETA (26 nov 2026) → ETAPA 1 DE PERFILES TERMINADA; falta que el usuario la apruebe
Plan: `plan_implementacion_perfiles_P7.md`. Commits: `f5c2e38` (primera versión), `b02b371` (programa por turnos, pedido
del usuario) y el de arreglos de la revisión. Rama `claude/perfiles-jugador-3e044f` (sale de la de menús), sin pasar a `main`.

## Qué hay
- **`scr_shop`** (datos): `draw_roll([{ w, v }])` (sorteo por peso, para la Etapa 2), `shop_roll_stock` (3 gorros de
  tienda que el perfil no tiene; al crear el perfil y al terminar cada partida), `shop_buy_slot` (cobra, da, lo pone,
  revisa logros —Coleccionista— y guarda; nunca gratis), `shop_buy_box` (caja sorpresa: rareza 75/22/3; **no se vende
  en la tienda**, queda para la ruleta de la Etapa 2).
- **`scr_shop_ui`** — la teletienda es un **PROGRAMA** (pedido del usuario): estudio con reflector, "EN VIVO", un
  vendedor (el mapache del canal, sin gorro) detrás de un mostrador y **delante los 3 gorros** del surtido, con su
  nombre en el mostrador y una etiqueta de precio debajo; LISTO abajo.
  - **Por turnos** en local (`SHOP_TURN_SECONDS` 20 cada uno; "Turno 1 de 2 · 12 s"); invitados sin turno. **En LAN
    cada equipo tiene su vendedor** para sus jugadores; el host espera `shop_done` de cada equipo (con tope) y recién
    ahí vuelve a la casa.
  - Comprar pide confirmar ("¿Comprar? 120"); si no se puede (vendido, sin stock, no alcanza) el vendedor avisa ya.
    El vendedor alterna "¡Oferta para BRYAN!" con frases de `ui_es.json`.
  - **Cuándo:** en el podio, si gana "Volver a la casa" (`shop_after_match_begin`, `net_call` a los clientes); y desde
    el menú principal (botón **Teletienda**, ícono nuevo de bolsa, `menu_screen_shop`; LISTO o atrás vuelven).
  - LAN: comprar es local; el cliente reenvía su perfil con `from_shop` y el host le pone el gorro aunque esté en el
    podio. `NET_VERSION` 13.

## Bugs encontrados y resueltos (revisión)
- Un cliente que perdía al host quedaba con la tienda tapando el menú principal.
- Un surtido con un gorro que ya no existe (o que pasó a ser de logro) cerraba el juego o lo regalaba.
- En LAN el mapache del cliente no se ponía el gorro comprado.
- El primer frame de un turno podía tomar el clic o la tecla del turno anterior; atrás no salía desde el menú;
  "¿Comprar?" aparecía donde no se podía comprar; el host podía esperar para siempre.

## Pendiente, no bloqueante
- Teclado 2 (de prueba) comparte teclas con Teclado 1 en los menús con dueño.
- Al terminar la tienda se pasa a la casa en corte seco; el vendedor es el mapache del canal (sin arte propio).
- LAN probada con autopruebas, sin dos equipos reales (no hay teléfono).

## Verificaciones
- `SELFTEST: 462 OK, 0 FALLAS`.
- Capturas: el programa después de la partida (`RR_SMOKE_SCREEN=shop_after`) y desde el menú (`shop_menu`).

## Siguiente paso
- Que el usuario pruebe la Etapa 1 completa en PC (perfiles P1–P7) y decida pasar la rama a `main` (junto con los
  menús M1–M7, que siguen sin pasar).
- **Etapa 2:** ticket desde el periódico del podio; ruleta y máquina expendedora (se turnan al azar) que se juegan con
  ticket; premios: caja sorpresa (`shop_buy_box`), gorros, monedas, tickets (`draw_roll`).
