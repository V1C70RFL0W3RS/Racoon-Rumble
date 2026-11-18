// Begin Step: los dedos se leen ANTES de que cualquier objeto pida su input (get_player_input).
touch_update();
lobby_devices_update();   // mandos que se desconectan / reconectan (antes de mandar el input a la red)
net_begin_step();   // LAN: input remoto de este frame (host) / mandar input y mover marionetas (cliente)
