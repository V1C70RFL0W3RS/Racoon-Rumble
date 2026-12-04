/// @file scr_menu_screens
/// PANTALLAS del menú principal como DATOS (ADR-008): cada función devuelve el struct de una pantalla para el motor
/// (scr_ui_menu). Agregar una opción = una línea en items. Las acciones de red y los dibujos propios viven en
/// scr_menu_main. DECISIÓN: ninguna función de una pantalla usa variables de instancia; todas reciben el menú (_m)
/// como argumento (las acciones de los botones también: ui_button). Así funcionan sin importar a quién quedaron
/// ligadas y se pueden probar sin obj_menu_controller.

/// @desc Primera pantalla: jugar, LAN, opciones, créditos y salir (salir solo en PC: en Android, el botón atrás).
function menu_screen_main() {
    var _quit = ui_button("menu.quit", function(_m) { game_end(); }, { icon: UI_ICON.QUIT, corner: true });
    _quit.visible = window_is_desktop;
    return {
        id: "main",
        // En el lobby del celular el logo va arriba a la izquierda (lo dibuja draw_extra); en PC, centrado.
        title: function() { return touch_enabled() ? "" : "menu.title"; },
        // Elegido por el equipo: en PC la columna de placas (C); en el celular el "lobby" (A).
        layout: function() { return touch_enabled() ? "lobby" : "plates"; },
        items: [
            // Los jugadores se unen EN LA CASA (Espacio / A / tocar): no hay pantalla de unirse aparte.
            ui_button("menu.play",    function(_m) { net_close(); room_goto(rm_lobby); }, { icon: UI_ICON.PLAY, primary: true, short: "menu.play_short" }),
            ui_button("menu.host",    function(_m) {
                if (net_host_start()) room_goto(rm_lobby);   // la IP se ve arriba en la casa
                else ui_sfx("error");                        // el motivo queda en pantalla
            }, { icon: UI_ICON.HOST, short: "menu.host_short" }),
            ui_button("menu.join",    function(_m) { net_client_browse(); ui_menu_push(_m, menu_screen_browse()); }, { icon: UI_ICON.JOIN, short: "menu.join_short" }),
            ui_button("menu.profile", function(_m) { ui_menu_push(_m, menu_screen_profile()); }, { icon: UI_ICON.PROFILE, corner: true }),
            ui_button("menu.shop",    function(_m) { if (profile_active() != undefined) ui_menu_push(_m, menu_screen_shop()); }, { icon: UI_ICON.SHOP, corner: true, short: "menu.shop_short" }),
            ui_button("menu.options", function(_m) { ui_menu_push(_m, menu_screen_options()); }, { icon: UI_ICON.OPTIONS, half: true, corner: true }),
            ui_button("menu.credits", function(_m) { ui_menu_push(_m, menu_screen_credits()); }, { icon: UI_ICON.CREDITS, half: true, corner: true }),
            _quit,
        ],
        on_back: function(_m) { },   // en la primera pantalla "volver" no hace nada
        custom_step: function(_m, _nav) {   // apretar Y soltar en la plaquita del perfil (o en el mapache) abre la ficha
            var _s = ui_menu_top(_m);
            if (!(_nav.ptr_pressed || _nav.ptr_released) || profile_active() == undefined) return false;
            var _hit = menu_main_profile_hit(_m, _s, _nav.ptr_x, _nav.ptr_y);
            if (_nav.ptr_pressed) { _s.plaque_down = _hit; return false; }
            var _down = _s[$ "plaque_down"] ?? false;
            _s.plaque_down = false;
            if (!_hit || !_down) return false;
            ui_menu_feedback(_s, "confirm");
            ui_menu_push(_m, menu_screen_profile());
            return true;
        },
        draw_extra: function(_m) {
            if (touch_enabled()) menu_lobby_draw_center();   // celular: logo a la izquierda y el mapache en el centro
            menu_profile_plaque_draw();                      // el perfil del jugador 1 (nombre, título, monedas, trofeos)
            if (global.net.status != "") ui_draw_body(global.net.status, UI_STATUS_LINE_Y, c_orange);
        },
    };
}

/// @desc Pantalla provisional ("Próximamente") hasta que existan Opciones (M5) y Créditos (M4).
function menu_screen_soon(_title) {
    return {
        title: _title,
        items: [ ui_button("common.back", function(_m) { ui_menu_pop(_m); }, { icon: UI_ICON.BACK }) ],
        note: "menu.soon",   // en el menú de la tele va dentro del panel (ui_osd_draw)
        draw_extra: function(_m) { ui_draw_body(text("menu.soon"), 0.24, c_gray); },
    };
}

/// @desc Créditos: los nombres suben en la tele (tv_program_credits) y abajo queda "Volver".
function menu_screen_credits() {
    return {
        id: "credits",
        title: "",   // sin título: los créditos ya lo dicen al subir (y el título tapaba las líneas)
        tv: tv_program_credits,
        tv_info: { start: global.tv.frame },
        layout: "column",
        items: [ ui_button("common.back", function(_m) { ui_menu_pop(_m); }, { icon: UI_ICON.BACK }) ],
        area: function() {
            var _safe = ui_safe_rect();
            var _sw = _safe[2] - _safe[0];
            var _w = _sw * UI_MENU_W_PC;
            var _y = _safe[1] + (_safe[3] - _safe[1]) * UI_CREDITS_AREA_Y;
            return [_safe[0] + (_sw - _w) / 2, _y, _safe[0] + (_sw + _w) / 2, _y];
        },
    };
}

