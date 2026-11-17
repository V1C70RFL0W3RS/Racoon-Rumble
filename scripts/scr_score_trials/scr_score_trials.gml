/// @file scr_score_trials
/// PRUEBAS del estadio (plan §6.1): en vez de una tabla, el puntaje se muestra con una prueba animada
/// (Torre de basura, Carrera de carritos...). Todas comparten la MISMA interfaz:
///   - reciben el puntaje de cada jugador ANTES del bloque y DESPUÉS, y la meta (puntos para ganar);
///   - animan a cada mapache DE A UNO, de menor a mayor puntaje (suspenso: el líder al final), sumando
///     sus puntos del bloque de a uno, con un sonido por punto;
///   - una línea de META marca el puntaje para ganar.
/// El estado de una prueba es un struct de datos (score_trial_create). La animación la avanza un beat
/// (BeatScoreTrial) y el fondo de las líneas de Rocco la dibuja (show_scene_trial): todos comparten el
/// mismo struct, así la prueba no vuelve a empezar entre una línea y otra.
///
/// Agregar una prueba = una entrada en score_trial_catalog (su función de dibujo y su sonido) + sus
/// textos en "trials" de tv_es.json (cartel y presentación de Rocco). El director y el show no cambian.
/// DECISIÓN: el dibujo va en código (no en Sequences): cada prueba depende de los puntajes del momento.

// =============================================================================
// CATÁLOGO Y SORTEO
// =============================================================================

/// @desc Las pruebas que existen: clave → { draw: function(d) (dibuja los mapaches y sus cosas) y sus
///       sonidos }. Los sonidos se nombran aquí (option_remove_unused_assets quita los que no).
function score_trial_catalog() {
    // ground = el piso de la prueba: function(d, y0), dibuja desde y0 hasta abajo.
    // sfx = un sonido por punto; start_sfx = al empezar a sumar; land_sfx = al terminar de sumar (opcionales).
    // PLACEHOLDER: se reusan sonidos que ya hay; el plan pide uno propio por prueba.
    static _cat = {
        tower: { draw: score_trial_draw_tower, ground: score_trial_ground_grass,    sfx: snd_wood_hit },
        carts: { draw: score_trial_draw_carts, ground: score_trial_ground_parking,  sfx: snd_card_whoosh },
        pizza: { draw: score_trial_draw_pizza, ground: score_trial_ground_grass,    sfx: snd_pickup },
        broom: { draw: score_trial_draw_broom, ground: score_trial_ground_field,
                 start_sfx: snd_card_whoosh, land_sfx: snd_wood_hit },
        bins:  { draw: score_trial_draw_bins,  ground: score_trial_ground_concrete, sfx: snd_pickup }
    };
    return _cat;
}

/// @desc Las pruebas que se sortean en los entretiempos.
function score_trial_pool() {
    static _pool = ["tower", "carts", "pizza", "broom", "bins"];
    return _pool;
}

/// @desc La próxima prueba por bag shuffle (como los mapas): no se repite hasta usarlas todas.
function score_trial_next() {
    var _m = global.match;
    if (array_length(_m[$ "trial_bag"] ?? []) == 0) {
        _m.trial_bag = variable_clone(score_trial_pool());
        array_shuffle_ext(_m.trial_bag);
    }
    return array_pop(_m.trial_bag);
}

/// @desc Nombre de la prueba para el cartel (de tv_es.json; sin texto, su clave).
function score_trial_title(_key) {
    var _info = global.tv_trials[$ _key] ?? {};
    return _info[$ "title"] ?? string_upper(_key);
}

// =============================================================================
// ESTADO Y ANIMACIÓN (iguales para todas las pruebas)
// =============================================================================

/// @desc Arma una prueba con los puntajes del bloque que terminó.
/// @param {String} _key Clave del catálogo.
function score_trial_create(_key) {
    var _after  = variable_clone(global.match.scores);
    var _before = variable_clone(global.match.stats.scores_before);
    var _n = array_length(_after);

    // Orden de aparición: de menor a mayor puntaje final (a igual puntaje, el número de jugador).
    var _order = array_create(_n);
    var _max_gain = 1;
    var _span = global.match.settings.score_to_win;
    for (var _i = 0; _i < _n; _i++) {
        _order[_i] = _i;
        _max_gain = max(_max_gain, _after[_i] - _before[_i]);
        _span = max(_span, _after[_i]);
    }
    array_sort(_order, method({ after: _after }, function(_a, _b) {
        var _k = after[_a] - after[_b];
        return (_k != 0) ? _k : _a - _b;
    }));

    var _cat = score_trial_catalog();
    return {
        key:    _key,
        def:    _cat[$ _key],
        title:  score_trial_title(_key),
        goal:   max(1, global.match.settings.score_to_win),
        span:   max(1, _span),          // el puntaje más alto que hay que dibujar (meta o más)
        before: _before,
        after:  _after,
        shown:  variable_clone(_before), // lo que se ve ahora (con decimales mientras suma un punto)
        order:  _order,
        cur:    0,                       // a quién le toca (índice en order)
        t:      0,                       // frames que lleva el que le toca
        per_point: clamp(floor(TRIAL_RISE_MAX / _max_gain), TRIAL_POINT_MIN, TRIAL_POINT_MAX),
        leaders: match_leaders().players, // los que se llevan la corona al final
        done:   false
    };
}

