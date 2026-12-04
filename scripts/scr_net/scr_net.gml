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
///   join    cliente → host      { local, pass }      un jugador de ese equipo quiere unirse (o VOLVER: pass)
///   joined  host → cliente      { local, key }       entró: su clave en players_joined
///   full    host → cliente      { local }            no hay lugar
///   players host → clientes     { list, where }      quiénes están (y latido del host)
///   room    host → clientes     { name }             el host está en esta room: el cliente va también
///   beat    host → clientes     { tag, i, extra }    un show (ADR-005) pasó al beat i (extra: p. ej. qué charla)
///   show    host → clientes     { tag, seed }        empezó un show: el cliente lo arma igual con esa semilla
///   match   host → clientes     { data }             datos de la partida (puntajes, estadísticas, clips...)
///   call    host → clientes     { fn, args }         el cliente llama a la misma función (mejores momentos)
///   ping    cliente → host      {}                   latido del cliente

enum NET_ROLE { OFFLINE, HOST, CLIENT }

/// @desc Crea global.net. Una vez, en el Create de obj_game_manager.
function net_init() {
    match_events_listen(net_on_match_event);   // los eventos de la partida también van a los clientes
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
        join_requests: [],   // { socket, local, pass } que lobby_scan_join convierte en jugadores
        rejoin_wait:   [],   // { socket, local, pass, since }: volvió antes de que se note su corte (net_host_rejoin_step)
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
        show_seeds:    {},   // cliente: semilla con que el host armó cada show (tag → número)
        show_runners:  {},   // el último show armado con cada tag (lo toma obj_show_director en el cliente)
        stat_in:       0,    // paquetes UDP recibidos y mandados (diagnóstico: net_draw_debug)
        stat_out:      0,
        ping:          -1,   // cliente: ida y vuelta al host en ms (promedio suave); -1 = sin medir
        pass:          net_load_pass(),   // "pase" de este equipo: con él el host le devuelve SU lugar
        connecting:    false,   // cliente: esperando el resultado de network_connect_async
        reconnect_until: 0,     // cliente: se cortó sin querer; reintenta hasta este current_time (0 = no)
        reconnect_at:  0,       // cliente: cuándo es el próximo intento
    };
}

/// @desc El pase de este equipo: un código al azar que se guarda en un archivo la primera vez, así sirve
///       aunque el juego se cierre y se vuelva a abrir. El host lo anota en los jugadores de ese equipo.
///       DECISIÓN: no se usa la IP (en un celular cambia al reconectarse al Wi-Fi) ni el socket (cambia siempre).
function net_load_pass() {
    ini_open(NET_PASS_FILE);
    var _pass = ini_read_string("red", "pase", "");
    if (_pass == "") {
        // Mezcla del reloj y del azar: no depende de la semilla de random (podría ser igual en todos los equipos).
        _pass = string(get_timer() mod 1000000) + string(floor(date_current_datetime() * 86400) mod 1000000)
              + string(irandom(999999));
        ini_write_string("red", "pase", _pass);
    }
    ini_close();
    return _pass;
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
    _n.rejoin_wait = [];
    _n.connecting = false;
    _n.reconnect_until = 0;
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
    net_host_rejoin_step();
    if (_n.players_dirty) { _n.players_dirty = false; net_host_send_players(); }
    if (current_time - _n.beat_at < NET_BEACON_MS) return;
    _n.beat_at = current_time;

    network_send_broadcast(_n.udp, NET_PORT_DISCOVERY, _n.out, net_pack({
        t: "beacon", game: NET_GAME_ID, ver: NET_VERSION, name: net_host_name(), nonce: _n.nonce,
        players: lobby_count_present(), max: lobby_get_max_players()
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
            nick:  _pj[i][$ "nick"] ?? "",   // apodo del torneo (lo pone el show de presentación)
            name:  _pj[i][$ "name"] ?? "",   // nombre del perfil ("" = invitado) y su título (scr_lobby_profiles)
            title: _pj[i][$ "title"] ?? "",
            lost:  _pj[i][$ "pad_lost"] ?? false,   // mando desconectado: todos ven el aviso
            cut:   lobby_conn_lost(_pj[i]),         // su equipo se cortó: todos ven el aviso
            shop:  _pj[i][$ "shopping"] ?? false,   // sigue en la teletienda: todos lo ven con estática (scr_shop_ui)
        });
    }
    net_host_broadcast_tcp({ t: "players", list: _list, where: net_where(), settings: global.match.lobby_settings });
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
        if (_pj[i][$ "shopping"] ?? false) { _pj[i].shopping = false; net_players_changed(); }   // si vuelve y sigue comprando, lo avisa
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
    if (global.net.role != NET_ROLE.HOST || _tag == "") return;   // "" = show sin nombre de red
    var _key = string(_extra) + ":" + string(_r.i) + ":" + string(_r.ff);   // ff = avance rápido (x8)
    if (global.net.show_sent[$ _tag] == _key) return;
    global.net.show_sent[$ _tag] = _key;
    net_host_broadcast_tcp({ t: "beat", tag: _tag, i: _r.i, extra: _extra, ff: _r.ff });
}

