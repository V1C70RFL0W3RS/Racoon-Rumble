# Plan: Perfiles de jugador, monedas, logros y teletienda

Estado: **APROBADO** por el usuario (26 nov 2026). Decisión de guardado: `ADR-009-perfiles.md`.
Parte de la rama de menús (M1–M7, `claude/read-instructions-context-22082c`), todavía sin pasar a `main`.

## 1. Para qué y por qué

Hoy un jugador es solo un lugar en `global.match.players_joined` (dispositivo, color, gorro): no tiene nombre y
todo lo que hace se pierde al cerrar el juego. El usuario quiere **perfiles** por tres razones (sus palabras):

1. **Guardar las estadísticas.**
2. **Comprar cosas en la tienda** (monedas y gorros que quedan).
3. Que el jugador sienta **"este soy yo, este es el mío"**. Esta es la que más pesa: el perfil tiene que
   *reconocerte* sin que hagas nada (tu nombre, tu look, tus logros a la vista).

Y la tienda tiene que **dar ganas de coleccionar**.

## 2. Objetivos, no-objetivos y anti-objetivos

**Objetivos (Etapa 1, este plan):**
- Perfiles guardados por dispositivo: nombre, look (último color y gorro), monedas, trofeos, gorros, logros,
  título elegido y estadísticas de toda la vida.
- El perfil del jugador 1 se ve en el menú; se puede cambiar, crear, renombrar y borrar.
- En la casa, quien se une elige un perfil que no esté en uso, crea uno o entra como **invitado**.
- Monedas por partida terminada; el campeón recibe más y **+1 trofeo**.
- Logros con títulos; algunos dan gorros exclusivos.
- **Teletienda**: programa del canal TC15 con un vendedor que ofrece 3 gorros al azar que no tienes y una caja
  sorpresa. Cada jugador tiene su propia tienda.
- Catálogo de 18 gorros (14 dibujados por Claude; Gorra, Sombrero y Gorro de lana ya existen).
- Teclado en pantalla con botón de nombre al azar.
- Tachos nuevos: el del menú del celular y el spawner de los mapas.
- Pantalla de Perfil (Resumen, Estadísticas, Logros, Gorros).

**Etapa 2 (otro plan, después de aprobar la Etapa 1):** ruleta y máquina expendedora que se juegan **solo con
ticket**; el ticket lo da el periódico del podio (La Gaceta). Premios posibles: gorro, monedas, caja sorpresa,
ticket. La Etapa 1 deja hecho el "sorteo" (§6.7) para que la Etapa 2 solo agregue animaciones y el ticket.

**No-objetivos (por ahora):**
- Controles por perfil (los controles siguen por dispositivo: Teclado 1/2, Mando).
- Mejorar los menús del ropero y de la PC del host (trabajo aparte, anotado para después). Solo cambia que el
  ropero muestre los gorros que tienes.
- Perfiles en internet, ranking o protección contra trampas.
- El gorro del chiste interno del grupo (el usuario avisa cuándo).

**Anti-objetivos (aunque funcione, sería un fracaso si…):**
- …elegir perfil traba la casa (nadie puede quedar esperando a otro que escribe su nombre).
- …se pierde el progreso (archivo roto, cierre mientras guarda, "Restaurar ajustes").
- …agregar un gorro, logro o premio pide código nuevo en vez de una línea de datos.
- …hay pantallas de carga o tirones (condición de los menús).

## 3. Restricciones
- GameMaker LTS 2026 (IDE 2026.0.0.16), PC y Android; mando, teclado, mouse y dedo.
- LAN con host autoritativo (ADR-007): el host decide las monedas; cada dispositivo guarda sus perfiles.
- Motor de menús como datos (ADR-008): las pantallas nuevas son structs; los textos van en `ui_es.json`.
- Assets creados por Claude con Python (`Doc/arte/...` + `make_gm_sprite.py`), sin el IDE.
- Autopruebas en `scr_selftest` y capturas solo de la ventana del juego (PrintWindow, `RR_SMOKE_SCREEN`); nunca
  simular teclas.
- No commitear el `.yyp` con `IDEVersion` 2026.1.1.34.

## 4. Enfoques considerados (elegido: A)

