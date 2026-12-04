/// @file scr_pause
/// PAUSA (plan_menus.md §6.6, ADR-008). Un struct global.pause (undefined = cerrada) que maneja obj_game_manager:
///   { mode: "local" | "host" | "client", owner: [device_type, device_index], frozen, menu, age }
/// - LOCAL: congela todo (instance_deactivate_all dejando solo a obj_game_manager + audio_pause_all). Las barras
///   tapan la pantalla, así que no hace falta dibujar el mundo congelado.
/// - LAN (host o cliente): NO congela a nadie. El menú es solo de esta pantalla y los controles de este equipo no
///   aprietan nada mientras está abierta (input_read_device). El host puede cerrar la sala para todos.
/// El menú es el motor de siempre (scr_ui_menu) y solo lo maneja el control que pausó (menu.owner).

/// @desc Estado inicial. Una vez, en el Create de obj_game_manager.
function pause_init() {
    global.pause = undefined;
    global.pause_hold = 0;   // frames que el input sigue bloqueado después de cerrar (ver pause_close)
}

/// @desc ¿En esta room se puede pausar? Casa, entretiempo y mapas. No en el menú ni en el podio (ahí Start es "seguir").
function pause_room_allowed(_room) {
    return _room == rm_lobby || _room == rm_intermission || string_starts_with(room_get_name(_room), "rm_map_");
}

/// @desc Modo de la pausa según la red.
function pause_mode_for(_is_host, _is_client) {
    if (_is_host) return "host";
    if (_is_client) return "client";
    return "local";
}

function pause_is_open()   { return global.pause != undefined; }
function pause_is_frozen() { return global.pause != undefined && global.pause.frozen; }

/// @desc ¿Los controles de este equipo no deben hacer nada? Pausa abierta, o el frame en que se cerró (el botón que
///       eligió "Continuar" no tiene que llegarle también al juego: saltar, votar SKIP...).
function pause_input_blocked() {
    return global.pause != undefined || global.pause_hold > 0;
}

/// @desc ¿El input de un dispositivo de tipo _type se ignora? (la red y el relleno no se tocan)
function pause_blocks_input(_type) {
    return pause_input_blocked() && _type != "net" && _type != "dummy";
}

/// @desc Un frame más: se descuenta el bloqueo posterior al cierre. Primero que nada en pause_step.
function pause_tick() {
    if (global.pause_hold > 0) global.pause_hold--;
}

/// @desc Si el mando que pausó se desconectó, la pausa la puede manejar cualquiera (si no, quedaría trabada).
function pause_release_lost_owner(_m) {
    var _o = _m.owner;
    if (_o != undefined && _o[0] == "gamepad" && !gamepad_is_connected(_o[1])) _m.owner = undefined;
}

// =============================================================================
// ABRIR Y CERRAR
// =============================================================================

/// @desc Abre la pausa. _owner = [device_type, device_index] de quien pausó. Llamar desde obj_game_manager (en
///       local, todo lo demás se desactiva y el manager sigue vivo).
function pause_open(_owner) {
    var _mode = pause_mode_for(net_is_host(), net_is_client());
    var _m = ui_menu_create();
    _m.owner = _owner;
    _m.device = (_owner[0] == "gamepad") ? "gamepad" : ((_owner[0] == "touch") ? "touch" : "keyboard");
    ui_menu_push(_m, pause_screen(_mode));
    global.pause = { mode: _mode, owner: _owner, frozen: (_mode == "local"), menu: _m, age: 0,
                     anim: pause_anim_create(), snap: -1 };
    if (global.pause.frozen) {
        // Foto del último cuadro: lo desactivado no se dibuja, así que detrás de la pausa se ve esta foto.
        if (surface_exists(application_surface)) {
            global.pause.snap = surface_create(surface_get_width(application_surface), surface_get_height(application_surface));
            surface_copy(global.pause.snap, 0, 0, application_surface);
        }
        instance_deactivate_all(true);   // true = menos quien llama (obj_game_manager)
        audio_pause_all();
    }
    ui_sfx("remote");
}

