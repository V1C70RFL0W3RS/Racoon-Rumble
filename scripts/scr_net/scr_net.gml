/// @file scr_net
/// RED LAN (ADR-007). Único lugar que conoce sockets y mensajes.
///
/// Modelo: HOST AUTORITATIVO. El host (PC o celular) simula el juego de siempre; cada cliente
/// manda lo que aprieta y recibe el estado para dibujarlo. Un jugador remoto es un DISPOSITIVO más
/// en global.match.players_joined: device_type "net", device_index = clave (socket * NET_KEY_LOCALS +
/// su número local en ese equipo). get_player_input lo lee como lee un teclado o un mando.
///
/// Transporte:
///  - Anuncio (UDP broadcast, NET_PORT_DISCOVERY): el host avisa "acá hay una partida" cada
///    NET_BEACON_MS; quien busca partida escucha ese puerto y arma la lista.
///  - Mensajes importantes (TCP, NET_PORT_TCP): unirse, lista de jugadores, room, latido "sigo acá".
///    Cada mensaje es un struct que viaja como JSON: { t: "tipo", ... }.
///  - Lo de cada frame (UDP, NET_PORT_UDP): input de los clientes y foto del mundo. Ver scr_net_sync.
///
/// Mensajes (t):
///   beacon  host → todos (UDP)  { game, ver, name, players, max, nonce }
///   welcome host → cliente      { ver }
///   join    cliente → host      { local }            un jugador de ese equipo quiere unirse
///   joined  host → cliente      { local, key }       entró: su clave en players_joined
///   full    host → cliente      { local }            no hay lugar
///   players host → clientes     { list, where }      quiénes están (y latido del host)
///   room    host → clientes     { name }             el host está en esta room: el cliente va también
///   beat    host → clientes     { tag, i, extra }    un show (ADR-005) pasó al beat i (extra: p. ej. qué charla)
///   ping    cliente → host      {}                   latido del cliente

enum NET_ROLE { OFFLINE, HOST, CLIENT }

/// @desc Crea global.net. Una vez, en el Create de obj_game_manager.
function net_init() {
    network_set_config(network_config_connect_timeout, NET_CONNECT_TIMEOUT_MS);
    network_set_config(network_config_use_non_blocking_socket, 1);   // conectar no congela el juego
    global.net = {
        role:    NET_ROLE.OFFLINE,
        out:     buffer_create(NET_BUFFER_SIZE, buffer_grow, 1),   // UN búfer de salida reutilizado
        tcp:     -1,     // host: socket servidor. Cliente: su socket hacia el host
        udp:     -1,     // host: socket con el que se anuncia. Cliente: el que escucha anuncios
        udp_game: -1,    // input y foto del mundo (scr_net_sync). Host: servidor en NET_PORT_UDP
        beat_at: 0,      // current_time del último anuncio / latido
        status:  "",     // texto para el menú ("Conectando...", "No se pudo conectar")
        // --- host ---
        clients:       {},   // string(socket) → { socket, ip, heard, udp_ip, udp_port (-1 hasta su primer input) }
        inputs:        {},   // string(clave) → último input de ese jugador remoto (scr_net_sync)
        players_dirty: false,   // cambió la lista de jugadores: se manda ya (no espera el latido)
        cosmetics:     [],   // efectos y sonidos de este frame para los clientes (net_cosmetic)
        snap_timer:    0,
        join_requests: [],   // { socket, local } que lobby_scan_join convierte en jugadores
        nonce:         0,    // para reconocer el propio anuncio (y así saber la IP propia)
        my_ip:         "",
        // --- cliente ---
        hosts:         [],   // partidas encontradas: { ip, name, players, max, seen }
        host_ip:       "",
        connected:     false,
        heard:         0,    // current_time del último mensaje del host
        local_players: [],   // { device_type, device_index, key } (key -1: esperando respuesta; -2: no había lugar)
        remote:        { list: [], where: "" },   // lo último que contó el host
        puppets:       {},   // id en el host → marioneta (scr_net_sync)
        snap_seq:      0,    // host: número de la última foto. Cliente: la última aplicada
        show_sent:     {},   // host: último beat avisado de cada show (tag → "extra:i")
        show_beats:    {},   // cliente: último beat que avisó el host de cada show (tag → { i, extra })
        stat_in:       0,    // paquetes UDP recibidos y mandados (diagnóstico: net_draw_debug)
        stat_out:      0,
        ping:          -1,   // cliente: ida y vuelta al host en ms (promedio suave); -1 = sin medir
    };
}

