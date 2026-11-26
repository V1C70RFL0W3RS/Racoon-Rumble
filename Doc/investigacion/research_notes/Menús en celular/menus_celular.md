# Menús en celular (landscape): botones y layouts para Racoon Rumble

Contexto: party game 2D pixel art, tema canal de TV retro (TC15, ticker amarillo, naranja de marca), GameMaker, PC + Android, solo horizontal. Menú principal: Jugar aquí, Crear partida LAN, Unirse a LAN, Opciones, Créditos (+ Salir solo en PC). En PC funciona una lista de texto con la elegida en "placa de noticiero" amarilla; en el teléfono no.

Investigación de noviembre de 2026. Complementa, sin repetir, `Diseño de menús y HUD multiplataforma/escalado_legibilidad.md` (tamaños mm/dp/px, áreas seguras, escalado entero, fuentes pixel por DPI), `navegacion_input_reasignacion.md` (foco único, activar al soltar), `hud_accesibilidad_feel.md` (tiempos de animación, sonidos UI) y `flujo_menus_pausa.md` (estructura del menú, Salir ausente en móvil). Las cifras de allí se dan por sabidas: 48 dp ≈ 7,6 mm ≈ 20 píxeles de juego a ×6 en un teléfono de 6,5"; 10-12 mm cómodo ≈ 27-32 píxeles de juego.

Marcas: **[NV]** = no verificado con fuente o captura en esta sesión (observación de memoria/conocimiento general del autor, a confirmar mirando el juego).

---

## 1. Alcance del pulgar con el teléfono en horizontal

### Conclusión
Con el teléfono horizontal y agarrado con las dos manos, cada pulgar cubre cómodamente su borde lateral y el tercio inferior de su lado. El centro de la pantalla es lo más preciso, pero hay que estirar el pulgar o soltar una mano. Los bordes superior e inferior son la peor zona. La acción principal (Jugar) va grande en la zona del pulgar derecho (abajo a la derecha, o centro-derecha). Lo secundario o poco frecuente (Opciones, Créditos, volver) va en botones chicos de ícono en las esquinas superiores, que es justo lo que Apple recomienda para juegos.

