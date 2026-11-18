/// @file scr_menu_main
/// Menú principal (rm_menu, obj_menu_controller). Pantallas:
///   MAIN     Jugar en esta pantalla / Crear partida LAN / Unirse a partida LAN
///   PLAYERS  Unirse con cada dispositivo y START → la casa (local, o host de una partida LAN)
///   BROWSE   Partidas encontradas en la red + escribir la IP a mano
///   CLIENT   Conectado a un host: los jugadores de este equipo piden lugar
/// Todas se manejan con teclado, mando o tocando (ui_list y ui_corner_button de scr_ui_draw).
/// Las funciones menu_main_* se ejecutan como obj_menu_controller.

enum MENU_SCREEN { MAIN, PLAYERS, BROWSE, CLIENT }

/// @desc Create del menú.
function menu_main_init() {
    dialog_id = -1;   // pedido de get_string_async (IP a mano)
    main_list = ui_list_create([
        { label: "Jugar en esta pantalla", act: "local" },
        { label: "Crear partida LAN",      act: "host" },
        { label: "Unirse a partida LAN",   act: "join" },
    ]);
    browse_list = ui_list_create([], 0.32);
    // Si se vuelve al menú con una partida armada, se sigue donde estaba.
    if (net_is_client()) screen = global.net.connected ? MENU_SCREEN.CLIENT : MENU_SCREEN.BROWSE;
    else if (net_is_host() || array_length(global.match.players_joined) > 0) screen = MENU_SCREEN.PLAYERS;
    else screen = MENU_SCREEN.MAIN;
}

/// @desc Vuelve a la primera pantalla, sin red.
function menu_goto_main() {
    net_close();
    global.net.status = "";
    screen = MENU_SCREEN.MAIN;
}

/// @desc ¿Volver? (Esc / atrás / B, o tocar [ VOLVER ] arriba a la derecha)
function menu_main_back() {
    return ui_back_pressed() || ui_button_tapped(ui_corner_button_rect(true));
}

/// @desc Pantalla de unirse: B de un mando que YA está unido saca solo a ese jugador (sin instancias en el
///       menú, la lista se compacta en el momento). B de un mando sin unir, Esc o [ VOLVER ] = volver.
function menu_main_leave() {
    var _g = gamepad_any_pressed(INPUT_PAD_BACK);
    var _i = (_g >= 0) ? lobby_find_device("gamepad", _g) : -1;
    if (_i < 0) return false;
    lobby_leave(_i);
    lobby_remove_left();
    return true;
}

/// @desc Step del menú.
function menu_main_step() {
    switch (screen) {
        case MENU_SCREEN.MAIN:
            var _pick = ui_list_step(main_list);
            if (_pick < 0) break;
            switch (main_list.items[_pick].act) {
                case "local": net_close(); screen = MENU_SCREEN.PLAYERS; break;
                case "host":  if (net_host_start()) screen = MENU_SCREEN.PLAYERS; break;   // si no, el motivo queda en pantalla
                case "join":  net_client_browse(); screen = MENU_SCREEN.BROWSE; break;
            }
            break;

        case MENU_SCREEN.PLAYERS:
            if (menu_main_leave()) break;   // B de un mando unido: se va SOLO ese jugador
            if (menu_main_back()) { lobby_reset(); menu_goto_main(); break; }
            lobby_scan_join();
            // Cualquier jugador unido puede seguir a la casa con START (Enter, Start del mando o el botón táctil).
            if (array_length(global.match.players_joined) > 0 && lobby_any_start_pressed()) room_goto(rm_lobby);
            break;

        case MENU_SCREEN.BROWSE:
            if (menu_main_back()) { menu_goto_main(); break; }
            menu_browse_refresh();
            var _pick = ui_list_step(browse_list);
            if (_pick < 0) break;
            var _item = browse_list.items[_pick];
            switch (_item.act) {
                case "host": net_client_connect(_item.ip); screen = MENU_SCREEN.CLIENT; break;
                case "ip":   dialog_id = get_string_async("IP del host (aparece en su pantalla):", global.net.host_ip); break;
                case "back": menu_goto_main(); break;
            }
            break;

        case MENU_SCREEN.CLIENT:
            // Sin socket = no se pudo conectar o se cortó: a la lista, con el motivo en pantalla.
            if (menu_main_back()) { net_client_lost(""); screen = MENU_SCREEN.BROWSE; break; }
            if (global.net.tcp < 0 && !net_client_reconnecting()) { screen = MENU_SCREEN.BROWSE; break; }
            break;
    }
}

/// @desc Arma las filas de la búsqueda: una por partida encontrada + IP a mano + volver.
function menu_browse_refresh() {
    var _items = [];
    var _hosts = global.net.hosts;
    for (var i = 0; i < array_length(_hosts); i++) {
        var _h = _hosts[i];
        var _label = "Partida en " + string(_h.name) + "  (" + string(_h.players) + "/" + string(_h.max) + ")  " + _h.ip;
        if (_h.ver != NET_VERSION) _label += "  [otra versión]";
        array_push(_items, { label: _label, act: "host", ip: _h.ip });
    }
    array_push(_items, { label: "Escribir la IP a mano", act: "ip" });
    array_push(_items, { label: "Volver", act: "back" });
    browse_list.items = _items;
}

