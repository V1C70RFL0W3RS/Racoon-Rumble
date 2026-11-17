// Mejores momentos: la foto se toma aquí, con la imagen del juego completa y sin la interfaz encima.
highlights_update();

// TEMPORAL: mismo guard que en Step, ver comentario ahí.
if (variable_struct_exists(global.match, "state")) {
    match_draw_debug();
}
net_draw_debug();   // LAN: línea de diagnóstico (solo debug)
// Fundido desde negro (p. ej. al pasar del show de presentación a la partida). Va último: arriba de todo.
screen_fade_draw();
