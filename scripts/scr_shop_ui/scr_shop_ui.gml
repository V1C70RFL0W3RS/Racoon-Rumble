/// @file scr_shop_ui
/// TELETIENDA en pantalla (plan_perfiles.md §6.7): una FRANJA por jugador, cada una con su propio menú (dueño = su
/// control) y el vendedor del canal arriba. Se abre al terminar la partida (si se vota "Volver a la casa"; todos los
/// equipos LAN a la vez) y desde el menú principal (una franja, jugador 1).
///   global.shop = undefined | { strips: [franja], timer, after_match, waiting (sockets LAN que todavía compran) }
/// Comprar pide confirmar: la primera vez la placa pregunta "¿Comprar? 120", la segunda compra.

// =============================================================================
// FRANJA DE UN JUGADOR
// =============================================================================

/// @desc Franja de tienda del control _dev con el perfil _pid (-1 = invitado: no puede comprar). _ix / _n = su
///       columna en la pantalla. { dev, pid, ix, n, done, armed (ítem que pregunta, -1), msg, menu }.
function shop_strip_create(_dev, _pid, _ix, _n) {
    var _st = { dev: _dev, pid: _pid, ix: _ix, n: _n, done: false, armed: -1, msg: "", menu: ui_menu_create() };
    _st.menu.owner = _dev;
    var _p = profile_get(_pid);
    if (_p != undefined && array_length(_p.shop.stock) != SHOP_SLOTS) { shop_roll_stock(_p); profile_changed(); }   // perfil viejo
    ui_menu_push(_st.menu, menu_screen_shop_strip(_st));
    return _st;
}

/// @desc La pantalla (para el motor de menús) de una franja: los gorros del surtido, la caja y LISTO.
function menu_screen_shop_strip(_st) {
    var _s = { id: "shop_strip", title: "", strip: _st, layout: "column", style: "plate", fit: true, focus: 0, last_focus: 0 };
    var _items = [];
    if (profile_get(_st.pid) != undefined) {
        for (var k = 0; k < SHOP_SLOTS; k++) array_push(_items, shop_item_button(_st, k));
        array_push(_items, shop_item_button(_st, SHOP_SLOTS));   // la caja sorpresa
    }
    array_push(_items, ui_button("shop.done", method({ st: _st }, function(_m) { st.done = true; st.armed = -1; }), { primary: true }));
    _s.items = _items;
    _s.area = method({ st: _st }, function() {
        var _safe = ui_safe_rect();
        var _sw = _safe[2] - _safe[0];
        var _w = (st.n == 1) ? _sw * SHOP_SINGLE_W : _sw / st.n;   // una sola franja: centrada, no a todo el ancho
        var _x = (st.n == 1) ? _safe[0] + (_sw - _w) / 2 : _safe[0] + st.ix * _w;
        var _y = _safe[1] + (_safe[3] - _safe[1]) * SHOP_STRIP_TOP;
        return [_x + _w * 0.06, _y, _x + _w * 0.94, _y];
    });
    _s.refresh = function(_sc) {   // moverse a otro ítem cancela la pregunta "¿Comprar?"
        if (_sc.focus != _sc.last_focus) { _sc.strip.armed = -1; _sc.last_focus = _sc.focus; }
    };
    _s.on_back = function(_m) { ui_menu_top(_m).strip.armed = -1; };
    return _s;
}

/// @desc Botón de un lugar del surtido (0..SHOP_SLOTS-1) o de la caja (SHOP_SLOTS): dibuja el gorro, el nombre y el
///       precio (o VENDIDO / SIN STOCK / ¿Comprar?).
function shop_item_button(_st, _k) {
    var _b = ui_button((_k < SHOP_SLOTS) ? "shop.slot" : "shop.box", method({ st: _st, k: _k }, function(_m) { shop_strip_press(st, k); }));
    _b.strip = _st;
    _b.slot = _k;
    _b.draw = function(_it, _rect, _focused, _sc, _st = "", _pr = false) {
        var _label = shop_item_label(_it.strip, _it.slot);
        ui_draw_button_box(_rect, _focused, "      " + _label, _sc, _st, _pr, _it);   // lugar a la izquierda para el gorro
        var _hat = (_it.slot < SHOP_SLOTS) ? hat_index_of(shop_strip_stock(_it.strip, _it.slot)) : -1;
        var _h = _rect[3] - _rect[1];
        var _s = max(1, floor(_h * 0.7 / sprite_get_height(spr_hats)));
        var _x = _rect[0] + _h * 0.6, _y = (_rect[1] + _rect[3]) / 2 + sprite_get_height(spr_hats) * _s / 2;
        if (_hat >= 1) draw_sprite_ext(spr_hats, _hat, _x, _y, _s, _s, 0, c_white, 1);
        else if (_it.slot == SHOP_SLOTS) draw_sprite_ext(spr_ui_icons, UI_ICON.CREDITS, _x, (_rect[1] + _rect[3]) / 2, _s, _s, 0, TV_COL_GOLD, 1);
    };
    return _b;
}

