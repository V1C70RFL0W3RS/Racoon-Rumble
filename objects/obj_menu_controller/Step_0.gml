if (boot_intro_step()) exit;   // la intro de inicio se queda con el input mientras dura
// Atajos de prueba (solo debug): solo en la primera pantalla, sin red. Abiertos, se quedan con el input.
if (menu_main_on_first() && debug_shortcuts_step()) exit;
ui_menu_step(menu);
