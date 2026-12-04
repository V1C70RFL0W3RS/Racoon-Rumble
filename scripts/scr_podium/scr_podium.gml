/// @file scr_podium
/// PODIO JUGABLE (rm_podium, plan §6.2 ajustado con el usuario): al terminar la partida, los jugadores
/// aparecen en el podio del estadio y se pueden mover. El campeón tiene el TROFEO en la mano (obj_trophy,
/// un agarrable más: se tira y lo pueden agarrar los demás).
///   - Cámara CERCA: la room mide lo mismo que la vista (320x180), como la imagen de la TV.
///   - 1.º al centro (escalón más alto), 2.º a la derecha, 3.º a la izquierda. Empatados, hombro con hombro.
///   - 4.º a 8.º: dentro de botes de basura a los costados (asoman la cabeza; pueden salir saltando).
///   - Profundidad: el estadio de la TV de fondo (1:1), cancha en perspectiva, escalones con volumen,
///     pancarta con el nombre del campeón entre dos postes (que marcan el borde de la zona jugable).
///   - Para terminar, el HOST aprieta Enter (Start): flash y foto → La Gaceta de Trash City (scr_gaceta) →
///     VOTACIÓN Revancha / Volver a la casa (mayoría; empate = decide el host).
/// Lo maneja obj_podium_controller. Las medidas de los escalones COINCIDEN con los tiles de colisión de
/// rm_podium (tiles de 16 px): si se cambia uno, cambiar el otro.

enum PODIUM_PHASE { PLAY, PHOTO, PAPER, VOTE, DONE }   // jugar → foto → periódico → votar
enum PODIUM_VOTE { NONE = -1, REMATCH = 0, HOME = 1 }

// =============================================================================
// MEDIDAS (coinciden con los tiles de rm_podium)
// =============================================================================

/// @desc Centro X del escalón de un puesto (1 centro, 2 derecha, 3 izquierda).
function podium_step_x(_place) {
    static _x = [160, 200, 120];
    return _x[_place - 1];
}

/// @desc Ancho del escalón (el del campeón es angosto: siempre está solo).
function podium_step_w(_place) {
    static _w = [32, 48, 48];
    return _w[_place - 1];
}

/// @desc Y del borde de arriba del escalón de un puesto (donde se paran).
function podium_step_top(_place) {
    static _y = [112, 128, 144];
    return _y[_place - 1];
}

/// @desc Color de la franja del escalón: oro, plata, bronce.
function podium_step_colour(_place) {
    static _c = [TV_COL_GOLD, c_silver, make_colour_rgb(190, 120, 70)];
    return _c[_place - 1];
}

/// @desc Centro X del bote de basura de un puesto (4.º a 8.º, a los costados del podio).
function podium_can_x(_place) {
    static _x = [84, 236, 62, 258, 40];
    return _x[clamp(_place - 4, 0, array_length(_x) - 1)];
}

// =============================================================================
// RANKING Y JUGADORES
// =============================================================================

/// @desc Posiciones finales: [{ player, place, score }], del campeón al último. Ranking "de competición":
///       empatados comparten puesto y el siguiente salta (1, 2, 2, 4). El campeón (global.match.winner)
///       va primero y solo, aunque haya empatado en puntos (ganó el desempate).
function match_final_ranking() {
    var _scores = global.match.scores;
    var _win    = global.match.winner;
    var _n      = array_length(_scores);
    var _order  = array_create(_n);
    for (var _i = 0; _i < _n; _i++) _order[_i] = _i;
    array_sort(_order, method({ s: _scores, w: _win }, function(_a, _b) {
        if (_a == w) return -1;
        if (_b == w) return 1;
        var _k = s[_b] - s[_a];
        return (_k != 0) ? _k : _a - _b;
    }));
    var _out = array_create(_n);
    for (var _i = 0; _i < _n; _i++) {
        var _p = _order[_i];
        var _place = _i + 1;
        if (_i >= 2 && _scores[_p] == _out[_i - 1].score) _place = _out[_i - 1].place;   // empate (no con el campeón)
        _out[_i] = { player: _p, place: _place, score: _scores[_p] };
    }
    return _out;
}

