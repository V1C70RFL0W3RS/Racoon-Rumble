// Brazo izquierdo + un asiento por lugar + brazo derecho (spr_sofa: frames 0, 1, 2).
var _n = array_length(seats);
draw_sprite(sprite_index, 0, x, y);
for (var _i = 0; _i < _n; _i++) draw_sprite(sprite_index, 1, x + SOFA_PART_W * (_i + 1), y);
draw_sprite(sprite_index, 2, x + SOFA_PART_W * (_n + 1), y);