function net_is_host()   { return global.net.role == NET_ROLE.HOST; }
function net_is_client() { return global.net.role == NET_ROLE.CLIENT; }

/// @desc Cierra todo y vuelve a jugar sin red.
function net_close() {
    var _n = global.net;
    if (_n.tcp >= 0) network_destroy(_n.tcp);
    if (_n.udp >= 0) network_destroy(_n.udp);
    if (_n.udp_game >= 0) network_destroy(_n.udp_game);
    _n.tcp = -1;
    _n.udp = -1;
    _n.udp_game = -1;
    _n.role = NET_ROLE.OFFLINE;
    _n.clients = {};
    _n.join_requests = [];
    _n.my_ip = "";
    _n.inputs = {};
    _n.cosmetics = [];
    _n.puppets = {};
    _n.snap_seq = 0;
    _n.hosts = [];
    _n.connected = false;
    _n.local_players = [];
    _n.remote = { list: [], where: "" };
}

// =============================================================================
// MENSAJES
// =============================================================================

/// @desc Escribe un mensaje en el búfer de salida y devuelve cuántos bytes ocupa.
function net_pack(_msg) {
    var _b = global.net.out;
    buffer_seek(_b, buffer_seek_start, 0);
    buffer_write(_b, buffer_string, json_stringify(_msg));
    return buffer_tell(_b);
}

/// @desc Manda un mensaje por TCP a un socket.
function net_send(_socket, _msg) {
    network_send_packet(_socket, global.net.out, net_pack(_msg));
}

/// @desc Lee un mensaje recibido. Devuelve el struct o undefined si no es nuestro / está roto.
function net_unpack(_buffer) {
    try {
        var _m = json_parse(buffer_read(_buffer, buffer_string));
        return (is_struct(_m) && is_string(_m[$ "t"])) ? _m : undefined;
    } catch (_e) {
        return undefined;
    }
}

// =============================================================================
// HOST
// =============================================================================

/// @desc Abre una partida LAN en este equipo. Devuelve false si no se pudo abrir el puerto.
function net_host_start() {
    net_close();
    var _n = global.net;
    _n.tcp = network_create_server(network_socket_tcp, NET_PORT_TCP, NET_MAX_CLIENTS);
    if (_n.tcp < 0) {
        _n.tcp = -1;
        _n.status = "No se pudo abrir el puerto " + string(NET_PORT_TCP) + " (¿ya hay una partida abierta?)";
        return false;
    }
    // Escuchar el puerto de anuncios sirve para recibir el PROPIO anuncio: así se sabe la IP de este
    // equipo (GameMaker no tiene una función para eso). Si el puerto está ocupado (otro juego buscando
    // partida en este mismo equipo), se anuncia igual con un socket común.
    _n.udp = network_create_server(network_socket_udp, NET_PORT_DISCOVERY, 1);
    if (_n.udp < 0) _n.udp = network_create_socket(network_socket_udp);
    _n.udp_game = network_create_server(network_socket_udp, NET_PORT_UDP, NET_MAX_CLIENTS);
    if (_n.udp_game < 0) {
        net_close();
        _n.status = "No se pudo abrir el puerto " + string(NET_PORT_UDP) + " (¿ya hay una partida abierta?)";
        return false;
    }
    _n.nonce = irandom(999999999);
    _n.role = NET_ROLE.HOST;
    _n.beat_at = 0;   // se anuncia ya
    _n.status = "";
    return true;
}

/// @desc Nombre con el que se anuncia la partida.
function net_host_name() {
    return touch_is_mobile() ? "Celular" : "PC";
}

/// @desc ¿Dónde está el host ahora? (para que el cliente lo muestre)
function net_where() {
    if (room == rm_menu)  return "menu";
    if (room == rm_lobby) return "lobby";
    return "match";
}

