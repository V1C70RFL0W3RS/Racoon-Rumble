/// @desc Input "sin nada presionado". Base de get_player_input, y lo que recibe el cuerpo de
///       un jugador mientras usa una PC (se queda quieto).
function input_empty() {
    return {
        move_x:       0,
        jump_pressed: false,
        jump_held:    false,
        fire_pressed: false,
        fire_held:    false,
        grab_pressed: false,
        ragdoll_pressed: false,
        up_held:      false,
        down_held:    false,
        start_pressed: false,  // Enter / Start: confirmar (p. ej. el host sigue desde el podio)
        leave_held:   false,   // mantener para irse de la casa (lobby_scan_leave)
        pad_lost:     false    // su mando se desconectó (lobby_devices_update lo anota en el jugador)
    };
}

/// @description scr_player_input — devuelve un struct con el input de ESTE frame para un jugador dado.
/// Único lugar que conoce teclado, mando y táctil: el resto del juego solo lee este struct.
/// @param {real} player_index

function get_player_input(player_index) {
    // El dispositivo no se deduce de player_index: se consulta en la lista
    // armada durante el lobby (ver scr_lobby).
    var _device = global.match.players_joined[player_index];
    // Se fue o se le cortó la conexión: no aprieta nada. (LAN: GameMaker reutiliza los números de socket, así que
    // otro equipo que se conecta puede tener la misma clave que el que se cortó y "manejarle" el mapache.)
    if (_device[$ "left"] ?? false) return input_empty();
    return input_read_device(_device.device_type, _device.device_index);
}

/// @desc Input de ESTE frame de un dispositivo. Lo usan get_player_input y el cliente LAN (que
///       manda al host lo que aprietan sus jugadores, scr_net_sync).
function input_read_device(_type, _index) {
    var _input = input_empty();
    if (pause_blocks_input(_type)) return _input;   // pausa abierta (scr_pause): este equipo no aprieta nada

    if (_type == "keyboard" || _type == "keyboard2") {
        // Teclado: las teclas salen del perfil "Teclado 1" o "Teclado 2" (global.bindings, Opciones › Controles).
        // Por defecto: A/D/W/S + Espacio / V / C / X (Teclado 1) y flechas + numpad (Teclado 2).
        var _b = global.bindings[$ (_type == "keyboard") ? "keyboard1" : "keyboard2"];
        _input.move_x       = bind_held(_b.right) - bind_held(_b.left);
        _input.jump_pressed = bind_pressed(_b.jump);
        _input.jump_held    = bind_held(_b.jump);
        _input.fire_pressed = bind_pressed(_b.fire);
        _input.fire_held    = bind_held(_b.fire);
        _input.grab_pressed = bind_pressed(_b.grab);
        _input.ragdoll_pressed = bind_pressed(_b.ragdoll);
        _input.up_held      = bind_held(_b.up);
        _input.down_held    = bind_held(_b.down);
        _input.start_pressed = bind_pressed(_b.start) && !keyboard_check(vk_alt);   // Alt+Enter = pantalla completa
        if (_type == "keyboard") _input.leave_held = keyboard_check(vk_backspace);   // fijo: irse de la casa

    } else if (_type == "touch") {
        // Celular: cruceta + botones en pantalla (scr_touch arma el estado en el Begin Step).
        touch_fill_input(_input);

    } else if (_type == "net") {
        // Jugador de otro equipo en la LAN (scr_net): lo último que mandó su equipo.
        net_fill_input(_index, _input);

    } else if (_type == "dummy") {
        // Jugador de RELLENO de los atajos de prueba (scr_debug_shortcuts): no aprieta nada.

    } else { // "gamepad"
        gamepad_fill_input(_index, _input);   // _index = ranura del mando (no es player_index)
    }

    return _input;
}

// =============================================================================
// MANDO
// DECISIÓN: el ÚNICO lugar del juego que llama a gamepad_*. Los botones salen de INPUT_PAD_* (scr_config).
// =============================================================================

