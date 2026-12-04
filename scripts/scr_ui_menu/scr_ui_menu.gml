/// @file scr_ui_menu
/// MOTOR DE MENÚS (ADR-008). Un menú es una PILA de pantallas; cada pantalla es un struct de datos
///   { id?, title, items, layout?, area?, tv?, tv_info?, on_close?, on_back?, refresh?, custom_step?, custom_draw?,
///     draw_extra?, on_feedback?, ptr_map?, items_draw?, style?, focus }
/// (style: "osd" = menú en pantalla de un televisor, scr_ui_theme; opened_at lo pone el motor al apilarla)
/// (on_feedback(kind) = se movió el foco / se confirmó / se volvió; ptr_map(x, y) = pasa el puntero al espacio de los
///  botones si la pantalla los dibuja transformados; items_draw: "owner" = los ítems los dibuja la pantalla)
/// (area = function() -> [x1, y1, x2, y1]: donde van los botones; tv / tv_info = programa del canal de fondo, scr_ui_theme)
/// y cada ítem es un componente de scr_ui_widgets (mismo contrato step/draw). Este motor es lo único que:
///   - lee el input de los menús (ui_menu_read_nav): teclado, mando, mouse y dedo mueven el MISMO foco;
///   - decide el layout: columna en PC, grilla de 2 en celular (o con los botones táctiles prendidos, F9);
///   - recuerda qué control se usó último, para mostrar las ayudas que correspondan.
/// Lo usan obj_menu_controller (menú principal) y, en M3, la pausa.

#macro UI_LOBBY_LEFT_TOP 0.46   // lobby: las placas de la izquierda no suben de acá (fracción del alto: logo y perfil)
#macro UI_LOBBY_LABEL 0.8       // lobby: lugar para el nombre debajo de cada redondo (en filas)
#macro UI_LOBBY_TOP_TOUCH 0.07  // lobby con táctil: los redondos arrancan más arriba (fracción del alto)
#macro UI_LOBBY_STEP_TIGHT 0.74 // lobby que no entra: distancia entre redondos respecto de la normal

/// @desc Un menú vacío (sin pantallas).
function ui_menu_create() {
    return {
        stack: [],
        device: touch_is_mobile() ? "touch" : "keyboard",   // último control usado (ayudas en pantalla)
        device_time: 0,
        rep_y: { dir: 0, timer: 0 },   // repetición al mantener (nav_repeat)
        rep_x: { dir: 0, timer: 0 },
        press_item: -1,                // ítem donde se apretó el mouse / dedo (se activa solo si se suelta ahí)
        hold_t: -1, hold_next: 0, hold_fired: false,   // mantener un ítem con hold_repeat (letras, Borrar)
        ptr_x: -1, ptr_y: -1,          // última posición del puntero (para saber si se movió)
        dialog_id: -1,                 // pedido de get_string_async en curso (p. ej. la IP a mano)
        owner: undefined,              // [device_type, device_index]: solo ese control maneja el menú (la pausa)
    };
}

/// @desc Agrega una pantalla arriba de la pila. Su foco arranca en el primer ítem visible.
function ui_menu_push(_m, _screen) {
    if (!variable_struct_exists(_screen, "focus")) _screen.focus = 0;
    _screen.opened_at = current_time;   // para animar la apertura (p. ej. el menú de la tele)
    global.ui_switch_at = current_time;  // cambio de canal entre pantallas (ui_menu_draw)
    _screen.focus = ui_menu_fix_focus(_screen, _screen.focus);
    array_push(_m.stack, _screen);
    _m.press_item = -1;
}

/// @desc Saca la pantalla de arriba (llama a su on_close). La de abajo conserva su foco.
function ui_menu_pop(_m) {
    if (array_length(_m.stack) == 0) return;
    var _s = array_pop(_m.stack);
    _m.press_item = -1;
    global.ui_switch_at = current_time;
    var _under = ui_menu_top(_m);
    if (_under != undefined) _under.opened_at = current_time;   // la de abajo vuelve a entrar
    if (variable_struct_exists(_s, "on_close")) _s.on_close();
}

/// @desc Cambia la pantalla de arriba por otra (la vieja se cierra).
function ui_menu_replace(_m, _screen) {
    ui_menu_pop(_m);
    ui_menu_push(_m, _screen);
}

/// @desc La pantalla de arriba, o undefined.
function ui_menu_top(_m) {
    var _n = array_length(_m.stack);
    return _n > 0 ? _m.stack[_n - 1] : undefined;
}

// =============================================================================
// ÍTEMS VISIBLES, FOCO Y LAYOUT
// =============================================================================

/// @desc Índices de los ítems visibles (los que no tienen visible() o la tienen en true).
function ui_menu_visible(_s) {
    var _out = [];
    for (var i = 0; i < array_length(_s.items); i++) {
        var _it = _s.items[i];
        if (ui_menu_is_corner_item(_it) && ui_menu_back_in_corner(_s)) continue;   // celular: va en la esquina
        if (!variable_struct_exists(_it, "visible") || _it.visible()) array_push(_out, i);
    }
    return _out;
}

/// @desc El foco nunca queda en un ítem invisible: si lo está, pasa al primer visible.
function ui_menu_fix_focus(_s, _focus) {
    var _vis = ui_menu_visible(_s);
    if (array_length(_vis) == 0) return 0;
    return array_contains(_vis, _focus) ? _focus : _vis[0];
}

/// @desc Layout de la pantalla (elegidos por el equipo): "plates" (por defecto: columna de placas con ícono, el menú de
///       PC), "lobby" (menú principal en el celular: JUGAR grande abajo a la derecha, el resto abajo a la izquierda y
///       los íconos redondos arriba a la derecha) o "column" (texto: el control remoto de la pausa, el menú de la tele).
///       layout puede ser un texto o una función que lo devuelve (p. ej. según haya táctil).
function ui_menu_layout(_s) {
    var _l = _s[$ "layout"];
    if (is_method(_l)) _l = _l();
    return _l ?? "plates";
}

