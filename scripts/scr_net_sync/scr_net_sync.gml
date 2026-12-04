/// @file scr_net_sync
/// RED LAN, lo que viaja CADA FRAME por UDP (ADR-007). Los mensajes importantes están en scr_net.
///
///  - INPUT (cliente → host, cada frame): lo que aprieta cada jugador de ese equipo. Los botones
///    "apretado este frame" viajan como CONTADORES: si se pierde un paquete, el siguiente igual trae
///    el contador cambiado y el host no se pierde el salto.
///  - FOTO DEL MUNDO (host → clientes, cada NET_SNAPSHOT_FRAMES): todas las instancias que se ven
///    (jugadores, agarrables, balas) con los campos que su Draw necesita, más los efectos y sonidos
///    que pasaron. Es una foto COMPLETA (no diferencias): si se pierde una, la siguiente la reemplaza.
///  - En el cliente, esas instancias son MARIONETAS: los mismos objetos de siempre, con su Draw de
///    siempre, pero su Step no corre (`if (net_is_client()) exit;`): no simulan, solo se dibujan.
///
/// Agregar un objeto que se vea en el cliente = sumarlo a net_sync_roots y darle sus campos en
/// net_sync_fields. Nada más.

enum NET_PKT { INPUT = 1, SNAPSHOT = 2 }

// Botones que viajan como contador de pulsaciones (orden fijo: es el formato del paquete).
#macro NET_PRESS_NAMES ["jump_pressed", "fire_pressed", "grab_pressed", "ragdoll_pressed", "start_pressed"]

// =============================================================================
// QUÉ SE SINCRONIZA
// Tipos de campo: "F" número interpolado, "A" ángulo interpolado, "f" número, "i" entero,
//                 "b" sí/no, "a" asset (sprite), "r" instancia (otra marioneta), "R" lista de instancias,
//                 "s" texto, "j" datos (JSON; se convierten solo si cambiaron)
// =============================================================================

/// @desc Objetos raíz que viajan (con todos sus hijos).
function net_sync_roots() {
    static _roots = [obj_player, obj_holdable, obj_projectile, obj_lobby_controller, obj_show_director, obj_interactable,
                     obj_podium_controller];
    return _roots;
}

/// @desc Campos de un objeto: [[nombre, tipo], ...]. Se arma una vez por objeto y se guarda.
function net_sync_fields(_obj) {
    static _cache = {};
    _obj = real(_obj);   // llega como asset (host) o como número (cliente)
    var _key = string(_obj);
    if (struct_exists(_cache, _key)) return _cache[$ _key];

    var _f = [["x", "F"], ["y", "F"], ["depth", "i"], ["visible", "b"], ["sprite_index", "a"],
              ["image_index", "f"], ["image_alpha", "f"], ["image_xscale", "f"], ["image_yscale", "f"]];
    if (_obj == real(obj_player)) {
        _f = array_concat(_f, [["player_index", "i"], ["facing", "i"], ["state", "i"], ["held_item", "r"],
             ["hovering", "b"], ["sliding", "b"], ["aim_up", "b"], ["arm_raise", "f"],
             ["ammo_pips_timer", "i"], ["equipped", "j"],
             ["using", "r"], ["menu_cursor", "j"], ["seat", "i"]]);   // ropero / PC / sofá: su menú y su asiento
    } else if (_obj == real(obj_lobby_controller)) {
        // Cuenta regresiva y fase (espera / zoom / show): la TV y la interfaz del cliente la leen.
        _f = array_concat(_f, [["phase", "i"], ["start_timer", "i"]]);
    } else if (_obj == real(obj_podium_controller)) {
        // Fase (jugar / foto / periódico / votar), destello y votos. La foto la saca cada equipo de su
        // pantalla y La Gaceta se arma con la semilla del host (obj_podium_controller, Step).
        _f = array_concat(_f, [["phase", "i"], ["flash", "i"], ["paper_t", "i"], ["continue_timer", "i"],
             ["votes", "j"], ["vote_timer", "i"]]);
    } else if (_obj == real(obj_show_director)) {
        // Qué show es (el cliente lo arma igual: net_show_create) y los carteles de SKIP de cada uno.
        _f = array_concat(_f, [["net_tag", "s"], ["skip_votes", "j"], ["hand_shake", "j"]]);
    } else if (_obj == real(obj_interactable) || object_is_ancestor(_obj, obj_interactable)) {
        _f = array_concat(_f, [["users", "R"]]);   // quién lo usa (cada uno ve su menú sobre la cabeza)
    } else if (_obj == real(obj_projectile)) {
        _f = array_concat(_f, [["hsp", "f"], ["vsp", "f"], ["start_x", "f"], ["start_y", "f"],
             ["trail_length", "f"], ["trail_width", "f"], ["trail_invert", "b"], ["trail_color", "i"],
             ["image_angle", "f"]]);
    } else if (_obj == real(obj_holdable) || object_is_ancestor(_obj, obj_holdable)) {
        _f = array_concat(_f, [["angle", "A"], ["holder", "r"], ["color_index", "i"], ["body_of", "r"],
             ["held_angle", "f"], ["held_facing", "i"]]);
        if (_obj == real(obj_weapon)) {
            _f = array_concat(_f, [["weapon_id", "i"], ["kick", "f"], ["recoil_back", "f"],
                 ["dry_flash", "i"], ["ammo", "i"]]);
        } else if (_obj == real(obj_corpse_piece)) {
            _f = array_concat(_f, [["piece_frame", "i"], ["partner", "r"]]);
        }
    }
    _cache[$ _key] = _f;
    return _f;
}

