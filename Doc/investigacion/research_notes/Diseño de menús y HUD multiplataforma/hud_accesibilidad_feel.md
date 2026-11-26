# HUD, "juice" de menús y accesibilidad para un party game 2D pixel-art (PC + Android, español primero)

Notas de investigación (noviembre 2026). Fuentes primarias priorizadas: Game Accessibility Guidelines (GAG), Xbox Accessibility Guidelines (XAG, página actualizada 2026-11-13), Android Developers, wiki de Brawlhalla, Game Developer. Donde no hubo fuente fiable se indica en "Gaps".

## 1. HUD mínimo en party brawlers: qué mostrar y qué no

### Takeaway
Los brawlers locales identifican a cada jugador sobre todo por **color del personaje + marcador sobre la cabeza** (flecha, número, nombre corto), no por paneles en las esquinas. Brawlhalla, el único con documentación detallada encontrada, hace todo esto configurable (tamaño, a quién mostrar, nunca) y en móvil usa por defecto una cámara más cercana con indicadores fuera de pantalla.

### Cited Findings
- Muchos juegos multijugador locales codifican a sus personajes y equipos por color; se citan explícitamente Samurai Gunn y TowerFall — [Game Developer: color como identidad (I Push You Pull You)](https://gamedeveloper.com/design/game-design-deep-dive-color-as-identity-in-i-push-me-pull-you-i-)
- Brawlhalla: opción **Player Names** (Todos / Solo tú / Tu equipo / Nunca / Solo HUD); los nombres muestran solo las **3 primeras letras** del usuario sobre la cabeza — [Brawlhalla Wiki: Settings](https://brawlhalla.wiki.gg/wiki/Settings)
- Brawlhalla: **Team Icons** = flecha sobre la cabeza con el color del equipo; modo "Mixed" añade un **círculo** sobre el equipo 2 (redundancia de forma, no solo color); modo "Damage" tiñe el icono con el color de daño actual — [Brawlhalla Wiki](https://brawlhalla.wiki.gg/wiki/Settings)
- Brawlhalla: **Name/Icon Size** con opciones Default / Big / Big Icons / Big Names — [Brawlhalla Wiki](https://brawlhalla.wiki.gg/wiki/Settings)
- Brawlhalla: cámara **Close** es la predeterminada en **móvil y consola** y muestra **indicadores fuera de pantalla** para objetos; en PC el predeterminado es Classic (todos los jugadores a la vista) — [Brawlhalla Wiki](https://brawlhalla.wiki.gg/wiki/Settings)
- Brawlhalla: opciones de fondo "Simple Backgrounds" (desactiva efectos animados) y desenfoque Low/Med/High, añadidas "para distinguir a los jugadores del fondo"; el temporizador de Stock puede mostrarse siempre o solo en el último minuto; el anuncio de KO ("Combat Broadcast") se puede ocultar — [Brawlhalla Wiki](https://brawlhalla.wiki.gg/wiki/Settings)
- Toto Temple Deluxe (party game local): menús **diegéticos** donde los jugadores mueven a su personaje y "dashean" contra botones; en la selección de personaje cada jugador tiene **número sobre la cabeza**; el fondo se ilumina cuando un jugador está "dentro"; los colores no se pueden robar. Lección: el menú enseñó los controles, pero los jugadores no entendían que sus acciones cambiaban ajustes (bucles de entrar/salir), así que quitaron el "salir" y unieron con toggle — [Game Developer: Designing a playable UI that secretly teaches how to play](https://www.gamedeveloper.com/design/designing-a-playable-ui-that-secretly-teaches-how-to-play)
- Toto Temple: "Start" se usa para confirmar porque es el único botón que no se usa para moverse; el enfoque se recomienda más para juegos de controles complejos — [Game Developer (Toto Temple)](https://www.gamedeveloper.com/design/designing-a-playable-ui-that-secretly-teaches-how-to-play)
- Un buen HUD "debería pasar prácticamente desapercibido" y nunca estorbar; la marca de una buena filosofía es lo bien que se juega sin HUD — [Pluralsight: Designing a HUD](https://www.pluralsight.com/resources/blog/software-development/designing-a-hud-that-works-for-your-game); [Game Developer: 6 examples of UI design](https://gamedeveloper.com/audio/6-examples-of-ui-design-that-every-game-developer-should-study)
- XAG 101: el texto del HUD y los iconos sobre personajes deben llevar **contorno negro** para leerse sobre cualquier fondo (ejemplo Fenyx); XAG 102: símbolos sobre la cabeza con contorno doble negro+blanco (For Honor) siguen visibles sobre fondos claros y oscuros — [XAG 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101); [XAG 102](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102)
- GAG (intermedio, visión): "Evitar colocar información temporal esencial fuera de la línea de visión del jugador" — [GAG Intermediate](https://gameaccessibilityguidelines.com/intermediate/)
- XAG 117: el contenido que se auto-actualiza (p. ej. marcadores/rankings) debe poder pausarse u ocultarse y controlarse su frecuencia — [XAG 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)
- Android: objetivos táctiles de al menos **48×48 dp**; "más grande es mejor" — [Android Developers: Make apps more accessible](https://developer.android.com/guide/topics/ui/accessibility/apps)
- GAG básico (motor/visión): los controles interactivos y virtuales deben ser grandes y bien espaciados, sobre todo en pantallas pequeñas o táctiles — [GAG Basic](https://gameaccessibilityguidelines.com/basic/)

### Inferences
- Para Racoon Rumble: durante la ronda, HUD **pegado al personaje** (indicador de jugador P1–P4 / nombre corto de 3 letras + color + forma distinta por jugador; munición como iconos pequeños junto al personaje, solo visibles al cambiar o al quedarse sin balas). El marcador global (puntos, rondas) va **entre rondas**, no durante la acción; como mucho un temporizador discreto que se destaque solo al final.
- Diegético vs no diegético: en un party game con lobby, un lobby/selección "jugable" (como Toto Temple) es una gran oportunidad de juice y tutorial, pero debe haber siempre una vía explícita y no ambigua para confirmar/salir.
- Móvil vs monitor: en Android conviene cámara más cerrada, iconos sobre la cabeza más grandes por defecto (equivalente al "Big Icons" de Brawlhalla) e indicadores en el borde cuando un jugador sale de cuadro. Los botones táctiles ≥48 dp no deben tapar la zona donde se ven los marcadores sobre la cabeza.

### Gaps
- No encontré fuentes primarias (devlogs, GDC) que describan el HUD de **Duck Game**, **Stick Fight** o **TowerFall** (p. ej. cómo muestra TowerFall las flechas restantes). Lo que se sabe por jugarlos no está citado aquí.
- No encontré estudios sobre tamaño óptimo de HUD en teléfono vs monitor para party games específicamente; solo las cifras de texto de XAG (sección 3) y el 48 dp de Android.

## 2. Feel de menús: tiempos, feedback, sonido, screen shake

### Takeaway
No hay un estándar de la industria para la duración de transiciones de menú en juegos; las referencias disponibles (sistemas de diseño de UI) sitúan hover/pequeños cambios en ~200 ms, paneles en ~300 ms y pantallas completas en ~400–500 ms, con "volver" más rápido que "avanzar". En sonido de UI el consenso práctico es: sonidos cortos, distintos para mover/confirmar/volver/error, y nunca castigar al jugador por usar el menú.

### Cited Findings
- Escalonado de duraciones en un sistema de diseño: **200 ms** hover y toggles pequeños, **300 ms** desplegables/acordeones, **400 ms** modales y paneles grandes — [Toyota Europe DX Playbook: Animations](https://dx-playbook.toyota-europe.com/cds/foundations/animations/)
- Menús de Kendo/Telerik y Syncfusion usan **400 ms** como duración por defecto de animación — [Telerik docs](https://www.telerik.com/aspnet-core-ui/documentation/html-helpers/navigation/menu/animations); [Syncfusion](https://ej2.syncfusion.com/documentation/api/menu/menuAnimationSettings)
- Framework de juegos m2c2kit: ejemplo de transición de escena con deslizamiento de **750 ms** al avanzar y **250 ms** al volver — [m2c2kit: transitions](https://m2c2-project.github.io/m2c2kit-docs/docs/tutorials/fundamentals/multiple-scenes/transitions)
- Excalibur.js: fundidos de escena de **500 ms** en sus ejemplos — [Excalibur: transitions](https://excaliburjs.com/docs/transitions)
- "Juice it or lose it" (Martin Jonasson y Petri Purho, Nordic Game Jam 2012): toman un breakout simple y añaden capas de partículas, screen shake, sonido y animación (tweens) para mostrar cómo cambia el feel — [Game Juice resources](https://gamejuice.pages.dev/resources/juice-it-or-lose-it); [Quinnipiac course notes](https://mywebspace.quinnipiac.edu/jbwarren/archive/2018-410/class-04.html)
- Screen shake en GameMaker: implementación con temporizador, magnitud y fade; al acabar el temporizador la magnitud se desvanece a 0 y la cámara vuelve a (0,0) — [GameMaker: Coffee-break tutorial juicy screenshake (GML)](https://gamemaker.io/de/tutorials/coffee-break-tutorials-juicy-screenshake-gml)
- Audio de UI (Audiokinetic): las interfaces "tolerantes" no deben hacer sentir castigado al jugador por usar el menú, incluso cuando hay un error o acción bloqueada; probar el audio de UI para uso prolongado; reutilizar patrones sonoros consistentes ayuda a aprender la navegación — [Audiokinetic: Approaching UI Audio from a UI Design Perspective, parte 2](https://www.audiokinetic.com/en/approaching-ui-audio-ui-design-perspective-2)
- Microsoft (Windows UX): usar sonido solo cuando claramente ayuda; "en caso de duda, no uses sonido"; un sonido de error puede ser algo más fuerte que uno normal, pero no dramáticamente — [Microsoft Win32 UX guide: Sound](https://learn.microsoft.com/en-ie/Windows/Win32/uxguide/vis-sound)
- Unity: el feedback debe llegar en una fracción de segundo tras cada pulsación — [Unity blog: Video game UI/UX basics](https://unity.com/blog/video-game-ui-ux-basics)
- Material Design dedica una guía a aplicar sonido a la UI (sonidos para acciones primarias, consistencia) — [Material Design: Applying sound to UI](https://m2.material.io/design/sound/applying-sound-to-ui.html)
- Prácticas indie (fuente de menor rigor): hover corto y suave, press más definido, volver/cancelar distinto de avanzar (contorno ascendente vs descendente), error claramente distinto del confirm (no solo más bajo), colas cortas para que la UI no se sienta lenta, sonidos en la tonalidad de la música — [SFX Engine: Best practices for game UI sounds](https://sfxengine.com/blog/best-practices-for-game-ui-sounds); [Bugnet: UI sound design for indie games](https://bugnet.io/blog/ui-sound-design-for-indie-games)
- XAG 117: los fondos animados de menú que acompañan texto deben poder desactivarse (ej. HyperDot "Animate Background"); evitar camera shake/motion blur o permitir desactivarlos; Halo Infinite tiene sliders 0–100 % para screen shake, efectos a pantalla completa y speed lines — [XAG 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)
- GAG básico: "Permitir empezar a jugar sin tener que navegar varios niveles de menús" — [GAG Basic](https://gameaccessibilityguidelines.com/basic/)

### Inferences
- Valores de partida razonables para Racoon Rumble (a validar en playtest): movimiento de cursor instantáneo con micro-tween de 80–150 ms (escala 1→1.1 y vuelta, o desplazamiento de 1–2 px de arte); cambio de panel 150–250 ms; cambio de pantalla completa ≤400 ms; "volver" más rápido que "avanzar". Nunca bloquear input durante la animación (permitir saltarla con otra pulsación).
- En pixel-art, los tweens de escala deben redondear a píxeles enteros (o usar escalas enteras) para no romper la rejilla.
- Set mínimo de sonidos UI: mover (muy corto, volumen bajo, con limitación si se repite rápido), confirmar, volver, error/bloqueado, unirse jugador (distinto por slot si es posible), inicio de partida. Todos en bus SFX/UI con su propio volumen.
- Screen shake en menús: reservarlo para eventos de alto impacto (ganar ronda, podio), nunca en navegación normal, y siempre escalado por el ajuste de "intensidad de sacudida".

### Gaps
- No encontré una fuente primaria (GDC o estudio) con duraciones en ms específicas para menús de **juegos**; las cifras vienen de sistemas de diseño web/app y frameworks. No encontré un resumen fiable con datos del talk "Juice it or lose it" más allá de la lista de técnicas.
- La página de gamejuice.pages.dev sobre audio de UI estaba en "Coming Soon"; las reglas de pitch ascendente/descendente vienen de blogs de menor autoridad.

## 3. Opciones de accesibilidad más valiosas para este género

### Takeaway
Las prioridades que cubren las pautas "básicas" de GAG y las XAG para un brawler local son: texto legible y escalable, **no depender solo del color** para identificar jugadores, volúmenes separados, control de destellos/sacudidas, controles reasignables y botones táctiles grandes. Para colores de jugador, usar una paleta segura (Okabe-Ito) **más** forma/número/patrón.

### Cited Findings
**Pautas GAG nivel básico relevantes** — [GAG Basic](https://gameaccessibilityguidelines.com/basic/):
- Motor: permitir reasignar controles; controles lo más simples posible; elementos/controles virtuales grandes y bien espaciados en pantallas táctiles; toda la UI accesible con el mismo método de entrada que el juego; toggle/slider para vibración.
- Cognitivo/Visión: evitar parpadeos y patrones repetitivos; lenguaje simple; formato de texto simple; tamaño de fuente legible por defecto; alto contraste texto/fondo; **ninguna información esencial transmitida solo por color**.
- Audición: volúmenes o mute separados para efectos, voz y música; subtítulos claros; ninguna información esencial solo por sonido.
- General: **asegurar que todos los ajustes se guardan**; informar de las funciones de accesibilidad dentro del juego y en la web/tienda.

**Pautas GAG nivel intermedio relevantes** — [GAG Intermediate](https://gameaccessibilityguidelines.com/intermediate/):
- Permitir redimensionar y reorganizar interfaces (relevante para botones táctiles); evitar/dar alternativas a mantener botones pulsados (**hold vs toggle**); evitar button-mashing; elementos que requieren precisión táctil deben ser estacionarios; soportar más de un dispositivo de entrada.
- Opción de ajustar contraste; elección de color de texto; opción de ocultar el movimiento de fondo; sonidos distintos para cada evento clave; toggle estéreo/mono; subtítulos configurables y activables antes de que suene nada; indicar quién habla.
- Incluir personas con discapacidad en el playtest; modo de práctica sin fallo.

**Texto (XAG 101)** — [XAG 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101):
- Tamaño mínimo por defecto (altura de cuerpo = descendente + altura x + ascendente): **Consola 26 px @1080p / 52 px @4K; PC 18 px @1080p / 36 px @4K; Móvil 18 px @100 DPI, 36 px @200 DPI, 72 px @400 DPI** (lineal; un móvil de 5,5" a 1080p ≈ 400 DPI).
- El texto debe poder escalarse hasta **200 %** del mínimo sin perder contenido; los iconos/glifos deben escalar con el texto; se permite reducir por debajo del mínimo a elección del jugador.
- Ofrecer al menos una opción sans-serif; si se usan fuentes estilizadas, ofrecer una opción no estilizada; las fuentes deben tener juegos de caracteres completos para todos los idiomas.
- Para bloques de más de 2 líneas: ≤80 caracteres por línea, interlineado ≥1,5, espaciado entre letras ≥0,12× el tamaño; permitir texto en tipo oración en lugar de MAYÚSCULAS para frases (etiquetas de 1–2 palabras exentas).
- La lupa del sistema no es mitigación válida para texto pequeño.
- Subtítulos: XAG 3.2 recomienda un mínimo por defecto **mayor** para subtítulos porque se leen deprisa — [Xbox Accessibility Guidelines version history](https://learn.microsoft.com/ar-sa/xbox/accessibility/xag-version-history); Xbox exige tamaño mínimo y reescalado hasta 200 % para la etiqueta "Subtitle options" — [Xbox Wire: accessibility updates](https://news.xbox.com/en-us/2021/10/01/Xbox-announces-accessibility-updates)

**Contraste (XAG 102)** — [XAG 102](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102):
- Texto/elementos estándar **4,5:1**; texto grande (PC: 36 px @1080p; móvil: 144 px @400 DPI) **3:1**; texto inactivo **3:1**; modo alto contraste **7:1**. Medir contra la zona de fondo de menor contraste.
- Recursos: placa/fondo sólido u opacidad ajustable detrás del texto, contornos, elección de colores, modo alto contraste; leer el ajuste de alto contraste del sistema al primer arranque.
- Eagle Island (plataformas 2D) permite oscurecer el fondo hasta negro y "contornear personajes/plataformas" en blanco.
- No usar rojo/verde para elementos importantes; si se usa color, permitir elegirlo (Battlefield 2042: presets Deuteranopia/Tritanopia/Protanopia + personalizado con vista previa).
- No meter texto dentro de imágenes (salvo logotipos).
- Android coincide: contraste ≥4,5:1 para texto <18 sp (o negrita <14 sp), ≥3:1 para el resto — [Android Developers](https://developer.android.com/guide/topics/ui/accessibility/apps)

**Colores de jugador / daltonismo:**
- Paleta Okabe-Ito, distinguible con los tres tipos comunes de daltonismo: azul #0072B2, naranja #E69F00, amarillo #F0E442, azul cielo #56B4E9, bermellón #D55E00, púrpura rojizo #CC79A7, verde azulado #009E73 — [Abratabia: colorblind modes](https://www.abratabia.com/game-accessibility/colorblind-modes.php)
- Usar formas además de colores en marcadores de equipo (círculo/triángulo/cuadrado); los patrones alteran la percepción de luminosidad — [Abratabia](https://www.abratabia.com/game-accessibility/colorblind-modes.php); [Smashing Magazine: designing for colorblindness](https://smashingmagazine.com/2024/02/designing-for-colorblindness)
- En multijugador donde no hay tiempo de reconocer un símbolo, permitir personalizar los colores; elegir el color de equipo es lo que más piden los jugadores daltónicos — [GAG: ensure no essential information is conveyed by colour alone](https://gameaccessibilityguidelines.com/?p=91)
- Caso Among Us: identificar jugadores solo por color es problemático; propuesta de símbolo + nombre del color junto al nombre — [UX Collective: Among Us case study](https://uxdesign.cc/the-importance-of-colorblind-friendly-design-case-study-among-us-dcd042c87b9?gi=b73ded9377a8)

**Destellos y sacudida:**
- GAG: evitar >3 destellos por segundo cubriendo ≥25 % de la pantalla, secuencias de destellos >5 s, patrones en movimiento ≥25 % de pantalla; cambios bruscos de brillo y hacia/desde rojo cuentan como destellos. Si no se pueden evitar, avisar y ofrecer desactivarlos. **No llamar a nada "seguro para epilepsia"**; nombrar el ajuste por lo que controla ("destellos de pantalla", "intensidad de efectos"). **TowerFall** tiene un toggle de desencadenantes de epilepsia como ejemplo — [GAG: Avoid flickering images and repetitive patterns](https://gameaccessibilityguidelines.com/avoid-flickering-images-and-repetitive-patterns/)
- XAG 117: evitar camera shake o permitir desactivarlo; mejor como slider 0–100 % (Halo Infinite) — [XAG 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)

### Inferences
- Lista corta recomendada para Racoon Rumble (orden de prioridad): (1) volumen Maestro / Música / Efectos (+ UI si hay sitio); (2) intensidad de sacudida 0–100 %; (3) reducir destellos (toggle); (4) escala de UI/texto (p. ej. 100/125/150/200 %); (5) indicadores de jugador con forma + número además de color, y paleta de jugador basada en Okabe-Ito; (6) remapeo de controles y tamaño/opacidad/posición de botones táctiles en Android; (7) vibración on/off; (8) fondos animados on/off o fondo simplificado. Mantener-vs-alternar solo si hay acciones de mantener.
- Press Start 2P es muy estilizada y de mayúsculas; VT323 es más legible en párrafos. Según XAG, conviene usar VT323 (u otra más legible) para textos largos y reservar Press Start 2P para títulos/etiquetas cortas.
- Subtítulos: solo relevantes si hay voces/narrador con contenido; si el locutor del "show" dice cosas importantes, deben aparecer también como texto.

### Gaps
- No pude consultar reseñas de Can I Play That ni guías de AbleGamers específicas de party brawlers en esta sesión.
- No encontré documentación de un modo daltónico en Brawlhalla (la Family Gaming Database aún no lo ha evaluado).

## 4. Persistencia de ajustes y valores por defecto

### Takeaway
Guardar **todos** los ajustes es una pauta básica de GAG; XAG añade que al primer arranque hay que leer los ajustes del sistema (p. ej. alto contraste) y aplicarlos. No encontré fuentes autorizadas sobre "aplicar en vivo vs al confirmar", así que eso queda como recomendación inferida.

### Cited Findings
- GAG básico: guardar/recordar todos los ajustes; configurarlos es tedioso para jugadores con discapacidad e incómodo para todos; idealmente se configuran una sola vez — [GAG: Ensure that all settings are saved/remembered](https://gameaccessibilityguidelines.com/ensure-that-all-settings-are-savedremembered/)
- XAG 102: si el sistema tiene alto contraste activado, el juego debería arrancar con su modo de alto contraste hasta que el jugador lo cambie — [XAG 102](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102)
- XAG 101: los tamaños son mínimos **por defecto al arrancar**; considerar la distancia típica de visión (sofá vs móvil) para elegir el valor inicial — [XAG 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101)
- GAG intermedio: los subtítulos deben poder activarse **antes** de que suene cualquier audio — [GAG Intermediate](https://gameaccessibilityguidelines.com/intermediate/)
- Guía de desarrollo: centralizar los colores de la UI en variables para poder cambiar la paleta entera, y guardar la preferencia de daltonismo entre sesiones — [Abratabia](https://www.abratabia.com/game-accessibility/colorblind-modes.php)

### Inferences
- Guardar en un único archivo (p. ej. JSON/ini) con número de versión: idioma, volúmenes, escala UI, sacudida, destellos, colores/identificadores de jugador, layout táctil, remapeo, pantalla completa/ventana (PC). Al cargar, rellenar claves faltantes con valores por defecto (migración tolerante).
- Primer arranque: detectar idioma del sistema (español si el SO está en español, inglés en otro caso) y una escala de UI automática según DPI/tamaño de pantalla (más grande en Android); luego mostrar una pantalla breve de idioma + volumen + "accesibilidad" antes del primer sonido/ataque.
- Aplicar en vivo los ajustes que son baratos y visibles (volumen con sonido de prueba, escala, sacudida con vista previa); usar confirmación con cuenta atrás solo para cambios que pueden dejar la pantalla inutilizable (resolución/modo de ventana). Botón "Restaurar valores por defecto" por pestaña, con confirmación.

### Gaps
- No encontré una fuente primaria sobre "aplicar en vivo vs confirmar" ni sobre detección automática de escala de UI en juegos; lo anterior es inferencia.
- No verifiqué la API concreta de GameMaker para leer idioma/DPI/alto contraste del sistema en esta sesión.

## 5. Preparación para localización en menús

### Takeaway
Planificar un margen de expansión por cadena según su longitud: las etiquetas cortas son las que más crecen en porcentaje. Para inglés↔español, una referencia da +15–25 % de media, pero reglas generales piden reservar 30–35 % y hasta 100 % en etiquetas de 1–4 caracteres. Las fuentes deben cubrir todos los caracteres del idioma.

### Cited Findings
- Tabla por longitud (Microsoft, derivada de una guía de IBM de 1994): 1–4 caracteres +100 %; 5–10 +80 %; 11–20 +60 %; 21–30 +40 %; 31–50 +20 %; >50 +10 % — [Microsoft: Designing for Localization](https://msdn.microsoft.com/en-US/library/89y00yy1(v=vs.80).aspx); [W3C: Text size in translation](https://www.w3.org/International/articles/article-text-size/index.en)
- Español: +15 % a +25 % típico respecto al inglés según una calculadora de expansión (fuente de proveedor) — [SimpleLocalize: Text Expansion Calculator](https://simplelocalize.io/tools/text-expansion-calculator/)
- Planificar ~35 % de media (Transifex) o mínimo 30 % (Lionbridge) — [Transifex: localization-friendly UI design](https://www.transifex.com/blog/2015/localization-friendly-ui-design-part-1); [Lionbridge: best practices for software localization](https://de.slideshare.net/Lionbridge/best-practices-for-software-localization)
- XAG 101: las fuentes deben incluir juegos de caracteres completos para todos los idiomas soportados; el texto no debe ir dentro de imágenes; alineación según el idioma — [XAG 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101); [XAG 102](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102)

### Inferences
- Como el juego es español primero, la traducción típica será español→inglés, que suele **acortar** el texto; diseñar las cajas para el español y comprobar que el inglés no queda demasiado vacío. Si se añaden idiomas como alemán o portugués, aplicar la tabla por longitud.
- Usar una tabla de cadenas (clave → texto por idioma) desde el principio; nada de texto en sprites; permitir que los botones crezcan o hagan auto-reducción/salto de línea; evitar concatenar frases ("Jugador " + n + " gana") por cambios de orden entre idiomas.
- Comprobar que Press Start 2P y VT323 incluyen á é í ó ú ü ñ ¿ ¡ y que el rango de glifos cargado en GameMaker los incluye (es fácil cargar solo ASCII 32–127 y perder la ñ).

### Gaps
- No verifiqué en esta sesión la cobertura exacta de glifos de Press Start 2P y VT323 (Latin-1/Latin Extended); hay que revisarlo en Google Fonts o con un visor de fuentes.
- No encontré un dato publicado y riguroso de expansión español↔inglés específico para videojuegos.
