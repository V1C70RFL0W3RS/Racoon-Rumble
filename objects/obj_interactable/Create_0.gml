// Base de todo lo que se USA (no se agarra): PC del host, ropero; a futuro botones, máquinas...
// Ver scr_interact. Lo propio de cada tipo va en el hijo (como en obj_holdable, ADR-003).

users     = [];               // jugadores que lo están usando ahora
max_users = 1;                // cuántos a la vez (el ropero: todos)
use_slot  = INTERACT_ANYONE;  // quién puede usarlo: INTERACT_ANYONE, INTERACT_HOST o 0..7

// Menú de opciones (ver scr_menu_options). El hijo lo llena. El cursor es de cada jugador.
menu       = [];
menu_title = "";

// Asientos: si tiene, quien lo usa queda SENTADO en uno (pies en [dx, dy] respecto del objeto) y
// el alcance se mide a cada asiento libre. Vacío = el usuario se queda donde está (PC, ropero).
seats       = [];
seat_facing = 1;   // hacia dónde mira quien se sienta
use_hint    = "Agarrar: usar";

image_speed = 0;   // frame 0 = libre, frame 1 = en uso (lo cambian interact_begin/end)
