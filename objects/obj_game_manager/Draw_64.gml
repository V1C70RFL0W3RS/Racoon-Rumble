// Mejores momentos: la foto se toma aquí, con la imagen del juego completa y sin la interfaz encima.
if (!pause_is_frozen()) highlights_update();   // en pausa local no hay mundo que fotografiar

// TEMPORAL: mismo guard que en Step, ver comentario ahí.
if (variable_struct_exists(global.match, "state")) {
    match_draw_debug();
    round_intro_draw();   // 3, 2, 1, ¡YA! y la marca de cada jugador (scr_round_intro)
}
net_draw_debug();   // LAN: línea de diagnóstico (solo debug)
// Fundido desde negro (p. ej. al pasar del show de presentación a la partida). Va último: arriba de todo.
screen_fade_draw();
