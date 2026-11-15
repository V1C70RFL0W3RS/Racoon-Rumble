// Controlador del PODIO jugable (rm_podium, ver scr_podium). Pone a cada jugador en su lugar (el campeón,
// con el trofeo en la mano), dibuja el estadio, la cancha, la pancarta, los escalones y los botes, y tira
// confeti. Para terminar, el host aprieta Enter/Start y se vota Revancha / Volver a la casa.
podium_check_room();
rank  = match_final_ranking();
phase = PODIUM_PHASE.PLAY;
continue_timer = PODIUM_CONTINUE_FRAMES;   // un momento antes de que el host pueda seguir (que se vea el podio)
var _n = array_length(global.match.players_joined);
votes       = array_create(_n, PODIUM_VOTE.NONE);
vote_last_x = array_create(_n, 0);         // para votar con un TOQUE (no con la dirección sostenida)
vote_timer  = PODIUM_VOTE_FRAMES;
podium_spawn_players(rank);
// En la TV: la imagen del juego la muestra el Post Draw con el efecto del canal (no GameMaker directo).
if (PODIUM_ON_TV) application_surface_draw_enable(false);
confetti = podium_confetti_create(global.player_palette[global.match.players_joined[global.match.winner].color_index].mid);
