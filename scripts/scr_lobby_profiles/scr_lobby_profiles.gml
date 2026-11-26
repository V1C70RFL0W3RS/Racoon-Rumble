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

/// @desc Nombre que se muestra: el de su perfil, o "Invitado N".
function player_display_name(_i) {
    var _e = global.match.players_joined[_i];
    var _n = _e[$ "name"] ?? "";
    return (_n != "") ? _n : text("lobby.guest", { n: _i + 1 });
}

// =============================================================================
// SELECTOR SOBRE LA CABEZA (uno por dispositivo de ESTE equipo que todavía elige)
// global.house_pick = { list: [{ dev: [tipo, índice], cursor, rep }], menu: ui_menu (el teclado de "+ Nuevo") }
// Lo maneja el dispositivo dueño del jugador: en local y en el host, sus jugadores; en un cliente LAN, los suyos
// (y le manda al host el perfil elegido). Mientras elige, su mapache no recibe input (player_input_blocked y lo que
// manda el cliente).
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

/// @desc ¿Ese dispositivo no tiene que mover su mapache? (eligiendo, escribiendo o recién eligió)
function house_input_blocked(_dev) {
    if (house_pick_active(_dev)) return true;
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
///       elige sobre su cabeza (mientras tanto es invitado).
function house_pick_on_join(_dev) {
    var _active = profile_get(global.profiles.active);
    if (_active != undefined && array_contains(house_pick_options(_dev), _active.id)) {
        house_set_device_profile(_dev, profile_player_info(_active));
        return;
    }
    if (!house_pick_active(_dev)) array_push(global.house_pick.list, { dev: _dev, cursor: 0, rep: { dir: 0, timer: 0 }, fresh: true });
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

/// @desc Elegir una opción del selector: un perfil, Invitado (se cierra) o + Nuevo (abre el teclado; uno a la vez).
function house_pick_choose(_dev, _opt) {
    var _k = house_pick_find(_dev);
    if (_k < 0) return;
    if (_opt == HOUSE_PICK_NEW) {
        var _m = global.house_pick.menu;
        if (ui_menu_top(_m) != undefined) { ui_sfx("error"); return; }   // otro está escribiendo: espera
        _m.owner = _dev;
        ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: profile_random_name(),
            on_ok: method({ dev: _dev }, function(_menu, _name) {
                var _err = profile_name_error(_name, -1, true);
                if (_err != "") return _err;
                var _p = profile_get(profile_create(_name));
                house_set_device_profile(dev, profile_player_info(_p));
                var _k2 = house_pick_find(dev);
                if (_k2 >= 0) array_delete(global.house_pick.list, _k2, 1);
                house_pick_hold(dev);
                ui_menu_pop(_menu);
                return "";
            }),
            on_cancel: function(_menu) { ui_menu_pop(_menu); } }));   // vuelve al selector
        return;
    }
    house_set_device_profile(_dev, (_opt == HOUSE_PICK_GUEST) ? profile_guest_info() : profile_player_info(profile_get(_opt)));
    array_delete(global.house_pick.list, _k, 1);
    house_pick_hold(_dev);
}

/// @desc ¿El teclado de "+ Nuevo" está abierto para ese dispositivo?
function house_pick_typing(_dev) {
    var _m = global.house_pick.menu;
    return ui_menu_top(_m) != undefined && _m.owner != undefined && _m.owner[0] == _dev[0] && _m.owner[1] == _dev[1];
}

