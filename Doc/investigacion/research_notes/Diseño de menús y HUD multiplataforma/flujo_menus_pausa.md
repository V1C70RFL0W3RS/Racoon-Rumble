# Flujo de menús y comportamiento de pausa en juegos party/brawler multijugador (local + online)

> Nota metodológica: la búsqueda web dio muy poca documentación primaria sobre menús concretos (wikis de Fandom bloqueadas con HTTP 402, la de Among Us tras un anti-bot). Todo lo que lleva [Fuente] está verificado en esta sesión. Lo que viene de conocimiento previo del investigador y no se verificó aquí va en **Inferencias** marcado "(conocimiento previo, no verificado)" o en **Gaps**. Es solo inspiración: Racoon Rumble no debe copiar a Duck Game.

## 1. Estructura del menú principal (entradas, orden, clics hasta jugar, menús diegéticos)

### Takeaway
Los party games más citados reducen el menú principal a muy pocas entradas y convierten el lobby en un **espacio jugable** donde se cambian los ajustes desde la pausa: la casa del árbol de Ultimate Chicken Horse, la sala de Duck Game y, en Brawlhalla, una sala de espera con bots o entrenamiento. Lo que diferencia a cada juego es dónde viven los ajustes de partida, no cuántas pantallas tiene el menú.

