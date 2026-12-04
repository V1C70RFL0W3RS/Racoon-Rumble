/// @file scr_shop_ui
/// TELETIENDA: un PROGRAMA del canal (plan_perfiles.md §6.7, como lo pidió el usuario): un vendedor detrás de un
/// mostrador y, delante de él, los 3 gorros del surtido de UN jugador. Atiende POR TURNOS a los jugadores de este
/// equipo (en local, uno por vez; en LAN cada equipo tiene su propio vendedor). Los invitados no tienen turno.
/// Es un ANUNCIO (corte comercial) de MICHI MILLONES, el vendedor del canal (spr_merchant): entra con estática y la
/// imagen que se abre, y sale como una tele que se apaga. Va en un recuadro encima de lo que haya detrás.
/// Se abre al votarse "Volver a la casa" (ya en la casa: los que siguen comprando se ven con estática y "Comprando...")
/// y desde el menú principal (el jugador 1).
///   global.shop = undefined | shop_session(): { turns: [turno], turn, timer, after_match, from_menu, on_finish, phase... }
/// Un TURNO es { dev, pid, done, armed (gorro que pregunta "¿Comprar?", -1), msg, menu } con su propio menú (dueño =
/// su control): los 3 gorros en fila (◀ ▶) y LISTO. Comprar pide confirmar (la primera vez pregunta, la segunda compra).
/// La caja sorpresa NO se vende aquí: sale de la ruleta con ticket (Etapa 2).

// =============================================================================
// TURNO DE UN JUGADOR
// =============================================================================

/// @desc Turno del control _dev (undefined = cualquiera: el menú) con el perfil _pid.
function shop_turn_create(_dev, _pid) {
    var _t = { dev: _dev, pid: _pid, done: false, armed: -1, msg: "", menu: ui_menu_create(), fresh: true };
    _t.menu.owner = _dev;
    // Lo que ya estaba apretado o donde ya estaba el puntero no cuenta (el turno anterior, el voto del podio).
    _t.menu.ptr_x = device_mouse_x_to_gui(0);
    _t.menu.ptr_y = device_mouse_y_to_gui(0);
    _t.menu.rep_x.dir = input_menu_dir_x(_dev);
    _t.menu.rep_y.dir = input_menu_dir_y(_dev);
    var _p = profile_get(_pid);
    if (_p != undefined && array_length(_p.shop.stock) != SHOP_SLOTS) { shop_roll_stock(_p); profile_changed(); }   // perfil viejo
    ui_menu_push(_t.menu, menu_screen_shop_turn(_t));
    return _t;
}

/// @desc La pantalla (para el motor de menús) de un turno: las etiquetas de precio de los 3 gorros (en fila, debajo de
///       cada gorro del mostrador) y LISTO.
function menu_screen_shop_turn(_t) {
    var _s = { id: "shop_turn", title: "", turn: _t, layout: "grid", cols: SHOP_SLOTS, style: "plate", focus: 0, last_focus: 0 };
    var _items = [];
    for (var k = 0; k < SHOP_SLOTS; k++) array_push(_items, shop_item_button(_t, k));
    array_push(_items, ui_button("shop.done", method({ t: _t }, function(_m) { t.done = true; t.armed = -1; }), { primary: true, span: SHOP_SLOTS, back_corner: true }));   // celular: arriba a la derecha
    _s.items = _items;
    _s.area = function() {
        var _g = shop_stage();
        return [_g.x1, _g.tags_y, _g.x2, _g.tags_y];
    };
    _s.bottom = function() {   // los botones terminan arriba de la cinta del vendedor (si no, LISTO quedaba tapado)
        var _r = shop_ad_rect(), _sc = ui_scale();
        draw_set_font(fnt_body);
        return _r[3] - string_height("M") * _sc - 6 * _sc - 4 * _sc;
    };
    _s.back_rect = function() {   // celular: LISTO arriba a la derecha del anuncio (en lugar de "¡LLAME YA!")
        var _r = shop_ad_rect(), _h = ui_touch_min_px(), _pad = 6 * ui_scale();
        draw_set_font(fnt_body);
        var _w = max(_h * UI_BACK_CORNER_W, string_width(text("shop.done")) * ui_scale() + _h * 0.6);
        return [_r[2] - _pad - _w, _r[1] + _pad, _r[2] - _pad, _r[1] + _pad + _h];
    };
    _s.refresh = function(_sc) {   // moverse a otro gorro cancela la pregunta "¿Comprar?"
        if (_sc.focus != _sc.last_focus) { _sc.turn.armed = -1; _sc.last_focus = _sc.focus; }
    };
    _s.on_back = function(_m) {   // atrás: cancela la pregunta; desde el menú principal, además sale de la tienda
        var _tt = ui_menu_top(_m).turn;
        _tt.armed = -1;
        if (global.shop != undefined && global.shop.from_menu) _tt.done = true;
    };
    return _s;
}