/// @desc Posiciones de N botones en columna dentro de _area [x1, y1, x2, y2]. Sin input ni pantalla (así se prueba).
function ui_layout_compute(_n, _area, _row_h, _gap) {
    var _out = [];
    for (var i = 0; i < _n; i++) {
        var _y = _area[1] + i * (_row_h + _gap);
        array_push(_out, [_area[0], _y, _area[2], _y + _row_h]);
    }
    return _out;
}

/// @desc Lobby (menú principal en el celular): el ítem primary es un botón grande abajo a la derecha; los corner son
///       botones redondos (solo ícono) arriba a la derecha; el resto, placas abajo a la izquierda alineadas con el
///       botón grande. _area = [x1, y1, x2, y2] (todo el lugar disponible). _items = los ítems VISIBLES.
///       Si no entran (celular bajo), cada lado se achica por separado, sin bajar de _min_h (lo mínimo tocable):
///       a la derecha, redondos + nombre (_label_h) + JUGAR; a la izquierda, las placas desde _left_top (el logo).
function ui_layout_lobby(_items, _area, _row_h, _left_top = _area[1], _label_h = 0, _min_h = 0) {
    var _w = _area[2] - _area[0];
    var _m = round(_w * UI_LOBBY_MARGIN);
    var _y2 = _area[3] - _m;
    var _corners = 0, _nb = 0;   // redondos y placas
    for (var i = 0; i < array_length(_items); i++) {
        if (_items[i][$ "corner"] ?? false) _corners++;
        else if (!(_items[i][$ "primary"] ?? false)) _nb++;
    }
    // Alto de fila de cada lado: el pedido, o menos si no entra.
    var _floor = min(_row_h, ceil(_min_h / min(UI_LOBBY_ICON, UI_LOBBY_BTN_H)));
    var _rh_r = _row_h, _rh_l = _row_h;
    if (_corners > 0) {
        var _fit_r = floor((_y2 - _area[1] - _m - _label_h) / (UI_LOBBY_ICON + 0.3 + UI_LOBBY_PLAY_H));
        _rh_r = clamp(_fit_r, _floor, _row_h);
    }
    if (_nb > 0) {
        var _fit_l = floor((_y2 - _left_top) / (_nb * UI_LOBBY_BTN_H + (_nb - 1) * 0.3));
        _rh_l = clamp(_fit_l, _floor, _row_h);
    }
    var _pw = round(_w * UI_LOBBY_PLAY_W), _ph = round(_rh_r * UI_LOBBY_PLAY_H);
    var _bw = round(_w * UI_LOBBY_BTN_W);
    var _d = round(_rh_r * UI_LOBBY_ICON);
    // La distancia entre redondos no sigue al diámetro: el nombre de abajo tiene el mismo tamaño de letra. Si hubo que
    // achicar (celular), se juntan un poco para no pisar lo del centro de la pantalla.
    var _step = round(_row_h * UI_LOBBY_ICON) + round(_row_h * 0.3) * 2;
    if (_rh_r < _row_h) _step = max(round(_step * UI_LOBBY_STEP_TIGHT), _d + round(_rh_r * 0.3));
    var _out = [], _nc = 0;   // los redondos van de izquierda a derecha en el orden de los ítems, pegados a la derecha
    for (var i = 0; i < array_length(_items); i++) {
        var _it = _items[i];
        if (_it[$ "primary"] ?? false) {
            array_push(_out, [_area[2] - _m - _pw, _y2 - _ph, _area[2] - _m, _y2]);
        } else if (_it[$ "corner"] ?? false) {
            var _x2 = _area[2] - _m - (_corners - 1 - _nc) * _step;
            array_push(_out, [_x2 - _d, _area[1] + _m, _x2, _area[1] + _m + _d]);
            _nc++;
        } else {
            array_push(_out, undefined);   // se ubican después: apiladas, la última alineada abajo con JUGAR
        }
    }
    var _bh = round(_rh_l * UI_LOBBY_BTN_H);
    var _gl = round(_rh_l * 0.3);
    var _k = 0;
    for (var i = 0; i < array_length(_items); i++) {
        if (_out[i] != undefined) continue;
        var _yb = _y2 - (_nb - 1 - _k) * (_bh + _gl);
        _out[i] = [_area[0] + _m, _yb - _bh, _area[0] + _m + _bw, _yb];
        _k++;
    }
    return _out;
}

/// @desc Grilla: celdas de igual ancho en _cols columnas, de izquierda a derecha y de arriba a abajo; un ítem con
///       span ocupa varias (si no entra en la fila, pasa a la siguiente). _area = [x1, y1, x2, _] (solo arriba y
///       ancho). La navegación del motor anda sola (va por posición). La usan el teclado en pantalla y las grillas
///       de gorros y logros. _items = los ítems VISIBLES.
function ui_layout_grid(_items, _area, _cols, _row_h, _gap) {
    var _cw = (_area[2] - _area[0] - (_cols - 1) * _gap) / _cols;
    var _out = [];
    var _col = 0, _row = 0;
    for (var i = 0; i < array_length(_items); i++) {
        var _span = clamp(_items[i][$ "span"] ?? 1, 1, _cols);
        if (_col + _span > _cols) { _col = 0; _row++; }
        var _x = _area[0] + _col * (_cw + _gap);
        var _y = _area[1] + _row * (_row_h + _gap);
        array_push(_out, [_x, _y, _x + _span * _cw + (_span - 1) * _gap, _y + _row_h]);
        _col += _span;
        if (_col >= _cols) { _col = 0; _row++; }
    }
    return _out;
}

