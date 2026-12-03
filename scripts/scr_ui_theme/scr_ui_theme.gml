/// @file scr_ui_theme
/// ESTILO TCTV de los menús (plan_menus.md §6.5, M4). El fondo del menú es un PROGRAMA más del canal (scr_tv):
/// Trash City de noche (tv_program_menu) o los créditos (tv_program_credits). Así el logo TC15, EN VIVO, el zócalo
/// de noticias y el efecto de TV vieja salen gratis de scr_tv. Encima, en la GUI y a su tamaño real: el marco de la
/// tele (nine-slice), el título estilo logo y los botones del motor (scr_ui_menu).
/// También: los sonidos de la interfaz (ui_sfx) y el control remoto de la pausa.

// =============================================================================
// SONIDOS
// =============================================================================

/// @desc Sonido de la interfaz: "move", "confirm", "back", "error" o "remote". Solo en este equipo (no va por la red).
function ui_sfx(_key) {
    global.ui_sfx_last = _key;   // lo leen las autopruebas
    var _snd = undefined;
    switch (_key) {
        case "move":    _snd = snd_ui_move;    break;
        case "confirm": _snd = snd_ui_confirm; break;
        case "back":    _snd = snd_ui_back;    break;
        case "error":   _snd = snd_ui_error;   break;
        case "remote":  _snd = snd_ui_remote;  break;
    }
    audio_play_sfx(_snd, 0.03, SFX_PRIORITY_NORMAL, 1, false);
}

// =============================================================================
// DIBUJO GENÉRICO
// =============================================================================

/// @desc Dibuja un sprite como NINE-SLICE en _rect [x1, y1, x2, y2]: las esquinas a escala _s, los bordes y el centro
///       estirados. _b = borde en px del sprite. (Sin depender de la opción Nine Slice del IDE.)
function ui_draw_nine(_spr, _frame, _rect, _b, _s, _alpha = 1, _center = true) {
    var _sw = sprite_get_width(_spr), _sh = sprite_get_height(_spr);
    var _d = _b * _s;
    var _x = [_rect[0], _rect[0] + _d, _rect[2] - _d];
    var _y = [_rect[1], _rect[1] + _d, _rect[3] - _d];
    var _dw = [_d, max(0, _rect[2] - _rect[0] - 2 * _d), _d];
    var _dh = [_d, max(0, _rect[3] - _rect[1] - 2 * _d), _d];
    var _sx = [0, _b, _sw - _b];
    var _sy = [0, _b, _sh - _b];
    var _pw = [_b, _sw - 2 * _b, _b];
    var _ph = [_b, _sh - 2 * _b, _b];
    for (var j = 0; j < 3; j++) {
        for (var i = 0; i < 3; i++) {
            if (!_center && i == 1 && j == 1) continue;   // centro hueco: estirado x75 sangraba el borde (cuadraditos en las esquinas)
            draw_sprite_part_ext(_spr, _frame, _sx[i], _sy[j], _pw[i], _ph[j], _x[i], _y[j],
                                 _dw[i] / _pw[i], _dh[j] / _ph[j], c_white, _alpha);
        }
    }
}

/// @desc Rectángulo que ocupa una imagen de _w x _h dentro de _r sin deformarse (centrada; sobra = franjas).
function ui_tv_fit(_r, _w, _h) {
    var _s = min((_r[2] - _r[0]) / _w, (_r[3] - _r[1]) / _h);
    var _dw = _w * _s, _dh = _h * _s;
    var _x = _r[0] + ((_r[2] - _r[0]) - _dw) / 2;
    var _y = _r[1] + ((_r[3] - _r[1]) - _dh) / 2;
    return [_x, _y, _x + _dw, _y + _dh];
}

