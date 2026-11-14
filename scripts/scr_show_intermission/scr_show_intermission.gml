/// @file scr_show_intermission
/// Show de ENTRETIEMPO (plan §5.5): al terminar cada bloque de rondas, TCTV vuelve al aire.
///   1. Estudio: Lalo y Gertrudis abren y comentan el bloque según las ESTADÍSTICAS (scr_match_events):
///      el que más bajas hizo y uno o dos datos "de color" (cajas, pisotones, muertes tontas...).
///   2. MEJORES MOMENTOS: cada clip (scr_highlights) en cámara lenta con el telestrador, y la frase de
///      Lalo y Gertrudis según qué pasó en él.
///   3. Estadio: Rocco anuncia la tabla (en la Fase 8 serán las pruebas animadas) y si sigue la
///      partida, hay desempate o tenemos campeón.
///   4. Cierre estándar (estática y la tele que se apaga); el SKIP de todos lleva directo ahí.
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

    // 3. Pase al estadio: Rocco y la tabla.
    show_append(_beats, show_group(show_beats_from_lines(show_im_pick("to_stadium")), _g++));
    show_append(_beats, show_group([show_beat_cut()], _g));
    show_append(_beats, show_group(show_intermission_scores(), _g++));

    var _r = show_runner_create(_beats, show_intermission_tokens());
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
    var _name = "Jugador " + string(_p + 1);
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
// TABLA (Rocco en el estadio)
// =============================================================================

/// @desc Las líneas de Rocco con la tabla de fondo: apertura, quién lidera y qué sigue.
function show_intermission_scores() {
    var _in   = global.tv_intermission;
    var _lead = match_leaders();
    var _tok  = { puntos: _lead.points };
    var _one  = (array_length(_lead.players) == 1);
    if (_one) show_player_tokens(_lead.players[0], _tok);

    var _next;
    if (_lead.points < global.match.settings.score_to_win) _next = "scores_continue";
    else _next = _one ? "scores_winner" : "scores_tiebreak";

    var _keys = ["scores_open", _one ? "scores_leader" : "scores_tie", _next];
    var _beats = [];
    for (var _i = 0; _i < 3; _i++) {
        var _text = show_pick(_in[$ _keys[_i]] ?? []);
        if (_text != "") array_push(_beats, new BeatSay("rocco", _text, show_scene_scores, _tok));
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
    _d.t++;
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

/// @desc Tabla de puntajes en el estadio: Rocco a la izquierda; a la derecha, cada competidor con su
///       color y una barra hasta la meta.
function show_scene_scores(_beat, _r, _talking) {
    tv_draw_stadium(global.tv.frame);
    var _sp = tv_speaker("rocco");
    if (_sp != undefined) {
        draw_sprite_ext(spr_tv_hosts, _sp.frame + show_host_pose(_talking, _r.t, 0), 50, 128,
                        SHOW_STAGE_SCALE, SHOW_STAGE_SCALE, 0, c_white, 1);
    }

    var _scores = global.match.scores;
    var _n    = array_length(_scores);
    var _goal = max(1, global.match.settings.score_to_win);
    var _x0 = 100;
    var _y0 = 20;
    var _row = min(12, 92 / max(1, _n));
    draw_set_alpha(0.8);
    draw_rectangle_colour(_x0 - 4, _y0 - 2, TV_W - 6, _y0 + 12 + _n * _row, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    tv_text(_x0, _y0, "TABLA - META " + string(_goal), TV_TEXT_SMALL, TV_COL_GOLD, fa_left);
    for (var _p = 0; _p < _n; _p++) {
        var _y   = _y0 + 12 + _p * _row;
        var _col = global.player_palette[global.match.players_joined[_p].color_index].mid;
        tv_text(_x0, _y + 1, "J" + string(_p + 1), TV_TEXT_SMALL, _col, fa_left);
        var _bx = _x0 + 26;
        var _bw = SHOW_SCORE_BAR_W * min(1, _scores[_p] / _goal);
        draw_rectangle_colour(_bx, _y + 2, _bx + SHOW_SCORE_BAR_W, _y + _row - 3, c_dkgray, c_dkgray, c_dkgray, c_dkgray, false);
        if (_bw > 0) draw_rectangle_colour(_bx, _y + 2, _bx + _bw, _y + _row - 3, _col, _col, _col, _col, false);
        tv_text(_bx + SHOW_SCORE_BAR_W + 6, _y + 1, string(_scores[_p]), TV_TEXT_SMALL, c_white, fa_left);
    }
}
