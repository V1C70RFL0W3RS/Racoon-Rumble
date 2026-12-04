/// @file scr_round_intro
/// INICIO DE RONDA FRENÉTICO (pedido del usuario): 3, 2, 1 rápido (ROUND_COUNT_STEP_FRAMES cada número) con el
/// número que entra de golpe, rayos de color y un aro que se expande; cada jugador marcado con su color (J1, J2...);
/// un pitido por número que sube de tono, "¡YA!" con destello y la música de la partida mientras se pelea.
/// Al terminar la ronda: cartel con una frase al azar ("¡J1 ARRASÓ!"...) en el color del ganador, con rebote, y fanfarria (o empate).
/// Solo mira global.match (estado y timer): no cambia el flujo de scr_match. Cada equipo lo hace por su cuenta
/// (en LAN el cliente recibe el estado del host): los sonidos no se mandan por la red.

/// @desc Estado propio (qué número ya sonó, cuándo fue el ¡YA!, la música). Se llama una vez (obj_game_manager).
function round_intro_init() {
    global.round_fx = { n: -1, go_at: -100000, beat_at: -100000, last_state: -1, music: -1, over_at: -100000 };
}

/// @desc Número que se ve (3, 2, 1) y cuánto lleva ese número (0..1). n = 0: no está contando.
function round_intro_count() {
    var _m = global.match;
    if ((_m[$ "state"] ?? -1) != MATCH_STATE.COUNTDOWN) return { n: 0, k: 0 };
    var _t = max(0, _m.timer);
    var _n = clamp(ceil(_t / ROUND_COUNT_STEP_FRAMES), 1, ROUND_COUNT_STEPS);
    var _k = 1 - (_t - (_n - 1) * ROUND_COUNT_STEP_FRAMES) / ROUND_COUNT_STEP_FRAMES;
    return { n: _n, k: clamp(_k, 0, 1) };
}

/// @desc Step (obj_game_manager, después de match_update): pitidos, ¡YA! y la música de la partida.
function round_intro_step() {
    var _fx = global.round_fx;
    var _st = global.match[$ "state"] ?? -1;
    var _c = round_intro_count();
    if (_c.n > 0 && _c.n != _fx.n) {   // número nuevo: pitido, cada uno más agudo
        var _i = audio_play_sfx(snd_round_beep, 0, SFX_PRIORITY_NORMAL, 1, false);
        if (_i >= 0) audio_sound_pitch(_i, 1 + (ROUND_COUNT_STEPS - _c.n) * ROUND_BEEP_PITCH_STEP);
        _fx.beat_at = current_time;
    }
    _fx.n = _c.n;
    if (_st == MATCH_STATE.PLAYING && _fx.last_state == MATCH_STATE.COUNTDOWN) {   // ¡YA!
        audio_play_sfx(snd_round_go, 0, SFX_PRIORITY_HIGH, 1, false);
        _fx.go_at = current_time;
        if (audio_is_playing(_fx.music)) audio_stop_sound(_fx.music);
        _fx.music = audio_music_play(snd_round_music, ROUND_MUSIC_GAIN);
    }
    // Se terminó la pelea (ronda ganada, entretiempo, podio, de vuelta a la casa): la música se va.
    if (_st != MATCH_STATE.PLAYING && _st != _fx.last_state && audio_is_playing(_fx.music)) {
        var _now = global[$ "music_now"];
        if (_now != undefined && _now.inst == _fx.music) audio_music_fade(ROUND_MUSIC_FADE_MS);
        else audio_sound_gain(_fx.music, 0, ROUND_MUSIC_FADE_MS);
    }
    if (_st == MATCH_STATE.ROUND_OVER && _fx.last_state != MATCH_STATE.ROUND_OVER) {   // ganó alguien (o empate)
        audio_play_sfx(global.match.winner >= 0 ? snd_round_win : snd_round_draw, 0, SFX_PRIORITY_HIGH, 1, false);
        _fx.over_at = current_time;
    }
    _fx.last_state = _st;
}

