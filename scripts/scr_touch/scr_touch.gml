/// @file scr_touch
/// CONTROLES TÁCTILES (Fase 9): el celular es un DISPOSITIVO más ("touch"), como el teclado o el mando.
/// DECISIÓN: este script solo lee los dedos y arma un estado (global.touch); get_player_input
/// lo copia al mismo struct de siempre, así el resto del juego no sabe que existe el táctil.
/// En un celular juega UNA persona (device_index 0). Con red, cada celular será su propio "touch".
///
/// Orden por frame: touch_update() en el Begin Step de obj_game_manager (antes de que nadie lea
/// input) y touch_draw() en su Draw GUI End (arriba de toda la interfaz).

enum TOUCH_BTN { JUMP, FIRE, GRAB, RAGDOLL, START, SKIP, COUNT }
// Qué se ve según el momento del juego (touch_mode). DECISIÓN: solo lo que sirve en ese momento, así
// la pantalla queda limpia en los shows y no se puede apretar nada sin querer.
enum TOUCH_MODE {
    HIDDEN,   // nada (zoom a la TV del lobby, foto y periódico del podio)
    MENU,     // START (ir al lobby), una vez unido
    PLAY,     // cruceta + acciones (lobby, partida, podio); START en el podio si sos el host
    SHOW,     // solo SKIP, y solo un rato después de tocar la pantalla (programas de TV: no tapa nada)
    VOTE      // una flecha a cada lado de la franja de votación; se toca la opción (touch_read_vote)
}
#macro TOUCH_TARGET_NONE -1   // dedo que no apretó nada
#macro TOUCH_TARGET_DPAD -2   // dedo que empezó en la cruceta (se queda en ella aunque se deslice)

/// @desc ¿Este dispositivo es un celular/tablet? Ahí los botones están siempre.
function touch_is_mobile() {
    return os_type == os_android || os_type == os_ios || (global[$ "smoke_mobile"] ?? false);   // o una captura de prueba de celular
}

/// @desc Crea global.touch. Una vez, en el Create de obj_game_manager (después de los ajustes).
function touch_init() {
    global.touch_layout = touch_layout_load();   // botones acomodados por el jugador, o undefined (los de siempre)
    global.touch = {
        held:    array_create(TOUCH_BTN.COUNT, false),
        pressed: array_create(TOUCH_BTN.COUNT, false),
        move_x:  0,
        up:      false,
        down:    false,
        tapped:  false,   // algún dedo nuevo este frame, toque donde toque (para unirse)
        skip_show: 0,     // frames que le quedan al botón SKIP a la vista (shows)
        skip_age:  0,     // frames desde que apareció (fundido de entrada)
        target:  array_create(TOUCH_MAX_FINGERS, TOUCH_TARGET_NONE),   // qué agarró cada dedo
        layout:  undefined
    };
    touch_buttons_init();
}

/// @desc Ficha de cada botón: dónde va (desde la esquina de abajo a la derecha, en radios base),
///       su tamaño y su sprite (pixel art, cuadro 0 = suelto, 1 = hundido; copias en Doc/art).
function touch_buttons_init() {
    global.touch_buttons = array_create(TOUCH_BTN.COUNT);
    //                                       dx     dy    escala  sprite
    global.touch_buttons[TOUCH_BTN.JUMP]    = { dx:  0,   dy:  0,   scale: 1.25, sprite: spr_touch_jump };
    global.touch_buttons[TOUCH_BTN.FIRE]    = { dx: -2.7, dy:  0.3, scale: 1.15, sprite: spr_touch_fire };
    global.touch_buttons[TOUCH_BTN.GRAB]    = { dx: -0.2, dy: -2.6, scale: 1.0,  sprite: spr_touch_grab };
    global.touch_buttons[TOUCH_BTN.RAGDOLL] = { dx: -2.5, dy: -2.3, scale: 0.85, sprite: spr_touch_ragdoll };
    global.touch_buttons[TOUCH_BTN.START]   = { dx:  0,   dy:  0,   scale: 0.75, sprite: spr_touch_start };   // va arriba al centro
    global.touch_buttons[TOUCH_BTN.SKIP]    = { dx:  0,   dy:  0,   scale: 1.25, sprite: spr_touch_skip };    // donde SALTAR; cuadro 2 = ya votó
}

