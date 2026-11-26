house_pick_step();   // elegir perfil sobre la cabeza (también en el cliente: elige con sus perfiles)
if (net_is_client()) exit;   // LAN: esto lo decide el host (scr_net)
switch (phase) {
    case LOBBY_PHASE.WAIT:
        // Unirse ya estando en el lobby: el jugador nuevo llega por el tubo, como todos.
        var _new = lobby_scan_join();
        for (var i = 0; i < array_length(_new); i++) {
            lobby_tube_enqueue(_new[i]);
            var _e = global.match.players_joined[_new[i]];
            if (_e.device_type != "net") house_pick_on_join([_e.device_type, _e.device_index]);   // perfil (scr_lobby_profiles)
        }

        lobby_scan_leave();     // mantener Select (o Retroceso) = irse de la casa
        lobby_respawn_dead();   // quien muere en el lobby vuelve por el tubo

        // Todos sentados en el sofá (mínimo LOBBY_MIN_PLAYERS): cuenta regresiva y empieza el show.
        // Si alguien se levanta, la cuenta vuelve a empezar.
        if (lobby_everyone_seated()) {
            if (--start_timer <= 0) lobby_begin_intro();
        } else {
            start_timer = LOBBY_START_FRAMES;
        }
        if (DEBUG_TOOLS && keyboard_check_pressed(vk_enter)) match_start_from_lobby();   // atajo para probar solo
        break;

    case LOBBY_PHASE.ZOOM:
        // La cámara se acerca a la TV; cuando su pantalla llena la vista, el show pasa a pantalla completa.
        if (camera_zoom_done()) {
            phase = LOBBY_PHASE.SHOW;
            instance_create_layer(0, 0, "layer_ui", obj_show_director,
                                  { runner: intro, on_finish: match_start_from_lobby, net_tag: "intro" });
        }
        break;

    case LOBBY_PHASE.SHOW:
        break;   // lo maneja obj_show_director; al terminar empieza la partida
}