/// @desc Cada NET_BEACON_MS: anuncio por broadcast, lista de jugadores a los clientes (hace de
///       latido) y se sueltan los clientes que no dan noticias.
function net_host_update() {
    var _n = global.net;
    if (_n.players_dirty) { _n.players_dirty = false; net_host_send_players(); }
    if (current_time - _n.beat_at < NET_BEACON_MS) return;
    _n.beat_at = current_time;

    network_send_broadcast(_n.udp, NET_PORT_DISCOVERY, _n.out, net_pack({
        t: "beacon", game: NET_GAME_ID, ver: NET_VERSION, name: net_host_name(), nonce: _n.nonce,
        players: array_length(global.match.players_joined), max: lobby_get_max_players()
    }));

    net_host_send_players();

    var _keys = struct_get_names(_n.clients);
    for (var i = 0; i < array_length(_keys); i++) {
        var _c = _n.clients[$ _keys[i]];
        if (current_time - _c.heard > NET_TIMEOUT_MS) net_host_drop(_c.socket);
    }
}

/// @desc Manda a TODOS los clientes la lista de jugadores y dónde está el host.
function net_host_send_players() {
    var _list = [];
    var _pj = global.match.players_joined;
    for (var i = 0; i < array_length(_pj); i++) {
        array_push(_list, {
            key:   (_pj[i].device_type == "net") ? _pj[i].device_index : -1,
            color: _pj[i].color_index,
            hat:   _pj[i].hat_index,
        });
    }
    net_host_broadcast_tcp({ t: "players", list: _list, where: net_where(), max: lobby_get_max_players() });
}

/// @desc Manda un mensaje por TCP a todos los clientes conectados.
function net_host_broadcast_tcp(_msg) {
    var _n = global.net;
    var _size = net_pack(_msg);
    var _keys = struct_get_names(_n.clients);
    for (var i = 0; i < array_length(_keys); i++) {
        network_send_packet(_n.clients[$ _keys[i]].socket, _n.out, _size);
    }
}

/// @desc Un cliente se fue (o dejó de responder). Sus jugadores: en el menú se borran de la lista;
///       ya en la casa o en partida quedan marcados (left) y sin input, para no correr los índices
///       de los demás jugadores.
function net_host_drop(_socket) {
    var _n = global.net;
    var _name = string(_socket);
    if (!struct_exists(_n.clients, _name)) return;
    struct_remove(_n.clients, _name);
    network_destroy(_socket);
    _n.players_dirty = true;

    var _pj = global.match.players_joined;
    for (var i = array_length(_pj) - 1; i >= 0; i--) {
        if (_pj[i].device_type != "net" || net_key_socket(_pj[i].device_index) != _socket) continue;
        struct_remove(_n.inputs, string(_pj[i].device_index));   // sin input: se queda quieto
        if (room == rm_menu) array_delete(_pj, i, 1);
        else _pj[i].left = true;
    }
    for (var i = array_length(_n.join_requests) - 1; i >= 0; i--) {
        if (_n.join_requests[i].socket == _socket) array_delete(_n.join_requests, i, 1);
    }
}

/// @desc Cambió la lista de jugadores (alguien se unió, cambió color o gorro): se avisa a los clientes
///       en el próximo Step. Lo llaman las funciones de scr_lobby que la cambian.
function net_players_changed() {
    if (global.net.role == NET_ROLE.HOST) global.net.players_dirty = true;
}

/// @desc Host, Room Start: los clientes van a la misma room (y ahí ven las marionetas).
function net_host_room_start() {
    if (global.net.role != NET_ROLE.HOST) return;
    global.net.cosmetics = [];
    net_host_broadcast_tcp({ t: "room", name: room_get_name(room) });
}

// =============================================================================
// SHOWS DE TV (ADR-005: el host decide el beat; los clientes corren el mismo show y lo siguen)
// =============================================================================

/// @desc Host, después de avanzar un show: si cambió de beat (o de "extra", p. ej. qué charla), avisa.
/// @param {String} _tag Nombre del show ("tv" = la charla de la TV del lobby).
function net_show_beat(_tag, _r, _extra = 0) {
    if (global.net.role != NET_ROLE.HOST) return;
    var _key = string(_extra) + ":" + string(_r.i);
    if (global.net.show_sent[$ _tag] == _key) return;
    global.net.show_sent[$ _tag] = _key;
    net_host_broadcast_tcp({ t: "beat", tag: _tag, i: _r.i, extra: _extra });
}