/// @desc ID del gorro del lugar _k del surtido de la franja ("" si no hay).
function shop_strip_stock(_st, _k) {
    var _p = profile_get(_st.pid);
    return (_p != undefined && _k < array_length(_p.shop.stock)) ? _p.shop.stock[_k] : "";
}

/// @desc Texto de un ítem: "Chef  120", "VENDIDO", "SIN STOCK", "Caja sorpresa  40" o "¿Comprar?  120".
function shop_item_label(_st, _k) {
    var _p = profile_get(_st.pid);
    if (_p == undefined) return "";
    if (_k == SHOP_SLOTS) {
        return (_st.armed == _k) ? text("shop.confirm", { precio: SHOP_BOX_PRICE }) : text("shop.box_price", { precio: SHOP_BOX_PRICE });
    }
    var _id = _p.shop.stock[_k];
    if (_id == "") return text("shop.empty");
    if (_p.shop.sold[_k] || array_contains(_p.hats, _id)) return text("shop.sold");
    var _price = hat_price(hat_index_of(_id));
    if (_st.armed == _k) return text("shop.confirm", { precio: _price });
    return text("shop.item", { gorro: hat_get_name(hat_index_of(_id)), precio: _price });
}

/// @desc Confirmar un ítem: la primera vez pregunta; la segunda compra (y cuenta qué pasó).
function shop_strip_press(_st, _k) {
    var _p = profile_get(_st.pid);
    if (_p == undefined || _st.done) return;
    if (_st.armed != _k) { _st.armed = _k; _st.msg = ""; return; }
    _st.armed = -1;
    var _res = (_k < SHOP_SLOTS) ? shop_buy_slot(_p, _k) : shop_buy_box(_p);
    var _got = (_k < SHOP_SLOTS) ? ((_res == "ok") ? _p.shop.stock[_k] : "") : ((hat_index_of(_res) >= 1) ? _res : "");
    if (_got != "") {
        _st.msg = text("shop.bought", { gorro: hat_get_name(hat_index_of(_got)) });
        ui_sfx("confirm");
        shop_strip_after_buy(_st);
    } else {
        _st.msg = text("shop." + _res);
        ui_sfx("error");
    }
}

/// @desc Después de comprar: el mapache de ese jugador se lo pone (y en LAN el host conoce el gorro nuevo).
function shop_strip_after_buy(_st) {
    var _p = profile_get(_st.pid);
    if (_p == undefined || _st.dev == undefined) return;   // desde el menú: solo el perfil (ya guardado)
    if (net_is_client()) {
        var _l = net_client_local_index(_st.dev[0], _st.dev[1]);
        if (_l >= 0 && global.net.connected) net_client_send_profile(_l);
        return;
    }
    var _i = lobby_find_device(_st.dev[0], _st.dev[1]);
    if (_i >= 0) lobby_set_profile(_i, profile_player_info(_p));
}

/// @desc Dibuja una franja: arriba nombre y monedas, los ítems, abajo lo último que pasó; terminada, "¡Listo!".
function shop_strip_draw(_st) {
    var _s = ui_menu_top(_st.menu);
    if (_s == undefined) return;
    var _a = _s.area();
    var _gh = display_get_gui_height();
    var _p = profile_get(_st.pid);
    var _cx = (_a[0] + _a[2]) / 2;
    var _sc = ui_scale();
    draw_set_halign(fa_center);
    draw_set_valign(fa_bottom);
    draw_set_font(fnt_title);
    var _name = (_p != undefined) ? _p.name : text("lobby.pick_guest");
    var _ty = _a[1] - _gh * 0.07;
    draw_text_transformed_colour(_cx, _ty, _name, _sc, _sc, 0, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, 1);
    draw_set_font(fnt_body);
    var _sub = (_p != undefined) ? text("profile.coins", { n: _p.coins }) : text("shop.guest");
    draw_text_transformed_colour(_cx, _a[1] - _gh * 0.015, _sub, _sc, _sc, 0, c_white, c_white, c_white, c_white, 1);
    draw_set_valign(fa_top);
    ui_menu_draw_items(_st.menu, _s);
    var _rects = ui_menu_rects(_st.menu, _s);
    var _by = (array_length(_rects) > 0) ? _rects[array_length(_rects) - 1][3] + _gh * 0.015 : _a[1];
    if (_st.msg != "") draw_text_transformed_colour(_cx, _by, _st.msg, _sc, _sc, 0, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, TV_COL_GOLD, 1);
    if (_st.done) {
        draw_set_alpha(0.6);
        draw_rectangle_colour(_a[0], _a[1], _a[2], _by + _gh * 0.05, c_black, c_black, c_black, c_black, false);
        draw_set_alpha(1);
        draw_text_transformed_colour(_cx, (_a[1] + _by) / 2, text("shop.ready"), _sc, _sc, 0, c_white, c_white, c_white, c_white, 1);
    }
    draw_set_halign(fa_left);
}

/// @desc Un frame de una franja (si no terminó).
function shop_strip_step(_st) {
    if (_st.done || ui_menu_top(_st.menu) == undefined) return;
    ui_menu_step(_st.menu);
}

// =============================================================================
// LA TELETIENDA (sesión)
// =============================================================================

