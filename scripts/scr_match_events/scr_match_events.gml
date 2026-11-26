/// @file scr_match_events
/// REGISTRO DE EVENTOS de la partida (plan §5.3). match_event(tipo, datos) es el ÚNICO punto por donde
/// el juego avisa "pasó algo notable" (una baja, un ganador de ronda...). El juego no sabe quién escucha:
/// las ESTADÍSTICAS (aquí), los MEJORES MOMENTOS (scr_highlights) y los comentarios de la TV leen lo que
/// queda registrado. Si se borra la TV, el juego sigue igual.
///
/// Eventos DERIVADOS (los calcula este archivo, nadie más los emite):
///   MULTI_KILL     = 2+ bajas del mismo asesino en menos de MATCH_MULTI_KILL_MS.
///   SELF_KILL      = una baja sin asesino o del propio jugador (caída, pinchos, su propia caja).
///   FAKE_DEATH_WIN = ganó la ronda alguien que se hizo el muerto (ragdoll) en esa ronda.
///   LAST_STANDING_DEATH = era el último en pie (esperando el punto, ver scr_match) y murió igual.
///
/// Solo cuenta lo que pasa en una ronda en juego (MATCH_STATE.PLAYING): en el lobby no se registra nada.

enum MATCH_EVENT {
    KILL,            // { victim, killer, cause, weapon }   killer = -1 si no hay
    MULTI_KILL,      // { killer, count }
    SELF_KILL,       // { victim, cause }
    RAGDOLL,         // { player }   se tiró al piso
    FAKE_DEATH_WIN,  // { winner }
    ROUND_WIN,       // { winner, duration }   duration en segundos
    ROUND_DRAW,      // { duration }
    LAST_STANDING_DEATH, // { victim, killer, cause }
    COUNT
}

/// Cómo murió alguien. Lo decide quien mata (ver hit_source).
enum KILL_CAUSE { BULLET, CRUSH, FALL, STOMP, SPIKES }

// =============================================================================
// ORIGEN DE UN GOLPE
// =============================================================================

/// @desc Quién y cómo golpea: viaja de player_take_hit a player_die y termina en el evento KILL.
///       Se crea solo cuando hay un golpe (nunca por frame).
/// @param {Real} _cause KILL_CAUSE.
/// @param {Real} [_killer] player_index de quien lo causó (-1 = nadie: un accidente).
/// @param {String} [_weapon] Nombre del arma ("" si no hubo).
function hit_source(_cause, _killer = -1, _weapon = "") {
    return { cause: _cause, killer: _killer, weapon: _weapon };
}

// =============================================================================
// REGISTRO
// =============================================================================

/// @desc Prepara el registro. Llamar UNA vez (obj_game_manager, Create).
function match_events_init() {
    // Quién escucha cada evento: function(type, data, event). Las estadísticas siempre; otros
    // sistemas (mejores momentos) se suman con match_events_listen.
    global.match_listeners = [match_stats_on_event];
}

/// @desc Suma un oyente: function(type, data, event) que se llama con cada evento registrado.
function match_events_listen(_fn) {
    array_push(global.match_listeners, _fn);
}

/// @desc AVISA ALGO NOTABLE. Único punto de entrada (ver arriba).
/// @param {Real} _type MATCH_EVENT.
/// @param {Struct} _data Datos del evento (ver el enum).
function match_event(_type, _data) {
    var _m = global.match;
    if (_m[$ "state"] != MATCH_STATE.PLAYING || _m[$ "stats"] == undefined) return;

    var _ev = { type: _type, data: _data, time: current_time, score: match_event_score(_type, _data) };
    array_push(_m.stats.log, _ev);
    for (var _i = 0; _i < array_length(global.match_listeners); _i++) global.match_listeners[_i](_type, _data, _ev);
    show_debug_message("match_event: " + match_event_name(_type) + " " + json_stringify(_data));

    // Derivados (después de avisar el original: el orden en el registro es el orden en que pasó).
    switch (_type) {
        case MATCH_EVENT.KILL:
            if (_data.victim == _m[$ "last_alive"]) {
                match_event(MATCH_EVENT.LAST_STANDING_DEATH, { victim: _data.victim, killer: _data.killer, cause: _data.cause });
            }
            if (_data.killer < 0 || _data.killer == _data.victim) {
                match_event(MATCH_EVENT.SELF_KILL, { victim: _data.victim, cause: _data.cause });
                break;
            }
            var _chain = _m.stats.chain;
            var _k = _data.killer;
            _chain.count[_k] = (current_time - _chain.last[_k] <= MATCH_MULTI_KILL_MS) ? _chain.count[_k] + 1 : 1;
            _chain.last[_k]  = current_time;
            if (_chain.count[_k] >= 2) match_event(MATCH_EVENT.MULTI_KILL, { killer: _k, count: _chain.count[_k] });
            break;

        case MATCH_EVENT.ROUND_WIN:
            if (_m.stats.round_ragdoll[_data.winner]) match_event(MATCH_EVENT.FAKE_DEATH_WIN, { winner: _data.winner });
            break;
    }
}