/// @desc La grilla, achicando las filas (hasta _min_h, lo mínimo tocable) si no entra antes de _bottom: un celular
///       bajo con filas de 10 mm. Separación = alto de fila × _gap_mult.
function ui_layout_grid_fit(_items, _area, _cols, _row_h, _gap_mult, _bottom, _min_h) {
    var _r = ui_layout_grid(_items, _area, _cols, _row_h, round(_row_h * _gap_mult));
    var _n = array_length(_r);
    var _used = (_n > 0) ? _r[_n - 1][3] - _area[1] : 0;
    var _avail = _bottom - _area[1];
    if (_used > _avail && _used > 0) {
        var _rh = max(_min_h, floor(_row_h * _avail / _used));
        _r = ui_layout_grid(_items, _area, _cols, _rh, round(_rh * _gap_mult));
        _n = array_length(_r);
        if (_n > 0 && _r[_n - 1][3] > _bottom) {   // ni así: filas más juntas
            var _rows = ceil(_n / max(1, _cols));
            var _g2 = max(1, round(_rh * UI_ROW_GAP_TIGHT));
            // con piso propio (teletienda: la cinta de abajo) entrar manda: lo justo para que se lea la letra
            _rh = max(round(global.ui_font_h * ui_scale() * 1.3), floor((_avail - (_rows - 1) * _g2) / max(1, _rows)));
            _r = ui_layout_grid(_items, _area, _cols, _rh, _g2);
        }
    }
    return _r;
}

/// @desc Placas (celular): una debajo de la otra a todo el ancho; la principal (primary) más alta; dos seguidas con
///       half comparten la fila (p. ej. Opciones y Créditos). _items = los ítems VISIBLES.
function ui_layout_plates(_items, _area, _row_h, _gap) {
    var _out = [];
    var _w = _area[2] - _area[0];
    var _hw = (_w - _gap) / 2;
    var _y = _area[1];
    var _n = array_length(_items);
    for (var i = 0; i < _n; i++) {
        var _it = _items[i];
        if ((_it[$ "half"] ?? false) && i + 1 < _n && (_items[i + 1][$ "half"] ?? false)) {
            array_push(_out, [_area[0], _y, _area[0] + _hw, _y + _row_h]);
            array_push(_out, [_area[2] - _hw, _y, _area[2], _y + _row_h]);
            i++;
            _y += _row_h + _gap;
        } else {
            var _h = (_it[$ "primary"] ?? false) ? round(_row_h * UI_PLATE_PRIMARY_MULT) : _row_h;
            array_push(_out, [_area[0], _y, _area[2], _y + _h]);
            _y += _h + _gap;
        }
    }
    return _out;
}

/// @desc Alto de un botón en la GUI: el texto × UI_ROW_TEXT_MULT y, con dedo, al menos UI_TOUCH_MIN_MM.
function ui_menu_row_h() {
    var _h = global.ui_font_h * ui_scale() * (touch_is_mobile() ? UI_ROW_TEXT_MULT_PHONE : UI_ROW_TEXT_MULT);   // celular: la letra ya es grande, la fila no tanto (mínimo 48 dp igual)
    var _dpi = ui_dpi();
    if (touch_enabled() && _dpi >= UI_DPI_MIN && _dpi <= UI_DPI_MAX) _h = max(_h, UI_TOUCH_MIN_MM * _dpi / 25.4);
    return round(_h);
}

/// @desc Rectángulos de los ítems VISIBLES de la pantalla _s (mismo orden que ui_menu_visible).
function ui_menu_rects(_m, _s) {
    var _plates = (ui_menu_layout(_s) == "plates");
    var _rh = ui_menu_row_h();
    var _area;
    var _safe = ui_safe_rect();
    if (variable_struct_exists(_s, "area")) {
        _area = _s.area();   // la pantalla decide dónde (p. ej. el panel del control remoto de la pausa)
    } else {
        var _sw = _safe[2] - _safe[0];
        var _w = _sw * (_plates ? UI_MENU_W_PLATES : UI_MENU_W_PC);
        var _x1 = _safe[0] + (_sw - _w) / 2;
        var _y1 = _safe[1] + (_safe[3] - _safe[1]) * (_plates ? UI_PLATES_TOP : UI_MENU_TOP);
        _area = [_x1, _y1, _x1 + _w, _y1];
    }
    var _vis = ui_menu_visible(_s);
    var _items = [];
    for (var i = 0; i < array_length(_vis); i++) array_push(_items, _s.items[_vis[i]]);
    if (ui_menu_layout(_s) == "grid") {
        var _bottom = is_method(_s[$ "bottom"]) ? _s.bottom() : _safe[1] + (_safe[3] - _safe[1]) * UI_PLATES_BOTTOM;   // pantalla con su propio piso (teletienda)
        return ui_layout_grid_fit(_items, _area, _s[$ "cols"] ?? 2, _rh, UI_ROW_GAP_MULT, _bottom, ui_touch_fit_px());
    }
    if (ui_menu_layout(_s) == "lobby") {
        var _sh = _safe[3] - _safe[1];
        var _top = touch_enabled() ? min(UI_LOBBY_TOP, UI_LOBBY_TOP_TOUCH) : UI_LOBBY_TOP;
        return ui_layout_lobby(_items, [_safe[0], _safe[1] + _sh * _top,
                                        _safe[2], _safe[1] + _sh * UI_PLATES_BOTTOM], _rh,
                               _safe[1] + _sh * UI_LOBBY_LEFT_TOP, _rh * UI_LOBBY_LABEL, ui_touch_min_px());
    }
    if (!_plates) {
        // Columna (menú de la tele, texto): si la lista es larga, las filas se achican para que entre en pantalla.
        // (El control remoto de la pausa calcula su propio lugar: no se toca.)
        var _n = array_length(_vis);
        // fit: una pantalla con su propia area que igual tiene que entrar (la ficha del perfil en el celular).
        if (_n > 0 && (!variable_struct_exists(_s, "area") || (_s[$ "style"] ?? "") == "osd" || (_s[$ "fit"] ?? false))) {
            var _gap = round(_rh * UI_ROW_GAP_MULT);
            var _avail = _safe[1] + (_safe[3] - _safe[1]) * (touch_enabled() ? UI_PLATES_BOTTOM : UI_MENU_BOTTOM_PC) - _area[1];   // en PC deja lugar a la descripción
            var _total = _n * _rh + (_n - 1) * _gap;
            var _min = round(global.ui_font_h * ui_scale() * 1.15);
            if (touch_enabled()) _min = max(_min, ui_touch_fit_px());
            if (_total > _avail) {
                _rh = max(_min, floor(_rh * _avail / _total));
                if (_n * _rh + (_n - 1) * round(_rh * UI_ROW_GAP_MULT) > _avail) {   // ni así: filas más juntas
                    var _g2 = max(1, round(_rh * UI_ROW_GAP_TIGHT));
                    // y si igual no entra, entrar manda (nunca se sale del marco de la tele): lo justo para la letra
                    _rh = max(min(_min, floor((_avail - (_n - 1) * _g2) / _n)), round(global.ui_font_h * ui_scale() * 1.3));
                    return ui_layout_compute(_n, _area, _rh, _g2);
                }
            }
        }
        return ui_layout_compute(_n, _area, _rh, round(_rh * UI_ROW_GAP_MULT));
    }

    var _r = ui_layout_plates(_items, _area, _rh, round(_rh * UI_ROW_GAP_MULT));
    // Si no entran (celular bajo, letra grande), se achican las filas hasta lo mínimo tocable.
    var _avail = _safe[1] + (_safe[3] - _safe[1]) * (touch_enabled() ? UI_PLATES_BOTTOM : UI_MENU_BOTTOM_PC) - _area[1];   // en PC deja lugar a la descripción
    var _used = (array_length(_r) > 0) ? _r[array_length(_r) - 1][3] - _area[1] : 0;
    if (_used > _avail && _used > 0) {
        var _rh2 = max(ui_touch_fit_px(), floor(_rh * _avail / _used));
        if (_used * _rh2 / _rh > _avail) _rh2 = max(round(global.ui_font_h * ui_scale() * 1.3), floor(_rh * _avail / _used));   // entrar manda
        _r = ui_layout_plates(_items, _area, _rh2, round(_rh2 * UI_ROW_GAP_MULT));
    }
    return _r;
}

