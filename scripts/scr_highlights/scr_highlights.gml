/// @file scr_highlights
/// MEJORES MOMENTOS por clips de fotos (plan §5.4, ADR-006). No se graba el estado del juego: se
/// guardan FOTOS chicas (TV_W x TV_H) de la pantalla, como un GIF.
///
///   1. BÚFER CIRCULAR: cada HL_CAPTURE_EVERY frames, la imagen del juego se copia achicada en la
///      siguiente de HL_RING superficies (siempre están los últimos ~1,6 s). Junto a cada foto se guarda
///      la vista de la cámara y dónde estaba cada jugador (para el círculo del "telestrador").
///   2. Cuando el registro avisa un evento con buen PUNTAJE DE ESPECTÁCULO (scr_match_events), las fotos
///      del búfer se copian a un clip nuevo (copia GPU → GPU: barata) y se siguen sumando HL_AFTER fotos.
///   3. El clip se pasa a SPRITE de a una foto por frame (sin tirones) y cada superficie se libera.
///      DECISIÓN: el clip termina como sprite porque las superficies se pierden (al minimizar en el
///      celular); si se pierde una antes de convertirse, ese clip se descarta y listo.
///   4. Máximo HL_MAX_CLIPS por bloque: uno mejor reemplaza al de menor puntaje. Al empezar el bloque
///      siguiente se borran (sprite_delete). El búfer se libera en el entretiempo.
///
/// Las fotos se toman en el Draw GUI de obj_game_manager (highlights_update): ahí la imagen del juego
/// (application_surface) ya está completa y todavía no tiene la interfaz encima.

/// @desc Estado de los mejores momentos. Llamar UNA vez (obj_game_manager, Create), después de
///       match_events_init.
function highlights_init() {
    global.hl = {
        ring:      array_create(HL_RING, -1),          // superficies del búfer circular
        ring_view: array_create(HL_RING, undefined),   // [x, y, w, h] de la cámara en cada foto
        ring_pos:  array_create(HL_RING, undefined),   // por jugador: [x, y] o undefined (muerto / no está)
        head:   0,          // próxima foto a escribir
        filled: 0,          // fotos válidas en el búfer
        tick:   0,          // frames desde la última foto
        pending: undefined, // clip que se está armando
        clips:  []          // clips terminados del bloque
    };
    match_events_listen(highlights_on_event);
}

// =============================================================================
// CICLO DE VIDA (lo llama scr_match)
// =============================================================================

/// @desc Ronda nueva: el búfer se vacía (no se mezclan fotos del mapa anterior).
function highlights_begin_round() {
    if (net_is_host()) net_call(highlights_begin_round, []);   // LAN: el cliente también
    global.hl.filled = 0;
    global.hl.tick   = 0;
}

/// @desc Termina el bloque (empieza el entretiempo): el clip a medio armar se completa con lo que
///       tiene y se libera el búfer (en el show no hace falta).
function highlights_end_block() {
    if (net_is_host()) net_call(highlights_end_block, []);
    var _h = global.hl;
    if (_h.pending != undefined) {
        _h.pending.after_left = 0;
        while (_h.pending != undefined) highlights_convert_step();
    }
    for (var _i = 0; _i < HL_RING; _i++) {
        if (surface_exists(_h.ring[_i])) surface_free(_h.ring[_i]);
        _h.ring[_i] = -1;
    }
    _h.filled = 0;
}

/// @desc Borra todos los clips (bloque nuevo o partida nueva).
function highlights_clear() {
    if (net_is_host()) net_call(highlights_clear, []);
    var _h = global.hl;
    if (_h.pending != undefined) highlights_discard_pending();
    for (var _i = 0; _i < array_length(_h.clips); _i++) sprite_delete(_h.clips[_i].sprite);
    _h.clips = [];
}

