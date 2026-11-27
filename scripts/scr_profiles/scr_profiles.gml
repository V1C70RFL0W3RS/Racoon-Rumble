/// @file scr_profiles
/// PERFILES DE JUGADOR (plan_perfiles.md §6.1, ADR-009). ÚNICO lugar donde viven y donde se guardan.
/// global.profiles = { version, next_id, active, list: [Profile] } en PROFILES_FILE (otro archivo que settings.json:
/// "Restaurar ajustes" nunca toca el progreso). global.profiles_file = la ruta (las autopruebas usan otra).
/// Todo cambio pasa por estas funciones y se GUARDA EN EL MOMENTO (nunca por frame). Los demás módulos (casa,
/// premios, tienda) cambian un perfil y llaman a profile_changed().
/// Gorros y logros se guardan por ID de texto: reordenar el sprite de gorros no rompe nada.

// =============================================================================
// DATOS
// =============================================================================

/// @desc Carga los perfiles. Se llama UNA vez en el Create de obj_game_manager (después de la paleta).
function profiles_init() {
    global.profiles_file = PROFILES_FILE;
    global.profiles = profiles_load();
}

/// @desc Archivo de perfiles vacío.
function profiles_defaults() {
    return { version: PROFILES_VERSION, next_id: 1, active: -1, list: [] };
}

/// @desc Estadísticas de toda la vida, todas en 0. killed_by = { "NOMBRE": bajas que me hizo }.
function profile_stats_defaults() {
    return {
        matches: 0, wins: 0, rounds: 0, round_wins: 0, kills: 0, deaths: 0, self_kills: 0, crushes: 0, stomps: 0,
        falls: 0, multi_kills: 0, ragdolls: 0, fake_wins: 0, last_deaths: 0, coins_earned: 0, killed_by: {},
    };
}

/// @desc Un perfil nuevo con los valores por defecto.
/// @param {Real} _id Id único (nunca se reusa).
/// @param {String} _name Nombre ya limpio (profile_name_clean).
function profile_new(_id, _name) {
    return {
        id: _id, name: _name,
        color: 0, hat: "",                        // look: último color y gorro elegidos ("" = sin gorro)
        coins: 0, trophies: 0,
        hats: variable_clone(PROFILE_START_HATS), // gorros que tiene (IDs de texto)
        achievements: [],                         // IDs de logros conseguidos
        title: "",                                // ID del logro cuyo título muestra ("" = ninguno)
        shop: { stock: [], sold: [] },            // surtido del vendedor (lo sortea la teletienda, P7)
        stats: profile_stats_defaults(),
    };
}

/// @desc El perfil con ese id, o undefined.
function profile_get(_id) {
    var _list = global.profiles.list;
    for (var i = 0; i < array_length(_list); i++) if (_list[i].id == _id) return _list[i];
    return undefined;
}

/// @desc Posición en la lista del perfil con ese id, o -1.
function profile_index(_id) {
    var _list = global.profiles.list;
    for (var i = 0; i < array_length(_list); i++) if (_list[i].id == _id) return i;
    return -1;
}

function profiles_count() { return array_length(global.profiles.list); }

/// @desc Un número del perfil para los logros: una estadística de toda la vida, "trophies" o "hats" (cuántos tiene).
function profile_stat(_profile, _key) {
    if (_key == "trophies") return _profile.trophies;
    if (_key == "hats") return array_length(_profile.hats);
    return _profile.stats[$ _key] ?? 0;
}

/// @desc Títulos que puede elegir: "" (sin título) y el ID de cada logro conseguido, en el orden de la lista.
function profile_titles(_profile) {
    var _out = [""];
    for (var i = 0; i < array_length(global.achievements); i++) {
        var _id = global.achievements[i].id;
        if (array_contains(_profile.achievements, _id)) array_push(_out, _id);
    }
    return _out;
}