/// @desc Un valor cualquiera pasado a datos simples (los assets e instancias pasan a número), para JSON.
function net_plain(_v) {
    if (is_array(_v)) {
        var _a = array_create(array_length(_v));
        for (var i = 0; i < array_length(_v); i++) _a[i] = net_plain(_v[i]);
        return _a;
    }
    if (is_struct(_v)) {
        var _s = {};
        var _names = struct_get_names(_v);
        for (var i = 0; i < array_length(_names); i++) _s[$ _names[i]] = net_plain(_v[$ _names[i]]);
        return _s;
    }
    if (typeof(_v) == "ref") return real(_v);
    return _v;
}

// =============================================================================
// ESCRIBIR Y LEER CAMPOS
// =============================================================================

function net_write_value(_b, _type, _v) {
    switch (_type) {
        case "F": case "A": case "f": buffer_write(_b, buffer_f32, _v); break;
        case "i": buffer_write(_b, buffer_s32, round(_v)); break;
        case "b": buffer_write(_b, buffer_u8, _v ? 1 : 0); break;
        case "a": buffer_write(_b, buffer_s32, real(_v)); break;
        case "r": buffer_write(_b, buffer_s32, instance_exists(_v) ? real(_v) : -1); break;
        case "R":
            buffer_write(_b, buffer_u8, array_length(_v));
            for (var i = 0; i < array_length(_v); i++) buffer_write(_b, buffer_s32, instance_exists(_v[i]) ? real(_v[i]) : -1);
            break;
        case "s": buffer_write(_b, buffer_string, string(_v)); break;
        case "j": buffer_write(_b, buffer_string, json_stringify(net_plain(_v))); break;
    }
}

function net_read_value(_b, _type) {
    switch (_type) {
        case "F": case "A": case "f": return buffer_read(_b, buffer_f32);
        case "i": case "a": case "r": return buffer_read(_b, buffer_s32);
        case "b": return buffer_read(_b, buffer_u8) == 1;
        case "j": case "s": return buffer_read(_b, buffer_string);   // "j": net_puppet_apply lo convierte si cambió
        case "R":
            var _ids = array_create(buffer_read(_b, buffer_u8));
            for (var i = 0; i < array_length(_ids); i++) _ids[i] = buffer_read(_b, buffer_s32);
            return _ids;
    }
    return 0;
}

// =============================================================================
// INPUT DE LOS JUGADORES REMOTOS
// =============================================================================

