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
    var _s = global.match.lobby_settings;
    match_settings_init(_s.score_to_win, _s.rounds_per_block, match_scan_maps());
    match_start();
}

/// @desc Empieza (o reinicia) la partida: primer mapa, con cuenta regresiva.
function match_start() {
    global.match.is_tiebreak = false;
    global.match.round_participants = match_all_participants();
    global.match.map_bag = [];
    match_stats_reset_match();   // estadísticas en cero (scr_match_events)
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
		            _m.state = MATCH_STATE.MATCH_OVER; // ganó el desempate, es el ganador final
		        } else {
		            match_begin_round(); // volvió a empatar: se repite (ADR-001)
		        }
		        break;
		    }

		    _m.rounds_played_in_block++;

		    if (_m.rounds_played_in_block >= _m.settings.rounds_per_block) {
		        _m.state = MATCH_STATE.INTERMISSION;
		        _m.timer = MATCH_INTERMISSION_FRAMES;
		        highlights_end_block();   // el último clip se completa; el búfer se libera
		    } else {
		        match_begin_round();
		    }
		break;
		
		case MATCH_STATE.INTERMISSION:
		    if (--_m.timer > 0) break;

		    var _max_score = 0;
		    for (var i = 0; i < array_length(_m.scores); i++) {
		        _max_score = max(_max_score, _m.scores[i]);
		    }

		    if (_max_score < _m.settings.score_to_win) {
		        // Nadie llegó todavía: otro bloque de rondas, con todos jugando.
		        _m.rounds_played_in_block = 0;
		        _m.round_participants = match_all_participants();
		        match_stats_begin_block();
		        highlights_clear();   // los clips ya se mostraron
		        match_begin_round();
		        break;
		    }

		    var _leaders = [];
		    for (var i = 0; i < array_length(_m.scores); i++) {
		        if (_m.scores[i] == _max_score) array_push(_leaders, i);
		    }

		    if (array_length(_leaders) == 1) {
		        _m.winner = _leaders[0];
		        _m.state = MATCH_STATE.MATCH_OVER;
		    } else {
		        _m.is_tiebreak = true;
		        _m.round_participants = _leaders; // solo juegan los empatados
		        match_begin_round();
		    }
		break;
		
		case MATCH_STATE.MATCH_OVER:
		    var _joined_count = array_length(global.match.players_joined);
		    for (var _i = 0; _i < _joined_count; _i++) {
		        if (get_player_input(_i).jump_pressed) { match_start(); break; }
		    }
		break;
    }
}

/// @desc TEMPORAL: mensajes de texto simples. Se reemplaza cuando exista la UI real.
function match_draw_debug() {
    var _m = global.match;

    if (_m.state == MATCH_STATE.COUNTDOWN) {
        ui_draw_title(string(ceil(_m.timer / room_speed)));

    } else if (_m.state == MATCH_STATE.ROUND_OVER) {
        ui_draw_title((_m.winner >= 0) ? "Gana J" + string(_m.winner + 1) : "Empate");

    } else if (_m.state == MATCH_STATE.INTERMISSION) {
        ui_draw_title("PUNTAJES", 0.15);
        // TEMPORAL (prueba de la Parte 7.5): estadísticas del bloque, hasta que las cuente el entretiempo.
        var _b = _m.stats.block;
        var _lines = array_create(array_length(_m.scores));
        for (var i = 0; i < array_length(_lines); i++) {
            _lines[i] = "J" + string(i + 1) + ": " + string(_m.scores[i])
                      + "   bajas " + string(_b.kills[i]) + "  muertes " + string(_b.deaths[i])
                      + "  solo " + string(_b.self_kills[i]) + "  cajas " + string(_b.crushes[i])
                      + "  pisot. " + string(_b.stomps[i]) + "  rachas " + string(_b.multi_kills[i])
                      + "  muerto " + string(_b.ragdolls[i]) + "/" + string(_b.fake_wins[i])
                      + "  ultimo " + string(_b.last_deaths[i]);
        }
        ui_draw_body_list(_lines, 0.3);
        // TEMPORAL (prueba de la Parte 7.5.2): los clips del bloque, en loop, abajo.
        var _clips = highlights_get_clips();
        var _gw = display_get_gui_width();
        var _gh = display_get_gui_height();
        var _cw = _gw / 4;
        var _ch = _cw * TV_H / TV_W;
        for (var c = 0; c < array_length(_clips); c++) {
            var _cx = _gw / 8 + c * (_cw + _gw / 16);
            var _cy = _gh - _ch - 24;
            highlight_clip_draw(_clips[c], global.tv.frame mod highlight_clip_length(_clips[c]), _cx, _cy, _cw, _ch);
            draw_set_font(fnt_body);
            draw_text(_cx, _cy - 24, match_event_name(_clips[c].event.type) + " (" + string(_clips[c].score) + ")");
        }

    } else if (_m.state == MATCH_STATE.MATCH_OVER) {
        ui_draw_title("GANADOR: J" + string(_m.winner + 1), 0.15);
        var _lines = array_create(array_length(_m.scores) + 1);
        for (var i = 0; i < array_length(_m.scores); i++) {
            _lines[i] = "J" + string(i + 1) + ": " + string(_m.scores[i]);
        }
        _lines[array_length(_m.scores)] = "";
        ui_draw_body("Salto para reiniciar", 0.3 + (array_length(_m.scores) + 1) * 0.04);
        ui_draw_body_list(_lines, 0.3);
    }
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
    global.match.timer = MATCH_COUNTDOWN_SECONDS * room_speed;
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