/// @desc Async - Dialog: llegó la IP escrita a mano.
function menu_main_dialog() {
    if (async_load[? "id"] != dialog_id) return;
    dialog_id = -1;
    if (!async_load[? "status"]) return;   // canceló
    var _ip = string_trim(async_load[? "result"]);
    if (_ip == "") return;
    net_client_connect(_ip);
    screen = MENU_SCREEN.CLIENT;
}

// =============================================================================
// DIBUJO (Draw GUI)
// =============================================================================

function menu_main_draw() {
    switch (screen) {
        case MENU_SCREEN.MAIN:
            ui_draw_title("RACOON RUMBLE", 0.15);
            ui_list_draw(main_list);
            if (global.net.status != "") ui_draw_body(global.net.status, 0.62, c_orange);
            ui_draw_body(touch_is_mobile() ? "Tocá una opción" : "W/S + Enter, A del mando, o tocá una opción", 0.85, c_gray);
            break;

        case MENU_SCREEN.PLAYERS:
            menu_draw_players();
            ui_button_draw(ui_corner_button_rect(true), "[ VOLVER ]");
            break;

        case MENU_SCREEN.BROWSE:
            ui_draw_title("UNIRSE A PARTIDA LAN", 0.12);
            ui_draw_body(global.net.status, 0.22, c_orange);
            ui_list_draw(browse_list);
            ui_draw_body("Los dos equipos tienen que estar en la misma red Wi-Fi", 0.9, c_gray);
            ui_button_draw(ui_corner_button_rect(true), "[ VOLVER ]");
            break;

        case MENU_SCREEN.CLIENT:
            menu_draw_client();
            ui_button_draw(ui_corner_button_rect(true), "[ VOLVER ]");
            break;
    }
}

/// @desc Pantalla de unirse (local u host LAN).
function menu_draw_players() {
    var _n = array_length(global.match.players_joined);
    if (net_is_host()) {
        ui_draw_title("PARTIDA LAN ABIERTA", 0.12);
        var _ip = global.net.my_ip;
        var _where_ip = touch_is_mobile() ? "Ajustes > Wi-Fi" : "'ipconfig'";
        ui_draw_body("IP de este equipo: " + (_ip != "" ? _ip : "(buscala en " + _where_ip + ")"), 0.22, MENU_COLOR);
        ui_draw_body("En el otro equipo: Unirse a partida LAN", 0.27);
        var _remote = 0;
        for (var i = 0; i < _n; i++) if (global.match.players_joined[i].device_type == "net") _remote++;
        ui_draw_body("Unidos: " + string(_n) + "  (por la red: " + string(_remote) + ")", 0.53);
    } else {
        ui_draw_title("JUGAR EN ESTA PANTALLA", 0.12);
        ui_draw_body("Unidos: " + string(_n), 0.53);
    }
    if (touch_is_mobile()) {
        ui_draw_body("Tocá la pantalla para unirte", 0.4);
        ui_draw_body("Botón START: ir a la casa", 0.62);
    } else {
        ui_draw_body("Presioná ESPACIO (teclado) o A (mando) para unirte", 0.4);
        if (touch_enabled()) ui_draw_body("Celular: tocá la pantalla para unirte", 0.46);
        ui_draw_body("START (Enter) para ir a la casa", 0.62);
        ui_draw_body("Mando unido: B para salir de la lista", 0.68, c_gray);
    }
}

/// @desc Pantalla del cliente conectado.
function menu_draw_client() {
    var _net = global.net;
    ui_draw_title("PARTIDA LAN", 0.12);
    ui_draw_body(_net.status, 0.22, _net.connected ? MENU_COLOR : c_orange);
    if (net_client_reconnecting()) {
        ui_draw_body("Reintentando conectar a " + _net.host_ip + "...", 0.3, c_gray);
        return;
    }
    if (!_net.connected) return;

    var _lines = [];
    var _lp = _net.local_players;
    if (array_length(_lp) == 0) {
        array_push(_lines, touch_is_mobile() ? "Tocá la pantalla para unirte" : "Presioná ESPACIO / A o tocá la pantalla para unirte");
    } else {
        for (var i = 0; i < array_length(_lp); i++) {
            var _pi = net_client_player_index(i);
            if (_lp[i].key == -2)  array_push(_lines, "No había lugar para este jugador");
            else if (_pi < 0)      array_push(_lines, "Pidiendo lugar...");
            else array_push(_lines, "Estás en la partida: Jugador " + string(_pi + 1) + " ("
                                    + global.player_palette[_net.remote.list[_pi].color].name + ")");
        }
    }
    array_push(_lines, "Jugadores en la partida: " + string(array_length(_net.remote.list)));
    switch (_net.remote.where) {
        case "menu":  array_push(_lines, "El host está en el menú"); break;
        case "lobby": array_push(_lines, "El host está en la Casa de los Fans"); break;
        case "match": array_push(_lines, "Se está jugando en el host"); break;
    }
    ui_draw_body_list(_lines, 0.35);
}
