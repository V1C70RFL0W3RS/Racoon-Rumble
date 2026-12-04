/// @file scr_lobby_profiles
/// PERFIL DE CADA JUGADOR EN LA CASA (plan_perfiles.md §6.2–6.3). Un jugador unido (players_joined[i]) lleva:
///   profile_id  perfil de ESTE dispositivo (-1 = invitado o jugador de otro equipo LAN)
///   name, title lo que se muestra (viaja por la red)
///   owned_hats  gorros que tiene un jugador REMOTO (los manda su equipo; ver hats_owned_by)
/// Al unirse, el primero de cada equipo entra con el perfil activo; los demás eligen sobre su cabeza (selector,
/// más abajo). El host aplica todo con lobby_set_profile (un cliente manda "profile", scr_net).

// =============================================================================
// PERFIL → JUGADOR
// =============================================================================

/// @desc Lo que un perfil le pone a su jugador: { profile_id, name, title, color, hat (ID), hats (IDs) }.
function profile_player_info(_p) {
    return { profile_id: _p.id, name: _p.name, title: _p.title, color: _p.color, hat: _p.hat, hats: variable_clone(_p.hats) };
}

/// @desc Un invitado: sin perfil ni nombre (se muestra "Invitado N"); color el que ya tiene; gorros iniciales.
function profile_guest_info() {
    var _hats = [];
    var _start = hats_with_source("start");
    for (var i = 0; i < array_length(_start); i++) array_push(_hats, hat_id(_start[i]));
    return { profile_id: -1, name: "", title: "", color: -1, hat: "", hats: _hats };
}

/// @desc ÚNICO lugar donde un jugador unido toma un perfil (o pasa a invitado). Host o local.
///       El color del perfil si está libre (si no, se queda con el suyo); su gorro si lo tiene (si no, sin gorro).
///       _look = false: solo nombre, título y gorros (un cliente que vuelve a unirse en plena ronda no cambia de
///       color ni pierde lo que tiene en la cabeza).
function lobby_set_profile(_i, _info, _look = true) {
    var _e = global.match.players_joined[_i];
    var _remote = (_e.device_type == "net");
    _e.profile_id = _remote ? -1 : _info.profile_id;   // un perfil de otro equipo no existe en este dispositivo
    _e.name  = _info.name;
    _e.title = _info.title;
    if (_remote) _e.owned_hats = variable_clone(_info.hats);
    else struct_remove(_e, "owned_hats");
    net_players_changed();
    if (!_look) return;
    if (_info.color >= 0 && _info.color < array_length(global.player_palette) && !palette_is_taken(_info.color, _i)) {
        _e.color_index = _info.color;
    }
    var _owned = hats_owned_by(_e);
    var _hat = hat_index_of(_info.hat);
    if (_hat >= 1 && array_contains(_owned, _hat)) _e.hat_index = _hat;
    else if (!array_contains(_owned, _e.hat_index)) _e.hat_index = 0;
    net_players_changed();
    with (obj_player) if (player_index == _i) player_equip_lobby_hat();
}

/// @desc El perfil de este dispositivo que usa el jugador _i, o undefined (invitado o remoto).
function player_local_profile(_i) {
    var _e = global.match.players_joined[_i];
    if (_e.device_type == "net") return undefined;
    return profile_get(_e[$ "profile_id"] ?? -1);
}

/// @desc El ropero cambió el color o el gorro del jugador _i: si tiene perfil de este dispositivo, se guarda.
function lobby_profile_remember(_i) {
    var _e = global.match.players_joined[_i];
    if (_e.device_type == "net") { net_host_send_look(_i); return; }   // lo guarda su equipo (scr_net)
    var _p = player_local_profile(_i);
    if (_p == undefined) return;
    _p.color = _e.color_index;
    _p.hat = hat_id(_e.hat_index);
    profile_changed();
}

/// @desc Nombre que se muestra: el de su perfil, o "Invitado N". Si un jugador anterior de la partida se llama
///       igual (en LAN cada equipo puede traer su "BRYAN"), lleva un número: "BRYAN (2)", "BRYAN (3)".
///       DECISIÓN: solo al mostrar; el nombre del perfil y lo que viaja por la red no cambian. Todos los equipos
///       ven players_joined en el mismo orden, así que todos numeran igual sin mandar nada más.
function player_display_name(_i) {
    var _pj = global.match.players_joined;
    var _n = _pj[_i][$ "name"] ?? "";
    if (_n == "") return text("lobby.guest", { n: _i + 1 });
    var _k = 1;
    for (var j = 0; j < _i; j++) if ((_pj[j][$ "name"] ?? "") == _n) _k++;
    return (_k == 1) ? _n : text("lobby.name_dup", { name: _n, n: _k });
}

