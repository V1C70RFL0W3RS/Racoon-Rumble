/// @file scr_show
/// Director de escenas de la TV (ver plan, Fase 7 y ADR-005). Un SHOW es una lista de BEATS (pasos)
/// que un RUNNER ejecuta de a uno: "Rocco dice X", "mostrar la placa", "estática"... Los shows son
/// DATOS: armar uno nuevo es una lista de beats, no código nuevo.
///
/// Cada beat es un struct con:
///   start(r)  una vez, al empezar;   step(r) → true cuando terminó;   draw(r) dibuja en la TV;
///   subtitle(r) → texto del subtítulo ("" si no habla nadie);   group → número de ESCENA.
/// "Saltar" (todos de acuerdo) salta TODO el programa hasta su cierre (skip_to). Si el show tiene un punto de
/// AVANCE RÁPIDO (ff_to), saltar antes de ese punto no corta: adelanta el show como una cinta en avance rápido
/// (x SHOW_FF_SPEED, mudo, con el efecto de VHS) hasta ese punto, y desde ahí se puede volver a saltar.
/// El runner guarda lo común: beat actual (i), frames dentro del beat (t) y tokens (para {marcas}).
/// Agregar un tipo de beat = una función constructora nueva; el runner no cambia.

// =============================================================================
// RUNNER
// =============================================================================

/// @param {Array} _beats Lista de beats.
/// @param {Struct} [_tokens] Valores para las {marcas} de los textos (tv_format).
function show_runner_create(_beats, _tokens = {}) {
    // skip_to: beat donde empieza el CIERRE (transición de salida). Saltar lleva ahí; por defecto, al final.
    // ff_to: beat hasta donde ADELANTA el saltar (-1 = no hay: saltar va directo al cierre). ff: adelantando.
    return { beats: _beats, i: 0, t: 0, done: false, tokens: _tokens, gain: 1, skip_to: array_length(_beats),
             ff_to: -1, ff: false };
}

/// @desc Un frame del show. Llamar una vez por Step. En avance rápido corre SHOW_FF_SPEED frames del show
///       por cada frame del juego, sin sonido, hasta llegar a ff_to.
function show_runner_step(_r) {
    if (!_r.ff) { show_runner_tick(_r); return; }
    var _gain = _r.gain;
    _r.gain = 0;   // mudo: las voces a toda velocidad serían un ruido
    repeat (SHOW_FF_SPEED) {
        show_runner_tick(_r);
        if (_r.done || _r.i >= _r.ff_to) break;
    }
    _r.gain = _gain;
    if (_r.done || _r.i >= _r.ff_to) {   // llegó: velocidad normal, y ya no hay a dónde adelantar
        _r.ff = false;
        _r.ff_to = -1;
    }
}

/// @desc Avanza el show UN frame.
function show_runner_tick(_r) {
    if (_r.done) return;
    var _b = _r.beats[_r.i];
    if (_r.t == 0) _b.start(_r);
    _r.t++;
    if (_b.step(_r)) show_runner_next(_r);
}

/// @desc Pasa al beat siguiente (o termina el show).
function show_runner_next(_r) {
    _r.i++;
    _r.t = 0;
    if (_r.i >= array_length(_r.beats)) _r.done = true;
}

/// @desc SALTAR. Antes del punto de avance rápido (ff_to), adelanta hasta ahí (ff). Si no, salta TODO
///       el programa: va directo al cierre (skip_to), con su transición (estática y la tele que se apaga).
///       Si ya está en el cierre (o adelantando), no hace nada.
function show_runner_skip(_r) {
    if (_r.done || _r.ff) return;
    if (_r.i < _r.ff_to) { _r.ff = true; return; }
    if (_r.i >= _r.skip_to) return;
    _r.i = _r.skip_to;
    _r.t = 0;
    if (_r.i >= array_length(_r.beats)) _r.done = true;
}

/// @desc Cierre estándar de un show: estática y la tele que se apaga. Es lo que se ve al saltar.
function show_beats_ending() {
    return [show_beat_sfx(new BeatProgram(tv_program_static, SHOW_STATIC_FRAMES), snd_tv_static),
            show_beat_sfx(new BeatProgram(tv_program_power_off, SHOW_POWER_OFF_FRAMES), snd_tv_off)];
}

/// @desc Un golpe corto de estática: el "corte de cámara" entre una escena y la siguiente.
function show_beat_cut() {
    return show_beat_sfx(new BeatProgram(tv_program_static, SHOW_CUT_FRAMES), snd_tv_static);
}

