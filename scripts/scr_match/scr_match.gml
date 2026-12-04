/// @file scr_match
/// Flujo de la partida: rondas, mapas y puntaje. Todo el estado vive en
/// global.match, dentro del obj_game_manager (persistente).

enum MATCH_STATE {
    LOBBY,
    COUNTDOWN,
    PLAYING,
    ROUND_OVER,
    INTERMISSION,
    MATCH_OVER
    // DECISIÓN: no hay estado TIEBREAK propio. Un desempate es una ronda normal
    // (mismo COUNTDOWN/PLAYING/ROUND_OVER); lo único distinto es quién participa
    // (round_participants) y qué hace ROUND_OVER después (is_tiebreak). Evita
    // duplicar la lógica de cuenta regresiva + partida para un caso que es
    // idéntico salvo por eso.
}

/// @desc Empieza la partida desde el lobby, con los ajustes que eligió el host en su PC.
function match_start_from_lobby() {
    screen_fade_from_black();   // la tele se apagó: la partida aparece desde negro
    lobby_remove_left();        // los que se fueron de la casa no juegan (y los puntajes se arman sin ellos)
    house_pick_reset();         // nadie queda eligiendo perfil (scr_lobby_profiles): si no, no se movería
    shop_cancel();              // ni comprando en la teletienda (scr_shop_ui)
    var _s = global.match.lobby_settings;
    match_settings_init(_s.score_to_win, _s.rounds_per_block, match_scan_maps());
    match_start();
}

/// @desc Empieza (o reinicia) la partida: primer mapa, con cuenta regresiva.
function match_start() {
    global.match.is_tiebreak = false;
    global.match.scores = array_create(array_length(global.match.players_joined), 0);   // revancha: desde cero
    global.match.round_participants = match_all_participants();
    global.match.map_bag = [];
    global.match.trial_bag = [];   // pruebas del estadio sin repetir (scr_score_trials)
    match_stats_reset_match();   // estadísticas en cero (scr_match_events)
    global.match.rewards_given = false;   // premios de esta partida (scr_rewards): todavía no
    global.match.rewards = [];
    global.match.match_id = (global.match[$ "match_id"] ?? 0) + 1;   // los premios reenviados no se aplican dos veces
    global.match.debug_fake = false;      // los atajos de prueba la marcan: la boleta se ve pero los perfiles no cambian
    highlights_clear();          // y sin mejores momentos (scr_highlights)
    match_begin_round();
}
/// @desc Actualiza el flujo de la partida. Se llama cada frame desde obj_game_manager.
function match_update() {
    var _m = global.match;

    switch (_m.state) {
		
		case MATCH_STATE.COUNTDOWN:
		    if (--_m.timer <= 0) {
		        _m.state = MATCH_STATE.PLAYING;
		        match_stats_begin_round();
		        highlights_begin_round();
		    }
		break;
		
		case MATCH_STATE.PLAYING:
		    if (instance_number(obj_player) == 0) break;

		    var _alive = 0;
		    var _last  = -1;
		    with (obj_player) {
		        if (state != PLAYER_STATE.DEAD) { _alive++; _last = player_index; }
		    }

		    if (_alive <= 1) {
		        // ÚLTIMO EN PIE: no gana al instante. Se espera MATCH_LAST_ALIVE_FRAMES por si también
		        // muere (una caja que venía cayendo, una bala en el aire, se cae del mapa...): entonces es
		        // empate y nadie suma. last_alive lo usa el registro (evento LAST_STANDING_DEATH).
		        // El timer de COUNTDOWN ya no se usa en PLAYING: se reutiliza para la espera.
		        if (_alive == 1 && _m.last_alive < 0) {
		            _m.last_alive = _last;
		            _m.timer = MATCH_LAST_ALIVE_FRAMES;
		        }
		        if (_alive == 1 && --_m.timer > 0) break;

		        _m.winner = (_alive == 1) ? _last : -1;
		        if (_m.winner >= 0 && !_m.is_tiebreak) _m.scores[_m.winner]++;
		        // Se avisa ANTES de salir de PLAYING (match_event solo registra rondas en juego).
		        var _secs = match_stats_round_seconds();
		        if (_m.winner >= 0) match_event(MATCH_EVENT.ROUND_WIN, { winner: _m.winner, duration: _secs });
		        else                match_event(MATCH_EVENT.ROUND_DRAW, { duration: _secs });
		        _m.state = MATCH_STATE.ROUND_OVER;
		        _m.timer = MATCH_ROUND_END_FRAMES;
		    }
		break;

		case MATCH_STATE.ROUND_OVER:
		    if (--_m.timer > 0) break;

		    if (_m.is_tiebreak) {
		        if (_m.winner >= 0) {
		            // Ganó el desempate: es el campeón. Un show corto lo anuncia y manda a todos al podio.
		            match_final_show_begin();
		        } else {
		            match_begin_round(); // volvió a empatar: se repite (ADR-001)
		        }
		        break;
		    }

		    _m.rounds_played_in_block++;

		    if (_m.rounds_played_in_block >= _m.settings.rounds_per_block) {
		        _m.state = MATCH_STATE.INTERMISSION;
		        highlights_end_block();   // el último clip se completa; el búfer se libera
		        match_intermission_begin();
		    } else {
		        match_begin_round();
		    }
		break;
		
		case MATCH_STATE.INTERMISSION:
		    // Lo maneja el show de entretiempo (obj_show_director); al terminar llama a
		    // match_intermission_end. Red de seguridad: si el director no existe, se sigue igual.
		    if (!instance_exists(obj_show_director)) match_intermission_end();
		break;
		
		case MATCH_STATE.MATCH_OVER:
		    // Lo maneja el podio (obj_podium_controller): el host sigue con Enter/Start y se vota
		    // Revancha (match_start) o Volver a la casa (match_return_to_lobby).
		break;
    }
}

