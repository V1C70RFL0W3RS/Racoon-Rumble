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

    if (_type == "keyboard") {
        // Teclado (sin mouse): A/D mover, W/S arriba/abajo, Espacio saltar, C agarrar/tirar, V disparar,
        // X ragdoll.
        _input.move_x       = keyboard_check(ord("D")) - keyboard_check(ord("A"));
        _input.jump_pressed = keyboard_check_pressed(vk_space);
        _input.jump_held    = keyboard_check(vk_space);
        _input.fire_pressed = keyboard_check_pressed(ord("V"));
        _input.fire_held    = keyboard_check(ord("V"));
        _input.grab_pressed = keyboard_check_pressed(ord("C"));
        _input.ragdoll_pressed = keyboard_check_pressed(ord("X"));
        _input.up_held      = keyboard_check(ord("W"));
        _input.down_held    = keyboard_check(ord("S"));
        _input.start_pressed = keyboard_check_pressed(vk_enter) && !keyboard_check(vk_alt);   // Alt+Enter = pantalla completa
        _input.leave_held    = keyboard_check(vk_backspace);

    } else if (_type == "keyboard2") {
        // TEMPORAL: segundo jugador de testeo, mismo teclado (flechas + numpad).
        _input.move_x       = keyboard_check(vk_right) - keyboard_check(vk_left);
        _input.jump_pressed = keyboard_check_pressed(vk_numpad0);
        _input.jump_held    = keyboard_check(vk_numpad0);
        _input.fire_pressed = keyboard_check_pressed(vk_numpad2);
        _input.fire_held    = keyboard_check(vk_numpad2);
        _input.grab_pressed = keyboard_check_pressed(vk_numpad1);
        _input.ragdoll_pressed = keyboard_check_pressed(vk_numpad3);
        _input.up_held      = keyboard_check(vk_up);
        _input.down_held    = keyboard_check(vk_down);
        _input.start_pressed = keyboard_check_pressed(vk_enter) && !keyboard_check(vk_alt);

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
    _input.move_x          = gamepad_dir_x(_gp);
    _input.up_held         = (_dy < 0);
    _input.down_held       = (_dy > 0);
    _input.jump_pressed    = gamepad_button_check_pressed(_gp, INPUT_PAD_JUMP);
    _input.jump_held       = gamepad_button_check(_gp, INPUT_PAD_JUMP);
    _input.fire_pressed    = gamepad_button_check_pressed(_gp, INPUT_PAD_FIRE) || gamepad_button_check_pressed(_gp, INPUT_PAD_FIRE_ALT);
    _input.fire_held       = gamepad_button_check(_gp, INPUT_PAD_FIRE)         || gamepad_button_check(_gp, INPUT_PAD_FIRE_ALT);
    _input.grab_pressed    = gamepad_button_check_pressed(_gp, INPUT_PAD_GRAB);
    _input.ragdoll_pressed = gamepad_button_check_pressed(_gp, INPUT_PAD_RAGDOLL);
    _input.start_pressed   = gamepad_button_check_pressed(_gp, INPUT_PAD_START);
    _input.leave_held      = gamepad_button_check(_gp, INPUT_PAD_LEAVE);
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