/// @desc El título siguiente (_dir = 1) o anterior (-1) al _current entre los que puede elegir.
function profile_title_cycle(_profile, _current, _dir) {
    var _t = profile_titles(_profile);
    var _n = array_length(_t);
    return _t[(max(0, array_get_index(_t, _current)) + _dir + _n) mod _n];
}

/// @desc Nombre de quien más lo mató ("tu peor enemigo"), o "" si nadie.
function profile_worst_enemy(_profile) {
    var _kb = _profile.stats.killed_by;
    var _names = variable_struct_get_names(_kb);
    var _best = "", _max = 0;
    for (var i = 0; i < array_length(_names); i++) if (_kb[$ _names[i]] > _max) { _max = _kb[$ _names[i]]; _best = _names[i]; }
    return _best;
}

// =============================================================================
// NOMBRES
// =============================================================================

/// @desc Nombre listo para guardar: mayúsculas (también ñ y vocales con tilde), solo letras A–Z, Ñ, Á É Í Ó Ú Ü,
///       números y espacios simples, sin espacios en los bordes, máximo PROFILE_NAME_MAX letras.
function profile_name_clean(_s) {
    static _lower = "abcdefghijklmnopqrstuvwxyzñáéíóúü";
    static _upper = "ABCDEFGHIJKLMNOPQRSTUVWXYZÑÁÉÍÓÚÜ";
    static _other = "0123456789";
    var _out = "";
    var _n = string_length(_s);
    for (var i = 1; i <= _n; i++) {
        var _c = string_char_at(_s, i);
        var _k = string_pos(_c, _lower);
        if (_k > 0) _c = string_char_at(_upper, _k);
        if (_c == " ") {
            if (_out != "" && string_char_at(_out, string_length(_out)) != " ") _out += " ";   // sin espacios dobles ni al principio
        } else if (string_pos(_c, _upper) > 0 || string_pos(_c, _other) > 0) {
            _out += _c;
        }
    }
    _out = string_trim(_out);
    if (string_length(_out) > PROFILE_NAME_MAX) _out = string_trim(string_copy(_out, 1, PROFILE_NAME_MAX));
    return _out;
}

/// @desc ¿Nadie más (salvo _except_id) se llama así? Compara los nombres limpios.
function profile_name_free(_name, _except_id = -1) {
    var _clean = profile_name_clean(_name);
    var _list = global.profiles.list;
    for (var i = 0; i < array_length(_list); i++) {
        if (_list[i].id != _except_id && _list[i].name == _clean) return false;
    }
    return true;
}

/// @desc Por qué no sirve un nombre: "" (sirve) o la clave del texto del error. _except_id = el perfil que se está
///       renombrando (su propio nombre vale). _creating: también cuenta que no haya lugar.
function profile_name_error(_name, _except_id = -1, _creating = false) {
    var _clean = profile_name_clean(_name);
    if (_clean == "") return "profile.err_empty";
    if (!profile_name_free(_clean, _except_id)) return "profile.err_taken";
    if (_creating && profiles_count() >= PROFILE_MAX) return "profile.err_full";
    return "";
}

/// @desc Nombre gracioso al azar que esté libre y entre en PROFILE_NAME_MAX ("TACHO VELOZ"): una palabra de
///       names.a + una de names.b (ui_es.json); si ninguna pareja sirve, una sola palabra. "" si no queda ninguno.
///       _avoid = un nombre que no tiene que salir (el que ya se ve en el teclado).
function profile_random_name(_except_id = -1, _avoid = "") {
    var _names = global.ui_text[$ "names"] ?? {};
    var _a = _names[$ "a"] ?? [], _b = _names[$ "b"] ?? [];
    var _ok = [];
    for (var i = 0; i < array_length(_a); i++) {
        for (var j = 0; j < array_length(_b); j++) {
            var _n = profile_name_clean(_a[i] + " " + _b[j]);
            if (_n == _a[i] + " " + _b[j] && _n != _avoid && profile_name_error(_n, _except_id) == "") array_push(_ok, _n);   // entra entero
        }
    }
    if (array_length(_ok) == 0) {
        for (var i = 0; i < array_length(_a); i++) {
            var _n = profile_name_clean(_a[i]);
            if (_n != _avoid && profile_name_error(_n, _except_id) == "") array_push(_ok, _n);
        }
    }
    return (array_length(_ok) > 0) ? _ok[irandom(array_length(_ok) - 1)] : "";
}