// =============================================================================
// ELEGIR PERFIL AL UNIRSE: un MENÚ EN PANTALLA "¿Quién juega?" (pedido del usuario), de a uno.
// global.house_pick = { list: [{ dev: [tipo, índice] }] (la fila de los que eligen), menu: ui_menu (dueño = el
// control del que elige; también su teclado de "+ Nuevo"), hold: [...] (recién eligieron) }.
// Lo maneja el dispositivo dueño del jugador: en local y en el host, sus jugadores; en un cliente LAN, los suyos
// (y le manda al host el perfil elegido). Mientras está en la fila, su mapache no recibe input (player_input_blocked
// y lo que manda el cliente).
// =============================================================================

#macro HOUSE_PICK_GUEST -1   // opción "Invitado"
#macro HOUSE_PICK_NEW   -2   // opción "+ Nuevo"

function house_pick_reset() {
    global.house_pick = { list: [], menu: ui_menu_create(), hold: [] };   // hold: [{ dev, frames }] recién eligieron
}

/// @desc Unos frames sin input después de elegir: el Saltar que confirmó no hace saltar al mapache.
function house_pick_hold(_dev) {
    array_push(global.house_pick.hold, { dev: _dev, frames: HOUSE_PICK_HOLD_FRAMES });
}

/// @desc ¿Ese dispositivo no tiene que mover su mapache? (eligiendo, escribiendo, recién eligió o en la teletienda)
function house_input_blocked(_dev) {
    if (house_pick_active(_dev) || shop_device_busy(_dev)) return true;
    var _h = global.house_pick.hold;
    for (var i = 0; i < array_length(_h); i++) if (_h[i].dev[0] == _dev[0] && _h[i].dev[1] == _dev[1]) return true;
    return false;
}

/// @desc Posición del selector de ese dispositivo en la lista, o -1.
function house_pick_find(_dev) {
    var _l = global.house_pick.list;
    for (var i = 0; i < array_length(_l); i++) if (_l[i].dev[0] == _dev[0] && _l[i].dev[1] == _dev[1]) return i;
    return -1;
}

/// @desc ¿Ese dispositivo está eligiendo perfil (o escribiendo el nombre de uno nuevo)?
function house_pick_active(_dev) {
    return house_pick_find(_dev) >= 0;
}

/// @desc ¿El jugador _i no tiene que moverse porque está eligiendo? (Step de obj_player; a los remotos los frena su equipo.)
function player_input_blocked(_i) {
    var _e = global.match.players_joined[_i];
    return _e.device_type != "net" && house_input_blocked([_e.device_type, _e.device_index]);
}

/// @desc Perfil que usa el jugador de ese dispositivo de ESTE equipo (-1 = ninguno).
function house_device_profile(_dev) {
    if (net_is_client()) {
        var _l = net_client_local_index(_dev[0], _dev[1]);
        return (_l >= 0) ? (global.net.local_players[_l][$ "profile_id"] ?? -1) : -1;
    }
    var _i = lobby_find_device(_dev[0], _dev[1]);
    return (_i >= 0) ? (global.match.players_joined[_i][$ "profile_id"] ?? -1) : -1;
}

/// @desc Dispositivos de ESTE equipo que están en la partida (los que se unieron y no se fueron).
function house_local_devices() {
    var _out = [];
    if (net_is_client()) {
        var _lp = global.net.local_players;
        for (var i = 0; i < array_length(_lp); i++) if (_lp[i].key != -2) array_push(_out, [_lp[i].device_type, _lp[i].device_index]);
        return _out;
    }
    var _pj = global.match.players_joined;
    for (var i = 0; i < array_length(_pj); i++) {
        if (_pj[i].device_type != "net" && _pj[i].device_type != "dummy" && !(_pj[i][$ "left"] ?? false)) {
            array_push(_out, [_pj[i].device_type, _pj[i].device_index]);
        }
    }
    return _out;
}

