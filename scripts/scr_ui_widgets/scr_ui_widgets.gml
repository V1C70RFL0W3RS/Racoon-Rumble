/// @file scr_ui_widgets
/// COMPONENTES de los menús (ADR-008). Todos con el mismo contrato, así el motor (scr_ui_menu) no sabe de tipos:
///   { kind, label, visible?, icon?, primary?, half?, step(item, nav, rect), draw(item, rect, focused, scale, style, pressed) }
/// (style: "" texto de PC, "plate" placa del celular, "osd" menú de la tele; pressed = el dedo / mouse lo está apretando;
///  icon = cuadro de spr_ui_icons; primary = la acción principal; half = comparte la fila con el siguiente half;
///  corner = en el lobby del celular va como botón redondo arriba a la derecha; short = etiqueta corta para el lobby)
/// label es una CLAVE de texto (scr_text). Los que cambian un ajuste guardan la clave de global.settings en key.
/// Agregar una opción a un menú = una línea con uno de estos.

/// @desc Base común.
function ui_widget(_kind, _label, _step, _draw) {
    return { kind: _kind, label: _label, step: _step, draw: _draw };
}

/// @desc Botón: confirmar corre _act(menu) (recibe el menú dueño: ver ui_menu_step).
///       _opts = { icon, primary, half } (opcional, para las placas del celular), span (celdas en la grilla) y
///       raw (la etiqueta se dibuja tal cual, sin buscarla en los textos: p. ej. las letras del teclado).
function ui_button(_label, _act, _opts = {}) {
    var _w = ui_widget("button", _label,
        function(_it, _nav, _rect) { if (_nav.confirm) _it.act(_nav.menu); },
        function(_it, _rect, _focused, _sc, _st = "", _pr = false) { ui_draw_button_box(_rect, _focused, (_it[$ "raw"] ?? false) ? _it.label : text(_it.label), _sc, _st, _pr, _it); });
    _w.act = _act;
    var _k = variable_struct_get_names(_opts);
    for (var i = 0; i < array_length(_k); i++) _w[$ _k[i]] = _opts[$ _k[i]];
    return _w;
}

/// @desc Avisa que un componente cambió su ajuste (para aplicarlo en vivo: volumen, ventana...).
///       DECISIÓN: también se GUARDA en ese momento (una escritura chica por cambio, nunca por frame): así no se pierde
///       nada si se cierra la pausa con Start, cambia la room o se cierra el juego con Opciones abierto.
function ui_widget_changed(_it) {
    if (variable_struct_exists(_it, "on_change") && _it.on_change != undefined) _it.on_change();
    settings_save();
}

/// @desc Interruptor Sí / No de un ajuste. _on_change = función a llamar al cambiar (opcional).
function ui_toggle(_label, _key, _on_change = undefined) {
    var _w = ui_widget("toggle", _label,
        function(_it, _nav, _rect) {
            if (!(_nav.confirm || _nav.dx != 0)) return;
            global.settings[$ _it.key] = !global.settings[$ _it.key];
            ui_widget_changed(_it);
        },
        function(_it, _rect, _focused, _sc, _st = "", _pr = false) {
            var _v = text(global.settings[$ _it.key] ? "common.on" : "common.off");
            ui_draw_button_box(_rect, _focused, text(_it.label) + ":  < " + _v + " >", _sc, _st, _pr, _it);
        });
    _w.key = _key;
    _w.on_change = _on_change;
    return _w;
}

/// @desc Selector: izquierda/derecha (o confirmar) recorren _values, con vuelta. _names = lo que se muestra (claves de
///       texto o texto). _on_change = función a llamar al cambiar (opcional).
function ui_choice(_label, _key, _values, _names, _on_change = undefined) {
    var _w = ui_widget("choice", _label,
        function(_it, _nav, _rect) {
            var _d = (_nav.dx != 0) ? _nav.dx : (_nav.confirm ? 1 : 0);
            if (_d == 0) return;
            var _n = array_length(_it.values);
            var _i = max(0, array_get_index(_it.values, global.settings[$ _it.key]));
            global.settings[$ _it.key] = _it.values[(_i + _d + _n) mod _n];
            ui_widget_changed(_it);
        },
        function(_it, _rect, _focused, _sc, _st = "", _pr = false) {
            var _i = max(0, array_get_index(_it.values, global.settings[$ _it.key]));
            ui_draw_button_box(_rect, _focused, text(_it.label) + ":  < " + text(_it.names[_i]) + " >", _sc, _st, _pr, _it);
        });
    _w.key = _key;
    _w.values = _values;
    _w.names = _names;
    _w.on_change = _on_change;
    return _w;
}