/// @desc Copia el estado de un mando al struct de get_player_input. Desconectado = nada apretado
///       (el mapache se queda quieto esperando que vuelva) y pad_lost.
function gamepad_fill_input(_gp, _input) {
    if (!gamepad_is_connected(_gp)) { _input.pad_lost = true; return; }
    var _dy = gamepad_dir_y(_gp);
    var _b = global.bindings.gamepad;   // botones del perfil "Mando" (Opciones › Controles); el stick y la cruz, fijos
    _input.move_x          = gamepad_dir_x(_gp);
    _input.up_held         = (_dy < 0);
    _input.down_held       = (_dy > 0);
    _input.jump_pressed    = bind_pad_pressed(_gp, _b.jump);
    _input.jump_held       = bind_pad_held(_gp, _b.jump);
    _input.fire_pressed    = bind_pad_pressed(_gp, _b.fire);
    _input.fire_held       = bind_pad_held(_gp, _b.fire);
    _input.grab_pressed    = bind_pad_pressed(_gp, _b.grab);
    _input.ragdoll_pressed = bind_pad_pressed(_gp, _b.ragdoll);
    _input.start_pressed   = bind_pad_pressed(_gp, _b.start);
    _input.leave_held      = gamepad_button_check(_gp, INPUT_PAD_LEAVE);   // fijo: irse de la casa
}

/// @desc Reconexión: si algún jugador de _list ([{ device_type, device_index }], p. ej. players_joined o los
///       jugadores locales del cliente LAN) perdió su mando, el primer mando LIBRE que apriete A pasa a ser
///       el suyo. Si vuelve el mismo mando en la misma ranura, no hace falta: ya es suyo.
///       DECISIÓN: no se intenta reconocer "el mismo mando físico" (GameMaker no da un id fijo, y en Windows
///       puede volver en otra ranura): A en un mando libre = "soy el que se desconectó".
/// @returns {Bool} true si reasignó alguno (quien llama avisa a la red).
function gamepad_rebind_lost(_list) {
    if (pause_input_blocked()) return false;   // con la pausa abierta, A elige en el menú: no reasigna mandos
    var _lost = -1;
    for (var i = 0; i < array_length(_list); i++) {
        var _e = _list[i];
        if (_e.device_type == "gamepad" && !(_e[$ "left"] ?? false) && !gamepad_is_connected(_e.device_index)) { _lost = i; break; }
    }
    if (_lost < 0) return false;

    for (var g = 0; g < INPUT_GAMEPAD_SLOTS; g++) {
        if (!gamepad_is_connected(g) || !gamepad_button_check_pressed(g, INPUT_PAD_JOIN)) continue;
        var _free = true;
        for (var i = 0; i < array_length(_list); i++) {
            var _e = _list[i];
            if (_e.device_type == "gamepad" && _e.device_index == g && !(_e[$ "left"] ?? false)) { _free = false; break; }
        }
        if (_free) { _list[_lost].device_index = g; return true; }
    }
    return false;
}

/// @desc Izquierda (-1) / derecha (1) de un mando: la cruceta manda; si no se toca, el stick izquierdo
///       con zona muerta (un stick gastado no mueve al jugador solo).
function gamepad_dir_x(_gp) {
    var _d = gamepad_button_check(_gp, gp_padr) - gamepad_button_check(_gp, gp_padl);
    if (_d != 0) return _d;
    var _ax = gamepad_axis_value(_gp, gp_axislh);
    return (abs(_ax) > INPUT_STICK_DEADZONE) ? sign(_ax) : 0;
}

/// @desc Arriba (-1) / abajo (1) de un mando. Igual que gamepad_dir_x, con un umbral más alto en el stick.
function gamepad_dir_y(_gp) {
    var _d = gamepad_button_check(_gp, gp_padd) - gamepad_button_check(_gp, gp_padu);
    if (_d != 0) return _d;
    var _ay = gamepad_axis_value(_gp, gp_axislv);
    return (abs(_ay) > INPUT_STICK_VERTICAL) ? sign(_ay) : 0;
}

/// @desc ¿Algún mando conectado apretó ese botón este frame? Devuelve su ranura, o -1.
function gamepad_any_pressed(_button) {
    for (var g = 0; g < INPUT_GAMEPAD_SLOTS; g++) {
        if (gamepad_is_connected(g) && gamepad_button_check_pressed(g, _button)) return g;
    }
    return -1;
}

// =============================================================================
// MENÚS (antes de unirse no hay jugador: cualquier teclado o mando maneja la pantalla)
// Todos aceptan _dev = [device_type, device_index] para leer SOLO ese control (la pausa la maneja quien la abrió);
// sin _dev (undefined) leen todos, como siempre.
// =============================================================================

