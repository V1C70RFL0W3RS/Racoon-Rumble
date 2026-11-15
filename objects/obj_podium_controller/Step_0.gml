switch (phase) {
    case PODIUM_PHASE.PLAY:
        tv_crowd_cheer(PODIUM_CHEER);   // el público no para de festejar al campeón
        if (continue_timer > 0) { continue_timer--; break; }
        if (get_player_input(LOBBY_HOST_INDEX).start_pressed) {
            phase = PODIUM_PHASE.VOTE;   // los jugadores se congelan (podium_locked) y sus controles votan
            // Lo que ya tenían apretado no cuenta como voto: hay que tocar izquierda o derecha.
            for (var _p = 0; _p < array_length(vote_last_x); _p++) vote_last_x[_p] = get_player_input(_p).move_x;
        }
        break;
    case PODIUM_PHASE.VOTE:
        var _result = podium_vote_update();
        if (_result != PODIUM_VOTE.NONE) {
            phase = PODIUM_PHASE.DONE;
            podium_vote_apply(_result);
        }
        break;
}