/// @desc Draw GUI: el número (o ¡YA!) con rayos y aro, y la marca de cada jugador; al terminar, el cartel del ganador.
function round_intro_draw() {
    if ((global.match[$ "state"] ?? -1) == MATCH_STATE.ROUND_OVER) { round_outro_draw(); return; }
    var _fx = global.round_fx;
    var _c = round_intro_count();
    var _go_t = current_time - _fx.go_at;
    var _go = _c.n == 0 && _go_t < ROUND_GO_MS && (global.match[$ "state"] ?? -1) == MATCH_STATE.PLAYING;
    if (_c.n == 0 && !_go) return;
    var _r = tv_game_rect_gui();
    var _cx = (_r[0] + _r[2]) / 2, _cy = (_r[1] + _r[3]) * 0.42;
    var _rh = _r[3] - _r[1];
    var _k = _go ? _go_t / ROUND_GO_MS : _c.k;   // 0..1 dentro del número
    var _col = _go ? ROUND_COL_GO : [ROUND_COL_1, ROUND_COL_2, ROUND_COL_3][_c.n - 1];
    var _calm = global.settings.reduce_flashes;

    var _sc = gpu_get_scissor();   // DECISIÓN: ningún efecto de la cuenta pisa el marco de la tele
    gpu_set_scissor(_r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1]);
    // Destello del ¡YA! (no con "Reducir destellos")
    if (_go && !_calm) {
        draw_set_alpha(0.35 * (1 - min(1, _go_t / 220)));
        draw_rectangle_colour(_r[0], _r[1], _r[2], _r[3], c_white, c_white, c_white, c_white, false);
    }
    // Rayos que giran detrás del número
    var _ra = (_go ? 0.22 * (1 - _k) : 0.16) * (_calm ? 0.5 : 1);
    draw_set_alpha(_ra);
    var _len = _rh * (_go ? 0.6 + _k : 0.6), _rot = current_time * 0.12;
    for (var i = 0; i < ROUND_RAYS; i++) {
        var _a = _rot + i * 360 / ROUND_RAYS;
        draw_triangle_colour(_cx, _cy, _cx + lengthdir_x(_len, _a - 5), _cy + lengthdir_y(_len, _a - 5),
                             _cx + lengthdir_x(_len, _a + 5), _cy + lengthdir_y(_len, _a + 5), _col, _col, _col, false);
    }
    // Aro que se expande en cada golpe
    var _ring = min(1, (current_time - (_go ? _fx.go_at : _fx.beat_at)) / 350);
    draw_set_alpha(0.8 * (1 - _ring));
    var _rr = _rh * (0.08 + 0.35 * _ring);
    for (var w = 0; w < max(2, ui_scale() * 3); w++) draw_circle_colour(_cx, _cy, _rr + w, _col, _col, true);
    draw_set_alpha(1);

    // El número: entra grande y de golpe (en el primer cuarto) y se va apagando al final
    var _in = min(1, _k * 4);
    var _pop = 1 + 1.6 * power(1 - _in, 3);
    var _str = _go ? tv_upper(text("round.go")) : string(_c.n);
    draw_set_font(fnt_title);
    var _base = max(1, floor(_rh * (_go ? 0.16 : 0.26) / max(1, string_height("0"))));
    var _s = _base * _pop;
    var _alpha = _go ? 1 - max(0, (_k - 0.6) / 0.4) : 1 - max(0, (_k - 0.85) / 0.15);
    var _wob = _go ? 0 : sin(current_time * 0.05) * 4 * (1 - _in);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    var _o = max(2, _base * 2);
    draw_text_transformed_colour(_cx + _o, _cy + _o, _str, _s, _s, _wob, c_black, c_black, c_black, c_black, _alpha);
    draw_text_transformed_colour(_cx, _cy, _str, _s, _s, _wob, _col, _col, merge_colour(_col, c_white, 0.5), merge_colour(_col, c_white, 0.5), _alpha);
    draw_set_halign(fa_left); draw_set_valign(fa_top);

    round_intro_draw_players(_go ? 1 - _k : 1);
    gpu_set_scissor(_sc);
}

