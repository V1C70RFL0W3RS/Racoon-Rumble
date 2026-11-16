ui_draw_body("Presioná ESPACIO (teclado) o A (mando) para unirte", 0.4);
if (touch_enabled()) ui_draw_body("Celular: tocá la pantalla para unirte", 0.46);
ui_draw_body("Unidos: " + string(array_length(global.match.players_joined)), 0.53);
ui_draw_body("START (Enter) para ir al lobby", 0.6);
debug_shortcuts_draw();   // botón y panel de atajos de prueba (solo debug)
