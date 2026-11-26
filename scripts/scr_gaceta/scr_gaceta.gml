/// @file scr_gaceta
/// LA GACETA DE TRASH CITY (plan §6.3): al terminar el podio, el host aprieta Enter → FLASH → se toma la foto
/// del podio (tal como está en ese momento) → el periódico entra GIRANDO y queda en pantalla con:
///   cabecera, titular generado con el campeón, la foto en sepia (sh_sepia) con su epígrafe y notas al
///   costado con estadísticas REALES de toda la partida (global.match.stats.total). Debajo, la votación.
/// Los textos salen de "gaceta" en tv_es.json. Lo maneja obj_podium_controller (fases PHOTO y PAPER).
/// DECISIÓN: el periódico se arma UNA vez en una superficie y se guarda como SPRITE (con el origen en el
/// centro): girarlo y escalarlo es un solo draw_sprite_ext por frame, y un sprite no se pierde como una
/// superficie (celular). La foto también es un sprite. Ambos se borran en el Clean Up del controlador.

/// @desc Saca la foto: copia la imagen del juego (sin la interfaz ni los agregados de la TV) a un sprite de
///       TV_W x TV_H. Llamar en el Post Draw, ANTES de tv_present_world. → sprite, o -1 si no se pudo.
function gaceta_take_photo() {
    if (!surface_exists(application_surface)) return -1;
    var _s = surface_create(TV_W, TV_H);
    surface_set_target(_s);
    highlights_copy_opaque(application_surface, TV_W, TV_H);   // achicada y opaca (scr_highlights)
    surface_reset_target();
    var _spr = sprite_create_from_surface(_s, 0, 0, TV_W, TV_H, false, false, 0, 0);
    surface_free(_s);
    return _spr;
}

