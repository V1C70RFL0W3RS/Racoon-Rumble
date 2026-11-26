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
function lobby_set_profile(_i, _info) {
    var _e = global.match.players_joined[_i];
    var _remote = (_e.device_type == "net");
    _e.profile_id = _remote ? -1 : _info.profile_id;   // un perfil de otro equipo no existe en este dispositivo
    _e.name  = _info.name;
    _e.title = _info.title;
    if (_remote) _e.owned_hats = variable_clone(_info.hats);
    else struct_remove(_e, "owned_hats");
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
    var _p = player_local_profile(_i);
    if (_p == undefined) return;
    var _e = global.match.players_joined[_i];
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