/// @desc Partidas encontradas en la red + escribir la IP a mano + volver. La lista se rearma cada frame.
function menu_screen_browse() {
    return {
        id: "browse",
        title: "browse.title",
        items: [],
        refresh: function(_s) {
            var _items = [];
            var _hosts = global.net.hosts;
            for (var i = 0; i < array_length(_hosts); i++) {
                var _h = _hosts[i];
                var _label = text("browse.game", { name: _h.name, players: _h.players, max: _h.max, ip: _h.ip });
                if (_h.ver != NET_VERSION) _label += text("browse.other_version");
                // La etiqueta ya es texto armado (no es una clave): text() la devuelve igual.
                array_push(_items, ui_button(_label, method({ ip: _h.ip }, function(_m) {
                    net_client_connect(ip);
                    ui_menu_push(_m, menu_screen_client());
                })));
            }
            array_push(_items, ui_button("browse.manual_ip", function(_m) { menu_ask_ip(_m, get_string_async); }));
            array_push(_items, ui_button("common.back", function(_m) { menu_goto_main(_m); }, { icon: UI_ICON.BACK }));
            _s.items = _items;
        },
        custom_step: function(_m, _nav) {
            return false;   // el resto lo maneja el motor
        },
        on_back: function(_m) { menu_goto_main(_m); },
        draw_extra: function(_m) {
            menu_browse_draw_status(_m);   // entre el título y el panel, sin tocar el panel
            ui_draw_small(text("browse.same_wifi"), UI_STATUS_LINE_Y, c_gray);   // chico: no choca con la ayuda de teclas
        },
    };
}

/// @desc Conectado a un host: los jugadores de este equipo piden lugar. Dibujo propio.
function menu_screen_client() {
    return {
        id: "client",
        title: "client.title",
        items: [],
        custom_step: function(_m, _nav) {
            // Volver, o sin socket (no se pudo conectar o se cortó): a la lista, con el motivo en pantalla.
            if (_nav.back || ui_button_tapped(ui_corner_button_rect(true))) {
                net_client_lost("");
                ui_menu_replace(_m, menu_screen_browse());
            } else if (global.net.tcp < 0 && !net_client_reconnecting()) {
                ui_menu_replace(_m, menu_screen_browse());
            }
            return true;
        },
        custom_draw: function(_m) {
            menu_draw_client();
            ui_button_draw(ui_corner_button_rect(true), text("common.back_button"));
        },
    };
}

// =============================================================================
// OPCIONES (M5): pestañas Audio / Pantalla / Accesibilidad / Idioma. Los cambios se aplican al instante y se guardan
// al salir (on_close). Se abre desde el menú principal (placas) y desde la pausa (menú de la tele).
// =============================================================================

/// @desc Claves de ajuste de cada pestaña (para "Restaurar valores" de esa pestaña).
function options_tab_keys(_tab) {
    static _keys = [["master_volume", "music_volume", "sfx_volume"], ["display_mode", "ui_size", "safe_margin"],
                    ["reduce_flashes", "tv_frame", "tv_effect", "show_ammo_pips"], ["language"], []];
    return _keys[_tab];
}

/// @desc Vuelve a los valores por defecto los ajustes de una pestaña y los aplica.
function options_restore_tab(_tab) {
    var _d = settings_defaults();
    var _k = options_tab_keys(_tab);
    for (var i = 0; i < array_length(_k); i++) global.settings[$ _k[i]] = _d[$ _k[i]];
    settings_apply();
    audio_music_refresh();
    settings_save();
}

/// @desc Tamaños de interfaz que de verdad cambian algo: con escala base 1 (PC) 150 % se vería igual que 100 %.
function options_ui_size_values() {
    var _base = ui_scale_compute(ui_dpi(), display_get_gui_height(), global.ui_font_h, touch_is_mobile(), 1);
    return (_base <= 1) ? [1, 2] : [1, 1.5, 2];
}
function options_ui_size_names() {
    var _v = options_ui_size_values(), _out = [];
    for (var i = 0; i < array_length(_v); i++) array_push(_out, string(round(_v[i] * 100)) + " %");
    return _out;
}

/// @desc Las filas de una pestaña.
function options_tab_items(_tab) {
    switch (_tab) {
        case 0: return [
            ui_slider("options.master", "master_volume", 0, 1, 0.1, function() { audio_master_gain(global.settings.master_volume); }),
            ui_slider("options.music",  "music_volume",  0, 1, 0.1, audio_music_refresh),
            ui_slider("options.sfx",    "sfx_volume",    0, 1, 0.1),
        ];
        case 1:
            var _mode = ui_choice("options.mode", "display_mode", [DISPLAY_MODE.WINDOW, DISPLAY_MODE.BORDERLESS, DISPLAY_MODE.FULLSCREEN],
                                  ["options.mode_window", "options.mode_borderless", "options.mode_full"], window_apply);
            _mode.visible = window_is_desktop;   // en el celular el juego siempre ocupa la pantalla
            return [
                _mode,
                ui_choice("options.ui_size", "ui_size", options_ui_size_values(), options_ui_size_names()),
                ui_slider("options.margin", "safe_margin", 0, 0.08, 0.01),
            ];
        case 2: return [
            ui_toggle("options.flashes", "reduce_flashes"),
            ui_toggle("options.tv_frame", "tv_frame"),
            ui_toggle("options.tv_effect", "tv_effect"),
            ui_toggle("options.ammo", "show_ammo_pips"),
        ];
        case 3: return [
            ui_choice("options.language", "language", ["es"], ["options.lang_es"], text_init),
        ];
        default:   // Controles: en PC reasignar teclas y mando; con táctil (celular o F9), acomodar los botones
            var _rebind = ui_button("controls.open", function(_m) { ui_menu_push_like(_m, menu_screen_controls()); });
            _rebind.visible = function() { return !touch_is_mobile(); };
            var _touch = ui_button("touch_edit.open", function(_m) { ui_menu_push(_m, menu_screen_touch_editor()); });
            _touch.visible = touch_enabled;
            return [_rebind, _touch];
    }
}