/// @desc Jugador al que le toca ahora (-1 si ya terminaron todos).
function score_trial_active(_d) {
    return _d.done ? -1 : _d.order[_d.cur];
}

/// @desc Un frame de la animación: el que le toca suma sus puntos de a uno. → true cuando terminaron todos.
/// @param {Real} [_gain] Volumen del sonido (el del show).
function score_trial_update(_d, _gain = 1) {
    if (_d.done) return true;
    var _p    = _d.order[_d.cur];
    var _add  = max(0, _d.after[_p] - _d.before[_p]);
    var _prev = _d.shown[_p] - _d.before[_p];
    _d.t++;
    var _k = clamp((_d.t - TRIAL_FOCUS_FRAMES) / _d.per_point, 0, _add);
    _d.shown[_p] = _d.before[_p] + _k;
    if (_add > 0 && _d.t == TRIAL_FOCUS_FRAMES + 1) score_trial_sfx(_d.def[$ "start_sfx"], _gain);
    if (floor(_k) > floor(_prev)) {                                   // un punto más
        score_trial_sfx(_d.def[$ "sfx"], _gain);
        if (_k >= _add) score_trial_sfx(_d.def[$ "land_sfx"], _gain);  // y era el último
        // El público festeja; si con este punto llegó a la meta, se viene abajo el estadio.
        tv_crowd_cheer((_d.before[_p] + floor(_k) >= _d.goal) ? 1 : TRIAL_CHEER_POINT);
    }

    var _len = TRIAL_FOCUS_FRAMES + ((_add > 0) ? _add * _d.per_point + TRIAL_HOLD_FRAMES : TRIAL_NOTHING_FRAMES);
    if (_d.t >= _len) {
        _d.shown[_p] = _d.after[_p];
        _d.t = 0;
        if (++_d.cur >= array_length(_d.order)) _d.done = true;
    }
    return _d.done;
}

/// @desc Suena un sonido de la prueba si existe (los de la ficha son opcionales).
function score_trial_sfx(_snd, _gain) {
    if (_snd != undefined && _gain > 0) audio_play_sfx(_snd, 0.1, SFX_PRIORITY_NORMAL, _gain, false);
}

/// @desc Avance con freno (para lo que se desliza): la parte entera queda igual, la fracción frena al llegar.
function score_trial_ease(_v) {
    var _f = frac(_v);
    return floor(_v) + 1 - power(1 - _f, 3);
}

/// @desc Beat de la animación de la prueba (sin diálogo): cada mapache suma sus puntos y abajo un cartel
///       dice cuánto sumó y cuánto le falta.
/// @param {Struct} _data La prueba (score_trial_create), compartida con las líneas de Rocco.
function BeatScoreTrial(_data) constructor {
    data  = _data;
    group = 0;
    sfx   = -1;
    static start    = function(_r) { show_beat_play_sfx(self, _r); };
    static step     = function(_r) { return score_trial_update(data, _r.gain); };
    static draw     = function(_r) { score_trial_draw(data); score_trial_draw_caption(data); };
    static subtitle = function(_r) { return ""; };
}

// =============================================================================
// DIBUJO COMÚN
// =============================================================================