/// @desc Título estilo logo del canal: dorado con sombra roja, centrado a _y_frac del alto. En mayúsculas sin tildes
///       (tv_upper): fnt_title no trae las mayúsculas acentuadas (la É salía como é).
function ui_draw_logo(_text, _y_frac) {
    _text = tv_upper(_text);
    draw_set_font(fnt_title);
    draw_set_halign(fa_center);
    var _s = ui_scale();
    _s = max(1, min(_s, floor(display_get_gui_width() * UI_LOGO_MAX_W / max(1, string_width(_text)))));   // no choca con las plaquitas de los costados
    var _x = display_get_gui_width() / 2, _y = display_get_gui_height() * _y_frac;
    var _o = 3 * _s;
    text_fx_draw(_x, _y, "[wave]" + _text + "[/wave]", fnt_title, _s, TV_COL_GOLD, fa_center, fa_top, -1, -1, _o, UI_LOGO_SHADOW);   // ondea suave (Scribble)
    draw_set_halign(fa_left);
}

// =============================================================================
// LA TELE DEL MENÚ
// =============================================================================

/// @desc Fondo del menú (Draw GUI): la imagen del canal con _program dentro del marco de la tele, que ocupa toda
///       la pantalla. _dim = oscurecer la imagen (pantallas con mucho texto propio).
function menu_theme_draw(_program, _info = {}, _dim = false) {
    var _w = display_get_gui_width(), _h = display_get_gui_height();
    var _fs = max(1, floor(_h / UI_TV_FRAME_REF_H));
    var _b = UI_TV_FRAME_BORDER * _fs;
    draw_rectangle_colour(0, 0, _w, _h, c_black, c_black, c_black, c_black, false);
    tv_render(_program, _info);
    // La imagen llena justo el hueco del marco (sin franjas) y plana: el tubo curvo no coincidía con el marco recto.
    var _in = [_b, _b, _w - _b, _h - _b];
    var _r = ui_tv_fit(_in, TV_W, TV_H);
    // Casi 16:9 (PC): se estira apenas y llena el hueco. Celular ancho: franjas del color del marco.
    if ((_r[2] - _r[0]) / (_in[2] - _in[0]) > 0.92 && (_r[3] - _r[1]) / (_in[3] - _in[1]) > 0.92) _r = _in;
    else draw_rectangle_colour(_in[0], _in[1], _in[2], _in[3], UI_TV_FRAME_COL, UI_TV_FRAME_COL, UI_TV_FRAME_COL, UI_TV_FRAME_COL, false);
    tv_draw(_r[0], _r[1], _r[2] - _r[0], _r[3] - _r[1], TV_CRT_STRENGTH, c_black, 0);
    if (_dim) {
        draw_set_alpha(UI_TV_DIM_ALPHA);
        draw_rectangle_colour(_r[0], _r[1], _r[2], _r[3], c_black, c_black, c_black, c_black, false);
        draw_set_alpha(1);
    }
    ui_draw_nine(spr_menu_tv_frame, 0, [0, 0, _w, _h], UI_TV_FRAME_BORDER, _fs, 1, false);
    ui_tv_round_corners(_r[0], _r[1], _r[2], _r[3], UI_TV_SCREEN_R * _fs);
}

