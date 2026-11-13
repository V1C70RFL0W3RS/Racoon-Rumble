/// @file scr_tv_data
/// Textos del canal TCTV: presentadores, noticias del zócalo y charlas. Viven en un archivo de DATOS
/// (Archivos Incluidos: datafiles/tv_es.json) para poder escribirlos y corregirlos sin tocar código,
/// y a futuro traducirlos (tv_en.json...).

/// @desc Carga los textos. Llamar UNA vez (obj_game_manager, Create), antes de tv_init.
function tv_data_init() {
    var _data = tv_data_load(TV_DATA_FILE);
    if (_data == undefined) {
        // Sin el archivo (no debería pasar): lo mínimo para que el canal no se rompa.
        show_debug_message("tv_data_init: no se pudo leer " + TV_DATA_FILE + "; se usan textos de emergencia.");
        _data = { speakers: {}, news: ["TCTV - Trash City TV"], lobby_chatter: [] };
    }
    global.tv_news          = _data.news;
    global.tv_lobby_chatter = _data.lobby_chatter;

    // Presentadores: el nombre de la voz del archivo pasa a ser el sonido de verdad.
    global.tv_speakers = _data.speakers;
    var _keys = variable_struct_get_names(global.tv_speakers);
    for (var _i = 0; _i < array_length(_keys); _i++) {
        var _sp = global.tv_speakers[$ _keys[_i]];
        _sp.voice = asset_get_index(_sp.voice);
    }
}

/// @desc Lee y parsea un JSON de Archivos Incluidos. undefined si no existe o está mal escrito.
function tv_data_load(_file) {
    if (!file_exists(_file)) return undefined;
    var _buf = buffer_load(_file);
    var _txt = buffer_read(_buf, buffer_text);
    buffer_delete(_buf);
    try {
        return json_parse(_txt);
    } catch (_e) {
        show_debug_message("tv_data_load: " + _file + " tiene un error: " + string(_e.message));
        return undefined;
    }
}

/// @desc Un presentador por su clave ("rocco", "lalo", "gertrudis").
function tv_speaker(_key) {
    return global.tv_speakers[$ _key];
}

/// @desc Reemplaza las marcas {clave} de un texto con los valores de _info (los que existan).
function tv_format(_text, _info) {
    if (!is_struct(_info)) return _text;
    var _keys = variable_struct_get_names(_info);
    for (var _i = 0; _i < array_length(_keys); _i++) {
        _text = string_replace_all(_text, "{" + _keys[_i] + "}", string(_info[$ _keys[_i]]));
    }
    return _text;
}