/// @desc Subtítulo del momento ("Rocco: texto que va saliendo"), o "" si nadie habla. Para mostrar lo
///       que se dice cuando la TV se ve chica (la del lobby).
function show_runner_subtitle(_r) {
    if (_r.done || array_length(_r.beats) == 0) return "";
    return _r.beats[_r.i].subtitle(_r);
}

/// @desc ¿El beat actual tapa los agregados del canal? (la tele apagándose: no hay logo ni zócalo)
function show_runner_hides_overlays(_r) {
    return !_r.done && array_length(_r.beats) > 0 && _r.beats[_r.i][$ "program"] == tv_program_power_off;
}

/// @desc Dibuja el beat actual en la TV. Tiene la forma de un programa de scr_tv: function(info).
function show_runner_draw(_r) {
    if (_r.done || array_length(_r.beats) == 0) return;
    _r.beats[_r.i].draw(_r);
    if (_r.ff) show_draw_fast_forward();
}

/// @desc Frames del show que pasan por cada frame del juego (para lo que se anima en el dibujo).
function show_runner_speed(_r) {
    return _r.ff ? SHOW_FF_SPEED : 1;
}

/// @desc Efecto de AVANCE RÁPIDO de una cinta VHS, encima de la imagen: líneas oscuras, bandas de ruido
///       de "tracking" que bajan rápido y el cartel de la casetera con la velocidad.
function show_draw_fast_forward() {
    var _f = global.tv.frame;
    // Líneas oscuras de la cinta (cada 2 px): la imagen se ve "lavada".
    draw_set_alpha(0.18);
    for (var _y = 0; _y < TV_H; _y += 2) draw_line_colour(0, _y, TV_W, _y, c_black, c_black);
    // Dos bandas de ruido blanco que bajan y dan la vuelta.
    for (var _b = 0; _b < 2; _b++) {
        var _by = ((_f * 7 + _b * 101) mod (TV_H + 24)) - 12;
        draw_set_alpha(0.22);
        draw_rectangle_colour(0, _by, TV_W, _by + SHOW_FF_BAND_H, c_white, c_white, c_white, c_white, false);
        draw_set_alpha(0.8);
        repeat (30) {
            var _nx = irandom(TV_W);
            var _ny = _by + irandom(SHOW_FF_BAND_H);
            draw_line_colour(_nx, _ny, _nx + 2 + irandom(10), _ny, c_white, c_white);
        }
    }
    draw_set_alpha(1);
    // Cartel de la casetera: dos triángulos y la velocidad (parpadea como en las videocaseteras).
    if ((_f div 15) mod 2 == 0) {
        var _x = 8;
        var _y = 22;
        draw_triangle_colour(_x, _y, _x, _y + 10, _x + 7, _y + 5, c_white, c_white, c_white, false);
        draw_triangle_colour(_x + 7, _y, _x + 7, _y + 10, _x + 14, _y + 5, c_white, c_white, c_white, false);
        tv_text(_x + 18, _y + 1, "x" + string(SHOW_FF_SPEED), TV_TEXT_SMALL, c_white, fa_left);
    }
}

/// @desc Numera las escenas: a cada beat de _beats le pone el grupo _group (para el "saltar").
function show_group(_beats, _group) {
    for (var _i = 0; _i < array_length(_beats); _i++) _beats[_i].group = _group;
    return _beats;
}

/// @desc Agrega todos los beats de _more al final de _beats.
function show_append(_beats, _more) {
    for (var _i = 0; _i < array_length(_more); _i++) array_push(_beats, _more[_i]);
    return _beats;
}

// =============================================================================
// BEATS
// =============================================================================

