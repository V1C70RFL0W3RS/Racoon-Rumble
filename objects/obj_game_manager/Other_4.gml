/// @description Room Start Event

if (!variable_global_exists("screen_fade")) global.screen_fade = 0;
global.screen_fade = max(global.screen_fade, UI_ROOM_TV_ON);   // cada room entra como una tele que se prende

var _spawn_points = [];
with (obj_spawn_point) array_push(_spawn_points, id);

array_shuffle_ext(_spawn_points);

var _participants = net_is_client() ? [] : match_current_participants();   // LAN: el cliente solo ve marionetas
if (instance_exists(obj_lobby_tube)) {
    // Lobby con tubo: todos llegan por él, de a uno y en ragdoll (scr_lobby, LLEGADA POR EL TUBO).
    for (var i = 0; i < array_length(_participants); i++) lobby_tube_enqueue(_participants[i]);
} else if (array_length(_spawn_points) > 0) {
    for (var i = 0; i < array_length(_participants); i++) {
        var _sp = _spawn_points[i mod array_length(_spawn_points)];
        try {
            // DECISIÓN: player_index va en el struct, así ya existe en el Create (lo necesita el
            // equipamiento para ponerle el gorro del lobby).
            instance_create_layer(_sp.x, _sp.y, "layer_players", obj_player,
                                  { player_index: _participants[i] });
        } catch (_err) {
            debug_create_error = string(_err.message);
        }
    }
}

// Casquillos: un solo controlador por room de juego (ver scr_fx, CASQUILLOS).
if (layer_exists("layer_effects")) instance_create_layer(0, 0, "layer_effects", obj_fx_shells);

// Atajos de prueba (solo DEBUG_SHORTCUTS): el paso que quedó pendiente para esta room.
debug_shortcuts_room_start();

net_host_room_start();   // LAN: los clientes vienen a esta room