/// @desc LAN, cliente: deja los clips EN EL MISMO ORDEN y cantidad que el host (para que el show tenga
///       los mismos beats). Cada clip del host se empareja con uno propio del mismo evento (tipo y
///       puntaje); si el cliente no llegó a grabarlo, queda un hueco (se ve estática, con el comentario).
/// @param {Array} _events Los eventos de los clips del host, de mejor a peor.
function highlights_align_to_host(_events) {
    var _h = global.hl;
    var _mine = _h.clips;
    var _used = array_create(array_length(_mine), false);
    var _out = [];
    for (var i = 0; i < array_length(_events); i++) {
        var _ev = _events[i];
        var _match = undefined;
        for (var k = 0; k < array_length(_mine); k++) {
            if (_used[k] || _mine[k].event.type != _ev.type || _mine[k].score != _ev.score) continue;
            _used[k] = true;
            _match = _mine[k];
            break;
        }
        if (_match == undefined) {
            _match = { sprite: -1, frames: 1, event: _ev, score: _ev.score, focus: -1, focus_pos: undefined,
                       views: [], pos: [], event_frame: 0 };
        }
        _match.score = array_length(_events) - i;   // highlights_get_clips los ordena igual que el host
        array_push(_out, _match);
    }
    for (var k = 0; k < array_length(_mine); k++) if (!_used[k] && sprite_exists(_mine[k].sprite)) sprite_delete(_mine[k].sprite);
    _h.clips = _out;
}

/// @desc Los clips del bloque, de mejor a peor puntaje (para el entretiempo).
function highlights_get_clips() {
    var _c = variable_clone(global.hl.clips, 1);   // copia superficial: no se reordena el original
    array_sort(_c, function(_a, _b) { return _b.score - _a.score; });
    return _c;
}

// =============================================================================
// OYENTE DEL REGISTRO
// =============================================================================

/// @desc ¿Merece un clip? Empieza uno nuevo, o mejora el que se está armando (p. ej. una baja que se
///       vuelve racha un momento después: queda un solo clip con el mejor evento).
function highlights_on_event(_type, _data, _ev) {
    if (_ev.score < HL_MIN_SCORE) return;
    var _h = global.hl;
    var _focus = highlights_focus_player(_type, _data);

    if (_h.pending != undefined) {
        if (_ev.score > _h.pending.score) {
            _h.pending.event = _ev;
            _h.pending.score = _ev.score;
            _h.pending.focus = _focus;
            _h.pending.focus_pos = highlights_player_pos(_focus);
            _h.pending.after_left = HL_AFTER;   // el momento nuevo también tiene su "después"
        }
        return;
    }
    // Con los clips llenos, solo si supera al peor.
    if (array_length(_h.clips) >= HL_MAX_CLIPS && _ev.score <= highlights_worst().score) return;
    if (_h.filled == 0) return;   // sin fotos todavía (el evento fue en el primer instante de la ronda)

    var _clip = {
        sprite: -1, surfs: [], views: [], pos: [], conv: 0,
        after_left: HL_AFTER, event: _ev, score: _ev.score,
        focus: _focus, focus_pos: highlights_player_pos(_focus),
        event_frame: _h.filled   // la foto donde pasa el momento (las anteriores son el "antes")
    };
    // Copia las fotos del búfer, de la más vieja a la más nueva.
    for (var _k = 0; _k < _h.filled; _k++) {
        var _i = (_h.head - _h.filled + _k + HL_RING) mod HL_RING;
        if (!surface_exists(_h.ring[_i])) continue;
        highlights_clip_push(_clip, _h.ring[_i], _h.ring_view[_i], _h.ring_pos[_i]);
    }
    _h.pending = _clip;
}

/// @desc A quién se rodea con el círculo en cada tipo de evento.
function highlights_focus_player(_type, _d) {
    switch (_type) {
        case MATCH_EVENT.MULTI_KILL:     return _d.killer;
        case MATCH_EVENT.FAKE_DEATH_WIN: return _d.winner;
    }
    var _v = _d[$ "victim"];   // bajas, muertes solas, último en pie: la víctima
    return (_v == undefined) ? -1 : _v;
}

