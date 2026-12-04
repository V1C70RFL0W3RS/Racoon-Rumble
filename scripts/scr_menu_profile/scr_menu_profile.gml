/// @file scr_menu_profile
/// PANTALLA DE PERFIL del jugador 1 (plan_perfiles.md §6.8) y elegir perfil, como datos para el motor (scr_ui_menu).
/// Botones en una columna a la derecha; a la izquierda la pantalla dibuja lo de la pestaña elegida:
///   Resumen (look, nombre, título, contadores), Estadísticas, Logros (con progreso) y Gorros (la colección).
/// Como el resto de las pantallas: ninguna función usa variables de instancia; todas reciben el menú (_m).

/// @desc El perfil activo (el del jugador 1), o undefined.
function profile_active() {
    return profile_get(global.profiles.active);
}

/// @desc Índice de spr_hats del gorro guardado en el perfil (0 = sin gorro o uno que ya no existe).
function profile_hat_index(_profile) {
    return max(0, hat_index_of(_profile.hat));
}

/// @desc Texto del título de un perfil ("" si no eligió ninguno).
function profile_title_text(_profile) {
    return (_profile.title == "") ? "" : text("ach." + _profile.title + ".title");
}

// =============================================================================
// PANTALLA DE PERFIL
// =============================================================================

function menu_screen_profile() {
    var _s = { id: "profile", title: "profile.screen", tab: 0, hint_right: true, built: "", layout: "column", style: "plate", fit: true,
               tabs: ["profile.tab_summary", "profile.tab_stats", "profile.tab_ach", "profile.tab_hats"] };
    _s.on_tab = method({ s: _s }, function(_m, _d) { s.tab = (s.tab + _d + 4) mod 4; s.focus = 0; s.refresh(s); });
    // Resumen: columna de botones a la derecha. Estadísticas, Logros y Gorros: pestañas y Volver arriba a todo el
    // ancho, y el contenido en un panel ancho debajo (así la letra entra más grande, sobre todo en el celular).
    _s.area = method({ s: _s }, function() {
        var _safe = ui_safe_rect();
        var _w = _safe[2] - _safe[0], _h = _safe[3] - _safe[1];
        var _x1 = (s.tab == 0) ? _safe[0] + _w * menu_profile_col_x() : _safe[0] + _w * 0.06;
        return [_x1, _safe[1] + _h * UI_PROFILE_TOP, _safe[2] - _w * 0.03, _safe[1] + _h * UI_PROFILE_TOP];
    });
    // Se rearma si cambia la pestaña o el perfil (nombre, cantidad de perfiles...).
    _s.refresh = function(_sc) {
        var _p = profile_active();
        var _key = string(_sc.tab) + "|" + string(global.profiles.active) + "|" + string(profiles_count());
        if (_sc.built == _key) return;
        _sc.built = _key;
        var _items = [ui_tabs(_sc.tabs, method({ s: _sc }, function() { return s.tab; }),
                              method({ s: _sc }, function(_t) { s.tab = _t; s.focus = 0; s.refresh(s); }))];
        if (_sc.tab == 0) {
            if (_p != undefined) {
                array_push(_items, menu_profile_title_button());
                array_push(_items, ui_button("profile.change", function(_m) { ui_menu_push(_m, menu_screen_profile_pick()); }));
            }
            var _new = ui_button("profile.new", function(_m) { menu_profile_open_new(_m, 0); });
            _new.visible = function() { return profiles_count() < PROFILE_MAX; };
            array_push(_items, _new);
            if (_p != undefined) {
                array_push(_items, ui_button("profile.rename", function(_m) { menu_profile_open_rename(_m); }));
                // Borrar (también el último: la ficha queda "Sin perfil").
                array_push(_items, ui_hold_button("profile.delete", function(_m) {
                    profile_delete(global.profiles.active);
                    menu_profile_notice(_m, text("profile.deleted"));
                }));
            }
        }
        array_push(_items, ui_button("common.back", function(_m) { ui_menu_pop(_m); }, { icon: UI_ICON.BACK }));
        _sc.items = _items;
        // El foco se queda donde estaba; si ese botón ya no se ve (Borrar con un solo perfil), el de arriba.
        var _f = clamp(_sc[$ "focus"] ?? 0, 0, array_length(_items) - 1);
        while (_f > 0 && variable_struct_exists(_items[_f], "visible") && !_items[_f].visible()) _f--;
        _sc.focus = _f;
    };
    _s.custom_step = function(_m, _nav) {   // Logros: tocar una tarjeta muestra qué hay que hacer
        var _s2 = ui_menu_top(_m);
        if (_s2.tab == 2 && _nav.ptr_pressed && profile_active() != undefined) {
            var _i = menu_profile_ach_at(menu_profile_panel(_m, _s2), _nav.ptr_x, _nav.ptr_y);
            if (_i >= 0) { _s2.ach_sel = _i; ui_sfx("move"); }
        }
        return false;   // el resto lo maneja el motor
    };
    _s.draw_extra = function(_m) { menu_profile_draw(_m, ui_menu_top(_m)); };
    _s.refresh(_s);
    return _s;
}

