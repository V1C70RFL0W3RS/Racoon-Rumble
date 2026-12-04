// Scribble busca su fuente de respaldo por nombre (asset_get_index): con "quitar recursos sin usar" activado,
// GameMaker la borraba al compilar y el juego no arrancaba. Nombrarla aquí la marca como usada.
global.scribble_keep_font = scribble_fallback_font;

/// @file scr_ui_draw
/// Funciones reutilizables para dibujar texto de UI en Draw GUI.
/// Todo texto de este juego pasa por acá — evita repetir
/// draw_set_font/draw_set_halign sueltos en cada objeto de UI.

/// @desc Escala de la interfaz (entera: las fuentes pixel siguen nítidas). En PC 1 × el "Tamaño de interfaz"
///       de Opciones. En el celular se mide en MILÍMETROS: el texto de cuerpo debe medir UI_BODY_TARGET_MM en la
///       pantalla, sea cual sea su densidad de píxeles (ver ui_scale_compute).
function ui_scale() {
    return ui_scale_compute(ui_dpi(), display_get_gui_height(), global.ui_font_h,
                            touch_is_mobile(), global.settings.ui_size);
}

/// @desc Cálculo de ui_scale, sin leer la pantalla (así se puede probar). _font_h = alto de "M" en fnt_body.
///       DPI raro (algunos emuladores devuelven 0) → respaldo: x1 cada UI_MOBILE_REF_H px de alto.
function ui_scale_compute(_dpi, _gui_h, _font_h, _mobile, _ui_size) {
    var _s = 1;
    if (_mobile) {
        // Celular: al medio paso más cercano (x1,5, x2,5...). Con floor, 1,9 quedaba en x1 y la letra salía la mitad
        // de lo que piden las guías. La fuente no tiene antialias: a x1,5 se sigue viendo nítida.
        _s = (_dpi >= UI_DPI_MIN && _dpi <= UI_DPI_MAX)
            ? UI_BODY_TARGET_MM * _dpi / 25.4 / _font_h
            : _gui_h / UI_MOBILE_REF_H;
        return max(1, round(_s * _ui_size * 2) / 2);
    } else {
        _s = max(1, floor(_gui_h / UI_PC_REF_H));   // PC: x2 desde 900 px de alto (antes quedaba chico en pantallas grandes)
    }
    return max(1, floor(_s * _ui_size));
}

/// @desc Rectángulo seguro de la GUI [x1, y1, x2, y2]: la pantalla menos el margen de Opciones › Pantalla
///       (lejos del notch y de la barra de gestos). Menús, HUD y botones táctiles se anclan aquí.
function ui_safe_rect() {
    var _w = display_get_gui_width();
    var _h = display_get_gui_height();
    var _m = round(global.settings.safe_margin * min(_w, _h));
    return [_m, _m, _w - _m, _h - _m];
}

/// @desc Dibuja una línea centrada horizontalmente, a una fracción de la
///       altura real de pantalla (0 = arriba, 1 = abajo). Restaura los
///       valores de dibujo por defecto al terminar.
function ui_draw_centered(_font, _text, _y_frac, _color = c_white) {
    draw_set_font(_font);
    draw_set_halign(fa_center);
    draw_set_color(_color);
    // Nunca más ancho que el área segura (con "Marco de tele" se salía del marco): se achica a medios pasos.
    var _safe = ui_safe_rect();
    var _s = ui_scale();
    var _tw = string_width(_text);
    if (_tw * _s > _safe[2] - _safe[0]) _s = ui_int_scale((_safe[2] - _safe[0]) / max(1, _tw));
    draw_text_transformed(display_get_gui_width() / 2, display_get_gui_height() * _y_frac, _text, _s, _s, 0);
    draw_set_color(c_white);
    draw_set_halign(fa_left);
}

/// @desc Título grande (cuenta regresiva, "GANADOR", nombres de pantalla).
function ui_draw_title(_text, _y_frac = 0.15, _color = c_white) {
    ui_draw_centered(fnt_title, _text, _y_frac, _color);
}