/// @desc Programa del canal: Trash City de noche (reflectores, ventanas que se prenden, un mapache que cruza).
function tv_program_menu(_info) {
    var _f = global.tv.frame;
    draw_sprite(spr_trashcity_sky, 0, 0, 0);
    // Reflectores: dos haces que van y vienen desde la ciudad.
    draw_set_alpha(UI_MENU_BEAM_ALPHA);
    for (var k = 0; k < 2; k++) {
        var _bx = (k == 0) ? 70 : 250;
        var _a = 90 + dsin(_f * 0.6 + k * 140) * 28;
        draw_triangle_colour(_bx, TV_H, _bx + lengthdir_x(240, _a - 5), TV_H + lengthdir_y(240, _a - 5),
                             _bx + lengthdir_x(240, _a + 5), TV_H + lengthdir_y(240, _a + 5),
                             c_white, UI_MENU_BEAM_COL, UI_MENU_BEAM_COL, false);
    }
    draw_set_alpha(1);
    draw_sprite(spr_trashcity_city, (_f div UI_MENU_WINDOWS_FRAMES) mod sprite_get_number(spr_trashcity_city), 0, TV_H);
    // Cada tanto un mapache cruza la calle corriendo (de un color distinto cada vez).
    var _t = _f mod UI_MENU_RACCOON_EVERY;
    var _rx = -16 + _t * UI_MENU_RACCOON_SPEED;
    if (_rx < TV_W + 16) {
        palette_apply(_f div UI_MENU_RACCOON_EVERY);
        draw_sprite(spr_player_run, 1 + (_f div 5) mod (sprite_get_number(spr_player_run) - 1), _rx, TV_H - 2);
        shader_reset();
    }
}

/// @desc Líneas de los créditos (textos de ui_es.json; los nombres del equipo en mayúsculas).
function menu_credits_lines() {
    var _c = global.ui_text[$ "credits"] ?? {};
    var _l = [text("credits.program"), "", "RACOON RUMBLE", "", text("credits.team")];
    var _names = _c[$ "names"] ?? [];
    for (var i = 0; i < array_length(_names); i++) array_push(_l, tv_upper(_names[i]));
    array_push(_l, "", text("credits.made_with"), "", text("credits.thanks"));
    return _l;
}