### Hallazgos citados
- Apple HIG (Game controls): "Place frequently used buttons near a player's thumb" y "Place secondary controls, like menus, at the top of the screen". Pide respetar áreas seguras (Dynamic Island, indicador de inicio) e incluye un mapa de calor para iPhone en horizontal. Tamaño mínimo: 44x44 pt para controles frecuentes y 28x28 pt para los menos importantes, como menús. — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls.md)
- Apple HIG (Menus › In-game menus): si al escalar el juego a un teléfono los menús quedan chicos, "modify the size of the tap targets and consider alternative ways to communicate the menu's content". Pone primero los ítems importantes y evita submenús de más de un nivel. — [Apple HIG: Menus](https://developer.apple.com/design/human-interface-guidelines/menus.md)
- Steven Hoober (2013, 1.333 observaciones): 49% usa el teléfono con una mano, 36% acunado y 15% con dos manos. De ese 15%, solo el 10% lo tenía en horizontal, porque fuera de los juegos el horizontal es raro. — [UXmatters: How Do Users Really Hold Mobile Devices?](https://www.uxmatters.com/mt/archives/2013/02/how-do-users-really-hold-mobile-devices.php)
- Hoober: el centro de la pantalla es lo más rápido y preciso. Fuera del centro la gente suele cambiar de agarre o usar las dos manos (resumen de su estudio). — [Smashing Magazine: The Thumb Zone (Ingram, 2016)](https://www.smashingmagazine.com/2016/09/the-thumb-zone-designing-for-mobile-users); ver también las cifras de 7 mm en el centro y 12 mm en las esquinas ya citadas en `escalado_legibilidad.md`.
- Josh Clark (2015): con las dos manos, los dos pulgares forman "a pair of mirrored, overlapping thumb zones at the screen's bottom" (phablets). En tablets sostenidas por los lados lo más amigable son los costados y las esquinas superiores. Los bordes de arriba y abajo son "hostile zones" y "the bottom is especially tough". — [A List Apart: How We Hold Our Gadgets](https://alistapart.com/article/how-we-hold-our-gadgets/)
- Supercell, rediseño de UI de Clash of Clans (juego horizontal): espejó las dos acciones principales en las esquinas inferiores, Battle abajo a la izquierda y Build abajo a la derecha, "to give the two halves of the core loop equal weight". Pasó Ajustes y Buzón adentro del Perfil. — [Supercell: We've revamped the Clash of Clans UI](https://supercell.com/en/games/clashofclans/blog/news/weve-revamped-the-clash-of-clans-user-interface/)
- GameAnalytics / Game Developer (2019): el horizontal da "dos pulgares" y más área tocable. Usa mapas verde/amarillo/rojo de alcance. Hearthstone movió los botones difíciles de alcanzar a donde descansan los pulgares. — [Game Developer: Mobile vs Desktop UI](https://www.gamedeveloper.com/design/mobile-vs-desktop-ui-how-they-differ-in-design)
- Playdigious, en el port de Dead Cells, sacó la UI de la parte de abajo de la pantalla, donde están los pulgares, para liberar ese espacio para los controles. — [TouchArcade (2019)](https://toucharcade.com/2019/05/07/dead-cells-mobile-blog-post/); [Siliconera](https://www.siliconera.com/2019/05/07/dead-cells-heads-to-smartphones-with-a-new-mobile-friendly-interface/)
- La "thumb zone" fija es discutida porque el agarre varía mucho. — [Addy Osmani: Modern Touch-Friendly Design](https://addyosmani.com/blog/touch-friendly-design/)

### Inferencias
- Mapa práctico para 320x180 en horizontal:
  - **Verde:** franja inferior y lateral de cada lado, unos 0-35% desde cada borde lateral y la mitad inferior de la altura, sin pegarse al borde de abajo.
  - **Amarillo:** el centro, preciso pero de alcance medio.
  - **Rojo:** la franja superior central, el borde inferior pegado a la barra de gestos y las esquinas extremas.
- En un menú no hay joystick que ocupe el pulgar izquierdo, así que el centro y el centro-derecha son buenos para Jugar: es preciso y el pulgar derecho llega sin soltar el teléfono. Abajo a la derecha es la convención de los juegos de lobby (ver P2).
- Opciones y Créditos son poco frecuentes. Apple manda los menús secundarios arriba, y que cueste un poco alcanzarlos es aceptable y hasta evita toques accidentales.
- Unos 10% de los jugadores son zurdos: no meter nada exclusivamente en la esquina inferior derecha que no tenga alternativa (también se puede tocar con el pulgar izquierdo cruzando, o tener la lista centrada).

### Huecos
- No encontré un mapa de calor publicado y medido de dos pulgares en un teléfono horizontal. El de Apple es una figura sin datos, y Hoober y Clark midieron sobre todo en vertical y en tablets. No encontré charlas GDC específicas sobre ergonomía de menús de lobby.

---

## 2. Patrones de menús principales de juegos móviles populares

### Conclusión
Casi todos los juegos de lobby horizontales usan el mismo esquema:
- un botón JUGAR enorme, de color saturado (amarillo o verde), abajo a la derecha;
- el personaje o la mascota en el centro;
- botones de ícono con etiqueta corta en columnas a los costados;
- monedas y engranaje de ajustes arriba.

Los juegos premium o pixel art portados de PC (Stardew, Terraria, Dead Cells) suelen conservar una lista vertical centrada de botones grandes con etiqueta, sin cuadrícula de tarjetas. Racoon Rumble tiene pocas entradas y no tiene tienda, así que se parece más al segundo grupo, pero le conviene tomar del primero el botón principal destacado y los íconos secundarios en las esquinas.

### Hallazgos citados
- **Brawl Stars:** el botón "Play" es "big and bold in bright yellow" y es lo más prominente de la home. La crítica señala que el exceso de botones y eventos satura a los nuevos jugadores. — [Pratt IXD: Design critique Brawl Stars (2025)](https://ixd.prattsi.org/2025/02/design-critique-brawl-stars/). Un columnista lo describe así: "the menus take up just the right amount of space, the buttons are positioned perfectly". — [PocketGamer.biz](https://www.pocketgamer.biz/why-are-people-still-playing-brawl-stars). Su posición abajo a la derecha, con el selector de modo a su izquierda, es **[NV]** (de memoria; ninguna fuente lo dice).
- **Stumble Guys:** arriba van monedas, gemas y Ajustes (⚙️). La home reúne Shop, Customize, Friends, Missions, Party y Play, y las habilidades van "right beside your Stumbler". El Play grande abajo a la derecha es **[NV]**. — [Stumble Guys Help: What can I find in the Home Screen](https://stumbleguys.helpshift.com/hc/en/4-stumble-guys/faq/66-what-can-i-find-in-the-home-screen/)
- **Clash of Clans (horizontal):** las acciones principales espejadas en las dos esquinas inferiores, y lo secundario metido en el Perfil (ver P1). — [Supercell](https://supercell.com/en/games/clashofclans/blog/news/weve-revamped-the-clash-of-clans-user-interface/)
- **Clash Royale (vertical, solo como nota):** botón Batalla amarillo grande en el centro inferior y barra de pestañas abajo **[NV]**. No aplica directamente porque es vertical. Lo útil es el principio de un CTA amarillo dominante.
- **Minecraft Bedrock:** el menú clásico es una pila central de botones anchos (Play, Settings, Marketplace…), con Social, Perfil e Inbox como botones aparte. En el rediseño Ore UI (en Preview), Play, Marketplace y Dressing Room van a la izquierda, el personaje grande a la derecha y Settings e Inbox arriba a la derecha. — [Minecraft Wiki: Main menu](https://minecraft.wiki/w/Main_menu)
- **Pokémon UNITE:** se entra por "Unite Battle" desde la pantalla principal y los ajustes viven en el "Trainer Menu". — [Game8](https://game8.co/games/Pokemon-UNITE/archives/335599). Que el botón de batalla vaya abajo a la derecha es **[NV]**.
- **Among Us:** el engranaje de ajustes está en el menú principal y, en lobby y partida, arriba a la derecha. Hay modos Online, Local y Freeplay. — [Bo3.gg](https://bo3.gg/games/articles/how-to-play-among-us-on-mobile-platforms). Que Online/Local/Freeplay sean botones grandes apilados al centro, con una fila de íconos chicos abajo (cómo jugar, ajustes, cuenta), es **[NV]**. Es el caso más parecido a Racoon Rumble: local, online y libre.
- **Stardew Valley móvil:** pantalla de título con New, Load y Co-op (Co-op con Host/Join por IP, experimental). — [Shacknews](https://shacknews.com/article/142116/stardew-valley-mobile-multiplayer); [PC Gamer](https://pcgamer.com/games/life-sim/stardew-valleys-latest-update-added-a-secret-experimental-mobile-multiplayer-mode-and-you-have-to-use-the-konami-code-on-a-bunch-of-leaves-to-unlock-it). Los botones son paneles de madera pixel art grandes en fila horizontal bajo el logo, al estilo PC **[NV]**.
- **Dead Cells móvil:** UI reubicada lejos de los pulgares y botones virtuales con tamaño y posición ajustables. — [Siliconera](https://www.siliconera.com/2019/05/07/dead-cells-heads-to-smartphones-with-a-new-mobile-friendly-interface/)
- **Shovel Knight:** Yacht Club no quiso un port directo a móvil por miedo a una experiencia "subpar" con los controles. — [PocketGamer](https://pocketgamer.com/shovel-knight/a-new-shovel-knight-game-may-be-heading-to-mobile)
- **Subway Surfers:** es vertical y se juega "tocando para empezar" **[NV]**. No aplica.
- **Fall Guys móvil:** lobby heredado de consola, con Play abajo a la derecha y el personaje al centro **[NV]**.
- GameAnalytics (2025): el botón de jugar debe ser más grande que todo lo que lo rodea, con un color propio (sugieren verde y evitar rojo, que queda para cancelar) y, si se quiere, un brillo o meneo sutil, aplicado a un solo elemento. — [GameAnalytics: How to make your game UI shine](https://www.gameanalytics.com/blog/how-to-make-your-game-ui-shine-and-increase-conversions)

### Inferencias
- Patrón repetido: **1 CTA gigante + íconos secundarios en las esquinas + personaje al centro**. Lo que hace legible el lobby es la jerarquía (un elemento domina), no la lista.
- Las cuadrículas de tarjetas sirven cuando hay muchos modos o eventos. Con 3 formas de jugar, una fila de 3 "tarjetas" grandes, cada una con dibujo y etiqueta, sí funciona y deja ver las tres opciones de un vistazo (ver Layout B en P5).
- Para el tema TV, el amarillo del ticker ya cumple el papel del "amarillo Brawl Stars" para el CTA. El naranja de marca puede ser el borde o la sombra.

### Huecos
- No pude verificar con capturas las posiciones exactas en Brawl Stars, Stumble Guys, Pokémon UNITE, Fall Guys y Among Us: los wikis bloquearon el acceso automatizado y no consulté Game UI Database. Conviene abrir cada juego, o buscar capturas en gameuidatabase.com, antes de copiar posiciones exactas.

---

## 3. Diseño visual de botones que "se leen" como tocables

### Conclusión
En el teléfono, el texto suelto no parece tocable: hace falta una **forma con borde y volumen** (placa o pastilla con sombra inferior de 2-4 px de arte), **ícono + etiqueta corta**, área táctil de al menos 10 mm para lo importante y unos 7-8 mm para íconos secundarios, separaciones de 2 mm o más, y un estado presionado visible aunque el dedo tape el botón: hundir el botón (perder la sombra y bajar 1-2 px), oscurecerlo y agregar sonido y vibración corta.

### Hallazgos citados
- Apple: "Always include visible and tactile press states". Un control "feels unresponsive without a visual and physical press state". Pide un efecto, como un brillo, que se vea aunque el dedo tape el control, combinado con sonido y háptica. Pide íconos que comuniquen la acción, no formas abstractas. — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls.md)
- Apple: botones de iOS de al menos 44x44 pt, mínimo 28x28 pt. Los botones "too small or too close together can frustrate players". — [Apple HIG: Designing for games](https://developer.apple.com/design/human-interface-guidelines/designing-for-games.md)
- Apple Menus: en un grupo, poner íconos a todos los ítems o a ninguno, y no usar un ícono si no hay uno claro. — [Apple HIG: Menus](https://developer.apple.com/design/human-interface-guidelines/menus.md)
- Android Haptics: preferir hápticos "clear and rich" sobre zumbidos. Para botones, usar los efectos predefinidos (`HapticFeedbackConstants` / `VibrationEffect`), ser consistente y usarlos con moderación. — [Android Developers: Haptics design principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles). Al presionar el háptico debe sentirse más fuerte que al soltar. — [AOSP: Haptics UX design](https://source.android.com/docs/core/interaction/haptics/haptics-ux-design)
- Escala al presionar (patrón de UI general, fuente de menor rigor): bajar a 0,95-0,98 en 75-100 ms y rebotar al soltar. Todo toque debe tener respuesta en unos 100 ms. — [Motion dictionary: scale on press](https://motion-dict.pages.dev/entry/scale-on-press)
- Jerarquía por tamaño, color y posición propia del CTA. — [GameAnalytics](https://www.gameanalytics.com/blog/how-to-make-your-game-ui-shine-and-increase-conversions)
- Tamaños en mm, precisión en esquinas (12 mm) y separación: ya cubiertos en `escalado_legibilidad.md` §1 (Hoober, Android 48 dp). Activar al soltar y foco único: `navegacion_input_reasignacion.md` §1 (XAG 107).

### Inferencias
Receta para Racoon Rumble, en píxeles de juego a ×6 en un teléfono de 6,5" (1 px de arte ≈ 0,38 mm):
- **CTA "Jugar aquí":** unos 96x32 px de arte (≈ 36x12 mm). Placa amarilla del ticker, borde oscuro de 1 px, sombra naranja o marrón de 3 px abajo y texto en la fuente grande, de al menos 12 px de cuerpo según `escalado_legibilidad.md`.
- **Botones secundarios de lista o tarjeta:** unos 80x24 px de arte (≈ 30x9 mm). Placa crema u oscura, con el mismo lenguaje de bordes y sombra y un ícono de 12-16 px a la izquierda.
- **Íconos de esquina (Opciones ⚙, Créditos ★/🎬, Atrás ←):** el dibujo puede ser de 16-20 px, pero el hitbox de 24x24 px (≈ 9 mm), extendido más allá del sprite.
- **Separación:** de 6 px de arte o más entre hitboxes (≈ 2,3 mm), y más alrededor de "Salir" o "Abandonar".
- **Estado presionado:** sprite hundido (sin sombra y desplazado 2 px hacia abajo) mientras el dedo esté encima, más un tono más oscuro. Al soltar dentro: sonido de confirmar y `VibrationEffect` corto (EFFECT_CLICK) si el usuario no lo desactivó. Si el dedo sale del botón antes de soltar, vuelve a normal sin activar.
- La "flecha y placa amarilla" de PC indica foco de teclado o mando. En táctil no hay foco previo al toque, así que la placa amarilla debe ser el estilo permanente del botón principal y no un realce que se mueve. Si se conecta un mando en Android, se suma un contorno o flechas de foco encima.
- **Contraste sobre fondos animados:** si el fondo es la casa o un plató en movimiento, poner bajo los botones una banda oscura semitransparente (tipo zócalo de noticiero) o darles contorno oscuro de 1 px.

### Huecos
- No hay una fuente primaria de juegos con milisegundos o porcentajes de escala para botones presionados. Las cifras son de sistemas de UI generales. No medí la latencia háptica en GameMaker: hay que ver si su API de vibración en Android permite efectos predefinidos o solo duración, lo que podría requerir una extensión **[NV]**.

---

## 4. Particularidades de pixel art para botones móviles

### Conclusión
Hay que dibujar los botones como **9-slice** (esquinas fijas, bordes y centro estirables o repetidos) a escala de arte 1:1 y escalar todo el GUI por un **entero** calculado por DPI. Los bordes deben ser simples (1-2 px), sin texturas en los tramos que se estiran. Texto e íconos van en sprites o fuentes separados, nunca horneados dentro del panel. Las fuentes pixel y el tamaño mínimo por DPI ya están resueltos en `escalado_legibilidad.md` §4.

### Hallazgos citados
- El 9-slice es la solución estándar para botones y paneles escalables en pixel art. Los bordes con mucho detalle se rompen al estirarse, así que la rejilla de píxeles es la restricción principal. Varios desarrolladores recomiendan arte a 1:1 más 9-slice y escalado solo por factores enteros. Otro desarrollador tuvo que escalar los botones ×3-4 para que se vieran bien en móvil. — [Cursa: UI scaling for mobile games](https://cursa.app/en/page/ui-scaling-for-mobile-games-layout-systems-and-readability); [itch.io (hilo de devs)](https://itch.io/post/10129228)
- Alternativa: diseñar el GUI a la resolución nativa del juego (480x270 en ese caso) y hacer zoom entero de toda la capa. — [Defold forum: GUI for pixel art games](https://forum.defold.com/t/gui-for-pixel-art-games-heres-how/77704)
- Phaser PixUI (2026) existe justamente para asegurar escalado entero de UI pixel en distintas pantallas. — [Phaser news](https://phaser.io/news/2026/02/phaser-pixel-art-ui-library)
- Contraste de luminancia alto entre el texto crítico y su fondo inmediato. Probar la legibilidad escalada, no solo en capturas ideales. — [DEV: Pixel art UI readability 2026](https://dev.to/gamineai/pixel-art-ui-readability-in-2026-color-and-contrast-rules-that-prevent-store-screenshot-rejection-2d5f) (fuente de menor rigor)

### Inferencias
- En GameMaker: sprite de placa con nine-slice activado en el editor de sprites (Nine Slice, modo Repeat o Stretch para el centro liso), dibujado en el GUI con `draw_sprite_stretched` a tamaño entero × `escala_ui`. Mantener el ancho de cada botón en múltiplos de la escala para que no haya píxeles desiguales. **[NV]**: el comportamiento exacto de nine-slice con `draw_sprite_stretched` en GUI conviene probarlo.
- Que haya dos escalas no es un problema: el GUI puede ir a una escala entera distinta de la del mundo (por ejemplo, mundo ×6 y GUI ×5 en un teléfono chico) siempre que cada capa sea entera en sí misma.
- Sombra "chunky" en pixel art: una franja sólida de 2-3 px de un tono más oscuro bajo la placa, sin degradado. El estado presionado mueve la placa hacia abajo esos mismos px. Es barato y se lee claramente como tocable.
- Íconos de 16x16 px de arte, con silueta de 1 px de contorno oscuro, para que se lean sobre cualquier fondo.

### Huecos
- No encontré estudios controlados de legibilidad de fuentes pixel en teléfonos. Todo es práctica de desarrolladores.

---

## 5. Tres layouts propuestos para el menú principal en el teléfono (y cómo se extienden)

Supuestos comunes:
- GUI 320x180 de arte a escala entera.
- Margen de área segura de 12-16 px de arte a los costados (notch) y 8 px abajo (gestos).
- Logo TC15/Racoon Rumble arriba a la izquierda o al centro.
- Ticker amarillo de noticias como banda inferior decorativa, no tocable, o superior si molesta a los pulgares.
- "Salir" no existe en Android; la tecla Atrás de Android abre "¿Salir del juego?" (ver `flujo_menus_pausa.md` §3).

### Layout A: "Lobby" (CTA abajo a la derecha + íconos en las esquinas)
```
[logo TC15]                                 [⚙] [★]
                 (mapache animado
                  en el plató)
[ Unirse a LAN ]                    ┌───────────────┐
[ Crear LAN    ]                    │  JUGAR AQUÍ ▶ │
                                    └───────────────┘
═══════ ticker amarillo: noticias ════════════════════
```
- **Cómo funciona:** "Jugar aquí" en placa amarilla grande, abajo a la derecha (pulgar derecho). Las dos opciones LAN como placas medianas abajo a la izquierda (pulgar izquierdo). Opciones y Créditos como íconos de 24x24 arriba a la derecha.
- **Pros:**
  - Es el patrón de Brawl Stars, Stumble Guys y Fall Guys, que los jugadores móviles ya conocen.
  - Cada pulgar tiene su grupo sin soltar el teléfono.
  - Deja el centro para el personaje y el tema TV.
  - Opciones y Créditos casi no se tocan por accidente.
- **Contras:**
  - Separa físicamente las tres formas de jugar, aunque conceptualmente son hermanas.
  - Para los zurdos, el CTA queda del lado menos hábil.
  - Hay que diseñar un layout distinto del de PC.
  - Con mando o teclado, el orden de foco debe definirse a mano (por ejemplo, Jugar → Crear → Unirse → ⚙ → ★).

### Layout B: "Grilla de canales" (3 tarjetas grandes + íconos en las esquinas)
```
[logo TC15 · EN VIVO]                       [⚙] [★]
┌──────────┐  ┌──────────┐  ┌──────────┐
│ (sofá)   │  │ (antena) │  │ (cable)  │
│ JUGAR    │  │ CREAR    │  │ UNIRSE   │
│ AQUÍ     │  │ LAN      │  │ A LAN    │
└──────────┘  └──────────┘  └──────────┘
═══════ ticker amarillo ═════════════════════════════
```
- **Cómo funciona:** tres tarjetas de unos 88x72 px de arte (≈ 33x27 mm), centradas en la mitad inferior. Cada una es como un "canal" o pantalla de TV con un dibujo pixel y una etiqueta. "Jugar aquí" es la más destacada: amarilla, un poco más grande y con un brillo lento; las otras dos van en crema y naranja. Opciones y Créditos van como íconos arriba a la derecha.
- **Pros:**
  - Las tres formas de jugar se ven y comparan de un vistazo.
  - Los objetivos son enormes y fáciles de tocar.
  - Encaja muy bien con el tema TV: "elige el canal", con estática al tocar y transición de cambio de canal.
  - Es simétrico, así que sirve igual para diestros y zurdos.
  - El mismo layout funciona en PC con mouse y mando (foco izquierda-derecha más las flechas de placa).
- **Contras:**
  - Requiere tres ilustraciones pixel.
  - La tarjeta central queda en la zona media, precisa pero de alcance amarillo.
  - Con textos largos en otros idiomas hay que vigilar el ancho de las etiquetas.

### Layout C: "Columna de noticiero" (lista vertical de placas, lado derecho)
```
[logo TC15]                     ┌────────────────────┐
                                │ ▶ JUGAR AQUÍ       │ (amarilla, grande)
  (mapache                      ├────────────────────┤
   presentador)                 │   Crear partida LAN│
                                │   Unirse a LAN     │
                                │   Opciones         │
                                │   Créditos         │
                                └────────────────────┘
═══════ ticker amarillo ═════════════════════════════
```
- **Cómo funciona:** es la evolución de lo que ya existe en PC. Todas las entradas pasan a ser **placas con forma** (ya no texto suelto) de al menos 24 px de alto, con ícono a la izquierda, apiladas en el tercio derecho. La primera es amarilla y más alta.
- **Pros:**
  - Cambia poco el código y el arte actuales.
  - Comparte layout con PC.
  - El orden coincide con el de lectura y foco.
  - Encaja con los "zócalos" de noticiero.
- **Contras:**
  - Con 5 placas de 24 px más márgenes hacen falta unos 150 px de los 180: queda justo, y la de abajo cae en la zona difícil, cerca de la barra de gestos.
  - Opciones y Créditos tienen el mismo peso visual que jugar.
  - Es menos "juego móvil" y más "menú de PC agrandado", justo lo que el usuario dice que no le gusta, aunque con placas se nota mucho menos.

### Recomendación
**B, con dos elementos de A.** El CTA amarillo destacado en la tarjeta "Jugar aquí" y Opciones y Créditos como íconos en la esquina superior derecha (Apple: menús secundarios arriba). Es el que mejor aprovecha el tema TV, es simétrico para zurdos, tiene los objetivos más grandes y sirve igual en PC con mouse o mando, con lo que se evita mantener dos menús. Si el arte de tres tarjetas es demasiado trabajo ahora, **C con placas** es el paso intermedio barato.

### Cómo se aplica a Opciones y a Pausa
- **Opciones (teléfono):**
  - Pestañas grandes arriba (Audio, Video, Controles, Accesibilidad) como placas de 24 px de alto.
  - Filas de al menos 24 px de arte (≈ 9-10 mm, como pide Hoober para filas) con la etiqueta a la izquierda y el control a la derecha: toggles grandes tipo interruptor y sliders con perilla de 16 px o más y hitbox de 24 px. Además del arrastre, botones − / + a los lados.
  - Botón "← Atrás" como ícono arriba a la izquierda, igual en todas las pantallas, además de la tecla Atrás de Android.
  - Si hay que desplazar, dejar scroll vertical con arrastre (no solo flechas) y mostrar media fila cortada para que se note que sigue.
- **Pausa (teléfono):**
  - El botón de pausa del HUD va arriba en el centro o arriba a la derecha: chico, pero con hitbox de 24 px, y lejos de los controles de juego.
  - El control remoto inclinado ya existente funciona si sus botones son placas con forma de 24 px de alto o más. Reanudar, en amarillo, va arriba y es el más grande.
  - "Abandonar o volver al menú" va al final, separado por un hueco extra y con confirmación (Hoober: alejar las acciones irreversibles).
  - Tocar fuera del control remoto no debe cerrar la pausa por accidente; o, si lo hace, que equivalga solo a Reanudar.
- **Unirse a LAN:** lista de salas como filas de placas de 24-28 px de alto, con "Actualizar" como ícono arriba a la derecha y "IP manual" como botón secundario abajo a la izquierda.

### Huecos
- Todo esto son inferencias de diseño. Validarlas con un prototipo en 2-3 teléfonos reales (uno chico de unos 6" y uno grande de 6,7" o más) y con al menos un jugador zurdo. Medir errores de toque y si alguien alcanza los íconos superiores sin soltar el teléfono.