/// @desc Texto de cuerpo (instrucciones, una línea suelta de puntaje).
/// @desc Escala del texto para que _n líneas de _line_h px (a escala 1) y ancho máximo _max_w px quepan en _w × _h,
///       sin pasar de _max_scale.
function text_fit_scale(_max_w, _n, _line_h, _w, _h, _max_scale) {
    var _s = _max_scale;
    if (_max_w > 0) _s = min(_s, _w / _max_w);
    if (_n > 0 && _line_h > 0) _s = min(_s, _h / (_n * _line_h));
    return _s;
}

function ui_draw_body(_text, _y_frac, _color = c_white) {
    ui_draw_centered(fnt_body, _text, _y_frac, _color);
}

/// @desc Varias líneas de cuerpo, una debajo de otra, separadas por
///       _line_height px (interlineado fijo: no depende del tamaño de
///       pantalla, depende del tamaño de la fuente).
function ui_draw_body_list(_lines, _y_start_frac, _line_height = 24, _color = c_white) {
    draw_set_font(fnt_body);
    draw_set_halign(fa_center);
    draw_set_color(_color);

    var _cx = display_get_gui_width() / 2;
    var _y  = display_get_gui_height() * _y_start_frac;
    var _s  = ui_scale();

    for (var i = 0; i < array_length(_lines); i++) {
        draw_text_transformed(_cx, _y + i * _line_height * _s, _lines[i], _s, _s, 0);
    }

    draw_set_color(c_white);
    draw_set_halign(fa_left);
}


// =============================================================================
// DEPURACIÓN
// =============================================================================

/// @desc Dibuja un punto de depuración visible en el mundo: un cuadro de
///       (2 * DEBUG_DOT_HALF + 1) px. Un solo píxel casi no se ve a 320x180.
///       Es una primitiva: llamar FUERA del shader de color.
/// @param {Real}     _x
/// @param {Real}     _y
/// @param {Constant.Color} _col
function debug_draw_dot(_x, _y, _col) {
    draw_rectangle_color(_x - DEBUG_DOT_HALF, _y - DEBUG_DOT_HALF,
                         _x + DEBUG_DOT_HALF, _y + DEBUG_DOT_HALF, _col, _col, _col, _col, false);
}


/// @desc Coordenadas del mundo → GUI (la GUI va a tamaño real de pantalla, la vista no).
function world_to_gui_x(_x) {
    var _c = view_camera[0];
    var _r = tv_game_rect_gui();   // DECISIÓN: con el Marco de tele la partida se ve dentro de la pantalla de la tele
    return _r[0] + (_x - camera_get_view_x(_c)) * (_r[2] - _r[0]) / camera_get_view_width(_c);
}
function world_to_gui_y(_y) {
    var _c = view_camera[0];
    var _r = tv_game_rect_gui();
    return _r[1] + (_y - camera_get_view_y(_c)) * (_r[3] - _r[1]) / camera_get_view_height(_c);
}