/// @desc Un presentador habla: su boca se mueve, el texto se escribe letra por letra con su voz, y
///       queda un rato en pantalla. La escena de fondo la dibuja _scene (estudio, escenario, tarjeta).
/// @param {String} _who Clave del presentador ("rocco", "lalo", "gertrudis").
/// @param {String} _text Texto (puede llevar {marcas}).
/// @param {Function} [_scene] function(beat, r, talking): dibuja el fondo. Por defecto, el estudio.
/// @param {Struct} [_tokens] {marcas} propias de esta línea (se suman a las del runner).
/// @param {Struct} [_data] Datos para la escena (p. ej. qué jugador muestra la tarjeta).
function BeatSay(_who, _text, _scene = show_scene_studio, _tokens = undefined, _data = undefined) constructor {
    who    = _who;
    raw    = _text;
    scene  = _scene;
    tokens = _tokens;
    data   = _data;
    group  = 0;
    sfx    = -1;    // sonido al empezar (show_beat_sfx); -1 = ninguno
    line   = "";    // la frase ya armada. OJO: no llamarlo "text" (choca con la función text() de scr_text)
    shown  = 0;     // letras visibles
    hold   = 0;     // frames que lleva completo

    static start = function(_r) {
        show_beat_play_sfx(self, _r);
        line  = tv_format(tv_format(raw, tokens), _r.tokens);
        shown = 0;
        hold  = 0;
    };
    static step = function(_r) {
        var _len = string_length(line);
        if (shown < _len) {
            var _before = floor(shown);
            shown = min(_len, shown + SHOW_TYPE_SPEED);
            // Un "blip" de su voz cada SHOW_VOICE_EVERY letras (no en los espacios).
            if (floor(shown) div SHOW_VOICE_EVERY != _before div SHOW_VOICE_EVERY
                && string_char_at(line, floor(shown)) != " ") {
                var _sp = tv_speaker(who);
                if (_sp != undefined && _sp.voice != -1 && _r.gain > 0) {
                    audio_play_sfx(_sp.voice, SHOW_VOICE_PITCH_VAR, SFX_PRIORITY_NORMAL, _r.gain, false);
                    music_duck();   // como en la tele: la música baja mientras habla (scr_audio)
                }
            }
            return false;
        }
        return ++hold >= SHOW_HOLD_BASE + _len * SHOW_HOLD_PER_CHAR;
    };
    static subtitle = function(_r) {
        var _sp = tv_speaker(who);
        return (_sp == undefined) ? "" : _sp.short + ": " + string_copy(text_fx_strip(line), 1, floor(shown));   // sin las marcas de efectos
    };
    static draw = function(_r) {
        scene(self, _r, shown < string_length(line));
        show_draw_dialogue(who, line, floor(shown));
    };
}

/// @desc Muestra un programa de scr_tv durante un tiempo.
/// @param {Function} _program function(info).
/// @param {Real} _frames Cuánto dura.
/// @param {Function} [_info_fn] function() → info para el programa (se llama cada frame: datos en vivo).
///        Sin ella, el programa recibe el runner (tiene t = frames dentro del beat, para animar).
function BeatProgram(_program, _frames, _info_fn = undefined) constructor {
    program = _program;
    frames  = _frames;
    info_fn = _info_fn;
    group   = 0;
    sfx     = -1;   // sonido al empezar (show_beat_sfx); -1 = ninguno
    static start    = function(_r) { show_beat_play_sfx(self, _r); };
    static step     = function(_r) { return _r.t >= frames; };
    static draw     = function(_r) { program((info_fn != undefined) ? info_fn() : _r); };
    static subtitle = function(_r) { return ""; };
}

/// @desc Le pone a un beat un sonido que suena cuando empieza. Devuelve el beat (para encadenar).
function show_beat_sfx(_beat, _snd) {
    _beat.sfx = _snd;
    return _beat;
}

/// @desc Hace sonar el sonido del beat (si tiene), al volumen del show (la TV del lobby, más bajo).
function show_beat_play_sfx(_beat, _r) {
    if (_beat.sfx != -1 && _r.gain > 0) audio_play_sfx(_beat.sfx, 0.02, SFX_PRIORITY_NORMAL, _r.gain, false);
}

/// @desc Arma la lista de beats de una charla del archivo de datos ([{who, text}, ...]).
/// @param {Function} [_scene] Escena de fondo de todas las líneas.
/// @param {Struct} [_tokens] {marcas} propias de estas líneas (p. ej. quién es {jugador}).
/// @param {Struct} [_data] Datos para la escena, compartidos por todas las líneas (p. ej. el clip).
function show_beats_from_lines(_lines, _scene = show_scene_studio, _tokens = undefined, _data = undefined) {
    var _beats = [];
    for (var _i = 0; _i < array_length(_lines); _i++) {
        array_push(_beats, new BeatSay(_lines[_i].who, _lines[_i].text, _scene, _tokens, _data));
    }
    return _beats;
}

/// @desc Un elemento al azar de un array (o "" si está vacío).
function show_pick(_arr) {
    return (array_length(_arr) > 0) ? _arr[irandom(array_length(_arr) - 1)] : "";
}