/// @desc Dónde aparece el de la posición _i del ranking: { x, y } (los pies).
function podium_spawn_pos(_rank, _i) {
    var _e = _rank[_i];
    if (_e.place > 3) return { x: podium_can_x(_e.place), y: PODIUM_FLOOR_Y };
    // Empatados en el mismo escalón: uno al lado del otro.
    var _index = 0;
    var _count = 0;
    for (var _k = 0; _k < array_length(_rank); _k++) {
        if (_rank[_k].place != _e.place) continue;
        if (_k < _i) _index++;
        _count++;
    }
    return { x: podium_step_x(_e.place) + (_index - (_count - 1) / 2) * PODIUM_SLOT, y: podium_step_top(_e.place) };
}

/// @desc Avisa si la room del podio no tiene su tamaño (el IDE le puede activar "heredar ajustes de la room"
///       y pasaría a medir como rm_level_template): todo el dibujo y los tiles suponen TV_W x TV_H.
function podium_check_room() {
    if (room_width != TV_W || room_height != TV_H) {
        show_debug_message("rm_podium mide " + string(room_width) + "x" + string(room_height) + " y debe medir "
                           + string(TV_W) + "x" + string(TV_H) + ": desmarcar 'Inherit Room Settings' en la room.");
    }
}

/// @desc Crea a todos los jugadores en su lugar del podio y le pone el trofeo en la mano al campeón.
/// @param {Array} _rank match_final_ranking().
function podium_spawn_players(_rank) {
    for (var _i = 0; _i < array_length(_rank); _i++) {
        var _pos = podium_spawn_pos(_rank, _i);
        var _pl = instance_create_layer(_pos.x, _pos.y - 1, "layer_players", obj_player, { player_index: _rank[_i].player });
        if (_rank[_i].place != 1) continue;
        var _tro = instance_create_layer(_pos.x, _pos.y - 16, "layer_items", obj_trophy);
        _tro.holder = _pl;       // en la mano desde el primer frame (como si lo hubiera agarrado)
        _pl.held_item = _tro;
    }
}

/// @desc ¿Los jugadores están congelados? (votando: sus controles eligen la opción). Lo mira obj_player.
function podium_locked() {
    return instance_exists(obj_podium_controller) && obj_podium_controller.phase != PODIUM_PHASE.PLAY;
}

// =============================================================================
// VOTACIÓN (Revancha / Volver a la casa)
// =============================================================================

/// @desc Un frame de la votación. Izquierda = REVANCHA, derecha = VOLVER A LA CASA (se puede cambiar).
///       Con todos votados corre una cuenta; al terminar, gana la mayoría (empate: lo que votó el host).
///       Ejecutar como obj_podium_controller. → PODIUM_VOTE ganador, o NONE si todavía no se decidió.
function podium_vote_update() {
    var _n = array_length(global.match.players_joined);
    var _all = true;
    for (var _p = 0; _p < _n; _p++) {
        var _mx = get_player_input(_p).move_x;
        if (_mx != 0 && _mx != vote_last_x[_p]) votes[_p] = (_mx < 0) ? PODIUM_VOTE.REMATCH : PODIUM_VOTE.HOME;
        vote_last_x[_p] = _mx;
        if (lobby_is_dummy(_p)) votes[_p] = votes[lobby_host_index()];   // relleno de los atajos: como el host
        if (votes[_p] == PODIUM_VOTE.NONE) _all = false;
    }
    if (!_all) { vote_timer = PODIUM_VOTE_FRAMES; return PODIUM_VOTE.NONE; }
    if (--vote_timer > 0) return PODIUM_VOTE.NONE;

    var _rematch = 0;
    for (var _p = 0; _p < _n; _p++) if (votes[_p] == PODIUM_VOTE.REMATCH) _rematch++;
    if (_rematch * 2 > _n) return PODIUM_VOTE.REMATCH;
    if (_rematch * 2 < _n) return PODIUM_VOTE.HOME;
    return votes[lobby_host_index()];   // empate: decide el host
}

