/// @file scr_text
/// Textos de los menús por CLAVE (datafiles/ui_<idioma>.json), preparados para otros idiomas.
/// text("menu.play") devuelve la frase; si falta, devuelve la clave (se nota en pantalla y no rompe).
/// Las marcas {nombre} se reemplazan con tv_format, como en los textos del canal (scr_tv_data).
/// DECISIÓN: nada de frases armadas pegando pedazos ("Jugador " + n): siempre una frase con marcas.

/// @desc Carga los textos del idioma elegido. Una vez, después de settings_init (obj_game_manager, Create).
function text_init() {
    global.ui_text = tv_data_load("ui_" + global.settings.language + ".json") ?? tv_data_load("ui_es.json") ?? {};
    // Alto del texto de cuerpo en px, para la escala por milímetros (ui_scale).
    draw_set_font(fnt_body);
    global.ui_font_h = string_height("M");
}

/// @desc Frase de la clave _key ("seccion.nombre"), con las marcas de _info reemplazadas. Si falta: la clave.
function text(_key, _info = undefined) {
    var _node = global.ui_text;
    var _parts = string_split(_key, ".");
    for (var i = 0; i < array_length(_parts); i++) {
        if (!is_struct(_node)) return _key;
        _node = _node[$ _parts[i]];
    }
    return is_string(_node) ? tv_format(_node, _info) : _key;
}
