/// @file scr_menu_main
/// Menú principal (rm_menu, obj_menu_controller). Las PANTALLAS son datos (scr_menu_screens) y las maneja el motor
/// (scr_ui_menu); aquí quedan el arranque, las acciones de red que comparten y los dibujos propios de las pantallas
/// del cliente. Se ejecuta como obj_menu_controller.

/// @desc Create del menú: arma la pila. Si se vuelve al menú con una partida armada, se sigue donde estaba.
function menu_main_init() {
    menu = ui_menu_create();
    ui_menu_push(menu, menu_screen_main());
    menu_main_first_time(menu);   // sin perfiles: primero, tu nombre
    if (net_is_client()) {
        ui_menu_push(menu, menu_screen_browse());
        if (global.net.connected) ui_menu_push(menu, menu_screen_client());
    }
    if (DEBUG_SELFTEST) selftest_smoke_screen(menu);   // solo el script de pruebas (RR_SMOKE_SCREEN)
}

/// @desc Sin ningún perfil (la primera vez, o se borró el último): el teclado "Crea tu perfil" con un nombre al azar
///       ya escrito. Con un toque en OK ya se juega (plan_perfiles.md §6.3); Cancelar = seguir sin perfil (invitado).
function menu_main_first_time(_m) {
    if (profiles_count() > 0) return;
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.first", value: profile_random_name(), suggested: true,
        on_ok: function(_menu, _name) {
            var _err = profile_name_error(_name, -1, true);
            if (_err != "") return _err;
            profile_set_active(profile_create(_name));
            ui_menu_pop(_menu);
            return "";
        },
        on_cancel: function(_menu) { ui_menu_pop(_menu); } }));   // sin perfil: se juega como invitado
}

/// @desc Draw GUI del menú: la tele de fondo (el programa de la pantalla, o Trash City) y la pantalla de arriba.
function menu_main_draw() {
    var _s = ui_menu_top(menu);
    if (_s == undefined) return;
    menu_theme_draw(_s[$ "tv"] ?? tv_program_menu, _s[$ "tv_info"] ?? {}, variable_struct_exists(_s, "custom_draw"));
    ui_menu_draw(menu);
}

/// @desc ¿La primera pantalla está arriba? (los atajos de prueba solo se abren ahí)
function menu_main_on_first() {
    var _s = ui_menu_top(menu);
    return _s != undefined && _s[$ "id"] == "main";
}

/// @desc Vuelve a la primera pantalla del menú _m, sin red.
function menu_goto_main(_m) {
    net_close();
    global.net.status = "";
    while (array_length(_m.stack) > 1) ui_menu_pop(_m);
    menu_main_first_time(_m);   // si todavía no hay perfil, primero eso
}

/// @desc Pide la IP a mano. _asker = get_string_async (las pruebas pasan otra función): el pedido queda en el menú.
function menu_ask_ip(_m, _asker) {
    _m.dialog_id = _asker(text("browse.ip_prompt"), global.net.host_ip);
}

/// @desc Async - Dialog: llegó la IP escrita a mano.
function menu_main_dialog() {
    if (async_load[? "id"] != menu.dialog_id) return;
    menu.dialog_id = -1;
    if (!async_load[? "status"]) return;   // canceló
    var _ip = string_trim(async_load[? "result"]);
    if (_ip == "") return;
    net_client_connect(_ip);
    ui_menu_push(menu, menu_screen_client());
}

// =============================================================================
// DIBUJO PROPIO (Draw GUI) de la pantalla del cliente
// =============================================================================

/// @desc Pantalla del cliente conectado.
function menu_draw_client() {
    var _net = global.net;
    ui_draw_title(text("client.title"), 0.12);
    ui_draw_body(_net.status, 0.22, _net.connected ? MENU_COLOR : c_orange);
    if (net_client_reconnecting()) {
        ui_draw_body(text("client.retrying", { ip: _net.host_ip }), 0.3, c_gray);
        return;
    }
    if (!_net.connected) return;

    var _lines = [];
    var _lp = _net.local_players;
    if (array_length(_lp) == 0) {
        array_push(_lines, text(touch_is_mobile() ? "client.tap_join" : "client.press_join"));
    } else {
        for (var i = 0; i < array_length(_lp); i++) {
            var _pi = net_client_player_index(i);
            if (_lp[i].key == -2)  array_push(_lines, text("client.no_room"));
            else if (_pi < 0)      array_push(_lines, text("client.asking"));
            else array_push(_lines, text("client.in_game", { n: _pi + 1,
                                    color: global.player_palette[_net.remote.list[_pi].color].name }));
        }
    }
    array_push(_lines, text("client.players", { n: array_length(_net.remote.list) }));
    switch (_net.remote.where) {
        case "menu":  array_push(_lines, text("client.host_menu")); break;
        case "lobby": array_push(_lines, text("client.host_lobby")); break;
        case "match": array_push(_lines, text("client.host_match")); break;
    }
    ui_draw_body_list(_lines, 0.35);
}