/// @desc Cumple lo votado: revancha (otra partida, misma configuración) o volver a la casa de los fans.
function podium_vote_apply(_result) {
    if (_result == PODIUM_VOTE.REMATCH) {
        screen_fade_from_black();
        match_start();
    } else {
        // La tele del podio se apaga, la casa se prende y recién después entra la teletienda (pedido del usuario).
        screen_turn_off(function() {
            screen_fade_from_black();
            shop_after_match_begin();   // a la casa, con la teletienda encima (scr_shop_ui)
        });
    }
}

/// @desc Franja de la votación (Draw GUI), DEBAJO del periódico: las dos opciones y, debajo de cada una, las
///       fichas de color de los que la eligieron; abajo, la cuenta cuando ya votaron todos.
function podium_vote_draw() {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    draw_set_alpha(0.75);
    draw_rectangle_colour(0, _gh * PODIUM_VOTE_TOP, _gw, _gh * PODIUM_VOTE_BOTTOM, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    // Con el táctil, las flechas de los costados ya indican el lado (touch_draw_vote): sin < >.
    var _labels = touch_enabled() ? ["REVANCHA", "VOLVER A LA CASA"] : ["< REVANCHA", "VOLVER A LA CASA >"];
    var _n = array_length(global.match.players_joined);
    var _sc = max(0.4, _gh / 1350);
    for (var _o = 0; _o < 2; _o++) {
        var _cx = _gw * (_o == 0 ? 0.3 : 0.7);
        draw_set_font(fnt_title);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_text_transformed_colour(_cx, _gh * (PODIUM_VOTE_TOP + 0.045), _labels[_o], _sc, _sc, 0, c_white, c_white, c_white, c_white, 1);
        // La CABEZA del mapache de cada uno que votó esto (con su color y su gorro), en fila, saltando un
        // poquito; debajo, su número.
        var _who = [];
        for (var _p = 0; _p < _n; _p++) if (votes[_p] == _o) array_push(_who, _p);
        var _hs = max(1, floor(_gh * PODIUM_VOTE_HEAD / RACOON_HEAD_H));   // escala entera: nítido
        for (var _k = 0; _k < array_length(_who); _k++) {
            var _p = _who[_k];
            var _x = _cx + (_k - (array_length(_who) - 1) / 2) * (RACOON_HEAD_W + 4) * _hs;
            var _y = _gh * (PODIUM_VOTE_TOP + 0.1) - abs(dsin(global.tv.frame * 6 + _p * 50)) * _hs * 2;
            show_draw_racoon_head(_p, _x, _y, _hs);
            var _col = global.player_palette[global.match.players_joined[_p].color_index].mid;
            draw_set_font(fnt_body);
            draw_text_colour(_x, _gh * (PODIUM_VOTE_TOP + 0.1) + RACOON_HEAD_H / 2 * _hs + 10, "J" + string(_p + 1), _col, _col, _col, _col, 1);
        }
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _all = true;
    for (var _p = 0; _p < _n; _p++) if (votes[_p] == PODIUM_VOTE.NONE) _all = false;
    var _info_y = PODIUM_VOTE_BOTTOM - 0.035;
    if (_all) ui_draw_body("Decidido en " + string(ceil(vote_timer / room_speed)) + "...", _info_y, TV_COL_GOLD);
    else      ui_draw_body(touch_enabled() ? "Cada uno elige: tocá una opción (o izquierda/derecha). Empate: decide el host."
                                           : "Cada uno elige: izquierda o derecha. Empate: decide el host.", _info_y);
}

// =============================================================================
// DIBUJO (obj_podium_controller)
// =============================================================================

/// @desc Todo lo de atrás (Draw): el estadio de la TV a escala 1:1 con los carteles "CAMPEON" en la
///       tribuna, la cancha en perspectiva, los postes con la pancarta y los escalones con volumen.
function podium_draw_back() {
    var _f = global.tv.frame;
    tv_draw_stadium(_f);
    podium_draw_card_stunt(_f);
    podium_draw_field();
    podium_draw_banner(_f);
    podium_draw_shadow();
    for (var _s = 3; _s >= 1; _s--) podium_draw_step(_s);
}

/// @desc UNA sombra ovalada en el césped bajo todo el podio (de la punta del 3.º a la del 2.º): misma luz
///       para todos los escalones.
function podium_draw_shadow() {
    var _x0 = podium_step_x(3) - podium_step_w(3) / 2 - PODIUM_SHADOW_PAD;
    var _x1 = podium_step_x(2) + podium_step_w(2) / 2 + PODIUM_SHADOW_PAD;
    draw_set_alpha(0.4);
    draw_ellipse_colour(_x0, PODIUM_FLOOR_Y - 4, _x1, PODIUM_FLOOR_Y + 5, c_black, c_black, false);
    draw_set_alpha(1);
}

/// @desc El público de la primera fila levanta cartones blancos que forman "CAMPEON" (con el festejo, saltan).
function podium_draw_card_stunt(_f) {
    static _word = "CAMPEON";
    var _len = string_length(_word);
    var _y0 = TV_WALL_Y - 18;
    for (var _i = 0; _i < _len; _i++) {
        var _x = 160 + (_i - (_len - 1) / 2) * 15;
        var _jump = ((_f div 8 + _i) mod 4 == 0) ? 2 : 0;
        draw_rectangle_colour(_x - 6, _y0 - _jump, _x + 6, _y0 + 12 - _jump, c_white, c_white, c_ltgray, c_ltgray, false);
        draw_rectangle_colour(_x - 6, _y0 - _jump, _x + 6, _y0 + 12 - _jump, c_dkgray, c_dkgray, c_dkgray, c_dkgray, true);
        tv_text(_x + 1, _y0 + 2 - _jump, string_char_at(_word, _i + 1), TV_TEXT_SMALL, c_black, fa_center);
    }
}

/// @desc Cancha en PERSPECTIVA (la misma del estadio: tv_draw_lawn). La room mide lo mismo que la TV.
function podium_draw_field() {
    tv_draw_lawn(TV_WALL_Y + TV_WALL_H);
}

/// @desc Dos postes en los bordes de la zona jugable y, ATADA a ellos con anillas, la pancarta de tela con el
///       nombre del campeón: flamea con el viento (quieta en los postes, más al centro), franjas de su color
///       con filete dorado, banderines colgando y un trofeo a cada lado del nombre.
function podium_draw_banner(_f) {
    var _w   = global.match.winner;
    var _pl  = global.match.players_joined[_w];
    var _col = global.player_palette[_pl.color_index].mid;
    var _x0  = PODIUM_POLE_X;
    var _x1  = room_width - PODIUM_POLE_X;
    var _y0  = PODIUM_BANNER_Y;
    var _y1  = PODIUM_BANNER_Y + PODIUM_BANNER_H;
    var _pennants = [_col, TV_COL_GOLD, c_white];

    // Tela: tiras verticales con su ondulación (cero junto a los postes, máxima al centro).
    for (var _x = _x0; _x < _x1; _x += PODIUM_BANNER_SLICE) {
        var _o = podium_banner_wave(_x, _x0, _x1, _f);
        var _xe = min(_x + PODIUM_BANNER_SLICE, _x1);
        draw_rectangle_colour(_x, _y0 + _o, _xe, _y1 + _o, c_white, c_white, c_ltgray, c_ltgray, false);
        draw_rectangle_colour(_x, _y0 + _o, _xe, _y0 + 3 + _o, _col, _col, _col, _col, false);      // franja de arriba
        draw_rectangle_colour(_x, _y0 + 4 + _o, _xe, _y0 + 4 + _o, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, false);
        draw_rectangle_colour(_x, _y1 - 3 + _o, _xe, _y1 + _o, _col, _col, _col, _col, false);      // franja de abajo
        draw_rectangle_colour(_x, _y1 - 4 + _o, _xe, _y1 - 4 + _o, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, false);
    }
    // Banderines colgando del borde de abajo.
    var _k = 0;
    for (var _x = _x0 + 4; _x + PODIUM_PENNANT_W <= _x1 - 3; _x += PODIUM_PENNANT_W + 2) {
        var _o = podium_banner_wave(_x + PODIUM_PENNANT_W / 2, _x0, _x1, _f);
        var _c = _pennants[_k++ mod 3];
        draw_triangle_colour(_x, _y1 + _o, _x + PODIUM_PENNANT_W, _y1 + _o, _x + PODIUM_PENNANT_W / 2, _y1 + _o + 6, _c, _c, _c, false);
    }

    // Nombre (y apodo) con un trofeo a cada lado.
    var _name = tv_upper(player_display_name(_w));
    var _cy = podium_banner_wave(room_width / 2, _x0, _x1, _f);
    draw_set_font(fnt_title);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_text_transformed_colour(room_width / 2, _y0 + 7 + _cy, _name, TV_TEXT_BIG, TV_TEXT_BIG, 0, c_black, c_black, c_black, c_black, 1);
    var _nick = _pl[$ "nick"] ?? "";
    var _dark = merge_colour(_col, c_black, 0.3);
    if (_nick != "") draw_text_transformed_colour(room_width / 2, _y0 + 24 + _cy, tv_upper(_nick), TV_TEXT_SMALL,
                                                  TV_TEXT_SMALL, 0, _dark, _dark, _dark, _dark, 1);
    draw_set_halign(fa_left);
    var _half = tv_text_width(_name, TV_TEXT_BIG) / 2 + 12;
    draw_sprite(spr_trophy, 0, room_width / 2 - _half, _y0 + 15 + _cy);
    draw_sprite(spr_trophy, 0, room_width / 2 + _half, _y0 + 15 + _cy);

    // Postes POR DELANTE de la tela, con las anillas que la atan (arriba y abajo).
    var _ring = merge_colour(TV_COL_GOLD, c_black, 0.35);
    for (var _p = 0; _p < 2; _p++) {
        var _px = (_p == 0) ? _x0 : _x1;
        podium_draw_pole(_px, _y0 - PODIUM_POLE_ABOVE, _col, _f, (_p == 0) ? -1 : 1);
        var _ys = [_y0 + 2, _y1 - 2];
        for (var _r = 0; _r < 2; _r++) {
            draw_rectangle_colour(_px - 3, _ys[_r] - 1, _px + 3, _ys[_r] + 1, _ring, _ring, _ring, _ring, false);
            draw_point_colour(_px - 2, _ys[_r] - 1, TV_COL_GOLD);   // brillo de la anilla
        }
    }
}

/// @desc Un poste de la pancarta: caño metálico con volumen (brillo a la izquierda, sombra a la derecha),
///       collarines dorados, base pesada con tornillos apoyada en el piso, punta dorada y un banderín del
///       color del campeón que flamea hacia afuera (_side: -1 izquierda, 1 derecha).
function podium_draw_pole(_x, _top, _col, _f, _side) {
    var _metal = make_colour_rgb(150, 156, 168);
    var _light = make_colour_rgb(215, 220, 228);
    var _dark  = make_colour_rgb(80, 84, 96);
    var _gold  = TV_COL_GOLD;
    var _gdark = merge_colour(TV_COL_GOLD, c_black, 0.4);
    var _x0 = _x - PODIUM_POLE_W / 2;
    var _x1 = _x0 + PODIUM_POLE_W - 1;
    // Caño: tres tonos de izquierda a derecha (cilindro iluminado de costado).
    draw_rectangle_colour(_x0, _top, _x1, PODIUM_FLOOR_Y, _metal, _metal, _metal, _metal, false);
    draw_line_colour(_x0, _top, _x0, PODIUM_FLOOR_Y, _light, _light);
    draw_line_colour(_x1, _top, _x1, PODIUM_FLOOR_Y, _dark, _dark);
    // Collarines dorados (arriba, al medio y abajo).
    var _cy = [_top + 4, (_top + PODIUM_FLOOR_Y) / 2, PODIUM_FLOOR_Y - 10];
    for (var _i = 0; _i < 3; _i++) {
        draw_rectangle_colour(_x0 - 1, _cy[_i], _x1 + 1, _cy[_i] + 2, _gold, _gold, _gdark, _gdark, false);
    }
    // Base: pie de concreto con tornillos.
    var _base = make_colour_rgb(110, 110, 118);
    draw_rectangle_colour(_x - 6, PODIUM_FLOOR_Y - 5, _x + 6, PODIUM_FLOOR_Y, _base, _base, _dark, _dark, false);
    draw_rectangle_colour(_x - 7, PODIUM_FLOOR_Y - 1, _x + 7, PODIUM_FLOOR_Y, _dark, _dark, _dark, _dark, false);
    draw_point_colour(_x - 4, PODIUM_FLOOR_Y - 3, _light);
    draw_point_colour(_x + 4, PODIUM_FLOOR_Y - 3, _light);
    // Punta: bola dorada con brillo y una espiga.
    draw_line_colour(_x, _top - 9, _x, _top - 5, _gold, _gold);
    draw_circle_colour(_x, _top - 2, 3, _gold, _gdark, false);
    draw_point_colour(_x - 1, _top - 3, c_white);
    // Banderín del campeón, flameando hacia afuera.
    var _wv = round(dsin(_f * 6 + _side * 90) * 1.5);
    var _fy = _top + 6;
    draw_triangle_colour(_x + _side * 2, _fy, _x + _side * 2, _fy + 7, _x + _side * 12, _fy + 3 + _wv, _col, _col,
                         merge_colour(_col, c_black, 0.3), false);
}

/// @desc Cuánto sube o baja la tela de la pancarta en _x (flamea; quieta en los postes _x0 y _x1).
function podium_banner_wave(_x, _x0, _x1, _f) {
    var _env = sin(pi * clamp((_x - _x0) / (_x1 - _x0), 0, 1));
    return round(sin(_x * 0.07 - _f * 0.05) * PODIUM_BANNER_WAVE * _env);
}

/// @desc Un escalón con VOLUMEN: cara de arriba (vista desde un poco más arriba: los mapaches quedan
///       parados en su mitad), frente gris con la franja de su metal, "#N" y el trofeo en el del campeón.
function podium_draw_step(_place) {
    var _cx  = podium_step_x(_place);
    var _hw  = podium_step_w(_place) / 2;
    var _top = podium_step_top(_place);
    var _metal = podium_step_colour(_place);
    var _body  = make_colour_rgb(120, 126, 140);
    var _dark  = merge_colour(_body, c_black, 0.45);
    // Cara de arriba: un trapecio que se aleja (más angosto atrás).
    var _ft = _top + PODIUM_TOP_DEPTH;   // borde de adelante de la cara de arriba
    var _bt = _top - PODIUM_TOP_DEPTH;   // borde de atrás
    var _xl = _cx - _hw;          // bordes del frente: la cara de arriba usa LOS MISMOS (no sobresale)
    var _xr = _cx + _hw - 1;
    draw_triangle_colour(_xl + 2, _bt, _xr - 2, _bt, _xr, _ft, c_white, c_white, _metal, false);
    draw_triangle_colour(_xl + 2, _bt, _xr, _ft, _xl, _ft, c_white, _metal, _metal, false);
    // Frente: gris que se oscurece abajo, franja de su metal arriba y borde.
    draw_rectangle_colour(_cx - _hw, _ft, _cx + _hw - 1, PODIUM_FLOOR_Y, _body, _body, _dark, _dark, false);
    draw_rectangle_colour(_cx - _hw, _ft, _cx + _hw - 1, _ft + 2, _metal, _metal, _metal, _metal, false);
    draw_rectangle_colour(_cx - _hw, _ft, _cx + _hw - 1, PODIUM_FLOOR_Y, _dark, _dark, _dark, _dark, true);
    tv_text(_cx, _ft + 5, "#" + string(_place), TV_TEXT_SMALL, _metal, fa_center);
    if (_place == 1) draw_sprite(spr_trophy, 0, _cx, _ft + 22);
}

/// @desc Botes de basura de los puestos 4.º a 8.º, DELANTE de los jugadores (se llama en Draw End): el
///       mapache que está adentro solo asoma la cabeza. Cada bote lleva su número.
function podium_draw_cans(_rank) {
    var _body = make_colour_rgb(120, 126, 132);
    var _dark = merge_colour(_body, c_black, 0.45);
    for (var _i = 0; _i < array_length(_rank); _i++) {
        var _place = _rank[_i].place;
        if (_place <= 3) continue;
        var _cx = podium_can_x(_place);
        var _x0 = _cx - PODIUM_CAN_W / 2;
        var _x1 = _cx + PODIUM_CAN_W / 2;
        var _top = PODIUM_FLOOR_Y - PODIUM_CAN_H;
        draw_rectangle_colour(_x0, _top, _x1, PODIUM_FLOOR_Y, _body, _dark, _dark, _body, false);
        for (var _x = _x0 + 4; _x < _x1; _x += 5) draw_line_colour(_x, _top + 3, _x, PODIUM_FLOOR_Y - 1, _dark, _dark);
        draw_rectangle_colour(_x0 - 1, _top - 2, _x1 + 1, _top, c_ltgray, c_ltgray, c_gray, c_gray, false);
        tv_text(_cx + 1, _top + 3, string(_place), TV_TEXT_SMALL, c_white, fa_center);
    }
}

// =============================================================================
// CONFETI (sistema de partículas: cero instancias, lo dibuja GameMaker)
// =============================================================================

/// @desc Crea el confeti: papelitos de muchos colores (el del campeón dos veces: sale más) que caen suaves,
///       girando, desde arriba de toda la room. Cada color es un tipo con una PROBABILIDAD por frame
///       (stream negativo), así cae poco y parejo. Devuelve { system, types, emitters } para destruirlo.
///       OJO: un emisor tiene UN solo flujo (part_emitter_stream reemplaza el anterior): un emisor por color.
function podium_confetti_create(_colour) {
    var _ps = part_system_create();
    part_system_depth(_ps, PODIUM_CONFETTI_DEPTH);
    var _cols  = [_colour, _colour, TV_COL_GOLD, c_white, make_colour_rgb(230, 70, 70), make_colour_rgb(70, 140, 230),
                  make_colour_rgb(90, 200, 100), make_colour_rgb(240, 130, 200), make_colour_rgb(80, 210, 220),
                  make_colour_rgb(240, 150, 40), make_colour_rgb(170, 110, 230)];
    var _types = [];
    for (var _i = 0; _i < array_length(_cols); _i++) {
        var _pt = part_type_create();
        part_type_shape(_pt, pt_shape_square);
        part_type_size(_pt, 0.015, 0.03, 0, 0);
        part_type_colour1(_pt, _cols[_i]);
        part_type_alpha2(_pt, 1, 0.7);
        part_type_speed(_pt, 0.15, 0.35, 0, 0);
        part_type_direction(_pt, 255, 285, 0, 10);   // se mece de lado a lado al caer
        part_type_orientation(_pt, 0, 359, 4, 0, false);
        part_type_gravity(_pt, 0.003, 270);
        part_type_life(_pt, 400, 520);
        array_push(_types, _pt);
    }
    var _emitters = [];
    for (var _i = 0; _i < array_length(_types); _i++) {
        var _em = part_emitter_create(_ps);
        part_emitter_region(_ps, _em, 0, room_width, -10, -2, ps_shape_rectangle, ps_distr_linear);
        part_emitter_stream(_ps, _em, _types[_i], PODIUM_CONFETTI_STREAM);
        array_push(_emitters, _em);
    }
    return { system: _ps, types: _types, emitters: _emitters };
}

/// @desc Libera el confeti (Clean Up del controlador).
function podium_confetti_destroy(_c) {
    if (!is_struct(_c)) return;
    for (var _i = 0; _i < array_length(_c.emitters); _i++) part_emitter_destroy(_c.system, _c.emitters[_i]);
    for (var _i = 0; _i < array_length(_c.types); _i++) part_type_destroy(_c.types[_i]);
    part_system_destroy(_c.system);
}