/// @desc Lo mínimo que se puede tocar con comodidad, en px de la GUI (48 dp de Android; sin DPI válido, 30 px).
function ui_touch_min_px() {
    var _dpi = ui_dpi();
    return (_dpi >= UI_DPI_MIN && _dpi <= UI_DPI_MAX) ? round(48 * _dpi / 160) : 30;
}

/// @desc Alto que ocupan _n botones en columna (para que una pantalla reserve lugar, p. ej. el control remoto).
function ui_menu_rows_h(_n) {
    var _rh = ui_menu_row_h();
    return _n * _rh + max(0, _n - 1) * round(_rh * UI_ROW_GAP_MULT);
}

// =============================================================================
// INPUT
// =============================================================================

/// @desc Input de menú sin nada apretado (base de ui_menu_read_nav y de las autopruebas).
function ui_nav_empty() {
    return { menu: undefined, dy: 0, dx: 0, confirm: false, confirm_held: false, clicked: false, back: false, tab: 0,
             ptr_x: -1, ptr_y: -1, ptr_pressed: false, ptr_released: false, ptr_held: false, ptr_moved: false };
}

/// @desc El input de menú de ESTE frame. Único lugar del motor que lee teclado, mando, mouse y dedo.
///       Mantener una dirección repite (nav_repeat). También anota qué control se usó (ayudas).
function ui_menu_read_nav(_m) {
    var _n = ui_nav_empty();
    var _o = _m.owner;
    var _dy = input_menu_dir_y(_o);
    var _dx = input_menu_dir_x(_o);
    _n.dy = nav_repeat(_m.rep_y, _dy) ? _dy : 0;
    _n.dx = nav_repeat(_m.rep_x, _dx) ? _dx : 0;
    _n.confirm = input_menu_confirm_pressed(_o);
    _n.confirm_held = input_menu_confirm_held(_o);
    _n.back = input_menu_back_pressed(_o);
    _n.tab = input_menu_tab_pressed(_o);
    if (_o != undefined && _o[0] == "gamepad") return _n;   // con dueño de mando, el mouse/dedo no cuenta

    _n.ptr_x = device_mouse_x_to_gui(0);
    _n.ptr_y = device_mouse_y_to_gui(0);
    _n.ptr_pressed  = device_mouse_check_button_pressed(0, mb_left);
    _n.ptr_released = device_mouse_check_button_released(0, mb_left);
    _n.ptr_held     = device_mouse_check_button(0, mb_left);
    _n.ptr_moved    = (_n.ptr_x != _m.ptr_x || _n.ptr_y != _m.ptr_y);
    _m.ptr_x = _n.ptr_x;
    _m.ptr_y = _n.ptr_y;

    var _used = input_menu_device_used(_o);
    if (_n.ptr_pressed) _used = touch_enabled() ? "touch" : "keyboard";   // mouse cuenta como teclado/mouse
    if (_used != "") ui_menu_note_device(_m, _used);
    return _n;
}

/// @desc Anota el control usado. Prioridad táctil > teclado/mouse > mando: uno de menos prioridad solo toma las
///       ayudas si el otro no se usó en UI_DEVICE_DECAY_MS (así no parpadean al rozar el stick).
function ui_menu_note_device(_m, _dev) {
    static _pri = { touch: 3, keyboard: 2, gamepad: 1 };
    if (_dev == _m.device || _pri[$ _dev] >= _pri[$ _m.device] || current_time - _m.device_time > UI_DEVICE_DECAY_MS) {
        _m.device = _dev;
    }
    if (_dev == _m.device) _m.device_time = current_time;
}

// =============================================================================
// STEP Y DIBUJO
// =============================================================================