/// @desc Cliente: lo último que avisó el host de ese show ({ i, extra }), o undefined.
function net_show_target(_tag) {
    return global.net.show_beats[$ _tag];
}

/// @desc Cliente: adelanta el show hasta el beat del host (si el cliente va adelante, lo deja).
function net_show_follow(_r, _target) {
    while (!_r.done && _r.i < _target.i) show_runner_next(_r);
}

/// @desc Clave de un jugador remoto ↔ socket de su equipo.
function net_key_make(_socket, _local) { return _socket * NET_KEY_LOCALS + _local; }
function net_key_socket(_key)          { return _key div NET_KEY_LOCALS; }

/// @desc Lo llama lobby_scan_join: los pedidos de unirse que llegaron por red entran como cualquier
///       dispositivo (y salen por el tubo si ya estamos en la casa). Se responde a cada uno.
function net_host_scan_join(_new) {
    var _n = global.net;
    if (_n.role != NET_ROLE.HOST || array_length(_n.join_requests) == 0) return;
    var _reqs = _n.join_requests;
    _n.join_requests = [];
    for (var i = 0; i < array_length(_reqs); i++) {
        var _r = _reqs[i];
        if (!struct_exists(_n.clients, string(_r.socket))) continue;
        var _key = net_key_make(_r.socket, _r.local);
        if (lobby_device_joined("net", _key)) continue;
        if (lobby_join_push(_new, "net", _key)) net_send(_r.socket, { t: "joined", local: _r.local, key: _key });
        else                                     net_send(_r.socket, { t: "full",   local: _r.local });
    }
}

/// @desc Mensaje de un cliente (TCP).
function net_host_receive(_socket, _m) {
    var _c = global.net.clients[$ string(_socket)];
    if (_c == undefined) return;
    _c.heard = current_time;
    switch (_m.t) {
        case "join":
            var _local = _m[$ "local"];
            if (is_real(_local) && _local >= 0 && _local < NET_KEY_LOCALS) {
                array_push(global.net.join_requests, { socket: _socket, local: _local });
            }
            break;
        case "ping": break;   // solo el latido (heard ya se actualizó)
    }
}

// =============================================================================
// CLIENTE
// =============================================================================

/// @desc Empieza a buscar partidas en la red. Devuelve false si este equipo no puede escuchar los
///       anuncios (p. ej. el host está en esta misma PC): igual se puede escribir la IP a mano.
function net_client_browse() {
    net_close();
    var _n = global.net;
    _n.role = NET_ROLE.CLIENT;
    _n.udp = network_create_server(network_socket_udp, NET_PORT_DISCOVERY, 1);
    if (_n.udp < 0) {
        _n.udp = -1;
        _n.status = "No se pueden buscar partidas en este equipo: escribí la IP del host.";
        return false;
    }
    _n.status = "Buscando partidas en la red...";
    return true;
}

/// @desc Se conecta a un host. La respuesta llega en el Async de red (net_async).
function net_client_connect(_ip) {
    var _n = global.net;
    if (_n.tcp >= 0) network_destroy(_n.tcp);
    _n.connected = false;
    _n.local_players = [];
    _n.host_ip = _ip;
    if (_n.udp_game < 0) _n.udp_game = network_create_socket(network_socket_udp);   // input y foto del mundo
    _n.tcp = network_create_socket(network_socket_tcp);
    if (_n.tcp < 0 || network_connect_async(_n.tcp, _ip, NET_PORT_TCP) < 0) {
        net_client_lost("No se pudo conectar a " + _ip);
        return;
    }
    _n.status = "Conectando a " + _ip + "...";
}

/// @desc La conexión con el host se cortó (o no se pudo hacer). Sigue buscando partidas.
function net_client_lost(_why) {
    var _n = global.net;
    if (_n.tcp >= 0) network_destroy(_n.tcp);
    _n.tcp = -1;
    _n.connected = false;
    _n.local_players = [];
    _n.remote = { list: [], where: "" };
    _n.puppets = {};
    _n.snap_seq = 0;
    _n.ping = -1;
    _n.status = _why;
    global.match.players_joined = [];
    if (room != rm_menu) room_goto(rm_menu);   // el menú muestra el motivo en la búsqueda
}