| | Enfoque | A favor | En contra |
|---|---|---|---|
| **A** | **`profiles.json` propio + módulo `scr_profiles`** | Ajustes y progreso separados; "Restaurar" nunca toca monedas; guardado seguro propio | Un archivo y un módulo más |
| B | Sección dentro de `settings.json` | Reusa la carga con versión | Mezcla ajustes y progreso; si se rompe, se pierde todo; "Restaurar" se vuelve peligroso |
| C | Un archivo por perfil | Borrar = borrar archivo; daño aislado | Lista de archivos aparte y más validación, para pocos perfiles no suma |

El usuario eligió **A** (la recomendada).

Para la teletienda con varios jugadores: el motor de menús tiene **un solo foco**; cada franja de jugador es su
propio menú chico (`ui_menu_create` con `owner` = el control de ese jugador). Se reusa el motor sin cambiarlo.

## 5. Lo que decidió el usuario (tal como lo decidió)
- Habrá perfiles; en el menú se ve el del jugador 1; se puede cambiar o crear.
- Al unirse en local se elige un perfil libre o se entra como invitado.
- **Invitado: no guarda nada** (opción A). Si vuelve seguido, que se cree un perfil.
- Las monedas se ganan por bajas, rondas ganadas y cómo se ganó; el campeón recibe más y +1 trofeo.
- **Tienda = vendedor** con 3 gorros al azar que no tienes ("SIN STOCK" si ya tienes todos) + caja sorpresa.
- **Cada jugador tiene su propia tienda** (lo que compra uno no le quita nada a otro).
- La teletienda es un **programa de la tele** y aparece **en los dos lugares** (opción C): al terminar la partida
  cuando se vota "Volver a la casa", y desde el menú principal.
- El surtido **cambia una vez por partida jugada** (opción B).
- Ruleta / máquina expendedora **solo con ticket**, y el ticket lo da **el periódico del podio** → Etapa 2.
- **Dos etapas.**
- Nombre: **teclado en pantalla** para escribir **y** botón para un **nombre al azar**.
- Valores de monedas y precios propuestos: aprobados ("mientras den ganas de coleccionar").
- Logros, títulos y gorros propuestos: aprobados ("lo que quieras"); el chiste interno lo agrega después.
- Rehacer **los dos tachos** (menú y spawner del mapa).
- Pantalla de Perfil propuesta: aprobada por ahora (puede pedir cambios después).
- **En el piso no salen gorros** (opción C): eran para probar.
- Perfil con: nombre, look, monedas, trofeos, gorros, logros con título elegible y estadísticas (Duck Game +
  títulos tipo Brawl Stars; controles por perfil quedan fuera).

## 6. Diseño

### 6.1 Datos del perfil (`scr_profiles`, `profiles.json`)

```
profiles.json = {
  version: 1,
  next_id: 4,             // ids nunca se reusan (un id borrado no "revive" en otro perfil)
  active: 2,              // perfil del jugador 1 en el menú (-1 = ninguno todavía)
  list: [ Profile, ... ]  // máximo PROFILE_MAX = 8 por dispositivo
}

Profile = {
  id: 2, name: "BRYAN",
  color: 3, hat: "cono",           // look: último color y gorro elegidos (gorro por ID de texto)
  coins: 340, trophies: 3,
  hats: ["gorra", "lana", "cono"], // gorros que tiene (IDs de texto)
  achievements: ["primera_sangre", "pisoton"],
  title: "pisoton",               // ID del logro cuyo título muestra ("" = ninguno)
  shop: { stock: ["chef", "pirata", ""], sold: [false, true, false] },   // surtido actual ("" = sin stock)
  stats: { matches, wins, rounds, round_wins, kills, deaths, self_kills, crushes, stomps, falls,
           multi_kills, ragdolls, fake_wins, last_deaths, coins_earned, killed_by: { "VICTOR": 12, "Invitado": 3 } }
}
```
- Gorros y logros se guardan por **ID de texto**, no por número de frame: reordenar el sprite no rompe nada.
- Carga: se fusiona con los valores por defecto (como `settings_merge`), se validan rangos e IDs desconocidos
  (se descartan sin romper). Nombre: máx. 12 caracteres, único por dispositivo sin importar mayúsculas.