/// @desc ¿_dev deja leer el teclado? / ¿deja leer el mando _g?
function input_menu_dev_keyboard(_dev) { return _dev == undefined || string_starts_with(_dev[0], "keyboard"); }
function input_menu_dev_pad(_dev, _g)   { return _dev == undefined || (_dev[0] == "gamepad" && _dev[1] == _g); }

/// @desc ¿Algún mando permitido por _dev apretó _button este frame?
function input_menu_pad_pressed(_dev, _button) {
    for (var g = 0; g < INPUT_GAMEPAD_SLOTS; g++) {
        if (input_menu_dev_pad(_dev, g) && gamepad_is_connected(g) && gamepad_button_check_pressed(g, _button)) return true;
    }
    return false;
}

/// @desc Arriba (-1) / abajo (1) MANTENIDO, con teclado o mando (cruceta o stick).
///       La repetición al mantener la hace quien lo usa (nav_repeat).
function input_menu_dir_y(_dev = undefined) {
    var _d = 0;
    if (input_menu_dev_keyboard(_dev)) {
        _d = (keyboard_check(ord("S")) || keyboard_check(vk_down)) - (keyboard_check(ord("W")) || keyboard_check(vk_up));
    }
    for (var g = 0; g < INPUT_GAMEPAD_SLOTS; g++) {
        if (input_menu_dev_pad(_dev, g) && gamepad_is_connected(g)) _d += gamepad_dir_y(g);
    }
    return sign(_d);
}

/// @desc Izquierda (-1) / derecha (1) MANTENIDO, con teclado o mando (cambiar un valor en los menús).
function input_menu_dir_x(_dev = undefined) {
    var _d = 0;
    if (input_menu_dev_keyboard(_dev)) {
        _d = (keyboard_check(ord("D")) || keyboard_check(vk_right)) - (keyboard_check(ord("A")) || keyboard_check(vk_left));
    }
    for (var g = 0; g < INPUT_GAMEPAD_SLOTS; g++) {
        if (input_menu_dev_pad(_dev, g) && gamepad_is_connected(g)) _d += gamepad_dir_x(g);
    }
    return sign(_d);
}

/// @desc Pestaña anterior (-1) / siguiente (1) este frame: Q / E o LB / RB.
function input_menu_tab_pressed(_dev = undefined) {
    var _d = 0;
    if (input_menu_dev_keyboard(_dev)) _d = keyboard_check_pressed(ord("E")) - keyboard_check_pressed(ord("Q"));
    _d += input_menu_pad_pressed(_dev, gp_shoulderr) - input_menu_pad_pressed(_dev, gp_shoulderl);
    return sign(_d);
}

/// @desc Qué tipo de control se usó este frame en los menús: "keyboard", "gamepad" o "" (para las ayudas).
function input_menu_device_used(_dev = undefined) {
    if (input_menu_dev_keyboard(_dev) && keyboard_check_pressed(vk_anykey)) return "keyboard";
    for (var g = 0; g < INPUT_GAMEPAD_SLOTS; g++) {
        if (!input_menu_dev_pad(_dev, g) || !gamepad_is_connected(g)) continue;
        for (var b = gp_face1; b <= gp_padr; b++) if (gamepad_button_check_pressed(g, b)) return "gamepad";
        if (gamepad_dir_x(g) != 0 || gamepad_dir_y(g) != 0) return "gamepad";
    }
    return "";
}

/// @desc Confirmar: Enter (sin Alt: Alt+Enter es pantalla completa), Espacio o A.
function input_menu_confirm_pressed(_dev = undefined) {
    if (input_menu_dev_keyboard(_dev)
        && ((keyboard_check_pressed(vk_enter) && !keyboard_check(vk_alt)) || keyboard_check_pressed(vk_space))) return true;
    return input_menu_pad_pressed(_dev, INPUT_PAD_CONFIRM);
}

/// @desc Confirmar MANTENIDO (Enter / Espacio / A): para los botones que hay que mantener ("Restaurar valores").
function input_menu_confirm_held(_dev = undefined) {
    if (input_menu_dev_keyboard(_dev) && ((keyboard_check(vk_enter) && !keyboard_check(vk_alt)) || keyboard_check(vk_space))) return true;
    for (var g = 0; g < INPUT_GAMEPAD_SLOTS; g++) {
        if (input_menu_dev_pad(_dev, g) && gamepad_is_connected(g) && gamepad_button_check(g, INPUT_PAD_CONFIRM)) return true;
    }
    return false;
}

