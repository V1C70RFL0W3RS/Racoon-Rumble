/// @file scr_tv
/// TCTV — Canal 15 ("Trash City TV"): el canal que transmite el torneo. Todo lo que pasa "en la
/// tele" se dibuja en UNA superficie de TV_W x TV_H (la imagen del canal) y después se muestra donde
/// haga falta: en la TV del lobby (obj_tv) o a pantalla completa en los shows (Fase 7.2+), siempre con
/// el efecto de televisor viejo (sh_crt).
///
/// Cada cuadro del canal = un PROGRAMA (lo que se está emitiendo: una función que dibuja la escena)
/// + los AGREGADOS del canal encima (logo TC15, EN VIVO, zócalo de noticias). Ver tv_render.
///
/// DECISIÓN: el juego no sabe nada de la TV; el programa recibe un struct con lo que tiene que mostrar.

/// @desc Estado del canal. Llamar UNA vez (obj_game_manager, Create), después de tv_data_init.
function tv_init() {
    global.tv = {
        surf:     -1,     // superficie con la imagen del canal (se recrea si se pierde)
        frame:    0,      // frames que lleva el canal al aire (animaciones)
        ticker_x: TV_W,   // posición del texto del zócalo
        ticker_i: 0,      // noticia que está pasando
        last_render: -1,  // frame en que se dibujó por última vez (una vez por frame, aunque haya varias TV)
        chatter_bag: []   // charlas del lobby que quedan sin usar (bag shuffle: no se repiten hasta agotarlas)
    };
}

/// @desc Avanza el tiempo del canal. Llamar una vez por Step (obj_game_manager).
function tv_update() {
    var _t = global.tv;
    _t.frame++;
    _t.ticker_x -= TV_TICKER_SPEED;
    var _w = tv_text_width(tv_news_get(_t.ticker_i), TV_TICKER_SCALE);
    if (_t.ticker_x < TV_TICKER_LABEL_W - _w - TV_TICKER_GAP) {   // terminó de pasar: la siguiente
        _t.ticker_i = (_t.ticker_i + 1) mod array_length(global.tv_news);
        _t.ticker_x = TV_W;
    }
}

/// @desc La superficie del canal, creándola si no existe (las superficies se pierden, p. ej. al
///       minimizar en el celular: hay que comprobarlo SIEMPRE antes de usarla).
function tv_surface() {
    if (!surface_exists(global.tv.surf)) global.tv.surf = surface_create(TV_W, TV_H);
    return global.tv.surf;
}

/// @desc Dibuja un cuadro del canal en su superficie: el programa y, encima, los agregados del canal.
///       Si varias TV lo piden en el mismo frame, se dibuja una sola vez.
/// @param {Function} _program function(info): dibuja la escena en coordenadas 0..TV_W, 0..TV_H.
/// @param {Struct} _info Lo que el programa tiene que mostrar.
/// @returns {Id.Surface}
function tv_render(_program, _info) {
    var _s = tv_surface();
    if (global.tv.last_render == global.tv.frame) return _s;
    global.tv.last_render = global.tv.frame;

    surface_set_target(_s);
    draw_clear(c_black);
    _program(_info);
    tv_draw_overlays();
    surface_reset_target();
    return _s;
}

/// @desc Muestra la imagen del canal en un rectángulo, con el efecto de TV vieja.
/// @param {Real} _strength 0..1 (0 = sin efecto).
function tv_draw(_x, _y, _w, _h, _strength = TV_CRT_STRENGTH) {
    var _s = tv_surface();
    // DECISIÓN: la imagen del canal se muestra con filtro SUAVE (bilineal). En la TV del lobby se
    // achica un poco, y achicar "píxel a píxel" se salta filas enteras: las letras de 8 px quedaban
    // ilegibles. Solo la TV se filtra; el resto del juego sigue en pixel art nítido.
    var _filter = gpu_get_texfilter();
    gpu_set_texfilter(true);
    shader_set(sh_crt);
    shader_set_uniform_f(shader_get_uniform(sh_crt, "u_res"), TV_W, TV_H);
    shader_set_uniform_f(shader_get_uniform(sh_crt, "u_time"), global.tv.frame / 60);
    shader_set_uniform_f(shader_get_uniform(sh_crt, "u_strength"), _strength);
    draw_surface_stretched(_s, _x, _y, _w, _h);
    shader_reset();
    gpu_set_texfilter(_filter);
}

