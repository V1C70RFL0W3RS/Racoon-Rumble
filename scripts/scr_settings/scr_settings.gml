/// @file scr_settings
/// Ajustes del jugador (opciones, accesibilidad). ÚNICO lugar donde viven y donde se guardan.
/// Se guardan en SETTINGS_FILE (JSON con versión) en el área de guardado del juego. Al cargar, se parte de los
/// valores por defecto y encima se copian solo las claves conocidas con el tipo correcto: una actualización que
/// agrega opciones no borra las demás, y un archivo roto no rompe el juego.
/// DECISIÓN: se guarda al cerrar una pantalla de Opciones/Controles (on_close), nunca en cada frame.

/// @desc Valores por defecto de todos los ajustes. Agregar un ajuste = una línea aquí.
function settings_defaults() {
    return {
        show_ammo_pips: true,   // accesibilidad: puntitos de munición sobre el jugador
        master_volume:  1,      // volumen general (0 a 1)
        sfx_volume:     1,      // volumen de los efectos de sonido (0 a 1)
        music_volume:   0.8,    // volumen de la música (0 a 1), p. ej. la cortina del noticiero
        display_mode:   DISPLAY_MODE.WINDOW,   // PC: ventana / sin bordes / pantalla completa (scr_window)
        touch_controls: touch_is_mobile(),     // botones táctiles: siempre en celular; en PC con F9 (scr_touch)
        ui_size:        1,      // tamaño de la interfaz: 1 / 1.5 / 2 (100 / 150 / 200 %)
        safe_margin:    touch_is_mobile() ? SETTINGS_SAFE_MOBILE : 0,   // margen para el notch (fracción)
        shake:          1,      // intensidad de la sacudida de cámara (0 a 1)
        reduce_flashes: false,  // accesibilidad: menos destellos
        language:       "es",   // idioma de los menús (datafiles/ui_<language>.json)
    };
}

/// @desc Crea global.settings (valores por defecto + lo guardado) y los aplica. Se llama UNA vez, primero que
///       nada, en el Create de obj_game_manager.
function settings_init() {
    global.settings = settings_load();
    settings_apply();
}

/// @desc ¿Se puede copiar un valor guardado sobre uno por defecto? (mismo tipo; número y bool son compatibles)
function settings_same_kind(_a, _b) {
    if (is_struct(_a)) return is_struct(_b);
    if (is_array(_a))  return is_array(_b);
    if (is_string(_a)) return is_string(_b);
    if (is_numeric(_a)) return is_numeric(_b);
    return false;
}

/// @desc Devuelve _base con los valores de _loaded, solo para claves que existen en _base y son del mismo tipo.
///       Los structs se fusionan recursivamente. _base se modifica y se devuelve.
function settings_merge(_base, _loaded) {
    if (!is_struct(_loaded)) return _base;
    var _keys = variable_struct_get_names(_base);
    for (var i = 0; i < array_length(_keys); i++) {
        var _k = _keys[i];
        if (!variable_struct_exists(_loaded, _k)) continue;
        var _def = _base[$ _k];
        var _val = _loaded[$ _k];
        if (!settings_same_kind(_def, _val)) continue;
        _base[$ _k] = is_struct(_def) ? settings_merge(_def, _val) : _val;
    }
    return _base;
}

/// @desc Ajustes guardados en _file fusionados con los valores por defecto. Sin archivo o roto → por defecto.
function settings_load(_file = SETTINGS_FILE) {
    var _data = tv_data_load(_file);
    var _saved = is_struct(_data) ? _data[$ "settings"] : undefined;
    return settings_merge(settings_defaults(), _saved);
}

/// @desc Guarda global.settings (y, cuando existan, los controles y el layout táctil) en _file.
function settings_save(_file = SETTINGS_FILE) {
    var _data = { version: SETTINGS_VERSION, settings: global.settings };
    if (variable_global_exists("bindings"))     _data.bindings     = global.bindings;       // M6
    if (variable_global_exists("touch_layout")) _data.touch_layout = global.touch_layout;   // M7
    var _txt = json_stringify(_data);
    var _buf = buffer_create(string_byte_length(_txt), buffer_fixed, 1);
    buffer_write(_buf, buffer_text, _txt);
    buffer_save(_buf, _file);
    buffer_delete(_buf);
}

/// @desc Aplica lo que no se lee en cada uso: el volumen general y el modo de ventana.
function settings_apply() {
    audio_master_gain(global.settings.master_volume);
    window_apply();
}
