// Unirse ya estando en el lobby: el jugador nuevo llega por el tubo, como todos.
var _new = lobby_scan_join();
for (var i = 0; i < array_length(_new); i++) lobby_tube_enqueue(_new[i]);

lobby_respawn_dead();   // quien muere en el lobby vuelve por el tubo

// Todos sentados en el sofá (mínimo LOBBY_MIN_PLAYERS): cuenta regresiva y empieza. Si alguien se
// levanta, la cuenta vuelve a empezar.
if (lobby_everyone_seated()) {
    if (--start_timer <= 0) match_start_from_lobby();
} else {
    start_timer = LOBBY_START_FRAMES;
}

if (DEBUG_TOOLS && keyboard_check_pressed(vk_enter)) match_start_from_lobby();   // atajo para probar solo
