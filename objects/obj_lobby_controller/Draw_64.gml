var _counting = (start_timer < LOBBY_START_FRAMES);

// La sala se va oscureciendo durante la cuenta (como cuando se apagan las luces para ver la tele).
if (_counting) {
    draw_set_alpha(LOBBY_DIM_ALPHA * (1 - start_timer / LOBBY_START_FRAMES));
    draw_rectangle_colour(0, 0, display_get_gui_width(), display_get_gui_height(), c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    ui_draw_title("¡Empieza en " + string(ceil(start_timer / room_speed)) + "!", 0.3);
    exit;
}

var _n = array_length(global.match.players_joined);
ui_draw_body("Jugadores: " + string(_n) + " / " + string(lobby_get_max_players()), 0.1);
ui_draw_body("Unirse: ESPACIO (teclado) o A (mando)", 0.16);
ui_draw_body((_n < LOBBY_MIN_PLAYERS)
    ? "Hacen falta al menos " + string(LOBBY_MIN_PLAYERS) + " jugadores"
    : "Siéntense todos en el sofá para empezar", 0.9);
