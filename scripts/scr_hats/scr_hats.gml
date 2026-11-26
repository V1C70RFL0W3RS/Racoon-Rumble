/// @file scr_hats
/// Catálogo de gorros (plan_perfiles.md §6.7). Todos los gorros viven en UN sprite (spr_hats): el índice del gorro
/// ES su frame. Frame 0 = sin gorro (vacío). Puestos se dibujan con scr_equipment; sueltos son obj_hat.
/// En la partida y en la red un gorro es su ÍNDICE (hat_index); en los perfiles se guarda su ID de texto, así
/// reordenar el sprite no rompe lo guardado. El nombre sale de ui_es.json ("hat.<id>").
/// Agregar un gorro = dibujar un frame nuevo en spr_hats + una línea en hats_init() + su nombre en ui_es.json.

/// @desc Crea el catálogo. Se llama UNA vez en el Create de obj_game_manager (antes de los perfiles).
function hats_init() {
    // { id, rarity, source }   source: "start" = lo tiene todo perfil nuevo; "shop" = lo vende la teletienda;
    //                                  "achievement" = lo da un logro (no se vende).
    global.hats = [
        hat_def("",              HAT_RARITY.NONE,      "start"),         //  0 sin gorro
        hat_def("gorra",         HAT_RARITY.COMMON,    "start"),         //  1
        hat_def("sombrero",      HAT_RARITY.COMMON,    "shop"),          //  2
        hat_def("corona_dorada", HAT_RARITY.LEGENDARY, "achievement"),   //  3 (Leyenda de Trash City)
        hat_def("lana",          HAT_RARITY.COMMON,    "start"),         //  4
        hat_def("cono",          HAT_RARITY.COMMON,    "shop"),          //  5
        hat_def("bolsa",         HAT_RARITY.COMMON,    "shop"),          //  6
        hat_def("fiesta",        HAT_RARITY.COMMON,    "shop"),          //  7
        hat_def("bandana",       HAT_RARITY.COMMON,    "shop"),          //  8
        hat_def("helice",        HAT_RARITY.COMMON,    "shop"),          //  9
        hat_def("vikingo",       HAT_RARITY.RARE,      "shop"),          // 10
        hat_def("pirata",        HAT_RARITY.RARE,      "shop"),          // 11
        hat_def("chef",          HAT_RARITY.RARE,      "shop"),          // 12
        hat_def("casco_obra",    HAT_RARITY.RARE,      "shop"),          // 13
        hat_def("copa",          HAT_RARITY.LEGENDARY, "shop"),          // 14
        hat_def("mago",          HAT_RARITY.LEGENDARY, "shop"),          // 15
        hat_def("corona_lata",   HAT_RARITY.RARE,      "achievement"),   // 16 (Rey del pisotón)
        hat_def("calavera",      HAT_RARITY.RARE,      "achievement"),   // 17 (Actor de reparto)
        hat_def("tapa_tacho",    HAT_RARITY.RARE,      "achievement"),   // 18 (Vecino fiel)
    ];
}

function hat_def(_id, _rarity, _source) { return { id: _id, rarity: _rarity, source: _source }; }

function hat_count() { return array_length(global.hats); }

/// @desc ID de texto del gorro de ese índice ("" = sin gorro).
function hat_id(_index) { return global.hats[_index mod hat_count()].id; }

/// @desc Índice del gorro con ese ID (0 para ""), o -1 si no existe.
function hat_index_of(_id) {
    for (var i = 0; i < hat_count(); i++) if (global.hats[i].id == _id) return i;
    return -1;
}

/// @desc Nombre para mostrar (ui_es.json: "hat.<id>", "hat.none" para sin gorro).
function hat_get_name(_index) {
    var _id = hat_id(_index);
    return text("hat." + (_id == "" ? "none" : _id));
}

/// @desc Precio en la teletienda (0 = no se vende).
function hat_price(_index) {
    var _h = global.hats[_index];
    if (_h.source != "shop") return 0;
    switch (_h.rarity) {
        case HAT_RARITY.COMMON:    return HAT_PRICE_COMMON;
        case HAT_RARITY.RARE:      return HAT_PRICE_RARE;
        case HAT_RARITY.LEGENDARY: return HAT_PRICE_LEGENDARY;
    }
    return 0;
}

/// @desc Índices de los gorros de ese origen ("start", "shop", "achievement"), sin el 0.
function hats_with_source(_source) {
    var _out = [];
    for (var i = 1; i < hat_count(); i++) if (global.hats[i].source == _source) array_push(_out, i);
    return _out;
}

/// @desc IDs de texto → índices conocidos, en el orden del catálogo (los desconocidos se ignoran).
function hats_indices_of(_ids) {
    var _out = [];
    for (var i = 1; i < hat_count(); i++) if (array_contains(_ids, global.hats[i].id)) array_push(_out, i);
    return _out;
}

// =============================================================================
// GORROS DE CADA JUGADOR
// =============================================================================

/// @desc Gorros que puede ponerse un jugador (entrada de players_joined) → índices, empezando por 0 (sin gorro).
///       Con perfil de este dispositivo: los de su perfil. Jugador remoto: los que mandó su equipo (owned_hats).
///       Invitado: los iniciales.
function hats_owned_by(_entry) {
    var _ids = undefined;
    // profile_id solo vale para jugadores de ESTE dispositivo: el de un remoto es de otro equipo.
    var _local = (_entry[$ "device_type"] ?? "") != "net";
    var _prof = _local ? profile_get(_entry[$ "profile_id"] ?? -1) : undefined;
    if (_prof != undefined) _ids = _prof.hats;
    else if (is_array(_entry[$ "owned_hats"])) _ids = _entry.owned_hats;
    var _out = (_ids == undefined) ? hats_with_source("start") : hats_indices_of(_ids);
    array_insert(_out, 0, 0);
    return _out;
}

function player_owned_hats(_player_index) {
    return hats_owned_by(global.match.players_joined[_player_index]);
}

/// @desc Gorro siguiente (_dir = 1) o anterior (-1) dentro de _owned. Si el actual no está, se cuenta desde 0.
function hat_cycle(_owned, _current, _dir) {
    var _n = array_length(_owned);
    var _pos = max(0, array_get_index(_owned, _current));
    return _owned[(_pos + _dir + _n) mod _n];
}

/// @desc Ficha de equipamiento de un gorro (ver scr_equipment). Lo que se lleva puesto se guarda
///       como datos; al caerse se convierte en un obj_hat con este frame.
function hat_spec(_index) {
    var _spec = equip_spec_make(obj_hat, spr_hats, _index, EQUIP_SLOT.HEAD);   // un gorro no detiene balas
    _spec.worn_offset = [HAT_WORN_DX, HAT_WORN_DY];   // los gorros van un poco distinto que el casco
    return _spec;
}

/// @desc Gorro elegido por un jugador. Vive en global.match (como el color) porque los
///       jugadores se recrean en cada ronda y deben conservarlo.
function player_get_hat_index(_player_index) {
    return global.match.players_joined[_player_index].hat_index;
}
