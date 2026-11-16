if (debug_shortcuts_step()) exit;   // panel de atajos de prueba abierto (solo debug): se queda con el input

lobby_scan_join();

// Cualquier jugador unido puede seguir al lobby con START (Enter, Start del mando o el botón táctil).
if (array_length(global.match.players_joined) > 0 && lobby_any_start_pressed()) {
    room_goto(rm_lobby);
}
