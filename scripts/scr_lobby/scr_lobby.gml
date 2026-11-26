/// @description Lógica de "quién juega": une dispositivos al lobby.
/// No sabe nada de UI ni de scr_match — solo mantiene global.match.players_joined.

/// <summary>
/// Reinicia la lista de jugadores unidos. Al arrancar el juego y al volver al menú principal.
/// </summary>
function lobby_reset() {
    global.match.players_joined = [];
    house_pick_reset();   // selectores de perfil de la casa (scr_lobby_profiles)
    // Ajustes de la partida que elige el host en su PC (se leen al empezar, ver obj_lobby_controller).
    global.match.lobby_settings = {
        score_to_win:     MATCH_DEFAULT_SCORE_TO_WIN,
        rounds_per_block: MATCH_DEFAULT_ROUNDS_PER_BLOCK,
        max_players:      LOBBY_MAX_PLAYERS_DEFAULT,   // el host puede cambiarlo (1-8)
    };
}

/// @desc player_index del host. En local, el primero que se unió. En una partida LAN abierta aquí, el
///       primero que se unió EN ESTE EQUIPO (un jugador remoto puede haber entrado antes, pero no manda).
///       Salta a los ausentes (se fue, o su mando está desconectado): si no, nadie podría seguir desde el
///       podio ni tocar la PC del host hasta que vuelva.
function lobby_host_index() {
    var _list = global.match.players_joined;
    for (var i = 0; i < array_length(_list); i++) {
        if (lobby_is_away(_list[i])) continue;
        if (!net_is_host() || _list[i].device_type != "net") return i;
    }
    return LOBBY_HOST_INDEX;
}

/// @desc ¿Este jugador no está? Se fue (left: salió de la casa o su equipo LAN se desconectó) o se le
///       desconectó el mando (pad_lost: su mapache se queda quieto esperando que vuelva).
function lobby_is_away(_p) {
    return (_p[$ "left"] ?? false) || (_p[$ "pad_lost"] ?? false);
}

// =============================================================================
// ESTADO DEL JUGADOR (ícono sobre la cabeza y aviso arriba de la pantalla)
// =============================================================================

enum PLAYER_STATUS { NONE = -1, PAD_LOST = 0, CONN_LOST = 1 }   // = cuadro de spr_status_icons

/// @desc ¿Se le cortó la conexión LAN a su equipo (y se lo espera)? En el host: un jugador "net" marcado left.
///       En el cliente: la marca que mandó el host (conn_lost). Los que se FUERON de la casa no cuentan: no son "net".
function lobby_conn_lost(_p) {
    return (_p.device_type == "net" && (_p[$ "left"] ?? false)) || (_p[$ "conn_lost"] ?? false);
}

/// @desc Qué le pasa a un jugador: PLAYER_STATUS (la conexión manda sobre el mando).
function lobby_player_status(_player_index) {
    var _list = global.match.players_joined;
    if (_player_index < 0 || _player_index >= array_length(_list)) return PLAYER_STATUS.NONE;
    var _p = _list[_player_index];
    if (lobby_conn_lost(_p)) return PLAYER_STATUS.CONN_LOST;
    if (_p[$ "pad_lost"] ?? false) return PLAYER_STATUS.PAD_LOST;
    return PLAYER_STATUS.NONE;
}

/// @desc Draw de obj_player: el ícono de estado (mando tachado / Wi-Fi tachado) sobre la cabeza, titilando
///       suave: así se entiende que está ESPERANDO, no quieto a propósito.
function player_draw_status_icon() {
    var _s = lobby_player_status(player_index);
    if (_s == PLAYER_STATUS.NONE) return;
    var _a = lerp(STATUS_ICON_ALPHA_MIN, 1, 0.5 + 0.5 * dsin(current_time * STATUS_ICON_BLINK_SPEED));
    draw_sprite_ext(spr_status_icons, _s, x, bbox_top - STATUS_ICON_GAP, 1, 1, 0, c_white, _a);
}

/// @desc ¿Es el host? Todo lo que pide permiso de host pasa por aquí.
function lobby_is_host(_player_index) {
    return _player_index == lobby_host_index();
}

/// <summary>
/// ¿Ese dispositivo puntual ya está en la lista de unidos?
/// </summary>
function lobby_device_joined(_device_type, _device_index) {
    return lobby_find_device(_device_type, _device_index) >= 0;
}