/// @desc Opciones del selector de _dev: perfiles que ningún OTRO jugador de este equipo usa, Invitado y (si hay
///       lugar) + Nuevo.
function house_pick_options(_dev) {
    var _used = [];
    var _devs = house_local_devices();
    for (var i = 0; i < array_length(_devs); i++) {
        if (_devs[i][0] == _dev[0] && _devs[i][1] == _dev[1]) continue;
        var _pid = house_device_profile(_devs[i]);
        if (_pid >= 0) array_push(_used, _pid);
    }
    var _out = [];
    var _list = global.profiles.list;
    for (var i = 0; i < array_length(_list); i++) if (!array_contains(_used, _list[i].id)) array_push(_out, _list[i].id);
    array_push(_out, HOUSE_PICK_GUEST);
    if (profiles_count() < PROFILE_MAX) array_push(_out, HOUSE_PICK_NEW);
    return _out;
}

/// @desc Un dispositivo de este equipo se unió: si nadie de este equipo usa el perfil activo, entra con él; si no,
///       a la fila del menú "¿Quién juega?" (mientras tanto es invitado y no se mueve).
function house_pick_on_join(_dev) {
    var _active = profile_get(global.profiles.active);
    if (_active != undefined && array_contains(house_pick_options(_dev), _active.id)) {
        house_set_device_profile(_dev, profile_player_info(_active));
        return;
    }
    if (!house_pick_active(_dev)) array_push(global.house_pick.list, { dev: _dev });
}

/// @desc Aplica un perfil (o invitado) al jugador de ese dispositivo. En un cliente: lo recuerda y se lo manda al host.
function house_set_device_profile(_dev, _info) {
    if (net_is_client()) {
        var _l = net_client_local_index(_dev[0], _dev[1]);
        if (_l < 0) return;
        global.net.local_players[_l].profile_id = _info.profile_id;
        global.net.local_players[_l].chosen = true;
        net_client_send_profile(_l);
        return;
    }
    var _i = lobby_find_device(_dev[0], _dev[1]);
    if (_i >= 0) lobby_set_profile(_i, _info);
}

/// @desc Elegir una opción: un perfil o Invitado (se cierra el menú y pasa el siguiente que espera) o + Nuevo (el
///       teclado, encima del menú; Cancelar vuelve a la lista).
function house_pick_choose(_dev, _opt) {
    var _k = house_pick_find(_dev);
    if (_k < 0) return;
    var _m = global.house_pick.menu;
    if (_opt == HOUSE_PICK_NEW) {
        _m.owner = _dev;
        ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new",
            on_ok: method({ dev: _dev }, function(_menu, _name) {
                var _err = profile_name_error(_name, -1, true);
                if (_err != "") return _err;
                house_pick_done(dev, profile_player_info(profile_get(profile_create(_name))));
                return "";
            }),
            on_cancel: function(_menu) { ui_menu_pop(_menu); } }));   // vuelve a la lista
        return;
    }
    house_pick_done(_dev, (_opt == HOUSE_PICK_GUEST) ? profile_guest_info() : profile_player_info(profile_get(_opt)));
}

/// @desc Ese dispositivo terminó de elegir: se aplica, sale de la fila y se cierra su menú (si era el suyo).
function house_pick_done(_dev, _info) {
    house_set_device_profile(_dev, _info);
    var _k = house_pick_find(_dev);
    if (_k >= 0) array_delete(global.house_pick.list, _k, 1);
    house_pick_hold(_dev);
    var _m = global.house_pick.menu;
    if (_m.owner != undefined && _m.owner[0] == _dev[0] && _m.owner[1] == _dev[1]) house_pick_close_menu();
}

function house_pick_close_menu() {
    var _m = global.house_pick.menu;
    while (ui_menu_top(_m) != undefined) ui_menu_pop(_m);
    _m.owner = undefined;
}

/// @desc ¿El teclado de "+ Nuevo" está abierto para ese dispositivo?
function house_pick_typing(_dev) {
    var _m = global.house_pick.menu;
    return ui_menu_top(_m) != undefined && ui_menu_top(_m)[$ "id"] == "keyboard"
        && _m.owner != undefined && _m.owner[0] == _dev[0] && _m.owner[1] == _dev[1];
}

/// @desc Nombre del control de un dispositivo, para que cada uno sepa que el menú es suyo ("Mando 2", "Teclado").
function house_device_label(_dev) {
    switch (_dev[0]) {
        case "keyboard":  return text("lobby.dev_keyboard");
        case "keyboard2": return text("lobby.dev_keyboard2");
        case "gamepad":   return text("lobby.dev_gamepad", { n: _dev[1] + 1 });
        case "touch":     return text("lobby.dev_touch");
    }
    return "";
}

