/// @file scr_menu_screens
/// PANTALLAS del menú principal como DATOS (ADR-008): cada función devuelve el struct de una pantalla para el motor
/// (scr_ui_menu). Agregar una opción = una línea en items. Las acciones de red y los dibujos propios viven en
/// scr_menu_main. DECISIÓN: ninguna función de una pantalla usa variables de instancia; todas reciben el menú (_m)
/// como argumento (las acciones de los botones también: ui_button). Así funcionan sin importar a quién quedaron
/// ligadas y se pueden probar sin obj_menu_controller.

/// @desc Primera pantalla: jugar, LAN, opciones, créditos y salir (salir solo en PC: en Android, el botón atrás).
function menu_screen_main() {
    var _quit = ui_button("menu.quit", function(_m) { game_end(); });
    _quit.visible = window_is_desktop;
    return {
        id: "main",
        title: "menu.title",
        items: [
            ui_button("menu.play",    function(_m) { net_close(); ui_menu_push(_m, menu_screen_players()); }),
            ui_button("menu.host",    function(_m) {
                if (net_host_start()) ui_menu_push(_m, menu_screen_players());
                else ui_sfx("error");   // el motivo queda en pantalla
            }),
            ui_button("menu.join",    function(_m) { net_client_browse(); ui_menu_push(_m, menu_screen_browse()); }),
            ui_button("menu.options", function(_m) { ui_menu_push(_m, menu_screen_soon("menu.options")); }),
            ui_button("menu.credits", function(_m) { ui_menu_push(_m, menu_screen_credits()); }),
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
        items: [ ui_button("common.back", function(_m) { ui_menu_pop(_m); }) ],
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
        items: [ ui_button("common.back", function(_m) { ui_menu_pop(_m); }) ],
        area: function() {
            var _safe = ui_safe_rect();
            var _sw = _safe[2] - _safe[0];
            var _w = _sw * UI_MENU_W_PC;
            var _y = _safe[1] + (_safe[3] - _safe[1]) * UI_CREDITS_AREA_Y;
            return [_safe[0] + (_sw - _w) / 2, _y, _safe[0] + (_sw + _w) / 2, _y];
        },
    };
}

/// @desc Unirse con cada dispositivo y START → la casa (local, o host de una partida LAN). Dibujo propio.
function menu_screen_players() {
    return {
        id: "players",
        title: "players.title_local",
        items: [],
        custom_step: function(_m, _nav) {
            if (menu_main_leave()) return true;   // B de un mando unido: se va SOLO ese jugador
            if (_nav.back || ui_button_tapped(ui_corner_button_rect(true))) { lobby_reset(); menu_goto_main(_m); return true; }
            lobby_scan_join();
            // Cualquier jugador unido puede seguir a la casa con START (Enter, Start del mando o el botón táctil).
            if (array_length(global.match.players_joined) > 0 && lobby_any_start_pressed()) room_goto(rm_lobby);
            return true;
        },
        custom_draw: function(_m) {
            menu_draw_players();
            ui_button_draw(ui_corner_button_rect(true), text("common.back_button"));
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
            array_push(_items, ui_button("common.back", function(_m) { menu_goto_main(_m); }));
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