// =============================================================================
// SHOWS ARMADOS
// =============================================================================

/// @desc Show de la TV del lobby: la placa del torneo un rato y después una charla de los
///       presentadores, elegida sin repetir hasta agotarlas. Al terminar, obj_tv pide el siguiente.
function show_lobby_next(_chat = undefined) {
    // _chat: qué charla (índice en tv_lobby_chatter; -1 = ninguna). Sin indicar, la siguiente de la bolsa.
    // En LAN la elige el host y el cliente pide la misma (obj_tv, net_show_target).
    if (_chat == undefined) {
        var _bag = global.tv.chatter_bag;
        if (array_length(_bag) == 0) {
            for (var _i = 0; _i < array_length(global.tv_lobby_chatter); _i++) array_push(_bag, _i);
            array_shuffle_ext(_bag);
        }
        _chat = (array_length(_bag) > 0) ? array_pop(_bag) : -1;
    }
    var _beats = [new BeatProgram(tv_program_lobby_wait, SHOW_LOBBY_CARD_FRAMES, lobby_tv_info)];
    if (_chat >= 0 && _chat < array_length(global.tv_lobby_chatter)) {
        show_append(_beats, show_beats_from_lines(global.tv_lobby_chatter[_chat]));
    }
    var _r = show_runner_create(_beats, lobby_tv_tokens());
    _r.gain = SHOW_LOBBY_GAIN;   // la tele de la sala suena más bajo que el juego
    _r.chat = _chat;
    return _r;
}

/// @desc Show de PRESENTACIÓN del torneo (al sentarse todos): cortina del canal, Rocco abre en el
///       escenario, una tarjeta por competidor, la predicción de Lalo y Gertrudis, Rocco cierra, estática.
///       Cada parte es una escena (se salta entera). Los textos salen de "intro" en tv_es.json.
///       Le pone a cada jugador su apodo del torneo (players_joined[i].nick), para usarlo después.
function show_intro_create() {
    var _in = global.tv_intro;
    var _g = 0;
    var _beats = show_group([show_beat_sfx(new BeatProgram(tv_program_sting, SHOW_STING_FRAMES), snd_tv_jingle)], _g++);
    show_append(_beats, show_group([show_beat_cut()], _g));
    var _open = show_beats_from_lines(show_pick_lines(_in.open), show_scene_stage);   // una variante al azar
    // El público recibe a Rocco. PENDIENTE: snd_crowd_cheer está en SILENCIO a pedido del usuario (las
    // versiones generadas no convencieron); reemplazar el archivo por una grabación (CC0) y listo.
    if (array_length(_open) > 0) show_beat_sfx(_open[0], snd_crowd_cheer);
    show_append(_beats, show_group(_open, _g++));

    var _players = global.match.players_joined;
    for (var _p = 0; _p < array_length(_players); _p++) {
        var _pl  = _players[_p];
        _pl.nick = show_pick(_in.nick_a) + " " + show_pick(_in.nick_b);
        var _hat = _pl.hat_index;
        var _tok = {
            n:     _p + 1,
            color: string_lower(global.player_palette[_pl.color_index].name),
            gorro: string_lower(hat_get_name(_hat)),
            apodo: _pl.nick,
            dato:  show_pick(_in.facts)
        };
        var _line = show_pick((_hat > 0) ? _in.competitor_hat : _in.competitor_nohat);
        var _b = show_beat_sfx(new BeatSay("rocco", _line, show_scene_card, _tok, { player: _p, fact: _tok.dato }),
                               snd_card_whoosh);   // la tarjeta entra deslizándose
        show_append(_beats, show_group([show_beat_cut(), _b], _g++));
    }

    show_append(_beats, show_group([show_beat_cut()], _g));
    show_append(_beats, show_group(show_beats_from_lines(show_pick(_in.predictions)), _g++));
    show_append(_beats, show_group([show_beat_cut()], _g));
    show_append(_beats, show_group(show_beats_from_lines(show_pick_lines(_in.close), show_scene_stage), _g++));

    var _r = show_runner_create(_beats, lobby_tv_tokens());
    _r.skip_to = array_length(_beats);                 // el SKIP lleva al cierre...
    show_append(_beats, show_group(show_beats_ending(), _g++));   // ...que es estática y la tele que se apaga
    return _r;
}