/// @desc ¿Se ven y funcionan los botones? (celular: siempre; PC: con TOUCH_TOGGLE_KEY)
function touch_enabled() {
    return global.settings.touch_controls;
}

/// @desc player_index del jugador táctil, o -1 si no se unió.
function touch_player_index() {
    var _list = global.match.players_joined;
    for (var i = 0; i < array_length(_list); i++) if (_list[i].device_type == "touch") return i;
    return -1;
}

/// @desc ¿El jugador táctil es el host? (en el podio, el único que saca la foto con START)
function touch_is_host() {
    var _p = touch_player_index();
    return _p >= 0 && lobby_is_host(_p);
}

/// @desc En qué momento estamos, para los controles táctiles (ver TOUCH_MODE). Usa las MISMAS
///       condiciones que congelan a los jugadores en obj_player (show, zoom del lobby, podio).
function touch_mode() {
    if (room == rm_menu) return TOUCH_MODE.MENU;
    if (instance_exists(obj_show_director)) return TOUCH_MODE.SHOW;
    if (lobby_show_running()) return TOUCH_MODE.HIDDEN;   // la cámara va hacia la TV
    if (shop_touch_busy()) return TOUCH_MODE.HIDDEN;   // comprando en la teletienda
    if (instance_exists(obj_podium_controller)) {
        switch (obj_podium_controller.phase) {
            case PODIUM_PHASE.PLAY: return TOUCH_MODE.PLAY;
            case PODIUM_PHASE.VOTE: return TOUCH_MODE.VOTE;
            default:                return TOUCH_MODE.HIDDEN;   // foto, periódico, fin
        }
    }
    return TOUCH_MODE.PLAY;
}

/// @desc ¿El botón _btn se ve (y se puede tocar) en el modo _mode?
function touch_button_visible(_btn, _mode) {
    switch (_mode) {
        case TOUCH_MODE.PLAY:
            if (_btn == TOUCH_BTN.START) return room == rm_podium && touch_is_host();
            return _btn != TOUCH_BTN.SKIP;
        case TOUCH_MODE.MENU: return _btn == TOUCH_BTN.START && touch_player_index() >= 0;
        case TOUCH_MODE.SHOW: return _btn == TOUCH_BTN.SKIP && global.touch.skip_show > 0 && touch_skip_open();
    }
    return false;   // HIDDEN y VOTE: sin botones
}

/// @desc ¿Se puede votar SKIP ahora? (no en el cierre del programa ni durante el avance rápido)
function touch_skip_open() {
    with (obj_show_director) return runner.i < runner.skip_to && !runner.ff;
    return false;
}

/// @desc ¿El jugador táctil ya levantó su cartel? (el botón cambia a verde: el voto no se retira)
function touch_skip_voted() {
    var _p = touch_player_index();
    if (_p < 0) return false;
    with (obj_show_director) return _p < array_length(skip_votes) && skip_votes[_p];
    return false;
}

/// @desc Calcula dónde va cada cosa según el tamaño ACTUAL de la GUI (cambia al rotar o en PC al
///       achicar la ventana). Barato: unas multiplicaciones por frame.
function touch_layout() {
    return touch_layout_compute(global.touch_layout);
}