/// @desc Avanza el menú un frame con el input _nav (por defecto, el de verdad).
function ui_menu_step(_m, _nav = ui_menu_read_nav(_m)) {
    var _s = ui_menu_top(_m);
    if (_s == undefined) return;
    // DECISIÓN: el menú viaja en el input y las funciones de las pantallas lo reciben como argumento. Así no
    // dependen de a quién quedaron ligadas (una función miembro de un struct literal queda ligada al struct).
    _nav = variable_clone(_nav);
    _nav.menu = _m;
    if (variable_struct_exists(_s, "ptr_map")) {   // botones dibujados girados (la pausa): el puntero se gira al revés
        var _p = _s.ptr_map(_nav.ptr_x, _nav.ptr_y);
        _nav.ptr_x = _p[0];
        _nav.ptr_y = _p[1];
    }
    if (variable_struct_exists(_s, "refresh")) _s.refresh(_s);
    if (variable_struct_exists(_s, "custom_step") && _s.custom_step(_m, _nav)) return;
    var _cb = ui_menu_corner_back(_s);   // celular: Volver de la esquina
    if (_cb != undefined && ui_button_tapped(ui_menu_back_rect(_s))) { ui_sfx(_cb.label == "common.back" ? "back" : "select"); _cb.act(_m); return; }
    if (_nav.tab != 0 && variable_struct_exists(_s, "on_tab")) {   // Q/E o LB/RB: pestañas desde cualquier fila
        _s.on_tab(_m, _nav.tab);
        ui_menu_feedback(_s, "move");
        _nav.tab = 0;
    }

    var _vis = ui_menu_visible(_s);
    var _n = array_length(_vis);
    if (_n > 0) {
        _s.focus = ui_menu_fix_focus(_s, _s.focus);
        var _rects = ui_menu_rects(_m, _s);

        // Puntero (mouse o dedo): pasar por encima da el foco; se activa al SOLTAR sobre el mismo ítem.
        var _hit = -1;
        for (var i = 0; i < _n; i++) {
            var _r = _rects[i];
            if (point_in_rectangle(_nav.ptr_x, _nav.ptr_y, _r[0], _r[1], _r[2], _r[3])) { _hit = _vis[i]; break; }
        }
        if (_hit >= 0 && (_nav.ptr_moved || _nav.ptr_pressed) && _hit != _s.focus) { _s.focus = _hit; ui_menu_feedback(_s, "move"); }
        if (DEBUG_SHORTCUTS && (_nav.ptr_pressed || _nav.ptr_released)) {   // depuración: dónde cae cada clic (ventana Output)
            show_debug_message("MENU CLIC " + (_nav.ptr_pressed ? "apretar" : "soltar") + " en " + string(round(_nav.ptr_x)) + ","
                + string(round(_nav.ptr_y)) + " gui " + string(display_get_gui_width()) + "x" + string(display_get_gui_height())
                + " -> " + ((_hit >= 0) ? _s.items[_hit].label : "nada") + " (apretado: " + string(_m.press_item) + ")");
        }
        if (_nav.ptr_pressed) _m.press_item = _hit;
        // Mantener apretado un ítem con hold_repeat (las letras y Borrar del teclado): se repite como una tecla de
        // verdad. Con el dedo / mouse, si llegó a repetir, al soltar no vuelve a actuar.
        var _hi = _s.items[_s.focus];
        var _holding = (_hi[$ "hold_repeat"] ?? false) && is_method(_hi[$ "act"])
                    && ((_nav.confirm_held && _m.press_item < 0) || (_nav.ptr_held && _m.press_item == _s.focus));
        if (!_holding) _m.hold_t = -1;
        else if (_m.hold_t < 0) { _m.hold_t = current_time; _m.hold_next = current_time + UI_HOLD_REPEAT_DELAY; }
        else if (current_time >= _m.hold_next) {
            _m.hold_next = current_time + UI_HOLD_REPEAT_MS;
            _m.hold_fired = true;
            _hi.act(_m);
            ui_menu_feedback(_s, "move");
        }
        var _clicked = _nav.ptr_released && _hit >= 0 && _hit == _m.press_item && !_m.hold_fired;
        if (!_holding) _m.hold_fired = false;
        if (_nav.ptr_released) _m.press_item = -1;

        // Flechas, según dónde está cada botón en pantalla: arriba/abajo cambian de fila (dando la vuelta), y en una
        // fila de dos botones izquierda/derecha cambian de lado. Sirve igual para la columna y para las placas.
        var _pos = array_get_index(_vis, _s.focus);
        var _item = _s.items[_s.focus];
        var _dx_moves = _item.kind == "button" && ui_menu_side_target(_rects, _pos, 0) != _pos;
        if (_nav.dy != 0) {
            _pos = ui_menu_vertical_target(_rects, _pos, _nav.dy);
        } else if (_dx_moves && _nav.dx != 0) {
            _pos = ui_menu_side_target(_rects, _pos, _nav.dx);
        }
        if (_vis[_pos] != _s.focus) {
            _s.focus = _vis[_pos];
            ui_menu_feedback(_s, "move");
        } else {
            // El ítem con foco recibe el resto: confirmar, izquierda/derecha, arrastre.
            var _in = _nav;
            if (_clicked) {   // clic / toque: confirmar, y dónde fue (las pestañas eligen por posición)
                _in = ui_nav_empty(); _in.confirm = true; _in.clicked = true; _in.menu = _m;
                _in.ptr_x = _nav.ptr_x; _in.ptr_y = _nav.ptr_y;
            }
            // (la copia trae una copia del menú adentro: se le vuelve a poner el de verdad, si no Opciones / Créditos
            //  abrían su pantalla en la copia: estática pero sin cambiar de menú)
            else if (_dx_moves) { _in = variable_clone(_nav); _in.dx = 0; _in.menu = _m; }
            var _ri = array_get_index(_vis, _s.focus);
            if (_in.confirm) ui_menu_feedback(_s, "confirm");
            else if (_in.dx != 0) ui_menu_feedback(_s, "move");
            _item.step(_item, _in, _rects[_ri]);
            if (ui_menu_top(_m) != _s) return;   // la acción cambió de pantalla
        }
    }

    if (_nav.back) {
        if (variable_struct_exists(_s, "on_back")) _s.on_back(_m);
        else if (array_length(_m.stack) > 1) { ui_menu_feedback(_s, "back"); ui_menu_pop(_m); }
    }
}

