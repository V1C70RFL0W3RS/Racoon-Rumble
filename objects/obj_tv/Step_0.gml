// Durante la cuenta regresiva la TV muestra solo la placa: el show se pausa (y no habla nadie).
// Ya empezado el show de presentación, la charla del lobby se apaga.
if (lobby_tv_info().countdown >= 0 || lobby_show_running()) exit;

runner.tokens = lobby_tv_tokens();   // {jugadores}, {max} siempre al día

if (net_is_client()) {
    // LAN: la charla y el beat los decide el host (net_show_beat); aquí se sigue: mismo texto, mismo momento.
    var _tg = net_show_target("tv");
    if (_tg != undefined) {
        if (runner.chat != _tg.extra) runner = show_lobby_next(_tg.extra);
        net_show_follow(runner, _tg);
    }
    show_runner_step(runner);   // terminada, espera a que el host elija la siguiente
    exit;
}

show_runner_step(runner);
if (runner.done) runner = show_lobby_next();
net_show_beat("tv", runner, runner.chat);
