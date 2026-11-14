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
        chatter_bag: [],  // charlas del lobby que quedan sin usar (bag shuffle: no se repiten hasta agotarlas)
        text_unit: 1      // escala de fnt_title para letras de TV_TEXT_PX (abajo)
    };
    // Se mide la fuente de verdad: "M" en Press Start 2P mide su tamaño en px (24 pt = 32 px).
    draw_set_font(fnt_title);
    global.tv.text_unit = TV_TEXT_PX / string_width("M");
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
    if (_program != show_runner_draw || !show_runner_hides_overlays(_info)) tv_draw_overlays();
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

    // EN VIVO arriba a la derecha, con el punto rojo que parpadea. El lugar sale del ancho del texto
    // (con un número fijo no entraba: "EN VIVO" mide 56 px y se cortaba en el borde de la imagen).
    var _lx = TV_W - 6 - 9 - tv_text_width("EN VIVO", TV_TEXT_SMALL);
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
    // Etiqueta en negro SIN sombra (la sombra negra sobre amarillo la ensuciaba), centrada en su recuadro.
    draw_set_font(fnt_title);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_text_transformed_colour((TV_TICKER_LABEL_W - 2) / 2, _y0 + (TV_TICKER_H - TV_TEXT_PX) / 2, "NOTICIAS",
                                 TV_TEXT_SMALL, TV_TEXT_SMALL, 0, c_black, c_black, c_black, c_black, 1);
    draw_set_halign(fa_left);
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

/// @desc Fondo del estadio: cielo de noche, reflectores que barren y el público en las gradas.
function tv_draw_stadium(_f) {
    // Cielo nocturno en franjas (degradé "pixelado").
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
    // Gradas: escalones y cabecitas del público que saltan.
    draw_rectangle_colour(0, 132, TV_W, TV_H, TV_COL_STAND, TV_COL_STAND, TV_COL_STAND, TV_COL_STAND, false);
    for (var _x = 4; _x < TV_W; _x += 8) {
        var _jump = ((_x * 7 + _f div 6) mod 9 == 0) ? 2 : 0;
        var _hc = ((_x div 8) mod 3 == 0) ? TV_COL_CROWD_A : TV_COL_CROWD_B;
        draw_circle_colour(_x, 136 - _jump, 3, _hc, _hc, false);
        draw_circle_colour(_x + 4, 146 - ((_jump > 0) ? 0 : 1), 3, _hc, _hc, false);
    }
}

/// @desc Cortina del canal (al empezar un show): "TCTV presenta", el XV que crece y un destello.
///       Recibe el runner (usa t = frames dentro del beat).
function tv_program_sting(_r) {
    var _t = _r.t;
    var _p = min(1, _t / (SHOW_STING_FRAMES * 0.6));
    draw_clear(c_black);
    // Rayos del logo girando atrás.
    gpu_set_blendmode(bm_add);
    for (var _k = 0; _k < 12; _k++) {
        var _a = _k * 30 + _t * 0.8;
        draw_triangle_colour(TV_W / 2, TV_H / 2 - 6, TV_W / 2 + lengthdir_x(260, _a - 6), TV_H / 2 - 6 + lengthdir_y(260, _a - 6),
                             TV_W / 2 + lengthdir_x(260, _a + 6), TV_H / 2 - 6 + lengthdir_y(260, _a + 6),
                             make_colour_rgb(70, 30, 10), c_black, c_black, false);
    }
    gpu_set_blendmode(bm_normal);
    tv_text(TV_W / 2, 20, "TCTV PRESENTA", TV_TEXT_SMALL, c_ltgray, fa_center);
    var _s = TV_TEXT_BIG * (0.5 + 2.5 * (1 - power(1 - _p, 3)));   // el XV crece con rebote suave
    tv_text(TV_W / 2, TV_H / 2 - 20 - 8 * _s, "XV", _s, TV_COL_GOLD, fa_center);
    if (_p >= 1) {
        tv_text(TV_W / 2, TV_H / 2 + 22, "GRAN TORNEO RUMBLE", TV_TEXT_SMALL, c_white, fa_center);
        tv_text(TV_W / 2, TV_H / 2 + 34, "TRASH CITY", TV_TEXT_SMALL, TV_COL_GOLD, fa_center);
    }
    // Destello blanco cuando el logo termina de crecer.
    var _flash = 1 - abs(_t - SHOW_STING_FRAMES * 0.6) / 8;
    if (_flash > 0) {
        draw_set_alpha(_flash);
        draw_rectangle_colour(0, 0, TV_W, TV_H, c_white, c_white, c_white, c_white, false);
        draw_set_alpha(1);
    }
}

/// @desc Estática de cambio de canal (entre escenas o al terminar un show).
function tv_program_static(_r) {
    draw_clear(c_black);
    // Bloques de 8x3 (no de a píxel): 2400 rectángulos por frame, liviano también en celular.
    for (var _y = 0; _y < TV_H; _y += 3) {
        for (var _x = 0; _x < TV_W; _x += 8) {
            var _v = irandom(255);
            var _c = make_colour_rgb(_v, _v, _v);
            draw_rectangle_colour(_x, _y, _x + 7, _y + 2, _c, _c, _c, _c, false);
        }
    }
}

/// @desc La tele se APAGA, como un televisor de tubo: la imagen (un brillo blanco) se aplasta en una
///       línea horizontal, la línea se encoge hasta un punto y el punto se apaga. Recibe el runner.
function tv_program_power_off(_r) {
    draw_clear(c_black);
    var _p = min(1, _r.t / SHOW_POWER_OFF_FRAMES);
    var _cx = TV_W / 2;
    var _cy = TV_H / 2;
    if (_p < 0.45) {                                    // se aplasta en una línea
        var _q = power(_p / 0.45, 2);
        var _h = lerp(TV_H, 2, _q) / 2;
        var _c = merge_colour(c_ltgray, c_white, _q);
        draw_rectangle_colour(0, _cy - _h, TV_W, _cy + _h, _c, _c, _c, _c, false);
    } else if (_p < 0.8) {                              // la línea se encoge a un punto
        var _w = lerp(TV_W, 4, (_p - 0.45) / 0.35) / 2;
        draw_rectangle_colour(_cx - _w, _cy - 1, _cx + _w, _cy + 1, c_white, c_white, c_white, c_white, false);
    } else {                                            // el punto se apaga
        draw_set_alpha(1 - (_p - 0.8) / 0.2);
        draw_circle_colour(_cx, _cy, 2, c_white, c_white, false);
        draw_set_alpha(1);
    }
}

/// @desc Placa de espera del torneo, en la TV del lobby. info = { joined, max_players, seated, countdown }
///       (countdown en segundos, -1 = no está contando).
function tv_program_lobby_wait(_info) {
    var _f = global.tv.frame;
    tv_draw_stadium(_f);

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
