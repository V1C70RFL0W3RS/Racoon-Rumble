// Draw GUI End: los botones táctiles van arriba de TODA la interfaz (y del fundido: no parpadean).
if (global.shop != undefined && !global.shop.from_menu) shop_draw();   // teletienda después de la partida (scr_shop_ui)
ui_draw_player_status();   // "J2: mando desconectado" / "J3: se cortó la conexión" (arriba de todo)
net_draw_reconnecting();   // LAN: "RECONECTANDO..." si el cliente perdió la conexión
pause_draw();              // pausa (barras + menú) o el botón ⏸ táctil (scr_pause)
if (!pause_is_open()) touch_draw();
screen_off_draw();          // la tele que se apaga (podio → casa), arriba de todo (scr_ui_draw)
