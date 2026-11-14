// Durante la cuenta regresiva la TV muestra solo la placa: el show se pausa (y no habla nadie).
// Ya empezado el show de presentación, la charla del lobby se apaga.
if (lobby_tv_info().countdown >= 0 || lobby_show_running()) exit;

runner.tokens = lobby_tv_tokens();   // {jugadores}, {max} siempre al día
show_runner_step(runner);
if (runner.done) runner = show_lobby_next();
