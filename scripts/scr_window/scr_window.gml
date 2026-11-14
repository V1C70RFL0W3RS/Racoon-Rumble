/// @file scr_window
/// La ventana del juego en PC (Windows, Mac, Linux). En celular el juego siempre ocupa la pantalla.
/// Tres modos (global.settings.display_mode, scr_settings):
///   - DISPLAY_MODE.WINDOW (por defecto): ventana con borde, del MAYOR múltiplo exacto de la vista base
///     (320x180) que entra en el monitor sin tapar la barra de tareas (1920x1080 → 1600x900 = 5x),
///     centrada. Múltiplo exacto = el pixel art queda parejo.
///   - DISPLAY_MODE.BORDERLESS: ventana SIN bordes del tamaño del monitor. Se ve como pantalla completa
///     pero cambiar de programa (Alt+Tab) es instantáneo.
///   - DISPLAY_MODE.FULLSCREEN: pantalla completa de verdad.
/// F11 o Alt+Enter alterna entre ventana y pantalla completa. El menú de opciones (pendiente) elegirá
/// cualquiera de los tres con window_set_mode.

/// @desc ¿Es una plataforma con ventana?
function window_is_desktop() {
    return os_type == os_windows || os_type == os_macosx || os_type == os_linux;
}

/// @desc Cambia el modo de pantalla y lo aplica (lo usará el menú de opciones).
function window_set_mode(_mode) {
    global.settings.display_mode = _mode;
    window_apply();
}

/// @desc Aplica global.settings.display_mode. Llamar al arrancar (obj_game_manager, Create).
function window_apply() {
    if (!window_is_desktop()) return;
    switch (global.settings.display_mode) {
        case DISPLAY_MODE.FULLSCREEN:
            window_set_showborder(true);
            window_set_fullscreen(true);
            break;

        case DISPLAY_MODE.BORDERLESS:
            window_set_fullscreen(false);
            window_set_showborder(false);
            window_set_rectangle(0, 0, display_get_width(), display_get_height());
            break;

        default:   // DISPLAY_MODE.WINDOW
            window_set_fullscreen(false);
            window_set_showborder(true);
            var _s = window_best_scale();
            window_set_size(CAMERA_VIEW_W * _s, CAMERA_VIEW_H * _s);
            // DECISIÓN: centrar un frame después; justo al cambiar de tamaño (o al salir de pantalla
            // completa) el sistema todavía no actualizó la ventana y quedaría corrida.
            call_later(1, time_source_units_frames, window_center);
            break;
    }
}

/// @desc Mayor múltiplo entero de la vista base que entra en el monitor, dejando lugar para la barra
///       de título y la barra de tareas. Mínimo 1.
function window_best_scale() {
    var _w = display_get_width()  - WINDOW_MARGIN_W;
    var _h = display_get_height() - WINDOW_MARGIN_H;
    return max(1, floor(min(_w / CAMERA_VIEW_W, _h / CAMERA_VIEW_H)));
}

/// @desc F11 o Alt+Enter: pantalla completa ↔ ventana (desde "sin bordes" también va a pantalla
///       completa). Llamar una vez por Step (obj_game_manager).
function window_check_toggle() {
    if (!window_is_desktop()) return;
    var _alt_enter = keyboard_check(vk_alt) && keyboard_check_pressed(vk_enter);
    if (keyboard_check_pressed(vk_f11) || _alt_enter) {
        window_set_mode((global.settings.display_mode == DISPLAY_MODE.FULLSCREEN)
                        ? DISPLAY_MODE.WINDOW : DISPLAY_MODE.FULLSCREEN);
    }
}
