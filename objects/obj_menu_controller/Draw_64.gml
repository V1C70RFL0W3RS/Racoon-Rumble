var _intro = boot_intro_menu_begin();   // con la intro, el menú se dibuja dentro de la tele
menu_main_draw();
if (menu_main_on_first()) debug_shortcuts_draw();   // botón y panel de atajos de prueba (solo debug)
if (_intro) surface_reset_target();
boot_intro_draw();   // la intro de inicio, encima de todo
