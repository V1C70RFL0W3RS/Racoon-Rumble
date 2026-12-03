if (phase == PODIUM_PHASE.PLAY) {
    if (continue_timer <= 0) ui_draw_body("HOST: ENTER / START PARA CONTINUAR", PODIUM_HINT_Y, c_ltgray);   // arriba del zócalo
} else {
    gaceta_draw(paper, paper_t);                         // La Gaceta girando (desde PAPER)
    if (phase == PODIUM_PHASE.VOTE) podium_vote_draw();  // la votación, debajo del periódico
    if (phase == PODIUM_PHASE.PHOTO) gaceta_draw_flash(flash / GACETA_FLASH_FRAMES);
}
// (La boleta de monedas de cada uno ya no se muestra en el podio: el usuario la pidió quitar. podium_rewards_draw queda por si vuelve.)