/// @desc Filas de botones: los que se superponen en vertical son de la misma fila (aunque tengan distinta altura,
///       como JUGAR y las LAN en el lobby). Devuelve un array de filas (de arriba a abajo), cada una con las
///       posiciones de sus botones de izquierda a derecha.
function ui_menu_rows(_rects) {
    var _order = [];
    for (var i = 0; i < array_length(_rects); i++) array_push(_order, i);
    array_sort(_order, method({ r: _rects }, function(_a, _b) { return (r[_a][1] + r[_a][3]) - (r[_b][1] + r[_b][3]); }));
    var _rows = [];
    for (var k = 0; k < array_length(_order); k++) {
        var _i = _order[k], _placed = false;
        for (var j = 0; j < array_length(_rows) && !_placed; j++) {
            var _f = _rects[_rows[j][0]];
            if (_rects[_i][1] < _f[3] && _f[1] < _rects[_i][3]) { array_push(_rows[j], _i); _placed = true; }
        }
        if (!_placed) array_push(_rows, [_i]);
    }
    for (var j = 0; j < array_length(_rows); j++) {
        array_sort(_rows[j], method({ r: _rects }, function(_a, _b) { return r[_a][0] - r[_b][0]; }));
    }
    return _rows;
}

/// @desc Posiciones (en _rects) de los botones de la misma fila que _pos, de izquierda a derecha.
function ui_menu_row_of(_rects, _pos) {
    var _rows = ui_menu_rows(_rects);
    for (var j = 0; j < array_length(_rows); j++) if (array_contains(_rows[j], _pos)) return _rows[j];
    return [_pos];
}

/// @desc Botón más cercano hacia el costado _dx (-1 / 1) entre los que comparten altura con _pos (se superponen en
///       vertical). Con _dx = 0: ¿hay alguno a algún lado? (devuelve otro distinto de _pos si existe). Si no hay, _pos.
function ui_menu_side_target(_rects, _pos, _dx) {
    var _a = _rects[_pos];
    var _cx = (_a[0] + _a[2]) / 2;
    var _best = _pos, _bd = infinity;
    for (var i = 0; i < array_length(_rects); i++) {
        if (i == _pos) continue;
        var _b = _rects[i];
        if (!(_b[1] < _a[3] && _a[1] < _b[3])) continue;   // no comparten altura
        var _d = (_b[0] + _b[2]) / 2 - _cx;
        if (_dx != 0 && sign(_d) != _dx) continue;
        if (abs(_d) < _bd) { _bd = abs(_d); _best = i; }
    }
    return _best;
}

/// @desc Botón de la fila de arriba/abajo (_dy) más cercano en x al actual, dando la vuelta.
function ui_menu_vertical_target(_rects, _pos, _dy) {
    var _rows = ui_menu_rows(_rects);
    var _r = 0;
    for (var j = 0; j < array_length(_rows); j++) if (array_contains(_rows[j], _pos)) _r = j;
    var _target = _rows[(_r + _dy + array_length(_rows)) mod array_length(_rows)];
    var _cx = (_rects[_pos][0] + _rects[_pos][2]) / 2;
    var _best = _target[0], _bd = infinity;
    for (var k = 0; k < array_length(_target); k++) {
        var _i = _target[k];
        var _d = abs((_rects[_i][0] + _rects[_i][2]) / 2 - _cx);
        if (_d < _bd) { _bd = _d; _best = _i; }
    }
    return _best;
}

/// @desc Aviso de interfaz: suena y la pantalla se entera (p. ej. el control remoto de la pausa se mueve).
function ui_menu_feedback(_s, _kind) {
    ui_sfx(_kind);
    if (variable_struct_exists(_s, "on_feedback")) _s.on_feedback(_kind);
}

/// @desc Dibuja solo los ítems de la pantalla _s (los usa ui_menu_draw, o la pantalla si los dibuja ella).
function ui_menu_draw_items(_m, _s) {
    var _vis = ui_menu_visible(_s);
    var _rects = ui_menu_rects(_m, _s);
    var _sc = ui_scale();
    var _layout = ui_menu_layout(_s);
    var _style = _s[$ "style"] ?? ((_layout == "plates") ? "plate" : ((_layout == "lobby") ? "plate_lobby" : ""));
    var _held = device_mouse_check_button(0, mb_left);
    var _age = current_time - (_s[$ "opened_at"] ?? 0);
    for (var i = 0; i < array_length(_vis); i++) {
        var _it = _s.items[_vis[i]];
        var _st = (_layout == "lobby" && (_it[$ "corner"] ?? false)) ? "round" : _style;
        // Entrada escalonada: cada botón llega deslizándose un poquito después del anterior (solo se dibuja corrido).
        var _k = clamp((_age - i * UI_ENTER_STAGGER) / UI_ENTER_MS, 0, 1);
        var _dx = (1 - _k) * (1 - _k) * (_rects[i][3] - _rects[i][1]) * UI_ENTER_DX;
        var _r = [_rects[i][0] - _dx, _rects[i][1], _rects[i][2] - _dx, _rects[i][3]];
        _it.draw(_it, _r, _vis[i] == _s.focus, _sc, _st, _held && _vis[i] == _m.press_item);
    }
}

/// @desc Dibuja la pantalla de arriba (Draw GUI): título, ítems y ayudas del control en uso.
function ui_menu_draw(_m) {
    var _s = ui_menu_top(_m);
    if (_s == undefined) return;
    if (variable_struct_exists(_s, "custom_draw")) { _s.custom_draw(_m); return; }
    if ((_s[$ "style"] ?? "") == "osd") {
        ui_osd_draw(_m, _s);
        if (variable_struct_exists(_s, "draw_overlay")) _s.draw_overlay(_m);
        return;
    }

    var _title = is_method(_s.title) ? _s.title() : _s.title;
    if (_title != "") ui_draw_logo(text(_title), 0.15);
    ui_menu_draw_crumbs(_m);
    if ((_s[$ "items_draw"] ?? "") != "owner") {
        if (ui_menu_layout(_s) != "lobby") ui_menu_draw_panel(ui_menu_rects(_m, _s));
        ui_menu_draw_items(_m, _s);
    }
    ui_menu_draw_desc(_m, _s);
    // En el lobby táctil no hay ayuda: "tocá una opción" sobra y se encima con las noticias de la tele.
    if (!touch_enabled() && _m.device != "touch") ui_menu_draw_hint(text("hint." + _m.device), ui_menu_layout(_s) == "lobby", _s[$ "hint_right"] ?? false);
    if (variable_struct_exists(_s, "draw_extra")) _s.draw_extra(_m);   // lo propio de la pantalla, encima
    ui_menu_draw_corner_back(_s);
    if (variable_struct_exists(_s, "draw_overlay")) _s.draw_overlay(_m);   // encima de todo (p. ej. "presioná una tecla")
    ui_menu_draw_switch();
}