/// @desc Cliente, cada frame: manda lo que aprieta cada jugador de este equipo que ya tiene lugar.
function net_client_send_input() {
    var _n = global.net;
    var _lp = _n.local_players;
    var _b = _n.out;
    buffer_seek(_b, buffer_seek_start, 0);
    buffer_write(_b, buffer_u8, NET_PKT.INPUT);
    buffer_write(_b, buffer_u32, current_time);   // el host lo devuelve en la foto: así se mide el ping
    var _count_at = buffer_tell(_b);
    buffer_write(_b, buffer_u8, 0);
    var _count = 0;
    var _names = NET_PRESS_NAMES;
    for (var i = 0; i < array_length(_lp); i++) {
        var _p = _lp[i];
        if (_p.key < 0) continue;
        // Eligiendo perfil (scr_lobby_profiles): su mapache se queda quieto.
        var _in = house_input_blocked([_p.device_type, _p.device_index]) ? input_empty() : input_read_device(_p.device_type, _p.device_index);
        buffer_write(_b, buffer_u16, _p.key);
        buffer_write(_b, buffer_s8, _in.move_x);
        buffer_write(_b, buffer_u8, _in.jump_held | (_in.fire_held << 1) | (_in.up_held << 2) | (_in.down_held << 3)
                                    | (_in.pad_lost << 4));   // su mando se desconectó: el host no lo espera
        for (var k = 0; k < array_length(_names); k++) {
            if (_in[$ _names[k]]) _p.presses[k] = (_p.presses[k] + 1) mod 256;
            buffer_write(_b, buffer_u8, _p.presses[k]);
        }
        _count++;
    }
    if (_count == 0) return;
    buffer_poke(_b, _count_at, buffer_u8, _count);
    network_send_udp(_n.udp_game, _n.host_ip, NET_PORT_UDP, _b, buffer_tell(_b));
    _n.stat_out++;
}

/// @desc Línea de diagnóstico de la red (arriba a la izquierda, solo con DEBUG_SHORTCUTS): rol, equipos,
///       paquetes UDP mandados y recibidos, y marionetas. Si "recibidos" no sube, el UDP no llega.
function net_draw_debug() {
    var _n = global.net;
    if (!DEBUG_SHORTCUTS || _n.role == NET_ROLE.OFFLINE || room == rm_menu) return;
    // fps = los que logra (tope 60); cpu = los que podría si no hubiera tope (< 60 = le falta CPU).
    var _l1 = ((_n.role == NET_ROLE.HOST) ? "HOST" : "CLIENTE") + " | " + string(fps) + " fps (cpu " + string(floor(fps_real)) + ")";
    if (_n.role == NET_ROLE.CLIENT) _l1 += " | ping " + ((_n.ping < 0) ? "?" : string(round(_n.ping)) + " ms");
    var _l2 = "UDP mandados " + string(_n.stat_out) + " recibidos " + string(_n.stat_in);
    _l2 += (_n.role == NET_ROLE.HOST) ? " | equipos " + string(variable_struct_names_count(_n.clients))
                                      : " | marionetas " + string(variable_struct_names_count(_n.puppets));
    draw_set_font(fnt_body);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _s = ui_scale();
    var _x = display_get_gui_width() * 0.04;
    draw_text_transformed_colour(_x, 8, _l1, _s, _s, 0, c_yellow, c_yellow, c_yellow, c_yellow, 1);
    draw_text_transformed_colour(_x, 8 + string_height("M") * _s, _l2, _s, _s, 0, c_yellow, c_yellow, c_yellow, c_yellow, 1);
}

/// @desc Host: llegó un paquete de input. De ahí se aprende a dónde mandarle la foto del mundo (la IP
///       y el puerto de ESTE paquete UDP).
///       DECISIÓN: no se compara con la IP de la conexión TCP: en Android la de TCP puede llegar como
///       "::ffff:192.168.x.x" y la de UDP como "192.168.x.x", y nunca coincidían (el celular no recibía nada).
function net_host_read_input(_b, _ip, _port) {
    var _n = global.net;
    _n.stat_in++;
    var _stamp = buffer_read(_b, buffer_u32);
    var _count = buffer_read(_b, buffer_u8);
    var _np = array_length(NET_PRESS_NAMES);
    repeat (_count) {
        var _key  = buffer_read(_b, buffer_u16);
        var _mx   = buffer_read(_b, buffer_s8);
        var _held = buffer_read(_b, buffer_u8);
        var _cnt  = array_create(_np);
        for (var k = 0; k < _np; k++) _cnt[k] = buffer_read(_b, buffer_u8);

        var _c = _n.clients[$ string(net_key_socket(_key))];
        if (_c == undefined) continue;
        _c.udp_ip   = _ip;
        _c.udp_port = _port;
        _c.echo     = _stamp;
        _c.heard = current_time;

        var _r = _n.inputs[$ string(_key)];
        if (_r == undefined) {
            // Primer paquete: lo ya contado no cuenta como pulsación.
            _r = { move_x: 0, held: 0, cnt: _cnt, seen: array_create(_np), pressed: array_create(_np, false) };
            array_copy(_r.seen, 0, _cnt, 0, _np);
            _n.inputs[$ string(_key)] = _r;
        }
        _r.move_x = _mx;
        _r.held   = _held;
        _r.cnt    = _cnt;
    }
}