/// @desc Arma un show igual en el host y en los clientes: el host elige una semilla, la avisa
///       ({ t: "show" }) y arma el show con ella; el cliente lo arma con la misma semilla y los mismos datos
///       (la copia de players_joined), así salen las mismas frases al azar sin mandar los textos.
///       Sin red, arma el show como siempre. Guarda el show en show_runners[_tag] (lo usa obj_show_director).
/// @param {String} _tag Qué show es ("intro"...): el cliente sabe armarlo con net_client_show_started.
/// @param {Function} _fn Función que arma el show y devuelve el runner.
function net_show_create(_tag, _fn) {
    var _n = global.net;
    var _seed = -1;
    if (_n.role == NET_ROLE.HOST) {
        _seed = irandom_range(1, 2147483646);
        net_host_send_match();   // primero los datos con que se arma (puntajes, estadísticas, clips)
        net_host_broadcast_tcp({ t: "show", tag: _tag, seed: _seed });
        _n.show_sent[$ _tag] = undefined;   // que el beat 0 también se avise
    } else if (_n.role == NET_ROLE.CLIENT) {
        _seed = _n.show_seeds[$ _tag] ?? -1;
    }
    if (_seed >= 0) random_set_seed(_seed);
    var _r = _fn();
    if (_seed >= 0) randomize();   // el resto del juego vuelve a ser al azar de verdad
    _n.show_runners[$ _tag] = _r;
    return _r;
}

/// @desc Cliente: el host empezó un show. Se arma acá lo mismo que hizo el host en ese momento.
///       Un show nuevo = un case.
function net_client_show_started(_tag) {
    switch (_tag) {
        case "intro": with (obj_lobby_controller) lobby_begin_intro(); break;   // + zoom de la cámara a la TV
        case "intermission":
            highlights_align_to_host(global.match[$ "hl_clips"] ?? []);   // los mismos clips (o un hueco)
            net_show_create("intermission", show_intermission_create);
            break;
        case "final": net_show_create("final", show_final_create); break;
    }
}

/// @desc Host: manda los datos de la partida que necesitan los shows del cliente (todo global.match
///       menos la lista de jugadores y los ajustes, que van en "players", y el registro de eventos). Se
///       manda antes de cada show (net_show_create). Incluye el resumen de los clips (highlights_align_to_host).
function net_host_send_match() {
    var _m = global.match;
    var _data = {};
    var _names = struct_get_names(_m);
    for (var i = 0; i < array_length(_names); i++) {
        var _k = _names[i];
        if (_k == "players_joined" || _k == "lobby_settings") continue;
        if (_k == "stats" && is_struct(_m.stats)) {
            var _st = {};
            var _sn = struct_get_names(_m.stats);
            for (var j = 0; j < array_length(_sn); j++) if (_sn[j] != "log") _st[$ _sn[j]] = _m.stats[$ _sn[j]];
            _data.stats = _st;
            continue;
        }
        _data[$ _k] = _m[$ _k];
    }
    var _clips = highlights_get_clips();
    _data.hl_clips = [];
    for (var i = 0; i < array_length(_clips); i++) array_push(_data.hl_clips, _clips[i].event);
    net_host_broadcast_tcp({ t: "match", data: net_plain(_data) });
}