/// @desc Botón "Título: < Rey del pisotón >": confirmar o derecha pasa al siguiente título conseguido, izquierda al
///       anterior. Se guarda al momento.
function menu_profile_title_button() {
    var _b = ui_button("profile.title", function(_m) { menu_profile_cycle_title(1); });
    _b.step = function(_it, _nav, _rect) {
        if (_nav.confirm) menu_profile_cycle_title(1);
        else if (_nav.dx != 0) menu_profile_cycle_title(_nav.dx);
    };
    _b.draw = function(_it, _rect, _focused, _sc, _st = "", _pr = false) {
        var _p = profile_active();
        var _t = (_p == undefined || _p.title == "") ? text("profile.no_title") : profile_title_text(_p);
        ui_draw_button_box(_rect, _focused, text("profile.title_value", { titulo: _t }), _sc, _st, _pr, _it);
    };
    return _b;
}

function menu_profile_cycle_title(_dir) {
    var _p = profile_active();
    if (_p == undefined) return;
    _p.title = profile_title_cycle(_p, _p.title, _dir);
    profile_changed();
}

/// @desc Teclado para un perfil nuevo (con un nombre al azar). Al confirmar lo crea, lo deja activo y cierra el
///       teclado y _extra_pops pantallas más (desde la lista de perfiles, 1: así se vuelve a la ficha).
function menu_profile_open_new(_m, _extra_pops = 0) {
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: profile_random_name(), suggested: true,
        on_ok: method({ pops: _extra_pops + 1 }, function(_menu, _name) {
            var _err = profile_name_error(_name, -1, true);
            if (_err != "") return _err;
            profile_set_active(profile_create(_name));
            repeat (pops) ui_menu_pop(_menu);
            menu_profile_notice(_menu);   // "¡Ahora eres ZORRO!" en la ficha
            return "";
        }),
        on_cancel: function(_menu) { ui_menu_pop(_menu); } }));
}

/// @desc Teclado para renombrar el perfil activo (trae su nombre).
function menu_profile_open_rename(_m) {
    var _p = profile_active();
    if (_p == undefined) return;
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.rename", value: _p.name, except_id: _p.id, suggested: true,
        on_ok: function(_menu, _name) {
            var _err = profile_name_error(_name, global.profiles.active);
            if (_err != "") return _err;
            profile_rename(global.profiles.active, _name);
            ui_menu_pop(_menu);
            return "";
        },
        on_cancel: function(_menu) { ui_menu_pop(_menu); } }));
}

/// @desc Si la pantalla de arriba es la ficha, muestra unos segundos un aviso: _text, o "¡Ahora eres NOMBRE!" (al
///       cambiar o crear perfil).
function menu_profile_notice(_m, _text = undefined) {
    var _s = ui_menu_top(_m);
    var _p = profile_active();
    if (_s == undefined || _s[$ "id"] != "profile" || (_text == undefined && _p == undefined)) return;
    _s.notice = _text ?? text("profile.now", { nombre: _p.name });
    _s.notice_until = current_time + PROFILE_NOTICE_MS;
}

// =============================================================================
// ELEGIR PERFIL
// =============================================================================

/// @desc Un botón por perfil (el foco arranca en el activo) + Nuevo + Volver. Elegir uno lo deja activo y vuelve.
function menu_screen_profile_pick() {
    var _items = [];
    var _focus = 0;
    var _list = global.profiles.list;
    for (var i = 0; i < array_length(_list); i++) {
        if (_list[i].id == global.profiles.active) _focus = i;
        array_push(_items, ui_button(_list[i].name, method({ id: _list[i].id }, function(_m) {
            profile_set_active(id);
            ui_menu_pop(_m);
            menu_profile_notice(_m);   // vuelve a la ficha y avisa: "¡Ahora eres VICTOR!"
        }), { raw: true }));
    }
    var _new = ui_button("profile.new", function(_m) { menu_profile_open_new(_m, 1); });
    _new.visible = function() { return profiles_count() < PROFILE_MAX; };
    array_push(_items, _new);
    array_push(_items, ui_button("common.back", function(_m) { ui_menu_pop(_m); }, { icon: UI_ICON.BACK }));
    return { id: "profile_pick", title: "profile.change", items: _items, focus: _focus, cols: 2,
             layout: function() { return touch_enabled() ? "grid" : "plates"; } };   // con hasta 8 perfiles: que entre
}