// =============================================================================
// LAVADO DE CARA: panel, migas, descripción, ayudas y cambio de canal
// =============================================================================

/// @desc Panel oscuro con borde dorado detrás de los botones (que la ciudad del fondo no tape el texto).
function ui_menu_draw_panel(_rects) {
    var _n = array_length(_rects);
    if (_n == 0) return;
    var _x1 = _rects[0][0], _y1 = _rects[0][1], _x2 = _rects[0][2], _y2 = _rects[0][3];
    for (var i = 1; i < _n; i++) {
        _x1 = min(_x1, _rects[i][0]); _y1 = min(_y1, _rects[i][1]);
        _x2 = max(_x2, _rects[i][2]); _y2 = max(_y2, _rects[i][3]);
    }
    ui_draw_panel(_x1, _y1, _x2, _y2);
}

/// @desc Panel del canal: fondo oscuro semitransparente, borde negro y filete dorado. _pad = margen alrededor.
function ui_draw_panel(_x1, _y1, _x2, _y2, _pad = -1) {
    if (_pad < 0) _pad = UI_PANEL_PAD * ui_scale();
    _x1 -= _pad; _y1 -= _pad; _x2 += _pad; _y2 += _pad;
    var _b = max(1, ui_scale()), _r = UI_PANEL_ROUND * ui_scale();
    draw_set_alpha(UI_PANEL_ALPHA);
    ui_rrect(_x1, _y1, _x2, _y2, _r, UI_PLATE_INK);
    draw_set_alpha(1);
    for (var i = 0; i < _b; i++) ui_rrect(_x1 - i, _y1 - i, _x2 + i, _y2 + i, _r + i, c_black, true);
    ui_rrect(_x1 + _b, _y1 + _b, _x2 - _b, _y2 - _b, max(1, _r - _b), TV_COL_GOLD, true);
}

/// @desc Dónde estás: los títulos de las pantallas de abajo ("OPCIONES ›"), chiquitos arriba del título.
function ui_menu_draw_crumbs(_m) {
    var _parts = [];
    for (var i = 0; i < array_length(_m.stack) - 1; i++) {
        var _t = _m.stack[i].title;
        _t = is_method(_t) ? _t() : _t;
        if (_t != "" && _t != "menu.title") array_push(_parts, tv_upper(text(_t)));
    }
    if (array_length(_parts) == 0) return;
    var _str = "";
    for (var i = 0; i < array_length(_parts); i++) _str += _parts[i] + "  >  ";
    ui_draw_body(_str, UI_CRUMBS_Y, c_ltgray);
}

/// @desc Una línea que explica la opción elegida (textos "desc.<etiqueta>" de ui_es.json; si no hay, nada).
function ui_menu_draw_desc(_m, _s) {
    if (_m.device == "touch" || touch_enabled()) return;   // celular: se toca, no hay "opción elegida"
    var _items = _s[$ "items"] ?? [];
    if (_s.focus < 0 || _s.focus >= array_length(_items)) return;
    var _lab = _items[_s.focus][$ "label"];
    if (!is_string(_lab)) return;
    var _key = "desc." + _lab;
    var _d = text(_key);
    if (_d == _key) return;
    var _gw = display_get_gui_width(), _gh = display_get_gui_height(), _sc = max(1, ui_scale() - 1);   // más chica que los botones
    draw_set_font(fnt_body);
    var _w = string_width(_d) * _sc, _h = string_height("M") * _sc;
    var _y = _gh * UI_DESC_Y;   // abajo, arriba del zócalo de noticias
    draw_set_alpha(0.75);
    ui_rrect(_gw / 2 - _w / 2 - 10 * _sc, _y - _h * 0.3, _gw / 2 + _w / 2 + 10 * _sc, _y + _h * 1.3, _h * 0.5, c_black);
    draw_set_alpha(1);
    text_fx_draw(_gw / 2, _y, _d, fnt_body, _sc, c_white, fa_center, fa_top, -1, -1, _sc);
}