/// @desc Cierra la pausa y, si estaba congelado, despierta todo.
function pause_close() {
    if (global.pause == undefined) return;
    if (global.pause.frozen) {
        instance_activate_all();
        audio_resume_all();
    }
    if (surface_exists(global.pause.snap)) surface_free(global.pause.snap);
    global.pause = undefined;
    global.pause_hold = 1;   // el resto de ESTE frame (los jugadores corren después del manager)
}

/// @desc Step (obj_game_manager): abre la pausa con Esc / Start / atrás (celular) / ⏸ táctil, o la maneja si está
///       abierta. En una room donde no se puede pausar (p. ej. el host pasó al podio) se cierra sola.
function pause_step() {
    pause_tick();
    if (global.pause != undefined) {
        if (!pause_room_allowed(room)) { pause_close(); return; }
        var _p = global.pause;
        pause_release_lost_owner(_p.menu);
        // Start del mismo mando (o ⏸ de nuevo) la cierra. El primer frame no lee nada: la tecla que la abrió no
        // debe contar también como "volver".
        pause_anim_step(_p.anim);
        if (_p.age++ == 0) return;
        var _top = ui_menu_top(_p.menu);
        if ((_top[$ "capture"] ?? undefined) != undefined) { ui_menu_step(_p.menu); return; }   // esperando una tecla: Start también se captura
        if ((_p.owner[0] == "gamepad" && input_menu_pad_pressed(_p.owner, INPUT_PAD_START))
            || (_p.owner[0] == "touch" && pause_tap_close_allowed(_p) && ui_button_tapped(pause_touch_button_rect()))) { pause_close(); return; }
        ui_menu_step(_p.menu);
        return;
    }
    if (!pause_room_allowed(room)) return;
    var _owner = pause_open_pressed();
    if (_owner != undefined) pause_open(_owner);
}

/// @desc ¿El ⏸ (invisible con la pausa abierta) puede cerrarla? Solo en la pantalla raíz de la pausa: con un submenú
///       abierto esa zona es de otra cosa (p. ej. la barra del editor de botones táctiles).
function pause_tap_close_allowed(_p) {
    return ui_menu_top(_p.menu) == _p.menu.stack[0];
}

/// @desc ¿Alguien pidió pausa este frame? Devuelve su [device_type, device_index] o undefined.
function pause_open_pressed() {
    // Alguien escribe el nombre de un perfil nuevo en la casa: Esc / atrás son "Cancelar" del teclado.
    if (variable_global_exists("house_pick") && ui_menu_top(global.house_pick.menu) != undefined) return undefined;
    if (keyboard_check_pressed(vk_escape)) return ["keyboard", 0];
    if (touch_is_mobile() && keyboard_check_pressed(vk_backspace)) return ["touch", 0];   // atrás de Android
    var _g = gamepad_any_pressed(INPUT_PAD_START);
    if (_g >= 0) return ["gamepad", _g];
    if (touch_enabled() && !shop_touch_busy() && ui_button_tapped(pause_touch_button_rect())) return ["touch", 0];
    return undefined;
}

// =============================================================================
// PANTALLAS (datos para el motor)
// =============================================================================

