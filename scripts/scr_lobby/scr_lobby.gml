/// @description Lógica de "quién juega": une dispositivos al lobby.
/// No sabe nada de UI ni de scr_match — solo mantiene global.match.players_joined.

/// <summary>
/// Reinicia la lista de jugadores unidos. Al arrancar el juego y al volver al menú principal.
/// </summary>
function lobby_reset() {
    global.match.players_joined = [];
    // Ajustes de la partida que elige el host en su PC (se leen al empezar, ver obj_lobby_controller).
    global.match.lobby_settings = {
        score_to_win:     MATCH_DEFAULT_SCORE_TO_WIN,
        rounds_per_block: MATCH_DEFAULT_ROUNDS_PER_BLOCK,
        max_players:      LOBBY_MAX_PLAYERS_DEFAULT,   // el host puede cambiarlo (1-8)
    };
}

/// @desc player_index del host. En local, el primero que se unió. En una partida LAN abierta aquí, el
///       primero que se unió EN ESTE EQUIPO (un jugador remoto puede haber entrado antes, pero no manda).
function lobby_host_index() {
    if (!net_is_host()) return LOBBY_HOST_INDEX;
    var _list = global.match.players_joined;
    for (var i = 0; i < array_length(_list); i++) if (_list[i].device_type != "net") return i;
    return LOBBY_HOST_INDEX;
}

/// @desc ¿Es el host? Todo lo que pide permiso de host pasa por aquí.
function lobby_is_host(_player_index) {
    return _player_index == lobby_host_index();
}

/// <summary>
/// ¿Ese dispositivo puntual ya está en la lista de unidos?
/// </summary>
function lobby_device_joined(_device_type, _device_index) {
    var _list = global.match.players_joined;
    for (var i = 0; i < array_length(_list); i++) {
        if (_list[i].device_type == _device_type && _list[i].device_index == _device_index) {
            return true;
        }
    }
    return false;
}

/// @desc Máximo de jugadores actual (el que el host tiene configurado).
function lobby_get_max_players() {
    return global.match.lobby_settings.max_players;
}

/// <summary>
/// ÚNICO lugar donde se crea la entrada de un jugador unido. Le asigna el primer
/// color libre de la paleta. Devuelve true si lo agregó, false si no hay lugar.
/// Respeta el límite ACTIVO (lobby_settings.max_players).
/// </summary>
function lobby_add_player(_device_type, _device_index) {
    var _max = lobby_get_max_players();
    if (array_length(global.match.players_joined) >= _max) return false;

    array_push(global.match.players_joined, {
        device_type:  _device_type,
        device_index: _device_index,
        color_index:  palette_first_free_index(),
        hat_index:    0,   // sin gorro
        ready:        false
    });
    net_players_changed();   // LAN: los clientes se enteran ya
    return true;
}

/// @desc Qué dispositivos de ESTE equipo apretaron el botón de unirse este frame (estén unidos o no):
///       [[device_type, device_index], ...]. Lo usan el lobby (local / host) y el cliente LAN.
function lobby_join_presses() {
    var _out = [];
    // Jugador teclado normal (WASD + espacio): uno solo posible.
    if (keyboard_check_pressed(LOBBY_JOIN_KEY)) array_push(_out, ["keyboard", 0]);
    // TEMPORAL: segundo teclado de testeo (flechas + numpad).
    if (keyboard_check_pressed(LOBBY_JOIN_KEY_TEST)) array_push(_out, ["keyboard2", 0]);
    // Celular (o PC con los botones táctiles prendidos): tocar la pantalla en cualquier lugar.
    if (touch_enabled() && global.touch.tapped) array_push(_out, ["touch", 0]);
    // Gamepads conectados (mismo botón que el salto: gp_face1).
    for (var g = 0; g < 12; g++) {
        if (gamepad_is_connected(g) && gamepad_button_check_pressed(g, gp_face1)) array_push(_out, ["gamepad", g]);
    }
    return _out;
}

/// <summary>
/// Une a los dispositivos nuevos que apretaron el botón de unirse (y, si esta es una partida LAN
/// abierta, a los jugadores remotos que lo pidieron). Respeta max_players.
/// Se llama una vez por Step desde el controlador del menú/lobby.
/// </summary>
/// <returns>Array con el player_index de cada jugador que se unió en este frame (suele estar vacío).</returns>
function lobby_scan_join() {
    var _new = [];
    net_host_scan_join(_new);   // jugadores remotos (scr_net): un dispositivo más
    var _presses = lobby_join_presses();
    for (var i = 0; i < array_length(_presses); i++) {
        var _p = _presses[i];
        if (!lobby_device_joined(_p[0], _p[1])) lobby_join_push(_new, _p[0], _p[1]);
    }
    return _new;
}

