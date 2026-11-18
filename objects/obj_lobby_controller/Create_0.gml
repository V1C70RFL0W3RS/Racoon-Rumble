start_timer = LOBBY_START_FRAMES;   // cuenta regresiva con todos sentados en el sofá
phase = LOBBY_PHASE.WAIT;           // espera → zoom a la TV → show de presentación
intro = undefined;                  // el show de presentación (lo arma lobby_begin_intro)
leave_hold = [];                    // por jugador: frames manteniendo "irse" (lobby_scan_leave)