/// @desc La pantalla de pausa según el modo.
function pause_screen(_mode) {
    var _items = [
        ui_button("pause.resume",  function(_m) { pause_close(); }),
        ui_button("pause.options", function(_m) { pause_push_osd(_m, menu_screen_options()); }),
    ];
    if (_mode != "client") {
        array_push(_items, ui_button("pause.controls", function(_m) { if (touch_is_mobile()) ui_menu_push(_m, menu_screen_touch_editor()); else pause_push_osd(_m, menu_screen_controls()); }));
    }
    switch (_mode) {
        case "local":
            array_push(_items, ui_button("pause.to_menu", function(_m) {
                pause_push_osd(_m, pause_confirm_screen("pause.confirm_menu", function(_m2) { pause_back_to_menu(); }));
            }));
            break;
        case "host":
            array_push(_items, ui_button("pause.close_room", function(_m) {
                pause_push_osd(_m, pause_confirm_screen("pause.confirm_close", function(_m2) { pause_host_close(); }));
            }));
            break;
        default:   // "client"
            array_push(_items, ui_button("pause.leave_room", function(_m) {
                pause_push_osd(_m, pause_confirm_screen("pause.confirm_leave", function(_m2) { pause_back_to_menu(); }));
            }));
    }
    return {
        id: "pause",
        title: "pause.title",
        layout: "column",
        items: _items,
        area: method({ items: _items }, function() { return pause_remote_layout_now(items).area; }),   // en el control remoto
        items_draw: "owner",   // los botones se dibujan sobre el control, inclinados (pause_draw)
        ptr_map: method({ items: _items }, function(_x, _y) {   // el puntero, al espacio del control sin inclinar
            var _pose = pause_remote_pose(pause_remote_layout_now(items), global.pause.anim);
            return ui_rotate_point(_x, _y - _pose.ty, _pose.px, _pose.py, -_pose.angle);
        }),
        on_feedback: function(_k) { if (global.pause != undefined) pause_anim_feedback(global.pause.anim, _k); },
        on_back: function(_m) { pause_close(); },   // volver en la primera pantalla = seguir jugando
        draw_extra: function(_m) { pause_draw_info(); },
    };
}

/// @desc Abre un submenú de la pausa como menú de la tele: a la izquierda y en estilo "osd" (el control remoto sigue
///       a la derecha, como si con él se estuviera cambiando la configuración del televisor).
function pause_push_osd(_m, _screen) {
    _screen.style = "osd";
    _screen.layout = "column";
    _screen.area = ui_osd_area;
    ui_menu_push(_m, _screen);
}

/// @desc Confirmación Sí / No. "No" (o volver) regresa a la pausa.
function pause_confirm_screen(_question, _yes) {
    return {
        title: _question,
        layout: "column",
        items: [
            ui_button("pause.yes", _yes),
            ui_button("pause.no", function(_m) { ui_menu_pop(_m); }),
        ],
    };
}

// =============================================================================
// VOLVER AL MENÚ
// =============================================================================

/// @desc Local o cliente: despierta todo, corta el audio, deja la red y vuelve al menú principal sin jugadores.
///       _status = aviso para el menú (p. ej. "El host cerró la partida").
function pause_back_to_menu(_status = "") {
    pause_close();
    audio_stop_all();
    net_close();
    global.net.status = _status;
    global.match = {};
    lobby_reset();
    room_goto(rm_menu);
}

/// @desc Host: avisa a los clientes y, unos frames después (el aviso tiene que salir antes de cerrar los
///       sockets), cierra la red y vuelve al menú.
function pause_host_close() {
    net_call(pause_remote_host_closed, []);
    pause_close();
    call_later(PAUSE_HOST_CLOSE_FRAMES, time_source_units_frames, function() { pause_back_to_menu(); });
}

/// @desc Corre en el CLIENTE cuando el host cierra la sala (net_call).
function pause_remote_host_closed() {
    pause_back_to_menu(text("pause.host_closed"));
}

// =============================================================================
// DIBUJO (Draw GUI End de obj_game_manager). PROVISIONAL hasta el arte de M4 (mano con control remoto).
// =============================================================================

/// @desc Botón ⏸ táctil: arriba al centro, dentro del margen seguro.
function pause_touch_button_rect() {
    var _safe = ui_safe_rect();
    var _s = ui_menu_row_h();
    var _cx = (_safe[0] + _safe[2]) / 2;
    return [_cx - _s / 2, _safe[1], _cx + _s / 2, _safe[1] + _s];
}

