/// @file scr_show_intermission
/// Show de ENTRETIEMPO (plan §5.5): al terminar cada bloque de rondas, TCTV vuelve al aire.
///   1. Estudio: Lalo y Gertrudis abren y comentan el bloque según las ESTADÍSTICAS (scr_match_events):
///      el que más bajas hizo y uno o dos datos "de color" (cajas, pisotones, muertes tontas...).
///   2. MEJORES MOMENTOS: cada clip (scr_highlights) en cámara lenta con el telestrador, y la frase de
///      Lalo y Gertrudis según qué pasó en él.
///   3. Estadio: Rocco presenta la PRUEBA del bloque (scr_score_trials: cada mapache suma sus puntos
///      de a uno, de menor a mayor) y dice si sigue la partida, hay desempate o tenemos campeón.
///   4. Si alguien llegó a la meta, el pase al podio (scr_show_final). Cierre estándar (estática y la tele que se apaga).
/// SKIP: el primero ADELANTA (avance rápido de cinta) hasta el estadio; durante la prueba, otro SKIP va al cierre.
/// Es solo una LISTA DE BEATS (ADR-005): los textos salen de "intermission" en tv_es.json.

/// @desc Arma el show de entretiempo del bloque que acaba de terminar.
function show_intermission_create() {
    var _g = 0;
    var _beats = show_group([show_beat_cut()], _g++);   // de la acción, directo a la tele

    // 1. Estudio: apertura y resumen del bloque.
    show_append(_beats, show_group(show_beats_from_lines(show_im_pick("open")), _g++));
    var _topics = show_intermission_topics();
    for (var _i = 0; _i < array_length(_topics); _i++) {
        var _lines = show_im_pick(_topics[_i].key);
        show_append(_beats, show_group(show_beats_from_lines(_lines, show_scene_studio, _topics[_i].tokens), _g++));
    }

    // 2. Mejores momentos.
    var _clips = highlights_get_clips();
    if (array_length(_clips) == 0) {
        show_append(_beats, show_group(show_beats_from_lines(show_im_pick("no_highlights")), _g++));
    } else {
        show_append(_beats, show_group(show_beats_from_lines(show_im_pick("highlights_intro")), _g++));
        for (var _c = 0; _c < array_length(_clips); _c++) {
            var _com = show_clip_comment(_clips[_c].event);
            var _hl  = global.tv_intermission[$ "highlights"] ?? {};
            var _var = _hl[$ _com.key] ?? [];
            // Todas las líneas del clip comparten _data: la repetición sigue corriendo de una a otra.
            var _say = show_beats_from_lines(show_pick_lines(_var), show_scene_replay, _com.tokens, { clip: _clips[_c], t: 0 });
            show_append(_beats, show_group(show_append([show_beat_cut()], _say), _g++));
        }
    }

    // 3. Pase al estadio: Rocco y la PRUEBA que muestra el puntaje (scr_score_trials).
    show_append(_beats, show_group(show_beats_from_lines(show_im_pick("to_stadium")), _g++));
    var _ff_to = array_length(_beats);   // el SKIP adelanta hasta aquí: el corte al estadio
    show_append(_beats, show_group([show_beat_cut()], _g));
    show_append(_beats, show_group(show_intermission_trial(), _g++));
    // ¿Hay campeón? El MISMO programa sigue con el pase al podio (no se apaga para volver a prenderse).
    if (match_champion() >= 0) {
        global.match.winner = match_champion();
        show_append(_beats, show_group(show_final_beats_to_podium(), _g++));
    }

    var _r = show_runner_create(_beats, show_intermission_tokens());
    _r.ff_to = _ff_to;   // 1.er SKIP: avance rápido hasta la prueba; 2.o SKIP: al cierre
    _r.skip_to = array_length(_beats);                           // el SKIP lleva al cierre...
    show_append(_beats, show_group(show_beats_ending(), _g++));  // ...estática y la tele que se apaga
    return _r;
}

/// @desc {marcas} de todo el show.
function show_intermission_tokens() {
    var _t = lobby_tv_tokens();
    _t.bloque = global.match.stats.block_num;
    _t.meta   = global.match.settings.score_to_win;
    return _t;
}

