/// @file scr_shop_ui
/// TELETIENDA: un PROGRAMA del canal (plan_perfiles.md §6.7, como lo pidió el usuario): un vendedor detrás de un
/// mostrador y, delante de él, los 3 gorros del surtido de UN jugador. Atiende POR TURNOS a los jugadores de este
/// equipo (en local, uno por vez; en LAN cada equipo tiene su propio vendedor). Los invitados no tienen turno.
/// Se abre al terminar la partida (si se vota "Volver a la casa") y desde el menú principal (el jugador 1).
///   global.shop = undefined | { turns: [turno], turn, timer, after_match, from_menu, on_finish, waiting, sent }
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
    array_push(_items, ui_button("shop.done", method({ t: _t }, function(_m) { t.done = true; t.armed = -1; }), { primary: true, span: SHOP_SLOTS }));
    _s.items = _items;
    _s.area = function() {
        var _g = shop_stage();
        return [_g.x1, _g.tags_y, _g.x2, _g.tags_y];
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
        ui_sfx("confirm");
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
///       _after_match: cada turno con cuenta de SHOP_TURN_SECONDS. _on_finish: qué hacer al cerrarse (host/local
///       después de la partida: volver a la casa; cliente: nada, el host lo lleva).
function shop_open(_after_match, _on_finish = undefined) {
    var _devs = house_local_devices();
    var _turns = [];
    for (var i = 0; i < array_length(_devs); i++) {
        var _pid = house_device_profile(_devs[i]);
        if (profile_get(_pid) != undefined) array_push(_turns, shop_turn_create(_devs[i], _pid));
    }
    global.shop = { turns: _turns, turn: 0, timer: SHOP_TURN_SECONDS * room_speed, after_match: _after_match,
                    from_menu: false, on_finish: _on_finish, waiting: [], sent: false, say: irandom(99),
                    wait_timer: (SHOP_TURN_SECONDS * NET_KEY_LOCALS + SHOP_WAIT_EXTRA) * room_speed };   // tope de espera LAN
}

/// @desc Desde el menú principal: el turno del jugador 1 (sin dueño: cualquier control) y sin apuro.
function shop_open_menu(_on_finish) {
    global.shop = { turns: [shop_turn_create(undefined, global.profiles.active)], turn: 0, timer: 0, after_match: false,
                    from_menu: true, on_finish: _on_finish, waiting: [], sent: false, say: irandom(99), wait_timer: 0 };
}

/// @desc Host o local, al votarse "Volver a la casa": cada equipo abre su teletienda; al terminar todos, a la casa.
function shop_after_match_begin() {
    net_call(shop_open_after_match_client, []);
    shop_open(true, match_return_to_lobby);
    if (net_is_host()) global.shop.waiting = variable_struct_get_names(global.net.clients);   // cada equipo avisa shop_done
}

/// @desc Cliente LAN (lo llama el host con net_call): su propio vendedor; la cierra el cambio de room del host.
function shop_open_after_match_client() {
    shop_open(true, undefined);
}

/// @desc Host: un equipo LAN terminó de comprar (o se desconectó).
function net_host_shop_done(_socket) {
    if (global.shop == undefined) return;
    var _k = array_get_index(global.shop.waiting, string(_socket));
    if (_k < 0) _k = array_get_index(global.shop.waiting, _socket);
    if (_k >= 0) array_delete(global.shop.waiting, _k, 1);
}

/// @desc El turno que se está atendiendo, o undefined si ya pasaron todos.
function shop_current_turn() {
    var _sh = global.shop;
    return (_sh != undefined && _sh.turn < array_length(_sh.turns)) ? _sh.turns[_sh.turn] : undefined;
}

/// @desc Un frame de la teletienda: atiende al turno actual; con LISTO (o al acabarse su tiempo) pasa al siguiente.
///       Cuando pasaron todos (y los equipos LAN avisaron), se cierra. El cliente solo avisa que terminó.
function shop_step() {
    var _sh = global.shop;
    if (_sh == undefined) return;
    var _t = shop_current_turn();
    if (_t != undefined) {
        if (_t.fresh) _t.fresh = false;   // su primer frame solo se muestra
        else if (!_t.done && ui_menu_top(_t.menu) != undefined) ui_menu_step(_t.menu);
        if (_sh.after_match && --_sh.timer <= 0) _t.done = true;   // se acabó su tiempo
        if (_t.done) { _sh.turn++; _sh.timer = SHOP_TURN_SECONDS * room_speed; _sh.say = irandom(99); }
    }
    var _all = (shop_current_turn() == undefined);
    if (_sh.after_match && net_is_client() && room != rm_podium) { global.shop = undefined; return; }
    if (_sh.after_match && net_is_client()) {
        if (_all && !_sh.sent) { _sh.sent = true; net_send(global.net.tcp, { t: "shop_done" }); }
        return;
    }
    if (_sh.after_match && !net_is_client() && array_length(_sh.waiting) > 0 && --_sh.wait_timer <= 0) _sh.waiting = [];
    if (_all && array_length(_sh.waiting) == 0) shop_finish();
}

/// @desc Cierra la teletienda y hace lo que corresponde (volver a la casa, volver al menú...).
function shop_finish() {
    var _f = global.shop.on_finish;
    global.shop = undefined;
    if (_f != undefined) _f();
}

// =============================================================================
// DIBUJO: el estudio, el vendedor, el mostrador y los 3 gorros
// =============================================================================

/// @desc Dónde va cada cosa del programa (GUI): { x1, x2 (mostrador), counter_y (arriba del mostrador), tags_y
///       (etiquetas de precio), vx, vy (pies del vendedor), vs (su escala), hs (escala de los gorros) }.
function shop_stage() {
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    var _x1 = _gw * SHOP_COUNTER_X1, _x2 = _gw * (1 - SHOP_COUNTER_X1);
    var _cy = _gh * SHOP_COUNTER_Y;
    var _vs = max(1, floor(_gh * SHOP_VENDOR_H / sprite_get_height(spr_player_run)));
    var _hs = max(1, floor(min((_x2 - _x1) / SHOP_SLOTS * 0.5, _gh * 0.16) / sprite_get_width(spr_hats)));
    return { x1: _x1, x2: _x2, counter_y: _cy, tags_y: _cy + _gh * SHOP_COUNTER_H + _gh * 0.03,
             vx: _gw / 2, vy: _cy + _gh * 0.05, vs: _vs, hs: _hs };
}

/// @desc Draw GUI: el programa entero (oscurece lo de atrás). El vendedor es el mapache del canal (sin gorro).
function shop_draw() {
    var _sh = global.shop;
    if (_sh == undefined) return;
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    var _g = shop_stage();
    // Estudio: fondo oscuro con un reflector sobre el vendedor.
    draw_set_alpha(0.95);
    draw_rectangle_colour(0, 0, _gw, _gh, UI_PLATE_INK, UI_PLATE_INK, c_black, c_black, false);
    draw_set_alpha(0.18);
    draw_triangle_colour(_g.vx - _gw * 0.05, 0, _g.vx + _gw * 0.05, 0, _g.vx, _g.counter_y, TV_COL_GOLD, TV_COL_GOLD, c_black, false);
    draw_triangle_colour(_g.vx - _gw * 0.05, 0, _g.vx - _gw * 0.22, _g.counter_y, _g.vx + _gw * 0.22, _g.counter_y, TV_COL_GOLD, c_black, c_black, false);
    draw_set_alpha(1);
    ui_draw_logo(text("shop.title"), 0.07);
    draw_set_font(fnt_body);
    draw_set_halign(fa_right);
    draw_set_valign(fa_top);
    draw_text_transformed_colour(_gw * 0.97, _gh * 0.04, text("shop.live"), ui_scale(), ui_scale(), 0, c_red, c_red, c_red, c_red, 1);
    var _dot = string_height("M") * ui_scale() * 0.35, _dx = _gw * 0.97 - string_width(text("shop.live")) * ui_scale() - _dot * 1.6;
    if ((global.tv.frame div 30) mod 2 == 0) draw_circle_colour(_dx, _gh * 0.04 + string_height("M") * ui_scale() * 0.5, _dot, c_red, c_red, false);   // titila
    draw_set_halign(fa_left);
    var _t = shop_current_turn();
    // El vendedor (detrás del mostrador: se le ven la cabeza y el torso).
    racoon_draw_look(SHOP_VENDOR_COLOR, 0, _g.vx, _g.vy, _g.vs, (global.tv.frame div 40) mod 2, 300);   // sin gorro: no se confunde con lo que vende
    // Mostrador (madera con borde claro) y, encima, los 3 gorros del jugador de turno.
    var _ch = _gh * SHOP_COUNTER_H;
    draw_rectangle_colour(_g.x1, _g.counter_y, _g.x2, _g.counter_y + _ch, SHOP_COUNTER_COL, SHOP_COUNTER_COL, SHOP_COUNTER_DARK, SHOP_COUNTER_DARK, false);
    draw_rectangle_colour(_g.x1, _g.counter_y, _g.x2, _g.counter_y + max(2, _ch * 0.12), SHOP_COUNTER_TOP, SHOP_COUNTER_TOP, SHOP_COUNTER_TOP, SHOP_COUNTER_TOP, false);
    var _cw = (_g.x2 - _g.x1) / SHOP_SLOTS;
    if (_t != undefined) {
        var _focus = ui_menu_top(_t.menu)[$ "focus"] ?? -1;
        for (var k = 0; k < SHOP_SLOTS; k++) {
            var _hat = hat_index_of(shop_turn_stock(_t, k));
            if (_hat < 1) continue;
            var _cx = _g.x1 + _cw * (k + 0.5);
            var _bob = (k == _focus) ? -abs(dsin(global.tv.frame * 4)) * _g.hs * 2 : 0;   // el elegido salta un poquito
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
        ui_menu_draw_items(_t.menu, ui_menu_top(_t.menu));
        // Lo que dice el vendedor: a quién atiende, o qué pasó con la compra.
        var _p = profile_get(_t.pid);
        var _phr = global.ui_text[$ "shop"][$ "vendor"] ?? [];
        var _alt = array_length(_phr) > 0 && ((global.tv.frame div SHOP_SAY_FRAMES) mod 2 == 1);   // la oferta y una frase, alternando
        var _line = (_t.msg != "") ? _t.msg : (_alt ? _phr[(_sh.say + global.tv.frame div (SHOP_SAY_FRAMES * 2)) mod array_length(_phr)]
                                                    : text("shop.offer", { nombre: _p.name }));
        draw_set_font(fnt_body);
        ui_draw_hint_at(_line, _g.vx, _g.vy - sprite_get_height(spr_player_run) * _g.vs - 8);
        ui_draw_body(text("shop.wallet", { nombre: _p.name, n: _p.coins }), 0.17, TV_COL_GOLD);
    }
    if (_sh.after_match) {
        var _msg = (_t == undefined) ? text("shop.waiting")
                 : text("shop.turn_timer", { n: _sh.turn + 1, de: array_length(_sh.turns), s: max(0, ceil(_sh.timer / room_speed)) });
        ui_draw_body(_msg, 0.92, c_ltgray);
    }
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
        on_close: function() { global.shop = undefined; },
        draw_extra: function(_m) { shop_draw(); },
    };
}