/// @desc TEMPORAL: mensajes de texto simples. Se reemplaza cuando exista la UI real.
function match_draw_debug() {
    var _m = global.match;

    if (_m.state == MATCH_STATE.COUNTDOWN) {
        // la cuenta la dibuja round_intro_draw (scr_round_intro)
    } else if (_m.state == MATCH_STATE.ROUND_OVER) {
        ui_draw_title((_m.winner >= 0) ? "Gana J" + string(_m.winner + 1) : "Empate");

    }
}
/// @desc Empieza el ENTRETIEMPO: el show de TCTV a pantalla completa (scr_show_intermission). Los
///       jugadores quedan quietos mientras dura (obj_player no se mueve con un director en la room).
function match_intermission_begin() {
    instance_create_depth(0, 0, SHOW_DIRECTOR_DEPTH, obj_show_director, {
        runner: net_show_create("intermission", show_intermission_create),   // LAN: el cliente arma el mismo
        net_tag: "intermission",
        on_finish: function() {
            screen_fade_from_black();   // la tele se apagó: la partida vuelve desde negro
            match_intermission_end();
        }
    });
}

/// @desc Termina el entretiempo: otro bloque, el desempate entre los empatados o el ganador.
function match_intermission_end() {
    var _m = global.match;
    var _lead = match_leaders();

    if (_lead.points < _m.settings.score_to_win) {
        // Nadie llegó todavía: otro bloque de rondas, con todos jugando.
        _m.rounds_played_in_block = 0;
        _m.round_participants = match_all_participants();
        match_stats_begin_block();
        highlights_clear();   // los clips ya se mostraron
        match_begin_round();
        return;
    }
    if (array_length(_lead.players) == 1) {
        _m.winner = _lead.players[0];
        match_over_begin();   // el show de entretiempo ya hizo el pase al podio
    } else {
        _m.is_tiebreak = true;
        _m.round_participants = _lead.players; // solo juegan los empatados
        match_begin_round();
    }
}

/// @desc El campeón salió de un DESEMPATE (global.match.winner): un show corto lo anuncia (show_final_create)
///       y al terminar, todos al podio. MATCH_OVER ya: si no, ROUND_OVER volvería a crear el show cada frame.
function match_final_show_begin() {
    global.match.state = MATCH_STATE.MATCH_OVER;
    instance_create_depth(0, 0, SHOW_DIRECTOR_DEPTH, obj_show_director, {
        runner: net_show_create("final", show_final_create),
        net_tag: "final",
        on_finish: function() { match_over_begin(); }
    });
}

/// @desc Termina la partida (global.match.winner ya decidido; la TV ya hizo el pase): todos al PODIO
///       jugable (rm_podium, scr_podium). PENDIENTE 8.4: foto, periódico y votación.
function match_over_begin() {
    global.match.state = MATCH_STATE.MATCH_OVER;
    rewards_give();   // monedas, trofeo, estadísticas y logros a los perfiles (scr_rewards), una sola vez
    screen_fade_from_black();
    room_goto(rm_podium);
}

