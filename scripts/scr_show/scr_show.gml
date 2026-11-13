/// @file scr_show
/// Director de escenas de la TV (ver plan, Fase 7 y ADR-005). Un SHOW es una lista de BEATS (pasos)
/// que un RUNNER ejecuta de a uno: "Rocco dice X", "esperar", "mostrar la placa"... Los shows son
/// DATOS: armar uno nuevo es una lista de beats, no código nuevo.
///
/// Cada beat es un struct con tres funciones (todas reciben el runner):
///   start(r)  una vez, al empezar;   step(r) → true cuando terminó;   draw(r) dibuja en la TV.
/// (Y subtitle(r) → texto del subtítulo, "" si no habla nadie.)
/// El runner guarda lo común: beat actual (i), frames dentro del beat (t) y tokens (para {marcas}).
/// Agregar un tipo de beat = una función constructora nueva; el runner no cambia.

// =============================================================================
// RUNNER
// =============================================================================

/// @param {Array} _beats Lista de beats.
/// @param {Struct} [_tokens] Valores para las {marcas} de los textos (tv_format).
function show_runner_create(_beats, _tokens = {}) {
    return { beats: _beats, i: 0, t: 0, done: false, tokens: _tokens, gain: 1 };
}

/// @desc Un frame del show. Llamar una vez por Step.
function show_runner_step(_r) {
    if (_r.done) return;
    var _b = _r.beats[_r.i];
    if (_r.t == 0) _b.start(_r);
    _r.t++;
    if (_b.step(_r)) show_runner_next(_r);
}

/// @desc Pasa al beat siguiente (o termina el show). También es el "saltar escena".
function show_runner_next(_r) {
    _r.i++;
    _r.t = 0;
    if (_r.i >= array_length(_r.beats)) _r.done = true;
}

/// @desc Subtítulo del momento ("Rocco: texto que va saliendo"), o "" si nadie habla. Para mostrar lo
///       que se dice cuando la TV se ve chica (la del lobby).
function show_runner_subtitle(_r) {
    if (_r.done || array_length(_r.beats) == 0) return "";
    return _r.beats[_r.i].subtitle(_r);
}

/// @desc Dibuja el beat actual en la TV. Tiene la forma de un programa de scr_tv: function(info).
function show_runner_draw(_r) {
    if (_r.done || array_length(_r.beats) == 0) return;
    _r.beats[_r.i].draw(_r);
}

// =============================================================================
// BEATS
// =============================================================================

/// @desc Un presentador habla: escena del estudio, su boca se mueve, el texto se escribe letra por
///       letra con su voz, y queda un rato en pantalla.
/// @param {String} _who Clave del presentador ("rocco", "lalo", "gertrudis").
/// @param {String} _text Texto (puede llevar {marcas}).
function BeatSay(_who, _text) constructor {
    who = _who;
    raw = _text;
    text = "";
    shown = 0;        // letras visibles
    hold  = 0;        // frames que lleva completo

    static start = function(_r) {
        text  = tv_format(raw, _r.tokens);
        shown = 0;
        hold  = 0;
    };
    static step = function(_r) {
        var _len = string_length(text);
        if (shown < _len) {
            var _before = floor(shown);
            shown = min(_len, shown + SHOW_TYPE_SPEED);
            // Un "blip" de su voz cada SHOW_VOICE_EVERY letras (no en los espacios).
            if (floor(shown) div SHOW_VOICE_EVERY != _before div SHOW_VOICE_EVERY
                && string_char_at(text, floor(shown)) != " ") {
                var _sp = tv_speaker(who);
                if (_sp != undefined && _sp.voice >= 0) audio_play_sfx(_sp.voice, SHOW_VOICE_PITCH_VAR, SFX_PRIORITY_NORMAL, _r.gain);
            }
            return false;
        }
        return ++hold >= SHOW_HOLD_BASE + _len * SHOW_HOLD_PER_CHAR;
    };
    static subtitle = function(_r) {
        var _sp = tv_speaker(who);
        return (_sp == undefined) ? "" : _sp.short + ": " + string_copy(text, 1, floor(shown));
    };
    static draw = function(_r) {
        var _talking = (shown < string_length(text));
        show_draw_studio(who, _talking, _r.t);
        show_draw_dialogue(who, string_copy(text, 1, floor(shown)));
    };
}

/// @desc Muestra un programa de scr_tv (p. ej. la placa del torneo) durante un tiempo.
/// @param {Function} _program function(info).
/// @param {Real} _frames Cuánto dura.
/// @param {Function} [_info_fn] function() → info para el programa (se llama cada frame: datos en vivo).
function BeatProgram(_program, _frames, _info_fn = undefined) constructor {
    program = _program;
    frames  = _frames;
    info_fn = _info_fn;
    static start = function(_r) {};
    static step  = function(_r) { return _r.t >= frames; };
    static draw  = function(_r) { program((info_fn != undefined) ? info_fn() : _r.tokens); };
    static subtitle = function(_r) { return ""; };
}

/// @desc Arma la lista de beats de una charla del archivo de datos ([{who, text}, ...]).
function show_beats_from_lines(_lines) {
    var _beats = [];
    for (var _i = 0; _i < array_length(_lines); _i++) {
        array_push(_beats, new BeatSay(_lines[_i].who, _lines[_i].text));
    }
    return _beats;
}

// =============================================================================
// SHOWS ARMADOS
// =============================================================================