// =============================================================================
// ESCENAS (fondos de BeatSay): function(beat, r, talking). Dibujan en 0..TV_W x 0..TV_H.
// =============================================================================

/// @desc Pose de la boca de quien habla (o parpadeo si está callado).
function show_host_pose(_talking, _t, _seed) {
    if (_talking) return [1, 2, 1, 0][(_t div SHOW_MOUTH_FRAMES) mod 4];
    return (((global.tv.frame + _seed * 53) mod SHOW_BLINK_EVERY) < SHOW_BLINK_FRAMES) ? 3 : 0;
}

function show_scene_studio(_beat, _r, _talking) {
    show_draw_studio(_beat.who, _talking, _r.t);
}

/// @desc El escenario del estadio: público, reflectores y el presentador grande en el centro.
function show_scene_stage(_beat, _r, _talking) {
    tv_draw_stadium(global.tv.frame);
    // Cono de luz sobre el escenario.
    gpu_set_blendmode(bm_add);
    draw_triangle_colour(TV_W / 2, -10, TV_W / 2 - 70, SHOW_SAFE_BOTTOM, TV_W / 2 + 70, SHOW_SAFE_BOTTOM,
                         make_colour_rgb(60, 56, 30), c_black, c_black, false);
    gpu_set_blendmode(bm_normal);
    var _stage = SHOW_SAFE_BOTTOM - 7;   // la cara de arriba del escenario, donde apoya el atril
    show_draw_stage_top(TV_W / 2, _stage);
    var _sp = tv_speaker(_beat.who);
    if (_sp != undefined) {
        draw_sprite_ext(spr_tv_hosts, _sp.frame + show_host_pose(_talking, _r.t, 0), TV_W / 2, SHOW_SAFE_BOTTOM - 5,
                        SHOW_STAGE_SCALE, SHOW_STAGE_SCALE, 0, c_white, 1);
    }
    // El retrato es un BUSTO (cabeza y torso): delante va el atril, tan ancho como el busto, y delante de
    // todo el frente del escenario, que BAJA HASTA EL PISO (no flota). Nunca se ve dónde termina el busto.
    show_draw_lectern(TV_W / 2, _stage);
    show_draw_stage_front(TV_W / 2, _stage);
}

/// @desc Cara de arriba del escenario (se ve un poco desde arriba: más angosta atrás).
function show_draw_stage_top(_x, _y) {
    var _w = SHOW_STAGE_W / 2;
    var _c = merge_colour(TV_COL_BRAND, c_white, 0.15);
    draw_triangle_colour(_x - _w + 6, _y - 5, _x + _w - 6, _y - 5, _x + _w, _y, _c, _c, TV_COL_BRAND, false);
    draw_triangle_colour(_x - _w + 6, _y - 5, _x + _w, _y, _x - _w, _y, _c, TV_COL_BRAND, TV_COL_BRAND, false);
}

/// @desc Frente del escenario: un faldón del naranja del canal que baja hasta el borde de abajo de la imagen
///       (el piso), con filete dorado arriba, pliegues verticales y más oscuro abajo.
function show_draw_stage_front(_x, _y) {
    var _w = SHOW_STAGE_W / 2;
    var _dark = merge_colour(TV_COL_BRAND, c_black, 0.6);
    draw_rectangle_colour(_x - _w, _y, _x + _w, TV_H, TV_COL_BRAND, TV_COL_BRAND, _dark, _dark, false);
    var _fold = merge_colour(TV_COL_BRAND, c_black, 0.3);
    for (var _fx = _x - _w + 6; _fx < _x + _w; _fx += 8) draw_line_colour(_fx, _y + 3, _fx, TV_H, _fold, _fold);
    draw_rectangle_colour(_x - _w, _y, _x + _w, _y + 1, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, false);
    draw_line_colour(_x - _w, _y, _x - _w, TV_H, _dark, _dark);
    draw_line_colour(_x + _w, _y, _x + _w, TV_H, _dark, _dark);
}