/// @desc Etiqueta de precio del gorro _k: "120", "VENDIDO", "SIN STOCK" o "¿Comprar? 120".
function shop_item_button(_t, _k) {
    var _b = ui_button("shop.slot", method({ t: _t, k: _k }, function(_m) { shop_turn_press(t, k); }));
    _b.turn = _t;
    _b.slot = _k;
    _b.draw = function(_it, _rect, _focused, _sc, _st = "", _pr = false) {
        ui_draw_button_box(_rect, _focused, shop_item_label(_it.turn, _it.slot), _sc, _st, _pr, _it);
    };
    return _b;
}

/// @desc ID del gorro del lugar _k del surtido del turno ("" si no hay).
function shop_turn_stock(_t, _k) {
    var _p = profile_get(_t.pid);
    return (_p != undefined && _k < array_length(_p.shop.stock)) ? _p.shop.stock[_k] : "";
}

/// @desc ¿El gorro _k ya es del jugador (lo compró)?
function shop_turn_sold(_t, _k) {
    var _p = profile_get(_t.pid);
    var _id = shop_turn_stock(_t, _k);
    return _p != undefined && _id != "" && (_p.shop.sold[_k] || array_contains(_p.hats, _id));
}

/// @desc Texto de la etiqueta del gorro _k.
function shop_item_label(_t, _k) {
    var _id = shop_turn_stock(_t, _k);
    if (_id == "") return text("shop.empty");
    if (shop_turn_sold(_t, _k)) return text("shop.sold");
    var _price = hat_price(hat_index_of(_id));
    return (_t.armed == _k) ? text("shop.confirm", { precio: _price }) : text("shop.price", { precio: _price });
}

/// @desc Confirmar un gorro: la primera vez pregunta; la segunda compra (y el vendedor dice qué pasó).
function shop_turn_press(_t, _k) {
    var _p = profile_get(_t.pid);
    if (_p == undefined || _t.done) return;
    if (_t.armed != _k) {
        // Solo pregunta si se puede comprar; si no, el vendedor avisa ya (vendido, sin stock, no alcanza).
        var _id = shop_turn_stock(_t, _k);
        var _hi = hat_index_of(_id);
        if (_id == "" || _hi < 1) { _t.msg = text("shop.empty"); ui_sfx("error"); return; }
        if (shop_turn_sold(_t, _k)) { _t.msg = text("shop.sold"); ui_sfx("error"); return; }
        if (_p.coins < hat_price(_hi)) { _t.msg = text("shop.no_money"); ui_sfx("error"); return; }
        _t.armed = _k; _t.msg = ""; return;
    }
    _t.armed = -1;
    var _res = shop_buy_slot(_p, _k);
    if (_res == "ok") {
        _t.msg = text("shop.bought", { gorro: hat_get_name(hat_index_of(_p.shop.stock[_k])) });
        audio_play_sfx(snd_shop_buy, 0.05, SFX_PRIORITY_NORMAL, 1, false);   // monedas (rFXGen)
        if (global.shop != undefined) array_push(global.shop.fx, { slot: _k, t: 0 });   // destello y confeti (pixelfx)
        shop_turn_after_buy(_t);
    } else {
        _t.msg = text("shop." + _res);
        ui_sfx("error");
    }
}

/// @desc Después de comprar: el mapache de ese jugador se lo pone (y en LAN el host conoce el gorro nuevo).
function shop_turn_after_buy(_t) {
    var _p = profile_get(_t.pid);
    if (_p == undefined || _t.dev == undefined) return;   // desde el menú: solo el perfil (ya guardado)
    if (net_is_client()) {
        var _l = net_client_local_index(_t.dev[0], _t.dev[1]);
        if (_l >= 0 && global.net.connected) net_client_send_profile(_l, true);
        return;
    }
    var _i = lobby_find_device(_t.dev[0], _t.dev[1]);
    if (_i >= 0) lobby_set_profile(_i, profile_player_info(_p));
}

// =============================================================================
// LA TELETIENDA (sesión por turnos)
// =============================================================================

/// @desc Abre la teletienda con un turno por jugador de ESTE equipo que tiene perfil (los invitados no compran).
///       _after_match: cada turno con cuenta de SHOP_TURN_SECONDS (después de la partida, ya en la casa).
///       _on_finish: qué hacer al cerrarse (desde el menú: volver).
///       Entra y sale como un ANUNCIO (corte comercial): phase "in" → "on" → "out" (shop_ad_*).
function shop_open(_after_match, _on_finish = undefined) {
    var _devs = house_local_devices();
    var _turns = [];
    for (var i = 0; i < array_length(_devs); i++) {
        var _pid = house_device_profile(_devs[i]);
        if (profile_get(_pid) != undefined) array_push(_turns, shop_turn_create(_devs[i], _pid));
    }
    global.shop = shop_session(_turns, _after_match, false, _on_finish);
    shop_sync_busy();
}

/// @desc Desde el menú principal: el turno del jugador 1 (sin dueño: cualquier control) y sin apuro.
function shop_open_menu(_on_finish) {
    global.shop = shop_session([shop_turn_create(undefined, global.profiles.active)], false, true, _on_finish);
}