/// @desc "Puntaje de espectáculo" de un evento: cuanto más alto, más merece ser un mejor momento.
function match_event_score(_type, _data) {
    switch (_type) {
        case MATCH_EVENT.MULTI_KILL:     return MATCH_SCORE_MULTI_KILL + _data.count;
        case MATCH_EVENT.FAKE_DEATH_WIN: return MATCH_SCORE_FAKE_DEATH_WIN;
        case MATCH_EVENT.SELF_KILL:      return MATCH_SCORE_SELF_KILL;
        case MATCH_EVENT.LAST_STANDING_DEATH: return MATCH_SCORE_LAST_STANDING;
        case MATCH_EVENT.KILL:
            switch (_data.cause) {
                case KILL_CAUSE.CRUSH: return MATCH_SCORE_CRUSH;
                case KILL_CAUSE.STOMP: return MATCH_SCORE_STOMP;
            }
            return MATCH_SCORE_KILL;
    }
    return 0;   // RAGDOLL, fin de ronda: se registran, pero no son un "momento"
}

/// @desc Nombre legible (para la consola).
function match_event_name(_type) {
    static _names = ["KILL", "MULTI_KILL", "SELF_KILL", "RAGDOLL", "FAKE_DEATH_WIN", "ROUND_WIN", "ROUND_DRAW", "LAST_STANDING_DEATH"];
    return _names[_type];
}

// =============================================================================
// ESTADÍSTICAS (global.match.stats)
// block = este bloque de rondas (lo comenta el entretiempo); total = toda la partida (la final).
// =============================================================================

/// @desc Contadores por jugador. Cada campo es un array con un número por jugador.
function MatchStats(_n) constructor {
    kills       = array_create(_n, 0);   // bajas a otros
    deaths      = array_create(_n, 0);
    self_kills  = array_create(_n, 0);   // se mató solo (caída, pinchos, su caja)
    crushes     = array_create(_n, 0);   // bajas con una caja lanzada
    stomps      = array_create(_n, 0);   // bajas pisando cabezas
    falls       = array_create(_n, 0);   // muertes por caer del mapa
    multi_kills = array_create(_n, 0);   // rachas de 2+ (se cuenta la racha, no cada baja)
    ragdolls    = array_create(_n, 0);   // veces que se hizo el muerto
    fake_wins   = array_create(_n, 0);   // rondas ganadas habiéndose hecho el muerto
    last_deaths = array_create(_n, 0);   // murió siendo el último en pie (perdió el punto)
    round_wins  = array_create(_n, 0);
    killed_by   = array_create(_n);      // killed_by[víctima][asesino] = bajas (para "tu peor enemigo", scr_rewards)
    for (var i = 0; i < _n; i++) killed_by[i] = array_create(_n, 0);
    rounds      = 0;                     // rondas jugadas
    draws       = 0;
}

/// @desc Partida nueva: todo en cero. Lo llama match_start.
function match_stats_reset_match() {
    var _n = array_length(global.match.players_joined);
    global.match.stats = {
        total: new MatchStats(_n),
        block: new MatchStats(_n),
        log:   [],                                    // eventos del bloque, en orden
        block_num: 1,                                 // número del bloque (1, 2, ...)
        scores_before: variable_clone(global.match.scores),   // puntaje al empezar el bloque (pruebas del estadio)
        round_ragdoll: array_create(_n, false),       // ¿se hizo el muerto en esta ronda?
        round_start:   current_time,
        chain: { last: array_create(_n, -infinity), count: array_create(_n, 0) }   // rachas (MULTI_KILL)
    };
}