/// @desc Arma la portada (con la foto) y la devuelve como sprite con el origen en el centro.
///       Se ACOMODA SOLA: mide el titular y el epígrafe (gaceta_wrap) y achica la foto si hace falta, así
///       ningún texto queda tapado por la foto ni por el pie de página.
function gaceta_build(_photo) {
    var _g   = global.tv_gaceta;
    var _w   = GACETA_W;
    var _h   = GACETA_H;
    var _ink = GACETA_COL_INK;
    var _s   = surface_create(_w, _h);
    surface_set_target(_s);
    draw_clear(GACETA_COL_PAPER);
    draw_rectangle_colour(0, 0, _w, _h, GACETA_COL_PAPER, GACETA_COL_PAPER, GACETA_COL_PAPER_DARK, GACETA_COL_PAPER_DARK, false);
    draw_rectangle_colour(0, 0, _w - 1, _h - 1, _ink, _ink, _ink, _ink, true);

    // Cabecera.
    gaceta_text(_w / 2, 4, _g[$ "tagline"] ?? "", TV_TEXT_SMALL, GACETA_COL_FADED, fa_center);
    gaceta_text(_w / 2, 14, _g[$ "name"] ?? "LA GACETA DE TRASH CITY", TV_TEXT_BIG, _ink, fa_center);
    gaceta_rule(33, 2);
    gaceta_rule(36, 1);
    gaceta_text(8, 39, _g[$ "edition"] ?? "", TV_TEXT_SMALL, _ink, fa_left);
    gaceta_text(_w - 8, 39, _g[$ "price"] ?? "", TV_TEXT_SMALL, _ink, fa_right);
    gaceta_rule(49, 1);

    // Titular (en mayúsculas): ocupa los renglones que necesite.
    var _tok  = gaceta_tokens();
    var _head = tv_upper(tv_format(show_pick(_g[$ "headlines"] ?? ["{jugador}"]), _tok));
    var _head_h = gaceta_paragraph(8, 53, _head, TV_TEXT_BIG, _ink, _w - 16, GACETA_LINE_BIG);
    var _py = 53 + _head_h + 4;
    gaceta_rule(_py - 3, 1);
    _py += 2;

    // Foto con su epígrafe: la foto se achica para que el epígrafe entre arriba del pie de página.
    var _foot = _h - GACETA_FOOT_H;
    var _cap  = tv_format(show_pick(_g[$ "caption"] ?? [""]), _tok);
    var _pw = GACETA_PHOTO_W;
    var _ph = _pw * TV_H / TV_W;
    repeat (2) {   // el ancho cambia los renglones del epígrafe, y los renglones el alto disponible
        var _cap_h = array_length(gaceta_wrap(_cap, TV_TEXT_SMALL, _pw)) * GACETA_LINE_SMALL;
        _ph = min(GACETA_PHOTO_W * TV_H / TV_W, _foot - 4 - _cap_h - 3 - _py);
        _pw = _ph * TV_W / TV_H;
    }
    var _px = 8;
    if (sprite_exists(_photo)) {
        shader_set(sh_sepia);
        shader_set_uniform_f(shader_get_uniform(sh_sepia, "u_res"), _pw, _ph);
        draw_sprite_stretched(_photo, 0, _px, _py, _pw, _ph);
        shader_reset();
    }
    draw_rectangle_colour(_px - 1, _py - 1, _px + _pw, _py + _ph, _ink, _ink, _ink, _ink, true);
    gaceta_paragraph(_px, _py + _ph + 3, _cap, TV_TEXT_SMALL, GACETA_COL_FADED, _pw, GACETA_LINE_SMALL);

    // Columna derecha: la noche en cifras (estadísticas reales de la partida). Las notas que no entran, no van.
    var _cx = _px + _pw + 8;
    var _cw = _w - _cx - 8;
    draw_line_colour(_cx - 4, _py, _cx - 4, _foot - 2, _ink, _ink);
    gaceta_text(_cx, _py, _g[$ "notes_title"] ?? "", TV_TEXT_SMALL, _ink, fa_left);
    var _y = _py + 13;
    var _notes = gaceta_notes();
    for (var _i = 0; _i < array_length(_notes); _i++) {
        var _nh = array_length(gaceta_wrap(_notes[_i], TV_TEXT_SMALL, _cw)) * GACETA_LINE_SMALL;
        if (_y + _nh > _foot - 2) break;
        gaceta_paragraph(_cx, _y, _notes[_i], TV_TEXT_SMALL, _ink, _cw, GACETA_LINE_SMALL);
        _y += _nh + GACETA_NOTE_GAP;
        var _ry = _y - ceil(GACETA_NOTE_GAP / 2) - 1;   // separador en el MEDIO del espacio entre notas
        draw_line_colour(_cx + 10, _ry, _cx + _cw - 10, _ry, GACETA_COL_FADED, GACETA_COL_FADED);
    }

    // Pie de página.
    gaceta_rule(_foot + 2, 1);
    gaceta_text(_w / 2, _foot + 5, _g[$ "footer"] ?? "", TV_TEXT_SMALL, GACETA_COL_FADED, fa_center);

    surface_reset_target();
    var _spr = sprite_create_from_surface(_s, 0, 0, _w, _h, false, false, _w / 2, _h / 2);
    surface_free(_s);
    return _spr;
}

/// @desc {marcas} de la portada: el campeón ({jugador}, {apodo}), sus {puntos} y sus bajas ({bajas}).
function gaceta_tokens() {
    var _w = global.match.winner;
    var _t = show_player_tokens(_w, { puntos: global.match.scores[_w] });
    _t.bajas = global.match.stats.total.kills[_w];
    return _t;
}

/// @desc Notas de la columna: un dato real por cada estadística en la que alguien se destacó en la partida
///       (en orden al azar), y si sobran lugares, relleno (clasificados, clima...).
function gaceta_notes() {
    var _g = global.tv_gaceta;
    var _bank = _g[$ "notes"] ?? {};
    var _fields = variable_struct_get_names(_bank);
    array_shuffle_ext(_fields);
    var _out = [];
    var _total = global.match.stats.total;
    for (var _i = 0; _i < array_length(_fields); _i++) {
        var _f = _fields[_i];
        var _arr = _total[$ _f];
        if (!is_array(_arr)) continue;   // el JSON nombra un campo que MatchStats no tiene
        var _p = match_stats_top(_f, _total);
        if (_p < 0) continue;
        array_push(_out, tv_format(show_pick(_bank[$ _f]), show_player_tokens(_p, { n: _arr[_p] })));
        if (array_length(_out) >= GACETA_MAX_NOTES) break;
    }
    var _fill = variable_clone(_g[$ "filler"] ?? []);
    array_shuffle_ext(_fill);
    while (array_length(_out) < GACETA_MAX_NOTES && array_length(_fill) > 0) array_push(_out, array_pop(_fill));
    return _out;
}