/// @desc La sesión: turnos, reloj del turno, fase del anuncio (anim = frames dentro de la fase), corte entre turnos
///       (cut), lo que dice el vendedor (say, line, talk) y quiénes compran (busy_sig, para avisar solo si cambia).
function shop_session(_turns, _after_match, _from_menu, _on_finish) {
    return { turns: _turns, turn: 0, timer: SHOP_TURN_SECONDS * room_speed, after_match: _after_match,
             from_menu: _from_menu, on_finish: _on_finish, say: irandom(99),
             phase: "in", anim: 0, cut: 0, line: "", talk: 0, busy_sig: "-", surf: -1, fx: [] };   // fx: festejos de compra
}

/// @desc Host o local, al votarse "Volver a la casa": se vuelve a la casa ENSEGUIDA y la teletienda se abre encima
///       (cada equipo la suya). Los que todavía compran se ven en la casa con estática y "Comprando..."
///       (player_is_shopping) y no se mueven: nadie se sienta en el sofá hasta que terminen.
function shop_after_match_begin() {
    var _pj = global.match.players_joined;
    for (var i = 0; i < array_length(_pj); i++) _pj[i].shopping = false;   // de la vez anterior no queda nada
    net_call(shop_open_after_match_client, []);
    shop_open(true, undefined);
    match_return_to_lobby();
}

/// @desc Cliente LAN (lo llama el host con net_call): su propio vendedor, que sigue abierto en la casa.
function shop_open_after_match_client() {
    shop_open(true, undefined);
}

/// @desc Dispositivos de este equipo que todavía compran: el del turno y los que esperan el suyo.
function shop_busy_devices() {
    var _sh = global.shop;
    var _out = [];
    if (_sh == undefined || !_sh.after_match || _sh.phase == "out") return _out;
    for (var i = _sh.turn; i < array_length(_sh.turns); i++) if (_sh.turns[i].dev != undefined) array_push(_out, _sh.turns[i].dev);
    return _out;
}

/// @desc ¿Ese dispositivo está en la teletienda (no mueve su mapache)?
function shop_device_busy(_dev) {
    var _b = shop_busy_devices();
    for (var i = 0; i < array_length(_b); i++) if (_b[i][0] == _dev[0] && _b[i][1] == _dev[1]) return true;
    return false;
}

/// @desc ¿El jugador táctil de este equipo está en la teletienda de la casa? Entonces no se ven sus controles ni
///       el botón de pausa (tapaban el anuncio en el celular).
function shop_touch_busy() {
    return global.shop != undefined && room == rm_lobby && shop_device_busy(["touch", 0]);
}

/// @desc ¿El jugador _i está comprando? (lo ven todos los equipos: el host lo manda en la lista de jugadores).
function player_is_shopping(_i) {
    if (room != rm_lobby) return false;
    var _pj = global.match.players_joined;
    return _i >= 0 && _i < array_length(_pj) && (_pj[_i][$ "shopping"] ?? false);
}

/// @desc Avisa quiénes de este equipo compran, solo si cambió (o _force): el host/local lo anota en sus jugadores (y la
///       lista llega a los clientes); el cliente se lo manda al host (shop_busy).
function shop_sync_busy(_force = false) {
    // DECISIÓN: sin conexión no se anota nada (bug: si la tienda se cerraba con la conexión cortada, el "ya no
    // compro" se perdía y el host lo seguía viendo comprando). Al volver ("joined") se manda de nuevo con _force.
    if (net_is_client() && !global.net.connected) return;
    var _sh = global.shop;
    var _b = shop_busy_devices();
    var _sig = json_stringify(_b);
    if (_sh != undefined) { if (!_force && _sh.busy_sig == _sig) return; _sh.busy_sig = _sig; }
    if (net_is_client()) {
        var _locals = [];
        for (var i = 0; i < array_length(_b); i++) {
            var _l = net_client_local_index(_b[i][0], _b[i][1]);
            if (_l >= 0) array_push(_locals, _l);
        }
        net_send(global.net.tcp, { t: "shop_busy", locals: _locals });
        return;
    }
    var _pj = global.match.players_joined;
    for (var i = 0; i < array_length(_pj); i++) {
        if (_pj[i].device_type == "net" || _pj[i].device_type == "dummy") continue;
        var _busy = false;
        for (var k = 0; k < array_length(_b); k++) if (_b[k][0] == _pj[i].device_type && _b[k][1] == _pj[i].device_index) _busy = true;
        if (_busy != (_pj[i][$ "shopping"] ?? false)) { _pj[i].shopping = _busy; net_players_changed(); }
    }
}

/// @desc Host: un equipo LAN avisó cuáles de sus jugadores siguen comprando (locals = sus índices locales).
function net_host_receive_shop_busy(_socket, _m) {
    var _locals = is_array(_m[$ "locals"]) ? _m.locals : [];
    for (var _l = 0; _l < NET_KEY_LOCALS; _l++) {
        var _i = lobby_find_device("net", net_key_make(_socket, _l));
        if (_i < 0) continue;
        var _busy = array_contains(_locals, _l);
        if (_busy != (global.match.players_joined[_i][$ "shopping"] ?? false)) {
            global.match.players_joined[_i].shopping = _busy;
            net_players_changed();
        }
    }
}