/// @desc La pantalla de Opciones. tab = pestaña actual; las filas se rearman al cambiar de pestaña.
function menu_screen_options() {
    var _s = { id: "options", title: "options.title", tab: 0, built: -1,
               tabs: ["options.tab_audio", "options.tab_display", "options.tab_access", "options.tab_lang", "options.tab_controls"] };
    _s.on_close = settings_save;
    _s.on_tab = method({ s: _s }, function(_m, _d) { s.tab = (s.tab + _d + 5) mod 5; s.refresh(s); });
    _s.refresh = function(_sc) {
        if (_sc.built == _sc.tab) return;
        _sc.built = _sc.tab;
        var _items = [ui_tabs(_sc.tabs, method({ s: _sc }, function() { return s.tab; }),
                              method({ s: _sc }, function(_t) { s.tab = _t; s.refresh(s); }))];
        _items = array_concat(_items, options_tab_items(_sc.tab));
        array_push(_items, ui_hold_button("options.restore", method({ s: _sc }, function(_m) { options_restore_tab(s.tab); })));
        array_push(_items, ui_button("common.back", function(_m) { ui_menu_pop(_m); }, { icon: UI_ICON.BACK }));
        _sc.items = _items;
        _sc.focus = clamp(_sc[$ "focus"] ?? 0, 0, array_length(_items) - 1);
    };
    _s.refresh(_s);
    return _s;
}

// =============================================================================
// CONTROLES (M6): reasignar teclas y botones por perfil (Teclado 1 / Teclado 2 / Mando).
// =============================================================================

/// @desc Abre _screen con el mismo estilo que la pantalla de arriba (placas, o el menú de la tele en la pausa).
function ui_menu_push_like(_m, _screen) {
    var _top = ui_menu_top(_m);
    if (_top != undefined && (_top[$ "style"] ?? "") == "osd") pause_push_osd(_m, _screen);
    else ui_menu_push(_m, _screen);
}

/// @desc Fila de una acción: "Saltar: Espacio". Confirmar = empezar la captura de una tecla nueva.
function ui_bind(_profile, _action) {
    var _w = ui_widget("bind", "controls." + _action,
        function(_it, _nav, _rect) {
            if (!_nav.confirm) return;
            var _s = ui_menu_top(_nav.menu);
            _s.capture = { profile: _it.profile, action: _it.action, age: 0, t: current_time };
        },
        function(_it, _rect, _focused, _sc, _st = "", _pr = false) {
            ui_draw_button_box(_rect, _focused, text(_it.label) + ":  " + bindings_names(_it.profile, _it.action), _sc, _st, _pr, _it);
        });
    _w.profile = _profile;
    _w.action = _action;
    return _w;
}

/// @desc Llegó la tecla de la captura: se asigna, o si choca se pregunta qué hacer.
function controls_capture_resolve(_m, _s, _code) {
    var _cap = _s.capture;
    _s.capture = undefined;
    var _c = bindings_conflict(_cap.profile, _cap.action, _code);
    if (_c == undefined) { bindings_assign(_cap.profile, _cap.action, _code); settings_save(); ui_sfx("confirm"); return; }
    ui_menu_push_like(_m, controls_conflict_screen(_cap.profile, _cap.action, _code, _c));
}

/// @desc "V ya es Disparar (Teclado 1)": Intercambiar / Reemplazar / Cancelar.
function controls_conflict_screen(_profile, _action, _code, _c) {
    var _ctx = { p: _profile, a: _action, code: _code };
    // Solo se ofrece lo que deja los controles válidos (sin teclas repetidas y con Start): se prueba sobre una copia.
    var _swap = ui_button("controls.swap", method(_ctx, function(_m) { bindings_assign(p, a, code, "swap"); settings_save(); ui_menu_pop(_m); }));
    _swap.visible = method(_ctx, function() { return bindings_try(p, a, code, "swap") != undefined; });
    var _replace = ui_button("controls.replace", method(_ctx, function(_m) {
        bindings_assign(p, a, code, "replace"); settings_save(); ui_menu_pop(_m);
    }));
    _replace.visible = method(_ctx, function() { return bindings_try(p, a, code, "replace") != undefined; });
    return {
        id: "bind_conflict",
        title: "controls.conflict_title",
        note_text: text("controls.conflict", { key: input_code_name(_profile, _code), action: text("controls." + _c.action),
                                               profile: text("controls.profile_" + _c.profile) }),
        draw_extra: function(_m) { ui_draw_body(ui_menu_top(_m).note_text, 0.24, TV_COL_TICKER); },
        items: [
            _swap,
            _replace,
            ui_button("controls.cancel", function(_m) { ui_menu_pop(_m); }, { icon: UI_ICON.BACK }),
        ],
    };
}

