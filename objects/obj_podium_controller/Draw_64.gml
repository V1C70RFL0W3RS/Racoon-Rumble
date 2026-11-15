if (phase == PODIUM_PHASE.VOTE) {
    podium_vote_draw();
} else if (phase == PODIUM_PHASE.PLAY && continue_timer <= 0) {
    ui_draw_body("HOST: ENTER / START PARA CONTINUAR", PODIUM_HINT_Y, c_ltgray);   // arriba del zócalo de noticias
}
