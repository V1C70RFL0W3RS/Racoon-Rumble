if (DEBUG_SELFTEST) selftest_install();   // autopruebas sin nadie mirando: los errores van a Output (scr_selftest)
settings_init();      // PRIMERO: ajustes del jugador (otros sistemas pueden leerlos)
text_init();          // textos de los menús (scr_text): después de los ajustes (idioma)
bindings_init();      // controles reasignables (scr_player_input): de settings.json o los de siempre
touch_init();         // controles táctiles (scr_touch): después de los ajustes
audio_init();         // después de los ajustes: el audio lee el volumen
round_intro_init();   // inicio de ronda: cuenta, ¡YA! y música (scr_round_intro)
player_palette_init(); // ANTES de fx_init: los efectos pueden leer los colores de jugador
hats_init();          // catálogo de gorros (ver scr_hats)
achievements_init();  // logros (scr_achievements): después de los gorros (algunos dan uno)
profiles_init();      // perfiles de jugador (scr_profiles): después de la paleta (valida el color guardado)
fx_init();            // tipos de partículas (humo, pelo, etc.)
weapon_data_init();
spawn_items_init();   // DESPUÉS de armas y gorros: el catálogo de los spawners los lee
tv_data_init();       // textos del canal TCTV
tv_init();            // el canal (scr_tv): después de sus textos
ammo_data_init();
player_shoulder_table_init();
player_equip_table_init();  // dónde va cada ranura de equipo en cada pose (scr_player_visuals)
match_events_init();  // registro de eventos de la partida (estadísticas y quien más escuche)
highlights_init();    // mejores momentos (escucha el registro)
net_init();           // red LAN (scr_net): sin conectar hasta que se elija en el menú
pause_init();         // pausa (scr_pause): cerrada
global.match = {}; // se va completando a medida que avanza cada fase del flujo
global.shop = undefined;   // teletienda abierta (scr_shop_ui)
lobby_reset();
debug_shortcuts_init();   // atajos de prueba del menú (solo DEBUG_SHORTCUTS)
// DECISIÓN: solo en la PC. En el celular las pruebas no se ven (no hay Output) y el táctil cambia los menús
// (Volver va a la esquina): un apk de prueba no debe frenarse por una autoprueba.
if (DEBUG_SELFTEST && os_type == os_windows) selftest_run();   // autopruebas (scr_selftest): resultado en la ventana Output
room_goto(rm_menu);

// Ventana (solo PC): settings_init ya la aplicó (scr_window) con el modo guardado. F11 / Alt+Enter = pantalla completa.

corpse_joint_init();