/// @desc VOLVER A LA CASA: al lobby con los mismos jugadores (y sus colores, gorros y ajustes del host).
///       Llegan otra vez por el tubo; con todos sentados empieza una partida nueva.
function match_return_to_lobby() {
    lobby_remove_left();   // LAN: los que se desconectaron no vuelven a la casa
    global.match.state = MATCH_STATE.LOBBY;
    global.match.round_participants = match_all_participants();
    highlights_clear();
    room_goto(rm_lobby);
}

/// @desc El campeón si UNO SOLO llegó a la meta (el que más tiene), o -1 (nadie llegó, o hay empate arriba).
function match_champion() {
    var _lead = match_leaders();
    if (_lead.points < global.match.settings.score_to_win || array_length(_lead.players) != 1) return -1;
    return _lead.players[0];
}

/// @desc Quién va primero: { points: puntaje más alto, players: [player_index de los que lo tienen] }.
///       Lo usan el fin del entretiempo y el show (para anunciar al líder).
function match_leaders() {
    var _scores = global.match.scores;
    var _max = 0;
    for (var i = 0; i < array_length(_scores); i++) _max = max(_max, _scores[i]);
    var _players = [];
    for (var i = 0; i < array_length(_scores); i++) if (_scores[i] == _max) array_push(_players, i);
    return { points: _max, players: _players };
}

/// <summary>
/// Crea global.match con la configuración de una partida nueva. Se llama al salir
/// del lobby (Paso 2c), no al entrar — en LOBBY todavía no hace falta esta info.
/// </summary>
/// <param name="_score_to_win">Puntos necesarios para ganar la partida.</param>
/// <param name="_rounds_per_block">Rondas jugadas entre una intermission y la siguiente.</param>
/// <param name="_map_pool">Array de rooms candidatas al bag shuffle.</param>
function match_settings_init(_score_to_win, _rounds_per_block, _map_pool) {
    global.match.settings = {
        score_to_win: _score_to_win,
        rounds_per_block: _rounds_per_block,
        map_pool: _map_pool
    };
    global.match.scores = array_create(array_length(global.match.players_joined), 0);
    global.match.rounds_played_in_block = 0;
}


/// <summary>
/// Devuelve el próximo mapa a jugar usando bag shuffle: si la bolsa está vacía,
/// la rellena con una copia barajada del pool completo. Saca y devuelve el
/// primer elemento de la bolsa (ya barajada, así que "primero" = aleatorio).
/// </summary>
function match_bag_next_map() {
    var _m = global.match;

    if (!variable_struct_exists(_m, "map_bag") || array_length(_m.map_bag) == 0) {
        _m.map_bag = variable_clone(_m.settings.map_pool);
        array_shuffle_ext(_m.map_bag); // baraja in-place, no devuelve nada
    }

    return array_pop(_m.map_bag);
}

/// <summary>Todos los jugadores unidos, como lista de player_index (0..N-1).</summary>
function match_all_participants() {
    var _count = array_length(global.match.players_joined);
    var _arr = array_create(_count);
    for (var i = 0; i < _count; i++) _arr[i] = i;
    return _arr;
}

/// <summary>
/// Quiénes deben spawnear en la room actual: round_participants si ya existe
/// (durante una partida), o todos los unidos si todavía no (ej. en rm_lobby).
/// </summary>
function match_current_participants() {
    if (variable_struct_exists(global.match, "round_participants")) {
        return global.match.round_participants;
    }
    if (variable_struct_exists(global.match, "players_joined")) {
        return match_all_participants();
    }
    return [];
}

/// <summary>Arranca una ronda nueva: mapa random (bag shuffle) y pasa a COUNTDOWN.</summary>
function match_begin_round() {
    global.match.state = MATCH_STATE.COUNTDOWN;
    global.match.timer = ROUND_COUNT_STEPS * ROUND_COUNT_STEP_FRAMES;   // 3, 2, 1 rápido (scr_round_intro)
    global.match.winner = -1;
    global.match.last_alive = -1;   // nadie quedó solo todavía (ver PLAYING)
    room_goto(match_bag_next_map());
}

/// @desc Devuelve todas las rooms que son mapas jugables (nombre con
///       MAP_NAME_PREFIX). Agregar un mapa nuevo es solo nombrarlo así
///       y ubicarlo en la carpeta Maps — no hace falta tocar código.
function match_scan_maps() {
    var _all  = asset_get_ids(asset_room);
    var _maps = [];

    for (var i = 0; i < array_length(_all); i++) {
        var _name = room_get_name(_all[i]);
        if (string_pos(MAP_NAME_PREFIX, _name) == 1) {
            array_push(_maps, _all[i]);
        }
    }

    return _maps;
}