/// @desc Volver: Esc, el botón "atrás" de Android (llega como vk_backspace) o B.
function input_menu_back_pressed(_dev = undefined) {
    if (input_menu_dev_keyboard(_dev) && (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace))) return true;
    if (_dev != undefined && _dev[0] == "touch" && keyboard_check_pressed(vk_backspace)) return true;   // atrás de Android
    return input_menu_pad_pressed(_dev, INPUT_PAD_BACK);
}

/// @desc Abrir/cerrar el panel de atajos de prueba: F4 o Select de cualquier mando.
function input_debug_shortcuts_pressed() {
    return keyboard_check_pressed(DEBUG_SC_KEY) || gamepad_any_pressed(DEBUG_SC_PAD) >= 0;
}

/// @desc Qué dispositivos de ESTE equipo apretaron el botón de unirse este frame (estén unidos o no):
///       [[device_type, device_index], ...]. Lo usa lobby_join_presses (scr_lobby).
function input_join_presses() {
    var _out = [];
    if (pause_input_blocked()) return _out;   // con la pausa abierta, Espacio / A / un toque no unen a nadie
    // Jugador teclado normal (WASD + espacio): uno solo posible.
    if (keyboard_check_pressed(LOBBY_JOIN_KEY)) array_push(_out, ["keyboard", 0]);
    // TEMPORAL: segundo teclado de testeo (flechas + numpad).
    if (keyboard_check_pressed(LOBBY_JOIN_KEY_TEST)) array_push(_out, ["keyboard2", 0]);
    // Celular (o PC con los botones táctiles prendidos): tocar la pantalla en cualquier lugar.
    if (touch_enabled() && global.touch.tapped) array_push(_out, ["touch", 0]);
    // Cada mando conectado: uno por jugador.
    for (var g = 0; g < INPUT_GAMEPAD_SLOTS; g++) {
        if (gamepad_is_connected(g) && gamepad_button_check_pressed(g, INPUT_PAD_JOIN)) array_push(_out, ["gamepad", g]);
    }
    return _out;
}

// =============================================================================
// CONTROLES REASIGNABLES (plan_implementacion_menus_M6.md). global.bindings = { keyboard1, keyboard2, gamepad }, cada uno
// { acción: [códigos] }. Fijo y fuera de esto (red de seguridad): la navegación de los menús, irse y unirse.
// =============================================================================

/// @desc Controles por defecto (los de siempre).
function bindings_defaults() {
    return {
        keyboard1: { left: [ord("A")], right: [ord("D")], up: [ord("W")], down: [ord("S")], jump: [vk_space],
                     fire: [ord("V")], grab: [ord("C")], ragdoll: [ord("X")], start: [vk_enter] },
        keyboard2: { left: [vk_left], right: [vk_right], up: [vk_up], down: [vk_down], jump: [vk_numpad0],
                     fire: [vk_numpad2], grab: [vk_numpad1], ragdoll: [vk_numpad3], start: [vk_enter] },
        gamepad:   { jump: [INPUT_PAD_JUMP], fire: [INPUT_PAD_FIRE, INPUT_PAD_FIRE_ALT], grab: [INPUT_PAD_GRAB],
                     ragdoll: [INPUT_PAD_RAGDOLL], start: [INPUT_PAD_START] },
    };
}

/// @desc Acciones que se pueden reasignar en cada perfil, en el orden de la pantalla.
function bindings_actions(_profile) {
    return (_profile == "gamepad") ? ["jump", "fire", "grab", "ragdoll"]   // Start del mando: fijo (abre la pausa)
                                   : ["left", "right", "up", "down", "jump", "fire", "grab", "ragdoll", "start"];
}

/// @desc Controles guardados en _file (defaults + lo guardado; otra versión o roto = defaults). Una vez al arrancar.
function bindings_load(_file = SETTINGS_FILE) {
    var _data = tv_data_load(_file);
    var _ok = is_struct(_data) && (_data[$ "version"] ?? -1) == SETTINGS_VERSION;
    var _b = settings_merge(bindings_defaults(), _ok ? _data[$ "bindings"] : undefined);
    return bindings_valid(_b) ? _b : bindings_defaults();   // un archivo editado a mano que no sirve: los de siempre
}
function bindings_init() {
    global.bindings = bindings_load();
}