/// @desc Atril del locutor: frente recto con el naranja del canal (tan ancho como el busto, para taparle
///       el final), tapa gris que sobresale, franja oscura abajo y el logo XV.
/// @param {Real} _x Centro.
/// @param {Real} _base Donde apoya (la tarima).
function show_draw_lectern(_x, _base) {
    var _w    = SHOW_LECTERN_W / 2;
    var _top  = _base - SHOW_LECTERN_H;
    var _dark = merge_colour(TV_COL_BRAND, c_black, 0.45);
    draw_rectangle_colour(_x - _w, _top, _x + _w, _base, TV_COL_BRAND, TV_COL_BRAND, _dark, _dark, false);
    draw_rectangle_colour(_x - _w, _top, _x - _w + 3, _base, _dark, _dark, _dark, _dark, false);   // canto (volumen)
    draw_rectangle_colour(_x + _w - 3, _top, _x + _w, _base, _dark, _dark, _dark, _dark, false);
    draw_rectangle_colour(_x - _w - 3, _top - 3, _x + _w + 3, _top, c_ltgray, c_ltgray, c_gray, c_gray, false);
    draw_circle_colour(_x, _top + 9, 6, TV_COL_GOLD, merge_colour(TV_COL_GOLD, c_black, 0.3), false);
    tv_text(_x, _top + 5, "XV", TV_TEXT_SMALL, c_black, fa_center);
}

/// @desc Tarjeta de un competidor: entra deslizándose, con su mapache de su color y su gorro, su
///       número, su apodo y un dato inventado. (beat.data = { player, fact })
function show_scene_card(_beat, _r, _talking) {
    var _p   = _beat.data.player;
    var _pl  = global.match.players_joined[_p];
    var _col = global.player_palette[_pl.color_index].mid;
    var _dark = merge_colour(_col, c_black, 0.6);
    var _slide = power(1 - min(1, _r.t / SHOW_CARD_SLIDE_FRAMES), 3) * TV_W;   // entra desde la derecha

    // Fondo: franjas diagonales del color del jugador.
    draw_rectangle_colour(0, 0, TV_W, TV_H, _dark, _dark, c_black, c_black, false);
    for (var _k = -TV_H; _k < TV_W; _k += 24) {
        var _x0 = _k + _slide + (global.tv.frame mod 24);
        draw_triangle_colour(_x0, 0, _x0 + 12, 0, _x0 - TV_H + 12, TV_H, _col, _col, _col, false);
    }
    draw_set_alpha(0.55);
    draw_rectangle_colour(0, 0, TV_W, TV_H, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);

    // El mapache del jugador, grande, con su color y su gorro.
    show_draw_racoon(_p, 78 + _slide, 118, SHOW_CARD_SCALE);

    // Textos a la derecha.
    var _tx = 150 + _slide;
    tv_text(_tx, 22, "COMPETIDOR " + string(_p + 1), TV_TEXT_SMALL, TV_COL_GOLD, fa_left);
    tv_text(_tx, 34, "JUGADOR " + string(_p + 1), TV_TEXT_BIG, c_white, fa_left);
    tv_text_ext(_tx, 58, _pl.nick, TV_TEXT_SMALL, _col == c_white ? c_white : merge_colour(_col, c_white, 0.5), 160, SHOW_LINE_H);
    tv_text_ext(_tx, 86, _beat.data.fact, TV_TEXT_SMALL, c_ltgray, 160, SHOW_LINE_H);
}

/// @desc El mapache de un jugador en la TV, con su color y su gorro (tarjetas, pruebas, podio).
/// @param {Real} _p player_index.
/// @param {Real} _x, _y Dónde van los PIES (el origen de spr_player_run).
/// @param {Real} [_scale] Escala.
/// @param {Real} [_frame] Frame de spr_player_run (0 = quieto; 1-5 = corriendo).
/// @param {Real} [_arm] Ángulo del brazo (como en el juego: 270 = colgando, 0 = adelante, 90 = arriba).
function show_draw_racoon(_p, _x, _y, _scale = 1, _frame = 0, _arm = 270) {
    var _pl = global.match.players_joined[_p];
    racoon_draw_look(_pl.color_index, _pl.hat_index, _x, _y, _scale, _frame, _arm);
}

