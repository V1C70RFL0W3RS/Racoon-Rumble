# Perfiles P7: Teletienda — Plan de implementación

> Ejecución nativa con autopruebas y capturas de la ventana (`RR_SMOKE_SCREEN=shop_menu`, `shop_after`). Revisión
> independiente al final. Diseño: `plan_perfiles.md` §6.7.

**Meta:** un vendedor del canal que ofrece 3 gorros al azar que no tienes y una caja sorpresa; cada jugador con su
propia franja; al terminar la partida (si se vota "Volver a la casa") y desde el menú principal.

## Cambio pedido por el usuario (después de ver la primera versión)
- La teletienda es un **programa**: vendedor detrás de un mostrador, 3 gorros delante. **Local: por turnos**
  (`SHOP_TURN_SECONDS` 20 cada uno); **LAN: cada equipo su vendedor**. **Sin caja sorpresa en la tienda**: la caja sale
  de la ruleta con ticket, que se turna al azar con la máquina expendedora (Etapa 2). `shop_buy_box` queda para eso.
  Invitados sin turno. Lo de abajo (franjas, caja en la tienda) quedó reemplazado por esto.

## Decisiones (primera versión)
- **Datos (scr_shop):**
  - `draw_roll(tabla)`: elige un valor de `[{ w, v }]` por peso (lo reusa la Etapa 2: ruleta y máquina).
  - `shop_roll_stock(perfil)`: 3 lugares con gorros de tienda que no tiene, sin repetir (`""` = SIN STOCK); `sold`
    en falso. Se sortea al crear el perfil, al terminar cada partida (`rewards_apply`) y, si un perfil viejo no
    tiene surtido, al abrir la tienda.
  - `shop_buy_slot(perfil, lugar)` → `"ok"`, `"no_money"`, `"sold"`, `"empty"`: cobra, da el gorro, lo deja puesto
    (`perfil.hat`), marca VENDIDO, revisa logros (Coleccionista) y guarda.
  - `shop_buy_box(perfil)` → ID del gorro o `"no_money"` / `"sold_out"` (sin cobrar): rareza por peso
    (común 75 / raro 22 / legendario 3; si no queda de esa, de otra) entre los de tienda que no tiene.
    `SHOP_BOX_PRICE` 40.
- **Franja** (`shop_strip_create(dev, profile_id, ix, n)`): un `ui_menu` propio con `owner` = ese control y
  `area` = su columna de la pantalla. Ítems: los 3 gorros (sprite, nombre, precio / VENDIDO / SIN STOCK), Caja
  sorpresa y LISTO. Comprar pide confirmar: la primera vez la placa dice "¿Comprar? 120", la segunda compra. Arriba:
  nombre y monedas; abajo, el último resultado ("¡Tuyo: Chef!", "No te alcanza", "Ya tienes todos"). Invitado: una
  franja que dice que no puede comprar, con LISTO.
- **Teletienda (`global.shop`)**: capa encima de todo (Step y Draw GUI End de `obj_game_manager`), con el vendedor
  (el mapache del canal con sombrero de copa y saco) y una frase de `ui_es.json`.
  - **Después de la partida:** en el podio, si gana "Volver a la casa", el host abre la teletienda en todos los
    equipos (`net_call`) en vez de ir directo a la casa. Cada equipo muestra las franjas de SUS jugadores. Termina
    cuando todos marcan LISTO (cada cliente avisa `shop_done`) o a los 30 s; recién ahí el host va a la casa (los
    clientes cierran su tienda al cambiar de room). Revancha: sin teletienda.
  - **Desde el menú:** botón "Teletienda" (ícono nuevo) → una sola franja (jugador 1, sin dueño: cualquier control) y
    LISTO vuelve al menú.
  - LAN: comprar es local; el cliente le reenvía el perfil al host (gorros nuevos). `NET_VERSION` 13.

## Tareas
1. **Datos.** Pruebas: `test_draw_roll`, `test_shop_roll_stock` (3 distintos que no tiene; SIN STOCK si faltan),
   `test_shop_buy_slot`, `test_shop_buy_box`, `test_shop_box_sold_out`, `test_shop_collector` (comprar el 10.º
   gorro da Coleccionista), `test_new_profile_has_stock`, `test_rewards_reroll_stock`.
2. **Franja.** Pruebas: `test_shop_strip_items`, `test_shop_strip_confirm` (primera vez arma, segunda compra),
   `test_shop_strip_guest`.
3. **Teletienda después de la partida y desde el menú.** Pruebas: `test_shop_session_local` (abre una franja por
   jugador; termina con todos LISTO), `test_shop_session_timeout`, `test_menu_shop_button`. Capturas.
4. Revisión independiente, arreglos, contexto, Memoria, commit.