function bind_held(_codes)    { for (var i = 0; i < array_length(_codes); i++) if (keyboard_check(_codes[i])) return true; return false; }
function bind_pressed(_codes) { for (var i = 0; i < array_length(_codes); i++) if (keyboard_check_pressed(_codes[i])) return true; return false; }
function bind_pad_held(_gp, _codes)    { for (var i = 0; i < array_length(_codes); i++) if (gamepad_button_check(_gp, _codes[i])) return true; return false; }
function bind_pad_pressed(_gp, _codes) { for (var i = 0; i < array_length(_codes); i++) if (gamepad_button_check_pressed(_gp, _codes[i])) return true; return false; }

/// @desc ¿Qué otra acción ya usa _code? Los dos teclados son el mismo teclado físico: se revisan juntos. Start puede
///       repetirse entre perfiles (Enter es Start de los dos). Devuelve { profile, action } o undefined. Sin bucles.
function bindings_conflict(_profile, _action, _code, _b = global.bindings) {
    var _profiles = (_profile == "gamepad") ? ["gamepad"] : ["keyboard1", "keyboard2"];
    for (var p = 0; p < array_length(_profiles); p++) {
        var _pr = _profiles[p], _acts = bindings_actions(_pr);
        for (var a = 0; a < array_length(_acts); a++) {
            var _ac = _acts[a];
            if (_pr == _profile && _ac == _action) continue;
            if (_ac == _action && _ac == "start") continue;
            if (array_contains(_b[$ _pr][$ _ac], _code)) return { profile: _pr, action: _ac };
        }
    }
    return undefined;
}

/// @desc ¿Controles válidos? Cada perfil con Start, y ninguna tecla con dos acciones en el mismo dispositivo (salvo
///       Start compartido entre los dos teclados).
function bindings_valid(_b) {
    var _profiles = ["keyboard1", "keyboard2", "gamepad"];
    for (var p = 0; p < 3; p++) {
        var _pr = _profiles[p];
        if (!is_struct(_b[$ _pr])) return false;
        var _acts = bindings_actions(_pr);
        for (var a = 0; a < array_length(_acts); a++) {
            var _l = _b[$ _pr][$ _acts[a]];
            if (!is_array(_l)) return false;
            for (var i = 0; i < array_length(_l); i++) {
                if (!is_numeric(_l[i])) return false;
                if (bindings_conflict(_pr, _acts[a], _l[i], _b) != undefined) return false;
            }
        }
        if (_pr != "gamepad" && array_length(_b[$ _pr].start) == 0) return false;
    }
    return true;
}

/// @desc Cómo quedarían los controles si _action pasa a tener _code como tecla principal, o undefined si el resultado
///       no es válido. "swap": las otras acciones que la usaban reciben la tecla vieja; "replace": la pierden. Se
///       prueba sobre una COPIA: no toca nada y no puede colgarse.
function bindings_try(_profile, _action, _code, _mode) {
    var _b = variable_clone(global.bindings);
    var _list = _b[$ _profile][$ _action];
    var _at = array_get_index(_list, _code);
    if (_at >= 0) {   // ya la tiene: pasa a ser la principal
        array_delete(_list, _at, 1);
        array_insert(_list, 0, _code);
        return _b;
    }
    var _old = (array_length(_list) > 0) ? _list[0] : undefined;
    var _profiles = (_profile == "gamepad") ? ["gamepad"] : ["keyboard1", "keyboard2"];
    for (var p = 0; p < array_length(_profiles); p++) {
        var _pr = _profiles[p], _acts = bindings_actions(_pr);
        for (var a = 0; a < array_length(_acts); a++) {
            var _ac = _acts[a];
            if (_pr == _profile && _ac == _action) continue;
            if (_ac == _action && _ac == "start") continue;
            var _vl = _b[$ _pr][$ _ac];
            var _i = array_get_index(_vl, _code);
            if (_i < 0) continue;
            if (_mode == "swap" && _old != undefined && !array_contains(_vl, _old)) _vl[_i] = _old;
            else array_delete(_vl, _i, 1);
        }
    }
    if (array_length(_list) > 0) _list[0] = _code; else array_push(_list, _code);
    return bindings_valid(_b) ? _b : undefined;
}

/// @desc Aplica bindings_try. Devuelve false (y no cambia nada) si el resultado no sería válido.
function bindings_assign(_profile, _action, _code, _mode = "swap") {
    var _b = bindings_try(_profile, _action, _code, _mode);
    if (_b == undefined) return false;
    global.bindings = _b;
    return true;
}