/// @desc Ayuda de teclas abajo a la izquierda, una por renglón (en la casa, abajo al centro como antes).
function ui_menu_draw_hint(_str, _lobby = false, _right = false) {
    if (_lobby) { ui_draw_body(_str, UI_HINT_Y, c_ltgray); return; }
    if (_right) {   // pantallas con paneles a los dos lados (la ficha): un renglón chico abajo, entre los paneles y el zócalo
        var _gw = display_get_gui_width(), _gh2 = display_get_gui_height(), _s2 = max(1, ui_scale() - 1);
        draw_set_font(fnt_body);
        var _w2 = string_width(_str) * _s2, _h2 = string_height("M") * _s2, _y2b = _gh2 * UI_HINT_LINE_Y;
        draw_set_alpha(0.6);
        draw_rectangle_colour(_gw / 2 - _w2 / 2 - 6 * _s2, _y2b, _gw / 2 + _w2 / 2 + 6 * _s2, _y2b + _h2, c_black, c_black, c_black, c_black, false);
        draw_set_alpha(1);
        draw_set_halign(fa_center);
        draw_set_valign(fa_top);
        draw_text_transformed_colour(floor(_gw / 2), floor(_y2b), _str, _s2, _s2, 0, c_ltgray, c_ltgray, c_ltgray, c_ltgray, 1);
        draw_set_halign(fa_left);
        return;
    }
    var _lines = string_split(_str, "   ", true);
    var _safe = ui_safe_rect(), _gh = display_get_gui_height(), _sc = ui_scale();
    draw_set_font(fnt_body);
    var _lh = string_height("M") * _sc, _w = 0, _pad = 4 * _sc;
    for (var i = 0; i < array_length(_lines); i++) _w = max(_w, string_width(string_trim(_lines[i])) * _sc);
    var _x1 = _safe[0] + (_safe[2] - _safe[0]) * UI_HINT_X_MARGIN;
    if (_right) _x1 = _safe[2] - (_safe[2] - _safe[0]) * UI_HINT_X_MARGIN - _w - _pad * 2;   // pantallas con panel a la izquierda (ficha)
    var _y2 = _gh * UI_HINT_BOTTOM_Y, _y1 = _y2 - _lh * array_length(_lines) - _pad * 2;
    draw_set_alpha(0.6);
    ui_rrect(_x1, _y1, _x1 + _w + _pad * 2, _y2, UI_PANEL_ROUND * ui_scale(), c_black);
    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    for (var i = 0; i < array_length(_lines); i++) {
        var _t = string_trim(_lines[i]);
        draw_text_transformed_colour(_x1 + _pad + _sc, _y1 + _pad + i * _lh + _sc, _t, _sc, _sc, 0, c_black, c_black, c_black, c_black, 1);
        draw_text_transformed_colour(_x1 + _pad, _y1 + _pad + i * _lh, _t, _sc, _sc, 0, c_ltgray, c_ltgray, c_ltgray, c_ltgray, 1);
    }
}

/// @desc Cambio de canal al pasar de una pantalla a otra: un instante de estática y una raya que baja.
function ui_menu_draw_switch() {
    var _t = current_time - (global[$ "ui_switch_at"] ?? -100000);
    if (_t >= UI_SWITCH_MS) return;
    var _k = 1 - _t / UI_SWITCH_MS;
    // DECISIÓN: la estática va en la PANTALLA de la tele, nunca sobre su marco: la de la partida (pausa con "Marco
    // de tele"), la del menú, o toda la pantalla si no hay tele.
    var _r = tv_frame_gameplay() ? tv_game_rect_gui()
           : ((room == rm_menu) ? menu_theme_screen_rect() : [0, 0, display_get_gui_width(), display_get_gui_height()]);
    var _gh = _r[3] - _r[1];
    shop_draw_static(_r[0], _r[1], _r[2], _r[3], _k * 0.35);
    var _y = _r[1] + _gh * (_t / UI_SWITCH_MS);
    draw_set_alpha(0.25 * _k);
    draw_rectangle_colour(_r[0], _y, _r[2], _y + _gh * 0.04, c_white, c_white, c_white, c_white, false);
    draw_set_alpha(1);
}

/// @desc Lo menos que se achica un botón para que una lista larga entre en el celular (40 dp, ~6,4 mm: se sigue
///       tocando bien). Sin DPI válido, 26 px.
function ui_touch_fit_px() {
    var _dpi = ui_dpi();
    return (_dpi >= UI_DPI_MIN && _dpi <= UI_DPI_MAX) ? round(UI_TOUCH_FIT_DP * _dpi / 160) : 26;
}

// =============================================================================
// CELULAR: "Volver" en la esquina de arriba a la izquierda (como en Android e iPhone), no como una fila más.
// Así cada lista tiene una fila menos (entra con botones más grandes) y Volver está siempre en el mismo lugar.
// =============================================================================

/// @desc ¿El Volver de esta pantalla va en la esquina? Solo con táctil, y no en el lobby ni en el control remoto.
function ui_menu_back_in_corner(_s) {
    return touch_enabled() && (_s[$ "style"] ?? "") != "osd" && ui_menu_layout(_s) != "lobby";
}

/// @desc ¿El ítem va en la esquina en el celular? Volver, o uno marcado con back_corner (p. ej. LISTO de la teletienda,
///       que en el celular no entraba abajo).
function ui_menu_is_corner_item(_it) {
    return _it[$ "label"] == "common.back" || (_it[$ "back_corner"] ?? false);
}

/// @desc Dibuja el botón de la esquina (si la pantalla lo tiene): Volver con su flecha, o el ítem marcado.
function ui_menu_draw_corner_back(_s) {
    var _cb = ui_menu_corner_back(_s);
    if (_cb == undefined) return;
    var _back = _cb.label == "common.back";
    ui_draw_plate(ui_menu_back_rect(_s), false, text(_cb.label), ui_scale(), false, _back ? { icon: UI_ICON.BACK } : _cb);
}

/// @desc El botón Volver de la pantalla (si va en la esquina), o undefined.
function ui_menu_corner_back(_s) {
    if (!ui_menu_back_in_corner(_s)) return undefined;
    for (var i = 0; i < array_length(_s.items); i++) {
        var _it = _s.items[i];
        if (ui_menu_is_corner_item(_it) && variable_struct_exists(_it, "act")) return _it;
    }
    return undefined;
}

/// @desc Dónde va: arriba a la izquierda, debajo del logo del canal; del alto que se toca cómodo (48 dp).
function ui_menu_back_rect(_s = undefined) {
    if (_s != undefined && variable_struct_exists(_s, "back_rect")) return _s.back_rect();   // la pantalla elige otra esquina
    var _safe = ui_safe_rect();
    var _h = ui_touch_min_px(), _w = _h * UI_BACK_CORNER_W;
    var _scr = menu_theme_screen_rect(), _pad = UI_BACK_CORNER_PAD * ui_scale();
    // DECISIÓN: dentro de la pantalla de la tele (no del borde del celular), así no pisa el marco.
    var _x = max(_safe[0], _scr[0] + _pad), _y = max(_scr[1] + _pad, display_get_gui_height() * UI_BACK_CORNER_Y);
    return [_x, _y, _x + _w, _y + _h];
}