// =============================================================================
// DIBUJO (izquierda de la pantalla de Perfil)
// =============================================================================

/// @desc Panel izquierdo: [x1, y1, x2, y2] en la GUI.
function menu_profile_panel(_m = undefined, _s = undefined) {
    var _safe = ui_safe_rect();
    var _w = _safe[2] - _safe[0], _h = _safe[3] - _safe[1];
    var _bottom = _safe[1] + _h * UI_PLATES_BOTTOM;
    if (_s != undefined && _s.tab != 0) {   // a todo el ancho, debajo de las pestañas y Volver
        var _rs = ui_menu_rects(_m, _s), _y = _safe[1] + _h * UI_PROFILE_TOP;
        for (var i = 0; i < array_length(_rs); i++) _y = max(_y, _rs[i][3]);
        return [_safe[0] + _w * 0.06, _y + UI_PANEL_PAD * ui_scale() * 3, _safe[2] - _w * 0.03, _bottom];
    }
    return [_safe[0] + _w * 0.06, _safe[1] + _h * UI_PROFILE_TOP, _safe[0] + _w * (menu_profile_col_x() - 0.03), _bottom];
}

/// @desc Dónde empieza la columna de botones del Resumen (fracción del ancho): en el celular, más ancha para que las
///       pestañas y "Título" se lean.
function menu_profile_col_x() {
    return touch_enabled() ? UI_PROFILE_COL_X_TOUCH : UI_PROFILE_COL_X;
}

function menu_profile_draw(_m, _s) {
    var _p = profile_active();
    if ((_s[$ "notice"] ?? "") != "" && current_time < (_s[$ "notice_until"] ?? 0)) ui_draw_body(_s.notice, UI_PROFILE_NOTICE_Y, TV_COL_GOLD);
    if (_p == undefined) { menu_profile_draw_none(menu_profile_panel()); return; }
    var _r = menu_profile_panel(_m, _s);
    ui_draw_panel(_r[0], _r[1], _r[2], _r[3]);
    switch (_s.tab) {
        case 0: menu_profile_draw_summary(_p, _r); break;
        case 1: menu_profile_draw_lines(menu_profile_stat_lines(_p), _r); break;
        case 2: menu_profile_draw_achievements(_p, _r, _s[$ "ach_sel"] ?? -1); break;
        case 3: menu_profile_draw_hats(_p, _r); break;
    }
}

/// @desc Texto a la izquierda con sombra (escala de la interfaz).
function menu_profile_text(_x, _y, _str, _col, _font = fnt_body, _mult = 1, _maxw = -1) {
    draw_set_font(_font);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _sc = ui_scale() * _mult;
    if (_maxw > 0) _sc = min(_sc, _maxw / max(1, string_width(_str)));   // texto largo (nombre): se achica para entrar
    draw_text_transformed_colour(_x + 2, _y + 2, _str, _sc, _sc, 0, c_black, c_black, c_black, c_black, 0.7);
    draw_text_transformed_colour(_x, _y, _str, _sc, _sc, 0, _col, _col, _col, _col, 1);
    return string_height("M") * _sc;
}

/// @desc Ficha SIN PERFIL: el mapache gris sin gorro, "Sin perfil" y qué se pierde jugando así.
function menu_profile_draw_none(_r) {
    var _h = _r[3] - _r[1];
    var _s = max(1, floor(_h * 0.55 / sprite_get_height(spr_player_run)));
    var _rx = _r[0] + sprite_get_width(spr_player_run) * _s * 0.6;
    racoon_draw_look(0, 0, _rx, _r[1] + _h * 0.7, _s, 0);
    var _tx = _rx + sprite_get_width(spr_player_run) * _s * 0.7, _y = _r[1] + _h * 0.1;
    _y += menu_profile_text(_tx, _y, text("profile.none"), c_ltgray, fnt_title, 1.25) * 1.5;
    var _hint = text("profile.none_hint");
    draw_set_font(fnt_body);
    var _k = min(1, text_fit_scale(string_width(_hint), 1, 1, _r[2] - _tx, 1, ui_scale()) / ui_scale());   // que no pise los botones
    menu_profile_text(_tx, _y, _hint, c_white, fnt_body, _k);
}