### Cited Findings
- **Duck Game:** según un usuario de r/duckgame (testimonio, no documentación oficial), las reglas de partida se cambian al crear el lobby o desde el menú de pausa dentro del lobby. Esto indica que el lobby es una sala jugable con los ajustes en la pausa — [Reddit r/duckgame (espejo)](https://axebps-redlib.hf.space/r/duckgame/comments/1jrfcox/dumb_noob_question_how_do_i_change_the_game_mode)
- **Ultimate Chicken Horse:** la casa del árbol funciona como lobby del juego — [Steam Discussions UCH](https://steamcommunity.com/app/386940/discussions/0/405692224229453172). Estando en la casa del árbol se abre la pausa y se pulsa "Lobby" para ver el código de invitación de 4 letras, que viene oculto por defecto — [UCH Wiki](https://ultimate-chicken-horse.fandom.com/wiki/Ultimate_Chicken_Horse_Wiki?oldid=1600) (dato del snippet de búsqueda; la página completa devolvió 402).
- **Brawlhalla:** separa cuatro niveles de ajustes:
  - Preferencias y Región se cambian desde el menú principal.
  - Las Reglas de juego (modo, equipos, vidas, tiempo, mapas, máx. jugadores) las cambia el dueño del lobby, en Custom Online y en **Couch Party** (el modo local).
  - Los Ajustes de lobby (privacidad, sistema de elección de mapa) son propios de Custom Online.
  - Existe una opción **"Waiting Room"** que deja elegir *Bot Match* o *Training* mientras se espera la cola: la espera se vuelve jugable.

  — [Brawlhalla Wiki – Settings](https://brawlhalla.wiki.gg/wiki/Settings)
- **TowerFall Ascension:** Versus "se lleva el lugar principal" en el menú principal, y Trials está "escondido en una esquina" del menú — [PC Gamer review](https://www.pcgamer.com/towerfall-ascension-review/) / [Game Informer review](https://www.gameinformer.com/games/towerfall_ascension/b/playstation4/archive/2014/03/12/towerfall-review.aspx) (vía snippets). También hay una sección "Archives" de estadísticas (Session Stats, Global Stats) — [Steam TowerFall](https://store.steampowered.com/app/251470)
- **Fall Guys:** el lobby principal se rediseñó en la Temporada 5 — [Wikipedia (espejo)](https://wiki.riteme.site/wiki/Fall_Guys). El "Show Selector" pasó a llamarse "Game Selector" y agrupa los modos Knockout (solos, dúos, escuadras) y Explore — [Fall Forever Update](https://fallguys.com/news/fall-forever-update). Antes se había dividido en una sección "featured" y otra de niveles hechos por Mediatonic — [June 2023 patch notes](https://fallguys.com/news/official-june-2023-2nd-patch-notes)
- **Gang Beasts:**
  - Un parche beta dice que los servidores hosteados por jugadores aún eran accesibles con la opción **Direct Connection** del menú online — [Gang Beasts patch notes](https://gangbeasts.game/posts/2016/12/21/hgxgssm2b4n7me03ixuk3eg8b4443o)
  - Un parche posterior dice que desde la pantalla de título se puede entrar directo al lobby de un amigo con el overlay de Steam (Join game), saltándose la búsqueda — [Gang Beasts posts](https://gangbeasts.game/posts)
  - Un mod comunitario (ProCon) añade "Host" y "Join" con código al menú principal, señal de que la comunidad echaba en falta ese flujo — [Thunderstore ProCon](https://thunderstore.io/c/gang-beasts/p/AxisGames/ProCon/)
- **Among Us:** para hostear online se elige *Create Game* bajo *Host*. Los demás se unen con un código de sala desde PC o móvil — [PC Gamer crossplay](https://www.pcgamer.com/among-us-crossplay-pc-and-mobile)

### Inferences
- Patrón recurrente: **título → (local | online) → lobby jugable**. Las reglas de partida se cambian dentro del lobby (pausa o terminales), no en pantallas previas. Eso encaja con "la casa de los fans" como lobby: los ajustes de partida pueden vivir en objetos de la casa (p. ej. la TV o un control remoto) o en la pausa del lobby.
- En el caso más corto, jugar en local toma 1–2 clics desde el título si el lobby es jugable y la partida arranca con un "listo" de cada jugador (conocimiento previo, no verificado: así lo hacen UCH y Duck Game).
- Dar a los modos secundarios menos protagonismo que al modo principal (Trials de TowerFall en una esquina) es una jerarquía clara que vale imitar en concepto.
- Que la comunidad de Gang Beasts haya creado un mod de Host/Join con código indica que un flujo "Hostear / Unirse por código o IP" visible en el menú es una necesidad real en juegos LAN/P2P.

### Gaps
- No se obtuvo la lista exacta de entradas del menú principal de Duck Game, Stick Fight, Brawl Stars, Overcooked 2 ni Among Us actual. Las wikis Fandom devolvieron 402 y no apareció la Game UI Database (gameuidatabase.com) en las búsquedas.
- Conocimiento previo, no verificado:
  - En Duck Game cada jugador "entra" a su cabina o perfil en una sala y desde ahí cambia sombrero y perfil; el título es mínimo (jugar/online/opciones/salir).
  - Stick Fight arranca directamente en un lobby jugable.
  - Overcooked 2 usa un mapa de mundo como menú (overworld en autobús).

## 2. Pausa en local vs online (quién pausa, quién controla, acciones del host, salir host vs cliente, confirmaciones)

### Takeaway
En local, la pausa congela el juego y suele controlarla quien la abrió. En online no se puede congelar la simulación compartida, así que se usa un overlay personal sin freeze, o solo el host puede pausar y los clientes ven un aviso. Las acciones de sesión (cambiar reglas, terminar partida) quedan para el host o dueño del lobby.

### Cited Findings
- Explicación técnica general: en multijugador "la pausa real es esencialmente imposible" sin el consentimiento de todos, porque el estado está repartido y congelar un cliente provoca desincronización — [DEV Community: Why pausing a game is surprisingly hard](https://dev.to/onsen/why-pausing-a-game-is-surprisingly-hard-devs-explain-171o)
- **Deep Rock Galactic:** solo el host puede pausar y los clientes ven un aviso — [DEV Community](https://dev.to/onsen/why-pausing-a-game-is-surprisingly-hard-devs-explain-171o)
- **It Takes Two:** la pausa ocurre solo cuando ambos jugadores están en un estado tipo menú — [DEV Community](https://dev.to/onsen/why-pausing-a-game-is-surprisingly-hard-devs-explain-171o)
- Muchos juegos online "simulan" la pausa con un overlay local que tapa la acción sin detener nada en el servidor — [snippet de búsqueda, DEV Community](https://dev.to/onsen/why-pausing-a-game-is-surprisingly-hard-devs-explain-171o)
- En co-op tipo Left 4 Dead, la pantalla entre rondas queda fija hasta que alguien pulsa OK y sirve de pausa natural — [GamesRadar](https://gamesradar.com/10-most-frustrating-things-about-gaming-online)
- State of Decay 2 y Deathloop solo permiten pausa real con el multijugador en "Offline" — [GameSkinny](https://www.gameskinny.com/tips/how-to-pause-in-state-of-decay-2/); [GameRevolution](https://www.gamerevolution.com/guides/692886-pause-deathloop-multiplayer-invasions-online-single-player)
- **Brawlhalla:** los ajustes genéricos (Audio, Video, Controles, Idioma) también están en el menú de pausa durante las partidas. Las Reglas de juego solo las cambia el dueño del lobby — [Brawlhalla Wiki – Settings](https://brawlhalla.wiki.gg/wiki/Settings)
- **Among Us:** solo el host cambia la configuración del lobby, y el menú de ajustes de partida solo es accesible en el lobby si eres host — [Gurugamer](https://gurugamer.com/mobile-games/how-to-change-among-us-settings-16368) / [Alphr](https://www.alphr.com/change-setting-among-us/)
- **Gang Beasts:** sus parches corrigen que el overlay de Steam abriera la pausa del juego y que el temporizador de cuenta atrás se viera sobre la pausa. Es decir, la pausa en online es una capa superpuesta, no un freeze — [Gang Beasts 0.5.0 patch notes](https://gangbeasts.game/posts/2016/12/21/hgxgssm2b4n7me03ixuk3eg8b4443o)
- **Stick Fight:** según reportes de usuarios, el banner del ganador quedaba encima de los botones de pausa, lo que indica que la pausa no detiene el flujo de ronda (hallazgo débil, snippet de itch.io sin confirmar) — [itch.io post](https://itch.io/post/564949)
- **Fall Guys:** se puede salir de una ronda cuando todo tu escuadrón está eliminado sin perder recompensas — [Fall Guys Tool Up update](https://fallguys.com/news/fall-guys-tool-up-update)
- **Overcooked 2:** si el host abre sesión online y el cliente tiene jugadores locales, se pregunta si se unen todos. Elegir "No" desconecta a los locales y solo entra el jugador principal, lo que obliga a confirmar explícitamente un cambio de sesión que afecta a varias personas — [Team17 Support](https://support.team17.com/en/articles/319376-overcooked-2-multiplayer-with-local-and-online-players-ps4-xbox-switch)

### Inferences
Para Racoon Rumble, que es host-authoritative en LAN:

1. **En local, misma máquina:** pausa real (freeze). La controla el mando que la abrió, con un indicador de "Pausa — Jugador N" y salida de la pausa por cualquiera con el botón de pausa. En las fuentes no hay consenso sobre si otros jugadores pueden navegar el menú (ver Gaps).
2. **En LAN, cliente:** overlay personal sin freeze, con Reanudar, Opciones y Salir de la partida. El personaje del cliente queda vulnerable o quieto mientras tanto.
3. **En LAN, host:** sus acciones extra serían terminar la ronda o partida, volver a la casa, expulsar y cambiar reglas. Podría tener una "pausa de host" opcional que congele a todos, con aviso visible en la TV o en el show, al estilo Deep Rock Galactic.
4. **Salir siendo host** cierra la sesión para todos, así que debe pedir confirmación explícita ("Se cerrará la sala para todos"). **Salir siendo cliente** solo lo saca a él y basta una confirmación ligera.
5. Las pantallas entre rondas (podio, mejores momentos) son pausas naturales: conviene que no avancen solas sin un "listo", o que tengan un temporizador largo.

### Gaps
- No se encontró documentación oficial sobre quién controla el menú de pausa en local en Duck Game, TowerFall, Overcooked 2 o UCH (cualquier mando o solo quien pausó). Conocimiento previo, no verificado: en muchos juegos locales cualquier mando navega la pausa, pero varios restringen la navegación al jugador que la abrió.
- No se encontró cómo maneja Duck Game online la pausa ni la expulsión (kick/ban) del host.
- No se encontró la migración de host de Among Us: la wiki Fandom devolvió 402.

## 3. Salir del lobby al título; botón Atrás de Android; "Salir" ausente en móvil

### Takeaway
Android empuja a que el botón o gesto Atrás tenga un comportamiento predecible: si se intercepta, debe ser para lógica de UI (abrir pausa, mostrar un diálogo "¿Seguro?"). La práctica habitual en juegos es que Atrás abra la pausa, cierre submenús y, en la raíz, pida confirmación antes de salir.

### Cited Findings
- Android: a partir de Android 15 la animación "predictive back" (volver al inicio) está activa por defecto para las apps que la soportan, y el gesto Atrás *previsualiza* adónde lleva — [Android Developers – Predictive back](https://developer.android.com/guide/navigation/predictive-back-gesture)
- Android recomienda usar los callbacks de Atrás para lógica de UI ("mostrar un diálogo o una animación") y no para lógica de negocio. Si una app intercepta con prioridad por defecto, la animación predictiva no corre y la app debe manejar el evento — [Android Developers](https://developer.android.com/guide/navigation/predictive-back-gesture)
- Android describe un patrón de pila de callbacks: uno de "¿Estás seguro?" activo solo en ciertos estados, debajo un manejador de pantalla, luego la navegación, y al final el sistema, que en la raíz sale de la app — [Android Developers](https://developer.android.com/guide/navigation/predictive-back-gesture)
- Interceptar `KeyEvent.KEYCODE_BACK` "ya no está soportado" como vía para capturar el Atrás; se recomienda `OnBackPressedCallback` / `OnBackInvokedCallback` — [Android Developers](https://developer.android.com/guide/navigation/predictive-back-gesture)
- Flutter documenta un widget (PopScope) para evitar que el usuario salga por accidente de una pantalla, compatible con predictive back — [Flutter docs](https://docs.flutter.dev/platform-integration/android/predictive-back.html)

### Inferences
- Mapa propuesto para el botón Atrás en Racoon Rumble (Android):
  - En partida: abre la pausa.
  - En la pausa o en submenús: cierra o retrocede un nivel.
  - En el lobby (casa de los fans): abre la pausa del lobby, con la opción "Volver al título".
  - En el título: diálogo "¿Salir del juego?" o dejar que el sistema salga.
- En móvil la convención es no mostrar "Salir del juego", porque el sistema cierra apps. En PC sí aparece. Es conocimiento previo, no verificado con fuentes en esta sesión; ver Gaps.
- GameMaker en Android recibe el Atrás como una tecla (`vk_backspace` / back). Habría que verificar cómo convive con predictive back en el export de GameMaker para Android 15/16 (conocimiento previo, no verificado).

### Gaps
- No se encontró una guía oficial (Google Play / Apple HIG) que diga explícitamente "no pongas botón Salir en móvil". Apple históricamente desaconseja cerrar la app por programa (conocimiento previo, no verificado aquí).
- No se encontraron ejemplos documentados de qué hace el Atrás de Android en Among Us, Brawl Stars o Brawlhalla Mobile.

## 4. Taxonomía del menú de Opciones (qué incluyen realmente los party games)

### Takeaway
La taxonomía estándar es Audio / Video / Controles / Juego / Idioma, y a veces Accesibilidad. Los party games incluyen poco: volumen de música y efectos, modo de pantalla (solo PC), controles, idioma, más preferencias de legibilidad (nombres, iconos, cámara, fondos). Las reglas de partida van aparte, en el lobby.

### Cited Findings
- Brawlhalla separa:
  - **Ajustes genéricos**: Audio (volumen de música y de efectos), Video (modo de pantalla Completa/Maximizada/Ventana, solo PC), Controles e Idioma. También están accesibles desde la pausa.
  - **Preferencias**: mostrar nombres (Todos / Solo tú / Tu equipo / Nunca / Solo HUD), iconos de equipo, tamaño de nombres e iconos, modo de cámara (Default, Action, Classic, Fixed, Close), temporizador de stock, fondos (simples / desenfoque bajo, medio y alto), sala de espera y "Combat Broadcast".
  - **Sistema**: visibilidad del chat (PC), repeticiones, gráficos del menú Calidad/Rendimiento (solo móvil), retraso del espectador y modo streamer.
  - **Región**.

  — [Brawlhalla Wiki – Settings](https://brawlhalla.wiki.gg/wiki/Settings)
- Brawlhalla no tiene una categoría dedicada de Accesibilidad. El desenfoque de fondo y los tamaños de nombre e icono cumplen ese papel, ayudando a no perder de vista al personaje — [Brawlhalla Wiki – Settings](https://brawlhalla.wiki.gg/wiki/Settings)
- Among Us tuvo una pestaña "Graphics" en móvil hasta la versión 2019.6.26 (dato desactualizado) — [Among Us Wiki – Settings (snippet)](https://breezewiki.discard.no/among-us/wiki/Settings)

### Inferences
Opciones mínimas viables para Racoon Rumble:

- **Audio:** música, efectos y quizá la voz del presentador o show.
- **Pantalla:** pantalla completa o ventana y escala de píxeles. Solo en PC.
- **Controles:** remapeo por mando y opacidad y tamaño de los botones táctiles. Esto último es solo para móvil y ya está en el proyecto: fase 9, botones táctiles.
- **Juego/Legibilidad:** tamaño de nombres o indicadores sobre la cabeza y sacudida de pantalla on/off. La sacudida es un clásico de accesibilidad (conocimiento previo, no verificado).
- **Idioma.**

Las **reglas de partida** (rondas, shows, modificadores) deberían ir en el lobby o la casa y ser del host, no del menú de Opciones, igual que Brawlhalla separa Game Rules de Settings.

### Gaps
- No se verificaron los menús de opciones de Duck Game, Overcooked 2 (que sí tiene opciones de accesibilidad conocidas, no verificado), Fall Guys, Stick Fight ni UCH.
- No se consultaron las Game Accessibility Guidelines ni las Xbox Accessibility Guidelines en esta sesión.

## 5. Diferencias móvil vs PC en el mismo juego

### Takeaway
Las diferencias documentadas son pequeñas y concretas: en móvil desaparecen las opciones de ventana y display (exclusivas de PC), aparecen ajustes de rendimiento y cámaras más cercanas, y el flujo de host/código es idéntico entre plataformas para no romper el crossplay.

### Cited Findings
- **Brawlhalla:**
  - "Menu Graphics" (Calidad/Rendimiento) es exclusivo de móvil.
  - Display Mode, visibilidad del chat y gestión de replays son exclusivos de PC.
  - La cámara "Close" es la predeterminada en móvil y consola.

  — [Brawlhalla Wiki – Settings](https://brawlhalla.wiki.gg/wiki/Settings)
- **Among Us:** los pasos para cambiar ajustes en móvil son prácticamente iguales a los de PC — [Gurugamer](https://gurugamer.com/mobile-games/how-to-change-among-us-settings-16368). Hostear es igual en todas las plataformas y el código de sala se introduce en PC o en móvil — [PC Gamer crossplay](https://www.pcgamer.com/among-us-crossplay-pc-and-mobile); [Gamertweak](https://gamertweak.com/among-us-crossplay-pc-mobile)
- **Among Us:** en móvil usa un esquema de control "muy similar a la mayoría de juegos móviles modernos" — [Sportskeeda](https://sportskeeda.com/esports/is-better-play-among-us-pc-mobile)

### Inferences
- Patrón: **misma arquitectura de menús, distinta densidad**. En móvil van menos opciones, botones más grandes, sin "Salir" y con la cámara más cerrada. En PC se suman ventana, resolución y remapeo de teclado.
- Para Racoon Rumble, el flujo de "unirse por LAN" debería verse igual en Android y PC (lista de salas + IP manual), y solo cambiar el tamaño de los elementos y la entrada táctil.

### Gaps
- No se obtuvieron comparativas verificadas del menú principal de Brawl Stars (exclusivo móvil), Stardew Valley móvil vs PC, ni capturas de Game UI Database.
- No hay fuentes en esta sesión sobre cómo Brawlhalla Mobile resuelve la pausa táctil.