/// @desc Deslizador de _min a _max, de a _step. Izquierda/derecha suman; con mouse o dedo se arrastra. Muestra el valor
///       en % (0.8 → "80 %", 0.04 → "4 %"). _on_change = función a llamar al cambiar (opcional).
function ui_slider(_label, _key, _min, _max, _step, _on_change = undefined) {
    var _w = ui_widget("slider", _label,
        function(_it, _nav, _rect) {
            var _v = global.settings[$ _it.key];
            if (_nav.ptr_held && point_in_rectangle(_nav.ptr_x, _nav.ptr_y, _rect[0], _rect[1], _rect[2], _rect[3])) {
                _v = _it.vmin + (_nav.ptr_x - _rect[0]) / max(1, _rect[2] - _rect[0]) * (_it.vmax - _it.vmin);
            } else if (_nav.dx != 0) {
                _v += _nav.dx * _it.vstep;
            } else return;
            // Redondeo al paso: sin errores de coma flotante que se acumulen (0.1 + 0.2...).
            var _new = clamp(round(_v / _it.vstep) * _it.vstep, _it.vmin, _it.vmax);
            if (_new == global.settings[$ _it.key]) return;
            global.settings[$ _it.key] = _new;
            ui_widget_changed(_it);
        },
        function(_it, _rect, _focused, _sc, _st = "", _pr = false) {
            var _pct = string(round(global.settings[$ _it.key] * 100)) + " %";
            ui_draw_button_box(_rect, _focused, text(_it.label) + ":  < " + _pct + " >", _sc, _st, _pr, _it);
            if (_st == "plate" || _st == "plate_lobby") {   // barra de nivel: se ve el valor y que se puede tocar/arrastrar
                var _k = (global.settings[$ _it.key] - _it.vmin) / (_it.vmax - _it.vmin);
                var _h = max(3, round((_rect[3] - _rect[1]) * 0.12));
                var _b = max(2, round((_rect[3] - _rect[1]) * UI_PLATE_BORDER));
                draw_rectangle_colour(_rect[0] + _b, _rect[3] - _b - _h, _rect[0] + _b + (_rect[2] - _rect[0] - 2 * _b) * _k, _rect[3] - _b,
                                      TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, false);
            }
        });
    _w.key = _key;
    _w.vmin = _min;
    _w.vmax = _max;
    _w.vstep = _step;
    _w.on_change = _on_change;
    return _w;
}

/// @desc Pestañas: izquierda/derecha (o Q/E, LB/RB desde cualquier fila: on_tab de la pantalla) cambian de pestaña,
///       con vuelta. _names = claves de texto; _get() = pestaña actual; _set(t) = cambiarla.
function ui_tabs(_names, _get, _set) {
    var _w = ui_widget("tabs", "", function(_it, _nav, _rect) {
            var _n = array_length(_it.names);
            if (_nav.clicked) {   // tocó una pestaña: esa
                _it.set_tab(ui_tabs_index_at(_rect, _it.names, _nav.ptr_x));
                return;
            }
            var _d = (_nav.dx != 0) ? _nav.dx : (_nav.tab != 0 ? _nav.tab : (_nav.confirm ? 1 : 0));
            if (_d == 0) return;
            _it.set_tab((_it.get_tab() + _d + _n) mod _n);
        },
        function(_it, _rect, _focused, _sc, _st = "", _pr = false) { ui_draw_tabs(_it, _rect, _focused, _sc, _st); });
    _w.names = _names;
    _w.get_tab = _get;
    _w.set_tab = _set;
    return _w;
}