function menu_profile_draw_summary(_p, _r) {
    var _h = _r[3] - _r[1];
    var _s = max(1, floor(_h * 0.55 / sprite_get_height(spr_player_run)));
    var _rx = _r[0] + sprite_get_width(spr_player_run) * _s * 0.6;
    var _ry = _r[1] + _h * 0.7;
    racoon_draw_look(_p.color, profile_hat_index(_p), _rx, _ry, _s, (global.tv.frame div 90) mod 2);
    var _tx = _rx + sprite_get_width(spr_player_run) * _s * 0.7, _y = _r[1] + _h * 0.1;
    var _mw = _r[2] - _tx;   // lo que queda del panel a la derecha del mapache
    // DECISIÓN: con letra grande (celular) las 6 líneas no entraban de alto: se achican a medios pasos hasta entrar.
    draw_set_font(fnt_title); var _need = string_height("M") * 1.25 * 1.3;
    draw_set_font(fnt_body);  _need = (_need + string_height("M") * (1.6 + 4 * 1.25)) * ui_scale();
    var _k = min(1, max(1, floor(ui_scale() * (_r[3] - _y) * 0.95 / _need * 2) / 2) / ui_scale());
    _y += menu_profile_text(_tx, _y, _p.name, TV_COL_GOLD, fnt_title, 1.25 * _k, _mw) * 1.3;
    var _t = profile_title_text(_p);
    if (_t != "") _y += menu_profile_text(_tx, _y, text("profile.title_quoted", { titulo: _t }), c_white, fnt_body, _k, _mw) * 1.6;
    else _y += menu_profile_text(_tx, _y, " ", c_white, fnt_body, _k) * 1.6;
    var _tally = [
        text("profile.coins",    { n: _p.coins }),
        text("profile.trophies", { n: _p.trophies }),
        text("profile.hats",     { n: array_length(_p.hats), total: hat_count() - 1 }),
        text("profile.achs",     { n: array_length(_p.achievements), total: array_length(global.achievements) }),
    ];
    for (var i = 0; i < array_length(_tally); i++) _y += menu_profile_text(_tx, _y, _tally[i], c_white, fnt_body, _k, _mw) * 1.25;
}

/// @desc Líneas de la pestaña Estadísticas: [[texto, color], ...].
function menu_profile_stat_lines(_p) {
    static _keys = ["matches", "wins", "round_wins", "kills", "deaths", "stomps", "crushes", "multi_kills", "ragdolls",
                    "fake_wins", "falls", "self_kills", "coins_earned"];
    var _out = [];
    for (var i = 0; i < array_length(_keys); i++) {
        array_push(_out, [text("profile.stat." + _keys[i], { n: profile_stat(_p, _keys[i]) }), c_white]);
    }
    var _enemy = profile_worst_enemy(_p);
    array_push(_out, [text("profile.enemy", { nombre: (_enemy == "") ? text("profile.nobody") : _enemy }), TV_COL_GOLD]);
    return _out;
}

/// @desc Líneas dentro de _r: en una columna, o en dos si así se leen más grandes; la letra se achica hasta que
///       entren (nunca se salen del panel ni pisan los botones).
function menu_profile_draw_lines(_lines, _r) {
    draw_set_font(fnt_body);
    var _n = array_length(_lines);
    var _lh = string_height("M") * 1.25;
    var _maxw = 0;
    for (var i = 0; i < _n; i++) _maxw = max(_maxw, string_width(_lines[i][0]));
    var _w = _r[2] - _r[0], _h = _r[3] - _r[1];
    var _best = 0, _cols = 1;   // en 1, 2 o 3 columnas: la que deje la letra más grande
    for (var c = 1; c <= 3; c++) {
        var _sc0 = text_fit_scale(_maxw, ceil(_n / c), _lh, _w / c - 8 * ui_scale(), _h, ui_scale());
        if (_sc0 > _best + 0.01) { _best = _sc0; _cols = c; }
    }
    var _sc = ui_text_scale(_best);
    var _per_col = ceil(_n / _cols);
    for (var i = 0; i < _n; i++) {
        menu_profile_text(_r[0] + (i div _per_col) * (_w / _cols), _r[1] + (i mod _per_col) * _lh * _sc,
                          _lines[i][0], _lines[i][1], fnt_body, _sc / ui_scale());
    }
}