/// @desc Programa del canal: los créditos suben como el cierre de un programa, sobre Trash City oscurecida.
///       _info.start = frame del canal en que se abrió la pantalla.
function tv_program_credits(_info) {
    tv_program_menu(_info);
    draw_set_alpha(0.55);
    draw_rectangle_colour(0, 0, TV_W, TV_H, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    var _l = menu_credits_lines();
    var _total = array_length(_l) * UI_CREDITS_LINE_H + TV_H;
    var _y0 = TV_H - ((global.tv.frame - _info.start) * UI_CREDITS_SPEED) mod _total;
    for (var i = 0; i < array_length(_l); i++) {
        var _y = _y0 + i * UI_CREDITS_LINE_H;
        if (_y < -UI_CREDITS_LINE_H || _y > TV_H) continue;
        var _col = (_l[i] == text("credits.team") || _l[i] == text("credits.thanks")) ? TV_COL_GOLD : c_white;
        tv_text(TV_W / 2, _y, _l[i], TV_TEXT_SMALL, _col, fa_center);
    }
}

// =============================================================================
// CONTROL REMOTO DE LA PAUSA
// =============================================================================

/// @desc Dónde va el control remoto (pegado a la derecha del rectángulo seguro _safe) para que en su panel entren
///       _rows_h px de botones y la etiqueta más ancha (_label_w px). Puede salir por abajo de la pantalla (la mano lo
///       sostiene desde ahí), pero el panel nunca: la escala tiene un tope para que entre a lo alto y a lo ancho.
///       Devuelve { x, y, scale, area: [x1, y1, x2, y2] } (area = panel de los botones, en la GUI).
function pause_remote_layout(_w, _h, _rows_h, _label_w = 0, _safe = undefined) {
    _safe ??= [0, 0, _w, _h];
    var _sh = _safe[3] - _safe[1], _sw = _safe[2] - _safe[0];
    var _panel_w = PAUSE_REMOTE_PANEL_X2 - PAUSE_REMOTE_PANEL_X1;
    var _s = max(floor(_h * 0.75 / sprite_get_height(spr_pause_remote)),
                 ceil(_rows_h / PAUSE_REMOTE_PANEL_H), ceil((_label_w + PAUSE_REMOTE_LABEL_PAD) / _panel_w));
    var _s_max = max(1, min(floor(_sh * 0.92 / PAUSE_REMOTE_PANEL_H), floor(_sw * 0.5 / sprite_get_width(spr_pause_remote))));
    _s = clamp(_s, 1, _s_max);
    var _rw = sprite_get_width(spr_pause_remote) * _s;
    var _x = max(_safe[0], _safe[2] - round(_w * 0.04) - _rw);
    var _y = min(_safe[1] + round(_h * PAUSE_REMOTE_TOP), _safe[3] - PAUSE_REMOTE_PANEL_BOTTOM * _s);
    _y = max(_y, _safe[1] - PAUSE_REMOTE_PANEL_Y1 * _s);   // el panel (no el control entero) arranca dentro de la pantalla
    return { x: _x, y: _y, scale: _s,
             area: [_x + PAUSE_REMOTE_PANEL_X1 * _s, _y + PAUSE_REMOTE_PANEL_Y1 * _s,
                    _x + PAUSE_REMOTE_PANEL_X2 * _s, _y + PAUSE_REMOTE_PANEL_BOTTOM * _s] };
}

/// @desc Gira el punto (_x, _y) _deg grados alrededor de (_px, _py), antihorario como lo ve el jugador (y hacia abajo).
///       Con -_deg se deshace: así el puntero sabe qué botón tocó en un control dibujado inclinado.
function ui_rotate_point(_x, _y, _px, _py, _deg) {
    var _c = dcos(_deg), _s = dsin(_deg);
    var _dx = _x - _px, _dy = _y - _py;
    return [_px + _dx * _c + _dy * _s, _py - _dx * _s + _dy * _c];
}

/// @desc Matriz de mundo que hace lo mismo que ui_rotate_point (y además baja _ty px): para dibujar girado.
function ui_rotate_matrix(_px, _py, _deg, _ty = 0) {
    var _c = dcos(_deg), _s = dsin(_deg);
    return [_c, -_s, 0, 0,
            _s,  _c, 0, 0,
            0,   0,  1, 0,
            _px - _px * _c - _py * _s, _py + _px * _s - _py * _c + _ty, 0, 1];
}

// --- Animación del control remoto (un resorte): se balancea al mover el foco y se hunde al apretar ---
function pause_anim_create() {
    return { wobble: 0, vel: 0, press: 0, side: 1 };
}
function pause_anim_feedback(_a, _kind) {
    if (_kind == "confirm") { _a.press = 1; return; }
    _a.vel += PAUSE_WOBBLE_KICK * _a.side;   // de un lado y del otro, alternando
    _a.wobble += PAUSE_WOBBLE_KICK * _a.side;
    _a.side = -_a.side;
}
function pause_anim_step(_a) {
    _a.vel = (_a.vel - _a.wobble * PAUSE_WOBBLE_SPRING) * PAUSE_WOBBLE_DAMP;
    _a.wobble += _a.vel;
    _a.press = max(0, _a.press - PAUSE_PRESS_DECAY);
}

/// @desc Pose del control: inclinación (fija + balanceo), cuánto se hunde y alrededor de qué punto gira (el centro
///       del panel de botones).
function pause_remote_pose(_l, _anim) {
    var _a = _l.area;
    return { px: (_a[0] + _a[2]) / 2, py: (_a[1] + _a[3]) / 2,
             angle: PAUSE_TILT_DEG + _anim.wobble, ty: _anim.press * PAUSE_PRESS_PX * _l.scale };
}

/// @desc Dibuja el control remoto y la mano del mapache (del color de quien pausó; -1 = gris) con la matriz que ya
///       esté puesta. El antebrazo sigue hasta abajo de la pantalla (antes quedaba cortado).
function pause_remote_draw(_l, _color_index) {
    draw_sprite_ext(spr_pause_remote, 0, _l.x, _l.y, _l.scale, _l.scale, 0, c_white, 1);
    if (_color_index >= 0) palette_apply(_color_index);
    var _hx = _l.x - PAUSE_HAND_DX * _l.scale, _hy = _l.y + PAUSE_HAND_DY * _l.scale;
    draw_sprite_ext(spr_pause_hand, 0, _hx, _hy, _l.scale, _l.scale, 0, c_white, 1);
    // Antebrazo: las últimas filas de la mano, estiradas hasta bien abajo (también cubre la inclinación).
    var _sh = sprite_get_height(spr_pause_hand);
    var _ext = display_get_gui_height();
    draw_sprite_part_ext(spr_pause_hand, 0, 0, _sh - PAUSE_ARM_ROWS, sprite_get_width(spr_pause_hand), PAUSE_ARM_ROWS,
                         _hx, _hy + _sh * _l.scale, _l.scale, _ext / PAUSE_ARM_ROWS, c_white, 1);
    if (_color_index >= 0) shader_reset();
}

// =============================================================================
// MENÚ EN PANTALLA DE LA TELE (OSD): los submenús de la pausa aparecen sobre la imagen como cuando se cambia la
// configuración de un televisor con el control remoto (panel azul, barra de título, fila elegida resaltada).
// =============================================================================

/// @desc Dónde va el menú de la tele: a la izquierda (el control remoto queda a la derecha), dentro del margen seguro.
function ui_osd_area() {
    var _safe = ui_safe_rect();
    var _sw = _safe[2] - _safe[0], _sh = _safe[3] - _safe[1];
    var _x1 = _safe[0] + _sw * UI_OSD_X1, _x2 = _safe[0] + _sw * UI_OSD_X2;
    var _y = _safe[1] + _sh * UI_OSD_TOP;
    return [_x1, _y, _x2, _y];
}

/// @desc Dibuja una pantalla estilo "osd": se abre como un CRT (de una línea a todo el alto) y después muestra el
///       título, las filas y las ayudas.
function ui_osd_draw(_m, _s) {
    var _vis = ui_menu_visible(_s);
    var _rects = ui_menu_rects(_m, _s);
    if (array_length(_rects) == 0) return;
    var _sc = ui_scale();
    var _pad = round(ui_menu_row_h() * 0.35);
    var _th = ui_menu_row_h();   // alto de la barra del título
    var _last = _rects[array_length(_rects) - 1];
    var _x1 = _rects[0][0] - _pad, _x2 = _rects[0][2] + _pad;
    var _note = _s[$ "note"];   // una línea de texto arriba de las filas (p. ej. "Próximamente")
    var _note_txt = (_note != undefined) ? text(_note) : _s[$ "note_text"];
    if (_note_txt != undefined) _note = _note_txt;
    var _nh = (_note != undefined) ? ui_menu_row_h() : 0;
    var _y1 = _rects[0][1] - _pad - _th - _nh, _y2 = _last[3] + _pad;
    // Apertura: el panel crece desde su centro en UI_OSD_OPEN_MS (como el menú de un televisor viejo).
    var _t = clamp((current_time - (_s[$ "opened_at"] ?? 0)) / UI_OSD_OPEN_MS, 0, 1);
    var _cy = (_y1 + _y2) / 2;
    var _hh = max(1, (_y2 - _y1) / 2 * _t);
    draw_set_alpha(UI_OSD_ALPHA);
    draw_rectangle_colour(_x1, _cy - _hh, _x2, _cy + _hh, UI_OSD_BG, UI_OSD_BG, UI_OSD_BG, UI_OSD_BG, false);
    draw_set_alpha(1);
    var _b = max(1, _sc);
    draw_rectangle_colour(_x1, _cy - _hh, _x2, _cy + _hh, UI_OSD_EDGE, UI_OSD_EDGE, UI_OSD_EDGE, UI_OSD_EDGE, true);
    draw_rectangle_colour(_x1 + _b, _cy - _hh + _b, _x2 - _b, _cy + _hh - _b, UI_OSD_EDGE, UI_OSD_EDGE, UI_OSD_EDGE, UI_OSD_EDGE, true);
    if (_t < 1) return;
    // Barra del título.
    draw_rectangle_colour(_x1 + 2 * _b, _y1 + 2 * _b, _x2 - 2 * _b, _y1 + _th, UI_OSD_BAR, UI_OSD_BAR, UI_OSD_BAR, UI_OSD_BAR, false);
    draw_set_font(fnt_body);
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);
    var _title = tv_upper(text(_s.title));
    draw_text_transformed_colour(_x1 + _pad, _y1 + (_th + 2 * _b) / 2, _title, _sc, _sc, 0, c_white, c_white, c_white, c_white, 1);
    draw_set_halign(fa_right);
    draw_text_transformed_colour(_x2 - _pad, _y1 + (_th + 2 * _b) / 2, "TC15", _sc, _sc, 0, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, 1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    if (_note != undefined) {
        draw_set_valign(fa_middle);
        draw_text_transformed_colour(_x1 + _pad, _y1 + _th + _nh / 2, _note, _sc, _sc, 0,
                                     UI_OSD_TEXT, UI_OSD_TEXT, UI_OSD_TEXT, UI_OSD_TEXT, 0.8);
        draw_set_valign(fa_top);
    }
    for (var i = 0; i < array_length(_vis); i++) {
        var _it = _s.items[_vis[i]];
        _it.draw(_it, _rects[i], _vis[i] == _s.focus, _sc, "osd");
    }
    ui_draw_body(text("hint." + _m.device), UI_HINT_Y, c_ltgray);
}

/// @desc Una fila del menú de la tele: texto claro a la izquierda; la elegida con la franja resaltada y un ">".
function ui_osd_row(_rect, _focused, _label, _sc) {
    var _x1 = _rect[0], _y1 = _rect[1], _x2 = _rect[2], _y2 = _rect[3];
    var _pad = (_y2 - _y1) * 0.4;
    if (_focused) draw_rectangle_colour(_x1, _y1, _x2, _y2, UI_OSD_SEL, UI_OSD_SEL, UI_OSD_SEL, UI_OSD_SEL, false);
    var _col = _focused ? c_white : UI_OSD_TEXT;
    draw_set_font(fnt_body);
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);
    draw_text_transformed_colour(_x1 + _pad, (_y1 + _y2) / 2, (_focused ? "> " : "  ") + _label, _sc, _sc, 0, _col, _col, _col, _col, 1);
    draw_set_valign(fa_top);
}