/// @desc La pantalla de Controles. tab = perfil; las filas se rearman al cambiar de perfil.
function menu_screen_controls() {
    var _s = { id: "controls", title: "controls.title", tab: 0, built: -1, capture: undefined,
               profiles: ["keyboard1", "keyboard2", "gamepad"] };
    _s.on_close = settings_save;
    _s.on_tab = method({ s: _s }, function(_m, _d) { s.tab = (s.tab + _d + 3) mod 3; s.refresh(s); });
    _s.refresh = function(_sc) {
        if (_sc.built == _sc.tab) return;
        _sc.built = _sc.tab;
        var _p = _sc.profiles[_sc.tab];
        var _items = [ui_tabs(["controls.profile_keyboard1", "controls.profile_keyboard2", "controls.profile_gamepad"],
                              method({ s: _sc }, function() { return s.tab; }), method({ s: _sc }, function(_t) { s.tab = _t; s.refresh(s); }))];
        var _acts = bindings_actions(_p);
        for (var i = 0; i < array_length(_acts); i++) array_push(_items, ui_bind(_p, _acts[i]));
        array_push(_items, ui_hold_button("options.restore", method({ s: _sc }, function(_m) {
            bindings_restore(s.profiles[s.tab]); settings_save();
        })));
        array_push(_items, ui_button("common.back", function(_m) { ui_menu_pop(_m); }, { icon: UI_ICON.BACK }));
        _sc.items = _items;
        _sc.focus = clamp(_sc[$ "focus"] ?? 0, 0, array_length(_items) - 1);
    };
    // Mientras espera una tecla, la pantalla se queda con todo el input (Esc cancela; a los 5 s se cancela sola).
    _s.custom_step = function(_m, _nav) {
        var _s2 = ui_menu_top(_m);
        var _cap = _s2.capture;
        if (_cap == undefined) return false;
        if (_cap.age++ < 1) return true;   // la tecla que la abrió no cuenta
        if (keyboard_check_pressed(vk_escape) || input_menu_pad_pressed(undefined, gp_select) || current_time - _cap.t > UI_CAPTURE_MS) {
            _s2.capture = undefined; ui_sfx("back"); return true;   // Esc, Select del mando o 5 s: cancela
        }
        var _code = bindings_capture_code(_cap.profile);
        if (_code != undefined) controls_capture_resolve(_m, _s2, _code);
        return true;
    };
    _s.draw_overlay = function(_m) {
        var _s2 = ui_menu_top(_m);
        if (_s2[$ "capture"] == undefined) return;
        var _w = display_get_gui_width(), _h = display_get_gui_height();
        draw_set_alpha(0.94);   // franja casi opaca: que no se mezcle con las filas de atrás
        draw_rectangle_colour(0, _h * 0.4, _w, _h * 0.6, c_black, c_black, c_black, c_black, false);
        draw_set_alpha(1);
        draw_line_colour(0, _h * 0.4, _w, _h * 0.4, TV_COL_TICKER, TV_COL_TICKER);
        draw_line_colour(0, _h * 0.6, _w, _h * 0.6, TV_COL_TICKER, TV_COL_TICKER);
        var _cap = _s2.capture;
        var _key = (_cap.profile == "gamepad") ? "controls.capture_pad" : "controls.capture_key";
        ui_draw_body(text(_key, { action: text("controls." + _cap.action) }), 0.47, TV_COL_TICKER);
        ui_draw_body(text("controls.capture_hint", { s: ceil((UI_CAPTURE_MS - (current_time - _cap.t)) / 1000) }), 0.53, c_ltgray);
    };
    _s.refresh(_s);
    return _s;
}

// =============================================================================
// EDITOR DE BOTONES TÁCTILES (M7): tocar un botón lo elige, arrastrarlo lo mueve; barra arriba con tamaño,
// transparencia, diestro / zurdo, restaurar, cancelar y guardar. Se edita una COPIA (work) y se guarda al final.
// =============================================================================

/// @desc Botones de la barra del editor: [clave de texto, acción(screen)].
function touch_editor_tools() {
    return [
        ["touch_edit.smaller", function(_s) { if (_s.sel != undefined) touch_resize(_s.work, _s.sel, -1); }],
        ["touch_edit.bigger",  function(_s) { if (_s.sel != undefined) touch_resize(_s.work, _s.sel, 1); }],
        ["touch_edit.fainter", function(_s) { _s.work.alpha = clamp(_s.work.alpha - TOUCH_EDIT_ALPHA_STEP, TOUCH_EDIT_ALPHA_MIN, TOUCH_EDIT_ALPHA_MAX); }],
        ["touch_edit.stronger", function(_s) { _s.work.alpha = clamp(_s.work.alpha + TOUCH_EDIT_ALPHA_STEP, TOUCH_EDIT_ALPHA_MIN, TOUCH_EDIT_ALPHA_MAX); }],
        ["touch_edit.mirror",  function(_s) { _s.work = touch_mirror(_s.work); }],
        ["touch_edit.restore", function(_s) { _s.work = touch_norm_from(touch_layout_compute(undefined)); _s.work.alpha = TOUCH_ALPHA; }],
        ["touch_edit.cancel",  function(_s) { _s.done = "cancel"; }],
        ["touch_edit.save",    function(_s) { _s.done = "save"; }],
    ];
}

/// @desc Rectángulos de la barra (arriba, dentro del margen seguro), uno por herramienta.
function touch_editor_tool_rects() {
    var _safe = ui_safe_rect();
    var _n = array_length(touch_editor_tools());
    // En dos filas: en una sola, ocho botones salían tan angostos que la letra quedaba diminuta.
    var _cols = ceil(_n / 2);
    var _g = round((_safe[2] - _safe[0]) * 0.008);
    var _w = ((_safe[2] - _safe[0]) - _g * (_cols - 1)) / _cols;
    var _h = ui_menu_row_h();
    var _out = [];
    for (var i = 0; i < _n; i++) {
        var _x = _safe[0] + (i mod _cols) * (_w + _g), _y = _safe[1] + (i div _cols) * (_h + _g);
        array_push(_out, [_x, _y, _x + _w, _y + _h]);
    }
    return _out;
}

/// @desc El botón (clave) que está debajo de (_x, _y) en el layout _l, o undefined.
function touch_editor_hit(_l, _x, _y) {
    var _keys = touch_edit_keys(), _best = undefined, _bd = infinity;
    for (var k = 0; k < array_length(_keys); k++) {
        var _cx, _cy, _r;
        if (_keys[k] == "dpad") { _cx = _l.dpad_x; _cy = _l.dpad_y; _r = _l.dpad_r; }
        else { var _b = _l.btn[touch_edit_btn(_keys[k])]; _cx = _b.x; _cy = _b.y; _r = _b.r; }
        var _d = point_distance(_x, _y, _cx, _cy);
        if (_d <= _r * TOUCH_HIT_SCALE && _d < _bd) { _bd = _d; _best = _keys[k]; }
    }
    return _best;
}