- **Guardado seguro (ADR-009):** escribir `profiles.json.tmp` → copiar el actual a `profiles.json.bak` → renombrar
  el tmp. Al cargar: si `profiles.json` falta o no se puede leer, se intenta el `.bak`.
- Se guarda **en el momento** de cada cambio (comprar, renombrar, elegir título, cambiar look) y una vez al
  repartir los premios de la partida. Nunca por frame.
- Perfiles nuevos empiezan con los gorros iniciales (`gorra`, `lana`), 0 monedas y un surtido ya sorteado.

### 6.2 Jugador ↔ perfil
- `players_joined[i]` suma `profile_id` (`-1` = invitado) y `name` / `title` para mostrar (así la red y los
  shows no necesitan los perfiles: solo el dispositivo dueño los tiene).
- Un perfil no puede estar en uso por dos jugadores del mismo dispositivo.
- Al elegir perfil: color = `profile.color` si está libre (si no, el siguiente libre, como hoy); gorro =
  `profile.hat` si lo tiene. Al cambiar color o gorro en el ropero, se guarda en el perfil.
- Nombre visible: perfil → su nombre; invitado → "INVITADO N". Reemplaza "Jugador N" en los shows
  (`show_player_tokens`) y en el podio. El apodo del torneo (`nick`) sigue igual.

### 6.3 Elegir perfil
**Menú principal:**
- Primera vez (no hay perfiles): pantalla "Crea tu perfil" con el teclado y un nombre al azar ya escrito: con
  un toque en OK ya se juega.
- La plaquita del jugador 1 (`NOMBRE ▾ 🪙 340 🏆 3`) abre la pantalla de Perfil (§6.8).
- **Celular:** el mapache del centro usa el color y gorro del perfil, parado sobre el tacho nuevo (§6.11); la
  plaquita va arriba; tocar el mapache o la plaquita abre Perfil.
- **PC:** la plaquita va arriba a la izquierda, tipo zócalo de noticiero, con nombre y título.

**Casa (local):**
- El jugador 1 entra con el perfil activo del menú.
- Cuando otro se une, entra **como invitado ya** (nadie espera) y sobre su mapache aparece un selector:
  `◀ VICTOR ▶` con los perfiles libres + "Invitado" + "+ Nuevo". Confirma con el botón de acción.
- "+ Nuevo" abre el teclado en pantalla **solo para ese control** (menú con `owner`), abajo, sin tapar la casa;
  los demás siguen jugando. Uno a la vez (si otro pide "+ Nuevo", espera su turno). Decisión de Claude.
- Mientras el selector está abierto, ese jugador queda quieto como cuando usa el ropero (`using`): ◀ ▶ elige y
  el botón de acción confirma. Solo se congela a él; los demás siguen. Decisión de Claude.

**LAN:**
- Cada dispositivo usa **sus propios perfiles**. El cliente muestra el mismo selector con los perfiles de su
  equipo; al confirmar manda al host `{ local, name, title, color, hat }`. El host lo pone en `players_joined`
  y lo reparte (como ya hace con color y gorro en `net_host_send_players`).
- Se acepta que alguien pueda inflar sus monedas tocando su archivo: no hay dinero real ni ranking.

### 6.4 Teclado en pantalla (`ui_keyboard`)
- Un solo componente para mando, mouse, dedo y teclado físico (en PC también se escribe directo con el teclado).
  Se usa el mismo en el celular en vez del teclado del sistema (el de Android en GameMaker es difícil de manejar
  y así se ve igual en todos lados). Decisión de Claude.
```
 NOMBRE: MAPACHE TURBIO_        🎲
 [A][B][C][D][E][F][G][H][I][J]
 [K][L][M][N][Ñ][O][P][Q][R][S]
 [T][U][V][W][X][Y][Z][ ][⌫][OK]
```
- 🎲 = nombre gracioso al azar armado con dos listas de `ui_es.json` (`"Mapache" + "Turbio"`), que no choque con
  otro perfil y quepa en 12 letras.
- Lo usan: crear perfil (menú y casa) y renombrar.

### 6.5 Monedas y trofeos
Se calculan **una sola vez al terminar la partida** (al pasar a `MATCH_OVER`, antes del podio), a partir de
`global.match.stats.total`. Solo cuentan **partidas terminadas** (si se sale al menú a mitad, no hay premio ni
estadísticas; decisión de Claude: simple y evita que salir sea una trampa).