/// @desc ¿Es un jugador de RELLENO de los atajos de prueba (scr_debug_shortcuts)? No aprieta nada: los shows
///       le cuentan el SKIP como votado y en el podio vota lo mismo que el host, así uno solo puede probar.
function lobby_is_dummy(_player_index) {
    var _p = global.match.players_joined[_player_index];
    // LAN: un jugador cuyo equipo se desconectó (left) tampoco aprieta nada: cuenta igual que el relleno.
    return _p.device_type == "dummy" || (_p[$ "left"] ?? false);
}

/// @desc Cuántos jugadores siguen en la partida (sin contar los que se desconectaron).
function lobby_count_present() {
    var _n = 0;
    var _list = global.match.players_joined;
    for (var i = 0; i < array_length(_list); i++) if (!(_list[i][$ "left"] ?? false)) _n++;
    return _n;
}

/// @desc LAN: saca de la lista a los jugadores que se desconectaron. Solo al volver a la casa (todavía no
///       hay instancias en la room nueva, así que correr los índices no rompe nada).
function lobby_remove_left() {
    var _list = global.match.players_joined;
    for (var i = array_length(_list) - 1; i >= 0; i--) if (_list[i][$ "left"] ?? false) array_delete(_list, i, 1);
    net_players_changed();
}

/// @desc ¿Algún jugador unido apretó START (Enter / Start / botón táctil) este frame?
function lobby_any_start_pressed() {
    for (var i = 0; i < array_length(global.match.players_joined); i++) {
        if (get_player_input(i).start_pressed) return true;
    }
    return false;
}

/// @desc Agrega un jugador y, si entró, anota su player_index en _list. Devuelve si entró.
function lobby_join_push(_list, _device_type, _device_index) {
    if (!lobby_add_player(_device_type, _device_index)) return false;
    array_push(_list, array_length(global.match.players_joined) - 1);
    return true;
}

// =============================================================================
// SOFÁ Y ARRANQUE
// =============================================================================

/// @desc ¿Están TODOS los jugadores unidos sentados, y son al menos LOBBY_MIN_PLAYERS? (Los que
///       todavía no salieron del tubo no tienen instancia: no cuentan como sentados.)
function lobby_everyone_seated() {
    var _n = lobby_count_present();   // LAN: un desconectado no puede sentarse; no se lo espera
    return _n >= LOBBY_MIN_PLAYERS && lobby_count_seated() >= _n;
}

/// @desc Cuántos jugadores están sentados ahora.
function lobby_count_seated() {
    var _seated = 0;
    with (obj_player) if (state == PLAYER_STATE.SEATED) _seated++;
    return _seated;
}

/// @desc Valores para las {marcas} de las charlas de la TV del lobby (datafiles/tv_es.json).
function lobby_tv_tokens() {
    return { jugadores: array_length(global.match.players_joined), max: lobby_get_max_players() };
}

/// @desc Lo que la TV del lobby muestra (tv_program_lobby_wait): cuántos hay, cuántos sentados y
///       la cuenta regresiva en segundos (-1 = no está contando).
function lobby_tv_info() {
    var _c  = instance_find(obj_lobby_controller, 0);
    var _cd = (_c != noone && _c.start_timer < LOBBY_START_FRAMES) ? ceil(_c.start_timer / room_speed) : -1;
    return {
        joined:      array_length(global.match.players_joined),
        max_players: lobby_get_max_players(),
        seated:      lobby_count_seated(),
        countdown:   _cd
    };
}

/// @desc Todos se sentaron: arma el show de presentación y la cámara se acerca a la TV (si hay una;
///       si no, el show empieza directo). Ejecutar como obj_lobby_controller.
function lobby_begin_intro() {
    intro = net_show_create("intro", show_intro_create);   // LAN: el cliente arma el mismo (misma semilla)
    var _tv = instance_find(obj_tv, 0);
    if (_tv != noone) {
        camera_zoom_to(_tv.x + TV_SET_SCREEN_X, _tv.y + TV_SET_SCREEN_Y, TV_SET_SCREEN_W, TV_SET_SCREEN_H, LOBBY_ZOOM_FRAMES);
    }
    phase = LOBBY_PHASE.ZOOM;   // con o sin TV: camera_zoom_done() da true si no hay zoom
}

/// @desc ¿Ya empezó el show (zoom o pantalla completa)? Los jugadores se quedan quietos.
function lobby_show_running() {
    var _c = instance_find(obj_lobby_controller, 0);
    return _c != noone && _c.phase != LOBBY_PHASE.WAIT;
}

/// @desc En el lobby no se queda nadie muerto: a los LOBBY_RESPAWN_FRAMES vuelve a entrar por el
///       tubo (si no, nunca podría sentarse y la partida no arrancaría).
function lobby_respawn_dead() {
    with (obj_player) {
        if (state != PLAYER_STATE.DEAD || dead_frames < LOBBY_RESPAWN_FRAMES) continue;
        var _index = player_index;
        instance_destroy();
        lobby_tube_enqueue(_index);
    }
}