/// @desc Un frame de los selectores y del teclado de la casa. Lo llama obj_lobby_controller (también en el cliente).
function house_pick_step() {
    var _hp = global.house_pick;
    for (var i = array_length(_hp.hold) - 1; i >= 0; i--) if (--_hp.hold[i].frames <= 0) array_delete(_hp.hold, i, 1);
    if (pause_input_blocked()) return;   // con la pausa abierta, ni el selector ni el teclado leen nada
    var _devs = house_local_devices();
    // El teclado de "+ Nuevo" se cierra si su dueño ya no elige (se fue, se cortó, cambió de mando).
    if (ui_menu_top(_hp.menu) != undefined) {
        if (_hp.menu.owner == undefined || house_pick_find(_hp.menu.owner) < 0) {
            while (ui_menu_top(_hp.menu) != undefined) ui_menu_pop(_hp.menu);
        } else {
            ui_menu_step(_hp.menu);
        }
    }
    for (var i = array_length(_hp.list) - 1; i >= 0; i--) {
        var _p = _hp.list[i];
        var _here = false;   // se fue (o se cortó): fuera su selector
        for (var k = 0; k < array_length(_devs); k++) if (_devs[k][0] == _p.dev[0] && _devs[k][1] == _p.dev[1]) _here = true;
        if (!_here) {
            array_delete(_hp.list, i, 1);
            if (ui_menu_top(_hp.menu) != undefined && house_pick_typing(_p.dev)) while (ui_menu_top(_hp.menu) != undefined) ui_menu_pop(_hp.menu);
            continue;
        }
        if (_p[$ "fresh"] ?? false) { _p.fresh = false; continue; }   // el botón de unirse (= Saltar) no confirma
        if (house_pick_typing(_p.dev)) continue;
        var _opts = house_pick_options(_p.dev);
        _p.cursor = clamp(_p.cursor, 0, array_length(_opts) - 1);
        var _in = input_read_device(_p.dev[0], _p.dev[1]);
        if (nav_repeat(_p.rep, _in.move_x) && _in.move_x != 0) {
            _p.cursor = (_p.cursor + _in.move_x + array_length(_opts)) mod array_length(_opts);
            ui_sfx("move");
        }
        if (_in.jump_pressed) { ui_sfx("confirm"); house_pick_choose(_p.dev, _opts[_p.cursor]); }
    }
}

/// @desc Texto de una opción del selector.
function house_pick_label(_opt) {
    if (_opt == HOUSE_PICK_GUEST) return text("lobby.pick_guest");
    if (_opt == HOUSE_PICK_NEW) return text((ui_menu_top(global.house_pick.menu) != undefined) ? "lobby.pick_wait" : "lobby.pick_new");
    var _p = profile_get(_opt);
    return (_p != undefined) ? _p.name : "?";
}

/// @desc player_index del jugador de ese dispositivo de este equipo, o -1.
function house_device_player(_dev) {
    if (net_is_client()) {
        var _l = net_client_local_index(_dev[0], _dev[1]);
        return (_l >= 0) ? net_client_player_index(_l) : -1;
    }
    return lobby_find_device(_dev[0], _dev[1]);
}

/// @desc Draw GUI de la casa: el nombre sobre cada mapache y, en los que eligen, "< NOMBRE >" con la ayuda.
function house_pick_draw() {
    var _picking = [];
    var _hp = global.house_pick;
    for (var i = 0; i < array_length(_hp.list); i++) {
        var _pi = house_device_player(_hp.list[i].dev);
        if (_pi >= 0) _picking[_pi] = _hp.list[i];
    }
    draw_set_font(fnt_body);
    draw_set_halign(fa_center);
    draw_set_valign(fa_bottom);
    with (obj_player) {
        if (player_index < 0 || player_index >= array_length(global.match.players_joined)) continue;
        var _gx = world_to_gui_x(x), _gy = world_to_gui_y(bbox_top) - HOUSE_NAME_GAP;
        var _p = (player_index < array_length(_picking)) ? _picking[player_index] : undefined;
        if (is_struct(_p)) {
            var _opts = house_pick_options(_p.dev);
            var _t = "<  " + house_pick_label(_opts[clamp(_p.cursor, 0, array_length(_opts) - 1)]) + "  >";
            ui_draw_hint_at(text("lobby.pick_hint"), _gx, _gy);
            draw_set_font(fnt_body);
            draw_set_halign(fa_center);
            draw_set_valign(fa_bottom);
            draw_text_colour(_gx + 1, _gy - HOUSE_NAME_LINE + 1, _t, c_black, c_black, c_black, c_black, 1);
            draw_text_colour(_gx, _gy - HOUSE_NAME_LINE, _t, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, 1);
        } else {
            var _n = player_display_name(player_index);
            draw_text_colour(_gx + 1, _gy + 1, _n, c_black, c_black, c_black, c_black, 0.8);
            draw_text_colour(_gx, _gy, _n, c_white, c_white, c_white, c_white, 0.9);
        }
    }
    draw_set_valign(fa_top);
    draw_set_halign(fa_left);
}

/// @desc El teclado de "+ Nuevo" encima de todo lo de la casa (al final del Draw GUI de obj_lobby_controller).
function house_pick_draw_menu() {
    var _hp = global.house_pick;
    if (ui_menu_top(_hp.menu) != undefined) {
        draw_set_alpha(0.7);
        draw_rectangle_colour(0, 0, display_get_gui_width(), display_get_gui_height(), c_black, c_black, c_black, c_black, false);
        draw_set_alpha(1);
        ui_menu_draw(_hp.menu);
    }
}