/// @desc Host, Begin Step: "apretado este frame" = el contador cambió desde el frame anterior.
///       Se calcula UNA vez por frame (get_player_input se puede llamar varias veces por frame).
function net_host_tick_inputs() {
    var _in = global.net.inputs;
    var _keys = struct_get_names(_in);
    for (var i = 0; i < array_length(_keys); i++) {
        var _r = _in[$ _keys[i]];
        for (var k = 0; k < array_length(_r.cnt); k++) {
            _r.pressed[k] = (_r.cnt[k] != _r.seen[k]);
            _r.seen[k] = _r.cnt[k];
        }
    }
}

/// @desc get_player_input de un jugador "net": lo último que mandó su equipo.
function net_fill_input(_key, _input) {
    var _r = global.net.inputs[$ string(_key)];
    if (_r == undefined) return;
    _input.move_x    = _r.move_x;
    _input.jump_held = (_r.held & 1) != 0;
    _input.fire_held = (_r.held & 2) != 0;
    _input.up_held   = (_r.held & 4) != 0;
    _input.down_held = (_r.held & 8) != 0;
    _input.pad_lost  = (_r.held & 16) != 0;
    var _names = NET_PRESS_NAMES;
    for (var k = 0; k < array_length(_names); k++) _input[$ _names[k]] = _r.pressed[k];
}

// =============================================================================
// EFECTOS Y SONIDOS (cosméticos)
// En el host, cada efecto "hoja" (partículas, restos, sonido) se anota además de hacerse; viaja con la
// próxima foto y el cliente llama a la MISMA función. Se anotan solo las hojas (las que no llaman a
// otras anotadas), así un efecto compuesto (p. ej. fx_armor_break) no se repite en el cliente.
// =============================================================================

/// @desc Anota un efecto para los clientes. Llamar al principio de la función hoja, en el host:
///       `if (net_is_host()) net_cosmetic(fx_smoke_puff, [_x, _y]);`
function net_cosmetic(_fn, _args) {
    if (variable_struct_names_count(global.net.clients) == 0) return;
    array_push(global.net.cosmetics, [real(_fn), net_plain(_args)]);
}

/// @desc Cliente: hace los efectos que llegaron en una foto.
function net_client_play_cosmetics(_list) {
    if (!is_array(_list)) return;
    for (var i = 0; i < array_length(_list); i++) {
        var _e = _list[i];
        if (is_array(_e) && array_length(_e) == 2) script_execute_ext(_e[0], _e[1]);
    }
}

// =============================================================================
// FOTO DEL MUNDO
// =============================================================================