/// @desc Show de la TV del lobby: la placa del torneo un rato y después una charla de los
///       presentadores, elegida sin repetir hasta agotarlas. Al terminar, obj_tv pide el siguiente.
function show_lobby_next() {
    var _bag = global.tv.chatter_bag;
    if (array_length(_bag) == 0) {
        for (var _i = 0; _i < array_length(global.tv_lobby_chatter); _i++) array_push(_bag, _i);
        array_shuffle_ext(_bag);
    }
    var _beats = [new BeatProgram(tv_program_lobby_wait, SHOW_LOBBY_CARD_FRAMES, lobby_tv_info)];
    if (array_length(_bag) > 0) {
        var _talk = show_beats_from_lines(global.tv_lobby_chatter[array_pop(_bag)]);
        for (var _k = 0; _k < array_length(_talk); _k++) array_push(_beats, _talk[_k]);
    }
    var _r = show_runner_create(_beats, lobby_tv_tokens());
    _r.gain = SHOW_LOBBY_GAIN;   // la tele de la sala suena más bajo que el juego
    return _r;
}

// =============================================================================
// ESCENAS Y CAJA DE DIÁLOGO (dibujan en la superficie de la TV, 0..TV_W x 0..TV_H)
// =============================================================================

/// @desc El estudio de TCTV: pared con el logo, monitores, escritorio y los tres presentadores. El que
///       habla mueve la boca; los demás parpadean de vez en cuando.
/// @param {String} _speaker Clave de quien habla ("" = nadie).
/// @param {Bool} _talking ¿Está escribiendo su texto ahora? (mueve la boca)
/// @param {Real} _t Frames dentro del beat (animación).
function show_draw_studio(_speaker, _talking, _t) {
    var _f = global.tv.frame;
    // Pared en franjas y logo grande del canal.
    draw_rectangle_colour(0, 0, TV_W, TV_H, SHOW_COL_WALL_TOP, SHOW_COL_WALL_TOP, SHOW_COL_WALL, SHOW_COL_WALL, false);
    for (var _x = 0; _x < TV_W; _x += 32) draw_line_colour(_x, 0, _x, 118, SHOW_COL_WALL_LINE, SHOW_COL_WALL_LINE);
    draw_set_alpha(0.25);
    draw_circle_colour(TV_W / 2, 50, 34, TV_COL_BRAND, TV_COL_BRAND, false);
    draw_set_alpha(1);
    tv_text(TV_W / 2, 42, "TC15", TV_TEXT_BIG, TV_COL_BRAND, fa_center);
    // Monitores a los costados, con estática de colores.
    for (var _k = 0; _k < 2; _k++) {
        var _mx = (_k == 0) ? 18 : TV_W - 62;
        draw_rectangle_colour(_mx, 22, _mx + 44, 52, c_black, c_black, c_black, c_black, false);
        var _c = make_colour_hsv((_f * 2 + _k * 90) mod 255, 120, 160);
        draw_rectangle_colour(_mx + 2, 24, _mx + 42, 50, _c, c_black, _c, c_black, false);
    }

    // Presentadores detrás del escritorio. Quien habla, un poco más iluminado.
    var _keys = ["lalo", "rocco", "gertrudis"];
    for (var _i = 0; _i < 3; _i++) {
        var _sp = tv_speaker(_keys[_i]);
        if (_sp == undefined) continue;
        var _pose = 0;
        if (_keys[_i] == _speaker && _talking) {
            _pose = [1, 2, 1, 0][(_t div SHOW_MOUTH_FRAMES) mod 4];
        } else if (((_f + _i * 53) mod SHOW_BLINK_EVERY) < SHOW_BLINK_FRAMES) {
            _pose = 3;
        }
        var _col = (_keys[_i] == _speaker || _speaker == "") ? c_white : SHOW_COL_DIM;
        draw_sprite_ext(spr_tv_hosts, _sp.frame + _pose, _sp.x, SHOW_HOSTS_Y, 1, 1, 0, _col, 1);
    }

    // Escritorio con el frente naranja del canal.
    draw_rectangle_colour(0, 112, TV_W, 124, SHOW_COL_DESK_TOP, SHOW_COL_DESK_TOP, SHOW_COL_DESK_TOP, SHOW_COL_DESK_TOP, false);
    draw_rectangle_colour(0, 124, TV_W, TV_H, SHOW_COL_DESK, SHOW_COL_DESK, SHOW_COL_DESK, SHOW_COL_DESK, false);
    draw_rectangle_colour(40, 126, TV_W - 40, 132, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
}

/// @desc Zócalo de diálogo: placa con el nombre y el rol de quien habla, y su texto debajo.
function show_draw_dialogue(_who, _text) {
    var _sp = tv_speaker(_who);
    if (_sp == undefined) return;
    var _y0 = SHOW_DIALOG_Y;
    var _y1 = TV_H - TV_TICKER_H - 2;

    // Caja del texto.
    draw_set_alpha(0.88);
    draw_rectangle_colour(6, _y0, TV_W - 6, _y1, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    // Placa del nombre (naranja) y el rol (amarillo), apoyadas sobre la caja.
    var _nw = tv_text_width(_sp.name, TV_TEXT_SMALL) + 8;
    var _rw = tv_text_width(_sp.role, TV_TEXT_SMALL) + 8;
    draw_rectangle_colour(6, _y0 - 10, 6 + _nw, _y0, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
    draw_rectangle_colour(6 + _nw, _y0 - 10, 6 + _nw + _rw, _y0, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, false);
    tv_text(10, _y0 - 9, _sp.name, TV_TEXT_SMALL, c_white, fa_left);
    tv_text(10 + _nw, _y0 - 9, _sp.role, TV_TEXT_SMALL, c_black, fa_left);
    // Texto, con salto de línea automático.
    tv_text_ext(12, _y0 + 4, _text, TV_TEXT_SMALL, c_white, TV_W - 24, SHOW_LINE_H);
}