/// @desc El layout con los botones del jugador (_norm, ver touch_norm_from) o, con undefined, el de siempre.
function touch_layout_compute(_norm) {
    var _w = display_get_gui_width();
    var _h = display_get_gui_height();
    var _u = min(_w, _h);
    var _m = TOUCH_MARGIN * _u;
    var _r = TOUCH_DPAD_R * _u;
    var _b = TOUCH_BTN_R * _u;

    var _btn = array_create(TOUCH_BTN.COUNT);
    var _ax = _w - _m - _b * 1.3;   // ancla: centro de SALTAR, abajo a la derecha
    var _ay = _h - _m - _b * 1.3;
    for (var i = 0; i < TOUCH_BTN.COUNT; i++) {
        var _d = global.touch_buttons[i];
        _btn[i] = { x: _ax + _d.dx * _b, y: _ay + _d.dy * _b, r: _b * _d.scale };
    }
    // Ningún botón con menos de TOUCH_MIN_MM de diámetro (también el layout de siempre: así guardar sin cambios no
    // cambia nada).
    var _min = touch_min_radius();
    for (var i = 0; i < TOUCH_BTN.COUNT; i++) _btn[i].r = max(_min, _btn[i].r);
    _btn[TOUCH_BTN.START].x = _w / 2;
    _btn[TOUCH_BTN.START].y = _m + _btn[TOUCH_BTN.START].r;
    var _dr = max(_min, _r);
    var _dx = _m + _dr, _dy = _h - _m - _dr;

    // Botones acomodados por el jugador (editor, Opciones › Controles): posición relativa al rectángulo seguro y
    // tamaño relativo al de siempre. SKIP sigue a SALTAR. Nunca menos de TOUCH_MIN_MM de diámetro.
    if (_norm != undefined) {
        var _safe = ui_safe_rect();
        var _sw = _safe[2] - _safe[0], _sh = _safe[3] - _safe[1];
        var _keys = touch_edit_keys();
        for (var k = 0; k < array_length(_keys); k++) {
            var _it = _norm.items[$ _keys[k]];
            var _px = _safe[0] + _it.x * _sw, _py = _safe[1] + _it.y * _sh;
            if (_keys[k] == "dpad") { _dx = _px; _dy = _py; _dr = max(_min, _r * _it.s); continue; }
            var _b2 = _btn[touch_edit_btn(_keys[k])];
            _b2.x = _px; _b2.y = _py; _b2.r = max(_min, _b2.r * _it.s);
        }
        _btn[TOUCH_BTN.SKIP].x = _btn[TOUCH_BTN.JUMP].x;
        _btn[TOUCH_BTN.SKIP].y = _btn[TOUCH_BTN.JUMP].y;
        _btn[TOUCH_BTN.SKIP].r = _btn[TOUCH_BTN.JUMP].r;
    }

    var _mode = touch_mode();
    var _visible = array_create(TOUCH_BTN.COUNT);
    for (var k = 0; k < TOUCH_BTN.COUNT; k++) _visible[k] = touch_button_visible(k, _mode);

    return { dpad_x: _dx, dpad_y: _dy, dpad_r: _dr, btn: _btn, visible: _visible, mode: _mode,
             dpad_on: _mode == TOUCH_MODE.PLAY };
}

/// @desc Botón bajo un punto de la GUI (el más cercano dentro de su zona de toque) o TOUCH_TARGET_NONE.
function touch_button_at(_l, _gx, _gy) {
    var _best = TOUCH_TARGET_NONE;
    var _best_d = infinity;
    for (var i = 0; i < TOUCH_BTN.COUNT; i++) {
        if (!_l.visible[i]) continue;
        var _b = _l.btn[i];
        var _d = point_distance(_gx, _gy, _b.x, _b.y);
        if (_d <= _b.r * TOUCH_HIT_SCALE && _d < _best_d) { _best = i; _best_d = _d; }
    }
    return _best;
}