/// @desc La pantalla del editor.
function menu_screen_touch_editor() {
    var _s = { id: "touch_editor", title: "touch_edit.title", items: [], sel: "jump", drag: false, done: "",
               work: (global.touch_layout != undefined) ? variable_clone(global.touch_layout)
                                                        : touch_norm_from(touch_layout_compute(undefined)) };
    _s.custom_step = function(_m, _nav) {
        var _s2 = ui_menu_top(_m);
        if (_nav.back) _s2.done = "cancel";
        if (_nav.ptr_pressed) {
            var _tools = touch_editor_tools(), _rects = touch_editor_tool_rects(), _hit_tool = false;
            for (var i = 0; i < array_length(_rects); i++) {
                var _r = _rects[i];
                if (point_in_rectangle(_nav.ptr_x, _nav.ptr_y, _r[0], _r[1], _r[2], _r[3])) { _tools[i][1](_s2); ui_sfx("confirm"); _hit_tool = true; break; }
            }
            if (!_hit_tool) {
                var _k = touch_editor_hit(touch_layout_compute(_s2.work), _nav.ptr_x, _nav.ptr_y);
                if (_k != undefined) { _s2.sel = _k; _s2.drag = true; ui_sfx("move"); }
            }
        }
        if (!_nav.ptr_held) _s2.drag = false;
        if (_s2.drag && _s2.sel != undefined) {   // arrastrar: el botón sigue al dedo, ENTERO dentro del rectángulo seguro
            var _safe = ui_safe_rect();
            var _l = touch_layout_compute(_s2.work);
            var _r = (_s2.sel == "dpad") ? _l.dpad_r : _l.btn[touch_edit_btn(_s2.sel)].r;
            var _c = touch_clamp_center(_nav.ptr_x, _nav.ptr_y, _r, _safe);
            var _it = _s2.work.items[$ _s2.sel];
            _it.x = (_c[0] - _safe[0]) / max(1, _safe[2] - _safe[0]);
            _it.y = (_c[1] - _safe[1]) / max(1, _safe[3] - _safe[1]);
        }
        if (_s2.done == "save") { global.touch_layout = _s2.work; settings_save(); }
        if (_s2.done != "") { ui_menu_pop(_m); ui_sfx(_s2.done == "save" ? "confirm" : "back"); }
        return true;
    };
    _s.custom_draw = function(_m) {
        var _s2 = ui_menu_top(_m);
        var _w = display_get_gui_width(), _h = display_get_gui_height();
        draw_set_alpha(0.82);
        draw_rectangle_colour(0, 0, _w, _h, UI_OSD_BG, UI_OSD_BG, c_black, c_black, false);
        draw_set_alpha(1);
        ui_draw_body(text("touch_edit.help"), 0.45, c_ltgray);
        var _l = touch_layout_compute(_s2.work);
        var _over = touch_overlaps(_l);
        if (array_length(_over) > 0) ui_draw_body(text("touch_edit.overlap"), 0.52, c_red);
        // START y el ⏸ (arriba al centro), atenuados: son zonas que no hay que tapar.
        var _st = _l.btn[TOUCH_BTN.START];
        var _sts = touch_icon_scale(spr_touch_start, _st.r);
        draw_sprite_ext(spr_touch_start, 0, _st.x, _st.y, _sts, _sts, 0, c_white, 0.3);
        var _pr = pause_touch_button_rect();
        draw_rectangle_colour(_pr[0], _pr[1], _pr[2], _pr[3], c_dkgray, c_dkgray, c_dkgray, c_dkgray, true);
        // Los botones, como en la partida (con la transparencia elegida), y un aro: amarillo el elegido, rojo si se pisa.
        var _a = _s2.work.alpha;
        var _keys = touch_edit_keys();
        for (var k = 0; k < array_length(_keys); k++) {
            var _cx, _cy, _r, _spr;
            if (_keys[k] == "dpad") { _cx = _l.dpad_x; _cy = _l.dpad_y; _r = _l.dpad_r; _spr = spr_touch_dpad; }
            else { var _i = touch_edit_btn(_keys[k]); var _b = _l.btn[_i]; _cx = _b.x; _cy = _b.y; _r = _b.r; _spr = global.touch_buttons[_i].sprite; }
            var _sc = touch_icon_scale(_spr, _r);
            draw_sprite_ext(_spr, 0, _cx, _cy, _sc, _sc, 0, c_white, _a);
            var _ring = (_keys[k] == _s2.sel) ? TV_COL_TICKER : (array_contains(_over, _keys[k]) ? c_red : c_dkgray);
            for (var q = 0; q < 3; q++) draw_circle_colour(_cx, _cy, _r * TOUCH_HIT_SCALE - q, _ring, _ring, true);
        }
        // Barra de herramientas.
        var _tools = touch_editor_tools(), _rects = touch_editor_tool_rects();
        // Letra según el alto del botón (los botones del celular miden en mm: con ui_scale salía diminuta).
        var _scl = max(ui_scale(), ui_text_scale((_rects[0][3] - _rects[0][1]) * 0.42 / max(1, global.ui_font_h)));
        for (var i = 0; i < array_length(_rects); i++) {
            var _primary = (_tools[i][0] == "touch_edit.save");
            ui_draw_plate(_rects[i], false, text(_tools[i][0]), _scl, false, { primary: _primary });
        }
        var _tl = text("touch_edit.size", { n: round(_s2.work.items[$ _s2.sel].s * 100) }) + "    "
                + text("touch_edit.alpha", { n: round(_s2.work.alpha * 100) });
        var _rl = _rects[array_length(_rects) - 1];   // debajo de la barra de herramientas
        ui_draw_body(_tl, _rl[3] / display_get_gui_height() + 0.03, TV_COL_TICKER);
    };
    return _s;
}

