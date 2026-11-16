/// @file scr_settings
/// Ajustes del jugador (accesibilidad, opciones). ÚNICO lugar donde viven.
/// Hoy solo están en memoria; cuando exista el menú de opciones se guardarán en un
/// archivo (el pendiente de "ajustes persistentes", p. ej. la escala de la GUI).

/// @desc Crea global.settings con sus valores por defecto. Se llama UNA vez,
///       primero que nada, en el Create de obj_game_manager.
function settings_init() {
    global.settings = {
        show_ammo_pips: true,   // accesibilidad: puntitos de munición sobre el jugador
        sfx_volume:     1,      // volumen de los efectos de sonido (0 a 1)
        music_volume:   0.8,    // volumen de la música (0 a 1), p. ej. la cortina del noticiero
        display_mode:   DISPLAY_MODE.WINDOW,   // PC: ventana / sin bordes / pantalla completa (scr_window)
        touch_controls: touch_is_mobile(),     // botones táctiles: siempre en celular; en PC con F9 (scr_touch)
    };
}