/// @desc Bloque nuevo de rondas: se vacían el bloque y su registro (el total sigue).
function match_stats_begin_block() {
    var _s = global.match.stats;
    _s.block = new MatchStats(array_length(global.match.players_joined));
    _s.log   = [];
    _s.block_num++;
    _s.scores_before = variable_clone(global.match.scores);
}

/// @desc Empieza una ronda en juego (COUNTDOWN → PLAYING).
function match_stats_begin_round() {
    var _s = global.match.stats;
    for (var _i = 0; _i < array_length(_s.round_ragdoll); _i++) {
        _s.round_ragdoll[_i] = false;
        _s.chain.count[_i] = 0;
    }
    _s.round_start = current_time;
}

/// @desc Segundos que lleva la ronda.
function match_stats_round_seconds() {
    return (current_time - global.match.stats.round_start) / 1000;
}

/// @desc Suma _amount al campo _field del jugador _p, en el bloque y en el total. _p = -1: campo general.
function match_stats_add(_field, _p, _amount = 1) {
    var _s = global.match.stats;
    var _sets = [_s.block, _s.total];
    for (var _i = 0; _i < 2; _i++) {
        if (_p < 0) _sets[_i][$ _field] += _amount;
        else        _sets[_i][$ _field][_p] += _amount;
    }
}

/// @desc "Quién mató a quién" (en el total y en el bloque).
function match_stats_add_kill(_victim, _killer) {
    var _s = global.match.stats;
    _s.total.killed_by[_victim][_killer]++;
    _s.block.killed_by[_victim][_killer]++;
}

/// @desc Oyente de las estadísticas: cada evento suma en sus contadores.
function match_stats_on_event(_type, _d, _ev) {
    switch (_type) {
        case MATCH_EVENT.KILL:
            match_stats_add("deaths", _d.victim);
            if (_d.cause == KILL_CAUSE.FALL) match_stats_add("falls", _d.victim);
            if (_d.killer < 0 || _d.killer == _d.victim) break;   // eso es SELF_KILL (evento aparte)
            match_stats_add("kills", _d.killer);
            match_stats_add_kill(_d.victim, _d.killer);
            if (_d.cause == KILL_CAUSE.CRUSH) match_stats_add("crushes", _d.killer);
            if (_d.cause == KILL_CAUSE.STOMP) match_stats_add("stomps", _d.killer);
            break;
        case MATCH_EVENT.SELF_KILL:      match_stats_add("self_kills", _d.victim); break;
        case MATCH_EVENT.MULTI_KILL:     if (_d.count == 2) match_stats_add("multi_kills", _d.killer); break;
        case MATCH_EVENT.RAGDOLL:
            match_stats_add("ragdolls", _d.player);
            global.match.stats.round_ragdoll[_d.player] = true;
            break;
        case MATCH_EVENT.FAKE_DEATH_WIN: match_stats_add("fake_wins", _d.winner); break;
        case MATCH_EVENT.LAST_STANDING_DEATH: match_stats_add("last_deaths", _d.victim); break;
        case MATCH_EVENT.ROUND_WIN:
            match_stats_add("round_wins", _d.winner);
            match_stats_add("rounds", -1);
            break;
        case MATCH_EVENT.ROUND_DRAW:
            match_stats_add("draws", -1);
            match_stats_add("rounds", -1);
            break;
    }
}

/// @desc El jugador con más _field en el bloque (desempata el primero), o -1 si todos tienen 0.
///       Para los comentarios: "¿quién mató más?", "¿quién se cayó más?".
function match_stats_top(_field, _set = global.match.stats.block) {
    var _arr = _set[$ _field];
    var _best = -1;
    var _val = 0;
    for (var _i = 0; _i < array_length(_arr); _i++) {
        if (_arr[_i] > _val) { _val = _arr[_i]; _best = _i; }
    }
    return _best;
}