/// @desc Lobby del celular: el logo arriba a la izquierda y, en el centro, un mapache grande sobre un tacho que cada
///       tanto dice algo (frases de ui_es.json, "mascot"). Más adelante: el mapache del perfil del jugador 1.
/// @desc ¿(_x, _y) cae en la plaquita del perfil o (en el celular) en el mapache, y no sobre un botón del menú?
function menu_main_profile_hit(_m, _s, _x, _y) {
    var _rects = ui_menu_rects(_m, _s);
    for (var i = 0; i < array_length(_rects); i++) if (point_in_rectangle(_x, _y, _rects[i][0], _rects[i][1], _rects[i][2], _rects[i][3])) return false;
    var _r = menu_profile_plaque_rect();
    if (point_in_rectangle(_x, _y, _r[0], _r[1], _r[2], _r[3])) return true;
    if (!touch_enabled()) return false;
    var _q = menu_lobby_mascot().rect;
    return point_in_rectangle(_x, _y, _q[0], _q[1], _q[2], _q[3]);
}

/// @desc Dónde va el mapache del lobby del celular: { cx, by (base del tacho), s (escala del mapache), ts (del tacho),
///       ry (donde se paran sus pies: la tapa), rect (para tocarlo) }.
function menu_lobby_mascot() {
    var _safe = ui_safe_rect();
    var _w = _safe[2] - _safe[0], _h = _safe[3] - _safe[1];
    var _cx = _safe[0] + _w * UI_LOBBY_MASCOT_X, _by = _safe[1] + _h * UI_LOBBY_MASCOT_Y;
    var _s = max(1, floor(_h * UI_LOBBY_MASCOT_H / sprite_get_height(spr_player_run)));
    var _ts = max(1, floor(_s * UI_MENU_CAN_SCALE));
    var _ry = _by - UI_MENU_CAN_LID * _ts;
    var _hw = sprite_get_width(spr_menu_trashcan) * _ts / 2;
    return { cx: _cx, by: _by, s: _s, ts: _ts, ry: _ry,
             rect: [_cx - _hw, _ry - sprite_get_height(spr_player_run) * _s, _cx + _hw, _by] };
}

function menu_lobby_draw_center() {
    var _safe = ui_safe_rect();
    var _w = _safe[2] - _safe[0], _h = _safe[3] - _safe[1];
    var _sc = ui_scale();
    // Logo en dos líneas, a la izquierda.
    draw_set_font(fnt_title);
    draw_set_halign(fa_left);
    var _lx = _safe[0] + _w * UI_LOBBY_MARGIN * 1.6, _ly = _safe[1] + _h * UI_LOBBY_LOGO_Y;
    // DECISIÓN: el logo termina antes de la plaquita del perfil (debajo); con letra grande se le encimaba.
    var _room = _safe[1] + _h * UI_PLAQUE_Y_PHONE - _h * 0.015 - _ly;
    var _ls = max(1, min(_sc * 1.25, floor(_room / (string_height("M") * 2.15) * 2) / 2)), _lo = 3 * _ls;
    var _lines = ["RACOON", "RUMBLE"];
    for (var i = 0; i < 2; i++) {
        var _yy = _ly + i * string_height("M") * _ls * 1.15;
        draw_text_transformed_colour(_lx + _lo, _yy + _lo, _lines[i], _ls, _ls, 0, UI_LOGO_SHADOW, UI_LOGO_SHADOW, UI_LOGO_SHADOW, UI_LOGO_SHADOW, 1);
        draw_text_transformed_colour(_lx, _yy, _lines[i], _ls, _ls, 0, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, 1);
    }
    // El mapache del perfil activo (su color y su gorro) parado en la tapa del tacho (escala entera, pixel art nítido).
    var _g = menu_lobby_mascot();
    var _cx = _g.cx, _ry = _g.ry, _s = _g.s;
    draw_sprite_ext(spr_menu_trashcan, 0, _cx, _g.by, _g.ts, _g.ts, 0, c_white, 1);
    var _f = global.tv.frame;
    var _p = profile_active();
    racoon_draw_look((_p != undefined) ? _p.color : 0, (_p != undefined) ? profile_hat_index(_p) : 0, _cx, _ry, _s, ((_f div 90) mod 2 == 0) ? 0 : 1);
    draw_set_halign(fa_left);
}

// =============================================================================
// TECLADO EN PANTALLA (perfiles P3, plan_perfiles.md §6.4): escribir un nombre con mando, mouse, dedo o teclado.
// =============================================================================

