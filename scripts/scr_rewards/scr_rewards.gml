/// @file scr_rewards
/// PREMIOS AL TERMINAR UNA PARTIDA (plan_perfiles.md §6.5, ADR-009). Se calculan UNA vez, en match_over_begin (host o
/// local), con las estadísticas de toda la partida (global.match.stats.total): monedas, trofeo del campeón,
/// estadísticas de toda la vida y "quién me mató". Cada dispositivo los aplica a SUS perfiles (un jugador remoto los
/// recibe en el mensaje "rewards"). Los invitados no guardan nada. En el podio, la boleta de cada uno.

/// @desc Cuánto vale cada cosa (monedas). Cambiar un valor = cambiarlo aquí.
function profile_rewards_table() {
    return {
        match:     10,   // jugar la partida completa
        kill:      2,    // cada baja
        style:     1,    // extra por baja de pisotón o con caja
        multi:     3,    // doble baja
        round_win: 5,    // ronda ganada
        fake_win:  5,    // extra por ronda ganada haciéndose el muerto
        champion:  25,   // ganar la partida (y +1 trofeo)
    };
}

/// @desc Estadísticas de la partida que se suman a las de toda la vida del perfil (mismas claves que
///       profile_stats_defaults; "rounds" es de toda la partida, no de un jugador).
function rewards_stat_keys() {
    static _k = ["round_wins", "kills", "deaths", "self_kills", "crushes", "stomps", "falls", "multi_kills", "ragdolls",
                 "fake_wins", "last_deaths"];
    return _k;
}

/// @desc Los premios de cada jugador. Pura (se prueba sin partida).
/// @param {Struct} _total MatchStats de toda la partida.
/// @param {Real} _winner player_index del campeón (-1 = nadie).
/// @param {Array} _names Nombre de cada jugador ("" = invitado).
/// @returns {Array} Por jugador: { coins, trophy, stats, killed_by }.
function rewards_compute(_total, _winner, _names) {
    var _t = profile_rewards_table();
    var _n = array_length(_names);
    var _keys = rewards_stat_keys();
    var _out = [];
    for (var i = 0; i < _n; i++) {
        var _champ = (i == _winner);
        var _coins = _t.match + _total.kills[i] * _t.kill + (_total.stomps[i] + _total.crushes[i]) * _t.style
                   + _total.multi_kills[i] * _t.multi + _total.round_wins[i] * _t.round_win + _total.fake_wins[i] * _t.fake_win
                   + (_champ ? _t.champion : 0);
        var _stats = { matches: 1, wins: _champ ? 1 : 0, rounds: _total.rounds };
        for (var k = 0; k < array_length(_keys); k++) _stats[$ _keys[k]] = _total[$ _keys[k]][i];
        var _kb = {};
        for (var k = 0; k < _n; k++) {
            var _c = _total.killed_by[i][k];
            if (_c <= 0) continue;
            var _who = (_names[k] != "") ? _names[k] : text("profile.guest_enemy");
            _kb[$ _who] = (_kb[$ _who] ?? 0) + _c;
        }
        array_push(_out, { coins: _coins, trophy: _champ ? 1 : 0, stats: _stats, killed_by: _kb });
    }
    return _out;
}

/// @desc Suma los premios _r a un perfil, revisa los logros y guarda. → IDs de los logros nuevos.
function rewards_apply(_p, _r) {
    _p.coins += max(0, floor(_r.coins));
    _p.trophies += max(0, floor(_r.trophy));
    _p.stats.coins_earned += max(0, floor(_r.coins));
    var _keys = variable_struct_get_names(_r.stats);
    for (var i = 0; i < array_length(_keys); i++) {
        var _k = _keys[i];
        if (_k == "killed_by" || _k == "coins_earned" || !variable_struct_exists(_p.stats, _k)) continue;   // solo las conocidas
        _p.stats[$ _k] += max(0, floor(_r.stats[$ _k]));
    }
    var _names = variable_struct_get_names(_r.killed_by);
    for (var i = 0; i < array_length(_names); i++) {
        _p.stats.killed_by[$ _names[i]] = (_p.stats.killed_by[$ _names[i]] ?? 0) + max(0, floor(_r.killed_by[$ _names[i]]));
    }
    var _new = achievements_check(_p);
    shop_roll_stock(_p);   // partida terminada: el vendedor trae surtido nuevo (scr_shop)
    profile_changed();
    return _new;
}