/// @desc Posición [x, y] del jugador _p en el mundo, o undefined si no está.
function highlights_player_pos(_p) {
    var _pos = undefined;
    with (obj_player) if (player_index == _p) _pos = [x, y];
    return _pos;
}

// =============================================================================
// CAPTURA Y CONVERSIÓN (cada frame, Draw GUI de obj_game_manager)
// =============================================================================

function highlights_update() {
    var _h = global.hl;
    var _st = global.match[$ "state"];
    var _live = (_st == MATCH_STATE.PLAYING || _st == MATCH_STATE.ROUND_OVER);
    if (!_live && _h.pending != undefined) _h.pending.after_left = 0;   // se acabó la acción

    if (_live && ++_h.tick >= HL_CAPTURE_EVERY) {
        _h.tick = 0;
        highlights_capture();
    }
    if (_h.pending != undefined) highlights_convert_step();
}

/// @desc Una foto del juego en el búfer (y en el clip que se está armando, si le faltan fotos).
function highlights_capture() {
    var _h = global.hl;
    if (!surface_exists(application_surface)) return;
    var _s = _h.ring[_h.head];
    if (!surface_exists(_s)) { _s = surface_create(TV_W, TV_H); _h.ring[_h.head] = _s; }

    surface_set_target(_s);
    highlights_copy_opaque(application_surface, surface_get_width(application_surface),
                           surface_get_height(application_surface));
    surface_reset_target();

    var _cam = view_camera[0];
    var _view = [camera_get_view_x(_cam), camera_get_view_y(_cam), camera_get_view_width(_cam), camera_get_view_height(_cam)];
    var _pos = array_create(MAX_PLAYERS, undefined);   // una asignación chica cada HL_CAPTURE_EVERY frames
    with (obj_player) if (state != PLAYER_STATE.DEAD) _pos[player_index] = [x, y];
    _h.ring_view[_h.head] = _view;
    _h.ring_pos[_h.head]  = _pos;
    _h.head   = (_h.head + 1) mod HL_RING;
    _h.filled = min(_h.filled + 1, HL_RING);

    var _p = _h.pending;
    if (_p != undefined && _p.after_left > 0) {
        highlights_clip_push(_p, _s, _view, _pos);
        _p.after_left--;
    }
}

/// @desc Dibuja _src (de _w x _h) estirado en el destino actual de TV_W x TV_H, OPACO.
///       DECISIÓN: la application_surface puede tener píxeles con alfa < 1 (efectos); en pantalla no
///       se nota porque se dibuja sin mezcla, pero en la foto quedarían transparentes. Por eso se copia
///       sin mezcla y después se fuerza el alfa a 1.
function highlights_copy_opaque(_src, _w, _h) {
    gpu_set_blendenable(false);
    draw_surface_stretched(_src, 0, 0, TV_W, TV_H);
    gpu_set_blendenable(true);
    gpu_set_colorwriteenable(false, false, false, true);
    draw_rectangle_colour(0, 0, TV_W, TV_H, c_black, c_black, c_black, c_black, false);
    gpu_set_colorwriteenable(true, true, true, true);
}

/// @desc Suma una foto al clip: copia de la superficie (GPU → GPU) + vista + posiciones.
function highlights_clip_push(_clip, _src, _view, _pos) {
    var _copy = surface_create(TV_W, TV_H);
    surface_copy(_copy, 0, 0, _src);
    array_push(_clip.surfs, _copy);
    array_push(_clip.views, _view);
    array_push(_clip.pos, _pos);
}

