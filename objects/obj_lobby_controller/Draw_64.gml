if (phase == LOBBY_PHASE.SHOW) exit;   // el show ocupa la pantalla

// La sala se oscurece durante la cuenta (como cuando se apagan las luces para ver la tele) y se
// vuelve a aclarar mientras la cámara se acerca a la TV (que brilla).
var _dim = 0;
if (phase == LOBBY_PHASE.ZOOM) {
    _dim = LOBBY_DIM_ALPHA * (1 - camera_zoom_progress());
} else if (start_timer < LOBBY_START_FRAMES) {
    _dim = LOBBY_DIM_ALPHA * (1 - start_timer / LOBBY_START_FRAMES);
}
if (_dim > 0) {
    draw_set_alpha(_dim);
    draw_rectangle_colour(0, 0, display_get_gui_width(), display_get_gui_height(), c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
}
if (phase == LOBBY_PHASE.ZOOM) exit;
if (start_timer < LOBBY_START_FRAMES) {
    ui_draw_title("¡Empieza en " + string(ceil(start_timer / room_speed)) + "!", 0.3);
    exit;
}

lobby_draw_host_info();   // LAN: la IP del host, para que los demás se unan
var _n = lobby_count_present();   // sin los que se fueron
// En el celular no hay teclado ni mando: sin esa ayuda, y "Jugadores" baja para no quedar debajo del botón de pausa.
var _touch = touch_enabled();
ui_draw_body("Jugadores: " + string(_n) + " / " + string(lobby_get_max_players()), _touch ? 0.16 : 0.1);
if (!_touch) ui_draw_body("Unirse: ESPACIO (teclado) o A (mando)   ·   Irse: mantener RETROCESO o SELECT", 0.16);
ui_draw_body((_n < LOBBY_MIN_PLAYERS)
    ? "Hacen falta al menos " + string(LOBBY_MIN_PLAYERS) + " jugadores"
    : "Siéntense todos en el sofá para empezar", 0.9);
shop_draw_buying_tags();   // "Comprando..." sobre los que siguen en la teletienda (scr_shop_ui)
house_pick_draw_menu();   // menú "¿Quién juega?" al unirse (y su teclado), encima de todo (scr_lobby_profiles)