/// @desc Al terminar la partida (match_over_begin, host o local): una sola vez, calcula los premios, los aplica a los
///       perfiles de este dispositivo, le manda a cada equipo LAN los de sus jugadores y arma la boleta del podio
///       (global.match.rewards[i] = { coins, trophy, ach }).
function rewards_give() {
    var _m = global.match;
    if (_m[$ "rewards_given"] ?? false) return;
    _m.rewards_given = true;
    var _pj = _m.players_joined;
    var _names = [];
    for (var i = 0; i < array_length(_pj); i++) array_push(_names, _pj[i][$ "name"] ?? "");
    var _r = rewards_compute(_m.stats.total, _m.winner, _names);
    var _fake = _m[$ "debug_fake"] ?? false;   // partida inventada por los atajos de prueba: boleta sí, perfiles no
    _m.rewards = [];
    for (var i = 0; i < array_length(_pj); i++) {
        // Con perfil de este dispositivo (aunque se le haya desconectado el mando al final: igual jugó la partida).
        var _p = (_fake || _pj[i].device_type == "dummy") ? undefined : player_local_profile(i);
        var _ach = (_p != undefined) ? rewards_apply(_p, _r[i]) : [];
        array_push(_m.rewards, { coins: _r[i].coins, trophy: _r[i].trophy, ach: _ach });
        // Remoto: se guarda en su lugar para reenviarlo si se cortó y vuelve (net_host_try_rejoin).
        if (!_fake && _pj[i].device_type == "net") _pj[i].pending_rewards = { id: _m[$ "match_id"] ?? 0, r: _r[i] };
    }
    if (net_is_host()) {
        net_host_send_match();   // primero la boleta de todos (por TCP llega en orden)...
        for (var i = 0; i < array_length(_pj); i++) {   // ...después lo de cada uno (los cortados, al volver)
            if (_pj[i].device_type == "net" && !(_pj[i][$ "left"] ?? false) && is_struct(_pj[i][$ "pending_rewards"])) net_host_send_rewards(i);
        }
    }
}

// =============================================================================
// BOLETA (Draw GUI del podio)
// =============================================================================

/// @desc Una línea por jugador, arriba a la izquierda: nombre, monedas, trofeo y logros nuevos (invitado: no guarda).
function podium_rewards_draw() {
    var _rw = global.match[$ "rewards"];
    if (!is_array(_rw)) return;
    var _n = min(array_length(_rw), array_length(global.match.players_joined));
    var _lines = [];
    for (var i = 0; i < _n; i++) {
        var _r = _rw[i];
        var _t = player_display_name(i) + "  " + text("rewards.coins", { n: _r.coins });
        if (_r.trophy > 0) _t += "  " + text("rewards.trophy");
        if ((global.match.players_joined[i][$ "name"] ?? "") == "") _t += "  " + text("rewards.guest");
        for (var k = 0; k < array_length(_r.ach); k++) _t += "  " + text("rewards.ach", { logro: text("ach." + _r.ach[k] + ".name") });
        array_push(_lines, _t);
    }
    draw_set_font(fnt_body);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _maxw = 0;
    for (var i = 0; i < _n; i++) _maxw = max(_maxw, string_width(_lines[i]));
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    var _lh = string_height("M") * 1.25;
    var _chip = string_height("M") * 0.7;   // ficha con el color del jugador (el texto va claro: se lee siempre)
    var _sc = ui_int_scale(text_fit_scale(_maxw + _chip * 1.5, _n, _lh, _gw * PODIUM_REWARDS_W, _gh * PODIUM_REWARDS_H, max(1, ui_scale() - 1)));   // letra nítida, sin tapar la pancarta
    var _x = _gw * 0.03, _y = _gh * 0.04;
    for (var i = 0; i < _n; i++) {
        var _yy = _y + i * _lh * _sc;
        var _col = global.player_palette[global.match.players_joined[i].color_index].mid;
        draw_rectangle_colour(_x - 4, _yy, _x + (_chip * 1.5 + string_width(_lines[i])) * _sc + 4, _yy + _lh * _sc - 2, c_black, c_black, c_black, c_black, false);
        draw_rectangle_colour(_x, _yy + _lh * _sc * 0.2, _x + _chip * _sc, _yy + _lh * _sc * 0.2 + _chip * _sc, _col, _col, _col, _col, false);
        draw_text_transformed_colour(_x + _chip * 1.5 * _sc, _yy, _lines[i], _sc, _sc, 0, c_white, c_white, c_white, c_white, 1);
    }
}
