if (net_is_client()) {
    // LAN: la fase, el destello y los votos llegan del host (foto del mundo). La foto la saca ESTE equipo (Post
    // Draw) y La Gaceta se arma con la semilla del host: el mismo titular y las mismas notas, con la foto propia.
    if (phase == PODIUM_PHASE.PLAY) tv_crowd_cheer(PODIUM_CHEER);
    if (phase >= PODIUM_PHASE.PAPER && paper == -1 && photo != -1 && net_show_seed_ready("gaceta")) {
        paper = net_show_create("gaceta", method({ photo: photo }, function() { return gaceta_build(photo); }));
    }
    exit;
}

switch (phase) {
    case PODIUM_PHASE.PLAY:
        tv_crowd_cheer(PODIUM_CHEER);   // el público no para de festejar al campeón
        if (continue_timer > 0) { continue_timer--; break; }
        if (get_player_input(lobby_host_index()).start_pressed) {
            // ¡Una foto para la historia! Los jugadores se congelan (podium_locked) y la foto se saca en el
            // Post Draw de este mismo frame, antes del destello.
            phase = PODIUM_PHASE.PHOTO;
            flash = GACETA_FLASH_FRAMES;
            audio_play_sfx(snd_pickup, 0.02, SFX_PRIORITY_HIGH);   // PLACEHOLDER: snd_camera_flash
        }
        break;
    case PODIUM_PHASE.PHOTO:
        if (--flash > 0 || photo == -1) break;
        // La portada, con la foto (una vez). LAN: con una semilla que se avisa (el cliente arma la misma).
        paper = net_show_create("gaceta", method({ photo: photo }, function() { return gaceta_build(photo); }));
        paper_t = 0;
        phase = PODIUM_PHASE.PAPER;
        audio_play_sfx(snd_card_whoosh, 0.02, SFX_PRIORITY_NORMAL);   // PLACEHOLDER: snd_paper_spin
        break;
    case PODIUM_PHASE.PAPER:
        if (++paper_t < GACETA_READ_FRAMES) break;
        phase = PODIUM_PHASE.VOTE;
        // Lo que ya tenían apretado no cuenta como voto: hay que tocar izquierda o derecha.
        for (var _p = 0; _p < array_length(vote_last_x); _p++) vote_last_x[_p] = get_player_input(_p).move_x;
        break;
    case PODIUM_PHASE.VOTE:
        paper_t++;
        var _result = podium_vote_update();
        if (_result != PODIUM_VOTE.NONE) {
            phase = PODIUM_PHASE.DONE;
            podium_vote_apply(_result);
        }
        break;
}
