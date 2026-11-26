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
        title: "menu.title",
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
            ui_button("menu.options", function(_m) { ui_menu_push(_m, menu_screen_options()); }, { icon: UI_ICON.OPTIONS, half: true, corner: true }),
            ui_button("menu.credits", function(_m) { ui_menu_push(_m, menu_screen_credits()); }, { icon: UI_ICON.CREDITS, half: true, corner: true }),
            _quit,
        ],
        on_back: function(_m) { },   // en la primera pantalla "volver" no hace nada
        draw_extra: function(_m) {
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
            if (ui_button_tapped(ui_corner_button_rect(true))) { menu_goto_main(_m); return true; }
            return false;   // el resto lo maneja el motor
        },
        on_back: function(_m) { menu_goto_main(_m); },
        draw_extra: function(_m) {
            ui_draw_body(global.net.status, 0.22, c_orange);
            ui_draw_body(text("browse.same_wifi"), UI_STATUS_LINE_Y, c_gray);
            ui_button_draw(ui_corner_button_rect(true), text("common.back_button"));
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
                    ["reduce_flashes", "show_ammo_pips"], ["language"]];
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
    var _base = ui_scale_compute(display_get_dpi_y(), display_get_gui_height(), global.ui_font_h, touch_is_mobile(), 1);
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
            ui_toggle("options.ammo", "show_ammo_pips"),
        ];
        default: return [
            ui_choice("options.language", "language", ["es"], ["options.lang_es"], text_init),
        ];
    }
}

/// @desc La pantalla de Opciones. tab = pestaña actual; las filas se rearman al cambiar de pestaña.
function menu_screen_options() {
    var _s = { id: "options", title: "options.title", tab: 0, built: -1,
               tabs: ["options.tab_audio", "options.tab_display", "options.tab_access", "options.tab_lang"] };
    _s.on_close = settings_save;
    _s.on_tab = method({ s: _s }, function(_m, _d) { s.tab = (s.tab + _d + 4) mod 4; s.refresh(s); });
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