/// @desc {jugador} = "Jugador N" y {apodo} = su apodo del torneo (el de la presentación).
/// @param {Real} _p player_index.
/// @param {Struct} [_into] Struct al que se le agregan (por defecto uno nuevo).
function show_player_tokens(_p, _into = {}) {
    var _name = player_display_name(_p);   // el nombre de su perfil, o "Invitado N"
    _into.jugador = _name;
    _into.apodo   = global.match.players_joined[_p][$ "nick"] ?? _name;   // sin presentación: su nombre
    return _into;
}

/// @desc Una variante al azar de un tema de "intermission" (lista de líneas), o [] si no existe.
function show_im_pick(_key) {
    return show_pick_lines(global.tv_intermission[$ _key] ?? []);
}

/// @desc Una variante al azar de una lista de variantes (cada una, una lista de líneas); [] si no hay.
function show_pick_lines(_variants) {
    return (array_length(_variants) > 0) ? _variants[irandom(array_length(_variants) - 1)] : [];
}

// =============================================================================
// RESUMEN DEL BLOQUE (qué comentan, según las estadísticas)
// =============================================================================

/// @desc Temas del resumen: [{ key, tokens }]. Primero el que más bajas hizo (o "quiet" si nadie
///       mató a nadie); después hasta SHOW_SUMMARY_TOPICS datos de color, al azar entre los que pasaron.
function show_intermission_topics() {
    var _b = global.match.stats.block;
    var _out = [];
    var _top = match_stats_top("kills");
    if (_top >= 0) array_push(_out, { key: "top_killer", tokens: show_player_tokens(_top, { n: _b.kills[_top] }) });
    else           array_push(_out, { key: "quiet", tokens: {} });

    // Cada campo de MatchStats con su tema en el JSON (mismo nombre).
    static _flavors = ["crushes", "stomps", "fake_wins", "last_deaths", "self_kills", "multi_kills", "falls"];
    var _found = [];
    for (var _i = 0; _i < array_length(_flavors); _i++) {
        var _p = match_stats_top(_flavors[_i]);
        if (_p >= 0) array_push(_found, { key: _flavors[_i], tokens: show_player_tokens(_p, { n: _b[$ _flavors[_i]][_p] }) });
    }
    array_shuffle_ext(_found);
    for (var _i = 0; _i < min(SHOW_SUMMARY_TOPICS, array_length(_found)); _i++) array_push(_out, _found[_i]);
    return _out;
}

/// @desc Qué frase le toca a un clip según su evento: { key (tema de "highlights"), tokens }.
function show_clip_comment(_ev) {
    var _d = _ev.data;
    var _tok = {};
    switch (_ev.type) {
        case MATCH_EVENT.MULTI_KILL:
            show_player_tokens(_d.killer, _tok);
            _tok.n = _d.count;
            return { key: "multi", tokens: _tok };
        case MATCH_EVENT.FAKE_DEATH_WIN:
            return { key: "fake", tokens: show_player_tokens(_d.winner, _tok) };
        case MATCH_EVENT.LAST_STANDING_DEATH:
            return { key: "last", tokens: show_victim_tokens(_d.victim, _tok) };
    }
    // Una baja (KILL o SELF_KILL): ¿alguien más lo mató, o fue solo?
    show_victim_tokens(_d.victim, _tok);
    var _killer = _d[$ "killer"] ?? -1;
    if (_killer < 0 || _killer == _d.victim) {
        switch (_d.cause) {
            case KILL_CAUSE.FALL:   return { key: "fall", tokens: _tok };
            case KILL_CAUSE.SPIKES: return { key: "spikes", tokens: _tok };
            case KILL_CAUSE.CRUSH:  return { key: "own_crate", tokens: _tok };
        }
        return { key: "self", tokens: _tok };
    }
    show_player_tokens(_killer, _tok);   // {jugador} = el que lo hizo
    _tok.arma = string_lower(_d.weapon);
    switch (_d.cause) {
        case KILL_CAUSE.CRUSH: return { key: "crush", tokens: _tok };
        case KILL_CAUSE.STOMP: return { key: "stomp", tokens: _tok };
        case KILL_CAUSE.FALL:  return { key: "thrown", tokens: _tok };   // lo lanzaron al vacío
    }
    return { key: "bullet", tokens: _tok };
}

/// @desc {victima} = "Jugador N" de la víctima.
function show_victim_tokens(_p, _into) {
    _into.victima = "Jugador " + string(_p + 1);
    return _into;
}

// =============================================================================
// ESTADIO (Rocco y la prueba del bloque)
// =============================================================================