/// @desc Lee todos los dedos y arma global.touch para este frame.
function touch_update() {
    if (!touch_is_mobile() && keyboard_check_pressed(TOUCH_TOGGLE_KEY)) {
        global.settings.touch_controls = !global.settings.touch_controls;
    }

    var _t = global.touch;
    var _prev = _t.held;
    _t.held   = array_create(TOUCH_BTN.COUNT, false);
    _t.move_x = 0;
    _t.up     = false;
    _t.down   = false;
    _t.tapped = false;

    if (touch_enabled()) {
        var _l = touch_layout();
        _t.layout = _l;
        for (var f = 0; f < TOUCH_MAX_FINGERS; f++) {
            if (!device_mouse_check_button(f, mb_left)) { _t.target[f] = TOUCH_TARGET_NONE; continue; }
            var _gx = device_mouse_x_to_gui(f);
            var _gy = device_mouse_y_to_gui(f);

            // Al apoyar el dedo se decide qué agarró: la cruceta (y se queda con ella aunque el
            // pulgar se salga) o un botón (se re-evalúa: se puede deslizar de SALTAR a DISPARAR).
            if (device_mouse_check_button_pressed(f, mb_left)) {
                _t.tapped = true;
                var _in_dpad = _l.dpad_on && point_distance(_gx, _gy, _l.dpad_x, _l.dpad_y) <= _l.dpad_r * TOUCH_DPAD_HIT;
                _t.target[f] = _in_dpad ? TOUCH_TARGET_DPAD : touch_button_at(_l, _gx, _gy);
            } else if (_t.target[f] >= 0) {
                _t.target[f] = touch_button_at(_l, _gx, _gy);
            }

            if (_l.mode == TOUCH_MODE.VOTE) touch_read_vote(_t, _gx, _gy);
            if (_t.target[f] == TOUCH_TARGET_DPAD) touch_read_dpad(_t, _l, _gx, _gy);
            else if (_t.target[f] >= 0) _t.held[_t.target[f]] = true;
        }
        touch_skip_reveal(_t, _l.mode);
    } else {
        _t.layout = undefined;
        _t.skip_show = 0;
        for (var _f = 0; _f < TOUCH_MAX_FINGERS; _f++) _t.target[_f] = TOUCH_TARGET_NONE;
    }

    for (var i = 0; i < TOUCH_BTN.COUNT; i++) _t.pressed[i] = _t.held[i] && !_prev[i];
}

/// @desc Shows: tocar la pantalla (donde sea) muestra SKIP TOUCH_SKIP_SHOW_FRAMES; cada toque reinicia la
///       cuenta. DECISIÓN: el toque que lo hace aparecer NO vota (la visibilidad se decidió antes de
///       leer los dedos), así un toque sin querer no salta el programa.
function touch_skip_reveal(_t, _mode) {
    if (_mode != TOUCH_MODE.SHOW) { _t.skip_show = 0; return; }
    if (_t.tapped) {
        if (_t.skip_show <= 0) _t.skip_age = 0;   // recién aparece: fundido de entrada
        _t.skip_show = TOUCH_SKIP_SHOW_FRAMES;
    } else if (_t.skip_show > 0) {
        _t.skip_show--;
    }
    _t.skip_age++;
}

/// @desc Opacidad extra del botón SKIP (fundido al aparecer y al esconderse).
function touch_skip_alpha() {
    var _t = global.touch;
    return clamp(min(_t.skip_age, _t.skip_show) / TOUCH_SKIP_FADE_FRAMES, 0, 1);
}

/// @desc Votación del podio: un dedo sobre la franja de votación es izquierda (REVANCHA, mitad izquierda)
///       o derecha (VOLVER A LA CASA). podium_vote_update vota cuando move_x cambia: tocar = votar, y
///       tocar la otra opción cambia el voto, igual que con el teclado.
function touch_read_vote(_t, _gx, _gy) {
    var _gh = display_get_gui_height();
    if (_gy < _gh * PODIUM_VOTE_TOP || _gy > _gh * PODIUM_VOTE_BOTTOM) return;
    _t.move_x = (_gx < display_get_gui_width() / 2) ? -1 : 1;
}

/// @desc Dirección de un dedo en la cruceta: 8 direcciones digitales, como el stick del mando.
function touch_read_dpad(_t, _l, _gx, _gy) {
    var _dx = _gx - _l.dpad_x;
    var _dy = _gy - _l.dpad_y;
    var _len = point_distance(0, 0, _dx, _dy);
    if (_len < _l.dpad_r * TOUCH_DPAD_DEAD) return;
    if (abs(_dx) > _len * TOUCH_DPAD_DIAG) _t.move_x = sign(_dx);
    if (_dy < -_len * TOUCH_DPAD_DIAG) _t.up   = true;
    if (_dy >  _len * TOUCH_DPAD_DIAG) _t.down = true;
}

