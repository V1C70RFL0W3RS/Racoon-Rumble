# Escalado, legibilidad y layout de menús/HUD en PC, teléfonos y tablets (2D pixel art, landscape)

Contexto aplicado: party game 2D pixel art, solo horizontal, resolución base 320x180, GUI dibujada a resolución real de pantalla, PC + Android (iOS quizá más adelante). Fecha de la investigación: noviembre 2026.

Fórmulas de conversión usadas en todo el documento (derivadas de las definiciones de cada plataforma):
- Android: `px = dp × (dpi / 160)`. 1 dp = 1/160 de pulgada, así que 48 dp ≈ 0,30 in ≈ 7,6 mm físicos.
- iOS: 1 pt ≈ 1/163 de pulgada en la referencia original (iPhone 1x). 44 pt ≈ 6,9 mm; en pantallas @3x 44 pt = 132 px.
- Milímetros a píxeles: `px = mm / 25,4 × ppi`.
- DPI de un teléfono: `ppi = sqrt(ancho² + alto²) / diagonal_pulgadas`. Ej.: 2400x1080 a 6,5" ≈ 405 ppi.

---

## 1. Tamaño mínimo de objetivos táctiles, espaciado y alcance del pulgar

### Takeaway
Usar como piso 48 dp (Android) / 44 pt (iOS), que físicamente son unos 7-9 mm, pero en un juego de acción hay que ir más grande: la precisión real del dedo va de ~7 mm en el centro de la pantalla a ~12 mm en esquinas, y la investigación muestra que los errores caen mucho recién a partir de ~10 mm. Convertir siempre de mm/dp a píxeles con el DPI real del dispositivo, no con la resolución.

