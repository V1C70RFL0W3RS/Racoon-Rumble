// TV de la pared del lobby: el canal TCTV en vivo (scr_tv) detrás del marco del televisor.
tv_render(tv_program_lobby_wait, lobby_tv_info());
tv_draw(x + TV_SET_SCREEN_X, y + TV_SET_SCREEN_Y, TV_SET_SCREEN_W, TV_SET_SCREEN_H);
draw_self();