/// @desc Subtítulo (GUI): texto centrado en _gx con su borde de ARRIBA en _gy, con salto de línea
///       a _max_w px y una caja oscura detrás. Para lo que se dice en la TV del lobby.
function ui_draw_subtitle(_text, _gx, _gy, _max_w) {
    draw_set_font(fnt_body);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    var _s  = ui_scale();
    var _mw = _max_w / _s;   // el ancho máximo se mide en px de pantalla
    var _lh = string_height("M");
    var _w  = min(string_width(_text), _mw) * _s;
    var _h  = string_height_ext(_text, _lh, _mw) * _s;
    draw_set_alpha(SUBTITLE_BG_ALPHA);
    draw_rectangle_colour(_gx - _w / 2 - 6, _gy - 2, _gx + _w / 2 + 6, _gy + _h + 2,
                          c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    draw_text_ext_transformed_colour(_gx, _gy, _text, _lh, _mw, _s, _s, 0, c_white, c_white, c_white, c_white, 1);
    draw_set_halign(fa_left);
}

/// @desc Fundido desde negro: la pantalla arranca negra y se aclara (lo dibuja obj_game_manager, Draw
///       GUI, arriba de todo). Para pasar de un show a la partida sin un corte seco.
function screen_fade_from_black() {
    if (net_is_host()) net_call(screen_fade_from_black, []);   // LAN: el cliente también (llega antes que la room)
    global.screen_fade = 1;
    global.screen_off = undefined;   // si la tele se estaba apagando (screen_turn_off), ya terminó
}

/// @desc Dibuja y avanza el fundido (llamar UNA vez por frame, en un Draw GUI que esté arriba de todo).
function screen_fade_draw() {
    if (!variable_global_exists("screen_fade") || global.screen_fade <= 0) return;
    // Como una tele que se prende: la imagen se abre desde una raya del medio (y se aclara).
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    var _k = 1 - global.screen_fade;                                // 0 = apagada, 1 = prendida
    var _open = clamp(_k / 0.6, 0, 1);
    var _band = _gh * _open * _open;
    var _y1 = (_gh - _band) / 2, _y2 = _y1 + _band;
    draw_rectangle_colour(0, 0, _gw, _y1, c_black, c_black, c_black, c_black, false);
    draw_rectangle_colour(0, _y2, _gw, _gh, c_black, c_black, c_black, c_black, false);
    if (_open < 1) draw_rectangle_colour(0, _y1 - 1, _gw, _y2 + 1, c_white, c_white, c_white, c_white, true);   // la raya
    draw_set_alpha(global.screen_fade * 0.6);
    draw_rectangle_colour(0, 0, _gw, _gh, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    global.screen_fade = max(0, global.screen_fade - SCREEN_FADE_SPEED);
}

/// @desc La tele se APAGA como una tele vieja: la imagen se aplasta a una raya, la raya se achica a un punto blanco y
///       el punto se apaga (snd_tv_off). Al terminar, _then() (p. ej. ir a la casa, que se prende con
///       screen_fade_from_black). LAN: el host la manda al cliente, que la ve igual y queda en negro hasta que llega la
///       room nueva (o SCREEN_OFF_HOLD_MS, por las dudas).
function screen_turn_off(_then = undefined) {
    if (net_is_host()) net_call(screen_turn_off, []);
    global.screen_off = { t: 0, then: _then, done_at: -1 };
    audio_play_sfx(snd_tv_off, 0, SFX_PRIORITY_HIGH, 1, false);
}

/// @desc ¿Se está apagando o prendiendo la pantalla? (la teletienda espera para entrar).
function screen_transition_busy() {
    return (global[$ "screen_off"] != undefined) || ((global[$ "screen_fade"] ?? 0) > 0);
}

/// @desc Dibuja y avanza el apagado (Draw GUI End de obj_game_manager: arriba de TODO, también de la teletienda).
function screen_off_draw() {
    var _o = global[$ "screen_off"];
    if (_o == undefined) return;
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    var _k = min(1, _o.t / SCREEN_OFF_FRAMES);
    var _lh = max(2, round(ui_scale() * 2));            // grosor de la raya
    var _h = _gh, _w = _gw, _white = 0;
    if (_k < 0.45) {                                     // la imagen se aplasta a una raya y se pone blanca
        var _e = power(_k / 0.45, 2);
        _h = lerp(_gh, _lh, _e);
        _white = _e;
    } else if (_k < 0.8) {                               // la raya se achica a un punto
        var _e = 1 - power(1 - (_k - 0.45) / 0.35, 3);
        _h = _lh;
        _w = lerp(_gw, _lh * 3, _e);
        _white = 1;
    } else {                                             // el punto se apaga
        _h = _lh; _w = _lh * 3;
        _white = 1 - (_k - 0.8) / 0.2;
    }
    var _x1 = (_gw - _w) / 2, _y1 = (_gh - _h) / 2, _x2 = _x1 + _w, _y2 = _y1 + _h;
    draw_rectangle_colour(-1, -1, _gw + 1, _y1, c_black, c_black, c_black, c_black, false);
    draw_rectangle_colour(-1, _y2, _gw + 1, _gh + 1, c_black, c_black, c_black, c_black, false);
    draw_rectangle_colour(-1, _y1, _x1, _y2, c_black, c_black, c_black, c_black, false);
    draw_rectangle_colour(_x2, _y1, _gw + 1, _y2, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(_k < 0.8 ? _white : 1);
    var _col = (_k < 0.8) ? c_white : merge_colour(c_black, c_white, max(0, _white));
    draw_rectangle_colour(_x1, _y1, _x2, _y2, _col, _col, _col, _col, false);
    draw_set_alpha(1);
    _o.t++;
    if (_k < 1) return;
    if (_o.then != undefined) { var _f = _o.then; _o.then = undefined; _f(); return; }   // (pone screen_off = undefined)
    if (_o.done_at < 0) _o.done_at = current_time;
    if (current_time - _o.done_at > SCREEN_OFF_HOLD_MS) global.screen_off = undefined;   // cliente: por si no llega nada
}

/// @desc Aviso corto centrado en _gx con su borde de abajo en _gy (GUI). P. ej. "Agarrar: usar".
function ui_draw_hint_at(_text, _gx, _gy) {
    draw_set_font(fnt_body);
    draw_set_halign(fa_center);
    draw_set_valign(fa_bottom);
    var _s = ui_scale();
    draw_text_transformed_colour(_gx + _s, _gy + _s, _text, _s, _s, 0, c_black, c_black, c_black, c_black, 1);
    draw_text_transformed_colour(_gx, _gy, _text, _s, _s, 0, MENU_COLOR, MENU_COLOR, MENU_COLOR, MENU_COLOR, 1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

/// @desc Arriba de todo (Draw GUI End de obj_game_manager): un aviso por cada jugador que se está esperando
///       (mando desconectado o conexión LAN cortada), en todas las pantallas (menú, casa, partida, shows, podio).
///       Es el mismo estado que el ícono sobre la cabeza (lobby_player_status).
function ui_draw_player_status() {
    var _list = global.match.players_joined;
    var _k = 0;
    for (var i = 0; i < array_length(_list); i++) {
        var _s = lobby_player_status(i);
        if (_s == PLAYER_STATUS.NONE) continue;
        var _p = _list[i];
        if (_s == PLAYER_STATUS.PAD_LOST && (_p[$ "left"] ?? false)) continue;   // se fue de la casa: no se lo espera
        var _text = "J" + string(i + 1) + " (" + global.player_palette[_p.color_index].name + "): "
                  + ((_s == PLAYER_STATUS.CONN_LOST) ? "se cortó la conexión, esperando que vuelva"
                                                     : "mando desconectado. Conectalo, o apretá A en otro mando");
        ui_draw_hint_at(_text, display_get_gui_width() / 2, display_get_gui_height() * (UI_STATUS_Y + _k * UI_STATUS_STEP));
        _k++;
    }
}


// =============================================================================
// LISTA DE OPCIONES (menú principal, buscar partida, atajos de prueba)
// Se elige con teclado (W/S o flechas + Enter/Espacio), con cualquier mando (cruceta + A) o
// TOCANDO una fila (celular / mouse). Los ítems son structs con al menos { label } (label puede ser
// una función que devuelve el texto, para filas que cambian); qué hacer al elegir lo decide quien la usa.
// =============================================================================

/// @desc Crea una lista. _top_frac: dónde empieza la primera fila (fracción del alto de pantalla).
function ui_list_create(_items, _top_frac = 0.35, _row_frac = UI_LIST_ROW_FRAC) {
    return { items: _items, cursor: 0, top: _top_frac, row: _row_frac };
}

/// @desc Fila _i de la lista: [y de arriba, alto] en la GUI.
function ui_list_row(_list, _i) {
    // Alta como para tocarla con el dedo, y nunca más baja que el texto (con la escala del celular).
    draw_set_font(fnt_body);
    var _h = max(UI_LIST_ROW_MIN, display_get_gui_height() * _list.row, string_height("M") * ui_scale() * 1.5);
    return [display_get_gui_height() * _list.top + _i * _h, _h];
}

/// @desc Texto de un ítem.
function ui_list_label(_item) {
    return is_method(_item.label) ? _item.label() : _item.label;
}

/// @desc ¿El dedo / mouse tocó este frame? Devuelve [x, y] en la GUI o undefined.
function ui_tap() {
    if (!device_mouse_check_button_pressed(0, mb_left)) return undefined;
    return [device_mouse_x_to_gui(0), device_mouse_y_to_gui(0)];
}

/// @desc Repetición al MANTENER una dirección (menús): actúa al apretar, espera MENU_REPEAT_DELAY y
///       después repite cada MENU_REPEAT_RATE. _r = { dir, timer } de quien navega; _code = la dirección
///       mantenida (0 = nada). Devuelve true en los frames en que hay que moverse.
function nav_repeat(_r, _code) {
    if (_code == 0) { _r.dir = 0; return false; }
    if (_code != _r.dir) { _r.dir = _code; _r.timer = MENU_REPEAT_DELAY; return true; }
    if (--_r.timer <= 0) { _r.timer = MENU_REPEAT_RATE; return true; }
    return false;
}

/// @desc Arriba (-1) / abajo (1) este frame, con teclado o cualquier mando (cruceta o stick).
///       Mantener repite. Llamar UNA vez por frame (lo hace ui_list_step).
function ui_nav_pressed() {
    static _rep = { dir: 0, timer: 0 };
    var _d = input_menu_dir_y();
    return nav_repeat(_rep, _d) ? _d : 0;
}

/// @desc Confirmar / volver en las pantallas de menú (ver scr_player_input).
function ui_confirm_pressed() { return input_menu_confirm_pressed(); }
function ui_back_pressed()    { return input_menu_back_pressed(); }

/// @desc Step de la lista: mueve el cursor y devuelve el índice elegido este frame, o -1. Si eligió
///       algo, quien la usa no debe leer más input este frame.
function ui_list_step(_list) {
    var _n = array_length(_list.items);
    if (_n == 0) return -1;
    _list.cursor = clamp(_list.cursor, 0, _n - 1);
    _list.cursor = (_list.cursor + ui_nav_pressed() + _n) mod _n;

    var _pick = ui_confirm_pressed() ? _list.cursor : -1;
    var _tap = ui_tap();
    if (_pick < 0 && _tap != undefined) {
        for (var i = 0; i < _n; i++) {
            var _r = ui_list_row(_list, i);
            if (_tap[1] >= _r[0] && _tap[1] < _r[0] + _r[1]) { _pick = i; break; }
        }
    }
    if (_pick >= 0) _list.cursor = _pick;
    return _pick;
}

/// @desc Dibuja la lista centrada (Draw GUI). La fila elegida va en MENU_COLOR con > <.
function ui_list_draw(_list) {
    draw_set_font(fnt_body);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    var _cx = display_get_gui_width() / 2;
    var _s  = ui_scale();
    for (var i = 0; i < array_length(_list.items); i++) {
        var _r = ui_list_row(_list, i);
        var _sel = (i == _list.cursor);
        var _col = _sel ? MENU_COLOR : c_ltgray;
        var _t = ui_list_label(_list.items[i]);
        draw_text_transformed_colour(_cx, _r[0] + _r[1] / 2, _sel ? "> " + _t + " <" : _t, _s, _s, 0, _col, _col, _col, _col, 1);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

/// @desc Botón de texto en una esquina de arriba (GUI), p. ej. "[ VOLVER ]". Devuelve su rectángulo
///       [x1, y1, x2, y2]; con ui_button_tapped se sabe si lo tocaron.
function ui_corner_button_rect(_right = false) {
    var _h = max(32 * ui_scale(), display_get_gui_height() * 0.06, touch_enabled() ? ui_touch_min_px() : 0);   // con dedo, tocable
    var _w = _h * (touch_enabled() ? 3 : 5);
    var _x = _right ? display_get_gui_width() - 12 - _w : 12;
    return [_x, 12, _x + _w, 12 + _h];
}
function ui_button_tapped(_rect) {
    var _tap = ui_tap();
    return _tap != undefined && point_in_rectangle(_tap[0], _tap[1], _rect[0], _rect[1], _rect[2], _rect[3]);
}
function ui_button_draw(_rect, _text) {
    draw_set_font(fnt_body);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    var _s = ui_scale();
    draw_text_transformed_colour((_rect[0] + _rect[2]) / 2, (_rect[1] + _rect[3]) / 2, _text, _s, _s, 0, MENU_COLOR, MENU_COLOR, MENU_COLOR, MENU_COLOR, 1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

// =============================================================================
// TEXTO CON EFECTOS (Scribble, JujuAdams, MIT: datafiles/scribble_license.txt)
// =============================================================================

/// @desc Texto con efectos de Scribble: los textos de los JSON pueden llevar marcas como [wave]...[/wave], [shake],
///       [rainbow], [pulse], [wobble], [jitter] o [blink]. Con sombra (como el resto de los textos del juego).
///       _w > 0: salto de línea a _w px. _reveal >= 0: solo esa cantidad de letras (máquina de escribir de los shows).
function text_fx_draw(_x, _y, _str, _font, _scale, _col, _halign = fa_left, _valign = fa_top, _w = -1, _reveal = -1,
                      _shadow_off = 1, _shadow_col = c_black) {
    var _e = scribble(_str, (_reveal >= 0) ? "rev" : undefined).starting_format(font_get_name(_font), c_white)
             .align(_halign, _valign).scale(_scale);
    if (_w > 0) _e.wrap(_w);   // Scribble mide el ancho ya con la escala
    if (_reveal >= 0) _e.reveal(_reveal);
    if (_shadow_off != 0) { _e.blend(_shadow_col, 1); _e.draw(_x + _shadow_off, _y + _shadow_off); }
    _e.blend(_col, 1);
    _e.draw(_x, _y);
}

/// @desc El texto sin las marcas de Scribble (para medir o mostrarlo en otro lado, p. ej. el subtítulo de la tele).
function text_fx_strip(_str) {
    var _out = "", _in = false;
    for (var i = 1; i <= string_length(_str); i++) {
        var _c = string_char_at(_str, i);
        if (_c == "[") _in = true;
        else if (_c == "]" && _in) _in = false;
        else if (!_in) _out += _c;
    }
    return _out;
}

/// @desc Texto chico centrado (una escala menos que el cuerpo), con sombra.
function ui_draw_small(_str, _y_frac, _col) {
    var _s = max(1, ui_scale() - 1);
    text_fx_draw(display_get_gui_width() / 2, display_get_gui_height() * _y_frac, _str, fnt_body, _s, _col, fa_center, fa_top, -1, -1, _s);
}

/// @desc Escala para letra pixelada: entera si es 1 o más (con medias escalas los píxeles quedan dispares y se ve borroso).
function ui_int_scale(_s) {
    if (_s >= 1 && touch_is_mobile()) return floor(_s * 2) / 2;   // celular: medios pasos (x1,5), como ui_scale
    return (_s >= 1) ? floor(_s) : _s;
}

/// @desc Rectángulo de un color (relleno o contorno). _r se ignora: el usuario prefirió las esquinas rectas.
function ui_rrect(_x1, _y1, _x2, _y2, _r, _col, _outline = false) {
    draw_rectangle_colour(_x1, _y1, _x2, _y2, _col, _col, _col, _col, _outline);
}

/// @desc DPI de la pantalla. Las capturas de prueba de celular (RR_SMOKE_PHONE) lo fingen para ver el tamaño real.
function ui_dpi() {
    var _d = global[$ "smoke_dpi"] ?? display_get_dpi_y();
    // Algunos Android devuelven un DPI "nominal" (96, 160...): con eso el alto de la pantalla en mm sale absurdo y
    // la letra queda diminuta. Si no tiene sentido para un celular acostado, se calcula con un alto típico.
    if (touch_is_mobile()) {
        var _h = display_get_gui_height();
        var _mm = (_d > 0) ? _h / _d * 25.4 : 0;
        if (_mm < 40 || _mm > 160) _d = _h / UI_PHONE_H_MM * 25.4;
    }
    return _d;
}

/// @desc Escala para bloques de texto que tienen que entrar en un panel: entera desde x2; entre x1 y x2 se permite
///       x1,5 (con la fuente sin antialias se sigue viendo nítida y en el celular la diferencia es grande).
function ui_text_scale(_s) {
    if (touch_is_mobile() && _s >= 1) return floor(_s * 2) / 2;   // celular: de a medio paso (x2,5, x3,5...)
    if (_s >= 2) return floor(_s);
    if (_s >= 1.5) return 1.5;
    return (_s >= 1) ? 1 : _s;
}