### Cited Findings
- Android recomienda que cada elemento interactivo tenga un área táctil ("touch target") de al menos 48dp x 48dp, "larger is even better"; con mouse/trackpad puede ser más chica. — [Android Developers: Make apps more accessible](https://developer.android.com/guide/topics/ui/accessibility/apps#large-controls)
- Apple, en su página específica para juegos: los botones en iOS "must be at least 44x44 pt"; tabla de tamaños: iOS/iPadOS por defecto 44x44 pt, mínimo 28x28 pt; macOS 28x28 por defecto / 20x20 mínimo; tvOS 66x66 / 56x56; visionOS 60x60 / 28x28. Añade que botones muy chicos o muy juntos frustran a los jugadores y pide prestar atención especial al tamaño de controles al pasar de un contexto de puntero a uno táctil. — [Apple HIG: Designing for games](https://developer.apple.com/design/human-interface-guidelines/designing-for-games.md)
- En visionOS Apple pide que los centros de los botones estén al menos a 60 pt entre sí (única cifra explícita de separación que da la HIG de Layout). — [Apple HIG: Layout](https://developer.apple.com/design/human-interface-guidelines/layout.md)
- Steven Hoober (2017): la precisión táctil "varies from 7 mm at the center of the screen to 12 mm at the corners"; filas de lista/elementos en bordes de al menos 9-10 mm de alto; con una mano ocupada (cargando una bolsa) la precisión en esquinas empeora a más de 30 mm; recomienda diseñar objetivos ~20% más grandes que la línea base y dejar espacio entre objetivos; poner acciones irreversibles lejos de otros controles. — [UXmatters: Design for Fingers, Touch, and People, Part 3](https://www.uxmatters.com/mt/archives/2017/07/design-for-fingers-touch-and-people-part-3.php)
- Estudios citados por Hoober: Henze et al. — el error sube bruscamente por debajo de 15 mm y supera 40% con objetivos de menos de 8 mm; Schildbach y Rukzio — botones de 6,74 mm con hasta 23% de error caminando, ~10 mm mucho mejor, 20 mm resuelve casi todo; Lee y Zhai — botones de 10 mm con 98-99,4% de precisión; Park et al. — 10 mm supera a 7 mm, 4 mm rinde mal. — [UXmatters, Part 3](https://www.uxmatters.com/mt/archives/2017/07/design-for-fingers-touch-and-people-part-3.php)
- Hoober (2013): los bordes son difíciles de tocar; los bordes superior e inferior son mucho peores que los laterales; el centro es lo más preciso y rápido (estudio de 1.333 personas en un teléfono de 5,1"). — [UXmatters 2013: Design for fingers and thumbs instead of touch](https://uxmatters.com/mt/archives/2013/11/design-for-fingers-and-thumbs-instead-of-touch.php)
- La idea de una "thumb zone" fija es discutida: Addy Osmani (2020) recomienda no depender de una zona de pulgar única porque el agarre varía demasiado. — [Addy Osmani: Modern Touch-Friendly Design](https://addyosmani.com/blog/touch-friendly-design/)
- Ejemplo de error de port: un objeto de 40x40 px mide ~0,5" en un monitor de 96 PPI pero ~0,12" (≈3 mm) en un iPod Touch 4 de 326 PPI. — [Game Developer: Porting an adventure game to mobile, part 3](https://gamedeveloper.com/design/porting-an-adventure-game-to-mobile-tips-and-pitfalls-part-3)

### Inferences
- Tabla práctica para el juego (base 320x180, escala entera ×6 en un teléfono 2400x1080 de 6,5" ≈ 405 ppi; 1 píxel de juego ≈ 6 px físicos ≈ 0,38 mm):
  - 48 dp ≈ 7,6 mm ≈ 121 px físicos ≈ 20 píxeles de juego.
  - 10 mm (objetivo cómodo según estudios) ≈ 160 px ≈ 27 píxeles de juego.
  - 12 mm (esquinas, según Hoober) ≈ 191 px ≈ 32 píxeles de juego.
  - Conclusión: un botón táctil de acción en las esquinas inferiores debería tener un área de toque de ~10-12 mm (~1/6 de la altura de 180 px por botón). El sprite visible puede ser más chico si el área de toque (hitbox) se extiende alrededor.
- Regla aplicable: calcular el área táctil en milímetros con el DPI real (`display_get_dpi_x()` en GameMaker o el equivalente) y no en píxeles de juego, porque el mismo número de píxeles de juego mide distinto en un teléfono de 6" y en una tablet de 11".
- Separación: no hay cifra oficial móvil para espaciado; como regla conservadora, dejar al menos ~2 mm (≈ 8 dp, ver Gaps) libres entre áreas táctiles vecinas y separar acciones destructivas (salir, volver al menú) de los botones de juego.
- En landscape con dos pulgares, la zona más cómoda son los tercios inferiores izquierdo y derecho; los botones de juego deben ir ahí, y los botones raros (pausa) arriba, chicos pero con área táctil completa de 48 dp.

### Gaps
- No pude verificar en una fuente primaria actual la cifra de Material Design de "8 dp de separación entre objetivos" ni la equivalencia "48 dp ≈ 9 mm" (la página de Material 2 no se pudo leer). La conversión 48 dp ≈ 7,6 mm sale de la definición de dp (1/160 in).
- No encontré datos cuantitativos de Hoober específicos para juegos en landscape con dos pulgares; sus datos combinan teléfonos y tablets en usos generales.
- La HIG de Buttons no se pudo leer completa; las cifras de Apple vienen de la página "Designing for games".

---

## 2. Áreas seguras: notch, punch-hole, esquinas redondeadas y barra de gestos (Android e iOS, landscape)

### Takeaway
Dibujar el fondo/mundo hasta los bordes, pero mantener todo texto y control interactivo dentro del área segura leída en tiempo de ejecución. En Android 15+ (targetSdk 35) la app se dibuja edge-to-edge obligatoriamente y el recorte (cutout) siempre puede invadir el contenido, así que el juego tiene que leer los insets; en iPhone en landscape el inset lateral es de ~44-62 pt por lado (simétrico) más 21 pt abajo por el indicador de inicio.

### Cited Findings
- Android: si la app tiene targetSdk 35 y corre en Android 15, `LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS` es el comportamiento por defecto y es el único modo permitido para ventanas no flotantes; DEFAULT, SHORT_EDGES y NEVER se interpretan como ALWAYS. — [Android Developers: Display cutouts](https://developer.android.com/develop/ui/views/layout/display-cutout)
- Android: con SHORT_EDGES el contenido se extiende bajo el recorte del borde corto en portrait y landscape; un recorte en esquina cuenta como borde corto; la ventana nunca se extiende bajo un recorte en los bordes largos. — [Android Developers: Display cutouts](https://developer.android.com/develop/ui/views/layout/display-cutout)
- Buenas prácticas Android: no dejar que el recorte tape texto, controles u otra información importante; no poner elementos interactivos que requieran toque fino en el área del recorte porque "touch sensitivity might be lower" ahí; usar `WindowInsetsCompat.getDisplayCutout()` para obtener los safe insets; no hardcodear la altura de la barra de estado; evitar el modo DEFAULT si la app entra y sale de modo inmersivo porque el contenido "salta". Para probar: Opciones de desarrollador > "Simulate a display with a cutout". — [Android Developers: Display cutouts](https://developer.android.com/develop/ui/views/layout/display-cutout)
- Android gestos: el gesto "atrás" es un deslizamiento hacia adentro desde el borde izquierdo o derecho; se puede excluir por zonas con `setSystemGestureExclusionRects()`; los gestos de inicio y cambio rápido (borde inferior) no se pueden excluir, y `getMandatorySystemGestureInsets()` informa sus umbrales. Los juegos sin jerarquía de vistas pueden usar `Window.setSystemGestureExclusionRects()` solo cuando sea necesario (durante el gameplay) o pedir modo inmersivo. — [Android Developers: Gesture navigation](https://developer.android.com/develop/ui/views/touch-and-input/gestures/gesturenav)
- Modo inmersivo: recomendado para juegos para evitar salidas accidentales; usar `WindowInsetsControllerCompat.hide(systemBars())` con `BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE` (las barras reaparecen temporalmente al deslizar desde el borde, superpuestas y con timeout). En modo ventana de escritorio de Android la barra de título del sistema siempre está visible incluso en juegos inmersivos; hay que respetar `systemBars()` o `captionBar()`. — [Android Developers: Immersive mode](https://developer.android.com/develop/ui/views/layout/immersive)
- Apple: respetar el área segura es esencial para que la Dynamic Island y la UI del sistema no tapen contenido y controles; para juegos, acomodar esquinas redondeadas y la carcasa de la cámara usando las áreas seguras de la plataforma. — [Apple HIG: Layout](https://developer.apple.com/design/human-interface-guidelines/layout.md); [Apple HIG: Designing for games](https://developer.apple.com/design/human-interface-guidelines/designing-for-games.md)
- Apple (resumen de búsqueda de Layout/Game controls): si un juego pone controles abajo, dejar espacio alrededor del indicador de inicio para que no se toque por accidente; los controles táctiles deben evitar las áreas no seguras y la zona de juego donde ocurre el movimiento/cámara (sesión WWDC26). — [Apple HIG: Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls.md); [WWDC26 sesión 358](https://developer.apple.com/videos/play/wwdc2026/358/) (cifras no verificadas en el texto completo)
- Insets de iPhone en landscape (fuente secundaria): iPhone 16 / 16 Plus: izquierda 59, derecha 59, abajo 21, arriba 0 pt; iPhone 16 Pro / Pro Max: 62 / 62 / 21 / 0. iPhone X reportado con 44 por lado. iOS aplica el mismo inset en ambos lados aunque la cámara esté en uno solo (simetría). — [Use Your Loaf: iPhone 16 Screen Sizes](https://useyourloaf.com/blog/iphone-16-screen-sizes/); [Apple Developer Forums](https://developer.apple.com/forums/thread/727115)
- tvOS (referencia para modo TV/10-foot): insetar el contenido principal 60 pt arriba/abajo y 80 pt a los lados por overscan. — [Apple HIG: Layout](https://developer.apple.com/design/human-interface-guidelines/layout.md)

### Inferences
- En un iPhone 16 (852x393 pt en landscape), 59 pt por lado son ~14% del ancho total; en un juego de 320x180 escalado a la altura, eso equivale a ~22 píxeles de juego por lado que no deben tener HUD ni botones. Por eso conviene que el mundo "se extienda" (no letterbox) y que el HUD se ancle al rectángulo seguro.
- Regla aplicable: `rect_seguro = pantalla - max(insets_cutout, insets_barras, insets_gestos_obligatorios) + margen estético (≈ 8-16 dp)`. Anclar HUD y botones táctiles a las esquinas de ese rectángulo, no a las de la pantalla.
- Como iOS usa insets simétricos, en Android conviene hacer lo mismo (tomar el máximo de izquierda/derecha para ambos lados) para que el layout no cambie al girar el teléfono 180°.
- Dejar ~1 área táctil de distancia al borde inferior por la barra/indicador de gestos y no poner botones de "deslizar" en los bordes laterales (gesto atrás) sin pedir exclusión.

### Gaps
- No encontré documentación oficial de GameMaker sobre una función nativa para leer los safe insets / display cutout en Android o iOS; el script comunitario `gms2_safezone` solo maneja relación de aspecto, no notch. Probablemente se necesite una extensión Java/Kotlin propia que llame a `getDisplayCutout()` / `getInsets()` y lo pase a GML. Verificar en el manual de GameMaker (opciones de exportación Android) antes de implementar.
- No hay cifras fijas en dp para la zona de gestos de Android; dependen del dispositivo y deben leerse en tiempo de ejecución.

---

## 3. Relaciones de aspecto: qué soportar, anclajes, letterbox vs extender el mundo

### Takeaway
Hay que soportar desde ~4:3 (tablets) hasta ~21:9 (teléfonos alargados). La recomendación dominante es "expand": mantener la escala y mostrar más mundo en el eje sobrante (en vez de deformar o poner barras), con la UI anclada a esquinas/bordes del área segura y los menús centrados con layouts relativos.

### Cited Findings
- Apple, para juegos: los menús in-game deben verse y funcionar bien en relaciones como 16:10, 19.5:9 y 4:3, seguir legibles y usables sin tapar otro contenido; usar layouts dinámicos con restricciones relativas, evitar layouts fijos y hacer layouts específicos por dispositivo solo si hace falta. — [Apple HIG: Designing for games](https://developer.apple.com/design/human-interface-guidelines/designing-for-games.md)
- Apple: aunque la app esté bloqueada en una orientación (p. ej. un juego solo landscape) igual debe redimensionarse bien entre dispositivos y tamaños de ventana; decidir el layout por "size classes" (espacio disponible) y no por tipo de dispositivo u orientación; el arte de fondo no se deforma, se escala para llenar la pantalla y puede necesitar extenderse más allá de lo visible en un aspecto estándar. — [Apple HIG: Layout](https://developer.apple.com/design/human-interface-guidelines/layout.md)
- Godot (documentación oficial de resoluciones múltiples, útil como referencia neutral): el aspecto "Expand" se recomienda para la mayoría de juegos de escritorio y móviles porque maneja teléfonos altos (18:9, 19:9) y múltiples relaciones; "Keep" agrega letterbox/pillarbox y sirve si se conoce la relación objetivo; "Keep Height" es bueno para plataformas/scrollers horizontales (crece en horizontal en pantallas anchas). La UI debe usar anclas a esquinas o contenedores. — [Godot Docs: Multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html)
- Godot recomienda una base de 1280x960 para tablets/foldables cercanos a 4:3 en landscape, y 1280x720 para móvil landscape. — [Godot Docs: Multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html)
- Error de port documentado: un juego 4:3 llevado a teléfonos ~16:9: estirar deforma el arte y el letterbox deja barras negras; el menú principal quedó desbalanceado y se rehízo con botones simples ubicados en líneas de tercios. — [Game Developer: Porting an adventure game to mobile, part 3](https://gamedeveloper.com/design/porting-an-adventure-game-to-mobile-tips-and-pitfalls-part-3)
- GameMaker: la capa GUI por defecto toma el tamaño del room/viewport; con corrección de aspecto activa, lo dibujado fuera del área GUI puede verse sobre las barras del letterbox. — [GameMaker blog: The basics of scaling the GUI layer](https://gamemaker.io/es/blog/the-basics-of-scaling-the-gui-layer)
- PictureFrame (JujuAdams, GameMaker) es una calculadora de pipeline de render pensada para pixel art y el rango amplio de relaciones de aspecto móviles: escalado entero, cámara "safe area" objetivo, overscan y escalado de GUI. — [Codeberg: JujuAdams/PictureFrame](https://codeberg.org/JujuAdams/PictureFrame)

### Inferences
- Rango de relaciones para el proyecto (cálculos propios): 4:3 = 1,33 (iPad clásico), 1,44 (iPad Air 2360x1640), 16:10 = 1,6 (tablets Android y muchos portátiles), 16:9 = 1,78 (PC), 19,5:9 = 2,17 (iPhone), 20:9 = 2,22 (la mayoría de Android), 21:9 = 2,33.
- Con base 320x180 (16:9) y aspecto "expand": en 20:9 la vista lógica pasaría a ~400x180 (más mundo a los lados); en 4:3 pasaría a 320x240 (más mundo arriba/abajo). Para un party game con arena fija, la alternativa es mantener 320x180 de arena jugable y rellenar lo sobrante con decorado extendido (no barras negras) - el jugador no gana ventaja porque la arena no cambia.
- Regla de anclaje: marcadores de jugador/puntaje -> esquinas del rect seguro; temporizador/anuncios de ronda -> centro arriba; botones táctiles -> esquinas inferiores; menús y diálogos -> centrados con ancho máximo (para que en 21:9 no se estiren de lado a lado).
- Diseñar y probar los dos extremos (4:3 y 21:9) primero, como sugiere Apple ("testing the largest and smallest layouts").

### Gaps
- No revisé Game UI Database ni charlas GDC específicas sobre aspect ratio móvil por límite de tiempo; no tengo cifras de cuota de mercado de relaciones de aspecto 2025-2026.

---

## 4. Escalado de UI en pixel art: escalado entero, fuentes pixel, tamaño mínimo de texto y escala elegible por el usuario

### Takeaway
La cifra más concreta y citable es la de Xbox (XAG 101): altura de cuerpo de texto (ascendente a descendente) mínima de 18 px a 1080p en PC, 26 px a 1080p en consola/TV, y en móvil 18 px a 100 DPI escalando linealmente con el DPI (72 px a 400 DPI ≈ 4,6 mm), con escala configurable hasta 200%. En el teléfono es donde la restricción manda: una fuente pixel de 8 px de juego a ×6 queda en ~3 mm, demasiado chica.

### Cited Findings
- XAG 101 (Xbox Accessibility Guidelines, actualizada nov. 2026): tamaño medido como "body height" (descendente + altura x + ascendente). Mínimos por defecto al iniciar: Consola 26 px a 1080p / 52 px a 4K; PC/VR 18 px a 1080p / 36 px a 4K; Mobile/Game Streaming 18 px a 100 DPI, 36 px a 200 DPI, 72 px a 400 DPI, escalando linealmente con el DPI. Nota: una pantalla de 5,5" a 1080p ronda los 400 DPI. — [Microsoft Learn: XAG 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101)
- XAG 101: los jugadores deben poder escalar el texto hasta 200% del mínimo sin perder contenido ni función; se acepta permitir bajar del mínimo a elección del usuario; los íconos/glifos (p. ej. el botón dentro de "Pulsa X") también deben cumplir el mínimo y escalar hasta 200%; las lupas del sistema no son una mitigación válida; ofrecer al menos una fuente sans serif y una alternativa no estilizada si se usa una fuente decorativa; bloques de texto: máx. 80 caracteres por línea, interlineado 1,5, espacio entre letras ≥0,12× y entre palabras ≥0,16× el tamaño. Al medir con contorno, incluir píxeles con contraste >2:1 respecto al fondo. — [Microsoft Learn: XAG 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101)
- Apple, para juegos: tamaño de texto por defecto/mínimo: iOS/iPadOS 17 pt / 11 pt; macOS 13 / 10 pt; tvOS 29 / 23 pt; visionOS 17 / 12 pt. Recomienda permitir personalizar el tamaño de tipo. Para arte no independiente de resolución, "match the resolution of your game to the resolution of the device". — [Apple HIG: Designing for games](https://developer.apple.com/design/human-interface-guidelines/designing-for-games.md)
- Android: contraste mínimo 4,5:1 para texto menor de 18 sp (o negrita menor de 14 sp), 3:1 para el resto. — [Android Developers: Make apps more accessible](https://developer.android.com/guide/topics/ui/accessibility/apps)
- Referencia TV: Amazon da 28 px mínimo en pantalla 1080p (citado por Game Accessibility Guidelines). — [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/?p=3285) (cifra vista en el resumen de búsqueda, no en la página completa)
- Escalado entero: en Godot, "Stretch Scale Mode = integer" redondea la escala hacia abajo a un entero para evitar píxeles desiguales; el espacio sobrante queda como barras; 640x360 escala limpio a 720p, 1080p, 1440p y 4K; se recomienda exponer la escala en opciones para accesibilidad. — [Godot Docs: Multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html)
- GameMaker: con `display_set_gui_size` la GUI mantiene su tamaño al cambiar la ventana; existe un modo "nativo" donde un píxel de GUI = un píxel de monitor. — [YoYo Games: GUI Layer Secrets](https://www.yoyogames.com/en/blog/gui-layer-secrets)
- Técnica comunitaria para GUI pixel-perfect en GameMaker: dibujar la GUI en una surface del tamaño objetivo y luego escalarla sobre la capa GUI. — [itch.io post](https://itch.io/post/774515)
- No hornear texto en imágenes: se vuelve ilegible en teléfono e impide traducir. — [Game Developer: Porting an adventure game to mobile, part 3](https://gamedeveloper.com/design/porting-an-adventure-game-to-mobile-tips-and-pitfalls-part-3)

### Inferences
- Cálculos para el proyecto (base 320x180, escala entera según la altura):
  - PC 1920x1080 (~92 ppi en 24"): escala ×6. XAG pide 18 px de cuerpo -> 3 píxeles de juego. Cualquier fuente pixel razonable cumple.
  - TV 1080p a distancia de sofá: XAG pide 26 px -> ~4,3 píxeles de juego; una fuente pixel con cuerpo de 8 px de juego (48 px) cumple con margen.
  - Teléfono 2400x1080 a 6,5" (~405 ppi): escala ×6. XAG pide ~73 px de cuerpo (≈4,6 mm) -> ~12 píxeles de juego. Una fuente pixel de 8 px de alto total queda en 48 px ≈ 3 mm: incumple. Con Apple 11 pt mínimo (~1,7 mm de cuerpo de fuente, medido distinto) quedaría "legal" pero lejos del cómodo 17 pt.
  - Tablet iPad Air 11" (2360x1640, 264 ppi): escala entera limitada por el ancho, ×7 (2240 px); XAG a 264 DPI ≈ 48 px -> ~7 píxeles de juego: una fuente de 8 px de juego cumple.
- Por lo tanto, con GUI dibujada a resolución real, conviene que la escala de la UI se calcule por DPI (mm físicos), no por resolución: `escala_ui = max(1, floor(altura_objetivo_mm / 25,4 × dpi / altura_fuente_px))`, usando múltiplos enteros de la fuente pixel para que no haya píxeles desiguales.
- Regla práctica: tener la fuente pixel en tamaños de cuerpo 8 y 12-16 px (o la misma escalada ×1/×2) y elegir por dispositivo; en teléfono, el HUD y los menús usan el nivel grande. Ofrecer "Tamaño de UI" en opciones (p. ej. 75% / 100% / 150% / 200%, en pasos enteros de la fuente) cumpliendo el 200% de XAG.
- Escalado entero del mundo + UI en resolución real: el mundo 320x180 puede escalarse entero con barras rellenadas de decorado, mientras la GUI usa su propia escala entera independiente (por DPI). Así el texto no queda atado al tamaño de los píxeles del mundo.

### Gaps
- No encontré un estudio revisado por pares que fije un tamaño mínimo de texto específico para juegos móviles en mm o minutos de arco; la referencia más concreta es XAG 101.
- No verifiqué la guía de Game Accessibility Guidelines completa ni charlas GDC sobre fuentes pixel en móvil.

---

## 5. Consideraciones específicas de tablets (postura, alcance, multitarea)

### Takeaway
Las tablets no tienen un agarre predecible: se apoyan mucho (mesa, regazo, soporte) y, cuando se sostienen con dos manos por los costados, los pulgares caen en el tercio medio/superior de los laterales, lejos del centro. Además las ventanas pueden redimensionarse (Split View, Stage Manager, ventanas de escritorio en Android), así que el layout debe depender del espacio disponible.

### Cited Findings
- Hoober: con tablets no hay agarres consistentes como con teléfonos; más pantalla implica más formas de sostenerla. Hoober y Shank: 88% del uso de tablets ocurre sentado (vs. 19% en teléfonos); en casi 2 de cada 3 sesiones la tablet se apoya (plana en mesa/regazo 40%, en soporte 22%); la gente toma la tablet por los costados y los pulgares quedan en el tercio medio a superior de la pantalla; división 60-40 a favor de portrait. — resumen de búsqueda de [A List Apart: tablet zones](https://alistapart.com/1-9-tablet-zones-jpg/) y [UXmatters 2013](https://uxmatters.com/mt/archives/2013/11/design-for-fingers-and-thumbs-instead-of-touch.php) (datos de 2013-2014)
- Estudios de laboratorio: tablets más chicas/medianas y orientación portrait mostraron mejor usabilidad y menos incomodidad que landscape en tareas de escritura con dos manos (Trudeau et al. 2013). — [PLOS ONE (doi 10.1371/journal.pone.0067525)](https://dx.doi.org/10.1371%2Fjournal.pone.0067525)
- Apple: las apps en iPad pueden aparecer en cualquier combinación de size classes (ventanas redimensionadas, multitarea, iPhone Mirroring en Mac); decidir el layout por espacio disponible, no por tipo de dispositivo; probar con los layouts más grande y más chico. — [Apple HIG: Layout](https://developer.apple.com/design/human-interface-guidelines/layout.md)
- Android: en modo de ventanas de escritorio la barra de título del sistema siempre se ve, incluso en juegos inmersivos. — [Android Developers: Immersive mode](https://developer.android.com/develop/ui/views/layout/immersive)

### Inferences
- En una tablet de 11" en landscape (~24 cm de ancho), los botones táctiles anclados a las esquinas inferiores pueden quedar fuera del alcance natural si la tablet se sostiene por el centro de los costados; conviene que los botones táctiles queden a media altura de los laterales en tablets o que la posición sea configurable (p. ej. "posición de controles: abajo / medio").
- Como la tablet se apoya mucho, en un party game es probable que se use como "pantalla compartida" sobre una mesa: el texto debe leerse a más distancia (más cerca del criterio TV que del teléfono) y no conviene asumir que el jugador está a 30 cm.
- El tamaño físico del área táctil (mm) se mantiene; en tablet eso significa menos píxeles de juego por botón, así que los botones pueden verse proporcionalmente más chicos y dejar más pantalla al juego.
- Para Split View / ventanas: tratar cualquier tamaño de ventana como un caso más del sistema de aspecto "expand" y recalcular la escala de UI al cambiar el tamaño.

### Gaps
- Los datos de agarre de tablets son de 2013-2014 y observacionales; no encontré estudios recientes sobre cómo se sostienen tablets para juegos de acción en landscape.
- No encontré cifras de alcance máximo del pulgar en tablet en mm.

---

## 6. Errores comunes en ports de PC a móvil

### Takeaway
Los errores repetidos son: texto y objetivos dimensionados en píxeles de PC (quedan a ~1/3 de tamaño físico), texto horneado en imágenes, layouts fijos pensados para un solo aspecto (estirados o con barras), dedo que tapa lo que se arrastra, HUD demasiado grande o recargado, y "arreglar" agrandando todo, lo que rompe la versión de PC.

### Cited Findings
- Objetos dimensionados para monitor (40 px ≈ 0,5" a 96 PPI) quedan en ~0,12" en un móvil de 326 PPI; botones "un poco chicos"; texto horneado ilegible e intraducible; estirar 4:3 a 16:9 deforma; valores y offsets hardcodeados dificultan adaptar minijuegos; el dedo tapa el objeto arrastrado (solución: dibujarlo desplazado sobre el dedo); conviene achicar HUD y menús para dejar espacio al juego. — [Game Developer: Porting an adventure game to mobile, part 3](https://gamedeveloper.com/design/porting-an-adventure-game-to-mobile-tips-and-pitfalls-part-3)
- Un desarrollador indie reporta que diseñar la UI pensando en PC fue un error para un juego multiplataforma: agrandar el texto como parche hizo que la versión PC se viera demasiado grande. — [itch.io devlog: Industrial Evolution - UI Nightmare](https://ministumpy.itch.io/indevo/devlog/1104065/industrial-evolution-ui-nightmare)
- Apple: escalar sin más deja elementos demasiado chicos, demasiado grandes o mal ubicados; el táctil necesita objetivos más grandes (material de Apple sobre juegos portátiles). — [Meet with Apple: handheld games](https://developer-mdn.apple.com/videos/play/meet-with-apple/243) (resumen de búsqueda)
- Apple: al llevar un juego de un contexto de puntero a uno táctil, prestar especial atención al tamaño de controles y al comportamiento de los menús. — [Apple HIG: Designing for games](https://developer.apple.com/design/human-interface-guidelines/designing-for-games.md)
- Reseña de Apex Legends Mobile: texto en pantalla diminuto y controles táctiles recargados, se siente como un juego de PC metido en una pantalla chica. — [Digital Trends](https://www.digitaltrends.com/?p=3082854) (resumen de búsqueda)
- Android: no usar coordenadas de pantalla crudas (`getRawX/Y`) cuando hay letterbox; las coordenadas de ventana y de pantalla difieren. — [Android Developers: Display cutouts](https://developer.android.com/develop/ui/views/layout/display-cutout)

### Inferences
- Antídoto general para este proyecto: un solo sistema de layout con (a) rect seguro leído en tiempo de ejecución, (b) escala de UI calculada por DPI con piso en mm y escala entera, (c) perfil por tipo de entrada (mouse/mando: objetivos más chicos permitidos; táctil: ≥ 48 dp, idealmente 10-12 mm) y (d) opción de "Tamaño de UI" del usuario. Así PC no se ve inflado y el teléfono no queda diminuto.
- Probar en: un teléfono 20:9 con punch-hole, un iPhone/teléfono con notch grande (si llega iOS), una tablet 4:3/16:10 y un monitor 1080p; y activar "Simulate a display with a cutout" en Android.
- Verificar que los toques se conviertan correctamente a coordenadas GUI cuando hay escalado y barras (error típico: el toque queda desplazado respecto del botón dibujado).

### Gaps
- No revisé Game UI Database ni charlas GDC de UI móvil (p. ej. post-mortems de ports de Dead Cells, Stardew Valley o Hades); serían buenas fuentes para casos concretos de pixel art.
- Varias citas de esta sección vienen de resúmenes de búsqueda y no de la lectura completa de la página (Apple Meet with Apple, Digital Trends).