// =============================================================================
// LLEGADA POR EL TUBO (obj_lobby_tube)
// DECISIÓN: es el ÚNICO camino para aparecer en el lobby: los que se unieron en el menú y los que
// se unen ya en el lobby salen igual, de a uno, escupidos en ragdoll (Fase 5). Sin tubo en la
// room, se usan los spawn points de siempre.
// =============================================================================

/// @desc Pone a un jugador en la fila del tubo. Devuelve false si la room no tiene tubo.
function lobby_tube_enqueue(_player_index) {
    var _tube = instance_find(obj_lobby_tube, 0);
    if (_tube == noone) return false;
    array_push(_tube.queue, _player_index);
    return true;
}

/// @desc Crea al jugador en la boca del tubo y lo escupe en ragdoll (el gorro sale volando aparte:
///       lo tiene que ir a buscar). Lo llama el Step de obj_lobby_tube.
function lobby_tube_launch(_tube, _player_index) {
    var _dir = _tube.image_xscale;
    var _p = instance_create_layer(_tube.x, _tube.y, "layer_players", obj_player, { player_index: _player_index });
    with (_p) {
        facing = _dir;
        hsp = _dir * random_range(LOBBY_TUBE_HSP_MIN, LOBBY_TUBE_HSP_MAX);
        vsp = LOBBY_TUBE_VSP;
        player_ragdoll_enter();   // hereda hsp/vsp: sale volando y girando
    }
    fx_smoke_puff(_tube.x, _tube.y);
    audio_play_sfx(snd_shotgun_rack, 0.1);   // PLACEHOLDER: snd_tube_plop
}

// =============================================================================
// CAMBIOS DESDE LAS PCs DEL LOBBY
// DECISIÓN: todo cambio pasa por estas funciones, que revisan los permisos. En LAN/online
// serán lo que viaje por la red (el cliente pide, el host aplica).
// =============================================================================

/// @desc Cambia el color de un jugador al siguiente (o anterior) que nadie más use.
function lobby_set_color(_player_index, _dir) {
    var _p = global.match.players_joined[_player_index];
    var _n = array_length(global.player_palette);
    var _c = _p.color_index;
    repeat (_n - 1) {
        _c = (_c + _dir + _n) mod _n;
        if (!palette_is_taken(_c, _player_index)) { _p.color_index = _c; net_players_changed(); return; }
    }
}

/// @desc Cambia el gorro de un jugador (los gorros sí se pueden repetir).
function lobby_set_hat(_player_index, _dir) {
    var _p = global.match.players_joined[_player_index];
    var _n = hat_count();
    _p.hat_index = (_p.hat_index + _dir + _n) mod _n;
    net_players_changed();
    // Si ya está en la sala, se le cambia el gorro que lleva puesto en el momento.
    with (obj_player) if (player_index == _player_index) player_equip_lobby_hat();
}

/// @desc Cambia un ajuste de la partida. Solo el host; el valor queda dentro de su rango.
function lobby_set_setting(_requester, _key, _dir) {
    if (!lobby_is_host(_requester)) return;
    var _r = lobby_setting_range(_key);
    var _s = global.match.lobby_settings;
    _s[$ _key] = clamp(_s[$ _key] + _dir, _r[0], _r[1]);
}

/// @desc [mínimo, máximo] de cada ajuste. Agregar un ajuste = un case aquí + una opción en la PC.
function lobby_setting_range(_key) {
    switch (_key) {
        case "score_to_win":     return [LOBBY_SCORE_MIN,         LOBBY_SCORE_MAX];
        case "rounds_per_block": return [LOBBY_ROUNDS_MIN,        LOBBY_ROUNDS_MAX];
        case "max_players":      return [LOBBY_MAX_PLAYERS_MIN,   LOBBY_MAX_PLAYERS_MAX];
    }
    return [0, 0];
}

// --- Adaptadores para menu_option: (ctx) → texto y (ctx, dir, requester) → cambio ---
function lobby_color_text(_slot) {
    return global.player_palette[global.match.players_joined[_slot].color_index].name;
}
function lobby_color_step(_slot, _dir, _requester) {
    if (_requester == _slot) lobby_set_color(_slot, _dir);   // cada uno cambia SOLO lo suyo
}
function lobby_hat_text(_slot) {
    return hat_get_name(global.match.players_joined[_slot].hat_index);
}
function lobby_hat_step(_slot, _dir, _requester) {
    if (_requester == _slot) lobby_set_hat(_slot, _dir);
}
function lobby_setting_text(_key) {
    return string(global.match.lobby_settings[$ _key]);
}
function lobby_setting_step(_key, _dir, _requester) {
    lobby_set_setting(_requester, _key, _dir);
}