/// @desc Cliente conectado: latido al host, se borran las partidas que dejaron de anunciarse y se
///       detecta un host que ya no responde.
function net_client_update() {
    var _n = global.net;
    for (var i = array_length(_n.hosts) - 1; i >= 0; i--) {
        if (current_time - _n.hosts[i].seen > NET_HOST_EXPIRE_MS) array_delete(_n.hosts, i, 1);
    }
    if (!_n.connected) return;
    if (current_time - _n.heard > NET_TIMEOUT_MS) { net_client_lost("Se perdió la conexión con el host."); return; }
    if (current_time - _n.beat_at >= NET_BEACON_MS) {
        _n.beat_at = current_time;
        net_send(_n.tcp, { t: "ping" });
    }
    net_client_scan_join();   // en el menú o ya en la casa: también se puede unir más tarde
}

/// @desc Los jugadores de ESTE equipo que aprietan "unirse" (mismos botones que en local) le piden
///       lugar al host. Cada uno ocupa un lugar propio en la partida.
function net_client_scan_join() {
    var _n = global.net;
    if (!_n.connected) return;
    var _presses = lobby_join_presses();
    for (var i = 0; i < array_length(_presses); i++) {
        var _p = _presses[i];
        if (net_client_local_index(_p[0], _p[1]) >= 0 || array_length(_n.local_players) >= NET_KEY_LOCALS) continue;
        array_push(_n.local_players, { device_type: _p[0], device_index: _p[1], key: -1,
                                       presses: array_create(array_length(NET_PRESS_NAMES), 0) });
        net_send(_n.tcp, { t: "join", local: array_length(_n.local_players) - 1 });
    }
}

/// @desc Número local de un dispositivo de este equipo, o -1 si no se unió.
function net_client_local_index(_type, _index) {
    var _lp = global.net.local_players;
    for (var i = 0; i < array_length(_lp); i++) {
        if (_lp[i].device_type == _type && _lp[i].device_index == _index) return i;
    }
    return -1;
}

/// @desc player_index (en el host) de un jugador local de este equipo, o -1.
function net_client_player_index(_local) {
    var _key = global.net.local_players[_local].key;
    if (_key < 0) return -1;
    var _list = global.net.remote.list;
    for (var i = 0; i < array_length(_list); i++) if (_list[i].key == _key) return i;
    return -1;
}

/// @desc Mensaje del host (TCP).
function net_client_receive(_m) {
    var _n = global.net;
    _n.heard = current_time;
    switch (_m.t) {
        case "welcome":
            if (_m[$ "ver"] != NET_VERSION) {
                net_client_lost("El host tiene otra versión del juego: instalá la misma en los dos.");
                return;
            }
            _n.status = "Conectado a " + _n.host_ip;
            break;
        case "joined":
            if (_m.local < array_length(_n.local_players)) _n.local_players[_m.local].key = _m.key;
            break;
        case "full":
            // Queda anotado (key -2) para no correr el número local de los demás de este equipo.
            if (_m.local < array_length(_n.local_players)) _n.local_players[_m.local].key = -2;
            _n.status = "La partida está llena.";
            break;
        case "players":
            _n.remote = { list: _m.list, where: _m.where };
            // Copia de la lista del host: los Draw de las marionetas leen color y gorro de aquí.
            var _mirror = [];
            for (var i = 0; i < array_length(_m.list); i++) {
                var _e = _m.list[i];
                array_push(_mirror, { device_type: "net", device_index: _e.key, color_index: _e.color,
                                      hat_index: _e.hat, ready: false });
            }
            global.match.players_joined = _mirror;
            global.match.lobby_settings.max_players = _m.max;   // el sofá y la TV del cliente lo usan
            break;
        case "beat":
            _n.show_beats[$ _m.tag] = { i: _m.i, extra: _m.extra };
            break;
        case "room":
            var _target = asset_get_index(_m.name);
            if (room_exists(_target) && room != _target) { room_goto(_target); _n.show_beats = {}; }
            break;
    }
}

