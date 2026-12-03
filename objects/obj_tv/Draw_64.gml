// Subtítulos: la TV de la sala se ve chica, así que lo que dicen los presentadores se lee aquí, nítido,
// debajo del televisor.
if (lobby_tv_info().countdown >= 0 || lobby_show_running()) exit;
if (variable_global_exists("house_pick") && ui_menu_top(global.house_pick.menu) != undefined) exit;   // "¿Quién juega?" abierto: no se le encima
var _sub = show_runner_subtitle(runner);
if (_sub == "") exit;
ui_draw_subtitle(_sub, world_to_gui_x(x + sprite_width / 2), world_to_gui_y(y + sprite_height + 3),
                 display_get_gui_width() * SUBTITLE_MAX_W_FRAC);
