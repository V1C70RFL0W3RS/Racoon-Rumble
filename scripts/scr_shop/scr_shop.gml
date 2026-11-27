/// @file scr_shop
/// TELETIENDA (plan_perfiles.md §6.7): el vendedor del canal ofrece 3 gorros al azar que el perfil no tiene (el
/// SURTIDO, guardado en el perfil y vuelto a sortear al terminar cada partida) y una CAJA SORPRESA. Cada jugador tiene
/// su propia franja (scr_shop_ui). Comprar es cosa de cada dispositivo (no viaja por la red).
/// El SORTEO (draw_roll) es genérico: la Etapa 2 (ruleta y máquina con ticket) lo reusa con otras tablas.

// =============================================================================
// SORTEO
// =============================================================================

/// @desc Un valor al azar de _table = [{ w: peso, v: valor }, ...] (peso 0 = nunca). undefined si no hay nada.
function draw_roll(_table) {
    var _total = 0;
    for (var i = 0; i < array_length(_table); i++) _total += max(0, _table[i].w);
    if (_total <= 0) return undefined;
    var _r = random(_total);
    for (var i = 0; i < array_length(_table); i++) {
        _r -= max(0, _table[i].w);
        if (_r < 0) return _table[i].v;
    }
    return _table[array_length(_table) - 1].v;
}

/// @desc Gorros de tienda (índices) que el perfil todavía no tiene.
function shop_hats_missing(_p) {
    var _out = [];
    var _shop = hats_with_source("shop");
    for (var i = 0; i < array_length(_shop); i++) if (!array_contains(_p.hats, hat_id(_shop[i]))) array_push(_out, _shop[i]);
    return _out;
}

// =============================================================================
// SURTIDO Y COMPRAS (cada una guarda)
// =============================================================================

/// @desc Sortea el surtido: SHOP_SLOTS gorros de tienda que no tiene, sin repetir ("" = SIN STOCK). No guarda.
function shop_roll_stock(_p) {
    var _pool = shop_hats_missing(_p);
    var _stock = array_create(SHOP_SLOTS, "");
    for (var i = 0; i < SHOP_SLOTS && array_length(_pool) > 0; i++) {
        var _k = irandom(array_length(_pool) - 1);
        _stock[i] = hat_id(_pool[_k]);
        array_delete(_pool, _k, 1);
    }
    _p.shop = { stock: _stock, sold: array_create(SHOP_SLOTS, false) };
}

/// @desc El perfil compra el gorro del lugar _slot. → "ok", "no_money", "sold" (ya lo compró) o "empty" (sin stock).
///       Se lo deja puesto, revisa logros (Coleccionista) y guarda.
function shop_buy_slot(_p, _slot) {
    if (_slot < 0 || _slot >= array_length(_p.shop.stock) || _p.shop.stock[_slot] == "") return "empty";
    if (_p.shop.sold[_slot] || array_contains(_p.hats, _p.shop.stock[_slot])) return "sold";
    var _id = _p.shop.stock[_slot];
    var _hi = hat_index_of(_id);
    var _price = (_hi >= 1) ? hat_price(_hi) : 0;
    if (_price <= 0) return "empty";   // no existe o no se vende: nunca gratis
    if (_p.coins < _price) return "no_money";
    _p.coins -= _price;
    _p.shop.sold[_slot] = true;
    shop_give_hat(_p, _id);
    return "ok";
}

/// @desc Caja sorpresa: un gorro de tienda que no tiene, con rareza por peso (si no queda de esa rareza, de otra).
///       → el ID del gorro, "no_money" o "sold_out" (ya tiene todos: no se cobra).
function shop_buy_box(_p) {
    if (_p.coins < SHOP_BOX_PRICE) return "no_money";
    var _missing = shop_hats_missing(_p);
    if (array_length(_missing) == 0) return "sold_out";
    var _rarity = draw_roll(shop_box_table());
    var _pool = [];
    for (var i = 0; i < array_length(_missing); i++) if (global.hats[_missing[i]].rarity == _rarity) array_push(_pool, _missing[i]);
    if (array_length(_pool) == 0) _pool = _missing;
    var _id = hat_id(_pool[irandom(array_length(_pool) - 1)]);
    _p.coins -= SHOP_BOX_PRICE;
    // Si justo estaba en el surtido, ese lugar queda vendido.
    var _k = array_get_index(_p.shop.stock, _id);
    if (_k >= 0) _p.shop.sold[_k] = true;
    shop_give_hat(_p, _id);
    return _id;
}

/// @desc Rarezas de la caja sorpresa (pesos en %).
function shop_box_table() {
    return [{ w: 75, v: HAT_RARITY.COMMON }, { w: 22, v: HAT_RARITY.RARE }, { w: 3, v: HAT_RARITY.LEGENDARY }];
}

/// @desc Le da un gorro al perfil, se lo deja puesto, revisa logros y guarda.
function shop_give_hat(_p, _id) {
    if (!array_contains(_p.hats, _id)) array_push(_p.hats, _id);
    _p.hat = _id;
    achievements_check(_p);
    profile_changed();
}
