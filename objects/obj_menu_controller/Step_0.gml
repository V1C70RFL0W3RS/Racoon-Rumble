// Atajos de prueba (solo debug): solo en la primera pantalla, sin red. Abiertos, se quedan con el input.
if (screen == MENU_SCREEN.MAIN && debug_shortcuts_step()) exit;
menu_main_step();
