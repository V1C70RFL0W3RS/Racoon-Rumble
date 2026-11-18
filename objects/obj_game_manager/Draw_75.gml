// Draw GUI End: los botones táctiles van arriba de TODA la interfaz (y del fundido: no parpadean).
ui_draw_player_status();   // "J2: mando desconectado" / "J3: se cortó la conexión" (arriba de todo)
net_draw_reconnecting();   // LAN: "RECONECTANDO..." si el cliente perdió la conexión
touch_draw();