/// @desc Copia el estado táctil al struct de get_player_input (mismos campos que teclado y mando).
function touch_fill_input(_input) {
    var _t = global.touch;
    _input.move_x          = _t.move_x;
    _input.up_held         = _t.up;
    _input.down_held       = _t.down;
    _input.jump_pressed    = _t.pressed[TOUCH_BTN.JUMP] || _t.pressed[TOUCH_BTN.SKIP];   // SKIP = saltar (scr_show)
    _input.jump_held       = _t.held[TOUCH_BTN.JUMP];
    _input.fire_pressed    = _t.pressed[TOUCH_BTN.FIRE];
    _input.fire_held       = _t.held[TOUCH_BTN.FIRE];
    _input.grab_pressed    = _t.pressed[TOUCH_BTN.GRAB];
    _input.ragdoll_pressed = _t.pressed[TOUCH_BTN.RAGDOLL];
    _input.start_pressed   = _t.pressed[TOUCH_BTN.START];
}

// =============================================================================
// DIBUJO (Draw GUI End de obj_game_manager)
// =============================================================================

/// @desc Dibuja la cruceta y los botones (los apretados, hundidos).
function touch_draw() {
    var _t = global.touch;
    var _l = _t.layout;
    if (_l == undefined) return;

    if (_l.dpad_on) touch_draw_dpad(_l.dpad_x, _l.dpad_y, _l.dpad_r, _t);
    if (_l.mode == TOUCH_MODE.VOTE) touch_draw_vote(_t);
    for (var i = 0; i < TOUCH_BTN.COUNT; i++) {
        if (!_l.visible[i]) continue;
        var _b = _l.btn[i];
        var _down  = _t.held[i];
        var _frame = _down;                                   // 0 = suelto, 1 = hundido
        var _alpha = touch_alpha(_down);
        if (i == TOUCH_BTN.SKIP) {
            if (touch_skip_voted()) _frame = 2;               // 2 = ya votó (verde)
            _alpha *= touch_skip_alpha();
        }
        var _spr = global.touch_buttons[i].sprite;
        var _s   = touch_icon_scale(_spr, _b.r);
        draw_sprite_ext(_spr, _frame, _b.x, _b.y, _s, _s, 0, c_white, _alpha);
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

/// @desc Flechas de la votación del podio, a los lados de la franja y centradas en ella
///       (spr_touch_vote apunta a la derecha; la izquierda es el mismo sprite espejado). Se hunde la del
///       lado que el dedo está tocando. Son la pista visual: cuenta toda la mitad de la franja.
function touch_draw_vote(_t) {
    var _w = display_get_gui_width();
    var _h = display_get_gui_height();
    var _s = max(1, round(_h * TOUCH_VOTE_H / sprite_get_height(spr_touch_vote)));
    var _y = _h * (PODIUM_VOTE_TOP + PODIUM_VOTE_BOTTOM) / 2;   // centradas en la franja
    for (var _side = -1; _side <= 1; _side += 2) {
        var _down = (_t.move_x == _side);
        var _x = (_side < 0) ? _w * TOUCH_VOTE_X : _w * (1 - TOUCH_VOTE_X);
        draw_sprite_ext(spr_touch_vote, _down, _x, _y, _s * _side, _s, 0, c_white, touch_alpha(_down));
    }
}

/// @desc Escala de un ícono para que su botón tenga radio _r. ENTERA (si da ≥ 2): el pixel art
///       sale con todos los píxeles del mismo tamaño (sin suavizado). Redondea HACIA ABAJO: nunca más
///       grande que lo pedido (no tapa más mapa del calculado).
function touch_icon_scale(_spr, _r) {
    var _s = (_r * 2) / (sprite_get_width(_spr) * TOUCH_ICON_FILL);
    return (_s >= 2) ? floor(_s) : _s;
}

/// @desc La cruceta y, encima, cada dirección apretada HUNDIDA: spr_touch_dpad_press es el brazo
///       derecho hundido (pixel art) y se dibuja girado de a 90° (los píxeles caen exactos). En
///       diagonal se dibujan dos brazos; no se pisan (empiezan en el borde del cuadrado central).
function touch_draw_dpad(_x, _y, _r, _t) {
    var _s = touch_icon_scale(spr_touch_dpad, _r);
    var _a = touch_alpha(_t.move_x != 0 || _t.up || _t.down);
    draw_sprite_ext(spr_touch_dpad, 0, _x, _y, _s, _s, 0, c_white, _a);
    if (_t.move_x > 0) draw_sprite_ext(spr_touch_dpad_press, 0, _x, _y, _s, _s,   0, c_white, _a);
    if (_t.up)         draw_sprite_ext(spr_touch_dpad_press, 0, _x, _y, _s, _s,  90, c_white, _a);
    if (_t.move_x < 0) draw_sprite_ext(spr_touch_dpad_press, 0, _x, _y, _s, _s, 180, c_white, _a);
    if (_t.down)       draw_sprite_ext(spr_touch_dpad_press, 0, _x, _y, _s, _s, 270, c_white, _a);
}

// =============================================================================
// BOTONES ACOMODADOS POR EL JUGADOR (editor de Opciones › Controles, plan_implementacion_menus_M7.md)
// global.touch_layout = { alpha, items: { dpad, jump, fire, grab, ragdoll: { x, y, s } } } o undefined.
// x, y = centro relativo al rectángulo seguro (0..1): sirve en cualquier pantalla. s = tamaño (× el de siempre).
// =============================================================================

/// @desc Lo que se puede acomodar (START y SKIP no: START va arriba al centro y SKIP donde SALTAR).
function touch_edit_keys() { return ["dpad", "jump", "fire", "grab", "ragdoll"]; }
function touch_edit_btn(_key) {
    switch (_key) {
        case "jump": return TOUCH_BTN.JUMP; case "fire": return TOUCH_BTN.FIRE;
        case "grab": return TOUCH_BTN.GRAB; default: return TOUCH_BTN.RAGDOLL;
    }
}

/// @desc Radio mínimo (TOUCH_MIN_MM de diámetro) en px de la GUI; sin DPI válido, 0.
function touch_min_radius() {
    var _dpi = ui_dpi();
    return (_dpi >= UI_DPI_MIN && _dpi <= UI_DPI_MAX) ? TOUCH_MIN_MM / 2 * _dpi / 25.4 : 0;
}

/// @desc Opacidad de los botones (Opciones › Controles › Botones táctiles); apretados, un poco más.
function touch_alpha(_down) {
    var _a = (global.touch_layout != undefined) ? global.touch_layout.alpha : TOUCH_ALPHA;
    return _down ? min(1, _a + (TOUCH_ALPHA_DOWN - TOUCH_ALPHA)) : _a;
}

/// @desc De un layout en px (touch_layout_compute) a uno relativo, editable y guardable.
function touch_norm_from(_l) {
    var _safe = ui_safe_rect();
    var _sw = max(1, _safe[2] - _safe[0]), _sh = max(1, _safe[3] - _safe[1]);
    var _base = touch_layout_compute(undefined);
    var _items = {};
    _items.dpad = { x: (_l.dpad_x - _safe[0]) / _sw, y: (_l.dpad_y - _safe[1]) / _sh, s: _l.dpad_r / _base.dpad_r };
    var _keys = touch_edit_keys();
    for (var k = 1; k < array_length(_keys); k++) {
        var _i = touch_edit_btn(_keys[k]);
        var _b = _l.btn[_i];
        _items[$ _keys[k]] = { x: (_b.x - _safe[0]) / _sw, y: (_b.y - _safe[1]) / _sh, s: _b.r / _base.btn[_i].r };
    }
    return { alpha: (global.touch_layout != undefined) ? global.touch_layout.alpha : TOUCH_ALPHA, items: _items };
}

/// @desc Espejo (diestro ↔ zurdo): devuelve una copia con todo del otro lado.
function touch_mirror(_norm) {
    var _n = variable_clone(_norm);
    var _keys = touch_edit_keys();
    for (var k = 0; k < array_length(_keys); k++) _n.items[$ _keys[k]].x = 1 - _n.items[$ _keys[k]].x;
    return _n;
}

/// @desc Cambia el tamaño de un botón (_d pasos de TOUCH_EDIT_SIZE_STEP), con topes.
function touch_resize(_norm, _key, _d) {
    var _it = _norm.items[$ _key];
    _it.s = clamp(_it.s + _d * TOUCH_EDIT_SIZE_STEP, TOUCH_EDIT_SIZE_MIN, TOUCH_EDIT_SIZE_MAX);
}

/// @desc Qué botones se pisan con otro (para marcarlos en el editor). Devuelve las claves.
function touch_overlaps(_l) {
    var _keys = touch_edit_keys();
    var _c = [];
    for (var k = 0; k < array_length(_keys); k++) {
        if (_keys[k] == "dpad") array_push(_c, [_l.dpad_x, _l.dpad_y, _l.dpad_r]);
        else { var _b = _l.btn[touch_edit_btn(_keys[k])]; array_push(_c, [_b.x, _b.y, _b.r]); }
    }
    var _out = [];
    // Zonas reservadas arriba al centro: START y el ⏸ de la pausa (un botón ahí abriría la pausa al tocarlo).
    var _st = _l.btn[TOUCH_BTN.START];
    var _pr = pause_touch_button_rect();
    for (var i = 0; i < array_length(_c); i++) {
        var _hit_start = point_distance(_c[i][0], _c[i][1], _st.x, _st.y) < _c[i][2] + _st.r;
        var _nx = clamp(_c[i][0], _pr[0], _pr[2]), _ny = clamp(_c[i][1], _pr[1], _pr[3]);
        if ((_hit_start || point_distance(_c[i][0], _c[i][1], _nx, _ny) < _c[i][2]) && !array_contains(_out, _keys[i])) array_push(_out, _keys[i]);
    }
    for (var i = 0; i < array_length(_c); i++) for (var j = i + 1; j < array_length(_c); j++) {
        if (point_distance(_c[i][0], _c[i][1], _c[j][0], _c[j][1]) < _c[i][2] + _c[j][2]) {
            if (!array_contains(_out, _keys[i])) array_push(_out, _keys[i]);
            if (!array_contains(_out, _keys[j])) array_push(_out, _keys[j]);
        }
    }
    return _out;
}

/// @desc Botones acomodados guardados en _file, o undefined (no hay, versión distinta o datos que no sirven).
function touch_layout_load(_file = SETTINGS_FILE) {
    var _data = tv_data_load(_file);
    if (!is_struct(_data) || (_data[$ "version"] ?? -1) != SETTINGS_VERSION) return undefined;
    var _t = _data[$ "touch_layout"];
    if (!is_struct(_t) || !is_numeric(_t[$ "alpha"] ?? undefined) || !is_struct(_t[$ "items"] ?? undefined)) return undefined;
    var _keys = touch_edit_keys();
    for (var k = 0; k < array_length(_keys); k++) {
        var _it = _t.items[$ _keys[k]];
        if (!is_struct(_it) || !is_numeric(_it[$ "x"] ?? undefined) || !is_numeric(_it[$ "y"] ?? undefined) || !is_numeric(_it[$ "s"] ?? undefined)) return undefined;
        _it.x = clamp(_it.x, 0, 1); _it.y = clamp(_it.y, 0, 1);
        _it.s = clamp(_it.s, TOUCH_EDIT_SIZE_MIN, TOUCH_EDIT_SIZE_MAX);
    }
    _t.alpha = clamp(_t.alpha, TOUCH_EDIT_ALPHA_MIN, TOUCH_EDIT_ALPHA_MAX);
    return _t;
}

/// @desc Centro de un botón de radio _r para que quede ENTERO dentro de _safe (si no entra, centrado).
function touch_clamp_center(_x, _y, _r, _safe) {
    var _cx = (_safe[2] - _safe[0] > 2 * _r) ? clamp(_x, _safe[0] + _r, _safe[2] - _r) : (_safe[0] + _safe[2]) / 2;
    var _cy = (_safe[3] - _safe[1] > 2 * _r) ? clamp(_y, _safe[1] + _r, _safe[3] - _r) : (_safe[1] + _safe[3]) / 2;
    return [_cx, _cy];
}
