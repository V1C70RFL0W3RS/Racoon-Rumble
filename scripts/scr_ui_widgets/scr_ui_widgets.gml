/// @file scr_ui_widgets
/// COMPONENTES de los menús (ADR-008). Todos con el mismo contrato, así el motor (scr_ui_menu) no sabe de tipos:
///   { kind, label, visible?, step(item, nav, rect), draw(item, rect, focused, scale) }
/// label es una CLAVE de texto (scr_text). Los que cambian un ajuste guardan la clave de global.settings en key.
/// Agregar una opción a un menú = una línea con uno de estos.

/// @desc Base común.
function ui_widget(_kind, _label, _step, _draw) {
    return { kind: _kind, label: _label, step: _step, draw: _draw };
}

/// @desc Botón: confirmar corre _act(menu) (recibe el menú dueño: ver ui_menu_step).
function ui_button(_label, _act) {
    var _w = ui_widget("button", _label,
        function(_it, _nav, _rect) { if (_nav.confirm) _it.act(_nav.menu); },
        function(_it, _rect, _focused, _sc) { ui_draw_button_box(_rect, _focused, text(_it.label), _sc); });
    _w.act = _act;
    return _w;
}

/// @desc Interruptor Sí / No de un ajuste.
function ui_toggle(_label, _key) {
    var _w = ui_widget("toggle", _label,
        function(_it, _nav, _rect) {
            if (_nav.confirm || _nav.dx != 0) global.settings[$ _it.key] = !global.settings[$ _it.key];
        },
        function(_it, _rect, _focused, _sc) {
            var _v = text(global.settings[$ _it.key] ? "common.on" : "common.off");
            ui_draw_button_box(_rect, _focused, text(_it.label) + ":  < " + _v + " >", _sc);
        });
    _w.key = _key;
    return _w;
}

/// @desc Selector: izquierda/derecha (o confirmar) recorren _values, con vuelta. _names = lo que se muestra.
function ui_choice(_label, _key, _values, _names) {
    var _w = ui_widget("choice", _label,
        function(_it, _nav, _rect) {
            var _d = (_nav.dx != 0) ? _nav.dx : (_nav.confirm ? 1 : 0);
            if (_d == 0) return;
            var _n = array_length(_it.values);
            var _i = max(0, array_get_index(_it.values, global.settings[$ _it.key]));
            global.settings[$ _it.key] = _it.values[(_i + _d + _n) mod _n];
        },
        function(_it, _rect, _focused, _sc) {
            var _i = max(0, array_get_index(_it.values, global.settings[$ _it.key]));
            ui_draw_button_box(_rect, _focused, text(_it.label) + ":  < " + _it.names[_i] + " >", _sc);
        });
    _w.key = _key;
    _w.values = _values;
    _w.names = _names;
    return _w;
}

/// @desc Deslizador de _min a _max, de a _step. Izquierda/derecha suman; con mouse o dedo se arrastra.
function ui_slider(_label, _key, _min, _max, _step) {
    var _w = ui_widget("slider", _label,
        function(_it, _nav, _rect) {
            var _v = global.settings[$ _it.key];
            if (_nav.ptr_held && point_in_rectangle(_nav.ptr_x, _nav.ptr_y, _rect[0], _rect[1], _rect[2], _rect[3])) {
                _v = _it.vmin + (_nav.ptr_x - _rect[0]) / max(1, _rect[2] - _rect[0]) * (_it.vmax - _it.vmin);
            } else if (_nav.dx != 0) {
                _v += _nav.dx * _it.vstep;
            } else return;
            // Redondeo al paso: sin errores de coma flotante que se acumulen (0.1 + 0.2...).
            global.settings[$ _it.key] = clamp(round(_v / _it.vstep) * _it.vstep, _it.vmin, _it.vmax);
        },
        function(_it, _rect, _focused, _sc) {
            var _v = global.settings[$ _it.key];
            var _pct = string(round((_v - _it.vmin) / (_it.vmax - _it.vmin) * 100)) + " %";
            ui_draw_button_box(_rect, _focused, text(_it.label) + ":  < " + _pct + " >", _sc);
        });
    _w.key = _key;
    _w.vmin = _min;
    _w.vmax = _max;
    _w.vstep = _step;
    return _w;
}

/// @desc Caja de un botón con su texto centrado. PROVISIONAL hasta el arte de M4 (spr_ui_button, nine-slice):
///       relleno verde oscuro con relieve; con foco, verde de pantalla (MENU_COLOR) y texto oscuro.
function ui_draw_button_box(_rect, _focused, _label, _sc) {
    var _x1 = _rect[0], _y1 = _rect[1], _x2 = _rect[2], _y2 = _rect[3];
    var _fill = _focused ? MENU_COLOR : UI_BTN_FILL;
    var _b = max(1, _sc);   // grosor del borde y del relieve
    draw_rectangle_colour(_x1, _y1, _x2, _y2, c_black, c_black, c_black, c_black, false);
    draw_rectangle_colour(_x1 + _b, _y1 + _b, _x2 - _b, _y2 - _b, _fill, _fill, _fill, _fill, false);
    draw_set_alpha(0.35);
    draw_rectangle_colour(_x1 + _b, _y1 + _b, _x2 - _b, _y1 + _b * 2, c_white, c_white, c_white, c_white, false);
    draw_rectangle_colour(_x1 + _b, _y2 - _b * 2, _x2 - _b, _y2 - _b, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    var _col = _focused ? UI_BTN_TEXT_FOCUS : UI_BTN_TEXT;
    draw_set_font(fnt_body);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text_transformed_colour((_x1 + _x2) / 2, (_y1 + _y2) / 2, _label, _sc, _sc, 0, _col, _col, _col, _col, 1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