| Evento | Monedas |
|---|---|
| Jugar la partida completa | +10 |
| Cada baja | +2 |
| Baja de pisotón o con caja | +1 extra |
| Doble baja | +3 |
| Ronda ganada | +5 |
| Ronda ganada haciéndose el muerto | +5 extra |
| **Ganar la partida** | **+25 y 🏆 +1** |

- Los valores viven en una tabla de datos (`profile_rewards_table()`), no repartidos por el código.
- Ritmo esperado: 30–50 por partida normal, 70–90 el campeón.
- `MatchStats` suma `killed_by[victima][asesino]` para "tu peor enemigo".
- **Quién calcula:** el host (o el juego local). En LAN manda a cada cliente un mensaje `rewards` con, por jugador:
  monedas, trofeo, estadísticas de la partida y `killed_by` con **nombres**. Cada dispositivo aplica a *sus*
  perfiles y guarda. El host aplica a los suyos igual. Invitados: no se aplica nada.
- Después de aplicar se revisan los logros (§6.6) y se sortea el surtido nuevo (§6.7).
- En el podio, debajo de cada jugador, una "boleta" chica: `+46 🪙` y `⭐ ¡LOGRO! Rey del pisotón` si hubo.
  Así se ve aunque se vote Revancha (que no pasa por la teletienda).

### 6.6 Logros y títulos
Tabla de datos (`achievements_init()`): `{ id, title_key, stat, goal, hat? }`. Se cuentan en toda la vida del
perfil; se revisan al aplicar los premios. Dar un gorro de logro = agregarlo a `hats`.

| ID | Logro | Condición | Premio |
|---|---|---|---|
| primera_sangre | Primera sangre | kills ≥ 1 | título *Novato* |
| campeon | Campeón del barrio | wins ≥ 1 | título |
| pisoton | Rey del pisotón | stomps ≥ 25 | título + Corona de lata |
| cartero | Cartero | crushes ≥ 15 | título |
| actor | Actor de reparto | fake_wins ≥ 5 | título + Calavera |
| imparable | Imparable | multi_kills ≥ 10 | título |
| torpe | Torpe | falls ≥ 50 | título |
| vecino | Vecino fiel | matches ≥ 25 | título + Tapa de tacho |
| leyenda | Leyenda de Trash City | trophies ≥ 10 | título + Corona dorada |
| coleccionista | Coleccionista | gorros ≥ 10 | título |

### 6.7 Gorros, sorteo y teletienda
**Catálogo (`scr_hats`, datos):** cada gorro `{ id, name_key, frame, rarity, source }`, con
`source ∈ { "start", "shop", "achievement" }` y precio por rareza (común 60, raro 120, legendario 200).

| Origen | Gorros |
|---|---|
| Iniciales | Gorra, Gorro de lana |
| Tienda común | Sombrero, Cono de tráfico, Bolsa de papel, Gorro de fiesta, Bandana, Gorra con hélice |
| Tienda raro | Vikingo, Pirata, Chef, Casco de obra |
| Tienda legendario | Sombrero de copa, Sombrero de mago |
| Logro | Corona de lata, Calavera, Tapa de tacho, Corona dorada (la Corona actual) |

Total 18 + "sin gorro" (frame 0). 14 frames nuevos de 16×16 en `spr_hats`, mismo estilo (la Corona actual se
queda como Corona dorada, retocada si hace falta).
- El **ropero** solo pasa por los gorros que el jugador tiene (+ "sin gorro"). Invitado: los iniciales.
- **En el piso no aparecen gorros** (decisión del usuario: los gorros del piso eran para probar). Los spawners con
  "Gorro aleatorio" (`rm_lobby`, `rm_map_sandbox*`) pasan a otra opción; el grupo de gorros de `scr_spawn_items`
  queda solo para depuración (`DEBUG_SHORTCUTS`). Un gorro que se cae de la cabeza en la partida sigue siendo un
  `obj_hat`: quien lo agarre lo lleva solo esa ronda; no cambia dueños ni looks guardados (decisión de Claude).

