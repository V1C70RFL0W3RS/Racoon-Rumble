net_update();             // red LAN: anuncios, latidos, conexiones caídas (scr_net)
window_check_toggle();   // F11 / Alt+Enter: pantalla completa ↔ ventana
pause_step();            // pausa: abrirla (Esc / Start / atrás / ⏸) o manejar su menú (scr_pause)
if (global.shop != undefined && !global.shop.from_menu) shop_step();   // teletienda después de la partida (scr_shop_ui)
if (!pause_is_frozen()) tv_update();   // el canal TCTV sigue "al aire" (animaciones y zócalo), se esté mirando o no
// La capa GUI (texto, botones) se dibuja al tamaño REAL de la pantalla, no a los
// 320x180 del mundo, así el texto sale nítido en cualquier ventana o en fullscreen.
// Se revisa cada Step porque el tamaño puede cambiar en cualquier momento
// (fullscreen, resize, rotar el celular).
var _win_w = window_get_width();
var _win_h = window_get_height();

// Con la ventana minimizada el tamaño es 0 y display_set_gui_size fallaría.
if (_win_w > 0 && _win_h > 0 && (display_get_gui_width() != _win_w || display_get_gui_height() != _win_h)) {
    display_set_gui_size(_win_w, _win_h);
}

// TEMPORAL: hasta que el Paso 2 meta los estados LOBBY/COUNTDOWN en scr_match,
// match_update() no debe correr si la partida todavía no arrancó (global.match
// vacío mientras estamos en rm_menu/rm_lobby).
// LAN: en el cliente la partida la lleva el host (el estado llega en la foto del mundo).
if (!net_is_client() && !pause_is_frozen() && variable_struct_exists(global.match, "state")) {
    match_update();
}
round_intro_step();   // pitidos de la cuenta y ¡YA! (scr_round_intro)
music_step();         // música de fondo según la pantalla, capa tensa y filtro de la pausa (scr_audio)