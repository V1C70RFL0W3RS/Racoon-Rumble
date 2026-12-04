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
        cheer: 0,         // 0..1: cuánto festeja el público del estadio (tv_crowd_cheer); se calma solo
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
    _t.cheer = max(0, _t.cheer - TV_CHEER_DECAY);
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
    tv_draw_surface(tv_surface(), _x, _y, _w, _h, _strength);
}

/// @desc Muestra CUALQUIER superficie con el efecto de TV vieja (la del canal, o la imagen del juego).
function tv_draw_surface(_s, _x, _y, _w, _h, _strength = TV_CRT_STRENGTH, _res_w = TV_W, _res_h = TV_H) {
    // DECISIÓN: la imagen del canal se muestra con filtro SUAVE (bilineal). En la TV del lobby se
    // achica un poco, y achicar "píxel a píxel" se salta filas enteras: las letras de 8 px quedaban
    // ilegibles. Solo la TV se filtra; el resto del juego sigue en pixel art nítido.
    var _filter = gpu_get_texfilter();
    gpu_set_texfilter(true);
    shader_set(sh_crt);
    shader_set_uniform_f(shader_get_uniform(sh_crt, "u_res"), _res_w, _res_h);
    shader_set_uniform_f(shader_get_uniform(sh_crt, "u_time"), global.tv.frame / 60);
    shader_set_uniform_f(shader_get_uniform(sh_crt, "u_strength"), _strength);
    draw_surface_stretched(_s, _x, _y, _w, _h);
    shader_reset();
    gpu_set_texfilter(_filter);
}

/// @desc "EN LA TV": muestra la imagen del JUEGO (application_surface) como una transmisión del canal:
///       le pone encima los agregados (logo TC15, EN VIVO, zócalo de noticias) y la pasa por el efecto de
///       TV vieja, a pantalla completa 16:9 con franjas negras. Se llama en el Post Draw de quien lo use,
///       con application_surface_draw_enable(false) (si no, GameMaker la dibujaría además sin efecto).
///       La interfaz (Draw GUI) se dibuja después, nítida y sin efecto.
function tv_present_world() {
    var _as = application_surface;
    if (!surface_exists(_as)) return;
    // Agregados del canal, a la escala de la imagen (están pensados para TV_W x TV_H).
    surface_set_target(_as);
    var _m = matrix_get(matrix_world);
    matrix_set(matrix_world, matrix_build(0, 0, 0, 0, 0, 0, surface_get_width(_as) / TV_W, surface_get_height(_as) / TV_H, 1));
    tv_draw_overlays();
    matrix_set(matrix_world, _m);
    surface_reset_target();
    // A la ventana, con franjas negras si no es 16:9. Sin mezcla: la imagen es opaca (como la dibuja GameMaker).
    var _ww = window_get_width();
    var _wh = window_get_height();
    draw_rectangle_colour(0, 0, _ww, _wh, c_black, c_black, c_black, c_black, false);
    var _r = tv_screen_rect([0, 0, _ww, _wh]);
    gpu_set_blendenable(false);
    tv_draw_surface(_as, _r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1]);
    gpu_set_blendenable(true);
}

/// @desc ¿La imagen del juego la pone tv_present_gameplay? Si está prendido "Marco de tele" o "Efecto de tele"
///       (Accesibilidad; con los dos apagados la dibuja GameMaker, como siempre). No en el menú (ya es una tele),
///       ni en el arranque, ni en el podio (ese ya sale "EN LA TV" con su efecto).
function tv_frame_gameplay() {
    if (!(global.settings[$ "tv_frame"] ?? true) && !(global.settings[$ "tv_effect"] ?? true)) return false;
    return room != rm_menu && room != rm_boot && room != rm_podium;
}