**Sorteo (`scr_draw` o dentro de `scr_hats`, decisión del que implementa):** `draw_roll(tabla)` elige un premio de
una lista con pesos. La caja sorpresa es la primera tabla; la Etapa 2 agrega la ruleta y la máquina como otras
tablas con otra animación. Premio = `{ kind: "hat" | "coins" | "ticket" | "box", ... }` (Etapa 1 usa solo hat y
coins).

**Surtido:** 3 lugares sorteados entre los gorros **de tienda que no tienes** (sin repetir). Se guarda en el
perfil y se vuelve a sortear **solo al terminar una partida** (y al crear el perfil). Comprado → "VENDIDO". Si hay
menos de 3 sin tener → los lugares que faltan dicen "SIN STOCK".

**Caja sorpresa (🪙 40):** gorro de tienda que no tienes, con pesos común 75 / raro 22 / legendario 3 (si no
queda de esa rareza, se elige de otra). Si ya tienes todos: devuelve las monedas y lo dice. La caja se puede
comprar las veces que quieras. Animación corta: la caja se sacude y se abre.

**Teletienda (programa del canal):**
> **Cambio pedido por el usuario (P7):** la teletienda es un PROGRAMA: un vendedor detrás de un mostrador y,
> delante de él, los 3 gorros del surtido. **En local, por turnos** (atiende a un jugador por vez, unos 20 s cada
> uno); **en LAN, cada equipo tiene su propio vendedor**. **La caja sorpresa no se vende**: sale de una RULETA que se
> juega con TICKET y que se turna al azar con la MÁQUINA EXPENDEDORA (Etapa 2). Los invitados no tienen turno.

```
 ┌─ TC15 ── TELETIENDA ─ EN VIVO ───────────────────────┐
 │ BRYAN 🪙340      │ VICTOR 🪙95      │ INVITADO        │
 │ [Cono 60]        │ [Vikingo 120]    │ (no compra:     │
 │ [Mago 200]    ◀  │ [Pirata 120]     │  no guarda)     │
 │ [Chef 120]       │ SIN STOCK        │                 │
 │ [🎁 Caja 40]     │ [🎁 Caja 40]     │                 │
 │      LISTO ✔     │                  │                 │
 └──────────────────────────────────────────────────────┘
```
- Una franja por jugador; cada franja es un `ui_menu` chico con `owner` = el control de ese jugador.
- Comprar pide confirmar (otra pulsación sobre "¿Comprar? 🪙 120"). Al comprar, el gorro se ve puesto en el
  mapache de la franja y queda como gorro elegido.
- Se cierra cuando todos marcan **LISTO** o a los **30 s** (cuenta visible).
- **Después de la partida:** solo si se votó "Volver a la casa". Va después de la votación del podio y antes de
  `match_return_to_lobby()`. En LAN cada pantalla muestra solo las franjas de **sus** jugadores; el host espera
  el LISTO de cada cliente (mensaje `shop_done`) o los 30 s, y recién ahí manda a todos a la casa.
- **Desde el menú principal:** botón "Teletienda" → la misma pantalla con una sola franja (jugador 1).
- El vendedor: un personaje del canal (mapache con saco) dibujado por Claude; frases de `ui_es.json`.

### 6.8 Pantalla de Perfil
Pestañas con el componente `ui_tabs` y estilo TC15:
```
 ┌─ TC15 ── FICHA DEL VECINO ───────────────────────────┐
 │ [Resumen] [Estadísticas] [Logros] [Gorros]           │
 │  (\_/)   BRYAN                                       │
 │  [tacho]  «Rey del pisotón» ◀ ▶                      │
 │           🪙 340   🏆 3   🎩 7/18   ⭐ 4/10           │
 │  [Cambiar perfil] [Nuevo] [Renombrar] [Borrar]       │
 └──────────────────────────────────────────────────────┘
```
- **Resumen:** look, nombre, título elegible (solo de logros conseguidos), contadores y acciones. Borrar pide
  confirmación (mantener apretado, `ui_hold_button`) y no se puede borrar el único perfil.
- **Estadísticas:** lista de toda la vida: partidas jugadas/ganadas, rondas ganadas, bajas, muertes, pisotones,
  cajazos, dobles bajas, hacerse el muerto, caídas, se mató solo, y **"tu peor enemigo"** (el nombre con más
  bajas en `killed_by`).