/// @desc El turno que se está atendiendo, o undefined si ya pasaron todos.
function shop_current_turn() {
    var _sh = global.shop;
    return (_sh != undefined && _sh.turn < array_length(_sh.turns)) ? _sh.turns[_sh.turn] : undefined;
}

/// @desc Un frame de la teletienda. Entra el anuncio (estática, la imagen se abre); atiende al turno actual y con
///       LISTO (o al acabarse su tiempo) pasa al siguiente con un corte; cuando pasaron todos, el anuncio sale (la
///       imagen se cierra como una tele que se apaga) y se cierra.
function shop_step() {
    var _sh = global.shop;
    if (_sh == undefined) return;
    if (_sh.phase == "in" && _sh.anim == 0 && screen_transition_busy()) return;   // entra cuando la casa ya se prendió
    _sh.anim++;
    if (_sh.cut > 0) _sh.cut--;
    if (_sh.talk > 0) _sh.talk--;
    switch (_sh.phase) {
        case "in":
            if (_sh.anim >= SHOP_AD_IN_FRAMES) { _sh.phase = "on"; _sh.anim = 0; }
            break;
        case "on":
            var _t = shop_current_turn();
            if (_t != undefined) {
                if (_t.fresh) _t.fresh = false;   // su primer frame solo se muestra
                else if (!_t.done && ui_menu_top(_t.menu) != undefined && !(_sh.after_match && pause_input_blocked())) ui_menu_step(_t.menu);
                if (_sh.after_match && --_sh.timer <= 0) _t.done = true;   // se acabó su tiempo
                if (_t.done) {
                    _sh.turn++;
                    _sh.timer = SHOP_TURN_SECONDS * room_speed;
                    _sh.say = irandom(99);
                    if (shop_current_turn() != undefined) _sh.cut = SHOP_AD_CUT_FRAMES;   // corte al siguiente
                }
            }
            if (shop_current_turn() == undefined) { _sh.phase = "out"; _sh.anim = 0; }
            break;
        case "out":
            if (_sh.anim >= SHOP_AD_OUT_FRAMES) { shop_finish(); return; }
            break;
    }
    if (_sh.after_match) shop_sync_busy();
}

/// @desc Cierra la teletienda y hace lo que corresponde (volver al menú...).
function shop_finish() {
    var _f = global.shop.on_finish;
    shop_cancel();
    if (_f != undefined) _f();
}

/// @desc Cierra la teletienda sin más (nadie queda "comprando").
function shop_cancel() {
    var _sh = global.shop;
    if (_sh == undefined) return;
    if (surface_exists(_sh.surf)) surface_free(_sh.surf);
    var _was_after = _sh.after_match;
    global.shop = undefined;
    if (_was_after) shop_sync_busy();
}

// =============================================================================
// DIBUJO: un ANUNCIO de la tele (la teletienda de Michi Millones) en un recuadro encima de lo que haya detrás
// =============================================================================

/// @desc El recuadro del anuncio (GUI): [x1, y1, x2, y2]. Deja ver la casa abajo (los que siguen comprando).
function shop_ad_rect() {
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    return [_gw * SHOP_AD_X1, _gh * SHOP_AD_Y1, _gw * (1 - SHOP_AD_X1), _gh * SHOP_AD_Y2];
}

/// @desc Dónde va cada cosa del programa (GUI), dentro del recuadro: { x1, x2 (mostrador), counter_y (arriba del
///       mostrador), counter_h, tags_y (etiquetas de precio), vx, vy (base del vendedor), vs (su escala), hs (escala
///       de los gorros), r (el recuadro) }.
function shop_stage() {
    var _r = shop_ad_rect();
    var _w = _r[2] - _r[0], _h = _r[3] - _r[1];
    var _x1 = _r[0] + _w * SHOP_COUNTER_X1, _x2 = _r[2] - _w * SHOP_COUNTER_X1;
    var _cy = _r[1] + _h * SHOP_COUNTER_Y;
    var _ch = _h * SHOP_COUNTER_H;
    var _vs = max(1, floor(_h * SHOP_VENDOR_H / sprite_get_height(spr_merchant)));
    var _hs = clamp(floor(min((_x2 - _x1) / SHOP_SLOTS * 0.5, _h * 0.18) / sprite_get_width(spr_hats)), 1, _vs);   // no más grandes que él
    return { x1: _x1, x2: _x2, counter_y: _cy, counter_h: _ch, tags_y: _cy + _ch + _h * 0.04,
             vx: (_r[0] + _r[2]) / 2, vy: _cy + max(2, _ch * 0.08), vs: _vs, hs: _hs, r: _r };   // el mostrador le tapa el corte del busto
}