/// @desc Host: el cliente hace la misma llamada (por TCP: llega siempre y en orden). Para lo que el
///       cliente debe hacer igual pero que no se ve en la foto del mundo (mejores momentos).
function net_call(_fn, _args) {
    if (global.net.role != NET_ROLE.HOST || variable_struct_names_count(global.net.clients) == 0) return;
    net_host_broadcast_tcp({ t: "call", fn: real(_fn), args: net_plain(_args) });
}

/// @desc Oyente del registro de eventos (scr_match_events), en el host: el cliente arma sus propios clips
///       de mejores momentos con SU pantalla cuando pasa algo bueno (ADR-006).
function net_on_match_event(_type, _data, _ev) {
    net_call(highlights_on_event, [_type, _data, _ev]);
}

/// @desc Cliente: ¿ya llegó la semilla de ese show?
function net_show_seed_ready(_tag) {
    return variable_struct_exists(global.net.show_seeds, _tag);
}

/// @desc Cliente: el show armado con ese tag, o undefined si todavía no llegó su semilla.
function net_show_runner(_tag) {
    return (_tag == "") ? undefined : global.net.show_runners[$ _tag];
}

/// @desc Cliente: lo último que avisó el host de ese show ({ i, extra }), o undefined.
function net_show_target(_tag) {
    return (_tag == "") ? undefined : global.net.show_beats[$ _tag];
}

/// @desc Cliente: adelanta el show hasta el beat del host (si el cliente va adelante, lo deja).
function net_show_follow(_r, _target) {
    while (!_r.done && _r.i < _target.i) show_runner_next(_r);
}

/// @desc Cliente: un frame de un show que manda el host (en vez de show_runner_step). Alcanza el beat
///       del host, copia si va en avance rápido (x SHOW_FF_SPEED, mudo: efecto VHS) y avanza el tiempo del
///       beat, pero NUNCA pasa al beat siguiente antes que el host: si termina primero, se queda en su
///       último cuadro hasta el aviso. (Si pasaba solo y después "saltaba" para alcanzarlo, se comía beats
///       cortos como la estática de corte.)
/// @param {Struct|Undefined} _tg net_show_target(tag): undefined = todavía no avisó nada (avanza solo).
function net_show_step(_r, _tg) {
    if (_tg != undefined) {
        net_show_follow(_r, _tg);
        _r.ff = _tg.ff;
    }
    var _gain = _r.gain;
    if (_r.ff) _r.gain = 0;   // como show_runner_step: a toda velocidad, sin voces
    repeat (_r.ff ? SHOW_FF_SPEED : 1) {
        if (_r.done) break;
        var _b = _r.beats[_r.i];
        if (_r.t == 0) _b.start(_r);
        _r.t++;
        if (_b.step(_r) && (_tg == undefined || _r.i < _tg.i)) show_runner_next(_r);
    }
    _r.gain = _gain;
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
        if (lobby_join_push(_new, "net", _key)) {
            global.match.players_joined[_new[array_length(_new) - 1]].net_pass = _r.pass;   // para que pueda volver
            net_send(_r.socket, { t: "joined", local: _r.local, key: _key });
        } else {
            net_send(_r.socket, { t: "full", local: _r.local });
        }
    }
}

// =============================================================================
// VOLVER A LA PARTIDA (reconexión)
// Un equipo que se cortó (Wi-Fi, cerró el juego) se vuelve a conectar y pide unirse con su PASE. Si el host
// todavía tiene a ese jugador (marcado left: quieto, como relleno), se lo devuelve: mismo lugar, mapache,
// color y puntos; solo cambia la conexión. Los que se fueron se borran al volver a la casa
// (lobby_remove_left): desde ahí, quien llegue se une como nuevo.
// =============================================================================

/// @desc Busca el jugador de ese pase y número local. → índice en players_joined, o -1.
function net_host_find_pass(_pass, _local) {
    if (_pass == "") return -1;
    var _pj = global.match.players_joined;
    for (var i = 0; i < array_length(_pj); i++) {
        var _p = _pj[i];
        if (_p.device_type == "net" && (_p[$ "net_pass"] ?? "") == _pass && _p.device_index mod NET_KEY_LOCALS == _local) return i;
    }
    return -1;
}