/// @desc Dibuja la pausa (barras + menú) o, cerrada y con táctil, el botón ⏸.
function pause_draw() {
    if (global.pause == undefined) {
        if (touch_enabled() && pause_room_allowed(room) && !shop_touch_busy()) ui_draw_button_box(pause_touch_button_rect(), false, "II", ui_scale());
        return;
    }
    // Detrás: la partida (en local, la foto del momento en que se pausó) y encima la carta de ajuste transparente.
    static _bars = [c_silver, c_yellow, c_aqua, c_lime, c_fuchsia, c_red, c_blue];
    // DECISIÓN: la foto y la carta de ajuste van en la pantalla de la tele de la partida (dentro del marco y con el
    // efecto, si están prendidos en Accesibilidad), así la pausa se ve igual que el juego. El control remoto, afuera.
    var _r = tv_game_rect_gui();
    var _x0 = _r[0], _y0 = _r[1], _w = _r[2] - _r[0], _h = _r[3] - _r[1];
    var _snap = global.pause.snap;
    var _see = !global.pause.frozen || surface_exists(_snap);   // sin foto (se perdió la superficie): barras opacas
    if (global.pause.frozen && _see) tv_game_draw_surface_gui(_snap);
    draw_set_alpha(_see ? PAUSE_BARS_ALPHA : 1);
    for (var i = 0; i < 7; i++) {
        var _c = _bars[i];
        draw_rectangle_colour(_x0 + _w * i / 7, _y0, _x0 + _w * (i + 1) / 7, _y0 + _h, _c, _c, _c, _c, false);
    }
    draw_set_alpha(PAUSE_DIM_ALPHA);
    draw_rectangle_colour(_x0, _y0, _x0 + _w, _y0 + _h, c_black, c_black, c_black, c_black, false);
    draw_set_alpha(1);
    tv_game_frame_draw_gui();
    // El control remoto (con la mano de quien pausó) va debajo de los botones solo en la pantalla de pausa; la
    // confirmación usa el lugar de siempre, así el control no tapa la pregunta.
    // El control remoto con los botones de la pausa, inclinado y con la animación (una matriz de mundo). Queda a la
    // vista también con un submenú abierto: ese submenú es el "menú de la tele" (osd) que se dibuja encima.
    var _root = global.pause.menu.stack[0];
    var _l = pause_remote_layout_now(_root.items);
    var _pose = pause_remote_pose(_l, global.pause.anim);
    matrix_set(matrix_world, ui_rotate_matrix(_pose.px, _pose.py, _pose.angle, _pose.ty));
    pause_remote_draw(_l, pause_owner_color());
    ui_menu_draw_items(global.pause.menu, _root);
    matrix_set(matrix_world, matrix_build_identity());
    ui_menu_draw(global.pause.menu);   // título y ayudas de la pausa, o el menú de la tele del submenú
}

/// @desc El control remoto para estos ítems en la pantalla de ahora (mismo cálculo para el dibujo y los botones).
function pause_remote_layout_now(_items) {
    draw_set_font(fnt_body);
    var _lw = 0;
    for (var i = 0; i < array_length(_items); i++) _lw = max(_lw, string_width(text(_items[i].label)));
    return pause_remote_layout(display_get_gui_width(), display_get_gui_height(), ui_menu_rows_h(array_length(_items)),
                               _lw * ui_scale(), ui_safe_rect());
}

/// @desc Índice (players_joined) del jugador que pausó, o -1.
function pause_owner_index() {
    var _p = global.pause;
    if (_p == undefined) return -1;
    var _i = lobby_find_device(_p.owner[0], _p.owner[1]);
    if (_i < 0 && _p.owner[0] == "keyboard") _i = lobby_find_device("keyboard2", 0);
    return _i;
}

/// @desc Color (color_index) de quien pausó, para teñir la mano; -1 si no se sabe (la mano queda gris).
function pause_owner_color() {
    var _i = pause_owner_index();
    return (_i >= 0) ? (global.match.players_joined[_i][$ "color_index"] ?? -1) : -1;
}

/// @desc Debajo del título: "Volvemos enseguida" / "La partida sigue" y quién pausó.
function pause_draw_info() {
    var _p = global.pause;
    if (_p == undefined) return;
    ui_draw_body(text(_p.frozen ? "pause.sub_local" : "pause.sub_net"), 0.235, c_yellow);
    var _i = pause_owner_index();
    if (_i >= 0) ui_draw_body(text("pause.who", { n: _i + 1 }), 0.28, MENU_COLOR);
}