/// @desc Dónde va cada tarjeta de logro dentro de _r (lo usan el dibujo y el toque): columnas, filas, tamaño, letra.
///       compact (celular, si así la letra sale más grande): la tarjeta lleva solo nombre y progreso, y la descripción
///       del logro tocado va en un renglón abajo del panel.
function menu_profile_ach_geom(_r) {
    var _n = array_length(global.achievements);
    draw_set_font(fnt_body);
    var _lh = string_height("M"), _gap = (touch_enabled() ? 3 : 6) * ui_scale();   // celular: tarjetas más juntas, letra más grande
    var _mw_full = 0, _mw_short = 0;
    for (var i = 0; i < _n; i++) {
        var _a = global.achievements[i];
        var _num = "   " + string(_a.goal) + " / " + string(_a.goal);
        _mw_full = max(_mw_full, string_width("* " + text("ach." + _a.id + ".name")), string_width(text("ach." + _a.id + ".desc") + _num));
        _mw_short = max(_mw_short, string_width("* " + text("ach." + _a.id + ".name") + _num));
    }
    var _g = { n: _n, gap: _gap, lh: _lh, compact: false, sc: 0, cols: 2, desc_h: 0 };
    for (var k = 0; k < 2; k++) {   // k = 0: tarjeta completa (2,7 renglones); k = 1: compacta (1,5) + renglón abajo
        if (k == 1 && !touch_enabled()) break;
        var _lines = (k == 0) ? 2.7 : 1.2, _mw = (k == 0) ? _mw_full : _mw_short;
        for (var c = 2; c <= 3; c++) {
            var _rows = ceil(_n / c);
            var _hh = (_r[3] - _r[1]) - ((k == 1) ? _lh * ui_scale() * 1.2 : 0);
            var _cw0 = ((_r[2] - _r[0]) - _gap * (c - 1)) / c;
            var _ch0 = (_hh - _gap * (_rows - 1)) / _rows;
            var _s0 = ui_text_scale(text_fit_scale(_mw, _lines, _lh, _cw0 - 12 * ui_scale(), _ch0, ui_scale()));
            if (_s0 > _g.sc) { _g.sc = _s0; _g.cols = c; _g.compact = (k == 1); _g.lines = _lines; }
        }
    }
    _g.rows = ceil(_n / _g.cols);
    _g.desc_h = _g.compact ? _lh * ui_scale() * 1.2 : 0;
    _g.cw = ((_r[2] - _r[0]) - _gap * (_g.cols - 1)) / _g.cols;
    _g.ch = ((_r[3] - _r[1]) - _g.desc_h - _gap * (_g.rows - 1)) / _g.rows;
    return _g;
}

/// @desc Qué tarjeta de logro está debajo de (_x, _y), o -1.
function menu_profile_ach_at(_r, _x, _y) {
    var _g = menu_profile_ach_geom(_r);
    for (var i = 0; i < _g.n; i++) {
        var _x1 = _r[0] + (i mod _g.cols) * (_g.cw + _g.gap), _y1 = _r[1] + (i div _g.cols) * (_g.ch + _g.gap);
        if (point_in_rectangle(_x, _y, _x1, _y1, _x1 + _g.cw, _y1 + _g.ch)) return i;
    }
    return -1;
}