/// @desc Pantalla de teclado. _opts = { title (clave), value (texto inicial), on_ok(menu, nombre) → "" o clave de
///       error (si hay error la pantalla sigue y lo muestra; si no, on_ok la cierra), on_cancel(menu), except_id
///       (perfil que se renombra: para el nombre al azar), cancel (false = no se puede salir sin confirmar: sin
///       botón Cancelar y atrás no hace nada; la primera vez) }. Lo escrito queda en la pantalla (value).
///       Con teclado físico (si el dueño del menú no es un mando) se escribe directo: lo escrito se agrega, el foco
///       pasa a OK (Enter confirma) y Retroceso borra.
function menu_screen_keyboard(_opts) {
    keyboard_string = "";   // lo que se tecleó antes no cuenta
    var _s = { id: "keyboard", title: _opts.title, layout: "grid", cols: 10, style: "plate",
               value: _opts[$ "value"] ?? "", error: "", except_id: _opts[$ "except_id"] ?? -1,
               suggested: _opts[$ "suggested"] ?? false,   // el texto es una sugerencia: la primera letra lo reemplaza
               on_ok: _opts.on_ok, on_cancel: _opts.on_cancel,
               pad: false,   // ¿se escribe con mando? (la grilla de letras solo aparece entonces)
               vk_str: "", vk_val: "" };   // celular: último texto del teclado del sistema y el nombre que le corresponde
    _s.on_close = function(_m) { keyboard_virtual_hide(); };
    var _items = [];
    var _letters = ["A","B","C","D","E","F","G","H","I","J","K","L","M","N","Ñ","O","P","Q","R","S","T","U","V","W","X","Y","Z"];
    for (var i = 0; i < array_length(_letters); i++) {
        var _key = ui_button(_letters[i], method({ ch: _letters[i] }, function(_m) { menu_keyboard_type(_m, ch); }), { raw: true, hold_repeat: true });
        _key.visible = method({ s: _s }, function() { return s.pad; });   // la grilla de letras, solo con mando
        array_push(_items, _key);
    }
    var _space = ui_button("keyboard.space",  function(_m) { menu_keyboard_type(_m, " "); }, { span: 3, hold_repeat: true });
    _space.visible = method({ s: _s }, function() { return s.pad; });   // sin mando, el teclado ya tiene espacio
    array_push(_items, _space);
    array_push(_items, ui_button("keyboard.delete", function(_m) { menu_keyboard_delete(ui_menu_top(_m)); }, { span: 2, hold_repeat: true }));
    array_push(_items, ui_button("keyboard.random", function(_m) {
        var _k = ui_menu_top(_m);
        var _n = profile_random_name(_k.except_id, profile_name_clean(_k.value));   // otro distinto del que se ve
        if (_n != "") { _k.value = _n; _k.error = ""; _k.suggested = true; }         // sin nombres: queda lo escrito
    }, { span: 3 }));
    var _cancel = ui_button("keyboard.cancel", function(_m) { ui_menu_top(_m).on_cancel(_m); }, { span: 2 });
    if (!(_opts[$ "cancel"] ?? true)) {
        _cancel.visible = function() { return false; };
        _s.on_cancel = function(_m) { };
    }
    array_push(_items, _cancel);
    array_push(_items, ui_button("keyboard.ok",     function(_m) { menu_keyboard_ok(_m); }, { span: 3 }));
    _s.items = _items;
    _s.focus = array_length(_items) - 1;   // OK (con mando, al aparecer la grilla pasa a la A)
    _s.on_back = function(_m) { ui_menu_top(_m).on_cancel(_m); };
    _s.area = method({ s: _s }, function() {
        var _safe = ui_safe_rect();
        var _sw = _safe[2] - _safe[0], _w = _sw * UI_KEYBOARD_W;
        // Sin grilla de letras hay una sola fila de botones: baja un poco (el aviso de error va arriba).
        var _top = UI_KEYBOARD_TOP + (s.pad ? 0 : UI_KEYBOARD_TOP_NOPAD);
        var _x1 = _safe[0] + (_sw - _w) / 2, _y = _safe[1] + (_safe[3] - _safe[1]) * _top;
        return [_x1, _y, _x1 + _w, _y];
    });
    _s.custom_step = function(_m, _nav) {   // teclado físico: escribe y las letras no navegan
        var _k = ui_menu_top(_m);
        // DECISIÓN: la grilla de letras es para el mando (no tiene teclas). Con teclado se escribe directo y en el
        // celular se usa el teclado del sistema: así la pantalla solo muestra el nombre y los botones.
        var _was_pad = _k.pad;
        _k.pad = (_m.owner != undefined && _m.owner[0] == "gamepad") || _m.device == "gamepad";
        if (_k.pad && !_was_pad) _k.focus = 0;   // aparece la grilla: el foco arranca en la A
        if (!_k.pad && touch_is_mobile()) return menu_keyboard_virtual_step(_m, _k, _nav);
        if (!keyboard_physical_ok(_m.owner, touch_is_mobile())) return false;   // mando, dedo, Teclado 2, celular
        // Lo tecleado mientras esta pantalla no estaba arriba (otra encima, otra room) no cuenta.
        if (current_time - (_k[$ "kb_time"] ?? -infinity) > KEYBOARD_STALE_MS) keyboard_string = "";
        _k.kb_time = current_time;
        // Con una letra o el espacio apretados (W/A/S/D, Q/E, Espacio) no se navega: se está escribiendo.
        var _letters = keyboard_check(ord("W")) || keyboard_check(ord("A")) || keyboard_check(ord("S")) || keyboard_check(ord("D"))
                    || keyboard_check(ord("Q")) || keyboard_check(ord("E")) || keyboard_check(vk_space);
        var _arrows = keyboard_check(vk_up) || keyboard_check(vk_down) || keyboard_check(vk_left) || keyboard_check(vk_right);
        keyboard_nav_filter(_nav, _letters, _arrows);
        if (_letters && !_arrows) { _m.rep_x.dir = 0; _m.rep_y.dir = 0; }
        // Enter del teclado físico = OK, siempre (aunque el foco esté en una letra que se tocó con el mouse).
        if (keyboard_check_pressed(vk_enter) && !keyboard_check(vk_alt)) { keyboard_string = ""; menu_keyboard_ok(_m); return true; }
        if (keyboard_check(vk_backspace)) {   // Retroceso: borra una y, si se mantiene, sigue borrando
            if (keyboard_check_pressed(vk_backspace)) { menu_keyboard_delete(_k); _k.bs_next = current_time + UI_HOLD_REPEAT_DELAY; }
            else if (current_time >= (_k[$ "bs_next"] ?? infinity)) { menu_keyboard_delete(_k); _k.bs_next = current_time + UI_HOLD_REPEAT_MS; }
            keyboard_string = "";
            return true;
        }
        if (keyboard_string == "") return false;
        var _typed = keyboard_string;
        keyboard_string = "";
        for (var i = 1; i <= string_length(_typed); i++) {
            var _ch = string_char_at(_typed, i);
            if (ord(_ch) >= 32) menu_keyboard_type(_m, _ch);   // sin caracteres de control (Enter, Tab...)
        }
        _k.focus = array_length(_k.items) - 1;   // OK
        return true;
    };
    _s.draw_extra = function(_m) {
        var _k = ui_menu_top(_m);
        ui_draw_logo(text("keyboard.name", { nombre: _k.value }), UI_KEYBOARD_NAME_Y);   // grande, como el título
        if (_k.error != "") ui_draw_body(text(_k.error), UI_KEYBOARD_NAME_Y + 0.08, c_red);
    };
    return _s;
}

