// El canal a pantalla completa (16:9, con franjas negras si la ventana no lo es) y las manitos de SKIP.
var _gw = display_get_gui_width();
var _gh = display_get_gui_height();
draw_rectangle_colour(0, 0, _gw, _gh, c_black, c_black, c_black, c_black, false);
var _r  = tv_screen_rect([0, 0, _gw, _gh]);   // en un celular 20:9 se estira un poco a lo ancho: sin franjas
var _w  = _r[2] - _r[0], _h = _r[3] - _r[1];
var _x0 = _r[0];
var _y0 = _r[1];
tv_render(show_runner_draw, runner);
tv_draw(_x0, _y0, _w, _h);

// Manitos con el cartel: pares desde la izquierda, impares desde la derecha, del color de cada uno.
var _s  = max(1, floor(_h / TV_H));                       // escala entera: pixel art nítido
var _sw = sprite_get_width(spr_skip_hand) * _s;
var _n  = array_length(global.match.players_joined);
for (var i = 0; i < _n; i++) {
    if (hand_pos[i] <= 0) continue;
    var _out  = 1 - power(1 - hand_pos[i], 3);            // sale rápido y frena
    var _left = (i mod 2 == 0);
    var _y    = _y0 + _h * SKIP_HAND_TOP + (i div 2) * SKIP_HAND_GAP * _s;
    var _x    = _left ? _x0 - _sw + _sw * _out : _x0 + _w - _sw * _out;
    // SALUDO: con el cartel arriba, cada toque más lo agita como quien saluda: mano y cartel giran de
    // lado a lado ALREDEDOR DE LA MUÑECA (donde la mano agarra el palo), sin subir ni bajar.
    var _k  = hand_shake[i] / SKIP_SHAKE_FRAMES;                       // se calma al terminar
    var _a  = dsin(hand_shake[i] * SKIP_SHAKE_SPEED) * SKIP_WAVE_ANGLE * _k;
    var _gl = _left ? SKIP_GRIP_X : sprite_get_width(spr_skip_hand) - 1 - SKIP_GRIP_X;   // muñeca (px del arte)
    var _px = _x + _gl * _s;                                           // muñeca en pantalla: el pivote
    var _py = _y + SKIP_ARM_Y * _s;
    // El cartel gira alrededor de SU origen (0,0): se ubica ese origen para que la muñeca quede quieta.
    // (Mismo convenio de giro que holdable_held_x: (ox, oy) → (ox·cos + oy·sin, −ox·sin + oy·cos).)
    var _ox = -_gl * _s;
    var _oy = -SKIP_ARM_Y * _s;
    draw_sprite_ext(spr_skip_hand, _left ? 0 : 1, _px + _ox * dcos(_a) + _oy * dsin(_a),
                    _py - _ox * dsin(_a) + _oy * dcos(_a), _s, _s, _a, c_white, 1);
    // La mano: el brazo REAL del mapache (spr_player_arm), con su color, agarrando el palo. Se dibuja
    // como en el juego (player_draw_arm): ángulo 0 mirando a la derecha; espejado (yscale -1, 180°).
    var _sx = (_left ? -PLAYER_ARM_LENGTH : PLAYER_ARM_LENGTH) * _s;   // hombro respecto de la muñeca
    palette_apply(global.match.players_joined[i].color_index);
    draw_sprite_ext(spr_player_arm, 0, _px + _sx * dcos(_a), _py - _sx * dsin(_a),
                    _s, _left ? _s : -_s, (_left ? 0 : 180) + _a, c_white, 1);
    palette_reset();
}

// Ayuda abajo: cuántos quieren saltar.
var _votes = 0;
for (var k = 0; k < _n; k++) if (skip_votes[k]) _votes++;
draw_set_font(fnt_body);
draw_set_halign(fa_right);
draw_set_valign(fa_bottom);
draw_text_colour(_gw - 12, _gh - 8, "Saltar: SKIP (" + string(_votes) + "/" + string(_n) + ")",
                 c_gray, c_gray, c_gray, c_gray, 0.8);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