- **Logros:** grilla; conseguidos a color, el resto gris con condición y progreso (`Rey del pisotón 12/25`).
- **Gorros:** colección; los que no tienes como silueta con "?". Marca el puesto.

### 6.9 Textos
Todos en `ui_es.json` por clave (`profile.*`, `shop.*`, `ach.*`, `hat.*`, `names.a` / `names.b`). Los nombres de
gorros pasan de `hats_init()` a claves de texto.

### 6.10 Rendimiento
- Los perfiles se leen una vez al arrancar; se guardan solo en cambios.
- Las pantallas se crean al abrirlas (structs chicos), sin cargas.
- La teletienda dibuja sprites del atlas; nada se recalcula por frame salvo el foco y la animación.

### 6.11 Tachos nuevos (dos sprites)
El usuario pidió rehacer **los dos** tachos: los actuales son feos, el del mapa tiene mal el tamaño (64×64 al lado
de un jugador de 32×32) y no se lee como "punto donde aparecen cosas".
- **`spr_menu_trashcan` (nuevo, menú del celular):** grande y lindo: tacho metálico con abolladuras, tapa algo
  ladeada, brillo de la luz de la ciudad, una pegatina chica de "TC15" y una cáscara asomando. Paleta del menú
  nocturno. `menu_lobby_draw_center` lo usa y el mapache se para encima con el look del perfil activo.
- **`spr_trashcan` (rehecho, spawner de `obj_item_spawner` en los mapas):** a escala del juego (más o menos
  24×16, un poco más bajo que medio jugador), tacho **abierto y sin tapa** con la boca hacia arriba, para que el
  objeto que aparece se vea "saliendo" de él. Origen abajo al centro para que quede apoyado en el piso; se revisa
  que el objeto aparezca justo arriba de la boca (si hace falta, un desplazamiento en `spawn_item`).
- Los dos se dibujan con Python como `Doc/arte/menus/menus_pixelart.py` y se crean con `make_gm_sprite.py`.

## 7. Orden de implementación (Etapa 1, por partes; cada una con autopruebas, revisión independiente, commit,
`contexto_perfiles_PN.md` y una línea en `Doc/Memoria.txt`)

| Parte | Qué | Depende de |
|---|---|---|
| P1 | `scr_profiles`: datos, carga/guardado seguro, validación, autopruebas | — |
| P2 | Catálogo de gorros como datos + 14 gorros nuevos + ropero solo con los propios + sin gorros en el piso + tacho del mapa | P1 |
| P3 | Teclado en pantalla + nombre al azar | — |
| P4 | Menú: plaquita del jugador 1, pantalla Perfil (4 pestañas), primera vez, tacho del menú | P1–P3 |
| P5 | Casa: selector de perfil/invitado/nuevo, nombre en shows y podio; LAN (`profile` al host) | P1, P3 |
| P6 | Premios: monedas, trofeo, estadísticas, logros, boleta en el podio; LAN (`rewards`) | P1, P5 |
| P7 | Teletienda: sorteo, surtido, caja, vendedor, después de la partida y desde el menú; LAN (`shop_done`) | P2, P6 |

Hecho = perfiles funcionando en PC, probado con autopruebas y capturas de la ventana, y el usuario aprobó cada
parte.

## 8. Lo que queda al que implemente (decisiones menores, marcadas como de Claude)
- Nombres de archivos y funciones nuevas, siempre siguiendo el estilo de los módulos actuales.
- Posición exacta de la plaquita, la boleta del podio y el selector sobre la cabeza.
- Animaciones (caja, compra, logro) y sonidos de UI (reusar los de los menús si alcanzan).
- Frases del vendedor y listas de nombres al azar.
- Si `draw_roll` va en su propio script o dentro de `scr_hats`.

## 9. Pendientes y riesgos
- **LAN sin teléfono:** el usuario no tiene celular por ahora; lo de LAN se prueba con dos instancias en PC.
- `file_rename` en Android: verificar en el teléfono cuando haya (M8).
- La rama de menús no está en `main`: este trabajo se apoya en ella.
- Mejorar los menús del ropero y de la PC: pendiente aparte.
