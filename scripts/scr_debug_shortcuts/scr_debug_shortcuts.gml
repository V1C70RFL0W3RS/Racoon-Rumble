/// @file scr_debug_shortcuts
/// ATAJOS DE PRUEBA (solo con DEBUG_SHORTCUTS; en la configuración Release no existen): desde el menú se
/// salta directo a cualquier parte del flujo (lobby, shows, partida, entretiempo, prueba, podio...) sin
/// rejugar todo. Se abren con F4 o tocando [ATAJOS] (sirve en el celular).
///
/// Cómo funciona cada atajo: go() arranca con las funciones NORMALES del juego (match_start_from_lobby,
/// room_goto...) y after() corre en el Room Start de la room siguiente (obj_game_manager), cuando ya existen
/// sus controladores. after() puede encadenar otro paso con debug_sc_after().
/// DECISIÓN: nada de lógica paralela: los atajos solo preparan datos y llaman a lo mismo que el juego.
///
/// Jugadores de RELLENO (device_type "dummy"): completan la mesa hasta DEBUG_SC_PLAYERS. No aprietan nada,
/// en los shows ya votaron SKIP y en el podio votan lo mismo que el host (ver lobby_is_dummy).

/// @desc Estado de los atajos. Una vez, en el Create de obj_game_manager.
function debug_shortcuts_init() {
    global.debug_sc = { open: false, cursor: 0, pending: undefined, items: debug_shortcuts_items() };
}

/// @desc La lista. Para agregar un atajo: una fila más aquí.
///       fill: ¿completar con jugadores de relleno? (en el lobby no: no se sentarían y nunca arrancaría)
function debug_shortcuts_items() {
    return [
        { label: "Lobby (casa de los fans)", fill: false,
          go: function() { room_goto(rm_lobby); } },
        { label: "Show de presentación", fill: true,
          go: function() { room_goto(rm_lobby); },
          after: function() { with (obj_lobby_controller) lobby_begin_intro(); } },
        { label: "Partida (primera ronda)", fill: true,
          go: match_start_from_lobby },
        { label: "Entretiempo (show completo)", fill: true,
          go: match_start_from_lobby,
          after: function() { debug_sc_fake_block(false); debug_sc_intermission(); } },
        { label: "Prueba del estadio", fill: true,
          go: match_start_from_lobby,
          after: function() {
              debug_sc_fake_block(false);
              debug_sc_intermission();
              with (obj_show_director) { runner.i = runner.ff_to; runner.t = 0; }   // directo a la prueba
          } },
        { label: "Entretiempo con campeón (pase al podio)", fill: true,
          go: match_start_from_lobby,
          after: function() { debug_sc_fake_block(true); debug_sc_intermission(); } },
        { label: "Desempate ganado (show corto)", fill: true,
          go: match_start_from_lobby,
          after: function() { debug_sc_fake_block(true); global.match.winner = 0; match_final_show_begin(); } },
        { label: "Podio", fill: true,
          go: match_start_from_lobby,
          after: function() { debug_sc_fake_block(true); global.match.winner = 0; match_over_begin(); } },
        { label: "Podio: foto, Gaceta y votación", fill: true,
          go: match_start_from_lobby,
          after: function() {
              debug_sc_fake_block(true);
              global.match.winner = 0;
              match_over_begin();
              debug_sc_after(function() {   // ya en el podio: como si el host apretara START
                  with (obj_podium_controller) { phase = PODIUM_PHASE.PHOTO; flash = GACETA_FLASH_FRAMES; }
              });
          } },
    ];
}

/// @desc Lo que hay que hacer en el próximo Room Start (encadena pasos entre rooms).
function debug_sc_after(_fn) {
    global.debug_sc.pending = _fn;
}

/// @desc Room Start de obj_game_manager: corre el paso pendiente (si hay).
function debug_shortcuts_room_start() {
    if (!DEBUG_SHORTCUTS) return;
    var _fn = global.debug_sc.pending;
    global.debug_sc.pending = undefined;
    if (_fn != undefined) _fn();
}

/// @desc Un jugador real (si no hay ninguno) y, si _fill, relleno hasta DEBUG_SC_PLAYERS.
function debug_sc_fill_players(_fill) {
    if (array_length(global.match.players_joined) == 0) {
        lobby_add_player(touch_enabled() ? "touch" : "keyboard", 0);
    }
    if (!_fill) return;
    var _target = min(DEBUG_SC_PLAYERS, lobby_get_max_players());
    while (array_length(global.match.players_joined) < _target) {
        if (!lobby_add_player("dummy", array_length(global.match.players_joined))) break;
    }
}