/// @desc Intenta devolverle su lugar a un jugador que volvió. → "done" (volvió), "wait" (su conexión vieja
///       sigue viva: el host todavía no notó el corte) o "none" (no hay lugar suyo: se une como nuevo).
function net_host_try_rejoin(_socket, _local, _pass) {
    if (room == rm_menu) return "none";   // en el menú se borra al cortarse: no hay nada que devolver
    var _i = net_host_find_pass(_pass, _local);
    if (_i < 0) return "none";
    var _p = global.match.players_joined[_i];
    if (_p[$ "left"] ?? false) {
        // DECISIÓN: se devuelve el lugar aunque la conexión nueva tenga el MISMO número que la vieja: GameMaker
        // reutiliza los números de socket, y la nueva suele recibir el que dejó libre la vieja (bug: el jugador
        // quedaba marcado como cortado para siempre).
        _p.device_index = net_key_make(_socket, _local);
        _p.left = false;
        net_players_changed();
    } else if (net_key_socket(_p.device_index) != _socket) {
        return "wait";   // la conexión vieja sigue viva: el host todavía no notó el corte
    }
    // (sin marca y con la misma conexión: pidió dos veces; se le repite la respuesta)
    net_send(_socket, { t: "joined", local: _local, key: _p.device_index });
    net_host_send_rewards(_i);   // si se cortó al final de la partida: sus premios (el cliente no los aplica dos veces)
    return "done";
}

/// @desc Host, cada Step: los que volvieron antes de que se notara su corte esperan a que la conexión vieja
///       se suelte (NET_TIMEOUT_MS). Si pasa NET_REJOIN_WAIT_MS sin soltarse (p. ej. dos copias del juego en la
///       misma PC, con el mismo pase), se unen como jugadores nuevos.
function net_host_rejoin_step() {
    var _w = global.net.rejoin_wait;
    for (var i = array_length(_w) - 1; i >= 0; i--) {
        var _r = _w[i];
        if (!struct_exists(global.net.clients, string(_r.socket))) { array_delete(_w, i, 1); continue; }
        var _res = net_host_try_rejoin(_r.socket, _r.local, _r.pass);
        if (_res == "wait" && current_time - _r.since < NET_REJOIN_WAIT_MS) continue;
        if (_res != "done") array_push(global.net.join_requests, { socket: _r.socket, local: _r.local, pass: "" });
        array_delete(_w, i, 1);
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
            if (!is_real(_local) || _local < 0 || _local >= NET_KEY_LOCALS) break;
            var _pass = string(_m[$ "pass"] ?? "");
            var _res = net_host_try_rejoin(_socket, _local, _pass);
            if (_res == "wait") array_push(global.net.rejoin_wait, { socket: _socket, local: _local, pass: _pass, since: current_time });
            else if (_res == "none") array_push(global.net.join_requests, { socket: _socket, local: _local, pass: _pass });
            break;
        case "ping": break;   // solo el latido (heard ya se actualizó)
        case "profile": net_host_receive_profile(_socket, _m); break;
        case "shop_busy": net_host_receive_shop_busy(_socket, _m); break;   // quiénes de ese equipo siguen comprando (scr_shop_ui)
    }
}

/// @desc Host: un cliente eligió el perfil de uno de sus jugadores. Se valida y se aplica (lobby_set_profile).
function net_host_receive_profile(_socket, _m) {
    var _local = _m[$ "local"];
    if (!is_real(_local) || _local < 0 || _local >= NET_KEY_LOCALS) return;
    var _i = lobby_find_device("net", net_key_make(_socket, _local));
    if (_i < 0) return;
    net_host_apply_profile(_i, _m, room == rm_lobby);
}

/// @desc Host: aplica lo que mandó un cliente al jugador _i. _look = también color y gorro (en la casa). Si lo compró en
///       la teletienda (from_shop), el gorro nuevo se lo pone aunque no esté en la casa (el color no).
function net_host_apply_profile(_i, _m, _look) {
    var _info = net_profile_info_from(_m);
    lobby_set_profile(_i, _info, _look);
    if (_look || !(_m[$ "from_shop"] ?? false)) return;
    var _e = global.match.players_joined[_i];
    var _hat = hat_index_of(_info.hat);
    if (_hat >= 1 && array_contains(hats_owned_by(_e), _hat)) {
        _e.hat_index = _hat;
        net_players_changed();
    }
}