// =============================================================================
// ESCRIBIR UN NOMBRE (teclado en pantalla, scr_menu_screens)
// =============================================================================

/// @desc _value con _ch agregado si se puede: en mayúsculas, solo letras/números de profile_name_clean, espacio
///       solo entre palabras (ni al principio ni doble), hasta PROFILE_NAME_MAX letras.
function keyboard_append(_value, _ch) {
    if (string_length(_value) >= PROFILE_NAME_MAX) return _value;
    if (_ch == " ") {
        return (_value == "" || string_char_at(_value, string_length(_value)) == " ") ? _value : _value + " ";
    }
    return _value + profile_name_clean(_ch);   // "" si no es una letra válida
}

/// @desc _value sin su última letra.
function keyboard_backspace(_value) {
    return string_copy(_value, 1, max(0, string_length(_value) - 1));
}

// =============================================================================
// ALTAS, BAJAS Y CAMBIOS (cada una guarda)
// =============================================================================

/// @desc Crea un perfil. → su id, o -1 si el nombre queda vacío, ya existe o ya hay PROFILE_MAX.
///       Si no había perfil activo, este queda activo.
function profile_create(_name) {
    var _clean = profile_name_clean(_name);
    if (_clean == "" || !profile_name_free(_clean) || profiles_count() >= PROFILE_MAX) return -1;
    var _id = global.profiles.next_id++;
    var _p = profile_new(_id, _clean);
    shop_roll_stock(_p);   // el vendedor ya tiene algo para ofrecerle (scr_shop)
    array_push(global.profiles.list, _p);
    if (profile_get(global.profiles.active) == undefined) global.profiles.active = _id;
    profile_changed();
    return _id;
}

/// @desc Cambia el nombre. → false si el perfil no existe, el nombre queda vacío o lo usa otro perfil.
function profile_rename(_id, _name) {
    var _p = profile_get(_id);
    var _clean = profile_name_clean(_name);
    if (_p == undefined || _clean == "" || !profile_name_free(_clean, _id)) return false;
    _p.name = _clean;
    profile_changed();
    return true;
}

/// @desc Borra un perfil. → false si no existe. Si era el activo, pasa a serlo el primero; si era el último, queda
///       SIN PERFIL (active = -1: se juega como invitado hasta crear otro).
function profile_delete(_id) {
    var _i = profile_index(_id);
    if (_i < 0) return false;
    array_delete(global.profiles.list, _i, 1);
    if (global.profiles.active == _id) global.profiles.active = (profiles_count() > 0) ? global.profiles.list[0].id : -1;
    profile_changed();
    return true;
}

/// @desc Elige el perfil del jugador 1 (el que se ve en el menú). → false si no existe.
function profile_set_active(_id) {
    if (profile_get(_id) == undefined) return false;
    global.profiles.active = _id;
    profile_changed();
    return true;
}

/// @desc Algo de un perfil cambió: se guarda ya. Lo llaman los otros módulos después de tocar un perfil.
///       → true si se guardó (para poder avisar "no se pudo guardar").
function profile_changed() {
    return profiles_save();
}

// =============================================================================
// GUARDAR Y CARGAR
// =============================================================================

/// @desc Escribe un texto en un archivo. → true si se pudo.
function profiles_write_text(_file, _txt) {
    var _buf = buffer_create(string_byte_length(_txt), buffer_fixed, 1);
    buffer_write(_buf, buffer_text, _txt);
    buffer_save(_buf, _file);
    buffer_delete(_buf);
    return file_exists(_file);
}