/// @desc Rocco en el estadio con la prueba del bloque (sorteada): apertura, presenta la prueba, los
///       mapaches suman sus puntos de a uno (BeatScoreTrial), quién lidera y qué sigue. Todas las líneas
///       comparten la misma prueba (data): la escena no vuelve a empezar entre una y otra.
function show_intermission_trial() {
    var _in   = global.tv_intermission;
    var _key  = score_trial_next();
    var _data = score_trial_create(_key);
    var _lead = match_leaders();
    var _tok  = { puntos: _lead.points, prueba: score_trial_title(_key) };
    var _one  = (array_length(_lead.players) == 1);
    if (_one) show_player_tokens(_lead.players[0], _tok);

    var _next;
    if (_lead.points < global.match.settings.score_to_win) _next = "scores_continue";
    else _next = _one ? "scores_winner" : "scores_tiebreak";

    var _info  = global.tv_trials[$ _key] ?? {};
    // Líneas de Rocco: dos antes de la prueba y dos después (undefined = la animación de la prueba).
    var _texts = [show_pick(_in[$ "scores_open"] ?? []), show_pick(_info[$ "intro"] ?? []), undefined,
                  show_pick(_in[$ _one ? "scores_leader" : "scores_tie"] ?? []), show_pick(_in[$ _next] ?? [])];
    var _beats = [];
    for (var _i = 0; _i < array_length(_texts); _i++) {
        if (_texts[_i] == undefined)  array_push(_beats, new BeatScoreTrial(_data));
        else if (_texts[_i] != "")    array_push(_beats, new BeatSay("rocco", _texts[_i], show_scene_trial, _tok, _data));
    }
    return _beats;
}

// =============================================================================
// ESCENAS (fondos de BeatSay: function(beat, r, talking))
// =============================================================================

/// @desc REPETICIÓN: el clip en cámara lenta con el telestrador, en un recuadro sobre la caja de
///       diálogo. beat.data = { clip, t } (compartido por las líneas del clip: no vuelve a empezar).
function show_scene_replay(_beat, _r, _talking) {
    var _d = _beat.data;
    var _c = _d.clip;
    // Fondo: el naranja del canal en franjas, como un "especial".
    draw_rectangle_colour(0, 0, TV_W, TV_H, SHOW_COL_WALL, SHOW_COL_WALL, c_black, c_black, false);
    for (var _x = -TV_H; _x < TV_W; _x += 20) {
        var _x0 = _x + (global.tv.frame div 2) mod 20;
        draw_triangle_colour(_x0, 0, _x0 + 8, 0, _x0 - TV_H + 8, TV_H, SHOW_COL_WALL_TOP, SHOW_COL_WALL_TOP, SHOW_COL_WALL_TOP, false);
    }
    // Marco y clip. La TV se dibuja una vez por frame (tv_render): t avanza un frame por frame.
    draw_rectangle_colour(SHOW_REPLAY_X - 2, SHOW_REPLAY_Y - 2, SHOW_REPLAY_X + SHOW_REPLAY_W + 1,
                          SHOW_REPLAY_Y + SHOW_REPLAY_H + 1, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
    highlight_clip_draw(_c, _d.t mod highlight_clip_length(_c), SHOW_REPLAY_X, SHOW_REPLAY_Y, SHOW_REPLAY_W, SHOW_REPLAY_H);
    _d.t += show_runner_speed(_r);   // en avance rápido, la repetición también corre
    // Cartel REPETICIÓN con el punto rojo que parpadea.
    var _lx = SHOW_REPLAY_X + 4;
    var _ly = SHOW_REPLAY_Y + 4;
    var _lw = tv_text_width("REPETICION", TV_TEXT_SMALL) + 14;
    draw_set_alpha(0.75);
    draw_rectangle_colour(_lx, _ly, _lx + _lw, _ly + 11, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    if ((global.tv.frame div 20) mod 2 == 0) draw_circle_colour(_lx + 5, _ly + 5, 2, c_red, c_red, false);
    tv_text(_lx + 10, _ly + 2, "REPETICION", TV_TEXT_SMALL, c_white, fa_left);
}

/// @desc La PRUEBA del bloque de fondo (mientras habla Rocco). beat.data = la prueba (score_trial_create).
function show_scene_trial(_beat, _r, _talking) {
    score_trial_draw(_beat.data);
}