/// @desc Draw GUI: el anuncio. Entra con estática y la imagen que se abre desde una raya (como una tele que se
///       prende); entre turnos, un corte con estática; al salir, se cierra en una raya y un punto.
function shop_draw() {
    var _sh = global.shop;
    if (_sh == undefined) return;
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    var _r = shop_ad_rect();
    var _rw = _r[2] - _r[0], _rh = _r[3] - _r[1];
    // Cuánto está abierta la imagen (0 = una raya) y cuánta estática tiene.
    var _open = 1, _line = 1, _static = 0;
    if (_sh.phase == "in") {
        var _k = _sh.anim / SHOP_AD_IN_FRAMES;
        _line = clamp(_k / 0.25, 0, 1);                       // primero la raya crece a lo ancho
        _open = clamp((_k - 0.25) / 0.35, 0, 1);              // después se abre a lo alto
        _static = 1 - clamp((_k - 0.45) / 0.55, 0, 1);        // y la estática se va
    } else if (_sh.phase == "out") {
        var _k = _sh.anim / SHOP_AD_OUT_FRAMES;
        _static = clamp(_k / 0.3, 0, 1);
        _open = 1 - clamp((_k - 0.25) / 0.4, 0, 1);
        _line = 1 - clamp((_k - 0.65) / 0.35, 0, 1);
    }
    _static = max(_static, _sh.cut / SHOP_AD_CUT_FRAMES);
    // Lo de atrás se oscurece un poco (más desde el menú: ahí no hay casa que mirar).
    draw_set_alpha((_sh.from_menu ? 0.85 : 0.35) * max(_line, _open));
    draw_rectangle_colour(0, 0, _gw, _gh, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    // El programa se dibuja en una superficie del tamaño de la GUI y se pega en el recuadro (abriéndose).
    if (_open > 0) {
        if (!surface_exists(_sh.surf) || surface_get_width(_sh.surf) != _gw || surface_get_height(_sh.surf) != _gh) {
            if (surface_exists(_sh.surf)) surface_free(_sh.surf);
            _sh.surf = surface_create(_gw, _gh);
        }
        surface_set_target(_sh.surf);
        draw_clear_alpha(c_black, 0);
        shop_draw_program(_sh, _static);
        surface_reset_target();
        var _h = max(2, _rh * _open);
        var _y0 = _r[1] + (_rh - _h) / 2;
        // En franjas: con estática, algunas se corren de costado (la imagen "se rompe").
        var _bands = 24, _bh = _rh / _bands;
        for (var i = 0; i < _bands; i++) {
            var _off = (_static > 0 && random(1) < _static * 0.5) ? irandom_range(-1, 1) * _rw * 0.04 * _static : 0;
            draw_surface_part_ext(_sh.surf, _r[0], _r[1] + i * _bh, _rw, ceil(_bh) + 1, _r[0] + _off, _y0 + i * _bh * _open,
                                  1, _open, c_white, 1);
        }
        shop_draw_static(_r[0], _y0, _r[2], _y0 + _h, _static);
        shop_draw_frame(_r[0], _y0, _r[2], _y0 + _h);
    } else if (_line > 0) {
        // Solo la raya blanca (y al final, un punto).
        var _cx = (_r[0] + _r[2]) / 2, _cy = (_r[1] + _r[3]) / 2, _hw = _rw / 2 * _line;
        draw_rectangle_colour(_cx - _hw, _cy - 2, _cx + _hw, _cy + 2, c_white, c_white, c_white, c_white, false);
    }
}

/// @desc Marco del anuncio: borde oscuro y dorado, como el de la tele del canal.
function shop_draw_frame(_x1, _y1, _x2, _y2) {
    var _b = max(2, ui_scale() * 3);
    for (var i = 0; i < _b; i++) draw_rectangle_colour(_x1 - i, _y1 - i, _x2 + i, _y2 + i, c_black, c_black, c_black, c_black, true);
    draw_rectangle_colour(_x1 - _b, _y1 - _b, _x2 + _b, _y2 + _b, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, true);
}

/// @desc Estática de tele sobre el rectángulo (_amount 0..1): puntitos y rayas claras.
function shop_draw_static(_x1, _y1, _x2, _y2, _amount) {
    if (_amount <= 0) return;
    var _w = _x2 - _x1, _h = _y2 - _y1;
    var _cell = max(3, ui_scale() * 4);
    draw_set_alpha(0.85 * _amount);
    var _n = floor(_w * _h / (_cell * _cell) * 0.35 * _amount);
    _n = min(_n, 1800);
    for (var i = 0; i < _n; i++) {
        var _x = _x1 + random(_w - _cell), _y = _y1 + random(_h - _cell);
        var _c = choose(c_white, c_ltgray, c_gray, c_dkgray);
        draw_rectangle_colour(_x, _y, _x + _cell, _y + _cell, _c, _c, _c, _c, false);
    }
    draw_set_alpha(0.5 * _amount);
    for (var i = 0; i < 3; i++) {
        var _y = _y1 + random(_h);
        draw_rectangle_colour(_x1, _y, _x2, _y + _cell, c_white, c_white, c_white, c_white, false);
    }
    draw_set_alpha(1);
}

/// @desc El programa (dentro del recuadro): estudio, vendedor, mostrador, gorros, etiquetas y zócalos del anuncio.
function shop_draw_program(_sh, _static) {
    var _g = shop_stage();
    var _r = _g.r;
    var _rw = _r[2] - _r[0], _rh = _r[3] - _r[1];
    var _gh = display_get_gui_height();
    var _f = global.tv.frame;
    // Estudio: fondo de teletienda (rayos de colores girando detrás del vendedor) y piso.
    draw_rectangle_colour(_r[0], _r[1], _r[2], _r[3], SHOP_AD_BG_TOP, SHOP_AD_BG_TOP, SHOP_AD_BG, SHOP_AD_BG, false);
    // El fondo ya dejó el recuadro opaco: lo demás no toca el alfa de la superficie (si no, el texto y lo
    // semitransparente la "agujerean" y se ve la casa a través del programa).
    gpu_set_colorwriteenable(true, true, true, false);
    var _rad = max(_rw, _rh);
    draw_set_alpha(0.22);
    for (var i = 0; i < 12; i++) {
        var _a = _f * 0.4 + i * 30;
        var _c = (i mod 2 == 0) ? TV_COL_GOLD : SHOP_AD_RAY;
        draw_triangle_colour(_g.vx, _g.counter_y, _g.vx + lengthdir_x(_rad, _a), _g.counter_y + lengthdir_y(_rad, _a),
                             _g.vx + lengthdir_x(_rad, _a + 15), _g.counter_y + lengthdir_y(_rad, _a + 15), _c, _c, _c, false);
    }
    draw_set_alpha(1);
    var _t = shop_current_turn();
    // Lo que dice el vendedor: a quién atiende, o qué pasó con la compra (o una frase, alternando).
    var _say = "";
    if (_t != undefined) {
        var _p = profile_get(_t.pid);
        var _phr = global.ui_text[$ "shop"][$ "vendor"] ?? [];
        var _alt = array_length(_phr) > 0 && ((_f div SHOP_SAY_FRAMES) mod 2 == 1);
        _say = (_t.msg != "") ? _t.msg : (_alt ? _phr[(_sh.say + _f div (SHOP_SAY_FRAMES * 2)) mod array_length(_phr)]
                                              : text("shop.offer", { nombre: (_p != undefined) ? _p.name : "" }));
    } else {
        _say = text("shop.bye");
    }
    if (_say != _sh.line) { _sh.line = _say; _sh.talk = min(SHOP_TALK_MAX, string_length(_say) * 2); }
    if (_sh.talk > 0 && _sh.talk mod SHOP_VOICE_EVERY == 0 && _sh.phase == "on") {
        audio_play_sfx(snd_voice_lalo, SHOW_VOICE_PITCH_VAR, SFX_PRIORITY_NORMAL, 0.5, false);
        music_duck();   // el vendedor habla: la música baja (scr_audio)
    }
    // El vendedor (detrás del mostrador: se le ve el busto) moviendo la boca si habla.
    var _pose = show_host_pose(_sh.talk > 0, _sh.talk, 4);
    draw_sprite_ext(spr_merchant, _pose, _g.vx, _g.vy, _g.vs, _g.vs, 0, c_white, 1);
    // Mostrador (madera con borde claro) y, encima, los 3 gorros del jugador de turno.
    var _ch = _g.counter_h;
    draw_rectangle_colour(_g.x1, _g.counter_y, _g.x2, _g.counter_y + _ch, SHOP_COUNTER_COL, SHOP_COUNTER_COL, SHOP_COUNTER_DARK, SHOP_COUNTER_DARK, false);
    draw_rectangle_colour(_g.x1, _g.counter_y, _g.x2, _g.counter_y + max(2, _ch * 0.12), SHOP_COUNTER_TOP, SHOP_COUNTER_TOP, SHOP_COUNTER_TOP, SHOP_COUNTER_TOP, false);
    var _cw = (_g.x2 - _g.x1) / SHOP_SLOTS;
    if (_t != undefined) {
        var _focus = ui_menu_top(_t.menu)[$ "focus"] ?? -1;
        for (var k = 0; k < SHOP_SLOTS; k++) {
            var _hat = hat_index_of(shop_turn_stock(_t, k));
            if (_hat < 1) continue;
            var _cx = _g.x1 + _cw * (k + 0.5);
            var _bob = (k == _focus) ? -abs(dsin(_f * 4)) * _g.hs * 2 : 0;   // el elegido salta un poquito
            var _a = shop_turn_sold(_t, k) ? 0.35 : 1;
            draw_sprite_ext(spr_hats, _hat, _cx, _g.counter_y + _bob, _g.hs, _g.hs, 0, c_white, _a);
            draw_set_font(fnt_body);
            draw_set_halign(fa_center);
            draw_set_valign(fa_top);
            var _nm = hat_get_name(_hat);
            var _ns = min(ui_scale(), _cw * 0.92 / max(1, string_width(_nm)));   // que entre en su lugar del mostrador
            draw_text_transformed_colour(_cx, _g.counter_y + _ch * 0.3, _nm, _ns, _ns, 0, c_white, c_white, c_white, c_white, 1);
        }
        draw_set_halign(fa_left);
        shop_draw_buy_fx(_sh, _g, _cw);
        ui_menu_draw_items(_t.menu, ui_menu_top(_t.menu));
    }
    // Globo de lo que dice, sobre su cabeza (más angosto si LISTO va en la esquina, en el celular).
    var _tm = (_t != undefined && !_t.done) ? ui_menu_top(_t.menu) : undefined;
    var _corner = _tm != undefined && ui_menu_corner_back(_tm) != undefined;
    var _say_x = _g.vx, _say_w = (_r[2] - _r[0]) * SHOP_SAY_W;
    if (_corner) {   // a la izquierda de LISTO, con casi todo el ancho: entra en una línea
        var _lb = ui_menu_back_rect(_tm);
        _say_x = (_r[0] + _lb[0]) / 2;
        _say_w = _lb[0] - _r[0] - 12 * ui_scale();
    }
    text_fx_draw(_say_x, _g.vy - sprite_get_height(spr_merchant) * _g.vs * 0.92, _say, fnt_body, ui_scale(), MENU_COLOR,
                 fa_center, fa_bottom, _say_w, -1, ui_scale());   // con efectos (Scribble)
    ui_draw_logo(text("shop.title"), (_r[1] + _rh * 0.03) / _gh);
    // Zócalos del anuncio: arriba a la izquierda "PUBLICIDAD"; arriba a la derecha "¡LLAME YA!" titilando.
    var _s = ui_scale();
    draw_set_font(fnt_body);
    draw_set_valign(fa_top);
    var _pad = 6 * _s, _th = string_height("M") * _s;
    var _tag = text("shop.ad_tag");
    var _tw = string_width(_tag) * _s;
    draw_rectangle_colour(_r[0], _r[1], _r[0] + _tw + _pad * 2, _r[1] + _th + _pad, c_red, c_red, c_red, c_red, false);
    draw_set_halign(fa_left);
    draw_text_transformed_colour(_r[0] + _pad, _r[1] + _pad / 2, _tag, _s, _s, 0, c_white, c_white, c_white, c_white, 1);
    if (_corner) ui_menu_draw_corner_back(_tm);   // celular: LISTO
    else {   // "¡LLAME YA!" tiembla (marca [shake] en ui_es.json)
        text_fx_draw(_r[2] - _pad, _r[1] + _pad / 2, text("shop.call_now"), fnt_body, _s, TV_COL_GOLD, fa_right, fa_top, -1, -1, 0);
    }
    // Abajo: placa del vendedor (como los zócalos del canal) y una cinta que corre con la letra chica.
    var _by = _r[3] - _th - _pad;
    draw_rectangle_colour(_r[0], _by, _r[2], _r[3], c_black, c_black, c_black, c_black, false);
    var _name = text("shop.vendor_name"), _role = text("shop.vendor_role");
    var _nw = string_width(_name) * _s + _pad * 2, _rlw = string_width(_role) * _s + _pad * 2;
    var _ticker = text("shop.ticker");
    var _kw = string_width(_ticker) * _s + _rw * 0.3;
    var _kx = _r[2] - ((_f * 2 * _s) mod (_kw + _rw - _nw - _rlw));
    draw_set_halign(fa_left);
    draw_text_transformed_colour(_kx, _by + _pad / 2, _ticker, _s, _s, 0, c_ltgray, c_ltgray, c_ltgray, c_ltgray, 1);
    draw_rectangle_colour(_r[0], _by, _r[0] + _nw, _r[3], TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, TV_COL_BRAND, false);
    draw_rectangle_colour(_r[0] + _nw, _by, _r[0] + _nw + _rlw, _r[3], TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, TV_COL_TICKER, false);
    draw_text_transformed_colour(_r[0] + _pad, _by + _pad / 2, _name, _s, _s, 0, c_white, c_white, c_white, c_white, 1);
    draw_text_transformed_colour(_r[0] + _nw + _pad, _by + _pad / 2, _role, _s, _s, 0, c_black, c_black, c_black, c_black, 1);
    // Las monedas de quien compra (y, después de la partida, su turno y su tiempo), arriba de la placa.
    var _p = (_t != undefined) ? profile_get(_t.pid) : undefined;
    if (_p != undefined) {
        var _info = text("shop.wallet", { nombre: _p.name, n: _p.coins });
        if (_sh.after_match) _info += "   ·   " + text("shop.turn_timer", { n: _sh.turn + 1, de: array_length(_sh.turns), s: max(0, ceil(_sh.timer / room_speed)) });
        // Dentro de la cinta de abajo, a la derecha (con la letra grande de PC ya no entra arriba de los precios).
        // Nombre largo / muchas monedas: se achica para no tapar la placa del vendedor.
        var _room = (_r[2] - _r[0]) - _nw - _rlw - _pad * 2;
        var _is = min(_s, _room / max(1, string_width(_info)));
        var _iw = string_width(_info) * _is + _pad * 3;
        draw_rectangle_colour(_r[2] - _iw, _by, _r[2], _r[3], UI_PLATE_INK, UI_PLATE_INK, UI_PLATE_INK, UI_PLATE_INK, false);
        var _lw = max(1, round(_s));   // un filete dorado separa las monedas de la cinta que corre
        draw_rectangle_colour(_r[2] - _iw, _by, _r[2] - _iw + _lw, _r[3], TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, false);
        draw_set_halign(fa_right);
        draw_set_valign(fa_middle);
        draw_text_transformed_colour(_r[2] - _pad, (_by + _r[3]) / 2, _info, _is, _is, 0, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, 1);
        draw_set_valign(fa_top);
    }
    gpu_set_colorwriteenable(true, true, true, true);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

/// @desc Pantalla del menú principal "Teletienda" (scr_menu_screens): el turno del jugador 1; con LISTO, vuelve.
function menu_screen_shop() {
    shop_open_menu(undefined);
    return {
        id: "shop", title: "", items: [],
        custom_step: function(_m, _nav) {
            shop_step();
            if (global.shop == undefined) ui_menu_pop(_m);
            return true;
        },
        on_close: function() { shop_cancel(); },
        draw_extra: function(_m) { shop_draw(); },
    };
}

// =============================================================================
// EN LA CASA: los que siguen comprando se ven "fuera de señal"
// =============================================================================

/// @desc Draw de obj_player (antes del cuerpo): dos copias corridas, roja y celeste, como una imagen con interferencia.
function player_draw_shopping_ghosts() {
    var _j = ((global.tv.frame div 3) mod 2 == 0) ? SHOP_GLITCH_JITTER : -SHOP_GLITCH_JITTER;
    if (irandom(5) == 0) _j *= 2;   // de vez en cuando, un tirón más grande
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(sprite_index, image_index, x - _j, y, facing, 1, 0, c_red, 0.7);
    draw_sprite_ext(sprite_index, image_index, x + _j, y, facing, 1, 0, c_aqua, 0.7);
    gpu_set_blendmode(bm_normal);
}

/// @desc Transparencia del cuerpo de quien sigue comprando: titila (a veces casi desaparece).
function player_shopping_alpha() {
    return (irandom(9) == 0) ? 0.35 : 0.85;
}

/// @desc Draw de obj_player (al final): rayas horizontales claras y oscuras que corren por el mapache.
function player_draw_shopping_static() {
    var _h = bbox_bottom - bbox_top + 1;
    if (_h <= 0) return;
    var _x1 = bbox_left - SHOP_GLITCH_JITTER * 2, _x2 = bbox_right + SHOP_GLITCH_JITTER * 2;
    var _roll = (global.tv.frame * 0.7) mod _h;   // una banda que baja
    draw_set_alpha(0.35);
    draw_rectangle_colour(_x1, bbox_top + _roll, _x2, bbox_top + _roll + 1, c_white, c_white, c_white, c_white, false);
    for (var i = 0; i < 3; i++) {
        var _y = bbox_top + irandom(_h - 1);
        var _c = choose(c_white, c_black, c_ltgray);
        draw_set_alpha(random_range(0.3, 0.6));
        draw_line_colour(_x1 + irandom(3), _y, _x2 - irandom(3), _y, _c, _c);
    }
    draw_set_alpha(1);
}

/// @desc Draw GUI de la casa: "Comprando..." (los puntitos van y vienen) sobre la cabeza de cada uno que sigue en la
///       teletienda (de este equipo o de otro de la LAN).
function shop_draw_buying_tags() {
    var _dots = string_repeat(".", 1 + (global.tv.frame div 20) mod 3);
    var _txt = text("shop.buying") + _dots;
    var _s = ui_scale();
    with (obj_player) {
        if (!player_is_shopping(player_index)) continue;
        var _gx = world_to_gui_x(x), _gy = world_to_gui_y(bbox_top) - 6 * _s;
        if (irandom(7) == 0) _gx += irandom_range(-3, 3) * _s;   // el cartel también tiembla un poco
        text_fx_draw(_gx, _gy, "[wobble]" + _txt + "[/wobble]", fnt_body, _s, MENU_COLOR, fa_center, fa_bottom, -1, -1, _s);
    }
}

/// @desc Festejo de una compra: destello dorado sobre el gorro y confeti sobre el mostrador (tiras de pixelfx,
///       Doc/arte/importar_fx.py). Avanza solo mientras se dibuja; se borra al terminar el confeti.
function shop_draw_buy_fx(_sh, _g, _cw) {
    for (var i = array_length(_sh.fx) - 1; i >= 0; i--) {
        var _e = _sh.fx[i];
        _e.t++;
        var _cx = _g.x1 + _cw * (_e.slot + 0.5);
        var _fb = _e.t * SHOP_FX_BURST_FPS / game_get_speed(gamespeed_fps);
        var _fc = _e.t * SHOP_FX_CONFETTI_FPS / game_get_speed(gamespeed_fps);
        if (_fb < sprite_get_number(spr_fx_buy_burst)) draw_sprite_ext(spr_fx_buy_burst, _fb, _cx, _g.counter_y, _g.hs, _g.hs, 0, c_white, 1);
        if (_fc < sprite_get_number(spr_fx_confetti)) draw_sprite_ext(spr_fx_confetti, _fc, (_g.x1 + _g.x2) / 2, _g.counter_y, max(1, _g.hs div 2), max(1, _g.hs div 2), 0, c_white, 1);   // chico y al centro: no tapa al vendedor
        else array_delete(_sh.fx, i, 1);
    }
}