/// @desc Abre la teletienda con una franja por jugador de ESTE equipo (sus perfiles; invitados sin comprar).
///       _after_match: con cuenta de SHOP_SECONDS (después de la partida). _on_finish: qué hacer al cerrarse
///       (después de la partida, en el host/local: volver a la casa; en un cliente: nada, el host lo lleva).
function shop_open(_after_match, _on_finish = undefined) {
    var _devs = house_local_devices();
    var _strips = [];
    for (var i = 0; i < array_length(_devs); i++) array_push(_strips, shop_strip_create(_devs[i], house_device_profile(_devs[i]), i, array_length(_devs)));
    global.shop = { strips: _strips, timer: SHOP_SECONDS * room_speed, after_match: _after_match, from_menu: false,
                    on_finish: _on_finish, waiting: [], sent: false, say: irandom(99) };
}

/// @desc Desde el menú principal: una franja con el perfil activo (sin dueño: cualquier control) y sin apuro.
function shop_open_menu(_on_finish) {
    global.shop = { strips: [shop_strip_create(undefined, global.profiles.active, 0, 1)], timer: 0, after_match: false,
                    from_menu: true, on_finish: _on_finish, waiting: [], sent: false, say: irandom(99) };
}

/// @desc Host o local, al votarse "Volver a la casa": todos los equipos abren su teletienda; al terminar, a la casa.
function shop_after_match_begin() {
    net_call(shop_open_after_match_client, []);
    shop_open(true, match_return_to_lobby);
    if (net_is_host()) global.shop.waiting = variable_struct_get_names(global.net.clients);   // cada equipo avisa shop_done
}

/// @desc Cliente LAN (lo llama el host con net_call): su teletienda; la cierra el cambio de room del host.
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

/// @desc Un frame de la teletienda: las franjas; cuando todos marcaron LISTO (y los equipos LAN avisaron) o se acabó
///       el tiempo, se cierra. El cliente solo avisa que terminó y espera al host.
function shop_step() {
    var _sh = global.shop;
    if (_sh == undefined) return;
    for (var i = 0; i < array_length(_sh.strips); i++) shop_strip_step(_sh.strips[i]);
    var _all = true;
    for (var i = 0; i < array_length(_sh.strips); i++) if (!_sh.strips[i].done) _all = false;
    if (_sh.after_match && net_is_client()) {
        if (_all && !_sh.sent) { _sh.sent = true; net_send(global.net.tcp, { t: "shop_done" }); }
        return;
    }
    if (_sh.after_match) _sh.timer--;
    if ((_all && array_length(_sh.waiting) == 0) || (_sh.after_match && _sh.timer <= 0)) shop_finish();
}

/// @desc Cierra la teletienda y hace lo que corresponde (volver a la casa, volver al menú...).
function shop_finish() {
    var _f = global.shop.on_finish;
    global.shop = undefined;
    if (_f != undefined) _f();
}

/// @desc Draw GUI: la pantalla de la teletienda (oscurece lo de atrás): título, el vendedor con su frase, las franjas
///       y la cuenta (o "esperando a los demás").
function shop_draw() {
    var _sh = global.shop;
    if (_sh == undefined) return;
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    draw_set_alpha(0.93);
    draw_rectangle_colour(0, 0, _gw, _gh, UI_PLATE_INK, UI_PLATE_INK, c_black, c_black, false);
    draw_set_alpha(1);
    ui_draw_logo(text("shop.title"), 0.08);
    // El vendedor: el mapache del canal con sombrero de copa, y su frase.
    var _sv = max(1, floor(_gh * 0.12 / sprite_get_height(spr_player_run)));
    var _vx = _gw * 0.14, _vy = _gh * 0.27;
    racoon_draw_look(SHOP_VENDOR_COLOR, hat_index_of("copa"), _vx, _vy, _sv, (global.tv.frame div 30) mod 2, 300);
    var _lines = global.ui_text[$ "shop"][$ "vendor"] ?? [];
    if (array_length(_lines) > 0) {
        var _t = _lines[(_sh.say + global.tv.frame div 240) mod array_length(_lines)];
        draw_set_font(fnt_body);   // el globo se mide con la letra con la que se dibuja: queda pegado al vendedor
        ui_draw_hint_at(_t, _vx + sprite_get_width(spr_player_run) * _sv * 0.5 + string_width(_t) * ui_scale() / 2, _vy - sprite_get_height(spr_player_run) * _sv * 0.6);
    }
    for (var i = 0; i < array_length(_sh.strips); i++) shop_strip_draw(_sh.strips[i]);
    var _all = true;
    for (var i = 0; i < array_length(_sh.strips); i++) if (!_sh.strips[i].done) _all = false;
    if (_sh.after_match) {
        var _msg = (_all) ? text("shop.waiting") : text("shop.timer", { s: max(0, ceil(_sh.timer / room_speed)) });
        ui_draw_body(_msg, 0.9, c_ltgray);
    }
}

/// @desc Pantalla del menú principal "Teletienda" (scr_menu_screens): la sesión de una franja; al LISTO, vuelve.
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