/// @desc Vuelve a los valores por defecto un perfil. Si eso choca con el otro teclado (p. ej. después de un
///       intercambio entre teclados), el otro teclado también vuelve a los suyos.
function bindings_restore(_profile) {
    var _d = bindings_defaults();
    global.bindings[$ _profile] = _d[$ _profile];
    if (!bindings_valid(global.bindings)) {
        global.bindings.keyboard1 = _d.keyboard1;
        global.bindings.keyboard2 = _d.keyboard2;
    }
}

/// @desc ¿Se puede asignar esta tecla / botón? No las reservadas (red de seguridad y atajos fijos): Esc cancela,
///       Retroceso y Select son "irse", Shift une al Teclado 2, Alt es pantalla completa, F4 / F9 / F11 son atajos,
///       y Start del mando abre la pausa.
function bindings_capture_accepts(_profile, _code) {
    if (_profile == "gamepad") return _code != gp_start && _code != gp_select;
    static _reserved = [vk_escape, vk_backspace, vk_shift, vk_lshift, vk_rshift, vk_alt, vk_lalt, vk_ralt,
                        vk_f4, vk_f9, vk_f11];
    return !array_contains(_reserved, _code);
}

/// @desc Nombre para mostrar de una tecla o un botón del mando.
function input_code_name(_profile, _code) {
    if (_profile == "gamepad") {
        switch (_code) {
            case gp_face1: return "A"; case gp_face2: return "B"; case gp_face3: return "X"; case gp_face4: return "Y";
            case gp_shoulderl: return "LB"; case gp_shoulderr: return "RB"; case gp_shoulderlb: return "LT"; case gp_shoulderrb: return "RT";
            case gp_start: return "Start"; case gp_select: return "Select"; case gp_stickl: return "L3"; case gp_stickr: return "R3";
            case gp_padu: return text("keys.pad_up"); case gp_padd: return text("keys.pad_down");
            case gp_padl: return text("keys.pad_left"); case gp_padr: return text("keys.pad_right");
        }
        return text("keys.button", { n: _code });
    }
    if ((_code >= ord("A") && _code <= ord("Z")) || (_code >= ord("0") && _code <= ord("9"))) return chr(_code);
    if (_code >= vk_numpad0 && _code <= vk_numpad9) return "Num " + string(_code - vk_numpad0);
    if (_code >= vk_f1 && _code <= vk_f12) return "F" + string(_code - vk_f1 + 1);
    switch (_code) {
        case vk_space: return text("keys.space"); case vk_enter: return "Enter"; case vk_tab: return "Tab";
        case vk_shift: case vk_lshift: case vk_rshift: return "Shift";
        case vk_control: case vk_lcontrol: case vk_rcontrol: return "Ctrl";
        case vk_alt: case vk_lalt: case vk_ralt: return "Alt";
        case vk_left: return text("keys.left"); case vk_right: return text("keys.right");
        case vk_up: return text("keys.up"); case vk_down: return text("keys.down");
        case vk_backspace: return text("keys.backspace");
    }
    return text("keys.key", { n: _code });
}

/// @desc Nombres de todas las teclas de una acción, separados por " / " ("RT / RB"); sin tecla, "—".
function bindings_names(_profile, _action) {
    var _l = global.bindings[$ _profile][$ _action];
    if (array_length(_l) == 0) return text("controls.none");
    var _s = "";
    for (var i = 0; i < array_length(_l); i++) _s += ((i > 0) ? " / " : "") + input_code_name(_profile, _l[i]);
    return _s;
}

/// @desc Captura: qué tecla (perfil de teclado) o botón (perfil Mando) se apretó este frame, o undefined.
function bindings_capture_code(_profile) {
    if (_profile != "gamepad") {
        if (!keyboard_check_pressed(vk_anykey) || !bindings_capture_accepts(_profile, keyboard_lastkey)) return undefined;
        return keyboard_lastkey;
    }
    static _buttons = [gp_face1, gp_face2, gp_face3, gp_face4, gp_shoulderl, gp_shoulderr, gp_shoulderlb, gp_shoulderrb,
                       gp_start, gp_select, gp_stickl, gp_stickr];
    for (var g = 0; g < INPUT_GAMEPAD_SLOTS; g++) {
        if (!gamepad_is_connected(g)) continue;
        for (var i = 0; i < array_length(_buttons); i++) {
            if (gamepad_button_check_pressed(g, _buttons[i]) && bindings_capture_accepts(_profile, _buttons[i])) return _buttons[i];
        }
    }
    return undefined;
}