/// @desc Post Draw (obj_camera_controller): la imagen del juego en la pantalla de la tele, con la curva, las rayitas y
///       la viñeta de sh_crt (un solo pase, barato también en el celular), y encima el marco de los menús. Con
///       application_surface_draw_enable(false). La interfaz (Draw GUI) va después, nítida; el margen de pantalla
///       la deja dentro del marco.
function tv_present_gameplay() {
    var _as = application_surface;
    if (!surface_exists(_as)) return;
    var _ww = window_get_width(), _wh = window_get_height();
    var _frame = global.settings[$ "tv_frame"] ?? true;
    var _fs = max(1, floor(_wh / UI_TV_FRAME_REF_H));
    var _b = _frame ? UI_TV_FRAME_BORDER * _fs : 0;
    draw_rectangle_colour(0, 0, _ww, _wh, c_black, c_black, c_black, c_black, false);
    gpu_set_blendenable(false);   // la imagen es opaca (como la dibuja GameMaker)
    if (global.settings[$ "tv_effect"] ?? true) {
        tv_draw_surface(_as, _b, _b, _ww - 2 * _b, _wh - 2 * _b, TV_GAME_CRT_STRENGTH,
                        surface_get_width(_as), surface_get_height(_as));
    } else {   // sin efecto: la imagen tal cual (pixel art nítido), solo achicada al hueco del marco
        draw_surface_stretched(_as, _b, _b, _ww - 2 * _b, _wh - 2 * _b);
    }
    gpu_set_blendenable(true);
    if (_frame) ui_draw_nine(spr_menu_tv_frame, 0, [0, 0, _ww, _wh], UI_TV_FRAME_BORDER, _fs, 1, false);
}

/// @desc La pantalla de la tele de la partida en coordenadas de la GUI: dentro del marco si "Marco de tele" está
///       prendido; si no, toda la pantalla. Para lo que se dibuja "en la tele" desde la GUI (la pausa).
function tv_game_rect_gui() {
    var _w = display_get_gui_width(), _h = display_get_gui_height();
    if (!tv_frame_gameplay() || !(global.settings[$ "tv_frame"] ?? true)) return [0, 0, _w, _h];
    var _b = UI_TV_FRAME_BORDER * max(1, floor(_h / UI_TV_FRAME_REF_H));
    return [_b, _b, _w - _b, _h - _b];
}

/// @desc Una imagen de la partida (p. ej. la foto de la pausa) en la pantalla de la tele, desde la GUI: con el
///       "Efecto de tele" si está prendido (igual que tv_present_gameplay) y nítida si no.
function tv_game_draw_surface_gui(_s) {
    var _r = tv_game_rect_gui();
    gpu_set_blendenable(false);
    if (tv_frame_gameplay() && (global.settings[$ "tv_effect"] ?? true)) {
        tv_draw_surface(_s, _r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1], TV_GAME_CRT_STRENGTH, surface_get_width(_s), surface_get_height(_s));
    } else {
        draw_surface_stretched(_s, _r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1]);
    }
    gpu_set_blendenable(true);
}