/// @desc Lo que mandó un cliente, limpio: nombre (como los de los perfiles), título y gorros solo texto.
function net_profile_info_from(_m) {
    var _hats = [];
    if (is_array(_m[$ "hats"])) for (var i = 0; i < array_length(_m.hats); i++) if (is_string(_m.hats[i]) && hat_index_of(_m.hats[i]) >= 1) array_push(_hats, _m.hats[i]);
    return { profile_id: -1, name: is_string(_m[$ "name"]) ? profile_name_clean(_m.name) : "",
             title: (is_string(_m[$ "title"]) && achievement_get(_m.title) != undefined) ? _m.title : "",
             color: is_real(_m[$ "color"]) ? floor(_m.color) : -1, hat: is_string(_m[$ "hat"]) ? _m.hat : "", hats: _hats };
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
    _n.reconnect_until = 0;
    if (!net_client_open_tcp()) {
        net_client_lost("No se pudo conectar a " + _ip);
        return;
    }
    _n.status = "Conectando a " + _ip + "...";
}

/// @desc Abre el socket TCP hacia host_ip (la respuesta llega en net_async). → false si ni siquiera se pudo intentar.
function net_client_open_tcp() {
    var _n = global.net;
    if (_n.tcp >= 0) network_destroy(_n.tcp);
    if (_n.udp_game < 0) _n.udp_game = network_create_socket(network_socket_udp);   // input y foto del mundo
    _n.tcp = network_create_socket(network_socket_tcp);
    if (_n.tcp < 0 || network_connect_async(_n.tcp, _n.host_ip, NET_PORT_TCP) < 0) {
        if (_n.tcp >= 0) network_destroy(_n.tcp);
        _n.tcp = -1;
        _n.connecting = false;
        return false;
    }
    _n.connecting = true;
    return true;
}

/// @desc La conexión se cortó SIN QUERER (Wi-Fi, el host no responde): en vez de volver al menú, el cliente se
///       queda en la room (todo quieto) y reintenta conectarse durante NET_RECONNECT_MS. Al volver pide su
///       lugar con su pase (net_client_rejoin) y el host le devuelve sus mismos jugadores.
function net_client_dropped(_why) {
    var _n = global.net;
    if (_n.tcp >= 0) network_destroy(_n.tcp);
    _n.tcp = -1;
    _n.connected = false;
    _n.connecting = false;
    _n.ping = -1;
    _n.status = _why;
    _n.reconnect_until = current_time + NET_RECONNECT_MS;
    _n.reconnect_at = current_time + NET_RECONNECT_EVERY_MS;
}

/// @desc Cliente, cada Step mientras reconecta: un intento cada NET_RECONNECT_EVERY_MS; se puede cancelar
///       (B / Esc / atrás o [ CANCELAR ]); se rinde a los NET_RECONNECT_MS.
function net_client_reconnect_step() {
    var _n = global.net;
    // En el menú, "volver" lo maneja el menú (pantalla CLIENT); en las demás rooms, aquí.
    if (room != rm_menu && (ui_back_pressed() || ui_button_tapped(ui_corner_button_rect(true)))) {
        net_client_lost("");
        return;
    }
    if (current_time > _n.reconnect_until) { net_client_lost("No se pudo volver a conectar con el host."); return; }
    if (_n.connecting || current_time < _n.reconnect_at) return;
    _n.reconnect_at = current_time + NET_RECONNECT_EVERY_MS;
    net_client_open_tcp();
}

/// @desc Cliente: volvió la conexión después de un corte. Cada jugador local vuelve a pedir lugar con el pase.
function net_client_rejoin() {
    var _lp = global.net.local_players;
    for (var i = 0; i < array_length(_lp); i++) {
        if (_lp[i].key == -2) continue;   // no había entrado (partida llena)
        _lp[i].key = -1;
        net_client_send_join(i);
    }
}

/// @desc Cliente: le manda al host el perfil del jugador local _local (nombre, título, look y sus gorros), si ya
///       tiene lugar (key). Si todavía no, se manda al llegar "joined".
function net_client_send_profile(_local, _from_shop = false) {
    var _lp = global.net.local_players[_local];
    if (!(_lp[$ "chosen"] ?? false) || _lp.key < 0) return;   // todavía elige: se manda al confirmar
    var _info = net_client_profile_info(_local);
    net_send(global.net.tcp, { t: "profile", local: _local, name: _info.name, title: _info.title, color: _info.color,
                               hat: _info.hat, hats: _info.hats, from_shop: _from_shop });
}