/// @desc Inventa un bloque jugado: puntajes, de dónde venían (para la prueba) y estadísticas, así los shows y
///       La Gaceta tienen de qué hablar. _champion: el jugador 1 llega a la meta (pase al podio).
function debug_sc_fake_block(_champion) {
    var _m = global.match;
    var _n = array_length(_m.players_joined);
    var _goal = _m.settings.score_to_win;
    var _fields = ["kills", "deaths", "crushes", "stomps", "falls", "ragdolls", "self_kills", "round_wins"];
    for (var _p = 0; _p < _n; _p++) {
        _m.scores[_p] = (_champion && _p == 0) ? _goal : irandom(_goal - 1);
        _m.stats.scores_before[_p] = max(0, _m.scores[_p] - 1 - irandom(1));
        for (var _f = 0; _f < array_length(_fields); _f++) match_stats_add(_fields[_f], _p, irandom(4));
    }
    match_stats_add("rounds", -1, _m.settings.rounds_per_block);
    _m.rounds_played_in_block = _m.settings.rounds_per_block;
}

/// @desc Arranca el entretiempo como lo hace match_update al terminar el bloque.
function debug_sc_intermission() {
    global.match.state = MATCH_STATE.INTERMISSION;
    match_intermission_begin();
}

/// @desc Elige un atajo: jugadores, primer paso y el que sigue en la room nueva.
function debug_sc_run(_item) {
    global.debug_sc.open = false;
    debug_sc_fill_players(_item.fill);
    debug_sc_after(_item[$ "after"]);
    _item.go();
}

// =============================================================================
// PANEL (en rm_menu)
// =============================================================================

/// @desc Rectángulo del botón [ATAJOS] (GUI): [x1, y1, x2, y2].
function debug_sc_button_rect() {
    var _h = max(32, display_get_gui_height() * 0.06);
    return [12, 12, 12 + _h * 4, 12 + _h];
}

/// @desc Fila _i del panel: [y arriba, alto].
function debug_sc_row(_i) {
    var _h = max(30, display_get_gui_height() * 0.06);
    return [display_get_gui_height() * 0.2 + _i * _h, _h];
}

/// @desc ¿El dedo / mouse tocó este frame? Devuelve [x, y] en la GUI o undefined.
function debug_sc_tap() {
    if (!device_mouse_check_button_pressed(0, mb_left)) return undefined;
    return [device_mouse_x_to_gui(0), device_mouse_y_to_gui(0)];
}

/// @desc Step del menú. Devuelve true si el panel se quedó con el input (el menú no debe leerlo).
function debug_shortcuts_step() {
    if (!DEBUG_SHORTCUTS) return false;
    var _sc  = global.debug_sc;
    var _tap = debug_sc_tap();

    if (!_sc.open) {
        var _b = debug_sc_button_rect();
        var _hit = _tap != undefined && point_in_rectangle(_tap[0], _tap[1], _b[0], _b[1], _b[2], _b[3]);
        if (keyboard_check_pressed(DEBUG_SC_KEY) || _hit) { _sc.open = true; return true; }
        return false;
    }

    if (keyboard_check_pressed(DEBUG_SC_KEY) || keyboard_check_pressed(vk_escape)) { _sc.open = false; return true; }
    var _n = array_length(_sc.items);
    var _dir = (keyboard_check_pressed(ord("S")) || keyboard_check_pressed(vk_down))
             - (keyboard_check_pressed(ord("W")) || keyboard_check_pressed(vk_up));
    _sc.cursor = (_sc.cursor + _dir + _n) mod _n;
    if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) { debug_sc_run(_sc.items[_sc.cursor]); return true; }
    if (_tap != undefined) {
        for (var _i = 0; _i < _n; _i++) {
            var _r = debug_sc_row(_i);
            if (_tap[1] >= _r[0] && _tap[1] < _r[0] + _r[1]) { debug_sc_run(_sc.items[_i]); break; }
        }
    }
    return true;
}

/// @desc Draw GUI del menú: el botón [ATAJOS] y, si está abierto, el panel.
function debug_shortcuts_draw() {
    if (!DEBUG_SHORTCUTS) return;
    var _sc = global.debug_sc;
    draw_set_font(fnt_body);
    draw_set_valign(fa_middle);
    if (!_sc.open) {
        var _b = debug_sc_button_rect();
        draw_set_halign(fa_center);
        draw_text_colour((_b[0] + _b[2]) / 2, (_b[1] + _b[3]) / 2, "[ATAJOS] F4", MENU_COLOR, MENU_COLOR, MENU_COLOR, MENU_COLOR, 1);
    } else {
        var _w = display_get_gui_width();
        draw_set_alpha(0.85);
        draw_rectangle_colour(0, 0, _w, display_get_gui_height(), c_black, c_black, c_black, c_black, false);
        draw_set_alpha(1);
        draw_set_halign(fa_center);
        var _t = debug_sc_row(-1);
        draw_text_colour(_w / 2, _t[0] + _t[1] / 2, "ATAJOS DE PRUEBA (debug)  -  W/S + Enter, o tocá una fila  -  F4/Esc: cerrar",
                         c_white, c_white, c_white, c_white, 1);
        for (var _i = 0; _i < array_length(_sc.items); _i++) {
            var _r = debug_sc_row(_i);
            var _sel = (_i == _sc.cursor);
            var _col = _sel ? MENU_COLOR : c_ltgray;
            draw_text_colour(_w / 2, _r[0] + _r[1] / 2, (_sel ? "> " : "") + _sc.items[_i].label + (_sel ? " <" : ""),
                             _col, _col, _col, _col, 1);
        }
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
