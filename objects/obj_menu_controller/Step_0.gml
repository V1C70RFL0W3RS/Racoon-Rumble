// Atajos de prueba (solo debug): solo en la primera pantalla, sin red. Abiertos, se quedan con el input.
if (menu_main_on_first() && debug_shortcuts_step()) exit;
ui_menu_step(menu);