/// @desc Host, End Step: cada NET_SNAPSHOT_FRAMES arma la foto y la manda a cada cliente que ya
///       mandó input (así se sabe su puerto UDP).
function net_host_send_snapshot() {
    var _n = global.net;
    if (++_n.snap_timer < NET_SNAPSHOT_FRAMES) return;
    _n.snap_timer = 0;

    var _targets = [];
    var _keys = struct_get_names(_n.clients);
    for (var i = 0; i < array_length(_keys); i++) {
        var _c = _n.clients[$ _keys[i]];
        if (_c.udp_port >= 0) array_push(_targets, _c);
    }
    if (array_length(_targets) == 0) { _n.cosmetics = []; return; }

    var _b = _n.out;
    buffer_seek(_b, buffer_seek_start, 0);
    buffer_write(_b, buffer_u8, NET_PKT.SNAPSHOT);
    buffer_write(_b, buffer_u32, ++_n.snap_seq);
    buffer_write(_b, buffer_s32, real(room));
    var _echo_at = buffer_tell(_b);
    buffer_write(_b, buffer_u32, 0);   // eco del último input de CADA cliente (se completa al mandar)
    // Estado de la ronda (cuenta regresiva, el ganador y su frase, y si los mejores momentos graban): cambia cada frame.
    var _m = global.match;
    buffer_write(_b, buffer_s8,  _m[$ "state"] ?? -1);
    buffer_write(_b, buffer_s32, _m[$ "timer"] ?? 0);
    buffer_write(_b, buffer_s8,  _m[$ "winner"] ?? -1);
    buffer_write(_b, buffer_u16, _m[$ "round_phrase"] ?? 0);   // frase del cartel del ganador (scr_round_intro)
    var _count_at = buffer_tell(_b);
    buffer_write(_b, buffer_u16, 0);
    var _count = 0;
    var _roots = net_sync_roots();
    for (var r = 0; r < array_length(_roots); r++) {
        with (_roots[r]) {
            var _f = net_sync_fields(object_index);
            buffer_write(_b, buffer_s32, real(id));
            buffer_write(_b, buffer_u16, real(object_index));
            for (var k = 0; k < array_length(_f); k++) net_write_value(_b, _f[k][1], variable_instance_get(id, _f[k][0]));
            _count++;
        }
    }
    buffer_poke(_b, _count_at, buffer_u16, _count);
    buffer_write(_b, buffer_string, array_length(_n.cosmetics) > 0 ? json_stringify(_n.cosmetics) : "");
    _n.cosmetics = [];

    var _size = buffer_tell(_b);
    for (var i = 0; i < array_length(_targets); i++) {
        buffer_poke(_b, _echo_at, buffer_u32, _targets[i].echo);
        network_send_udp(_n.udp_game, _targets[i].udp_ip, _targets[i].udp_port, _b, _size);
        _n.stat_out++;
    }
}

/// @desc Cliente: llegó una foto. Crea, actualiza o borra marionetas.
function net_client_read_snapshot(_b) {
    var _n = global.net;
    var _seq  = buffer_read(_b, buffer_u32);
    var _room = buffer_read(_b, buffer_s32);
    var _echo = buffer_read(_b, buffer_u32);
    var _state  = buffer_read(_b, buffer_s8);
    var _timer  = buffer_read(_b, buffer_s32);
    var _winner = buffer_read(_b, buffer_s8);
    var _phrase = buffer_read(_b, buffer_u16);
    _n.stat_in++;
    // Ping = ida y vuelta: el host devuelve la hora (de ESTE equipo) del último input que le llegó.
    if (_echo > 0) _n.ping = (_n.ping < 0) ? current_time - _echo : lerp(_n.ping, current_time - _echo, 0.1);
    if (_seq <= _n.snap_seq || _room != real(room)) return;   // vieja, desordenada o de otra room
    _n.snap_seq = _seq;
    if (_state >= 0) {
        global.match.state  = _state;
        global.match.timer  = _timer;
        global.match.winner = _winner;
        global.match.round_phrase = _phrase;
    }

    // Primero se borran las instancias PROPIAS del cliente (las que trae la room): ANTES de crear las
    // marionetas, porque su Clean Up puede deshacer lo que hace el Create de la marioneta. (El podio:
    // su Clean Up vuelve a prender el dibujo normal de la imagen y tapaba el efecto de TV vieja.)
    var _roots = net_sync_roots();
    for (var r = 0; r < array_length(_roots); r++) {
        with (_roots[r]) if (!variable_instance_exists(id, "net_id")) instance_destroy(id, false);
    }

    var _count = buffer_read(_b, buffer_u16);
    var _refs = [];   // [instancia, campo, id del host]: se resuelven al final (puede apuntar a una que viene después)
    repeat (_count) {
        var _net_id = buffer_read(_b, buffer_s32);
        var _obj    = buffer_read(_b, buffer_u16);
        var _f = net_sync_fields(_obj);
        var _vals = {};
        for (var k = 0; k < array_length(_f); k++) _vals[$ _f[k][0]] = net_read_value(_b, _f[k][1]);

        var _key  = string(_net_id);
        var _inst = _n.puppets[$ _key];
        var _new  = (_inst == undefined || !instance_exists(_inst));
        if (_new) {
            // Un jugador cuyo lugar todavía no llegó (lista de jugadores por TCP): en la próxima foto.
            if (_obj == real(obj_player) && _vals.player_index >= array_length(global.match.players_joined)) continue;
            _vals.net_id = _net_id;
            _inst = instance_create_depth(_vals.x, _vals.y, _vals.depth, _obj, _vals);
            _n.puppets[$ _key] = _inst;
        }
        net_puppet_apply(_inst, _f, _vals, _new, _refs);
        _inst.net_seen = _seq;
    }
    for (var i = 0; i < array_length(_refs); i++) {
        var _r = _refs[i];
        if (is_array(_r[2])) {   // lista de instancias ("R"): las que todavía no existen se omiten
            var _list = [];
            for (var k = 0; k < array_length(_r[2]); k++) {
                var _t = net_puppet_find(_r[2][k]);
                if (_t != noone) array_push(_list, _t);
            }
            variable_instance_set(_r[0], _r[1], _list);
        } else {
            variable_instance_set(_r[0], _r[1], net_puppet_find(_r[2]));
        }
    }

    var _fx = buffer_read(_b, buffer_string);
    if (_fx != "") net_client_play_cosmetics(json_parse(_fx));

    // Lo que no vino en la foto ya no existe en el host. Tampoco quedan instancias propias que haya creado
    // el Create de alguna marioneta (el podio crea jugadores): lo que se ve es solo lo del host.
    for (var r = 0; r < array_length(_roots); r++) {
        with (_roots[r]) {
            if (!variable_instance_exists(id, "net_seen") || net_seen != _seq) {
                if (variable_instance_exists(id, "net_id")) struct_remove(_n.puppets, string(net_id));
                instance_destroy(id, false);   // sin su Destroy: los efectos ya llegaron desde el host
            }
        }
    }
}