/// @desc Dibuja el periódico en la interfaz: entra girando (dos vueltas) y creciendo desde el centro; después
///       queda quieto arriba de la votación. _t = frames desde que apareció.
function gaceta_draw(_spr, _t) {
    if (!sprite_exists(_spr)) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _k  = min(1, _t / GACETA_SPIN_FRAMES);
    var _e  = 1 - power(1 - _k, 3);
    var _sc = min(_gw * 0.9 / GACETA_W, _gh * GACETA_GUI_H / GACETA_H) * max(0.03, _e);
    draw_set_alpha(0.55 * _e);
    draw_rectangle_colour(0, 0, _gw, _gh, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    var _filter = gpu_get_texfilter();
    gpu_set_texfilter(false);   // nítido (pixel art)
    draw_sprite_ext(_spr, 0, _gw / 2, _gh * GACETA_GUI_Y, _sc, _sc, (1 - _e) * 720, c_white, 1);
    gpu_set_texfilter(_filter);
}

/// @desc Destello blanco de la cámara (interfaz). _k = 1 recién disparado, 0 apagado.
function gaceta_draw_flash(_k) {
    if (_k <= 0) return;
    draw_set_alpha(fx_flash_alpha(_k));   // accesibilidad: "Reducir destellos"
    draw_rectangle_colour(0, 0, display_get_gui_width(), display_get_gui_height(), c_white, c_white, c_white, c_white, false);
    draw_set_alpha(1);
}

// --- Ayudantes de dibujo de la portada (tinta sin la sombra negra de tv_text: es papel, no TV) ---

function gaceta_text(_x, _y, _str, _scale, _col, _halign) {
    draw_set_font(fnt_title);
    draw_set_halign(_halign);
    draw_set_valign(fa_top);
    draw_text_transformed_colour(_x, _y, _str, _scale, _scale, 0, _col, _col, _col, _col, 1);
    draw_set_halign(fa_left);
}

/// @desc Corta un texto en renglones que entran en _w px (por palabras). Lo usan IGUAL el dibujo y la
///       medida, así lo que se mide es exactamente lo que se dibuja.
function gaceta_wrap(_str, _scale, _w) {
    draw_set_font(fnt_title);
    var _words = string_split(_str, " ", true);
    var _lines = [];
    var _line = "";
    for (var _i = 0; _i < array_length(_words); _i++) {
        var _try = (_line == "") ? _words[_i] : _line + " " + _words[_i];
        if (_line != "" && string_width(_try) * _scale > _w) {
            array_push(_lines, _line);
            _line = _words[_i];
        } else {
            _line = _try;
        }
    }
    if (_line != "") array_push(_lines, _line);
    return _lines;
}

/// @desc Dibuja un párrafo (gaceta_wrap) desde (_x, _y), renglones cada _sep px. → alto que ocupó.
function gaceta_paragraph(_x, _y, _str, _scale, _col, _w, _sep) {
    var _lines = gaceta_wrap(_str, _scale, _w);
    for (var _i = 0; _i < array_length(_lines); _i++) gaceta_text(_x, _y + _i * _sep, _lines[_i], _scale, _col, fa_left);
    return array_length(_lines) * _sep;
}

/// @desc Línea horizontal de lado a lado de la portada (de _thick px).
function gaceta_rule(_y, _thick) {
    draw_rectangle_colour(6, _y, GACETA_W - 7, _y + _thick - 1, GACETA_COL_INK, GACETA_COL_INK, GACETA_COL_INK, GACETA_COL_INK, false);
}