/// @desc Borra la última letra del nombre (botón Borrar y Retroceso).
function menu_keyboard_delete(_k) {
    _k.value = keyboard_backspace(_k.value);
    _k.error = "";
    _k.suggested = false;
}

/// @desc Celular sin mando: se escribe con el teclado del sistema (Android). Se abre al entrar y al tocar el nombre;
///       lo que se escribe ahí pasa por keyboard_append (mayúsculas, letras válidas, largo máximo) y "Listo" = OK.
///       Si un botón cambia el nombre (Al azar, Borrar), el texto del teclado del sistema se pone igual.
function menu_keyboard_virtual_step(_m, _k, _nav) {
    var _name_y = display_get_gui_height() * (UI_KEYBOARD_NAME_Y + 0.12);
    if (!(_k[$ "vk_open"] ?? false) || (_nav.ptr_pressed && _nav.ptr_y < _name_y)) {
        _k.vk_open = true;
        keyboard_string = _k.value;
        _k.vk_str = _k.value; _k.vk_val = _k.value;
        keyboard_virtual_show(kbv_type_ascii, kbv_returnkey_done, kbv_autocapitalize_characters, false);
    }
    if (_k.value != _k.vk_val) {   // lo cambió un botón
        keyboard_string = _k.value;
    } else if (keyboard_string != _k.vk_str) {   // se escribió o borró en el teclado del sistema
        var _v = "";
        for (var i = 1; i <= string_length(keyboard_string); i++) _v = keyboard_append(_v, string_char_at(keyboard_string, i));
        _k.value = _v; _k.error = ""; _k.suggested = false;
    }
    _k.vk_str = keyboard_string; _k.vk_val = _k.value;
    if (keyboard_check_pressed(vk_enter)) { menu_keyboard_ok(_m); return true; }
    return false;   // los botones (Al azar, Cancelar, OK) los maneja el motor
}

/// @desc ¿Se escribe con el teclado físico en el teclado en pantalla? No con dueño de mando, de dedo o de Teclado 2
///       (flechas y numérico: no escribe letras), ni en el celular (Retroceso es el "atrás" de Android: cancela).
function keyboard_physical_ok(_owner, _mobile) {
    if (_mobile) return false;
    return _owner == undefined || _owner[0] == "keyboard";
}

/// @desc Mientras se escribe con letras (W/A/S/D/Q/E o Espacio apretados, sin flechas) el menú no navega, no
///       cambia de pestaña ni confirma. _nav se modifica y se devuelve.
function keyboard_nav_filter(_nav, _letters_held, _arrows_held) {
    if (_letters_held && !_arrows_held) {
        _nav.dx = 0; _nav.dy = 0; _nav.tab = 0; _nav.confirm = false; _nav.confirm_held = false;
    }
    return _nav;
}

/// @desc Tecla de letra o espacio del teclado en pantalla. Si el texto era una sugerencia (el nombre al azar), la
///       primera letra la reemplaza; si ya hay PROFILE_NAME_MAX letras, avisa.
function menu_keyboard_type(_m, _ch) {
    var _k = ui_menu_top(_m);
    if (_k.suggested && _ch != " " && profile_name_clean(_ch) != "") { _k.value = ""; _k.suggested = false; }
    var _before = _k.value;
    _k.value = keyboard_append(_k.value, _ch);
    _k.error = (_k.value == _before && string_length(_before) >= PROFILE_NAME_MAX) ? "keyboard.full" : "";
    if (_k.error != "") ui_sfx("error");
}

/// @desc OK del teclado en pantalla (el botón y Enter del teclado físico): se lo entrega a on_ok.
function menu_keyboard_ok(_m) {
    var _k = ui_menu_top(_m);
    var _err = _k.on_ok(_m, profile_name_clean(_k.value));
    _k.error = is_string(_err) ? _err : "";   // on_ok sin respuesta = todo bien
}

/// @desc "Buscando partidas...": apoyado justo encima del panel de botones (medido de los rectángulos reales),
///       con letra más chica si no entra entre el título y el panel.
function menu_browse_draw_status(_m) {
    var _gh = display_get_gui_height(), _sc = ui_scale();
    var _r = ui_menu_rects(_m, ui_menu_top(_m));
    var _top = _gh * UI_MENU_TOP;
    for (var i = 0; i < array_length(_r); i++) _top = min(_top, _r[i][1]);
    _top -= UI_PANEL_PAD * _sc + max(1, _sc) + 3 * _sc;   // borde del panel y un respiro
    draw_set_font(fnt_body);
    var _str = global.net.status;
    draw_set_font(fnt_title);   // debajo del título (mismo tamaño que en ui_draw_logo)
    var _tt = tv_upper(text("browse.title"));
    var _ts = max(1, min(ui_scale(), floor(display_get_gui_width() * UI_LOGO_MAX_W / max(1, string_width(_tt)))));
    var _min_y = _gh * UI_BROWSE_TITLE_Y + string_height(_tt) * _ts + 2 * _ts;
    draw_set_font(fnt_body);
    while (_sc > 1 && _top - string_height(_str) * _sc < _min_y) _sc--;
    draw_set_halign(fa_center); draw_set_valign(fa_bottom);
    draw_set_colour(c_orange);
    draw_text_transformed(floor(display_get_gui_width() / 2), floor(_top), _str, _sc, _sc, 0);
    draw_set_colour(c_white); draw_set_halign(fa_left); draw_set_valign(fa_top);
}