/// @desc El marco de la tele de la partida, desde la GUI (encima de lo que la pausa pone en la pantalla).
function tv_game_frame_draw_gui() {
    if (!tv_frame_gameplay() || !(global.settings[$ "tv_frame"] ?? true)) return;
    var _w = display_get_gui_width(), _h = display_get_gui_height();
    ui_draw_nine(spr_menu_tv_frame, 0, [0, 0, _w, _h], UI_TV_FRAME_BORDER, max(1, floor(_h / UI_TV_FRAME_REF_H)), 1, false);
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

/// @desc Mayúsculas para carteles (titular de La Gaceta, pancarta del podio). DECISIÓN: la fuente (fnt_title) no dibuja bien las MAYÚSCULAS con
///       tilde (salían en minúscula: "EDICIóN"), así que en mayúsculas van sin tilde, como en el resto de
///       los carteles de la TV ("CAMPEON", "REPETICION"). Igual con la Ñ.
function tv_upper(_str) {
    static _map = [["á", "A"], ["é", "E"], ["í", "I"], ["ó", "O"], ["ú", "U"], ["ü", "U"], ["ñ", "N"], ["Ñ", "N"],
                   ["Á", "A"], ["É", "E"], ["Í", "I"], ["Ó", "O"], ["Ú", "U"]];
    for (var _i = 0; _i < array_length(_map); _i++) _str = string_replace_all(_str, _map[_i][0], _map[_i][1]);
    return string_upper(_str);
}

function tv_text_width(_str, _scale) {
    draw_set_font(fnt_title);
    return string_width(_str) * _scale;
}

function tv_news_get(_i) {
    return global.tv_news[_i mod array_length(global.tv_news)];
}

// =============================================================================
// ESTADIO VERTEDERO MUNICIPAL (fondo de Rocco, de las pruebas y de la placa del lobby)
// DECISIÓN: todo con primitivas y SIN números al azar: cada espectador sale de un "hash" de su fila y su
// asiento (siempre el mismo color, el mismo cartel), y se anima con el reloj del canal. Así no hay que
// guardar ni crear nada (cero instancias, cero memoria) y el dibujo es igual en cada cuadro.
// Unos 200 espectadores x 4-6 primitivas: barato en 320x180, también en celular.
// =============================================================================

/// @desc El público festeja (salta más y levanta los brazos) y se calma solo de a poco.
/// @param {Real} [_amount] 0..1, cuánto festeja.
function tv_crowd_cheer(_amount = 1) {
    global.tv.cheer = max(global.tv.cheer, _amount);
}

/// @desc Fondo del estadio: cielo con estrellas, torres de luces con reflectores que barren, las gradas con
///       el público animado, el cartel LED de publicidad y el césped.
function tv_draw_stadium(_f) {
    // Cielo nocturno en franjas (degradé "pixelado") y estrellas que titilan.
    for (var _i = 0; _i < 4; _i++) {
        var _c = merge_colour(TV_COL_SKY_TOP, TV_COL_SKY_BOTTOM, _i / 3);
        draw_rectangle_colour(0, _i * 18, TV_W, _i * 18 + 18, _c, _c, _c, _c, false);
    }
    for (var _s = 0; _s < 24; _s++) {
        var _h = (_s * 7919) mod 1000;
        if (((_f div 8) + _h) mod 13 == 0) continue;   // titila
        draw_point_colour((_h * 37) mod TV_W, 4 + (_h * 13) mod (TV_STAND_TOP - 10), c_ltgray);
    }

    // Reflectores: desde las torres de luces, barren el cielo (triángulos aditivos).
    gpu_set_blendmode(bm_add);
    for (var _k = 0; _k < 2; _k++) {
        var _bx = (_k == 0) ? TV_LIGHT_X : TV_W - TV_LIGHT_X;
        var _a  = 90 + dsin(_f * 1.2 + _k * 140) * 40;
        draw_triangle_colour(_bx, TV_LIGHT_Y, _bx + lengthdir_x(240, _a - 6), TV_LIGHT_Y + lengthdir_y(240, _a - 6),
                             _bx + lengthdir_x(240, _a + 6), TV_LIGHT_Y + lengthdir_y(240, _a + 6),
                             make_colour_rgb(70, 70, 40), c_black, c_black, false);
    }
    gpu_set_blendmode(bm_normal);
    for (var _k = 0; _k < 2; _k++) tv_draw_light_tower((_k == 0) ? TV_LIGHT_X : TV_W - TV_LIGHT_X, _f);

    // Gradas: escalones de atrás (arriba, más oscuros) hacia adelante, cada uno con su fila de público.
    var _rows = (TV_WALL_Y - TV_STAND_TOP) div TV_STAND_ROW;
    for (var _r = 0; _r < _rows; _r++) {
        var _y0 = TV_STAND_TOP + _r * TV_STAND_ROW;
        var _sc = merge_colour(TV_COL_STAND, c_black, 0.35 * (1 - _r / _rows));
        draw_rectangle_colour(0, _y0, TV_W, _y0 + TV_STAND_ROW, _sc, _sc, _sc, _sc, false);
        draw_line_colour(0, _y0 + TV_STAND_ROW - 1, TV_W, _y0 + TV_STAND_ROW - 1, c_black, c_black);
        tv_draw_crowd_row(_r, _rows, _y0 + TV_STAND_ROW - 1, _f);
    }

    // Flashes de cámaras en la tribuna (cada tanto, en un lugar distinto).
    var _fl = (_f div 7) * 131;
    if (_fl mod 5 == 0 && !global.settings.reduce_flashes) {   // accesibilidad: sin destellos del público
        var _fx = (_fl * 17) mod TV_W;
        var _fy = TV_STAND_TOP + (_fl * 7) mod (TV_WALL_Y - TV_STAND_TOP - 6);
        draw_line_colour(_fx - 2, _fy, _fx + 2, _fy, c_white, c_white);
        draw_line_colour(_fx, _fy - 2, _fx, _fy + 2, c_white, c_white);
    }

    tv_draw_ad_board(_f);

    // Césped de la cancha (las pruebas y el escenario se dibujan encima; cada prueba puede poner su piso).
    tv_draw_lawn(TV_WALL_Y + TV_WALL_H);
}

/// @desc Piso en PERSPECTIVA (da profundidad): franjas horizontales alternadas que se ensanchan hacia
///       adelante y líneas que se juntan hacia un punto de fuga sobre el centro, más oscuro abajo. Lo usan
///       el estadio, el podio y los pisos de las pruebas (cada uno con sus colores).
/// @param {Real} _y0 Fondo del piso (lo más lejos). Llega hasta el borde de abajo (TV_H).
/// @param {Constant.Colour} _col_a Franja de atrás (y las impares).
/// @param {Constant.Colour} _col_b Franjas pares.
/// @param {Constant.Colour} _line Color de las líneas (-1 = sin líneas que convergen).
/// @param {Real} [_far] Separación de las líneas al fondo.
/// @param {Real} [_near] Separación de las líneas adelante (mayor = más profundidad).
function tv_draw_floor_perspective(_y0, _col_a, _col_b, _line, _far = TV_FLOOR_LINE_FAR, _near = TV_FLOOR_LINE_NEAR) {
    var _h  = TV_H - _y0;
    var _yb = _y0;
    for (var _b = 0; _b < TV_FLOOR_BANDS; _b++) {
        var _yn = _y0 + _h * power((_b + 1) / TV_FLOOR_BANDS, TV_FLOOR_POWER);
        var _c = (_b mod 2 == 0) ? _col_a : _col_b;
        draw_rectangle_colour(0, _yb, TV_W, _yn, _c, _c, _c, _c, false);
        _yb = _yn;
    }
    tv_draw_shade(_y0);
    if (_line == -1) return;
    var _n = ceil(TV_W / 2 / _far) + 1;
    for (var _i = -_n; _i <= _n; _i++) {
        draw_line_colour(TV_W / 2 + _i * _far, _y0, TV_W / 2 + _i * _near, TV_H, _line, _line);
    }
}

/// @desc Césped de cancha en perspectiva con su línea de cal al fondo (estadio, podio, torre, pizza).
function tv_draw_lawn(_y0) {
    tv_draw_floor_perspective(_y0, TV_COL_GRASS, TV_COL_GRASS_LIGHT, TRIAL_COL_CHALK);
    draw_line_colour(0, _y0 + 1, TV_W, _y0 + 1, TRIAL_COL_CHALK, TRIAL_COL_CHALK);
}

/// @desc Sombra que oscurece un piso de a poco hacia abajo (da profundidad), desde _y0 hasta el borde.
///       Es un degradé MULTIPLICADO (blanco arriba = no cambia; gris abajo = más oscuro).
function tv_draw_shade(_y0) {
    gpu_set_blendmode_ext(bm_dest_colour, bm_zero);
    draw_rectangle_colour(0, _y0, TV_W, TV_H, c_white, c_white, TV_COL_SHADE, TV_COL_SHADE, false);
    gpu_set_blendmode(bm_normal);
}

/// @desc Una torre de luces: poste con travesaños y un panel de 3 focos que brillan.
function tv_draw_light_tower(_x, _f) {
    draw_line_width_colour(_x, TV_LIGHT_Y, _x, TV_WALL_Y, 2, c_dkgray, c_dkgray);
    for (var _y = TV_LIGHT_Y + 8; _y < TV_WALL_Y; _y += 8) draw_line_colour(_x - 2, _y, _x + 2, _y - 4, c_gray, c_gray);
    draw_rectangle_colour(_x - 8, TV_LIGHT_Y - 6, _x + 8, TV_LIGHT_Y, c_dkgray, c_dkgray, c_dkgray, c_dkgray, false);
    for (var _i = -1; _i <= 1; _i++) {
        draw_circle_colour(_x + _i * 5, TV_LIGHT_Y - 3, 2, c_white, c_yellow, false);
    }
}

/// @desc Una fila de público. Cada espectador sale de un hash (fila, asiento): especie, pelaje, remera (a
///       veces con raya), gorra, si salta, si saluda, si tiene un cartel (del color de un competidor), una
///       bandera o una mano de espuma.
///       Las filas de atrás son más oscuras; con global.tv.cheer saltan más y levantan los brazos.
/// @param {Real} _r Fila (0 = la de más atrás).
/// @param {Real} _base Y del escalón donde están sentados.
function tv_draw_crowd_row(_r, _rows, _base, _f) {
    static _shirts = [make_colour_rgb(160, 60, 60), make_colour_rgb(60, 100, 160), make_colour_rgb(170, 150, 60),
                      make_colour_rgb(70, 140, 80), make_colour_rgb(130, 80, 150), make_colour_rgb(160, 160, 160),
                      make_colour_rgb(200, 110, 40), make_colour_rgb(60, 150, 150)];
    static _furs   = [make_colour_rgb(115, 110, 105), make_colour_rgb(125, 88, 60), make_colour_rgb(175, 145, 105),
                      make_colour_rgb(75, 70, 78), make_colour_rgb(205, 205, 198)];
    var _cheer  = global.tv.cheer;
    var _dim    = 0.45 * (1 - (_r + 1) / _rows);   // atrás, más en sombra
    var _detail = (_r >= _rows - 2);               // las dos filas de adelante tienen ojos y más detalle
    var _n_pl   = variable_global_exists("match") && variable_struct_exists(global.match, "players_joined")
                  ? array_length(global.match.players_joined) : 0;

    for (var _x = 3 + (_r mod 2) * 4; _x < TV_W; _x += TV_CROWD_GAP) {
        var _h = ((_r + 3) * 7349 + _x * 3571) mod 997;   // "dado" fijo de este espectador
        var _shirt = merge_colour(_shirts[_h mod array_length(_shirts)], c_black, _dim);
        var _fur   = merge_colour(_furs[(_h div 8) mod array_length(_furs)], c_black, _dim);
        // Salta cuando su onda pasa un umbral; con festejo, el umbral baja (salta casi todo el mundo).
        var _wave = dsin(_f * (3 + (_h mod 4)) + _h * 7);
        var _jump = (_wave > 0.7 - _cheer * 1.2) ? 1 + round(_cheer * 2) : 0;
        var _y = _base - _jump;

        // Cuerpo: remera (algunas con una raya más clara).
        draw_rectangle_colour(_x - 2, _y - 5, _x + 2, _y, _shirt, _shirt, _shirt, _shirt, false);
        if ((_h div 3) mod 4 == 0) {
            var _st = merge_colour(_shirt, c_white, 0.35);
            draw_line_colour(_x - 2, _y - 3, _x + 3, _y - 3, _st, _st);
        }
        // Cabeza según la especie (son bichos de Trash City) y, algunos, gorra del canal.
        tv_draw_fan_head((_h div 40) mod 4, _x, _y - 7, _fur, _dim, _detail);
        if ((_h div 5) mod 9 == 0) {
            var _cap = merge_colour(TV_COL_BRAND, c_black, _dim);
            draw_rectangle_colour(_x - 2, _y - 10, _x + 2, _y - 9, _cap, _cap, _cap, _cap, false);
            draw_point_colour(_x + 3, _y - 9, _cap);   // visera
        }

        var _type = _h mod 13;
        if (_type == 0 && _n_pl > 0) {
            // Cartel con el color de un competidor (su "hinchada").
            var _pc = global.player_palette[global.match.players_joined[_h mod _n_pl].color_index].mid;
            var _sy = _y - 15 - ((_f div 20 + _h) mod 2);
            draw_line_colour(_x, _y - 5, _x, _sy + 4, c_ltgray, c_ltgray);
            draw_rectangle_colour(_x - 4, _sy, _x + 4, _sy + 4, _pc, _pc, _pc, _pc, false);
            draw_rectangle_colour(_x - 4, _sy, _x + 4, _sy + 4, c_white, c_white, c_white, c_white, true);
        } else if (_type == 1) {
            // Bandera del torneo que flamea.
            var _fy = _y - 16;
            var _wv = dsin(_f * 8 + _h) * 2;
            draw_line_colour(_x + 2, _y - 4, _x + 2, _fy, c_ltgray, c_ltgray);
            draw_triangle_colour(_x + 2, _fy, _x + 9, _fy + 2 + _wv, _x + 2, _fy + 5, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
        } else if (_type == 2) {
            // Mano de espuma "#1", que sube y baja.
            var _hy = _y - 12 - ((_f div 12 + _h) mod 2) * 2;
            draw_line_colour(_x + 2, _y - 4, _x + 3, _hy + 3, _fur, _fur);
            draw_rectangle_colour(_x + 2, _hy, _x + 5, _hy + 3, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, false);
            draw_line_colour(_x + 3, _hy - 3, _x + 3, _hy, TV_COL_TICKER, TV_COL_TICKER);   // el dedo
        } else if (_type <= 5 || _cheer > 0.4 && _type <= 9) {
            // Brazos arriba, saludando de lado a lado.
            var _ax = round(dsin(_f * 10 + _h) * 1.5);
            draw_line_colour(_x - 2, _y - 4, _x - 3 + _ax, _y - 10, _fur, _fur);
            draw_line_colour(_x + 2, _y - 4, _x + 3 + _ax, _y - 10, _fur, _fur);
        }
    }
}

/// @desc Cabeza de un espectador según su especie: 0 mapache (antifaz), 1 ratón (orejas redondas),
///       2 gaviota (blanca, con pico), 3 zarigüeya (cara blanca, orejas oscuras). _detail = ojos.
function tv_draw_fan_head(_species, _x, _y, _fur, _dim, _detail) {
    var _dark = merge_colour(c_black, _fur, 0.25);
    switch (_species) {
        case 0:   // mapache
            draw_circle_colour(_x, _y, 2, _fur, _fur, false);
            draw_point_colour(_x - 2, _y - 2, _fur);
            draw_point_colour(_x + 2, _y - 2, _fur);
            draw_line_colour(_x - 2, _y, _x + 3, _y, _dark, _dark);   // antifaz
            break;
        case 1:   // ratón
            draw_circle_colour(_x - 2, _y - 2, 1, _fur, _fur, false);
            draw_circle_colour(_x + 2, _y - 2, 1, _fur, _fur, false);
            draw_circle_colour(_x, _y, 2, _fur, _fur, false);
            if (_detail) draw_point_colour(_x + 2, _y - 2, make_colour_rgb(220, 140, 150));
            break;
        case 2:   // gaviota
            var _wh = merge_colour(c_white, c_black, _dim);
            draw_circle_colour(_x, _y, 2, _wh, _wh, false);
            draw_point_colour(_x + 2, _y + 1, merge_colour(TV_COL_GOLD, c_black, _dim));   // pico
            break;
        default:  // zarigüeya
            var _face = merge_colour(make_colour_rgb(225, 220, 215), c_black, _dim);
            draw_circle_colour(_x, _y, 2, _face, _face, false);
            draw_point_colour(_x - 2, _y - 2, _dark);
            draw_point_colour(_x + 2, _y - 2, _dark);
            break;
    }
    if (_detail) {
        var _eye = (_species == 0) ? c_white : c_black;   // en el antifaz del mapache, el brillo del ojo
        draw_point_colour(_x - 1, _y, _eye);
        draw_point_colour(_x + 1, _y, _eye);
    }
}

/// @desc Muro de la cancha con un cartel LED de publicidad que corre (textos en "stadium_ads" del JSON).
function tv_draw_ad_board(_f) {
    var _y0 = TV_WALL_Y;
    var _y1 = TV_WALL_Y + TV_WALL_H;
    draw_rectangle_colour(0, _y0, TV_W, _y1, c_black, c_black, c_black, c_black, false);
    var _ads = global.tv_ads;
    var _n = array_length(_ads);
    if (_n == 0) return;
    // Largo total de la tira de anuncios, para que corra en círculo sin cortes.
    var _total = 0;
    for (var _i = 0; _i < _n; _i++) _total += tv_text_width(_ads[_i], TV_TEXT_SMALL) + TV_AD_GAP;
    var _x = -((_f * TV_AD_SPEED) mod _total);
    var _k = 0;
    while (_x < TV_W) {
        var _txt = _ads[_k mod _n];
        var _w = tv_text_width(_txt, TV_TEXT_SMALL);
        var _col = (_k mod 2 == 0) ? TV_COL_TICKER : TV_COL_BRAND;
        if (_x + _w > 0) tv_text(_x, _y0 + 1, _txt, TV_TEXT_SMALL, _col, fa_left);
        // Separador: un puntito naranja entre anuncio y anuncio.
        draw_rectangle_colour(_x + _w + TV_AD_GAP / 2 - 1, _y0 + 4, _x + _w + TV_AD_GAP / 2, _y0 + 5,
                              c_white, c_white, c_white, c_white, false);
        _x += _w + TV_AD_GAP;
        _k++;
    }
    draw_line_colour(0, _y0, TV_W, _y0, c_dkgray, c_dkgray);
}

// =============================================================================
// PROGRAMAS (lo que se emite). Cada uno: function(info), dibuja en 0..TV_W x 0..TV_H.
// =============================================================================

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
        draw_set_alpha(fx_flash_alpha(_flash));   // accesibilidad: más suave con "Reducir destellos"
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
    draw_set_alpha(0.6);
    draw_rectangle_colour(40, 24, TV_W - 40, 112, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);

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