/// @desc Cliente: lo que se manda del jugador local _local, armado del perfil TAL COMO ESTÁ (o invitado).
function net_client_profile_info(_local) {
    var _p = profile_get(global.net.local_players[_local][$ "profile_id"] ?? -1);
    return (_p != undefined) ? profile_player_info(_p) : profile_guest_info();
}

/// @desc Host: el ropero cambió el look de un jugador remoto; se lo cuenta a su equipo para que lo guarde.
function net_host_send_look(_i) {
    var _e = global.match.players_joined[_i];
    if (!net_is_host() || _e.device_type != "net") return;
    net_send(net_key_socket(_e.device_index), { t: "look", local: _e.device_index mod NET_KEY_LOCALS,
                                                color: _e.color_index, hat: hat_id(_e.hat_index) });
}

/// @desc Host: los premios de un jugador remoto, para que su equipo los aplique a su perfil.
function net_host_send_rewards(_i) {
    var _e = global.match.players_joined[_i];
    var _pr = _e[$ "pending_rewards"];
    if (!is_struct(_pr)) return;
    net_send(net_key_socket(_e.device_index), { t: "rewards", local: _e.device_index mod NET_KEY_LOCALS, id: _pr.id, r: _pr.r });
}

/// @desc Cliente: llegaron los premios (partida _id) de su jugador local _local. Se aplican una sola vez a su perfil (si
///       tiene), los logros nuevos van a su boleta (y se recuerdan: un "match" posterior del host no los trae) y se le
///       reenvía el perfil al host (gorros nuevos para el ropero).
function net_client_apply_rewards(_local, _r, _id) {
    if (!is_real(_local) || _local < 0 || _local >= array_length(global.net.local_players) || !is_struct(_r) || !is_real(_id)) return;
    var _lp = global.net.local_players[_local];
    if ((_lp[$ "rewards_id"] ?? -1) == _id) return;   // ya aplicados (el host los reenvía al volver a conectarse)
    var _clean = net_rewards_clean(_r);
    if (_clean == undefined) return;
    _lp.rewards_id = _id;
    var _p = profile_get(_lp[$ "profile_id"] ?? -1);
    if (_p == undefined) return;   // invitado: no guarda
    _lp.rewards_ach = rewards_apply(_p, _clean);
    net_client_rewards_ach_restore();
    if (global.net.connected) net_client_send_profile(_local);
}

/// @desc Premios que mandó el host, limpios: solo números ≥ 0 conocidos; killed_by con nombres válidos (máx. 8).
///       undefined si no tiene la forma esperada.
function net_rewards_clean(_r) {
    if (!is_real(_r[$ "coins"]) || !is_real(_r[$ "trophy"]) || !is_struct(_r[$ "stats"]) || !is_struct(_r[$ "killed_by"])) return undefined;
    var _out = { coins: max(0, floor(_r.coins)), trophy: clamp(floor(_r.trophy), 0, 1), stats: {}, killed_by: {} };
    var _keys = variable_struct_get_names(_r.stats);
    for (var i = 0; i < array_length(_keys); i++) if (is_real(_r.stats[$ _keys[i]])) _out.stats[$ _keys[i]] = max(0, floor(_r.stats[$ _keys[i]]));
    var _names = variable_struct_get_names(_r.killed_by);
    for (var i = 0; i < min(array_length(_names), MAX_PLAYERS); i++) {
        var _v = _r.killed_by[$ _names[i]];
        var _nm = profile_name_clean(_names[i]);
        if (is_real(_v) && _nm != "") _out.killed_by[$ _nm] = (_out.killed_by[$ _nm] ?? 0) + max(0, floor(_v));
    }
    return _out;
}

/// @desc Cliente: vuelve a poner en la boleta los logros de sus jugadores (el "match" del host los trae vacíos).
function net_client_rewards_ach_restore() {
    var _rw = global.match[$ "rewards"];
    if (!is_array(_rw)) return;
    var _lp = global.net.local_players;
    for (var l = 0; l < array_length(_lp); l++) {
        var _ach = _lp[l][$ "rewards_ach"];
        var _i = net_client_player_index(l);
        if (is_array(_ach) && _i >= 0 && _i < array_length(_rw) && is_struct(_rw[_i])) _rw[_i].ach = _ach;
    }
}