/// @desc Un mapache con un LOOK (color de la paleta y gorro), sin que sea un jugador unido: el menú y la pantalla
///       de Perfil lo usan con el look del perfil. Mismos parámetros que show_draw_racoon.
function racoon_draw_look(_color, _hat, _x, _y, _scale = 1, _frame = 0, _arm = 270) {
    _frame = _frame mod sprite_get_number(spr_player_run);
    palette_apply(_color);
    draw_sprite_ext(spr_player_run, _frame, _x, _y, _scale, _scale, 0, c_white, 1);
    // El brazo, en el hombro de este frame (misma tabla que el juego: player_shoulder_table_init).
    var _sh = global.shoulder_offsets_run[_frame];
    draw_sprite_ext(spr_player_arm, 0, _x + (PLAYER_SHOULDER_X + _sh[0]) * _scale, _y + (PLAYER_SHOULDER_Y + _sh[1]) * _scale,
                    _scale, _scale, _arm, c_white, 1);
    palette_reset();
    if (_hat > 0) {
        var _poses = global.equip_poses[EQUIP_SLOT.HEAD].run;
        var _hp = _poses[min(_frame, array_length(_poses) - 1)];
        draw_sprite_ext(spr_hats, _hat, _x + (_hp[0] + HAT_WORN_DX) * _scale, _y + _hp[1] * _scale,
                        _scale, _scale, 0, c_white, 1);
    }
}

/// @desc Solo la CABEZA del mapache de un jugador (recortada del sprite real), con su color y su gorro.
///       Para fichas e íconos (la votación del podio). Funciona en la interfaz y en el mundo.
/// @param {Real} _x, _y Centro de la cabeza.
/// @param {Real} _scale Escala (entera para que el pixel art quede nítido).
function show_draw_racoon_head(_p, _x, _y, _scale) {
    var _pl = global.match.players_joined[_p];
    var _l = RACOON_HEAD_X;   // recorte de la cabeza dentro de spr_player_run (frame 0, quieto)
    var _t = RACOON_HEAD_Y;
    var _x0 = _x - RACOON_HEAD_W / 2 * _scale;
    var _y0 = _y - RACOON_HEAD_H / 2 * _scale;
    palette_apply(_pl.color_index);
    draw_sprite_part_ext(spr_player_run, 0, _l, _t, RACOON_HEAD_W, RACOON_HEAD_H, _x0, _y0, _scale, _scale, c_white, 1);
    palette_reset();
    if (_pl.hat_index > 0) {
        // El gorro va donde lo pone la tabla de la cabeza, pasada a coordenadas del recorte.
        var _hp = global.equip_poses[EQUIP_SLOT.HEAD].run[0];
        var _hx = sprite_get_xoffset(spr_player_run) + _hp[0] + HAT_WORN_DX - _l;
        var _hy = sprite_get_yoffset(spr_player_run) + _hp[1] - _t;
        draw_sprite_ext(spr_hats, _pl.hat_index, _x0 + _hx * _scale, _y0 + _hy * _scale, _scale, _scale, 0, c_white, 1);
    }
}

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
        var _pose = show_host_pose(_keys[_i] == _speaker && _talking, _t, _i);
        var _col = (_keys[_i] == _speaker || _speaker == "") ? c_white : SHOW_COL_DIM;
        draw_sprite_ext(spr_tv_hosts, _sp.frame + _pose, _sp.x, SHOW_HOSTS_Y, 1, 1, 0, _col, 1);
    }

    // Escritorio con el frente naranja del canal.
    draw_rectangle_colour(0, 112, TV_W, 124, SHOW_COL_DESK_TOP, SHOW_COL_DESK_TOP, SHOW_COL_DESK_TOP, SHOW_COL_DESK_TOP, false);
    draw_rectangle_colour(0, 124, TV_W, TV_H, SHOW_COL_DESK, SHOW_COL_DESK, SHOW_COL_DESK, SHOW_COL_DESK, false);
    draw_rectangle_colour(40, 126, TV_W - 40, 132, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
}

/// @desc Zócalo de diálogo: placa con el nombre y el rol de quien habla, y su texto debajo.
function show_draw_dialogue(_who, _text, _shown = -1) {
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
    draw_rectangle_colour(6, _y0 - SHOW_NAMEPLATE_H, 6 + _nw, _y0, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
    draw_rectangle_colour(6 + _nw, _y0 - SHOW_NAMEPLATE_H, 6 + _nw + _rw, _y0, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, false);
    tv_text(10, _y0 - SHOW_NAMEPLATE_H + 1, _sp.name, TV_TEXT_SMALL, c_white, fa_left);
    tv_text(10 + _nw, _y0 - SHOW_NAMEPLATE_H + 1, _sp.role, TV_TEXT_SMALL, c_black, fa_left);
    // Texto, con salto de línea automático.
    text_fx_draw(12, _y0 + 4, _text, fnt_title, TV_TEXT_SMALL, c_white, fa_left, fa_top, TV_W - 24, _shown);   // con efectos (Scribble) y máquina de escribir
}
