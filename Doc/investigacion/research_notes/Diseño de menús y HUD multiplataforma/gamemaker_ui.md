# GameMaker para menús y HUD (PC + Android): funciones, versiones y patrones de la comunidad

> Notas de investigación (nov. 2026). Hay dos tipos de afirmación. Las que llevan [Fuente] se comprobaron en esta sesión. Las marcadas **(conocimiento previo, sin verificar)** vienen de lo que ya sabía y hay que confirmarlas en el manual antes de usarlas. Varias páginas del manual y de gamedev.net respondieron 403, así que algunas firmas quedaron sin verificar.

## 1. UI Layers y Flex Panels (flexpanel_*): qué son, qué tan maduros, y comparación con dibujar en Draw GUI

### Takeaway
Flex Panels es un motor de *layout* tipo CSS-flexbox basado en Yoga. Solo calcula rectángulos y no dibuja nada. Llegó como beta en la 2024.800. Las UI Layers son su editor visual dentro del Room Editor. Sirven para colocar elementos de forma "responsive", pero la comunidad las encuentra rígidas para UI muy interactiva o dinámica en runtime. El patrón más recomendado es híbrido: usar el layout (flex o propio) para calcular posiciones y dibujar o manejar la interacción con código propio en Draw GUI.

### Cited Findings
- Flex Panels: "Each node is a rectangular area and may contain other nodes". El sistema usa la librería Yoga para calcular posición y tamaño, pero **no dibuja**: tú lees la posición calculada y dibujas. Las funciones principales son `flexpanel_create_node` (acepta struct o JSON), `flexpanel_calculate_layout` (para un tamaño de lienzo), `flexpanel_node_layout_get_position` (devuelve un struct con posición y tamaño) y `flexpanel_node_insert_child`, más funciones de estilo get/set — [Manual: Flex Panels](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Flex_Panels/Flex_Panels.htm)
- Llegaron en la 2024.800 Beta 1 como "Flex Panels Support In-Game", con docenas de `flexpanel_*` y enums (`flexpanel_unit`, `flexpanel_direction`, `flexpanel_align`). En Beta 4 y Beta 7 cambió el orden de parámetros de `flexpanel_node_style_set_…_width/height`, con aviso de que el código de betas anteriores había que revisarlo. Es una señal de API que todavía se movía en 2024 — [Release notes 2024.800](https://releases.gamemaker.io/release-notes/2024/800)
- UI Layers: se crean en el Room Editor dentro de una "UI Folder" que solo existe en el editor y es **compartida por todas las rooms**. Cada UI layer es en sí un Flex Panel. Pueden contener Objects, Sprites, Sequences, Fonts/texto y otros panels. Se elige si se muestran en el display principal o dentro de viewports. El orden en la Element List define el orden de dibujo. En runtime solo se documentan `layer_get_flexpanel_node` (devuelve el nodo raíz, sobre el que se usan las funciones flexpanel) y `layer_set_visible`. Ocultar la capa o desactivar la instancia detiene sus eventos. La UI Folder no se puede manipular en runtime. La vista previa de tamaño del canvas "no afecta el display en juego". La página no explica cómo escalan las UI layers con el tamaño de GUI — [Manual: UI Layers](https://manual.gamemaker.io/monthly/en/The_Asset_Editors/Room_Properties/UI_Layers.htm)
- Opinión de la comunidad (r/gamemaker, 2025). Mover elementos de UI Layers en runtime, por ejemplo con drag and drop, exige "a LOT of fannegling using flexpanel functions and data structs". Otro usuario las defiende como "a great step in the right direction" y propone combinar layouts de UI Layers con elementos de UI programados a mano — [r/gamemaker: mover objetos en UI layer](https://libreddit.winscloud.net/r/gamemaker/comments/1ojfkc9/how_can_i_move_objects_in_the_ui_layer_from)
- Otro usuario pregunta si el nuevo sistema "solo agrega capas para flex panels" y quiere controlar el orden de dibujo frente a Draw GUI — [r/gamemaker: GUI drawing order (jun 2025)](https://redlib.hackliberty.org/r/gamemaker/comments/1l0qlkp/gui_drawing_order)
- Un dev en itch.io terminó escribiendo su propia UI. Probó YUI ("too heavy") y dice que las UI layers son "just too hard to work with" — [itch.io post](https://itch.io/post/13228393)
- Ya hay librerías construidas sobre flex. Lime.UI migró a flex en feb. 2025 y tuvo que quitar `setHalign`/`setValign`. FFlex es un wrapper para manejar layouts con el sistema flex — [Lime.UI devlog 2025.02.07](https://limekys.itch.io/limeui/devlog/882927/update-20250207-flex-update); [GM-FFlex](https://ironlizardgames.itch.io/gm-fflex)
- Hay un tutorial oficial del blog de GameMaker sobre crear UIs con las funciones de Flex Panel ("calculate layouts that you can use anywhere") — [resultado de búsqueda, blog GameMaker](https://gamemaker.io/ru/blog/author/gurpreet-matharoo?page=3) (no se abrió el artículo completo)
- Draw GUI: el orden es Draw GUI Begin (todas las instancias), luego Draw GUI y luego Draw GUI End. Todo se dibuja después de los Draw normales — [Blog: Discovering The Draw Events](https://gamemaker.io/de/blog/discovering-the-draw-events)

### Inferences
- Para un menú *data-driven* y reutilizable en un proyecto de aprendizaje, `flexpanel_*` puede servir **solo como calculadora de layout** desde código: crear el árbol desde un struct o JSON, llamar a `flexpanel_calculate_layout` con el ancho y alto del GUI y leer los rectángulos. El dibujo, el foco, la navegación con mando o teclado y el touch quedan en código propio en Draw GUI. Así se aprovecha el layout responsive sin depender de las UI Layers del editor.
- Las UI Layers del editor encajan mejor con HUD estático (vida, puntaje) que con menús con navegación por foco, rebinding o listas dinámicas.
- Un sistema propio por código (anclas más márgenes relativos al GUI) sigue siendo totalmente válido y es lo más común en tutoriales y juegos publicados.

### Gaps
- No encontré una nota oficial que diga si las UI Layers salieron de beta o en qué versión exacta se introdujeron (probablemente 2024.11–2024.13, sin verificar). La página de LTS 2026.0 en gamedev.net devolvió 403.
- No encontré documentación clara de cómo escalan las UI Layers con `display_set_gui_size` / `display_set_gui_maximize`.

## 2. Información de pantalla: GUI, DPI, application_surface, safe area de Android y ventanas

### Takeaway
GameMaker trae funciones nativas de GUI y display. **No encontré ninguna función nativa de safe area o recorte de pantalla (notch) para Android.** La comunidad depende de extensiones del Marketplace o de márgenes conservadores definidos a mano.

### Cited Findings
- `display_get_gui_width()` devuelve el ancho del GUI en píxeles (el espacio de Draw GUI). Si `application_surface` es más grande que el display y se llama antes de que termine de inicializarse la room (script global, Creation Code o Create), el valor puede ser incorrecto. En ese caso el manual recomienda leerlo en un evento Draw — [Manual: display_get_gui_width](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Cameras_And_Display/display_get_gui_width.htm)
- `virtual_key_add` usa coordenadas **del GUI layer**, no de la room. Confirma que todo el input táctil de UI conviene pensarlo en espacio GUI — [Manual: virtual_key_add](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Game_Input/Virtual_Keys_And_Keyboards/virtual_key_add.htm)
- Safe area: una búsqueda específica no encontró ninguna función nativa ni hilo del foro de GameMaker. Existe la extensión de Marketplace "Notch Mobile", que según su descripción detecta el notch, devuelve el área segura de dibujo y puede forzar pantalla completa en Android incluyendo el notch. No encontré reseñas que confirmen su estado actual — [Marketplace: Notch Mobile](https://marketplace.yoyogames.com/assets/9034/notch-mobile)
- XGASOFT "Xtend" es una extensión para Windows y Android que apareció en la misma búsqueda. No se verificó si cubre el safe area — [Xtend](https://xgasoft.itch.io/xtend)
- Contexto de Android: los recortes existen desde Android 9 (API 28). Los modos son default, shortEdges y never. Con targetSdk 35 (Android 15), `SHORT_EDGES` se interpreta como `ALWAYS` en ventanas no flotantes, así que el juego puede dibujarse bajo el notch. La sensibilidad táctil puede ser menor en la zona del recorte — [Android Developers: Support display cutouts](https://developer.android.com/guide/topics/display-cutout)

### Inferences
- **(conocimiento previo, sin verificar)** Funciones relevantes que existen en GML: `display_set_gui_size(w,h)` fija una resolución lógica del GUI y la escala al tamaño de ventana. `display_set_gui_maximize(xscale,yscale,xoff,yoff)` alinea el GUI con la `application_surface` escalada, incluido el letterbox. `display_get_dpi_x/y()` da el DPI físico, útil para tamaños mínimos de botón táctil en mm. `display_get_width/height()` da el tamaño del monitor o pantalla. `window_get_width/height()`, `window_set_size` y `window_set_fullscreen` cubren el modo ventana en PC. `surface_resize(application_surface, w, h)` y `application_surface_draw_enable` permiten controlar el escalado del juego. `os_type`, `os_get_info()` (un ds_map/struct con datos del dispositivo) y `os_is_paused()` también están disponibles. Hay que confirmarlas en manual.gamemaker.io antes de usarlas.
- Patrón práctico sin extensión: definir un margen de seguridad configurable (por ejemplo, un 3–5 % del alto o ancho del GUI en Android) y anclar el HUD crítico dentro de ese margen. También se puede ofrecer un ajuste "margen de pantalla" en opciones, como hacen muchos juegos de consola.
- Recomendado: elegir un alto lógico fijo de GUI (por ejemplo 360 o 540 px) y calcular el ancho según la relación de aspecto del dispositivo. Así el layout funciona en 16:9, 19.5:9 y 4:3 sin estirar.

### Gaps
- No encontré documentación oficial de las claves de `os_get_info()` en Android 2025-2026 ni si alguna expone los insets del recorte.
- No pude verificar el estado ni la compatibilidad con LTS 2026 de la extensión Notch Mobile.
- Ninguna fuente confirma ni descarta que LTS 2026 o GMRT hayan añadido una API de safe area.

## 3. Input: gamepad, glifos, rebinding, botón Atrás de Android, teclas virtuales vs botones táctiles propios, multitouch

### Takeaway
Las funciones nativas bastan para lo básico. `gamepad_get_description` devuelve un string del hardware, útil para inferir Xbox o PlayStation y elegir glifos con heurísticas de texto. En Android, el botón Atrás llega como `vk_backspace`. `virtual_key_add` solo mapea una zona táctil del GUI a una tecla y no dibuja nada. Para menús con estados (pressed, hover, foco), dibujar y detectar los botones táctiles a mano con `device_mouse_*` da más control.

### Cited Findings
- `gamepad_get_description(device)` devuelve un string que depende del hardware. Ejemplos del manual: "PLAYSTATION(R)3 Controller" y "Xbox 360 Controller (XInput STANDARD GAMEPAD)". No incluye notas por plataforma ni de Android — [Manual: gamepad_get_description](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Game_Input/GamePad_Input/gamepad_get_description.htm)
- `virtual_key_add(x, y, w, h, keycode)` mapea toques en un rectángulo del **GUI** a un evento de tecla `vk_*` y devuelve un ID para show, hide o delete. Las teclas son **por room** y se borran al cambiar de room. No dibuja nada; el gráfico se dibuja aparte en Draw GUI — [Manual: virtual_key_add](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Game_Input/Virtual_Keys_And_Keyboards/virtual_key_add.htm)
- Botón Atrás de Android = Backspace (`vk_backspace`, índice 8) y se maneja como un evento de teclado normal. Al probar con el YoYoRunner desde el IDE puede no funcionar siempre, así que conviene probarlo en un build en el dispositivo. El artículo es antiguo (era GM:Studio), pero el mapeo sigue siendo el conocido — [YAL: Android hardware button handling](https://yal.cc/gamemaker-android-hardware-button-handling/)
- Input (Juju Adams, Alynne Keith y otros): **versión 10.5.1**, "Comprehensive cross-platform input for GameMaker LTS 2026". El repo se mudó a **Codeberg** (último commit 2026-11-24). Hay un archivo "Input Legacy" para LTS 2022 y un macro reciente `INPUT_USE_STEAMWORKS_EXTENSION`. La documentación está en offalynne.grebedoc.dev/Input/ — [Codeberg: offalynne/Input](https://codeberg.org/offalynne/Input)
- El repo antiguo de GitHub está **archivado y deprecado**. Su versión 10.2.2 apuntaba a GM 2024.13 y su licencia es **MIT** — [GitHub: offalynne/Input](https://github.com/offalynne/Input)
- El anuncio de Input 6 (2023) incluía rebinding completo, con sticks y export/import de bindings, y soporte nativo de hotswap, multidispositivo y multijugador — [r/gamemaker: Input 6](https://axebps-redlib.hf.space/r/gamemaker/comments/14vtdk4/input_6_comprehensive_crossplatform_input_manager/jri2e61/?context=3)

### Inferences
- **(conocimiento previo, sin verificar)** Funciones útiles: `gamepad_get_guid`, `gamepad_get_mapping` / `gamepad_test_mapping` / `gamepad_remove_mapping` (formato SDL), `gamepad_is_connected`, `gamepad_get_device_count` y `gamepad_set_axis_deadzone`. El evento asíncrono System recibe `"gamepad discovered"` y `"gamepad lost"` para la conexión en caliente (el proyecto ya lo usa según el commit "reconexión en caliente"). Para capturar el rebinding de teclado sirven `keyboard_lastkey` más `keyboard_check_pressed(vk_anykey)`. Para gamepad hay que recorrer los botones `gp_*` con `gamepad_button_check_pressed`. Multitouch con `device_mouse_check_button(dev, mb_left)`, `device_mouse_x_to_gui(dev)` y `device_mouse_y_to_gui(dev)` para dispositivos 0–4 o más.
- Para un proyecto de aprendizaje: replicar *ideas* de Input sin usar la librería. Una capa de "verbos" (confirmar, cancelar, arriba…) desacoplada de las teclas, un perfil de bindings serializable a JSON y la detección del último dispositivo usado para cambiar glifos. Leer el código de Input como referencia es legal (MIT, según el repo de GitHub) y educativo.
- Los botones táctiles dibujados a mano son preferibles a `virtual_key_add` para menús: permiten estados visuales, arrastre o deslizamiento, tamaños por DPI y no se borran al cambiar de room. `virtual_key_add` sirve para mapear rápido un control de juego a teclas existentes.

### Gaps
- No pude confirmar en la documentación actual de Input 10.5 las funciones de iconos o glifos (la página de docs llegó vacía al fetch) ni el nombre de la licencia en Codeberg (el repo de GitHub dice MIT).
- No verifiqué si `gamepad_get_description` en Android devuelve nombres útiles (por ejemplo "Xbox Wireless Controller") o genéricos.
- No verifiqué si los gestos de navegación de Android 10+ (deslizar desde el borde) siguen llegando como `vk_backspace` en LTS 2026. Hay un reporte de otro motor (Adobe AIR) donde el back virtual no disparaba el evento, sin relación directa con GameMaker.

## 4. Ajustes persistentes: ini_* vs JSON + buffer o file_text, y ubicación de archivos en Android

### Takeaway
Todo lo que escribe el juego va al "Save Area" del sandbox, tanto en PC como en Android, y no hace falta pedir permisos. Para ajustes, `ini_*` es simple y suficiente. JSON (`json_stringify` / `json_parse` más `buffer_save` o `file_text`) encaja mejor con structs anidados como los bindings y la configuración de menús data-driven.

### Cited Findings
- Sandbox: el juego "cannot save or load files from anywhere that is not part of the game bundle or the local storage for the device". Hay dos áreas: **File Bundle** (`working_directory`, Included Files, solo lectura) y **Save Area** (`game_save_id`, escribible). Las lecturas buscan primero en el save area y luego en el bundle. Las escrituras solo van al save area — [Manual: The File System](https://manual.gamemaker.io/monthly/en/Additional_Information/The_File_System.htm)
- Rutas: en Windows es `%localappdata%\<Game Name>` y en Android `/data/<package name>` (oculta sin root) — [Manual: The File System](https://manual.gamemaker.io/monthly/en/Additional_Information/The_File_System.htm)
- Al escribir un archivo (ini incluido) que existe en el bundle, se crea una copia en el save area con los datos del original. Desde ese momento se ignora la versión del bundle. Es útil para entregar un `settings.ini` o `.json` por defecto en Included Files — [Manual: The File System](https://manual.gamemaker.io/monthly/en/Additional_Information/The_File_System.htm)
- "Disable file system sandbox" solo existe en desktop (Windows, macOS, Ubuntu) — [Manual: The File System](https://manual.gamemaker.io/monthly/en/Additional_Information/The_File_System.htm)

### Inferences
- Patrón recomendado: un struct `global.settings` con valores por defecto en código. Al cargar, se parsea el JSON y se **fusiona** campo por campo con los defaults, para tolerar versiones viejas del archivo. Se guarda con una clave `version` para migraciones. Hay que escribir solo al confirmar o salir del menú, no en cada frame.
- **(conocimiento previo, sin verificar)** `ini_open` mantiene un solo ini abierto a la vez y escribe al disco en `ini_close`. Olvidar `ini_close` hace que se pierdan los cambios. En Android conviene guardar también en el evento de pausa o salida, porque el SO puede matar la app (`os_is_paused()`, evento System o "Async - System" de lifecycle).
- Los ajustes de pantalla (fullscreen, escala) solo aplican en PC. En Android, el menú debería ocultar esas opciones según `os_type`.

### Gaps
- No verifiqué si `ini_*` tiene límites o advertencias específicas en LTS 2026 ni si se recomienda oficialmente JSON sobre ini.

## 5. Librerías y patrones de la comunidad (Input, Scribble, frameworks de UI, localización) y si conviene usarlas

### Takeaway
El ecosistema de Juju Adams y Alynne Keith (Input, Scribble) es el estándar de facto, tiene licencia MIT y se mantiene activamente. Para UI hay varias opciones de terceros (Emu, Gooey, Lime.UI, AutoUI, YUI, FFlex), pero ninguna es un estándar claro. En un proyecto de aprendizaje lo razonable es estudiar sus patrones y no incluirlas.

### Cited Findings
- **Scribble Deluxe 9.7.3**: "Efficient, internationalized, multi-effects text renderer for GameMaker". Tiene efectos dinámicos, diálogo e i18n/l10n. Licencia **MIT**. Existe también **Scribble Junior**, una versión ligera del mismo autor — [GitHub: JujuAdams/Scribble](https://github.com/JujuAdams/Scribble)
- **Input 10.5.1**: dirigido a LTS 2026, en Codeberg (ver sección 3) — [Codeberg: offalynne/Input](https://codeberg.org/offalynne/Input)
- **Emu**: librería de UI por DragoniteSpam, distribuida en itch.io — [Emu](https://dragonite.itch.io/emu)
- **Gooey**: librería de UI por Manta Ray en itch.io — [Gooey](https://manta-ray.itch.io/gooey)
- **Lime.UI [alpha]**: UI basada en flex, con pestañas, eventos y animaciones (actualización 2025-08-17) — [Lime.UI](https://limekys.itch.io/limeui); [devlog 2025.08.17](https://limekys.itch.io/limeui/devlog/1014293/update-20250817-events-animations-and-more)
- **AutoUI**: "A UI System for GameMaker", con actualización v1.0.2 — [AutoUI devlog](https://ome6a1717.itch.io/autoui-for-gamemaker/devlog/922009/autoui-a-ui-system-for-gamemaker); [AutoUI asset](https://ome6a1717.itch.io/autoui-for-gamemaker-studio-2)
- **Unique UI** (Manuel Di Iorio) es otro framework citado — [unique-ui](https://manuel-di-iorio.github.io/unique-ui)
- Un usuario describe YUI como "too heavy" — [itch.io post](https://itch.io/post/13228393)
- **9-slice** nativo para paneles y botones escalables — [Blog: How To Use 9-Slice In GameMaker](https://gamemaker.io:443/en/blog/slick-interfaces-with-9-slice)

### Inferences
- Patrones que vale la pena copiar: (a) separar *verbos* de *bindings* (Input); (b) texto con etiquetas inline y caché de layout (Scribble); (c) layout declarativo en structs o JSON que se calcula una vez y se recalcula al cambiar el tamaño del GUI (flex, Lime.UI); (d) sprites 9-slice para paneles de cualquier tamaño.
- Para la localización basta un patrón propio sencillo: un JSON por idioma en Included Files, `global.lang[$ "key"]` y un fallback a la clave.

### Gaps
- **Lexicon** (localización): no encontré fuentes en esta sesión. No pude confirmar quién la mantiene, su licencia ni si es compatible con LTS 2026.
- No verifiqué las licencias de Emu, Gooey, Lime.UI ni AutoUI (las páginas de itch no se abrieron).
- No verifiqué la compatibilidad de Scribble 9.7.3 con LTS 2026 (el repo no lo dice explícitamente).

## 6. Pausa: instance_deactivate_all vs flag de pausa vs time-scale, y problemas con red

### Takeaway
Desactivar instancias es lo más rápido (es el tutorial oficial), pero tiene efectos colaterales: hay que excluir al controlador, `instance_activate_all` reactiva cosas que debían seguir apagadas, y no detiene ni audio ni sequences. En un juego con LAN es peligroso: desactivar el objeto de red o el que recibe los eventos asíncronos rompe la conexión. Un flag global de pausa (o un delta o time-scale que gameplay lee) es más seguro y explícito.

### Cited Findings
- El tutorial oficial pausa desactivando todas las instancias de juego y dibujando una pantalla de pausa encima — [GameMaker blog: Coffee-break Tutorials: Pausing Your Game (GML)](https://gamemaker.io/de/blog/coffee-break-tutorials-pausing-your-game-gml)
- Patrón con flag global más `instance_deactivate_all(true)`; el `true` evita desactivar a la instancia que llama — [GameDev.net blog](https://gamedev.net/blogs/entry/2265776-more-random-rpg-stuff-last-night)
- `instance_activate_all()` al reanudar reactiva objetos que se habían desactivado intencionalmente por otro motivo, así que la técnica choca con cualquier otro uso de la desactivación (artículo de 2011, pero la semántica sigue igual) — [Code of the Ninja: Pausing](https://ninjanocode.blogspot.com/2011/08/pausing.html)
- La desactivación no pausa las sequences ni el audio (fuente de baja autoridad, blog bugnet.io). Recomienda usar las funciones de pausa de sequences o pausar por flag — [bugnet: sequence paused](https://bugnet.io/blog/fix-gamemaker-sequence-track-evaluation-paused); [bugnet: cutscene text stuck](https://bugnet.io/blog/how-to-fix-gamemaker-cutscene-text-stuck-when-game-paused)
- Un usuario tenía el problema causado por un `instance_deactivate` olvidado en otro objeto, un ejemplo de lo difícil que es depurar este enfoque — [Steam: GameMaker Studio discussion](https://steamcommunity.com/app/214850/discussions/0/630800446727037060)

### Inferences
- **(conocimiento previo, sin verificar)** Las instancias desactivadas no ejecutan ningún evento, incluidos los asíncronos (Networking, System). Si el objeto que recibe los paquetes UDP o el evento de gamepad se desactiva, los mensajes se pierden. Por eso, en multijugador LAN, la "pausa" no puede congelar la simulación de forma local. Lo habitual es un menú superpuesto donde el juego **sigue corriendo**: solo se bloquea el input de ese jugador, o el host pausa para todos enviando un mensaje de estado.
- Recomendación para este proyecto: un estado global (`global.game_state` o `paused`) que leen los objetos de gameplay en Step, más una variable `time_scale` o `dt` que multiplica el movimiento y los timers. El objeto de UI y el de red nunca se pausan. El audio y las sequences se pausan explícitamente (`audio_pause_all`, `layer_sequence_pause`). Una captura del `application_surface` en un sprite permite mostrar el fondo congelado si hace falta (técnica clásica).
- En Android, el SO puede pausar la app (pasar a segundo plano). Hay que tratar ese evento como "abrir menú de pausa y guardar ajustes".

### Gaps
- No pude abrir la página del manual de `instance_deactivate_all` (403) para confirmar oficialmente el comportamiento con eventos asíncronos.
- No encontré fuentes específicas sobre pausa en juegos de red con GameMaker.

---
**Contexto de versiones (para marcar lo que puede estar desactualizado):** LTS 2026.0 viene de la 2024.1400.5 (abril de 2026 en adelante) y, según la cobertura, es ahora la rama principal recomendada. GMRT (el nuevo runtime) salió de beta en desktop el 30-04-2026, y se anunció que dejará publicar comercialmente sin la licencia Professional. Son fuentes secundarias, así que conviene verificarlas en releases.gamemaker.io — [GameDev.net: LTS 2026.0](https://gamedev.net/news/3488-gamemaker-lts-20260-new-features-gmrt-and-much-more/); [Opera press: GMRT](https://press.opera.com/?p=3924); [GamingOnLinux: GMRT gratis comercial](https://www.gamingonlinux.com/2026/10/gamemaker-announce-their-next-gen-runtime-gmrt-will-be-free-for-commercial-use/). No verifiqué si GMRT soporta Android ni si cambia las APIs de UI o Flex.