// =============================================================================
// AGREGADOS DEL CANAL (logo, EN VIVO, zócalo)
// =============================================================================

function tv_draw_overlays() {
    var _f = global.tv.frame;

    // Logo "TC15" arriba a la izquierda, semitransparente (la "mosca" del canal).
    draw_set_alpha(0.75);
    draw_roundrect_colour(4, 4, 38, 16, TV_COL_BRAND, TV_COL_BRAND, false);
    draw_set_alpha(1);
    tv_text(21, 6, "TC15", TV_TEXT_SMALL, c_white, fa_center);

    // EN VIVO arriba a la derecha, con el punto rojo que parpadea.
    var _lx = TV_W - 46;
    draw_set_alpha(0.75);
    draw_rectangle_colour(_lx - 2, 4, TV_W - 4, 15, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    if ((_f div 30) mod 2 == 0) draw_circle_colour(_lx + 4, 9, 2, c_red, c_red, false);
    tv_text(_lx + 9, 6, "EN VIVO", TV_TEXT_SMALL, c_white, fa_left);

    // Zócalo: franja de abajo con la etiqueta fija y las noticias pasando.
    var _y0 = TV_H - TV_TICKER_H;
    draw_rectangle_colour(0, _y0, TV_W, TV_H, c_black, c_black, c_black, c_black, false);
    // El texto se dibuja primero y la etiqueta encima: tapa lo que pasa por detrás de ella.
    tv_text(global.tv.ticker_x, _y0 + 2, tv_news_get(global.tv.ticker_i), TV_TICKER_SCALE, c_white, fa_left);
    draw_rectangle_colour(0, _y0, TV_TICKER_LABEL_W - 2, TV_H, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, false);
    tv_text(TV_TICKER_LABEL_W / 2 - 1, _y0 + 3, "NOTICIAS", TV_TEXT_SMALL, c_black, fa_center);
}

// =============================================================================
// TEXTO EN LA TV
// DECISIÓN: no hay fuentes propias para la TV. fnt_title (Press Start 2P, 24 px) está dibujada sobre
// una grilla de 8 px: a escala 1/3 queda nítida (8 px). Las escalas TV_TEXT_* son múltiplos de eso.
// =============================================================================

/// @desc Texto en la superficie de la TV (con sombra de 1 px para leerse sobre cualquier fondo).
function tv_text(_x, _y, _str, _scale, _col, _halign = fa_left) {
    draw_set_font(fnt_title);
    draw_set_halign(_halign);
    draw_set_valign(fa_top);
    draw_text_transformed_colour(_x + 1, _y + 1, _str, _scale, _scale, 0, c_black, c_black, c_black, c_black, 1);
    draw_text_transformed_colour(_x, _y, _str, _scale, _scale, 0, _col, _col, _col, _col, 1);
    draw_set_halign(fa_left);
}

/// @desc Texto con salto de línea automático al llegar a _w px (líneas cada _sep px).
function tv_text_ext(_x, _y, _str, _scale, _col, _w, _sep) {
    draw_set_font(fnt_title);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_text_ext_transformed_colour(_x + 1, _y + 1, _str, _sep / _scale, _w / _scale, _scale, _scale, 0,
                                     c_black, c_black, c_black, c_black, 1);
    draw_text_ext_transformed_colour(_x, _y, _str, _sep / _scale, _w / _scale, _scale, _scale, 0,
                                     _col, _col, _col, _col, 1);
}

function tv_text_width(_str, _scale) {
    draw_set_font(fnt_title);
    return string_width(_str) * _scale;
}

function tv_news_get(_i) {
    return global.tv_news[_i mod array_length(global.tv_news)];
}

// =============================================================================
// PROGRAMAS (lo que se emite). Cada uno: function(info), dibuja en 0..TV_W x 0..TV_H.
// =============================================================================

/// @desc Placa de espera del torneo, en la TV del lobby. info = { joined, max_players, seated, countdown }
///       (countdown en segundos, -1 = no está contando).
function tv_program_lobby_wait(_info) {
    var _f = global.tv.frame;

    // Cielo nocturno en franjas (degradé "pixelado") y un estadio recortado abajo.
    for (var _i = 0; _i < 6; _i++) {
        var _c = merge_colour(TV_COL_SKY_TOP, TV_COL_SKY_BOTTOM, _i / 5);
        draw_rectangle_colour(0, _i * 26, TV_W, _i * 26 + 26, _c, _c, _c, _c, false);
    }
    // Reflectores que barren el cielo (triángulos aditivos).
    gpu_set_blendmode(bm_add);
    for (var _k = 0; _k < 2; _k++) {
        var _bx = (_k == 0) ? 60 : TV_W - 60;
        var _a  = 90 + dsin(_f * 1.2 + _k * 140) * 35;
        var _c2 = make_colour_rgb(70, 70, 40);
        draw_triangle_colour(_bx, 150, _bx + lengthdir_x(220, _a - 6), 150 + lengthdir_y(220, _a - 6),
                             _bx + lengthdir_x(220, _a + 6), 150 + lengthdir_y(220, _a + 6), _c2, c_black, c_black, false);
    }
    gpu_set_blendmode(bm_normal);
    // Gradas del estadio: escalones y cabecitas del público que saltan.
    draw_rectangle_colour(0, 132, TV_W, TV_H, TV_COL_STAND, TV_COL_STAND, TV_COL_STAND, TV_COL_STAND, false);
    for (var _x = 4; _x < TV_W; _x += 8) {
        var _jump = ((_x * 7 + _f div 6) mod 9 == 0) ? 2 : 0;
        var _hc = ((_x div 8) mod 3 == 0) ? TV_COL_CROWD_A : TV_COL_CROWD_B;
        draw_circle_colour(_x, 136 - _jump, 3, _hc, _hc, false);
        draw_circle_colour(_x + 4, 146 - ((_jump > 0) ? 0 : 1), 3, _hc, _hc, false);
    }

    // Títulos.
    tv_text(TV_W / 2, 28, "XV GRAN TORNEO", TV_TEXT_SMALL, TV_COL_GOLD, fa_center);
    tv_text(TV_W / 2, 40, "RUMBLE", TV_TEXT_BIG, c_white, fa_center);
    tv_text(TV_W / 2, 60, "TRASH CITY", TV_TEXT_SMALL, TV_COL_GOLD, fa_center);

    // Estado de la sala (lo que pasa en el lobby, contado por la tele).
    var _msg, _col = c_white;
    if (_info.countdown >= 0) {
        _msg = "EMPIEZA EN " + string(_info.countdown);
        _col = (_f div 10) mod 2 == 0 ? c_yellow : c_white;
    } else if (_info.joined < LOBBY_MIN_PLAYERS) {
        _msg = "ESPERANDO COMPETIDORES";
    } else {
        _msg = "A SUS ASIENTOS: " + string(_info.seated) + "/" + string(_info.joined);
    }
    tv_text(TV_W / 2, 84, _msg, TV_TEXT_SMALL, _col, fa_center);
    tv_text(TV_W / 2, 100, "COMPETIDORES " + string(_info.joined) + "/" + string(_info.max_players),
            TV_TEXT_SMALL, c_ltgray, fa_center);
}