/// @desc Guarda global.profiles sin riesgo de perderlo (ADR-009): escribe un .tmp, renombra el actual a .bak y
///       renombra el .tmp al principal. En cualquier corte queda un archivo completo: el principal, o el .tmp
///       (lo más nuevo) y el .bak; profiles_load los prueba en ese orden. → true si se pudo.
function profiles_save(_file = global.profiles_file) {
    var _tmp = _file + ".tmp";
    var _bak = _file + ".bak";
    global.profiles.version = PROFILES_VERSION;
    file_delete(_tmp);   // un .tmp viejo no puede pasar por recién escrito
    if (!profiles_write_text(_tmp, json_stringify(global.profiles))) {
        show_debug_message("profiles_save: no se pudo escribir " + _tmp);
        return false;
    }
    if (file_exists(_file)) {
        if (file_exists(_bak)) file_delete(_bak);
        if (!file_rename(_file, _bak)) {   // si no se puede apartar el actual, no se toca nada
            show_debug_message("profiles_save: no se pudo pasar " + _file + " a " + _bak);
            return false;
        }
    }
    if (!file_rename(_tmp, _file)) {
        show_debug_message("profiles_save: no se pudo renombrar " + _tmp);
        return false;
    }
    return true;
}

/// @desc ¿Parece un archivo de perfiles? (struct con una lista)
function profiles_valid_data(_data) {
    return is_struct(_data) && is_array(_data[$ "list"]);
}

/// @desc Perfiles guardados en _file, limpios. Si el principal falta o está roto: el .tmp (un guardado cortado
///       a mitad, lo más nuevo) y después el .bak; si tampoco, vacío. Un .tmp a medio escribir no es JSON válido.
///       Una versión distinta se carga igual (los campos conocidos): nunca se vuelve el progreso a cero.
function profiles_load(_file = global.profiles_file) {
    var _data = tv_data_load(_file);
    if (!profiles_valid_data(_data)) _data = tv_data_load(_file + ".tmp");
    if (!profiles_valid_data(_data)) _data = tv_data_load(_file + ".bak");
    if (!profiles_valid_data(_data)) return profiles_defaults();
    return profiles_sanitize(_data);
}

/// @desc Arregla un archivo cargado (o editado a mano): descarta perfiles inválidos y repetidos (por id o por
///       nombre, se queda el primero), corrige next_id y active.
function profiles_sanitize(_data) {
    var _out = profiles_defaults();
    var _max_id = 0;
    var _list = _data.list;
    for (var i = 0; i < array_length(_list); i++) {
        if (array_length(_out.list) >= PROFILE_MAX) break;
        var _p = profile_sanitize(_list[i]);
        if (_p == undefined) continue;
        var _dup = false;
        for (var j = 0; j < array_length(_out.list); j++) {
            if (_out.list[j].id == _p.id || _out.list[j].name == _p.name) { _dup = true; break; }
        }
        if (_dup) continue;
        array_push(_out.list, _p);
        _max_id = max(_max_id, _p.id);
    }
    var _next = _data[$ "next_id"];
    _out.next_id = (is_numeric(_next) && _next <= PROFILE_ID_MAX) ? max(floor(_next), _max_id + 1) : _max_id + 1;
    var _active = _data[$ "active"];
    var _found = false;
    if (is_numeric(_active)) for (var j = 0; j < array_length(_out.list); j++) if (_out.list[j].id == _active) _found = true;
    _out.active = _found ? _active : (array_length(_out.list) > 0 ? _out.list[0].id : -1);
    return _out;
}

/// @desc Número entero ≥ 0 (lo que no es número → 0).
function profile_count_value(_v) {
    return is_numeric(_v) ? max(0, floor(_v)) : 0;
}

/// @desc Textos sin repetir (lo que no es texto se descarta).
function profile_id_list(_a) {
    var _out = [];
    if (!is_array(_a)) return _out;
    for (var i = 0; i < array_length(_a); i++) {
        if (is_string(_a[i]) && !array_contains(_out, _a[i])) array_push(_out, _a[i]);
    }
    return _out;
}