/// @desc Pantalla "¿Quién juega?" para el control _dev: un botón por perfil libre, Invitado y + Nuevo. Se rearma
///       si cambian las opciones (otro tomó un perfil, se creó uno).
function menu_screen_house_pick(_dev) {
    var _s = { id: "house_pick", title: "lobby.pick_title", dev: _dev, built: "", focus: 0 };
    _s.refresh = function(_sc) {
        var _opts = house_pick_options(_sc.dev);
        var _key = json_stringify(_opts);
        if (_sc.built == _key) return;
        _sc.built = _key;
        var _items = [];
        for (var i = 0; i < array_length(_opts); i++) {
            var _o = _opts[i];
            var _f = method({ dev: _sc.dev, opt: _o }, function(_m) { house_pick_choose(dev, opt); });
            if (_o == HOUSE_PICK_GUEST)    array_push(_items, ui_button("lobby.pick_guest", _f));
            else if (_o == HOUSE_PICK_NEW) array_push(_items, ui_button("lobby.pick_new", _f));
            else                           array_push(_items, ui_button(profile_get(_o).name, _f, { raw: true }));
        }
        _sc.items = _items;
        _sc.focus = clamp(_sc.focus, 0, array_length(_items) - 1);
    };
    _s.on_back = function(_m) { };   // hay que elegir (Invitado está a un botón)
    _s.draw_extra = function(_m) {
        var _sc = ui_menu_top(_m);
        var _i = house_device_player(_sc.dev);
        ui_draw_body(text("lobby.pick_who", { jugador: (_i >= 0) ? _i + 1 : "?", control: house_device_label(_sc.dev) }), 0.23, TV_COL_GOLD);
    };
    _s.refresh(_s);
    return _s;
}

/// @desc Un frame de la elección de perfil. De a uno: el primero de la fila tiene el menú en pantalla (con su
///       control como dueño); los demás esperan quietos. Lo llama obj_lobby_controller (también en el cliente).
function house_pick_step() {
    var _hp = global.house_pick;
    for (var i = array_length(_hp.hold) - 1; i >= 0; i--) if (--_hp.hold[i].frames <= 0) array_delete(_hp.hold, i, 1);
    // Fuera de la fila los que ya no están (se fueron, se cortaron, cambiaron de mando); su menú se cierra.
    var _devs = house_local_devices();
    for (var i = array_length(_hp.list) - 1; i >= 0; i--) {
        var _d = _hp.list[i].dev, _here = false;
        for (var k = 0; k < array_length(_devs); k++) if (_devs[k][0] == _d[0] && _devs[k][1] == _d[1]) _here = true;
        if (!_here) array_delete(_hp.list, i, 1);
    }
    var _m = _hp.menu;
    if (ui_menu_top(_m) != undefined && (_m.owner == undefined || house_pick_find(_m.owner) < 0)) house_pick_close_menu();
    if (array_length(_hp.list) == 0) return;
    if (ui_menu_top(_m) == undefined) {
        // Le toca al primero de la fila. Este frame solo se abre: el botón con el que se unió (= confirmar) no elige.
        _m.owner = _hp.list[0].dev;
        ui_menu_push(_m, menu_screen_house_pick(_hp.list[0].dev));
        return;
    }
    if (pause_input_blocked()) return;   // con la pausa abierta, el menú no lee nada
    ui_menu_step(_m);
}

/// @desc player_index del jugador de ese dispositivo de este equipo, o -1.
function house_device_player(_dev) {
    if (net_is_client()) {
        var _l = net_client_local_index(_dev[0], _dev[1]);
        return (_l >= 0) ? net_client_player_index(_l) : -1;
    }
    return lobby_find_device(_dev[0], _dev[1]);
}

/// @desc El menú de elegir perfil (y su teclado) encima de todo lo de la casa, con la casa oscurecida detrás
///       (al final del Draw GUI de obj_lobby_controller).
function house_pick_draw_menu() {
    var _hp = global.house_pick;
    if (ui_menu_top(_hp.menu) == undefined) return;
    draw_set_alpha(0.7);
    draw_rectangle_colour(0, 0, display_get_gui_width(), display_get_gui_height(), c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    ui_menu_draw(_hp.menu);
}
