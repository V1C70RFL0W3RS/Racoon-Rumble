event_inherited(); // inicializa: users, max_users, use_slot, menu, seats, use_hint...

// Sofá del lobby: cuando TODOS los jugadores están sentados (mínimo LOBBY_MIN_PLAYERS) empieza la
// partida (obj_lobby_controller). Tiene tantos asientos como el máximo de jugadores que eligió el
// host: si lo cambia, el sofá crece o se achica (Step). Sin menú: sentarse = usarlo, saltar = pararse.
use_hint    = "Agarrar: sentarse";
seat_facing = 1;
sofa_set_seats(id, lobby_get_max_players());
