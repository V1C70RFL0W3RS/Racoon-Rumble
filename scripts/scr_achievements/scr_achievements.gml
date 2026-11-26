/// @file scr_achievements
/// LOGROS (plan_perfiles.md §6.6) como DATOS: cada uno mira UN número del perfil (profile_stat) y tiene una meta.
/// Conseguirlo da su TÍTULO (para mostrar debajo del nombre) y, algunos, un GORRO que no se vende.
/// Se cuentan en toda la vida del perfil. Se desbloquean al repartir los premios de una partida (achievements_check,
/// lo llama rewards_apply en scr_rewards).
/// Agregar un logro = una línea en achievements_init() + sus textos en ui_es.json ("ach.<id>.name/.title/.desc").

/// @desc Crea la lista. Una vez en el Create de obj_game_manager (después de los gorros: algunos dan uno).
function achievements_init() {
    global.achievements = [
        achievement_def("primera_sangre", "kills",       1),
        achievement_def("campeon",        "wins",        1),
        achievement_def("pisoton",        "stomps",      25, "corona_lata"),
        achievement_def("cartero",        "crushes",     15),
        achievement_def("actor",          "fake_wins",   5,  "calavera"),
        achievement_def("imparable",      "multi_kills", 10),
        achievement_def("torpe",          "falls",       50),
        achievement_def("vecino",         "matches",     25, "tapa_tacho"),
        achievement_def("leyenda",        "trophies",    10, "corona_dorada"),
        achievement_def("coleccionista",  "hats",        10),
    ];
}

/// @param {String} _id ID (se guarda en el perfil).
/// @param {String} _stat Qué número del perfil mira (profile_stat).
/// @param {Real} _goal Meta.
/// @param {String} [_hat] ID del gorro que da ("" = ninguno).
function achievement_def(_id, _stat, _goal, _hat = "") {
    return { id: _id, stat: _stat, goal: _goal, hat: _hat };
}

/// @desc El logro con ese ID, o undefined.
function achievement_get(_id) {
    for (var i = 0; i < array_length(global.achievements); i++) if (global.achievements[i].id == _id) return global.achievements[i];
    return undefined;
}

/// @desc Cuánto lleva el perfil hacia la meta (nunca más que la meta).
function achievement_progress(_profile, _ach) {
    return min(profile_stat(_profile, _ach.stat), _ach.goal);
}

/// @desc ¿El perfil ya lo consiguió?
function achievement_done(_profile, _id) {
    return array_contains(_profile.achievements, _id);
}

/// @desc Desbloquea los logros que el perfil ya alcanzó (y le da su gorro, si tiene). No guarda (lo hace quien llama).
///       → IDs de los logros nuevos.
function achievements_check(_p) {
    var _new = [];
    for (var i = 0; i < array_length(global.achievements); i++) {
        var _a = global.achievements[i];
        if (achievement_done(_p, _a.id) || profile_stat(_p, _a.stat) < _a.goal) continue;
        array_push(_p.achievements, _a.id);
        array_push(_new, _a.id);
        if (_a.hat != "" && !array_contains(_p.hats, _a.hat)) array_push(_p.hats, _a.hat);
    }
    return _new;
}
