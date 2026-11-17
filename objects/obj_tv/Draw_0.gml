// El canal detrás del marco del televisor. En la cuenta regresiva, la placa con "EMPIEZA EN N".
// Cuando la cámara se acerca, la TV ya muestra el show de presentación (el del controlador): al llenar
// la pantalla, obj_show_director sigue con la MISMA imagen y el paso a pantalla completa no se nota.
var _info = lobby_tv_info();
var _ctrl = instance_find(obj_lobby_controller, 0);
// LAN: en el cliente la fase llega en la foto del mundo y el show con su semilla (TCP): por un instante
// puede no estar todavía; mientras tanto se ve la placa.
if (lobby_show_running() && is_struct(_ctrl.intro)) tv_render(show_runner_draw, _ctrl.intro);
else if (_info.countdown >= 0) tv_render(tv_program_lobby_wait, _info);
else                           tv_render(show_runner_draw, runner);
tv_draw(x + TV_SET_SCREEN_X, y + TV_SET_SCREEN_Y, TV_SET_SCREEN_W, TV_SET_SCREEN_H);
draw_self();