/// @desc player_index del jugador que usa ese dispositivo, o -1. Los que se fueron (left) no cuentan:
///       su dispositivo queda libre para volver a unirse.
function lobby_find_device(_device_type, _device_index) {
    var _list = global.match.players_joined;
    for (var i = 0; i < array_length(_list); i++) {
        var _p = _list[i];
        if (_p.device_type == _device_type && _p.device_index == _device_index && !(_p[$ "left"] ?? false)) return i;
    }
    return -1;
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
    if (lobby_count_present() >= lobby_get_max_players()) return false;   // los que se fueron no ocupan lugar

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
    return input_join_presses();   // leer los dispositivos es cosa de la capa de input (scr_player_input)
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
    // Un ausente (se fue, o se le desconectó el mando) tampoco aprieta nada: cuenta igual que el relleno,
    // así no traba el SKIP de los shows ni la votación del podio.
    return _p.device_type == "dummy" || lobby_is_away(_p);
}

/// @desc Cuántos jugadores siguen en la partida (sin contar los que se desconectaron).
function lobby_count_present() {
    var _n = 0;
    var _list = global.match.players_joined;
    for (var i = 0; i < array_length(_list); i++) if (!(_list[i][$ "left"] ?? false)) _n++;
    return _n;
}

/// @desc Cuántos pueden jugar AHORA (sin los que se fueron ni los que tienen el mando desconectado).
function lobby_count_active() {
    var _n = 0;
    var _list = global.match.players_joined;
    for (var i = 0; i < array_length(_list); i++) if (!lobby_is_away(_list[i])) _n++;
    return _n;
}

/// @desc Saca de la lista a los que se fueron (left). Se llama donde correr los índices no rompe nada: en el
///       menú, al volver a la casa y al empezar la partida desde la casa. Por las dudas, renumera a los
///       mapaches que todavía existan (y borra el de quien se fue), así ninguno queda con un índice viejo.
function lobby_remove_left() {
    var _list = global.match.players_joined;
    var _n = array_length(_list);
    var _new_index = array_create(_n, -1);
    var _k = 0;
    for (var i = 0; i < _n; i++) if (!(_list[i][$ "left"] ?? false)) _new_index[i] = _k++;
    if (_k == _n) return;   // nadie se fue

    with (obj_player) {
        var _ni = (player_index < _n) ? _new_index[player_index] : -1;
        if (_ni < 0) instance_destroy(); else player_index = _ni;
    }
    for (var i = _n - 1; i >= 0; i--) if (_new_index[i] < 0) array_delete(_list, i, 1);
    net_players_changed();
}

// =============================================================================
// MANDOS QUE SE DESCONECTAN Y JUGADORES QUE SE VAN
// =============================================================================

/// @desc Begin Step (obj_game_manager), antes de que nadie lea input. Reconecta mandos (A en un mando libre)
///       y anota en cada jugador si su mando está desconectado (pad_lost), para que no trabe a nadie.
///       En el cliente LAN solo reconecta a SUS jugadores locales: la lista es del host.
function lobby_devices_update() {
    if (net_is_client()) { gamepad_rebind_lost(global.net.local_players); return; }
    var _list = global.match.players_joined;
    if (gamepad_rebind_lost(_list)) net_players_changed();
    for (var i = 0; i < array_length(_list); i++) {
        var _p = _list[i];
        if (_p.device_type == "dummy" || (_p[$ "left"] ?? false)) continue;
        var _lost = get_player_input(i).pad_lost;   // un mando local, o el de un jugador LAN (llega en su input)
        if (_lost != (_p[$ "pad_lost"] ?? false)) { _p.pad_lost = _lost; net_players_changed(); }
    }
}

/// @desc Un jugador se va (de la casa o del menú): queda marcado left y su mapache desaparece soltando lo
///       que tenía. Su lugar se libera; el índice se corre recién en lobby_remove_left.
function lobby_leave(_player_index) {
    global.match.players_joined[_player_index].left = true;
    with (obj_player) {
        if (player_index != _player_index) continue;
        if (using != noone && instance_exists(using)) interact_end(using, id);   // ropero / PC / sofá
        player_drop_item(0, 0, 0);
        player_unequip_drop_all();
        fx_smoke_puff(x, y);
        instance_destroy();
    }
    var _tube = instance_find(obj_lobby_tube, 0);   // si todavía esperaba para salir del tubo
    if (_tube != noone) {
        var _k = array_get_index(_tube.queue, _player_index);
        if (_k >= 0) array_delete(_tube.queue, _k, 1);
    }
    net_players_changed();
}