/// @desc Pasa UNA foto del clip pendiente al sprite (de a una por frame: sin tirones). Cuando ya no
///       quedan fotos por tomar ni por convertir, el clip queda listo.
function highlights_convert_step() {
    var _h = global.hl;
    var _c = _h.pending;
    if (_c.conv < array_length(_c.surfs)) {
        var _s = _c.surfs[_c.conv];
        if (!surface_exists(_s)) { highlights_discard_pending(); return; }   // se perdió: sin clip
        if (_c.sprite == -1) _c.sprite = sprite_create_from_surface(_s, 0, 0, TV_W, TV_H, false, false, 0, 0);
        else                 sprite_add_from_surface(_c.sprite, _s, 0, 0, TV_W, TV_H, false, false);
        surface_free(_s);
        _c.conv++;
        return;
    }
    if (_c.after_left > 0) return;   // faltan fotos del "después"

    // Listo: entra a la lista (con la lista llena, reemplaza al peor).
    _c.surfs = [];
    _c.frames = _c.conv;
    _h.pending = undefined;
    if (_c.sprite == -1) return;
    if (array_length(_h.clips) >= HL_MAX_CLIPS) {
        var _worst = highlights_worst();
        sprite_delete(_worst.sprite);
        array_delete(_h.clips, array_get_index(_h.clips, _worst), 1);
    }
    array_push(_h.clips, _c);
}

/// @desc Tira el clip a medio armar (libera sus superficies y su sprite).
function highlights_discard_pending() {
    var _c = global.hl.pending;
    for (var _i = _c.conv; _i < array_length(_c.surfs); _i++) {
        if (surface_exists(_c.surfs[_i])) surface_free(_c.surfs[_i]);
    }
    if (_c.sprite != -1) sprite_delete(_c.sprite);
    global.hl.pending = undefined;
}

/// @desc El clip terminado de menor puntaje.
function highlights_worst() {
    var _clips = global.hl.clips;
    var _w = _clips[0];
    for (var _i = 1; _i < array_length(_clips); _i++) if (_clips[_i].score < _w.score) _w = _clips[_i];
    return _w;
}

// =============================================================================
// REPRODUCCIÓN
// =============================================================================

/// @desc Frames que dura la repetición de un clip (en cámara lenta).
function highlight_clip_length(_clip) {
    return _clip.frames * HL_PLAY_FRAMES;
}

/// @desc Dibuja el clip en el instante _t (frames desde que empezó la repetición), en el rectángulo
///       (_x, _y, _w, _h), con el círculo rojo del "telestrador" sobre el protagonista.
function highlight_clip_draw(_clip, _t, _x, _y, _w, _h) {
    // LAN: un clip que el cliente no pudo grabar (ver highlights_align_to_host) es un hueco: estática.
    if (!sprite_exists(_clip.sprite)) {
        draw_rectangle_colour(_x, _y, _x + _w, _y + _h, c_dkgray, c_black, c_dkgray, c_black, false);
        return;
    }
    var _f = clamp(floor(_t / HL_PLAY_FRAMES), 0, _clip.frames - 1);
    draw_sprite_stretched(_clip.sprite, _f, _x, _y, _w, _h);

    // Dónde está el protagonista en esta foto: su posición si estaba vivo; si no (ya murió), donde
    // estaba en el momento del evento.
    var _p = (_clip.focus >= 0) ? _clip.pos[_f][_clip.focus] : undefined;
    if (_p == undefined) _p = _clip.focus_pos;
    if (_p == undefined) return;
    var _v  = _clip.views[_f];
    var _cx = _x + (_p[0] - _v[0]) / _v[2] * _w;
    var _cy = _y + (_p[1] - _v[1]) / _v[3] * _h;
    // Desde el momento del evento, el círculo late (llama la atención); antes, quieto y más fino.
    var _r = HL_CIRCLE_R * _w / TV_W;
    var _on = (_f >= _clip.event_frame);
    if (_on) _r *= 1 + 0.15 * dsin(_t * 12);
    var _thick = (_on ? 2 : 1) * max(1, _w / TV_W);
    for (var _k = 0; _k < _thick; _k++) draw_circle_colour(_cx, _cy, _r + _k, c_red, c_red, true);
}