/// @desc Dibuja la prueba entera: el estadio, los mapaches de la prueba y el cartel con su nombre.
function score_trial_draw(_d) {
    tv_draw_stadium(global.tv.frame);
    _d.def.draw(_d);
    // Cartel con el nombre de la prueba (encima de todo: los mapaches altos pasan por detrás).
    draw_set_alpha(0.75);
    draw_rectangle_colour(0, TRIAL_TITLE_Y - 2, TV_W, TRIAL_TITLE_Y + 9, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    tv_text(TV_W / 2, TRIAL_TITLE_Y, _d.title, TV_TEXT_SMALL, TV_COL_GOLD, fa_center);
}

/// @desc Cartel de abajo mientras suma alguien: "JUGADOR N" y cuánto lleva / le falta.
function score_trial_draw_caption(_d) {
    var _p = score_trial_active(_d);
    if (_p < 0 || _d.t < TRIAL_FOCUS_FRAMES div 2) return;
    var _col  = score_trial_colour(_p);
    var _add  = floor(_d.shown[_p] - _d.before[_p] + 0.001);
    var _now  = _d.before[_p] + _add;
    var _left = _d.goal - _now;
    var _line;
    if (_d.after[_p] == _d.before[_p] && _d.t >= TRIAL_FOCUS_FRAMES) _line = "NO SUMA NADA...";
    else if (_left <= 0) _line = "+" + string(_add) + "   EN LA META!";
    else _line = "+" + string(_add) + "   FALTAN " + string(_left);

    var _y0 = SHOW_DIALOG_Y + 8;   // un poco más abajo que el diálogo: se ven los nombres del piso
    draw_set_alpha(0.8);
    draw_rectangle_colour(6, _y0, TV_W - 6, TV_H - TV_TICKER_H - 2, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    tv_text(14, _y0 + 4, "JUGADOR " + string(_p + 1), TV_TEXT_BIG, _col, fa_left);
    tv_text(TV_W - 14, _y0 + 8, _line, TV_TEXT_SMALL, c_white, fa_right);
}

/// @desc Color del jugador (el de su mapache).
function score_trial_colour(_p) {
    return global.player_palette[global.match.players_joined[_p].color_index].mid;
}

/// @desc ¿Este jugador se lleva la corona? (al final, los que van primeros)
function score_trial_crowned(_d, _p) {
    return _d.done && array_contains(_d.leaders, _p);
}

/// @desc Corona dorada (el líder, al terminar la prueba). (_x, _y) = centro de la base.
function score_trial_draw_crown(_x, _y) {
    var _c = TV_COL_GOLD;
    var _b = global.tv.frame mod 40 < 20 ? 0 : -1;   // late un poquito
    _y += _b;
    draw_rectangle_colour(_x - 5, _y - 2, _x + 5, _y, _c, _c, _c, _c, false);
    draw_triangle_colour(_x - 5, _y - 2, _x - 3, _y - 2, _x - 5, _y - 7, _c, _c, _c, false);
    draw_triangle_colour(_x - 2, _y - 2, _x + 2, _y - 2, _x, _y - 8, _c, _c, _c, false);
    draw_triangle_colour(_x + 3, _y - 2, _x + 5, _y - 2, _x + 5, _y - 7, _c, _c, _c, false);
}

/// @desc Reflector sobre el que le toca (un cono de luz aditivo hacia el rectángulo dado).
function score_trial_draw_spot(_x, _x0, _x1, _y) {
    gpu_set_blendmode(bm_add);
    draw_triangle_colour(_x, 0, _x0, _y, _x1, _y, make_colour_rgb(70, 64, 30), c_black, c_black, false);
    gpu_set_blendmode(bm_normal);
}

/// @desc Sombra ovalada en el piso (bajo un mapache, una torre...): ayuda a ver que están PARADOS en la cancha.
function score_trial_draw_shadow(_x, _y, _w = TRIAL_SHADOW_W) {
    draw_set_alpha(0.35);
    draw_ellipse_colour(_x - _w / 2, _y - 2, _x + _w / 2, _y + 2, c_black, c_black, false);
    draw_set_alpha(1);
}

/// @desc Nombre corto del jugador ("J3") en su color.
function score_trial_draw_label(_p, _x, _y, _halign = fa_center) {
    tv_text(_x, _y, "J" + string(_p + 1), TV_TEXT_SMALL, score_trial_colour(_p), _halign);
}

// --- Pruebas en COLUMNAS (crecen hacia arriba: torre, pizza, contenedor) ---

/// @desc Ancho del carril de cada jugador.
function score_trial_lane_w(_d) {
    return min(TRIAL_LANE_MAX, (TV_W - 16) / array_length(_d.after));
}

/// @desc Centro del carril del jugador _p.
function score_trial_lane_x(_d, _p) {
    return TV_W / 2 + (_p - (array_length(_d.after) - 1) / 2) * score_trial_lane_w(_d);
}

/// @desc Lo que mide un punto hacia arriba desde _floor_y, para que el puntaje más alto entre debajo de
///       TRIAL_TOP_Y (con metas altas las cosas se achican), entre _min y _max px.
function score_trial_unit(_d, _floor_y, _min, _max) {
    return clamp(floor((_floor_y - TRIAL_TOP_Y) / _d.span), _min, _max);
}

/// @desc Piso de la prueba (desde el muro del estadio: los mapaches quedan parados DENTRO de la cancha, con
///       piso detrás y delante), una sombra en el piso en cada carril y la línea de META horizontal
///       (punteada, dorada) a la altura _goal_y.
function score_trial_draw_floor_goal(_d, _goal_y) {
    _d.def.ground(_d, TV_WALL_Y + TV_WALL_H);
    for (var _p = 0; _p < array_length(_d.after); _p++) score_trial_draw_shadow(score_trial_lane_x(_d, _p), TRIAL_GROUND_Y);
    for (var _x = 0; _x < TV_W; _x += 8) draw_line_colour(_x, _goal_y, _x + 4, _goal_y, TV_COL_GOLD, TV_COL_GOLD);
    tv_text(4, _goal_y - 9, "META " + string(_d.goal), TV_TEXT_SMALL, TV_COL_GOLD, fa_left);
}

// --- Pruebas en FILAS (avanzan hacia la derecha: carritos, escoba) ---

/// @desc Base (los pies) de la fila del jugador _p. Las filas de atrás quedan más arriba.
function score_trial_row_y(_d, _p) {
    var _n = array_length(_d.after);
    var _row = min(TRIAL_ROW_MAX, (TRIAL_GROUND_Y - TRIAL_TRACK_Y0) / _n);
    return TRIAL_GROUND_Y - (_n - 1 - _p) * _row - 4;
}

/// @desc X de la pista para un puntaje (0 = largada).
function score_trial_track_x(_d, _v) {
    return lerp(TRIAL_TRACK_X0, TRIAL_TRACK_X1, _v / _d.span);
}

/// @desc Piso de la prueba detrás de las filas y la META: línea a cuadros vertical en el puntaje para ganar.
function score_trial_draw_field_goal(_d) {
    var _y0 = min(score_trial_row_y(_d, 0) - 8, TV_WALL_Y + TV_WALL_H);   // desde el muro (o más arriba si hay muchas filas)
    _d.def.ground(_d, _y0);
    var _gx = score_trial_track_x(_d, _d.goal);
    for (var _y = _y0; _y < TRIAL_GROUND_Y + 2; _y += 3) {
        for (var _c = 0; _c < 2; _c++) {
            var _col = (((_y div 3) + _c) mod 2 == 0) ? c_white : c_black;
            draw_rectangle_colour(_gx + _c * 3, _y, _gx + _c * 3 + 2, _y + 2, _col, _col, _col, _col, false);
        }
    }
    tv_text(_gx + 3, _y0 - 10, "META", TV_TEXT_SMALL, TV_COL_GOLD, fa_center);
}

// =============================================================================
// PRUEBA 1: TORRE DE BASURA (una caja por punto; el mapache arriba de su torre)
// =============================================================================

function score_trial_draw_tower(_d) {
    var _lane = score_trial_lane_w(_d);
    var _size = score_trial_unit(_d, TRIAL_GROUND_Y, TRIAL_CRATE_MIN, sprite_get_width(spr_crate));
    var _cs   = _size / sprite_get_width(spr_crate);
    var _act  = score_trial_active(_d);
    var _f    = global.tv.frame;
    score_trial_draw_floor_goal(_d, TRIAL_GROUND_Y - _d.goal * _size);

    for (var _p = 0; _p < array_length(_d.after); _p++) {
        var _x = score_trial_lane_x(_d, _p);
        if (_p == _act) score_trial_draw_spot(_x, _x - _lane / 2, _x + _lane / 2, TRIAL_GROUND_Y);

        var _v    = _d.shown[_p];
        var _full = floor(_v);
        var _k    = _v - _full;   // 0..1: la caja nueva está entrando
        // La torre se tambalea mientras crece (más arriba, más se mueve).
        var _sway = (_p == _act && _full > 0) ? dsin(_f * 7) * min(2, _full / 3) : 0;
        for (var _i = 0; _i < _full; _i++) {
            draw_sprite_ext(spr_crate, 0, _x + _sway * (_i + 1) / _full, TRIAL_GROUND_Y - _size * (_i + 0.5),
                            _cs, _cs, 0, c_white, 1);
        }
        // Caja nueva: entra deslizándose desde el costado mientras el mapache salta y cae encima.
        var _top = TRIAL_GROUND_Y - _size * _full;
        var _ry  = _top;
        var _frame = 0;
        if (_k > 0) {
            var _in = 1 - power(1 - min(1, _k * 2), 3);
            draw_sprite_ext(spr_crate, 0, lerp(_x - _lane / 2 - _size, _x, _in), _top - _size / 2, _cs, _cs, 0, c_white, 1);
            _ry = lerp(_top, _top - _size, _k) - sin(pi * _k) * TRIAL_JUMP_H;
            _frame = 2;
        }
        show_draw_racoon(_p, _x + _sway, _ry, 1, _frame, (_k > 0) ? 90 : 270);   // salta con el brazo arriba
        if (score_trial_crowned(_d, _p)) score_trial_draw_crown(_x + _sway, _ry - TRIAL_CROWN_DY);
        score_trial_draw_label(_p, _x, TRIAL_GROUND_Y + 2);
    }
}

// =============================================================================
// PRUEBA 2: CARRERA DE CARRITOS (un tramo por punto; la meta al fondo de la pista)
// =============================================================================

function score_trial_draw_carts(_d) {
    var _act = score_trial_active(_d);
    var _f   = global.tv.frame;
    score_trial_draw_field_goal(_d);

    // Carriles de atrás hacia adelante (los de adelante tapan a los de atrás).
    for (var _p = 0; _p < array_length(_d.after); _p++) {
        var _base = score_trial_row_y(_d, _p);
        for (var _lx = TRIAL_TRACK_X0 - 20; _lx < TRIAL_TRACK_X1 + 16; _lx += 10) {   // línea amarilla discontinua
            draw_line_colour(_lx, _base + 2, _lx + 5, _base + 2, TRIAL_COL_PAINT, TRIAL_COL_PAINT);
        }
        if (_p == _act) score_trial_draw_spot(TV_W / 2, TRIAL_TRACK_X0 - 20, TRIAL_TRACK_X1 + 16, _base + 2);

        var _v  = _d.shown[_p];
        var _x  = score_trial_track_x(_d, score_trial_ease(_v));
        var _moving = (_p == _act && frac(_v) > 0);
        var _bump = _moving ? ((_f div 3) mod 2) : 0;   // el carrito traquetea al avanzar
        score_trial_draw_shadow(_x - 10, _base, 30);   // sombra del mapache y su carrito
        // Carrito: canasta de rejilla, manija y dos ruedas.
        var _m = c_ltgray;
        draw_rectangle_colour(_x - 12, _base - 11 - _bump, _x, _base - 5 - _bump, _m, _m, _m, _m, true);
        for (var _k = _x - 9; _k < _x; _k += 3) draw_line_colour(_k, _base - 11 - _bump, _k, _base - 5 - _bump, _m, _m);
        draw_line_colour(_x - 12, _base - 11 - _bump, _x - 15, _base - 13 - _bump, _m, _m);
        draw_circle_colour(_x - 10, _base - 2, 1.5, c_dkgray, c_dkgray, false);
        draw_circle_colour(_x - 2, _base - 2, 1.5, c_dkgray, c_dkgray, false);
        // El mapache empuja desde atrás (corre mientras avanza).
        show_draw_racoon(_p, _x - 18, _base, 1, _moving ? 1 + (_f div 4) mod 5 : 0, 0);   // brazo en la manija
        if (score_trial_crowned(_d, _p)) score_trial_draw_crown(_x - 18, _base - TRIAL_CROWN_DY);
        score_trial_draw_label(_p, 4, _base - 8, fa_left);
    }
}

// =============================================================================
// PRUEBA 3: COMER PIZZA DEL BASURERO (una porción por punto; los platos vacíos se apilan)
// =============================================================================

function score_trial_draw_pizza(_d) {
    var _lane  = score_trial_lane_w(_d);
    var _table = TRIAL_GROUND_Y - TRIAL_TABLE_H;        // la mesa: los platos se apilan desde aquí
    var _ph    = score_trial_unit(_d, _table, 2, 5);    // alto de un plato
    var _act   = score_trial_active(_d);
    var _f     = global.tv.frame;
    var _n     = array_length(_d.after);
    score_trial_draw_floor_goal(_d, _table - _d.goal * _ph);

    // 1) Los mapaches, detrás de la mesa (masticando mientras comen).
    for (var _p = 0; _p < _n; _p++) {
        var _x = score_trial_lane_x(_d, _p);
        if (_p == _act) score_trial_draw_spot(_x, _x - _lane / 2, _x + _lane / 2, TRIAL_GROUND_Y);
        var _eating = (_p == _act && frac(_d.shown[_p]) > 0);
        // Comiendo: el brazo sube y baja de la porción a la boca.
        show_draw_racoon(_p, _x - 6, TRIAL_GROUND_Y - (_eating ? (_f div 5) mod 2 : 0), 1, 0,
                         _eating ? (((_f div 8) mod 2 == 0) ? 20 : 60) : 270);
    }
    // 2) La mesa larga con mantel a cuadros rojos y blancos.
    draw_rectangle_colour(0, _table, TV_W, TRIAL_GROUND_Y, TRIAL_COL_TABLE, TRIAL_COL_TABLE, c_black, c_black, false);
    for (var _cx = 0; _cx < TV_W; _cx += 4) {
        var _col = ((_cx div 4) mod 2 == 0) ? c_red : c_white;
        draw_rectangle_colour(_cx, _table, _cx + 3, _table + 2, _col, _col, _col, _col, false);
    }
    // 3) Platos apilados, la porción que se está comiendo, coronas y nombres.
    for (var _p = 0; _p < _n; _p++) {
        var _x    = score_trial_lane_x(_d, _p);
        var _px   = _x + 7;
        var _v    = _d.shown[_p];
        var _full = floor(_v);
        var _k    = _v - _full;
        for (var _i = 0; _i < _full; _i++) score_trial_draw_plate(_px, _table - _ph * (_i + 0.5), _ph);
        var _top = _table - _ph * _full;
        if (_k > 0) {
            // Plato nuevo con la porción encima, que se achica a mordiscos (de a saltos, como bocados).
            score_trial_draw_plate(_px, _top - _ph / 2, _ph);
            var _s = 8 * (1 - floor(_k * 4) / 4);
            if (_s > 0) {
                var _by = _top - _ph - 1;
                draw_triangle_colour(_px + 4, _by, _px + 4, _by - _s, _px + 4 - _s * 1.3, _by - _s / 2,
                                     TRIAL_COL_CHEESE, TRIAL_COL_CHEESE, TRIAL_COL_CHEESE, false);
                draw_line_colour(_px + 4, _by, _px + 4, _by - _s, TRIAL_COL_CRUST, TRIAL_COL_CRUST);   // borde
                if (_s > 3) draw_circle_colour(_px + 1, _by - _s / 2, 1, c_red, c_red, false);         // pepperoni
            }
        }
        if (score_trial_crowned(_d, _p)) {
            score_trial_draw_crown(_x - 6, TRIAL_GROUND_Y - TRIAL_CROWN_DY);
            // El líder, lleno, eructa.
            if ((_f div 30) mod 3 == 0) tv_text(_x - 6, TRIAL_GROUND_Y - TRIAL_CROWN_DY - 18, "BURP!", TV_TEXT_SMALL, c_white, fa_center);
        }
        score_trial_draw_label(_p, _x, TRIAL_GROUND_Y + 2);
    }
}

/// @desc Un plato visto de costado (elipse blanca con borde gris), de _h px de alto, centrado en (_x, _y).
function score_trial_draw_plate(_x, _y, _h) {
    draw_ellipse_colour(_x - 6, _y - _h / 2, _x + 6, _y + _h / 2, c_white, c_ltgray, false);
    draw_ellipse_colour(_x - 6, _y - _h / 2, _x + 6, _y + _h / 2, c_gray, c_gray, true);
}

// =============================================================================
// PRUEBA 4: LANZAMIENTO DE ESCOBA (más puntos, más lejos; banderita de su color donde cae)
// =============================================================================

function score_trial_draw_broom(_d) {
    var _act = score_trial_active(_d);
    score_trial_draw_field_goal(_d);

    for (var _p = 0; _p < array_length(_d.after); _p++) {
        var _base = score_trial_row_y(_d, _p);
        // Línea de cal de la fila.
        draw_line_colour(TRIAL_TRACK_X0 - 4, _base, TRIAL_TRACK_X1 + 16, _base, TRIAL_COL_CHALK, TRIAL_COL_CHALK);
        if (_p == _act) score_trial_draw_spot(TV_W / 2, TRIAL_TRACK_X0 - 20, TRIAL_TRACK_X1 + 16, _base + 2);

        // ¿Va volando su escoba? Un solo tiro largo, de la marca anterior a la nueva.
        var _add = _d.after[_p] - _d.before[_p];
        var _u = (_p == _act && _add > 0) ? (_d.shown[_p] - _d.before[_p]) / _add : 0;
        var _flying = (_u > 0 && _u < 1);
        var _flag = (_p == _act && _u < 1) ? _d.before[_p] : _d.shown[_p];   // la bandera se mueve al caer
        if (_flag > 0) {
            var _fx = score_trial_track_x(_d, _flag);
            var _col = score_trial_colour(_p);
            draw_line_colour(_fx, _base, _fx, _base - 12, c_ltgray, c_ltgray);
            draw_triangle_colour(_fx, _base - 12, _fx + 7, _base - 10, _fx, _base - 8, _col, _col, _col, false);
        }
        score_trial_draw_shadow(TRIAL_TRACK_X0 - 16, _base);
        // El mapache en la largada; al tirar, "brazo arriba" (frame de salto) un momento.
        var _throw = (_flying && _u < 0.2);
        show_draw_racoon(_p, TRIAL_TRACK_X0 - 16, _base, 1, _throw ? 3 : 0, _throw ? 45 : 270);
        if (_flying) {
            // Vuelo en parábola desde la mano hasta la marca nueva; la escoba apunta hacia donde va.
            var _x0 = TRIAL_TRACK_X0 - 10;
            var _x1 = score_trial_track_x(_d, _d.after[_p]);
            var _bx = lerp(_x0, _x1, _u);
            var _by = lerp(_base - 14, _base - 2, _u) - sin(pi * _u) * TRIAL_BROOM_ARC;
            var _nu = min(1, _u + 0.03);
            var _ang = point_direction(_bx, _by, lerp(_x0, _x1, _nu), lerp(_base - 14, _base - 2, _nu) - sin(pi * _nu) * TRIAL_BROOM_ARC);
            score_trial_draw_broom_stick(_bx, _by, _ang);
        }
        if (score_trial_crowned(_d, _p)) score_trial_draw_crown(TRIAL_TRACK_X0 - 16, _base - TRIAL_CROWN_DY);
        score_trial_draw_label(_p, 4, _base - 8, fa_left);
    }
}

/// @desc Una escoba: (_x, _y) = la punta del palo, apuntando a _ang; las cerdas van atrás.
function score_trial_draw_broom_stick(_x, _y, _ang) {
    var _tx = _x - lengthdir_x(14, _ang);
    var _ty = _y - lengthdir_y(14, _ang);
    draw_line_width_colour(_x, _y, _tx, _ty, 1, TRIAL_COL_CRUST, TRIAL_COL_CRUST);
    var _ex = _tx - lengthdir_x(6, _ang);
    var _ey = _ty - lengthdir_y(6, _ang);
    draw_triangle_colour(_tx, _ty, _ex + lengthdir_x(3, _ang + 90), _ey + lengthdir_y(3, _ang + 90),
                         _ex + lengthdir_x(3, _ang - 90), _ey + lengthdir_y(3, _ang - 90),
                         TRIAL_COL_CHEESE, TRIAL_COL_CHEESE, TRIAL_COL_CHEESE, false);
}

// =============================================================================
// PRUEBA 5: TIRO AL CONTENEDOR (una bolsa encestada por punto; el tubo se llena hasta la meta)
// =============================================================================

function score_trial_draw_bins(_d) {
    var _lane = score_trial_lane_w(_d);
    var _unit = score_trial_unit(_d, TRIAL_GROUND_Y, 4, 8);   // diámetro de una bolsa
    var _act  = score_trial_active(_d);
    var _top  = TRIAL_TOP_Y - 4;                              // borde del contenedor
    var _w    = TRIAL_BIN_W / 2;
    score_trial_draw_floor_goal(_d, TRIAL_GROUND_Y - _d.goal * _unit);

    for (var _p = 0; _p < array_length(_d.after); _p++) {
        var _x  = score_trial_lane_x(_d, _p);
        var _cx = _x + 7;                                     // el contenedor, a la derecha del mapache
        if (_p == _act) score_trial_draw_spot(_x, _x - _lane / 2, _x + _lane / 2, TRIAL_GROUND_Y);

        // Contenedor de reciclaje transparente: se ven las bolsas adentro.
        draw_set_alpha(0.25);
        draw_rectangle_colour(_cx - _w, _top, _cx + _w, TRIAL_GROUND_Y, c_aqua, c_aqua, c_aqua, c_aqua, false);
        draw_set_alpha(1);
        var _v    = _d.shown[_p];
        var _full = floor(_v);
        var _k    = _v - _full;
        for (var _i = 0; _i < _full; _i++) {
            score_trial_draw_bag(_cx + ((_i mod 2 == 0) ? -1 : 1), TRIAL_GROUND_Y - _unit * (_i + 0.5), _unit / 2);
        }
        draw_rectangle_colour(_cx - _w, _top, _cx + _w, TRIAL_GROUND_Y, c_ltgray, c_ltgray, c_ltgray, c_ltgray, true);
        draw_rectangle_colour(_cx - _w - 1, _top - 2, _cx + _w + 1, _top, c_lime, c_lime, c_lime, c_lime, false);

        // Bolsa en el aire: curva alta desde la mano hasta su lugar en la pila (pasa por arriba del borde).
        if (_k > 0) {
            var _sx = _x - 4;
            var _sy = TRIAL_GROUND_Y - 18;
            var _ex = _cx;
            var _ey = TRIAL_GROUND_Y - _unit * (_full + 0.5);
            var _qx = (_sx + _ex) / 2;
            var _qy = _top - TRIAL_BAG_ARC;
            var _a = power(1 - _k, 2);
            var _b = 2 * (1 - _k) * _k;
            var _c = _k * _k;
            score_trial_draw_bag(_a * _sx + _b * _qx + _c * _ex, _a * _sy + _b * _qy + _c * _ey, _unit / 2);
        }
        var _throw = (_k > 0 && _k < 0.3);
        show_draw_racoon(_p, _x - 8, TRIAL_GROUND_Y, 1, _throw ? 3 : 0, _throw ? 60 : 270);
        if (score_trial_crowned(_d, _p)) score_trial_draw_crown(_x - 8, TRIAL_GROUND_Y - TRIAL_CROWN_DY);
        score_trial_draw_label(_p, _x, TRIAL_GROUND_Y + 2);
    }
}

/// @desc Una bolsa de basura (círculo verde oscuro con el nudo arriba), de radio _r.
function score_trial_draw_bag(_x, _y, _r) {
    draw_circle_colour(_x, _y, _r, TRIAL_COL_BAG, c_black, false);
    draw_rectangle_colour(_x - 1, _y - _r - 1, _x, _y - _r, TRIAL_COL_BAG, TRIAL_COL_BAG, TRIAL_COL_BAG, TRIAL_COL_BAG, false);
}

// =============================================================================
// PISOS (uno por prueba: ground en el catálogo). function(d, y0): dibujan desde y0 hasta abajo.
// =============================================================================

/// @desc Césped de cancha en perspectiva (torre, pizza).
function score_trial_ground_grass(_d, _y0) {
    tv_draw_lawn(_y0);
}

/// @desc Cancha de lanzamiento: césped en perspectiva (sin líneas que convergen: no se mezclan con las de
///       distancia) y líneas de distancia numeradas: se lee cuánto voló cada escoba.
function score_trial_ground_field(_d, _y0) {
    tv_draw_floor_perspective(_y0, TV_COL_GRASS, TV_COL_GRASS_LIGHT, -1);
    var _step = score_trial_track_x(_d, 1) - score_trial_track_x(_d, 0);   // px de un punto
    var _every = max(1, ceil(TRIAL_MARK_MIN_GAP / _step));   // con muchos puntos, un número cada tantos
    for (var _i = _every; _i <= _d.span; _i += _every) {
        var _x = score_trial_track_x(_d, _i);
        draw_line_colour(_x, _y0 + 2, _x, TRIAL_GROUND_Y, TRIAL_COL_CHALK, TRIAL_COL_CHALK);
        tv_text(_x, TRIAL_GROUND_Y + 1, string(_i), TV_TEXT_SMALL, TRIAL_COL_CHALK, fa_center);
    }
    draw_line_colour(TRIAL_TRACK_X0, _y0, TRIAL_TRACK_X0, TRIAL_GROUND_Y, c_white, c_white);   // línea de lanzamiento
}

/// @desc Estacionamiento del súper (carritos): asfalto en perspectiva con las líneas amarillas de los cajones
///       que se juntan al fondo, granito y el cordón pintado arriba.
function score_trial_ground_parking(_d, _y0) {
    tv_draw_floor_perspective(_y0, TRIAL_COL_TRACK, merge_colour(TRIAL_COL_TRACK, c_white, 0.06),
                              merge_colour(TRIAL_COL_PAINT, TRIAL_COL_TRACK, 0.35), TV_FLOOR_LINE_FAR * 2, TV_FLOOR_LINE_NEAR * 2);
    for (var _i = 0; _i < 60; _i++) {   // granito del asfalto (fijo: sale de un hash, no del azar)
        var _h = (_i * 7919) mod 997;
        draw_point_colour((_h * 13) mod TV_W, _y0 + 3 + (_h * 7) mod (TV_H - _y0), c_dkgray);
    }
    for (var _x = 0; _x < TV_W; _x += 8) {   // cordón pintado a franjas
        var _col = ((_x div 8) mod 2 == 0) ? TRIAL_COL_PAINT : c_black;
        draw_rectangle_colour(_x, _y0, _x + 7, _y0 + 2, _col, _col, _col, _col, false);
    }
    draw_line_colour(TRIAL_TRACK_X0, _y0 + 3, TRIAL_TRACK_X0, TRIAL_GROUND_Y + 2, c_white, c_white);   // largada
}

/// @desc Punto de reciclaje (contenedores): baldosas de concreto en perspectiva (filas que se ensanchan
///       hacia adelante y juntas que se juntan al fondo).
function score_trial_ground_concrete(_d, _y0) {
    var _joint = merge_colour(TRIAL_COL_CONCRETE, c_black, 0.35);
    tv_draw_floor_perspective(_y0, TRIAL_COL_CONCRETE, merge_colour(TRIAL_COL_CONCRETE, c_black, 0.1), _joint);
    draw_line_colour(0, _y0, TV_W, _y0, c_ltgray, c_ltgray);
}