/// @desc Casa: quien MANTIENE "irse" LOBBY_LEAVE_FRAMES se va. Ejecutar como obj_lobby_controller (leave_hold).
///       DECISIÓN: mantener y no apretar, para que no pase sin querer. Los jugadores LAN no se van así
///       (su equipo tendría que volver a pedir lugar; ver contexto_mando.md, pendientes).
function lobby_scan_leave() {
    var _list = global.match.players_joined;
    for (var i = 0; i < array_length(_list); i++) {
        if (array_length(leave_hold) <= i) leave_hold[i] = 0;
        var _p = _list[i];
        var _ok = _p.device_type != "net" && !lobby_is_dummy(i) && !player_input_blocked(i) && get_player_input(i).leave_held;
        // En ragdoll no: el cuerpo es de las piezas del cadáver y hay que esperar a que se levante.
        with (obj_player) if (player_index == i && state == PLAYER_STATE.RAGDOLL) _ok = false;
        leave_hold[i] = _ok ? leave_hold[i] + 1 : 0;
        if (leave_hold[i] >= LOBBY_LEAVE_FRAMES) { leave_hold[i] = 0; lobby_leave(i); }
    }
}

/// @desc Draw de obj_player: barrita sobre la cabeza que se llena mientras mantiene "irse".
function player_draw_leave_bar() {
    var _t = lobby_leave_progress(player_index);
    if (_t <= 0) return;
    var _x0 = x - LOBBY_LEAVE_BAR_W / 2;
    var _y0 = bbox_top - LOBBY_LEAVE_BAR_GAP;
    draw_rectangle_colour(_x0 - 1, _y0 - 1, _x0 + LOBBY_LEAVE_BAR_W, _y0 + 2, c_black, c_black, c_black, c_black, false);
    draw_rectangle_colour(_x0, _y0, _x0 + (LOBBY_LEAVE_BAR_W - 1) * _t, _y0 + 1, c_red, c_red, c_red, c_red, false);
}

/// @desc Avance de "mantener para irse" de un jugador (0-1), para dibujarlo. 0 si no está apretando.
function lobby_leave_progress(_player_index) {
    var _c = instance_find(obj_lobby_controller, 0);
    if (_c == noone || array_length(_c.leave_hold) <= _player_index) return 0;
    return _c.leave_hold[_player_index] / LOBBY_LEAVE_FRAMES;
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
    var _n = lobby_count_active();   // un ausente (LAN o mando desconectado) no puede sentarse; no se lo espera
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
    return { jugadores: lobby_count_present(), max: lobby_get_max_players() };
}

/// @desc Lo que la TV del lobby muestra (tv_program_lobby_wait): cuántos hay, cuántos sentados y
///       la cuenta regresiva en segundos (-1 = no está contando).
function lobby_tv_info() {
    var _c  = instance_find(obj_lobby_controller, 0);
    var _cd = (_c != noone && _c.start_timer < LOBBY_START_FRAMES) ? ceil(_c.start_timer / room_speed) : -1;
    return {
        joined:      lobby_count_present(),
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
        if (!palette_is_taken(_c, _player_index)) { _p.color_index = _c; net_players_changed(); lobby_profile_remember(_player_index); return; }
    }
}

/// @desc Cambia el gorro de un jugador al siguiente (o anterior) de los que TIENE (los gorros sí se pueden repetir).
function lobby_set_hat(_player_index, _dir) {
    var _p = global.match.players_joined[_player_index];
    _p.hat_index = hat_cycle(player_owned_hats(_player_index), _p.hat_index, _dir);
    lobby_profile_remember(_player_index);   // con perfil: queda guardado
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

/// @desc Casa del HOST de una partida LAN: la IP de este equipo, para que los demás se unan (Draw GUI).
function lobby_draw_host_info() {
    if (!net_is_host()) return;
    var _ip = global.net.my_ip;
    var _where = text(touch_is_mobile() ? "host.where_phone" : "host.where_pc");
    ui_draw_body(text("host.my_ip", { ip: (_ip != "") ? _ip : text("host.find_ip", { where: _where }) }), 0.22, MENU_COLOR);
    ui_draw_body(text("host.other_device"), 0.27);
}
