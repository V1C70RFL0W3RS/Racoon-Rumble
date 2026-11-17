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
        start_pressed: false   // Enter / Start: confirmar (p. ej. el host sigue desde el podio)
    };
}

/// @description scr_player_input — devuelve un struct con el input de ESTE frame para un jugador dado.
/// Único lugar que conoce teclado, mando y táctil: el resto del juego solo lee este struct.
/// @param {real} player_index

function get_player_input(player_index) {
    // El dispositivo no se deduce de player_index: se consulta en la lista
    // armada durante el lobby (ver scr_lobby).
    var _device = global.match.players_joined[player_index];
    return input_read_device(_device.device_type, _device.device_index);
}

/// @desc Input de ESTE frame de un dispositivo. Lo usan get_player_input y el cliente LAN (que
///       manda al host lo que aprietan sus jugadores, scr_net_sync).
function input_read_device(_type, _index) {
    var _input = input_empty();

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
        var _gp = _index; // viene guardado directo, no es player_index - 1
        if (gamepad_is_connected(_gp)) {
            // Movimiento digital con zona muerta: un stick gastado no mueve al jugador solo.
            var _ax = gamepad_axis_value(_gp, gp_axislh);
            _input.move_x       = (abs(_ax) > INPUT_STICK_DEADZONE) ? sign(_ax) : 0;

            var _ay = gamepad_axis_value(_gp, gp_axislv);
            _input.up_held      = (_ay < -0.5);
            _input.down_held    = (_ay >  0.5);

            _input.jump_pressed = gamepad_button_check_pressed(_gp, gp_face1);
            _input.jump_held    = gamepad_button_check(_gp, gp_face1);
            _input.fire_pressed = gamepad_button_check_pressed(_gp, gp_shoulderrb);
            _input.fire_held    = gamepad_button_check(_gp, gp_shoulderrb);
            _input.grab_pressed = gamepad_button_check_pressed(_gp, gp_face3);
            _input.ragdoll_pressed = gamepad_button_check_pressed(_gp, gp_face4);   // Y / Triángulo
            _input.start_pressed   = gamepad_button_check_pressed(_gp, gp_start);
        }
    }

    return _input;
}