/// @desc Pide lugar para el jugador local _local (con el pase: si ya tenía uno, el host se lo devuelve).
function net_client_send_join(_local) {
    net_send(global.net.tcp, { t: "join", local: _local, pass: global.net.pass });
}

/// @desc Cliente: ¿se cortó y está reintentando?
function net_client_reconnecting() {
    return net_is_client() && global.net.reconnect_until > 0;
}

/// @desc Draw GUI End (obj_game_manager): mientras reconecta, un cartel arriba de todo (fuera del menú, que
///       tiene su propia pantalla) con lo que falta y [ CANCELAR ].
function net_draw_reconnecting() {
    if (!net_is_client() || room == rm_menu) return;
    if (!net_client_reconnecting()) {
        // Conectado pero sin jugador (p. ej. volvió después de cerrar el juego): cómo recuperar su lugar.
        if (global.net.connected && array_length(global.net.local_players) == 0) {
            ui_draw_hint_at(touch_is_mobile() ? "Tocá la pantalla para volver a tu lugar" : "ESPACIO / A (mando) para volver a tu lugar",
                            display_get_gui_width() / 2, display_get_gui_height() * 0.2);
        }
        return;
    }
    var _w = display_get_gui_width();
    var _h = display_get_gui_height();
    draw_set_alpha(NET_RECONNECT_DIM);
    draw_rectangle_colour(0, 0, _w, _h, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    var _left = ceil(max(0, global.net.reconnect_until - current_time) / 1000);
    ui_draw_title("RECONECTANDO...", 0.4, c_orange);
    ui_draw_body(global.net.status, 0.52);
    ui_draw_body("Volviendo a " + global.net.host_ip + " (" + string(_left) + " s)", 0.58, c_gray);
    ui_button_draw(ui_corner_button_rect(true), "[ CANCELAR ]");
}

/// @desc La conexión con el host se cortó (o no se pudo hacer, o el jugador canceló). Sigue buscando partidas.
function net_client_lost(_why) {
    var _n = global.net;
    if (_n.tcp >= 0) network_destroy(_n.tcp);
    _n.tcp = -1;
    _n.connected = false;
    _n.connecting = false;
    _n.reconnect_until = 0;
    _n.local_players = [];
    _n.remote = { list: [], where: "" };
    _n.puppets = {};
    _n.snap_seq = 0;
    _n.ping = -1;
    _n.status = _why;
    global.match.players_joined = [];
    house_pick_reset();   // selectores y teclado de la casa de esta sesión
    shop_cancel();   // y la teletienda de después de la partida (scr_shop_ui)
    if (room != rm_menu) room_goto(rm_menu);   // el menú muestra el motivo en la búsqueda
}

/// @desc Cliente conectado: latido al host, se borran las partidas que dejaron de anunciarse y se
///       detecta un host que ya no responde.
function net_client_update() {
    var _n = global.net;
    for (var i = array_length(_n.hosts) - 1; i >= 0; i--) {
        if (current_time - _n.hosts[i].seen > NET_HOST_EXPIRE_MS) array_delete(_n.hosts, i, 1);
    }
    if (_n.reconnect_until > 0) { net_client_reconnect_step(); return; }
    if (!_n.connected) return;
    if (current_time - _n.heard > NET_TIMEOUT_MS) { net_client_dropped("Se perdió la conexión con el host."); return; }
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
        array_push(_n.local_players, { device_type: _p[0], device_index: _p[1], key: -1, profile_id: -1,
                                       presses: array_create(array_length(NET_PRESS_NAMES), 0) });
        net_client_send_join(array_length(_n.local_players) - 1);
        house_pick_on_join([_p[0], _p[1]]);   // perfil de ESTE equipo (scr_lobby_profiles): se manda al tener lugar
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

/// @desc Cliente: el host avisó que el ropero cambió el look de su jugador local _local: se guarda en su perfil
///       (como en local). Solo un color de la paleta y un gorro que el perfil tiene.
function net_client_apply_look(_local, _color, _hat) {
    if (!is_real(_local) || _local < 0 || _local >= array_length(global.net.local_players)) return;
    var _p = profile_get(global.net.local_players[_local][$ "profile_id"] ?? -1);
    if (_p == undefined || !is_real(_color) || _color < 0 || _color >= array_length(global.player_palette)) return;
    _p.color = floor(_color);
    if (is_string(_hat) && (_hat == "" || array_contains(_p.hats, _hat))) _p.hat = _hat;
    profile_changed();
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
            if (_m.local < array_length(_n.local_players)) {
                _n.local_players[_m.local].key = _m.key;
                net_client_send_profile(_m.local);   // si ya eligió perfil (o entró con el activo)
                shop_sync_busy(true);   // volvió después de un corte: el host sabe si sigue en la teletienda
            }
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
                                      hat_index: _e.hat, nick: _e.nick, name: _e[$ "name"] ?? "", title: _e[$ "title"] ?? "",
                                      ready: false, pad_lost: _e[$ "lost"] ?? false,
                                      conn_lost: _e[$ "cut"] ?? false, shopping: _e[$ "shop"] ?? false });   // (no "left": el cliente no compacta su copia)
            }
            global.match.players_joined = _mirror;
            global.match.lobby_settings = _m.settings;   // la PC del host, el sofá y la TV del cliente lo usan
            break;
        case "rewards":   // premios de la partida para uno de mis jugadores (scr_rewards)
            net_client_apply_rewards(_m[$ "local"], _m[$ "r"], _m[$ "id"]);
            break;
        case "look":   // el ropero del host cambió el look de uno de mis jugadores
            net_client_apply_look(_m[$ "local"], _m[$ "color"], _m[$ "hat"]);
            break;
        case "beat":
            _n.show_beats[$ _m.tag] = { i: _m.i, extra: _m.extra, ff: _m[$ "ff"] ?? false };
            break;
        case "match":
            // Se suma a la partida del cliente (sin tocar su lista de jugadores ni sus ajustes).
            var _keys = struct_get_names(_m.data);
            for (var i = 0; i < array_length(_keys); i++) global.match[$ _keys[i]] = _m.data[$ _keys[i]];
            if (array_contains(_keys, "rewards")) net_client_rewards_ach_restore();   // sus logros siguen en la boleta
            break;
        case "call":
            if (is_array(_m.args)) script_execute_ext(_m.fn, _m.args);
            break;
        case "show":
            _n.show_seeds[$ _m.tag] = _m.seed;
            struct_remove(_n.show_beats, _m.tag);   // show nuevo: los beats del anterior no valen
            net_client_show_started(_m.tag);
            break;
        case "room":
            var _target = asset_get_index(_m.name);
            if (room_exists(_target) && room != _target) {
                if (_target != rm_lobby) house_pick_reset();   // la partida empezó: nadie queda eligiendo
                if (_target != rm_lobby) shop_cancel();   // empezó otra cosa: la teletienda se cierra (en la casa sigue)
                room_goto(_target);
                _n.show_beats = {};
                _n.show_runners = {};
                _n.show_seeds = {};   // las semillas de la room anterior ya no sirven (p. ej. La Gaceta)
            }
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
            // Si entra (o VUELVE) con la partida empezada, primero los puntajes y estadísticas, después la room.
            if (variable_struct_exists(global.match, "state")) net_host_send_match();
            net_send(_s, { t: "room", name: room_get_name(room) });
            break;

        case network_type_disconnect:
            if (_n.role == NET_ROLE.HOST) net_host_drop(async_load[? "socket"]);
            // Puede ser el Wi-Fi o que el host cerró: se reintenta igual (si cerró, se rinde solo o se cancela).
            else if (_n.role == NET_ROLE.CLIENT && _n.connected) net_client_dropped("Se cortó la conexión con el host.");
            break;

        case network_type_non_blocking_connect:   // cliente: resultado de network_connect_async
            if (_n.role != NET_ROLE.CLIENT || _id != _n.tcp) break;
            _n.connecting = false;
            if (async_load[? "succeeded"]) {
                _n.connected = true;
                _n.heard = current_time;
                _n.beat_at = current_time;
                _n.status = "Conectado a " + _n.host_ip;
                if (_n.reconnect_until > 0) { _n.reconnect_until = 0; net_client_rejoin(); }   // volvió: a su lugar
            } else if (_n.reconnect_until > 0) {
                network_destroy(_n.tcp);   // falló un reintento: el próximo, en NET_RECONNECT_EVERY_MS
                _n.tcp = -1;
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