/// @desc Botón que hay que MANTENER (confirmar, o el dedo / mouse encima) UI_HOLD_FRAMES para que actúe (p. ej.
///       "Restaurar valores": que no se borre sin querer). Corre _act(menu) una sola vez por cada apretada.
function ui_hold_button(_label, _act) {
    var _w = ui_widget("hold", _label, function(_it, _nav, _rect) {
            var _over = point_in_rectangle(_nav.ptr_x, _nav.ptr_y, _rect[0], _rect[1], _rect[2], _rect[3]);
            // Se "arma" solo con una apretada NUEVA sobre él (no llegando con Enter / el dedo ya apretados).
            if (_nav.confirm || (_nav.ptr_pressed && _over)) _it.armed = true;
            var _held = _it.armed && (_nav.confirm_held || (_nav.ptr_held && _over));
            if (!_held) { _it.hold = 0; _it.fired = false; _it.armed = false; return; }
            _it.hold++;
            if (_it.hold >= UI_HOLD_FRAMES && !_it.fired) { _it.fired = true; _it.act(_nav.menu); ui_sfx("confirm"); }
        },
        function(_it, _rect, _focused, _sc, _st = "", _pr = false) {
            ui_draw_button_box(_rect, _focused, text(_it.label), _sc, _st, _pr, _it);
            if (!_focused) _it.hold = 0;   // el foco se fue: sin barra vieja
            var _k = min(1, _it.hold / UI_HOLD_FRAMES);   // barra de progreso abajo de la placa
            if (_k > 0) {
                var _h = max(2, round((_rect[3] - _rect[1]) * 0.12));
                draw_rectangle_colour(_rect[0], _rect[3] - _h, _rect[0] + (_rect[2] - _rect[0]) * _k, _rect[3],
                                      TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
            }
        });
    _w.act = _act;
    _w.hold = 0;
    _w.fired = false;
    _w.armed = false;
    return _w;
}

/// @desc Geometría de las pestañas en placas (la comparten el dibujo y el toque): separación y, para cada una,
///       x y ancho. El ancho va según el largo del nombre, así todas entran con la MISMA letra ("Estadísticas" ya
///       no sale diminuta al lado de "Logros").
function ui_tabs_geom(_rect, _names) {
    var _n = array_length(_names);
    var _g = round((_rect[3] - _rect[1]) * 0.15);
    var _avail = (_rect[2] - _rect[0]) - _g * (_n - 1);
    draw_set_font(fnt_body);
    var _pad = string_width("MM"), _tw = array_create(_n, 0), _sum = 0;
    for (var i = 0; i < _n; i++) { _tw[i] = string_width(text(_names[i])) + _pad; _sum += _tw[i]; }
    var _xs = array_create(_n, 0), _ws = array_create(_n, 0), _x = _rect[0];
    for (var i = 0; i < _n; i++) { _ws[i] = _avail * _tw[i] / max(1, _sum); _xs[i] = _x; _x += _ws[i] + _g; }
    return { gap: _g, xs: _xs, ws: _ws };
}

/// @desc Qué pestaña está debajo de _x (la más cercana si cae en una separación).
function ui_tabs_index_at(_rect, _names, _x) {
    var _ge = ui_tabs_geom(_rect, _names);
    var _n = array_length(_names);
    for (var i = 0; i < _n - 1; i++) if (_x < _ge.xs[i] + _ge.ws[i] + _ge.gap / 2) return i;
    return _n - 1;
}

/// @desc Dibuja las pestañas: en placas, una placa por pestaña (la actual amarilla); en el menú de la tele, una fila
///       "< PESTAÑA >" con la posición.
function ui_draw_tabs(_it, _rect, _focused, _sc, _st) {
    var _n = array_length(_it.names), _cur = _it.get_tab();
    if (_st == "osd" || _st == "") {
        ui_draw_button_box(_rect, _focused, "<  " + tv_upper(text(_it.names[_cur])) + "  >   (" + string(_cur + 1) + "/" + string(_n) + ")", _sc, _st);
        return;
    }
    var _ge = ui_tabs_geom(_rect, _it.names);
    for (var i = 0; i < _n; i++) {
        var _x = _ge.xs[i];
        ui_draw_plate([_x, _rect[1], _x + _ge.ws[i], _rect[3]], _focused && i == _cur, text(_it.names[i]), _sc, false,
                      { primary: i == _cur });
    }
}

/// @desc Un botón, estilo "placa de noticiero" (elegido por el usuario: mezcla de texto limpio y placas del canal):
///       - sin foco: solo el texto con sombra (se ve la ciudad detrás). Con táctil, además una placa oscura
///         semitransparente que marca dónde tocar (el área de toque mide igual, como mínimo UI_TOUCH_MIN_MM);
///       - con foco: placa amarilla del zócalo con el borde naranja del canal, corrida a un lado, y flechas ▶ ◀.
function ui_draw_button_box(_rect, _focused, _label, _sc, _style = "", _pressed = false, _it = undefined) {
    if (_style == "osd") { ui_osd_row(_rect, _focused, _label, _sc); return; }
    if (_style == "plate") { ui_draw_plate(_rect, _focused, _label, _sc, _pressed, _it ?? {}); return; }
    if (_style == "plate_lobby") {   // en el lobby del celular, la etiqueta corta si la hay ("Crear LAN")
        var _o = _it ?? {};
        var _short = _o[$ "short"];
        ui_draw_plate(_rect, _focused, (_short != undefined) ? text(_short) : _label, _sc, _pressed, _it ?? {});
        return;
    }
    if (_style == "round") {   // también la corta ("Tienda"): debajo de un redondo hay poco ancho
        var _ro = _it ?? {};
        var _sr = _ro[$ "short"];
        ui_draw_round(_rect, _focused, _pressed, _it ?? {}, (_sr != undefined) ? text(_sr) : _label);
        return;
    }
    var _x1 = _rect[0], _y1 = _rect[1], _x2 = _rect[2], _y2 = _rect[3];
    var _cy = (_y1 + _y2) / 2;
    var _b = max(2, round((_y2 - _y1) * UI_PLATE_EDGE));   // borde naranja y corrimiento, según el alto
    draw_set_font(fnt_body);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    var _fit = (_x2 - _x1) * 0.8;   // con letra grande, que no se salga del botón
    if (string_width(_label) * _sc > _fit) _sc = ui_int_scale(_fit / max(1, string_width(_label)));
    if (_focused) {
        var _dx = _b;   // la elegida se corre un poco, como una placa que entra al aire
        draw_rectangle_colour(_x1 + _dx, _y1, _x2 + _dx, _y2, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, false);
        draw_rectangle_colour(_x1 + _dx, _y1, _x1 + _dx + _b, _y2, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
        var _tw = string_width(_label) * _sc;
        var _cx = (_x1 + _x2) / 2 + _dx;
        var _a = (_y2 - _y1) * 0.22;   // tamaño de las flechas
        var _g = _a * (1.2 + 0.35 * (1 + dsin(current_time * UI_FOCUS_BOB)));   // las flechas van y vienen
        draw_triangle_colour(_cx - _tw / 2 - _g - _a, _cy - _a, _cx - _tw / 2 - _g - _a, _cy + _a, _cx - _tw / 2 - _g, _cy,
                             TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
        draw_triangle_colour(_cx + _tw / 2 + _g + _a, _cy - _a, _cx + _tw / 2 + _g + _a, _cy + _a, _cx + _tw / 2 + _g, _cy,
                             TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
        draw_text_transformed_colour(floor(_cx), floor(_cy), _label, _sc, _sc, 0, c_black, c_black, c_black, c_black, 1);
    } else {
        if (touch_enabled()) {
            draw_set_alpha(UI_PLATE_TOUCH_ALPHA);
            draw_rectangle_colour(_x1, _y1, _x2, _y2, c_black, c_black, c_black, c_black, false);
            draw_set_alpha(1);
        }
        var _cx = (_x1 + _x2) / 2;
        var _o = max(1, _sc);
        draw_text_transformed_colour(floor(_cx) + _o, floor(_cy) + _o, _label, _sc, _sc, 0, c_black, c_black, c_black, c_black, 1);
        draw_text_transformed_colour(floor(_cx), floor(_cy), _label, _sc, _sc, 0, UI_BTN_TEXT, UI_BTN_TEXT, UI_BTN_TEXT, UI_BTN_TEXT, 1);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

/// @desc Placa del celular (layout "C" elegido por el usuario, con ideas de la investigación de menús en celular):
///       placa gruesa con borde y sombra sólida (se lee como botón), ícono + texto; la principal amarilla con el borde
///       naranja del canal; apretada se hunde (baja lo que mide la sombra). El foco de teclado / mando, un contorno.
function ui_draw_plate(_rect, _focused, _label, _sc, _pressed, _it) {
    var _x1 = _rect[0], _x2 = _rect[2];
    var _h = _rect[3] - _rect[1];
    var _b = max(2, round(_h * UI_PLATE_BORDER));
    var _d = max(3, round(_h * UI_PLATE_SHADOW));
    var _y1 = _rect[1] + (_pressed ? _d : 0), _y2 = _y1 + _h;
    var _primary = _it[$ "primary"] ?? false;
    var _fill = _primary ? TV_COL_TICKER : UI_PLATE_FILL;
    if (!_pressed) draw_rectangle_colour(_x1, _y1 + _d, _x2, _y2 + _d, UI_PLATE_INK, UI_PLATE_INK, UI_PLATE_INK, UI_PLATE_INK, false);
    draw_rectangle_colour(_x1, _y1, _x2, _y2, UI_PLATE_INK, UI_PLATE_INK, UI_PLATE_INK, UI_PLATE_INK, false);
    draw_rectangle_colour(_x1 + _b, _y1 + _b, _x2 - _b, _y2 - _b, _fill, _fill, _fill, _fill, false);
    if (_primary) draw_rectangle_colour(_x1 + _b, _y1 + _b, _x1 + 3 * _b, _y2 - _b, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
    if (_focused && !_pressed) {   // foco con teclado / mando (con el dedo no hace falta, pero no molesta)
        var _fc = merge_colour(_primary ? c_white : TV_COL_TICKER, c_white, 0.5 + 0.5 * dsin(current_time * UI_FOCUS_BOB));   // late
        for (var k = 0; k < _b; k++) draw_rectangle_colour(_x1 - _b + k, _y1 - _b + k, _x2 + _b - k, _y2 + _b - k, _fc, _fc, _fc, _fc, true);
    }
    // Ícono + texto, centrados juntos.
    var _txt = _primary ? c_black : c_white;
    var _icon = _it[$ "icon"] ?? -1;
    var _is = max(2, round(_h * UI_PLATE_ICON / sprite_get_width(spr_ui_icons)));   // escala entera, nunca diminuto
    var _iw = (_icon >= 0) ? sprite_get_width(spr_ui_icons) * _is : 0;
    var _g = (_icon >= 0) ? round(_h * 0.18) : 0;
    draw_set_font(fnt_body);
    if (_primary) _sc = max(_sc, floor(_h / (string_height("M") * 1.6)));   // la placa principal (JUGAR) con letra más grande
    var _room = (_x2 - _x1) - 6 * _b - _iw - _g;   // con letra grande, que no se salga de la placa (pestañas)
    if (string_width(_label) * _sc > _room) _sc = ui_int_scale(_room / max(1, string_width(_label)));
    var _lw = string_width(_label) * _sc;
    var _sx = (_x1 + _x2) / 2 - (_iw + _g + _lw) / 2;
    var _cy = (_y1 + _y2) / 2;
    if (_icon >= 0) draw_sprite_ext(spr_ui_icons, _icon, _sx + _iw / 2, _cy, _is, _is, 0, _primary ? UI_PLATE_INK : TV_COL_TICKER, 1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);
    draw_text_transformed_colour(floor(_sx + _iw + _g), floor(_cy), _label, _sc, _sc, 0, _txt, _txt, _txt, _txt, 1);
    draw_set_valign(fa_top);
}

/// @desc Botón redondo de solo ícono (lobby del celular: Opciones, Créditos). Misma placa: borde, sombra, se hunde.
function ui_draw_round(_rect, _focused, _pressed, _it, _label = "") {
    var _d = _rect[2] - _rect[0];
    var _r = _d / 2;
    var _sh = max(3, round(_d * UI_PLATE_SHADOW));
    var _b = max(2, round(_d * UI_PLATE_BORDER));
    var _cx = (_rect[0] + _rect[2]) / 2, _cy = (_rect[1] + _rect[3]) / 2 + (_pressed ? _sh : 0);
    if (!_pressed) draw_circle_colour(_cx, _cy + _sh, _r, UI_PLATE_INK, UI_PLATE_INK, false);
    draw_circle_colour(_cx, _cy, _r, UI_PLATE_INK, UI_PLATE_INK, false);
    draw_circle_colour(_cx, _cy, _r - _b, UI_PLATE_FILL, UI_PLATE_FILL, false);
    if (_focused && !_pressed) {
        for (var k = 0; k < _b; k++) draw_circle_colour(_cx, _cy, _r + _b - k, TV_COL_TICKER, TV_COL_TICKER, true);
    }
    var _icon = _it[$ "icon"] ?? -1;
    if (_icon >= 0) {
        var _is = max(2, round(_d * 0.45 / sprite_get_width(spr_ui_icons)));
        draw_sprite_ext(spr_ui_icons, _icon, _cx, _cy, _is, _is, 0, TV_COL_TICKER, 1);
    }
    if (_label != "") {   // el nombre debajo (más fácil de entender que el ícono solo)
        draw_set_font(fnt_body);
        // DECISIÓN: el nombre no pasa del ancho del redondo (+ un poco): con letra grande se pisaban entre vecinos.
        var _sc = min(ui_scale(), max(1, floor(_d * UI_ROUND_LABEL_W / max(1, string_width(_label)) * 2) / 2));
        draw_set_halign(fa_center);
        draw_set_valign(fa_top);
        var _ty = _rect[3] + _sh + 2 * _b;
        draw_text_transformed_colour(_cx + _sc, _ty + _sc, _label, _sc, _sc, 0, c_black, c_black, c_black, c_black, 1);
        draw_text_transformed_colour(_cx, _ty, _label, _sc, _sc, 0, c_white, c_white, c_white, c_white, 1);
        draw_set_halign(fa_left);
    }
}