/// @desc Solo los IDs de gorros que existen en el catálogo (scr_hats); "" (sin gorro) no cuenta como gorro.
function profile_known_hats(_ids) {
    var _out = [];
    for (var i = 0; i < array_length(_ids); i++) if (hat_index_of(_ids[i]) >= 1) array_push(_out, _ids[i]);
    return _out;
}

/// @desc Solo los IDs de logros que existen (scr_achievements).
function profile_known_achievements(_ids) {
    var _out = [];
    for (var i = 0; i < array_length(_ids); i++) if (achievement_get(_ids[i]) != undefined) array_push(_out, _ids[i]);
    return _out;
}

/// @desc Un perfil cargado, arreglado; o undefined si no sirve (sin id entero ≥ 1 o sin nombre).
///       Solo se quedan las claves conocidas y del mismo tipo (settings_merge); los números se recortan.
function profile_sanitize(_p) {
    if (!is_struct(_p)) return undefined;
    var _id = _p[$ "id"];
    if (!is_numeric(_id) || _id < 1 || _id > PROFILE_ID_MAX || _id != floor(_id)) return undefined;
    var _name = is_string(_p[$ "name"]) ? profile_name_clean(_p.name) : "";
    if (_name == "") return undefined;

    var _out = settings_merge(profile_new(_id, _name), _p);
    _out.id = _id;
    _out.name = _name;
    _out.coins = profile_count_value(_out.coins);
    _out.trophies = profile_count_value(_out.trophies);
    _out.color = clamp(floor(_out.color), 0, array_length(global.player_palette) - 1);
    _out.hats = profile_known_hats(profile_id_list(_out.hats));
    _out.achievements = profile_known_achievements(profile_id_list(_out.achievements));
    if (!array_contains(_out.hats, _out.hat)) _out.hat = "";                    // no puede llevar un gorro que no tiene
    if (!array_contains(_out.achievements, _out.title)) _out.title = "";        // ni el título de un logro que no tiene
    // Surtido: solo textos; "vendido" un bool por lugar (si no coincide, nada vendido).
    var _shop = _out.shop;
    var _stock = [];
    // Solo gorros que existen y se venden (uno quitado o que pasó a ser de logro → SIN STOCK, en su mismo lugar).
    if (is_array(_shop[$ "stock"])) for (var i = 0; i < array_length(_shop.stock); i++) {
        var _sid = _shop.stock[i];
        var _hi = is_string(_sid) ? hat_index_of(_sid) : -1;
        if (is_string(_sid)) array_push(_stock, (_hi >= 1 && global.hats[_hi].source == "shop") ? _sid : "");
    }
    var _sold = is_array(_shop[$ "sold"]) ? _shop.sold : [];
    var _sold_ok = array_length(_sold) == array_length(_stock);
    for (var i = 0; _sold_ok && i < array_length(_sold); i++) if (!is_bool(_sold[i]) && !is_numeric(_sold[i])) _sold_ok = false;
    _out.shop = { stock: _stock, sold: array_create(array_length(_stock), false) };
    if (_sold_ok) for (var i = 0; i < array_length(_sold); i++) _out.shop.sold[i] = bool(_sold[i]);

    // Estadísticas: cada contador entero ≥ 0. killed_by se copia aparte (sus claves son nombres, no se fusiona).
    var _st = _out.stats;
    var _keys = variable_struct_get_names(_st);
    for (var i = 0; i < array_length(_keys); i++) {
        if (_keys[i] != "killed_by") _st[$ _keys[i]] = profile_count_value(_st[$ _keys[i]]);
    }
    _st.killed_by = {};
    var _kb = is_struct(_p[$ "stats"]) ? _p.stats[$ "killed_by"] : undefined;
    if (is_struct(_kb)) {
        var _names = variable_struct_get_names(_kb);
        for (var i = 0; i < array_length(_names); i++) {
            var _v = profile_count_value(_kb[$ _names[i]]);
            if (_v > 0) _st.killed_by[$ _names[i]] = _v;
        }
    }
    return _out;
}