/// @desc Marca de cada jugador: su nombre en una plaquita de su color con una flecha que rebota encima de la cabeza y un
///       aro de su color que late a cada número. _a = opacidad (se va con el ¡YA!).
function round_intro_draw_players(_a) {
    if (_a <= 0) return;
    var _sc = ui_scale();
    var _beat = min(1, (current_time - global.round_fx.beat_at) / 300);
    draw_set_font(fnt_body);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    with (obj_player) {
        if (state == PLAYER_STATE.DEAD) continue;
        var _col = global.player_palette[player_get_color_index(player_index) mod array_length(global.player_palette)].light;
        var _px = world_to_gui_x(x), _py = world_to_gui_y(y - sprite_height * 0.5);
        var _top = world_to_gui_y(bbox_top);
        // aro que late
        draw_set_alpha(_a * (0.35 + 0.6 * (1 - _beat)));
        var _rr = (world_to_gui_y(y) - _top) * (0.7 + 0.8 * _beat);
        for (var w = 0; w < max(2, _sc * 2); w++) draw_circle_colour(_px, _py, _rr + w, _col, _col, true);
        // plaquita y flecha que rebota
        draw_set_alpha(_a);
        var _bob = abs(sin(current_time * 0.012)) * 6 * _sc;
        var _ty = _top - 18 * _sc - _bob;
        if (player_index >= array_length(global.match.players_joined)) continue;
        var _lbl = text("round.player", { name: player_display_name(player_index) });
        var _tw = string_width(_lbl) * _sc / 2 + 6 * _sc, _th = string_height("M") * _sc / 2 + 3 * _sc;
        draw_rectangle_colour(_px - _tw, _ty - _th, _px + _tw, _ty + _th, c_black, c_black, c_black, c_black, false);
        draw_rectangle_colour(_px - _tw + _sc, _ty - _th + _sc, _px + _tw - _sc, _ty + _th - _sc, _col, _col, _col, _col, false);
        draw_text_transformed_colour(_px, _ty, _lbl, _sc, _sc, 0, c_black, c_black, c_black, c_black, _a);
        var _ay = _ty + _th + 2 * _sc;
        draw_triangle_colour(_px - 5 * _sc, _ay, _px + 5 * _sc, _ay, _px, _ay + 6 * _sc, _col, _col, _col, false);
    }
    draw_set_alpha(1);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
}

/// @desc Cartel del fin de ronda (Draw GUI): una franja oscura que se abre en el medio de la pantalla y el texto
///       en el color del ganador, que entra grande y rebota hasta quedarse quieto. Empate: gris.
function round_outro_draw() {
    var _m = global.match;
    var _t = current_time - global.round_fx.over_at;
    var _r = tv_game_rect_gui();
    var _w = _r[2] - _r[0], _h = _r[3] - _r[1];
    var _cx = _r[0] + _w / 2, _cy = _r[1] + _h * ROUND_WIN_Y;
    var _win = _m.winner >= 0;
    var _col = _win ? global.player_palette[player_get_color_index(_m.winner) mod array_length(global.player_palette)].light
                    : ROUND_COL_DRAW;
    // La frase la eligió el host (round_phrase viaja en la foto de la red): la misma en todos los equipos.
    var _seed = global.match[$ "round_phrase"] ?? 0;
    var _str = tv_upper(_win ? text_pick("round.win", { name: player_display_name(_m.winner) }, _seed)
                             : text_pick("round.draw", undefined, _seed));
    var _sc = gpu_get_scissor();   // como la cuenta: nada pisa el marco de la tele
    gpu_set_scissor(_r[0], _r[1], _w, _h);

    // franja: se abre en ROUND_WIN_OPEN_MS
    var _open = 1 - power(1 - min(1, _t / ROUND_WIN_OPEN_MS), 3);
    var _bh = _h * ROUND_WIN_BAND_H * 0.5 * _open;
    draw_set_alpha(0.75);
    draw_rectangle_colour(_r[0], _cy - _bh, _r[2], _cy + _bh, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    var _lw = max(2, ui_scale() * 2);
    draw_rectangle_colour(_r[0], _cy - _bh - _lw, _r[2], _cy - _bh, _col, _col, _col, _col, false);
    draw_rectangle_colour(_r[0], _cy + _bh, _r[2], _cy + _bh + _lw, _col, _col, _col, _col, false);

    // texto: entra grande y rebota (resorte que se calma)
    draw_set_font(fnt_title);
    var _base = max(1, min(floor(_h * ROUND_WIN_TEXT_H / max(1, string_height("M"))),
                           floor(_w * 0.9 / max(1, string_width(_str)))));
    var _ts = _t / 1000;
    var _spring = exp(-_ts * 7) * cos(_ts * 26);
    var _s = _base * max(0.2, 1 + ROUND_WIN_POP * _spring);
    var _rot = _win ? 3 * exp(-_ts * 5) * sin(_ts * 20) : 0;
    var _a = min(1, _t / 80);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    var _o = max(2, _base * 2);
    draw_text_transformed_colour(_cx + _o, _cy + _o, _str, _s, _s, _rot, c_black, c_black, c_black, c_black, _a);
    draw_text_transformed_colour(_cx, _cy, _str, _s, _s, _rot, merge_colour(_col, c_white, 0.4), merge_colour(_col, c_white, 0.4), _col, _col, _a);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
    gpu_set_scissor(_sc);
}