/// @desc Cliente: la marioneta de un id del host, o noone.
function net_puppet_find(_net_id) {
    if (_net_id < 0) return noone;
    var _t = global.net.puppets[$ string(_net_id)];
    return (_t != undefined && instance_exists(_t)) ? _t : noone;
}

/// @desc Pone los valores en una marioneta. Las posiciones y ángulos no saltan: se interpolan desde
///       donde se ve ahora hasta el valor nuevo durante NET_INTERP_FRAMES (net_client_tick_puppets).
function net_puppet_apply(_inst, _f, _vals, _new, _refs) {
    var _lerp = [];
    for (var k = 0; k < array_length(_f); k++) {
        var _name = _f[k][0];
        var _type = _f[k][1];
        var _v = _vals[$ _name];
        switch (_type) {
            case "r": case "R": array_push(_refs, [_inst, _name, _v]); break;
            case "j":
                // Llega en CADA foto pero casi nunca cambia (lo que lleva puesto): se convierte solo si cambió.
                var _cache = "net_json_" + _name;
                if (variable_instance_exists(_inst, _cache) && variable_instance_get(_inst, _cache) == _v) break;
                variable_instance_set(_inst, _cache, _v);
                var _data = json_parse(_v);
                // null de JSON → undefined (p. ej. una ranura de equipo vacía)
                if (is_array(_data)) for (var i = 0; i < array_length(_data); i++) if (is_ptr(_data[i])) _data[i] = undefined;
                variable_instance_set(_inst, _name, _data);
                break;
            case "F": case "A":
                var _cur = variable_instance_get(_inst, _name);
                if (_new || abs(_v - _cur) > NET_TELEPORT_DIST && _type == "F") variable_instance_set(_inst, _name, _v);
                else array_push(_lerp, [_name, _cur, _v, _type == "A"]);
                break;
            default: variable_instance_set(_inst, _name, _v); break;
        }
    }
    _inst.net_lerp = _lerp;
    _inst.net_t = 0;
}

/// @desc Cliente, Begin Step: avanza la interpolación de cada marioneta.
function net_client_tick_puppets() {
    var _roots = net_sync_roots();
    for (var r = 0; r < array_length(_roots); r++) {
        with (_roots[r]) {
            if (!variable_instance_exists(id, "net_lerp")) continue;
            net_t = min(1, net_t + 1 / NET_INTERP_FRAMES);
            for (var k = 0; k < array_length(net_lerp); k++) {
                var _l = net_lerp[k];
                var _v = _l[3] ? _l[1] + angle_difference(_l[2], _l[1]) * net_t : lerp(_l[1], _l[2], net_t);
                variable_instance_set(id, _l[0], _v);
            }
        }
    }
}