/// @desc Logros como tarjetas: nombre, qué hay que hacer con el progreso ("3 / 10") y una barra fina; dorada con *
///       si ya está. _sel = el tocado (en modo compacto, su descripción va abajo).
function menu_profile_draw_achievements(_p, _r, _sel = -1) {
    var _n = array_length(global.achievements);
    if (_n == 0) return;
    var _g = menu_profile_ach_geom(_r);
    var _sc = _g.sc, _lh = _g.lh, _cw = _g.cw, _ch = _g.ch, _gap = _g.gap, _cols = _g.cols;
    for (var i = 0; i < _n; i++) {
        var _a = global.achievements[i];
        var _done = achievement_done(_p, _a.id);
        var _prog = clamp(achievement_progress(_p, _a) / max(1, _a.goal), 0, 1);
        var _x1 = _r[0] + (i mod _cols) * (_cw + _gap), _y1 = _r[1] + (i div _cols) * (_ch + _gap);
        var _x2 = _x1 + _cw, _y2 = _y1 + _ch;
        var _edge = (i == _sel) ? TV_COL_TICKER : (_done ? TV_COL_GOLD : c_dkgray);
        draw_set_alpha(0.85);
        var _rr = UI_PANEL_ROUND * ui_scale();
        ui_rrect(_x1, _y1, _x2, _y2, _rr, UI_PLATE_INK);
        draw_set_alpha(1);
        ui_rrect(_x1, _y1, _x2, _y2, _rr, _edge, true);
        if (_done) draw_rectangle_colour(_x1 + 1, _y1 + 1, _x1 + 3 * ui_scale(), _y2 - 1, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, false);
        var _tx = _x1 + 6 * ui_scale(), _ty = _y1 + (_ch - _g.lines * _lh * _sc) / 2;
        var _num = string(min(achievement_progress(_p, _a), _a.goal)) + " / " + string(_a.goal);
        var _name = (_done ? "* " : "") + text("ach." + _a.id + ".name");
        if (_g.compact) {
            _ty += menu_profile_text(_tx, _ty, _name + "   " + _num, _done ? TV_COL_GOLD : c_white, fnt_body, _sc / ui_scale()) * 1.05;
        } else {
            _ty += menu_profile_text(_tx, _ty, _name, _done ? TV_COL_GOLD : c_white, fnt_body, _sc / ui_scale());
            _ty += menu_profile_text(_tx, _ty, text("ach." + _a.id + ".desc") + "   " + _num, c_ltgray, fnt_body, _sc / ui_scale()) * 1.1;
        }
        // Barra fina de progreso.
        var _bw = _x2 - _tx - 6 * ui_scale(), _bh = max(2, round(_lh * _sc * (_g.compact ? 0.18 : 0.3)));
        var _fc = _done ? TV_COL_GOLD : TV_COL_TICKER;
        draw_rectangle_colour(_tx, _ty, _tx + _bw, _ty + _bh, c_black, c_black, c_black, c_black, false);
        if (_prog > 0) draw_rectangle_colour(_tx, _ty, _tx + _bw * _prog, _ty + _bh, _fc, _fc, _fc, _fc, false);
    }
    if (_g.compact) {   // la descripción del tocado (o cómo verla)
        var _str = (_sel >= 0 && _sel < _n) ? text("ach." + global.achievements[_sel].id + ".name") + ": " + text("ach." + global.achievements[_sel].id + ".desc")
                                            : text("profile.ach_tap");
        menu_profile_text(_r[0], _r[3] - _g.desc_h, _str, (_sel >= 0) ? TV_COL_GOLD : c_ltgray, fnt_body, 1, _r[2] - _r[0]);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

/// @desc La colección: los que tiene a color, los que no en silueta con "?", el puesto con un marco dorado.
function menu_profile_draw_hats(_p, _r) {
    var _n = hat_count() - 1;
    var _cols = 6;
    var _cell = floor(min((_r[2] - _r[0]) / _cols, (_r[3] - _r[1]) / ceil(_n / _cols)));
    var _s = max(1, floor(_cell * 0.7 / sprite_get_width(spr_hats)));
    var _worn = profile_hat_index(_p);
    draw_set_font(fnt_body);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    for (var i = 0; i < _n; i++) {
        var _hat = i + 1;
        var _x = _r[0] + (i mod _cols) * _cell, _y = _r[1] + (i div _cols) * _cell;
        var _cx = _x + _cell / 2;
        var _by = _y + _cell * 0.5 + sprite_get_height(spr_hats) * _s / 2;   // el gorro se apoya abajo (origen 8,15)
        var _has = array_contains(_p.hats, hat_id(_hat));
        draw_rectangle_colour(_x + 2, _y + 2, _x + _cell - 2, _y + _cell - 2, UI_PLATE_FILL, UI_PLATE_FILL, UI_PLATE_FILL, UI_PLATE_FILL, false);
        if (_hat == _worn) draw_rectangle_colour(_x + 2, _y + 2, _x + _cell - 2, _y + _cell - 2, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, true);
        draw_sprite_ext(spr_hats, _hat, _cx, _by, _s, _s, 0, _has ? c_white : c_black, _has ? 1 : 0.55);
        if (!_has) draw_text_transformed_colour(_cx, _y + _cell / 2, "?", ui_scale(), ui_scale(), 0, c_white, c_white, c_white, c_white, 1);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

// =============================================================================
// PLAQUITA DEL JUGADOR 1 (menú principal): zócalo de noticiero con nombre, título, monedas y trofeos.
// En PC arriba a la izquierda (debajo de TC15); en el celular arriba, sobre el mapache.
// =============================================================================

/// @desc Las dos líneas de la plaquita: [nombre, "título · Monedas · Trofeos"].
function menu_profile_plaque_lines(_p) {
    var _t = profile_title_text(_p);
    return [_p.name, (_t == "") ? "" : _t + "   "];   // monedas y trofeos van con íconos (ui_stats_draw)
}

/// @desc Rectángulo de la plaquita en la GUI (para dibujarla y para tocarla).
function menu_profile_plaque_rect() {
    var _p = profile_active();
    if (_p == undefined) return [0, 0, 0, 0];
    var _g = menu_profile_plaque_geom(_p);
    return [_g.x, _g.y, _g.x + _g.w, _g.y + _g.h];
}

/// @desc Medidas de la plaquita: { x, y, w, h, sc (escala del texto), pad, bar }. Ancho máximo: el de las placas LAN
///       del celular / UI_PLAQUE_W_PC en PC; si el texto no entra, se achica.
function menu_profile_plaque_geom(_p) {
    if (!touch_enabled()) return menu_profile_card_geom(_p);
    var _l = menu_profile_plaque_lines(_p);
    var _safe = ui_safe_rect();
    var _sw = _safe[2] - _safe[0], _sh = _safe[3] - _safe[1];
    var _maxw = _sw * (touch_enabled() ? UI_LOBBY_BTN_W : UI_PLAQUE_W_PC);
    var _pad = round(min(8 * ui_scale(), _sh * 0.012)), _bar = max(2, round(_pad * 0.75));
    draw_set_font(fnt_title);
    var _w1 = string_width(_l[0]), _h1 = string_height("M");
    draw_set_font(fnt_body);
    var _w2 = string_width(_l[1]) + ui_stats_width(_p, 1), _h2 = string_height("M");
    var _sc = text_fit_scale(max(_w1, _w2), 1, 1, _maxw - _pad * 2 - _bar, 1, ui_scale());
    var _w = max(_w1, _w2) * _sc + _pad * 2 + _bar, _h = (_h1 + _h2) * _sc + _pad * 2;
    var _x = _safe[0] + _sw * (touch_enabled() ? UI_LOBBY_MARGIN * 1.6 : UI_PLAQUE_X);
    var _y = _safe[1] + _sh * (touch_enabled() ? UI_PLAQUE_Y_PHONE : UI_PLAQUE_Y);
    return { x: _x, y: _y, w: _w, h: _h, sc: _sc, pad: _pad, bar: _bar };
}

function menu_profile_plaque_draw() {
    var _p = profile_active();
    if (_p == undefined) return;
    var _g = menu_profile_plaque_geom(_p);
    if (!touch_enabled()) { menu_profile_card_draw(_p, _g); return; }
    var _r = [_g.x, _g.y, _g.x + _g.w, _g.y + _g.h];
    var _l = menu_profile_plaque_lines(_p);
    var _sc = _g.sc, _pad = _g.pad, _bar = _g.bar;
    draw_rectangle_colour(_r[0] + 3, _r[1] + 3, _r[2] + 3, _r[3] + 3, c_black, c_black, c_black, c_black, false);   // sombra
    draw_rectangle_colour(_r[0], _r[1], _r[2], _r[3], UI_PLATE_INK, UI_PLATE_INK, UI_PLATE_INK, UI_PLATE_INK, false);
    draw_rectangle_colour(_r[0], _r[1], _r[0] + _bar, _r[3], TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, false);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_font(fnt_title);
    var _x = _r[0] + _bar + _pad, _y = _r[1] + _pad;
    draw_text_transformed_colour(_x, _y, _l[0], _sc, _sc, 0, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, 1);
    _y += string_height("M") * _sc;
    draw_set_font(fnt_body);
    draw_text_transformed_colour(_x, _y, _l[1], _sc, _sc, 0, c_white, c_white, c_white, c_white, 1);
    ui_stats_draw(_x + string_width(_l[1]) * _sc, _y, _p, _sc);
}

/// @desc PC: la ficha del jugador 1 a la izquierda de los botones, con su mapache (color y gorro) al lado de
///       nombre, título, monedas y trofeos. Escalas enteras (letra pixelada nítida); si no entra, baja un punto.
function menu_profile_card_lines(_p) {
    var _l = [_p.name];
    var _t = profile_title_text(_p);
    if (_t != "") array_push(_l, _t);
    array_push(_l, "");   // renglón de monedas y trofeos: íconos (ui_stats_draw)
    return _l;
}

function menu_profile_card_geom(_p) {
    var _l = menu_profile_card_lines(_p);
    var _safe = ui_safe_rect();
    var _sw = _safe[2] - _safe[0], _sh = _safe[3] - _safe[1];
    var _maxw = _sw * UI_PLAQUE_W_PC;
    var _sc = ui_scale(), _w = 0, _h = 0, _rs = 0, _pad = 0, _bar = 0, _rw = 0;
    while (true) {
        _pad = 6 * _sc; _bar = 2 * _sc;
        _rs = (_sc + 1) * 2;   // el mapache, bien visible
        _rw = sprite_get_width(spr_player_run) * _rs * 0.75;
        draw_set_font(fnt_title);
        var _tw = string_width(_l[0]) * _sc, _th = string_height("M") * _sc * 1.2;
        draw_set_font(fnt_body);
        for (var i = 1; i < array_length(_l); i++) { _tw = max(_tw, string_width(_l[i]) * _sc); _th += string_height("M") * _sc * 1.15; }
        _tw = max(_tw, ui_stats_width(_p, _sc));
        _w = _bar + _pad + _rw + _pad + _tw + _pad;
        _h = max(_th, sprite_get_height(spr_player_run) * _rs * 0.8) + _pad * 2;
        if (_w <= _maxw || _sc <= 1) break;
        _sc--;
    }
    // Aun en x1 no entra (nombre ancho, números enormes): la ficha no crece más; cada renglón se achica (fit).
    var _fit = _maxw - (_w - _tw);
    _w = min(_w, _maxw);
    return { x: _safe[0] + _sw * UI_PLAQUE_X, y: _safe[1] + _sh * UI_PLAQUE_Y, w: _w, h: _h,
             sc: _sc, pad: _pad, bar: _bar, rs: _rs, rw: _rw, fit: _fit };
}

function menu_profile_card_draw(_p, _g) {
    var _l = menu_profile_card_lines(_p);
    var _x1 = _g.x, _y1 = _g.y, _x2 = _g.x + _g.w, _y2 = _g.y + _g.h;
    var _sc = _g.sc;
    ui_draw_panel(_x1, _y1, _x2, _y2, 0);
    draw_rectangle_colour(_x1, _y1, _x1 + _g.bar, _y2, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, false);
    // El mapache del jugador, parado sobre el borde de abajo (parpadea entre dos cuadros como en la ficha).
    racoon_draw_look(_p.color, profile_hat_index(_p), _x1 + _g.bar + _g.pad + _g.rw / 2, _y2 - _g.pad, _g.rs,
                     (global.tv.frame div 90) mod 2);
    var _tx = _x1 + _g.bar + _g.pad * 2 + _g.rw;
    draw_set_font(fnt_title);
    var _th = string_height("M") * _sc * 1.2;
    draw_set_font(fnt_body);
    var _bh = string_height("M") * _sc;
    var _y = _y1 + (_g.h - (_th + _bh * (array_length(_l) - 1))) / 2;
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_font(fnt_title);
    var _ns = min(_sc, _g.fit / max(1, string_width(_l[0])));   // nombre largo: se achica para no salirse
    draw_text_transformed_colour(_tx + _sc, _y + _sc, _l[0], _ns, _ns, 0, c_black, c_black, c_black, c_black, 1);
    draw_text_transformed_colour(_tx, _y, _l[0], _ns, _ns, 0, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, 1);
    _y += _th;
    draw_set_font(fnt_body);
    for (var i = 1; i < array_length(_l); i++) {
        if (i == array_length(_l) - 1) { ui_stats_draw(_tx, _y, _p, min(_sc, _g.fit / max(1, ui_stats_width(_p, 1)))); break; }   // monedas y trofeos
        var _ls = min(_sc, _g.fit / max(1, string_width(_l[i])));
        draw_text_transformed_colour(_tx, _y, _l[i], _ls, _ls, 0, c_ltgray, c_ltgray, c_ltgray, c_ltgray, 1);   // el título
        _y += _bh * 1.15;
    }
}

/// @desc Monedas y trofeos con íconos (spr_ui_stat_icons: 0 moneda, 1 trofeo): "(o) 340   (T) 3".
///       Íconos a escala entera del alto de la letra; devuelve el ancho dibujado.
function ui_stats_draw(_x, _y, _p, _sc, _draw = true) {
    draw_set_font(fnt_body);
    var _h = string_height("M") * _sc;
    var _is = max(1, floor(_h / sprite_get_height(spr_ui_stat_icons)));
    var _iw = sprite_get_width(spr_ui_stat_icons) * _is, _gap = 3 * _sc;
    var _vals = [_p.coins, _p.trophies];
    var _cx = _x;
    for (var i = 0; i < 2; i++) {
        var _n = string(_vals[i]);
        if (_draw) {
            draw_sprite_ext(spr_ui_stat_icons, i, floor(_cx + _iw / 2), floor(_y + _h / 2), _is, _is, 0, c_white, 1);
            draw_set_halign(fa_left);
            draw_set_valign(fa_top);
            draw_text_transformed_colour(floor(_cx + _iw + _gap), floor(_y), _n, _sc, _sc, 0, c_white, c_white, c_white, c_white, 1);
        }
        _cx += _iw + _gap + string_width(_n) * _sc + ((i == 0) ? 10 * _sc : 0);
    }
    return _cx - _x;
}

function ui_stats_width(_p, _sc) {
    return ui_stats_draw(0, 0, _p, _sc, false);
}
