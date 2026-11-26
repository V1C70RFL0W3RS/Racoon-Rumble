/// @file scr_selftest
/// AUTOPRUEBAS (solo con DEBUG_SELFTEST; en Release no corren). GameMaker no trae un sistema de tests: al arrancar,
/// selftest_run() llama a cada test_* de selftest_list() y escribe en la ventana Output una línea por comprobación
/// y un resumen "SELFTEST: N OK, M FALLAS". Con la variable de entorno RR_SELFTEST=1 (la usa el script de Claude
/// que compila por línea de comandos) el juego se cierra solo al terminar.
/// Para agregar pruebas: escribir la función test_* (cerca de lo que prueba o aquí) y sumarla a selftest_list().

/// @desc ¿Lo lanzó el script de pruebas por línea de comandos? (entonces el juego se cierra solo)
function selftest_unattended() {
    return environment_get_variable("RR_SELFTEST") == "1";
}

/// @desc Sin nadie mirando, un error no puede quedar en una ventana esperando un clic: se escribe en Output y
///       el juego se cierra. Llamar PRIMERO en el Create de obj_game_manager.
function selftest_install() {
    if (!selftest_unattended()) return;
    exception_unhandled_handler(function(_e) {
        show_debug_message("SELFTEST ERROR: " + string(_e.longMessage));
        game_end();
        return 0;
    });
}

/// @desc Una comprobación: escribe OK o FALLA y la cuenta.
function selftest_check(_name, _ok, _detail = "") {
    global.selftest_ok   += _ok ? 1 : 0;
    global.selftest_fail += _ok ? 0 : 1;
    show_debug_message((_ok ? "SELFTEST OK    " : "SELFTEST FALLA ") + _name + (_ok ? "" : ": " + _detail));
}

/// @desc Comprueba que _got sea igual a _expected (arrays y structs se comparan por su JSON).
function selftest_eq(_name, _got, _expected) {
    var _deep = is_struct(_got) || is_array(_got) || is_struct(_expected) || is_array(_expected);
    var _g = _deep ? json_stringify(_got) : _got;
    var _x = _deep ? json_stringify(_expected) : _expected;
    selftest_check(_name, _g == _x, "esperado " + string(_x) + ", llegó " + string(_g));
}

/// @desc Corre todas las pruebas y escribe el resumen.
function selftest_run() {
    global.selftest_ok = 0;
    global.selftest_fail = 0;
    var _list = selftest_list();
    for (var i = 0; i < array_length(_list); i++) _list[i]();
    show_debug_message("SELFTEST: " + string(global.selftest_ok) + " OK, " + string(global.selftest_fail) + " FALLAS");
    if (selftest_unattended()) game_end();
}

/// @desc Las pruebas, en orden.
function selftest_list() {
    return [
        test_selftest_sanity,
    ];
}

// =============================================================================
// PRUEBAS DE ESTE ARCHIVO
// =============================================================================

function test_selftest_sanity() {
    selftest_eq("1+1", 1 + 1, 2);
    selftest_eq("struct", { a: 1 }, { a: 1 });
}