/// @desc Anuncio de una partida (UDP). Lo usa el cliente (lista) y el host (su propia IP).
function net_receive_beacon(_ip, _m) {
    var _n = global.net;
    if (_m.t != "beacon" || _m[$ "game"] != NET_GAME_ID) return;
    if (_n.role == NET_ROLE.HOST) {
        if (_m[$ "nonce"] == _n.nonce) _n.my_ip = _ip;
        return;
    }
    for (var i = 0; i < array_length(_n.hosts); i++) {
        if (_n.hosts[i].ip == _ip) { array_delete(_n.hosts, i, 1); break; }
    }
    array_push(_n.hosts, { ip: _ip, name: _m[$ "name"], players: _m[$ "players"], max: _m[$ "max"],
                           ver: _m[$ "ver"], seen: current_time });
}

// =============================================================================
// EVENTOS (los llama obj_game_manager)
// =============================================================================

/// @desc Begin Step de obj_game_manager (antes de que nadie lea input).
function net_begin_step() {
    switch (global.net.role) {
        case NET_ROLE.HOST:   net_host_tick_inputs(); break;
        case NET_ROLE.CLIENT:
            if (!global.net.connected) break;
            net_client_send_input();
            net_client_tick_puppets();
            break;
    }
}

/// @desc Step de obj_game_manager.
function net_update() {
    switch (global.net.role) {
        case NET_ROLE.HOST:   net_host_update();   break;
        case NET_ROLE.CLIENT: net_client_update(); break;
    }
}

/// @desc End Step de obj_game_manager: el host manda la foto del mundo ya con todo movido.
function net_end_step() {
    if (global.net.role == NET_ROLE.HOST) net_host_send_snapshot();
}

/// @desc Async - Networking de obj_game_manager: TODO lo que llega por la red pasa por acá.
function net_async() {
    var _n = global.net;
    var _type = async_load[? "type"];
    var _id   = async_load[? "id"];

    switch (_type) {
        case network_type_connect:   // host: se conectó un equipo
            if (_n.role != NET_ROLE.HOST) break;
            var _s = async_load[? "socket"];
            _n.clients[$ string(_s)] = { socket: _s, ip: async_load[? "ip"], heard: current_time, udp_ip: "", udp_port: -1, echo: 0 };
            net_send(_s, { t: "welcome", ver: NET_VERSION });
            _n.show_sent = {};   // el que entra tiene que enterarse en qué beat va cada show
            net_host_send_players();
            net_send(_s, { t: "room", name: room_get_name(room) });
            break;

        case network_type_disconnect:
            if (_n.role == NET_ROLE.HOST) net_host_drop(async_load[? "socket"]);
            else if (_n.role == NET_ROLE.CLIENT && _n.connected) net_client_lost("El host cerró la partida.");
            break;

        case network_type_non_blocking_connect:   // cliente: resultado de network_connect_async
            if (_n.role != NET_ROLE.CLIENT || _id != _n.tcp) break;
            if (async_load[? "succeeded"]) {
                _n.connected = true;
                _n.heard = current_time;
                _n.beat_at = current_time;
                _n.status = "Conectado a " + _n.host_ip;
            } else {
                net_client_lost("No se pudo conectar a " + _n.host_ip + " (¿misma red Wi-Fi? ¿firewall?)");
            }
            break;

        case network_type_data:
            if (_id == _n.udp_game) {   // binario: input (host) o foto del mundo (cliente)
                var _b = async_load[? "buffer"];
                var _pkt = buffer_read(_b, buffer_u8);
                if (_pkt == NET_PKT.INPUT && _n.role == NET_ROLE.HOST) net_host_read_input(_b, async_load[? "ip"], async_load[? "port"]);
                else if (_pkt == NET_PKT.SNAPSHOT && _n.role == NET_ROLE.CLIENT && _n.connected) net_client_read_snapshot(_b);
                break;
            }
            var _m = net_unpack(async_load[? "buffer"]);
            if (_m == undefined) break;
            if (_id == _n.udp) {
                net_receive_beacon(async_load[? "ip"], _m);
            } else if (_n.role == NET_ROLE.HOST) {
                net_host_receive(_id, _m);
            } else if (_n.role == NET_ROLE.CLIENT && _id == _n.tcp) {
                net_client_receive(_m);
            }
            break;
    }
}