/// @desc Pantalla de la tele con esquinas redondeadas: tapa cada esquina interior del marco con su color.
function ui_tv_round_corners(_x1, _y1, _x2, _y2, _rad) {
    var _col = UI_TV_FRAME_COL, _edge = make_colour_rgb(20, 16, 24);   // colores de spr_menu_tv_frame
    var _cs = [[_x1, _y1, 1, 1], [_x2, _y1, -1, 1], [_x1, _y2, 1, -1], [_x2, _y2, -1, -1]];
    var _steps = 12;
    for (var c = 0; c < 4; c++) {
        var _cx = _cs[c][0], _cy = _cs[c][1], _sx = _cs[c][2], _sy = _cs[c][3];
        var _ox = _cx + _sx * _rad, _oy = _cy + _sy * _rad;
        for (var i = 0; i < _steps; i++) {
            var _a1 = 90 * i / _steps, _a2 = 90 * (i + 1) / _steps;
            var _px1 = _ox - _sx * _rad * dcos(_a1), _py1 = _oy - _sy * _rad * dsin(_a1);
            var _px2 = _ox - _sx * _rad * dcos(_a2), _py2 = _oy - _sy * _rad * dsin(_a2);
            draw_triangle_colour(_cx, _cy, _px1, _py1, _px2, _py2, _col, _col, _col, false);
            draw_line_width_colour(_px1, _py1, _px2, _py2, 2, _edge, _edge);
        }
    }
}
