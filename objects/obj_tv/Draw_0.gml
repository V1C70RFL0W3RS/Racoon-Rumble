// El canal detrás del marco del televisor. En la cuenta regresiva, la placa con "EMPIEZA EN N".
var _info = lobby_tv_info();
if (_info.countdown >= 0) tv_render(tv_program_lobby_wait, _info);
else                      tv_render(show_runner_draw, runner);
tv_draw(x + TV_SET_SCREEN_X, y + TV_SET_SCREEN_Y, TV_SET_SCREEN_W, TV_SET_SCREEN_H);
draw_self();
