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

/// @desc Modo "humo" del script de Claude: el juego sigue corriendo (menú real) y los errores van a Output.
function selftest_smoke() {
    return environment_get_variable("RR_SMOKE") == "1";
}

/// @desc Sin nadie mirando, un error no puede quedar en una ventana esperando un clic: se escribe en Output y
///       el juego se cierra. Llamar PRIMERO en el Create de obj_game_manager.
function selftest_install() {
    if (!selftest_unattended() && !selftest_smoke()) return;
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
    global.selftest_running = true;   // las pruebas "aprietan" botones: sin sonido (al abrir el juego sonaban)
    audio_master_gain(0);
    // Las pruebas cambian ajustes (y cada cambio se guarda): al terminar se deja todo como estaba, también el archivo.
    var _settings = variable_clone(global.settings);
    var _bindings = variable_clone(global.bindings);
    var _touch_layout = global.touch_layout;
    // Perfiles: las pruebas usan OTRO archivo; el profiles.json real nunca se toca.
    var _profiles = variable_clone(global.profiles);
    var _profiles_file = global.profiles_file;
    global.profiles_file = SELFTEST_PROFILES_FILE;
    var _list = selftest_list();
    for (var i = 0; i < array_length(_list); i++) {
        global.bindings = bindings_defaults();   // cada prueba de controles parte de los valores por defecto
        global.touch_layout = undefined;         // y el layout táctil, del de siempre
        global.profiles = profiles_defaults();   // y los perfiles, de cero (sin archivos de la prueba anterior)
        selftest_delete_profiles_files();
        _list[i]();
    }
    global.settings = _settings;
    global.bindings = _bindings;
    global.touch_layout = _touch_layout;
    global.profiles = _profiles;
    global.profiles_file = _profiles_file;
    selftest_delete_profiles_files();
    settings_save();
    global.selftest_running = false;
    audio_stop_all();
    audio_master_gain(global.settings.master_volume);
    show_debug_message("SELFTEST: " + string(global.selftest_ok) + " OK, " + string(global.selftest_fail) + " FALLAS");
    if (selftest_unattended()) game_end();
}

/// @desc Las pruebas, en orden.
function selftest_list() {
    return [
        test_selftest_sanity,
        // Ajustes (scr_settings)
        test_settings_merge_unknown_key,
        test_settings_merge_wrong_type,
        test_settings_merge_bool,
        test_settings_merge_nested,
        test_settings_roundtrip,
        test_settings_corrupt_file,
        test_settings_missing_file,
        // Textos (scr_text)
        test_text_existing,
        test_text_missing,
        test_text_marks,
        // Escala y margen (scr_ui_draw)
        test_ui_scale_pc,
        test_ui_scale_phone,
        test_ui_scale_bad_dpi,
        test_ui_safe_rect,
        // Motor de menús y componentes (scr_ui_menu, scr_ui_widgets)
        test_layout_column,
        test_layout_hidden,
        test_menu_focus_wrap,
        test_menu_focus_skips_hidden,
        test_menu_confirm_runs_act,
        test_menu_back_pops,
        test_menu_focus_remembered,
        test_menu_pointer_release_elsewhere,
        test_menu_pointer_click,
        test_widget_slider_clamp,
        test_widget_choice_wraps,
        test_widget_toggle,
        // Pantallas del menú principal (scr_menu_screens)
        test_menu_screen_main,
        test_menu_main_enter_opens,
        test_round_intro_count,
        test_round_outro_texts,
        test_screen_turn_off,
        // Arreglos de la revisión final
        test_settings_other_version,
        test_settings_ranges,
        test_menu_browse_back,
        test_menu_manual_ip_dialog_id,
        // Pausa (scr_pause)
        test_pause_rooms,
        test_pause_mode,
        test_pause_screen_items,
        test_pause_blocks_input,
        test_pause_confirm_no,
        test_pause_touch_rect_in_safe,
        test_pause_open_close_local,
        // Arreglos de la revisión de M3
        test_pause_owner_pad_lost,
        test_pause_blocks_closing_frame,
        test_pause_blocks_join,
        // Estilo TCTV (scr_ui_theme)
        test_theme_tv_fit,
        test_theme_remote_layout,
        test_theme_credits_lines,
        test_menu_sounds,
        // Arreglos de la revisión de M4
        test_theme_remote_label_fits,
        test_theme_remote_tall_rows,
        // Pausa inclinada y animada
        test_rotate_point,
        test_pause_anim,
        test_menu_feedback_hook,
        // Pausa: submenús como menú de ajustes de la tele (OSD)
        test_pause_sub_is_osd,
        test_pause_remote_lower,
        // Placas para el celular (layout "C")
        test_layout_plates,
        test_plates_nav,
        // Celular: layout "lobby" (A)
        test_layout_lobby,
        test_lobby_nav,
        test_main_menu_layouts,
        // Opciones (M5)
        test_tabs_switch,
        test_hold_button,
        test_slider_on_change,
        test_tv_frame_setting,
        test_options_tabs,
        test_options_restore_tab,
        test_options_display_mode_pc_only,
        test_flash_scale,
        // Arreglos de la revisión de M5
        test_tabs_tap,
        test_settings_saved_on_change,
        test_ui_size_choices_pc,
        test_hold_needs_fresh_press,
        // Controles (M6)
        test_bindings_defaults,
        test_bindings_conflict_same_profile,
        test_bindings_conflict_other_keyboard,
        test_bindings_start_shared,
        test_bindings_swap,
        test_bindings_replace_keeps_start,
        test_key_names,
        test_bindings_persist,
        test_controls_capture_assigns,
        test_controls_capture_conflict_dialog,
        // Arreglos de la revisión de M6
        test_bindings_same_code_moves_front,
        test_bindings_swap_shared_start_refused,
        test_bindings_valid_after_any_choice,
        test_bindings_restore_other_keyboard,
        test_bindings_capture_reserved,
        test_bindings_pad_start_fixed,
        test_bindings_load_invalid,
        // Editor de botones táctiles (M7)
        test_touch_roundtrip,
        test_touch_mirror,
        test_touch_overlaps,
        test_touch_persist,
        test_touch_alpha,
        test_touch_size_clamp,
        test_touch_default_when_none,
        // Arreglos de la revisión de M7
        test_pause_tap_close_only_root,
        test_touch_clamp_inside,
        test_touch_min_size_default,
        test_touch_overlap_reserved,
        // Errores que encontró el usuario
        test_lobby_corner_click_opens,
        // Perfiles (scr_profiles)
        test_profile_new_defaults,
        test_profile_name_clean,
        test_profile_create_unique,
        test_profile_max,
        test_profile_ids_not_reused,
        test_profile_first_is_active,
        test_profile_delete_rules,
        test_profile_rename,
        test_profiles_roundtrip,
        test_profiles_missing_file,
        test_profiles_corrupt_uses_bak,
        test_profiles_no_tmp_left,
        test_profiles_sanitize,
        test_profiles_other_version,
        test_profiles_load_uses_tmp,
        test_profiles_sanitize_refs,
        test_profiles_huge_ids,
        // Gorros (scr_hats)
        test_hats_catalog,
        test_hats_owned_guest,
        test_hats_owned_profile,
        test_hat_cycle_owned,
        test_profiles_unknown_hat_dropped,
        test_spawn_no_hats,
        // Teclado en pantalla y nombres (P3)
        test_layout_grid,
        test_keyboard_append,
        test_keyboard_backspace,
        test_profile_name_error,
        test_profile_random_name,
        test_keyboard_screen,
        test_keyboard_grid_nav,
        test_keyboard_pad_only_and_hold,
        test_keyboard_nav_filter,
        test_keyboard_physical_ok,
        test_layout_grid_fit,
        test_profile_random_avoid,
        test_keyboard_ok_undefined,
        // Menú y pantalla de Perfil (P4)
        test_achievements_catalog,
        test_profile_stat,
        test_profile_titles,
        test_profile_worst_enemy,
        test_profile_screen_tabs,
        test_profile_screen_new,
        test_profile_screen_rename,
        test_profile_screen_delete,
        test_profile_pick,
        test_profile_title_button,
        test_menu_first_time,
        test_menu_has_profile_button,
        test_menu_rects_fit_column,
        test_text_fit_scale,
        test_profile_pick_grid_touch,
        test_profile_tab_focus_reset,
        test_profile_delete_focus,
        test_profile_new_hidden_full,
        test_profiles_unknown_achievement_dropped,
        test_menu_plaque_press,
        // Casa: perfil de cada jugador (P5)
        test_player_display_name,
        test_player_display_name_dup,
        test_lobby_set_profile_local,
        test_lobby_set_profile_color_taken,
        test_lobby_set_profile_hat_not_owned,
        test_lobby_set_profile_guest,
        test_wardrobe_saves_profile,
        test_show_tokens_use_name,
        test_show_say_line_text,
        test_house_pick_options,
        test_house_join_auto_active,
        test_house_pick_confirm,
        test_house_pick_new_keyboard,
        test_house_pick_blocks_input,
        test_net_profile_apply,
        test_client_sync_profiles,
        test_net_profile_info_fresh,
        test_lobby_set_profile_no_look,
        test_house_pick_skips_first_frame,
        test_house_menu_closes_when_owner_leaves,
        test_house_hold_after_choose,
        test_house_pick_menu_queue,
        // Premios (P6)
        test_match_killed_by,
        test_rewards_compute,
        test_rewards_guest_enemy_name,
        test_rewards_apply,
        test_achievements_check,
        test_rewards_give_once,
        test_client_rewards_apply,
        test_rewards_skip_debug_fake,
        test_rewards_pad_lost_still_given,
        test_net_rewards_pending_on_entry,
        test_client_rewards_once,
        test_client_rewards_ach_survives_match,
        test_client_rewards_bad_values,
        // Teletienda (P7)
        test_draw_roll,
        test_shop_roll_stock,
        test_shop_buy_slot,
        test_shop_buy_box,
        test_shop_box_sold_out,
        test_shop_collector,
        test_new_profile_has_stock,
        test_rewards_reroll_stock,
        test_shop_strip_items,
        test_shop_strip_confirm,
        test_shop_strip_guest,
        test_shop_session_local,
        test_shop_session_timeout,
        test_shop_busy_blocks_and_flags,
        test_shop_lan_busy_from_client,
        test_shop_ad_phases,
        test_menu_shop_button,
        test_profiles_bad_stock_sanitized,
        test_shop_buy_free_hat_refused,
        test_shop_press_no_arm_when_cant,
        test_shop_back_from_menu_exits,
        test_net_profile_from_shop_hat,
        test_shop_open_clears_old_flags,
        // Errores que encontró el usuario (perfiles)
        test_keyboard_suggestion_replaced,
        test_keyboard_full_warns,
        test_keyboard_ok_helper,
        test_profile_pick_notice,
        test_profile_delete_last_no_profile,
        test_first_time_can_cancel,
        // Música de fondo (scr_audio)
        test_music_pick_rules,
        test_music_round_calms_down,
        test_music_themes_exist,
        test_music_same_theme_keeps_playing,
        test_music_volume_follows_options,
        test_music_ducks_under_voices,
    ];
}

// --- Música de fondo (scr_audio) ---
/// @desc Resumen de estado para music_pick: por defecto, un mapa sin pelear.
function selftest_music_state(_over) {
    var _s = { intro: false, title: false, shop: false, show: false, place: "map", playing: false };
    var _k = struct_get_names(_over);
    for (var i = 0; i < array_length(_k); i++) _s[$ _k[i]] = _over[$ _k[i]];
    return _s;
}
function test_music_pick_rules() {
    selftest_eq("música: cuarto oscuro en silencio", music_pick(selftest_music_state({ intro: true })), "");
    selftest_eq("música: título con el tema", music_pick(selftest_music_state({ intro: true, title: true })), "title");
    selftest_eq("música: menú", music_pick(selftest_music_state({ place: "menu" })), "menu");
    selftest_eq("música: casa", music_pick(selftest_music_state({ place: "lobby" })), "lobby");
    selftest_eq("música: teletienda gana a la casa", music_pick(selftest_music_state({ place: "lobby", shop: true })), "shop");
    selftest_eq("música: teletienda desde el menú", music_pick(selftest_music_state({ place: "menu", shop: true })), "shop");
    selftest_eq("música: el show trae su cortina", music_pick(selftest_music_state({ place: "lobby", show: true })), "");
    selftest_eq("música: pelea", music_pick(selftest_music_state({ playing: true })), "round");
    selftest_eq("música: cuenta 3-2-1 sin música", music_pick(selftest_music_state({})), "");
    selftest_eq("música: podio", music_pick(selftest_music_state({ place: "podium" })), "podium");
}
function test_music_round_calms_down() {
    selftest_eq("pelea: frenética en el ¡YA!", music_round_energy(0), 1);
    selftest_eq("pelea: sigue frenética un rato", music_round_energy(MUSIC_CALM_AFTER_MS), 1);
    selftest_eq("pelea: se va calmando", music_round_energy(MUSIC_CALM_AFTER_MS + MUSIC_CALM_FADE_MS / 2), 0.5);
    selftest_eq("pelea: calmada si dura mucho", music_round_energy(MUSIC_CALM_AFTER_MS + MUSIC_CALM_FADE_MS * 3), 0);
}
function test_music_themes_exist() {
    var _t = music_themes(), _k = struct_get_names(_t), _ok = true;
    for (var i = 0; i < array_length(_k); i++) {
        if (!audio_exists(_t[$ _k[i]].snd)) _ok = false;
        if (_t[$ _k[i]][$ "layer"] != undefined && !audio_exists(_t[$ _k[i]].layer)) _ok = false;
    }
    selftest_check("música: cada tema tiene su sonido", _ok);
}
/// @desc Deja el director en silencio y corta todo lo que sonaba (las pruebas no se oyen).
function selftest_music_silence() {
    music_set("");
    var _f = global.music.fading;
    for (var i = 0; i < array_length(_f); i++) audio_stop_sound(_f[i].inst);
    global.music.fading = [];
}
function test_music_same_theme_keeps_playing() {
    selftest_music_silence();
    var _a = music_set("menu");
    var _b = music_set("menu");
    selftest_check("música: pedir el mismo tema no lo reinicia", _a >= 0 && _a == _b);
    var _t = music_set("title");
    selftest_check("música: la fanfarria del título no se repite (loop después)",
                   abs(audio_sound_get_loop_start(_t) - MUSIC_TITLE_LOOP_S) < 0.01, string(audio_sound_get_loop_start(_t)));
    music_set("lobby");
    selftest_check("música: al cambiar, el viejo se desvanece", array_length(global.music.fading) == 2 && global.music.id == "lobby");
    selftest_music_silence();
}
function test_music_volume_follows_options() {
    selftest_music_silence();
    var _old = global.settings.music_volume;
    global.settings.music_volume = 0.5;
    var _i = music_set("menu");
    audio_music_refresh();
    selftest_check("música: sigue el volumen de Opciones", abs(audio_sound_get_gain(_i) - 0.5 * MUSIC_GAIN_MENU) < 0.01,
                   "ganancia " + string(audio_sound_get_gain(_i)));
    global.settings.music_volume = _old;
    selftest_music_silence();
}

function test_music_ducks_under_voices() {
    var _g = 1, _n = 0;
    while (_g > MUSIC_DUCK_GAIN && _n < 100) { _g = music_duck_next(_g, true); _n++; }
    selftest_check("voces: la música baja rápido", _g == MUSIC_DUCK_GAIN && _n <= 6, string(_n) + " pasos");
    selftest_eq("voces: no baja de más", music_duck_next(MUSIC_DUCK_GAIN, true), MUSIC_DUCK_GAIN);
    _n = 0;
    while (_g < 1 && _n < 100) { _g = music_duck_next(_g, false); _n++; }
    selftest_check("voces: al callarse vuelve suave", _g == 1 && _n >= 15, string(_n) + " pasos");
}

/// @desc Escribe un archivo de texto (para pruebas con archivos rotos).
function selftest_write_text(_file, _txt) {
    var _buf = buffer_create(string_byte_length(_txt), buffer_fixed, 1);
    buffer_write(_buf, buffer_text, _txt);
    buffer_save(_buf, _file);
    buffer_delete(_buf);
}

// =============================================================================
// AJUSTES (scr_settings)
// =============================================================================

function test_settings_merge_unknown_key() {
    selftest_eq("merge ignora claves que no existen", settings_merge({ a: 1 }, { a: 2, b: 3 }), { a: 2 });
}
function test_settings_merge_wrong_type() {
    selftest_eq("merge ignora tipo equivocado", settings_merge({ a: 1 }, { a: "x" }), { a: 1 });
}
function test_settings_merge_bool() {
    selftest_eq("merge acepta bool", settings_merge({ f: false }, { f: true }).f == true, true);
}
function test_settings_merge_nested() {
    selftest_eq("merge recursivo", settings_merge({ s: { x: 1, y: 2 } }, { s: { x: 5 } }), { s: { x: 5, y: 2 } });
}
function test_settings_roundtrip() {
    var _old = global.settings.music_volume;
    global.settings.music_volume = 0.3;
    settings_save("selftest_settings.json");
    selftest_eq("guardar y cargar", settings_load("selftest_settings.json").music_volume, 0.3);
    global.settings.music_volume = _old;
    file_delete("selftest_settings.json");
}
function test_settings_corrupt_file() {
    selftest_write_text("selftest_bad.json", "{ no es json");
    selftest_eq("archivo roto = valores por defecto", settings_load("selftest_bad.json").master_volume, 1);
    file_delete("selftest_bad.json");
}
function test_settings_missing_file() {
    selftest_eq("sin archivo = valores por defecto", settings_load("no_existe.json").language, "es");
}

// =============================================================================
// PRUEBAS DE ESTE ARCHIVO
// =============================================================================

function test_selftest_sanity() {
    selftest_eq("1+1", 1 + 1, 2);
    selftest_eq("struct", { a: 1 }, { a: 1 });
}

// =============================================================================
// TEXTOS (scr_text)
// =============================================================================

function test_text_existing() {
    selftest_eq("texto por clave", text("menu.options"), "Opciones");
}
function test_text_missing() {
    selftest_eq("clave que falta = la clave", text("no.existe"), "no.existe");
}
function test_text_marks() {
    selftest_eq("texto con marcas", text("browse.game", { name: "PC", players: 1, max: 8, ip: "1.2.3.4" }),
                "Partida en PC  (1/8)  1.2.3.4");
}

// =============================================================================
// ESCALA Y MARGEN SEGURO (scr_ui_draw)
// =============================================================================

function test_ui_scale_pc() {
    selftest_eq("escala PC 1080", ui_scale_compute(96, 1080, 20, false, 1), 2); selftest_eq("escala PC 720", ui_scale_compute(96, 720, 20, false, 1), 1);
    selftest_eq("escala PC al 200 %", ui_scale_compute(96, 1080, 20, false, 2), 4);
}
function test_ui_scale_phone() {
    selftest_eq("escala celular 400 dpi (medio paso más cercano)", ui_scale_compute(400, 1080, 20, true, 1), 3.5);
    selftest_eq("escala celular al 150 %", ui_scale_compute(400, 1080, 20, true, 1.5), 5.5);
}
function test_ui_scale_bad_dpi() {
    selftest_eq("dpi 0 = respaldo por alto", ui_scale_compute(0, 1080, 20, true, 1), 3);
    selftest_eq("dpi absurdo = respaldo por alto", ui_scale_compute(5000, 720, 20, true, 1), 2);
}
function test_ui_safe_rect() {
    var _old = global.settings.safe_margin;
    global.settings.safe_margin = 0.1;
    var _w = display_get_gui_width(), _h = display_get_gui_height();
    var _m = round(0.1 * min(_w, _h));
    selftest_eq("margen seguro", ui_safe_rect(), [_m, _m, _w - _m, _h - _m]);
    global.settings.safe_margin = _old;
}

// =============================================================================
// MOTOR DE MENÚS Y COMPONENTES (scr_ui_menu, scr_ui_widgets)
// =============================================================================

/// @desc Input de menú "nada apretado" con algunos campos cambiados (las pruebas no leen el teclado).
function selftest_nav(_set = {}) {
    var _n = ui_nav_empty();
    var _k = variable_struct_get_names(_set);
    for (var i = 0; i < array_length(_k); i++) _n[$ _k[i]] = _set[$ _k[i]];
    return _n;
}
function selftest_btn(_counter = undefined) {
    return ui_button("x", method({ c: _counter }, function() { if (c != undefined) c.n++; }));
}

function test_layout_column() {
    var _r = ui_layout_compute(3, [0, 0, 100, 300], 20, 4);
    selftest_eq("columna: 3 filas", array_length(_r), 3);
    selftest_eq("columna: mismo x, y creciente", _r[0][0] == _r[2][0] && _r[1][1] > _r[0][1] && _r[2][1] > _r[1][1], true);
}
function test_layout_hidden() {
    var _m = ui_menu_create();
    var _hidden = selftest_btn();
    _hidden.visible = function() { return false; };
    ui_menu_push(_m, { title: "t", items: [selftest_btn(), _hidden, selftest_btn(), selftest_btn()] });
    selftest_eq("layout solo con visibles", array_length(ui_menu_rects(_m, ui_menu_top(_m))), 3);
}
function test_menu_focus_wrap() {
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "t", items: [selftest_btn(), selftest_btn(), selftest_btn()], layout: "column" });
    ui_menu_top(_m).focus = 2;
    ui_menu_step(_m, selftest_nav({ dy: 1 }));
    selftest_eq("foco da la vuelta", ui_menu_top(_m).focus, 0);
}
function test_menu_focus_skips_hidden() {
    var _m = ui_menu_create();
    var _hidden = selftest_btn();
    _hidden.visible = function() { return false; };
    ui_menu_push(_m, { title: "t", items: [selftest_btn(), _hidden, selftest_btn()], layout: "column" });
    ui_menu_step(_m, selftest_nav({ dy: 1 }));
    selftest_eq("foco salta invisibles", ui_menu_top(_m).focus, 2);
}
function test_menu_confirm_runs_act() {
    var _c = { n: 0 };
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "t", items: [selftest_btn(_c)] });
    ui_menu_step(_m, selftest_nav({ confirm: true }));
    selftest_eq("confirmar corre la acción", _c.n, 1);
}
function test_menu_back_pops() {
    var _c = { closed: false };
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "a", items: [selftest_btn()] });
    ui_menu_push(_m, { title: "b", items: [selftest_btn()], on_close: method(_c, function() { closed = true; }) });
    ui_menu_step(_m, selftest_nav({ back: true }));
    selftest_eq("volver saca una pantalla", array_length(_m.stack), 1);
    selftest_eq("volver llama on_close", _c.closed, true);
}
function test_menu_focus_remembered() {
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "a", items: [selftest_btn(), selftest_btn(), selftest_btn()] });
    ui_menu_top(_m).focus = 2;
    ui_menu_push(_m, { title: "b", items: [selftest_btn()] });
    ui_menu_pop(_m);
    selftest_eq("foco recordado", ui_menu_top(_m).focus, 2);
}
function test_menu_pointer_release_elsewhere() {
    var _c = { n: 0 };
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "t", items: [selftest_btn(_c), selftest_btn(_c)] });
    var _r = ui_menu_rects(_m, ui_menu_top(_m));
    var _ax = (_r[0][0] + _r[0][2]) / 2, _ay = (_r[0][1] + _r[0][3]) / 2;
    var _bx = (_r[1][0] + _r[1][2]) / 2, _by = (_r[1][1] + _r[1][3]) / 2;
    ui_menu_step(_m, selftest_nav({ ptr_x: _ax, ptr_y: _ay, ptr_pressed: true, ptr_held: true }));
    ui_menu_step(_m, selftest_nav({ ptr_x: _bx, ptr_y: _by, ptr_released: true, ptr_moved: true }));
    selftest_eq("soltar en otro botón no activa", _c.n, 0);
}
function test_menu_pointer_click() {
    var _c = { n: 0 };
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "t", items: [selftest_btn(_c)] });
    var _r = ui_menu_rects(_m, ui_menu_top(_m));
    var _x = (_r[0][0] + _r[0][2]) / 2, _y = (_r[0][1] + _r[0][3]) / 2;
    ui_menu_step(_m, selftest_nav({ ptr_x: _x, ptr_y: _y, ptr_pressed: true, ptr_held: true }));
    ui_menu_step(_m, selftest_nav({ ptr_x: _x, ptr_y: _y, ptr_released: true }));
    selftest_eq("clic en el mismo botón activa", _c.n, 1);
}
function test_widget_slider_clamp() {
    var _old = global.settings.music_volume;
    global.settings.music_volume = 0.95;
    var _w = ui_slider("x", "music_volume", 0, 1, 0.1);
    _w.step(_w, selftest_nav({ dx: 1 }), [0, 0, 100, 20]);
    selftest_eq("deslizador con tope", global.settings.music_volume, 1);
    global.settings.music_volume = _old;
}
function test_widget_choice_wraps() {
    var _old = global.settings.ui_size;
    global.settings.ui_size = 2;
    var _w = ui_choice("x", "ui_size", [1, 1.5, 2], ["100 %", "150 %", "200 %"]);
    _w.step(_w, selftest_nav({ dx: 1 }), [0, 0, 100, 20]);
    selftest_eq("selector da la vuelta", global.settings.ui_size, 1);
    global.settings.ui_size = _old;
}
function test_widget_toggle() {
    var _old = global.settings.show_ammo_pips;
    var _w = ui_toggle("x", "show_ammo_pips");
    _w.step(_w, selftest_nav({ confirm: true }), [0, 0, 100, 20]);
    selftest_eq("interruptor invierte", global.settings.show_ammo_pips, !_old);
    global.settings.show_ammo_pips = _old;
}

// =============================================================================
// PANTALLAS DEL MENÚ PRINCIPAL (scr_menu_screens)
// =============================================================================

function test_menu_screen_main() {
    var _s = menu_screen_main();
    selftest_eq("menú principal: 8 opciones (con Perfil y Teletienda)", array_length(_s.items), 8);
    selftest_eq("menú principal: Salir solo en PC", array_length(ui_menu_visible(_s)), window_is_desktop() ? 8 : 7);
}

// =============================================================================
// ARREGLOS DE LA REVISIÓN FINAL
// =============================================================================

function test_settings_other_version() {
    selftest_write_text("selftest_v2.json", "{ \"version\": 2, \"settings\": { \"master_volume\": 0.2 } }");
    selftest_eq("otra versión = valores por defecto", settings_load("selftest_v2.json").master_volume, 1);
    file_delete("selftest_v2.json");
}
function test_settings_ranges() {
    selftest_write_text("selftest_rng.json", "{ \"version\": 1, \"settings\": { \"ui_size\": 50, \"safe_margin\": 0.8, \"master_volume\": 30, \"display_mode\": 99 } }");
    var _s = settings_load("selftest_rng.json");
    selftest_eq("rango: tamaño de interfaz", _s.ui_size, 2);
    selftest_eq("rango: margen", _s.safe_margin, 0.08);
    selftest_eq("rango: volumen", _s.master_volume, 1);
    selftest_eq("rango: modo de pantalla", _s.display_mode, DISPLAY_MODE.FULLSCREEN);
    file_delete("selftest_rng.json");
}
/// @desc Menú de prueba: principal + otra pantalla, sin obj_menu_controller (las pantallas no deben necesitarlo).
function selftest_menu_with(_screen) {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_main());
    ui_menu_push(_m, _screen);
    return _m;
}
function test_menu_browse_back() {
    profile_create("A");   // con perfil: volver al principal no pide crear uno
    var _m = selftest_menu_with(menu_screen_browse());
    ui_menu_step(_m, selftest_nav({ back: true }));
    selftest_eq("buscar partida: volver va al principal", array_length(_m.stack), 1);
}
function test_menu_manual_ip_dialog_id() {
    var _m = ui_menu_create();
    menu_ask_ip(_m, function(_prompt, _def) { return 77; });   // sin abrir el diálogo de verdad
    selftest_eq("IP a mano: el pedido queda en el menú", _m.dialog_id, 77);
}

// =============================================================================
// PAUSA (scr_pause)
// =============================================================================

function test_pause_rooms() {
    selftest_eq("pausa en la casa", pause_room_allowed(rm_lobby), true);
    selftest_eq("pausa en un mapa", pause_room_allowed(rm_map_sandbox), true);
    selftest_eq("pausa en el entretiempo", pause_room_allowed(rm_intermission), true);
    selftest_eq("sin pausa en el menú", pause_room_allowed(rm_menu), false);
    selftest_eq("sin pausa en el podio", pause_room_allowed(rm_podium), false);
}
function test_pause_mode() {
    selftest_eq("modo local", pause_mode_for(false, false), "local");
    selftest_eq("modo host", pause_mode_for(true, false), "host");
    selftest_eq("modo cliente", pause_mode_for(false, true), "client");
}
/// @desc Etiquetas (claves) de los ítems de una pantalla.
function selftest_labels(_s) {
    var _out = [];
    for (var i = 0; i < array_length(_s.items); i++) array_push(_out, _s.items[i].label);
    return _out;
}
function test_pause_screen_items() {
    selftest_eq("pausa local", selftest_labels(pause_screen("local")),
                ["pause.resume", "pause.options", "pause.controls", "pause.to_menu"]);
    selftest_eq("pausa host", selftest_labels(pause_screen("host")),
                ["pause.resume", "pause.options", "pause.controls", "pause.close_room"]);
    selftest_eq("pausa cliente", selftest_labels(pause_screen("client")),
                ["pause.resume", "pause.options", "pause.leave_room"]);
}
function test_pause_blocks_input() {
    var _old = global.pause;
    global.pause = { mode: "host", owner: ["keyboard", 0], frozen: false, menu: ui_menu_create() };
    selftest_eq("pausa abierta: teclado bloqueado", input_read_device("keyboard", 0), input_empty());
    selftest_eq("pausa abierta: la red no se bloquea", pause_blocks_input("net"), false);
    global.pause = _old;
    selftest_eq("pausa cerrada: nada bloqueado", pause_blocks_input("keyboard"), false);
}
function test_pause_confirm_no() {
    var _m = ui_menu_create();
    ui_menu_push(_m, pause_screen("local"));
    var _s = ui_menu_top(_m);
    _s.items[3].act(_m);                               // "Volver al menú" → confirmación
    selftest_eq("volver al menú pide confirmar", array_length(_m.stack), 2);
    var _c = ui_menu_top(_m);
    _c.items[1].act(_m);                               // "No"
    selftest_eq("No vuelve a la pausa", array_length(_m.stack), 1);
}
function test_pause_touch_rect_in_safe() {
    var _old = global.settings.safe_margin;
    global.settings.safe_margin = 0.05;
    var _r = pause_touch_button_rect(), _s = ui_safe_rect();
    selftest_eq("⏸ dentro del margen seguro", _r[0] >= _s[0] && _r[1] >= _s[1] && _r[2] <= _s[2] && _r[3] <= _s[3], true);
    global.settings.safe_margin = _old;
}
function test_pause_open_close_local() {
    pause_open(["keyboard", 0]);   // sin red: local, congela (aquí solo existe obj_game_manager, que no se desactiva)
    selftest_eq("pausa local congela", pause_is_frozen(), true);
    selftest_eq("solo maneja quien pausó", global.pause.menu.owner, ["keyboard", 0]);
    pause_close();
    selftest_eq("pausa cerrada", pause_is_open(), false);
}

// --- Arreglos de la revisión de M3 ---
function test_pause_owner_pad_lost() {
    var _m = ui_menu_create();
    _m.owner = ["gamepad", INPUT_GAMEPAD_SLOTS - 1];   // ranura sin mando conectado
    pause_release_lost_owner(_m);
    selftest_eq("mando del dueño desconectado: cualquiera maneja la pausa", _m.owner, undefined);
}
function test_pause_blocks_closing_frame() {
    pause_open(["keyboard", 0]);
    pause_close();
    selftest_eq("el frame en que se cierra, el input sigue bloqueado", pause_blocks_input("keyboard"), true);
    pause_tick();   // frame siguiente
    selftest_eq("al frame siguiente ya no", pause_blocks_input("keyboard"), false);
}
function test_pause_blocks_join() {
    var _old = global.pause;
    global.pause = { mode: "host", owner: ["keyboard", 0], frozen: false, menu: ui_menu_create(), age: 1 };
    selftest_eq("pausa abierta: nadie se une", pause_input_blocked(), true);
    selftest_eq("pausa abierta: unirse devuelve vacío", input_join_presses(), []);
    global.pause = _old;
}

// =============================================================================
// ESTILO TCTV (scr_ui_theme)
// =============================================================================

function test_theme_tv_fit() {
    selftest_eq("tele 16:9 llena una pantalla 16:9", ui_tv_fit([0, 0, 1600, 900], 320, 180), [0, 0, 1600, 900]);
    selftest_eq("tele en celular 20:9: franjas a los costados", ui_tv_fit([0, 0, 2400, 1080], 320, 180), [240, 0, 2160, 1080]);
}
function test_theme_remote_layout() {
    var _l = pause_remote_layout(1920, 1080, 300);
    var _area = _l.area;
    selftest_eq("control remoto: entran los botones", _area[3] - _area[1] >= 300, true);
    selftest_eq("control remoto: escala entera", _l.scale == floor(_l.scale), true);
    selftest_eq("control remoto: dentro de la pantalla a lo ancho", _l.x >= 0 && _l.x + 64 * _l.scale <= 1920, true);
}
function test_theme_credits_lines() {
    var _l = menu_credits_lines();
    selftest_eq("créditos: nombres del equipo", array_contains(_l, "BRYAN") && array_contains(_l, "BRANDO"), true);
    selftest_eq("créditos: cierra con el agradecimiento", _l[array_length(_l) - 1], text("credits.thanks"));
}
function test_menu_sounds() {
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "a", items: [selftest_btn(), selftest_btn()], layout: "column" });
    ui_menu_step(_m, selftest_nav({ dy: 1 }));
    selftest_eq("sonido al mover el foco", global.ui_sfx_last, "move");
    ui_menu_step(_m, selftest_nav({ confirm: true }));
    selftest_eq("sonido al confirmar", global.ui_sfx_last, "confirm");
    ui_menu_push(_m, { title: "b", items: [selftest_btn()] });
    ui_menu_step(_m, selftest_nav({ back: true }));
    selftest_eq("sonido al volver", global.ui_sfx_last, "back");
}

function test_theme_remote_label_fits() {
    var _l = pause_remote_layout(1280, 720, 200, 190);
    selftest_eq("control remoto: entra la etiqueta más larga", _l.area[2] - _l.area[0] >= 190, true);
}
function test_theme_remote_tall_rows() {
    var _l = pause_remote_layout(2400, 1080, 1490, 0, [40, 40, 2360, 1040]);
    selftest_eq("control remoto: el primer botón queda en pantalla", _l.area[1] >= 40, true);
    selftest_eq("control remoto: no se sale a lo ancho", _l.x + 64 * _l.scale <= 2360, true);
}

function test_rotate_point() {
    var _p = ui_rotate_point(10, 0, 0, 0, 90);   // antihorario con y hacia abajo: (10, 0) -> (0, -10)
    selftest_eq("rotar 90°", [round(_p[0]), round(_p[1])], [0, -10]);
    var _q = ui_rotate_point(37, 12, 5, 7, 8);
    var _r = ui_rotate_point(_q[0], _q[1], 5, 7, -8);
    selftest_eq("rotar y volver", [round(_r[0] * 1000) / 1000, round(_r[1] * 1000) / 1000], [37, 12]);
}
function test_pause_anim() {
    var _a = pause_anim_create();
    pause_anim_feedback(_a, "move");
    selftest_eq("mover: el control se balancea", _a.wobble != 0, true);
    repeat (180) pause_anim_step(_a);
    selftest_eq("el balanceo se calma", abs(_a.wobble) < 0.05, true);
    pause_anim_feedback(_a, "confirm");
    selftest_eq("apretar: el control se hunde", _a.press, 1);
    repeat (60) pause_anim_step(_a);
    selftest_eq("y vuelve", _a.press, 0);
}
function test_menu_feedback_hook() {
    var _c = { kinds: [] };
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "t", items: [selftest_btn(), selftest_btn()], layout: "column",
                       on_feedback: method(_c, function(_k) { array_push(kinds, _k); }) });
    ui_menu_step(_m, selftest_nav({ dy: 1 }));
    ui_menu_step(_m, selftest_nav({ confirm: true }));
    selftest_eq("la pantalla se entera de mover y confirmar", _c.kinds, ["move", "confirm"]);
}

function test_pause_sub_is_osd() {
    var _m = ui_menu_create();
    ui_menu_push(_m, pause_screen("local"));
    ui_menu_top(_m).items[1].act(_m);   // Opciones
    selftest_eq("Opciones de la pausa se ve como menú de la tele", ui_menu_top(_m)[$ "style"], "osd");
    ui_menu_pop(_m);
    ui_menu_top(_m).items[3].act(_m);   // Volver al menú -> confirmación
    selftest_eq("la confirmación también", ui_menu_top(_m)[$ "style"], "osd");
}
function test_pause_remote_lower() {
    var _l = pause_remote_layout(1600, 900, 200, 150);
    selftest_eq("el control arranca más abajo (debajo del 20 % de la pantalla)", _l.y >= 900 * 0.2, true);
    selftest_eq("y su panel sigue entero en pantalla", _l.area[3] <= 900, true);
}

/// @desc Ítems de prueba para las placas: principal, dos normales y dos de media fila.
function selftest_plate_items() {
    return [ui_button("a", function(_m) {}, { primary: true }), ui_button("b", function(_m) {}), ui_button("c", function(_m) {}),
            ui_button("d", function(_m) {}, { half: true }), ui_button("e", function(_m) {}, { half: true })];
}
function test_layout_plates() {
    var _r = ui_layout_plates(selftest_plate_items(), [0, 0, 400, 0], 40, 8);
    selftest_eq("placas: 5 botones", array_length(_r), 5);
    selftest_eq("placas: la principal es más alta", _r[0][3] - _r[0][1] > _r[1][3] - _r[1][1], true);
    selftest_eq("placas: las de media fila comparten fila", _r[3][1] == _r[4][1] && _r[4][0] > _r[3][2], true);
    selftest_eq("placas: media fila = mitad del ancho", round(_r[3][2] - _r[3][0]), round((400 - 8) / 2));
}
function test_plates_nav() {
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "t", items: selftest_plate_items(), layout: "plates" });
    var _s = ui_menu_top(_m);
    _s.focus = 3;
    ui_menu_step(_m, selftest_nav({ dx: 1 }));
    selftest_eq("placas: derecha pasa a la de al lado", _s.focus, 4);
    ui_menu_step(_m, selftest_nav({ dy: -1 }));
    selftest_eq("placas: arriba sube de fila", _s.focus, 2);
    ui_menu_step(_m, selftest_nav({ dy: 1 }));
    selftest_eq("placas: abajo vuelve a la fila doble", _s.focus, 3);
}

/// @desc Ítems de prueba del lobby: principal, dos de abajo y dos de esquina.
function selftest_lobby_items() {
    return [ui_button("a", function(_m) {}, { primary: true }), ui_button("b", function(_m) {}), ui_button("c", function(_m) {}),
            ui_button("d", function(_m) {}, { corner: true }), ui_button("e", function(_m) {}, { corner: true })];
}
function test_layout_lobby() {
    var _r = ui_layout_lobby(selftest_lobby_items(), [0, 0, 2000, 900], 60);
    selftest_eq("lobby: JUGAR a la derecha y abajo", _r[0][0] > 1000 && _r[0][3] > 600, true);
    selftest_eq("lobby: LAN apiladas a la izquierda", _r[1][0] == _r[2][0] && _r[1][3] <= _r[2][1] && _r[2][2] < 1000, true);
    selftest_eq("lobby: la de abajo alineada con JUGAR", _r[2][3] == _r[0][3], true);
    selftest_eq("lobby: esquinas arriba a la derecha y cuadradas", _r[3][1] < 300 && _r[4][0] > 1000
                && (_r[3][2] - _r[3][0]) == (_r[3][3] - _r[3][1]), true);
}
function test_lobby_nav() {
    var _m = ui_menu_create();
    ui_menu_push(_m, { title: "t", items: selftest_lobby_items(), layout: "lobby" });
    var _s = ui_menu_top(_m);
    _s.focus = 1;
    ui_menu_step(_m, selftest_nav({ dy: 1 }));
    selftest_eq("lobby: abajo pasa a la otra LAN", _s.focus, 2);
    ui_menu_step(_m, selftest_nav({ dx: 1 }));
    selftest_eq("lobby: derecha llega a JUGAR", _s.focus, 0);
    ui_menu_step(_m, selftest_nav({ dx: -1 }));
    selftest_eq("lobby: izquierda vuelve a una LAN", _s.focus == 1 || _s.focus == 2, true);
    _s.focus = 0;
    ui_menu_step(_m, selftest_nav({ dy: -1 }));
    selftest_eq("lobby: arriba de JUGAR van los íconos", _s.focus == 3 || _s.focus == 4, true);
}
function test_main_menu_layouts() {
    var _old = global.settings.touch_controls;
    global.settings.touch_controls = false;
    selftest_eq("menú principal en PC: placas (C)", ui_menu_layout(menu_screen_main()), "plates");
    global.settings.touch_controls = true;
    selftest_eq("menú principal con táctil: lobby (A)", ui_menu_layout(menu_screen_main()), "lobby");
    selftest_eq("buscar partida con táctil: placas", ui_menu_layout(menu_screen_browse()), "plates");
    global.settings.touch_controls = _old;
}

// =============================================================================
// OPCIONES (M5)
// =============================================================================

function test_tabs_switch() {
    var _c = { tab: 0 };
    var _w = ui_tabs(["a", "b", "c"], method(_c, function() { return tab; }), method(_c, function(_t) { tab = _t; }));
    _w.step(_w, selftest_nav({ dx: 1 }), [0, 0, 100, 20]);
    selftest_eq("pestañas: derecha pasa a la siguiente", _c.tab, 1);
    _w.step(_w, selftest_nav({ dx: -1 }), [0, 0, 100, 20]);
    _w.step(_w, selftest_nav({ dx: -1 }), [0, 0, 100, 20]);
    selftest_eq("pestañas: dan la vuelta", _c.tab, 2);
}
function test_hold_button() {
    var _c = { n: 0 };
    var _w = ui_hold_button("x", method(_c, function(_m) { n++; }));
    _w.step(_w, selftest_nav({ confirm: true, confirm_held: true }), [0, 0, 100, 20]);   // apretar
    repeat (UI_HOLD_FRAMES - 2) _w.step(_w, selftest_nav({ confirm_held: true }), [0, 0, 100, 20]);
    selftest_eq("mantener: antes de tiempo no pasa nada", _c.n, 0);
    repeat (5) _w.step(_w, selftest_nav({ confirm_held: true }), [0, 0, 100, 20]);
    selftest_eq("mantener: al completar corre una sola vez", _c.n, 1);
    _w.step(_w, selftest_nav({}), [0, 0, 100, 20]);
    selftest_eq("mantener: soltar reinicia", _w.hold, 0);
}
function test_slider_on_change() {
    var _old = global.settings.music_volume;
    var _c = { n: 0 };
    var _w = ui_slider("x", "music_volume", 0, 1, 0.1, method(_c, function() { n++; }));
    global.settings.music_volume = 0.5;
    _w.step(_w, selftest_nav({ dx: 1 }), [0, 0, 100, 20]);
    selftest_eq("deslizador: avisa el cambio", _c.n, 1);
    global.settings.music_volume = _old;
}
/// @desc Claves de ajuste de los ítems de una pantalla (los que tienen key).
function selftest_keys(_s) {
    var _out = [];
    for (var i = 0; i < array_length(_s.items); i++) if (variable_struct_exists(_s.items[i], "key")) array_push(_out, _s.items[i].key);
    return _out;
}
function test_tv_frame_setting() {
    selftest_eq("marco de tele: prendido de fábrica", settings_defaults().tv_frame, true);
    var _old = global.settings.tv_frame;
    var _old_fx = global.settings.tv_effect;
    selftest_eq("efecto de tele: prendido de fábrica", settings_defaults().tv_effect, true);
    global.settings.tv_frame = true; global.settings.tv_effect = true;
    selftest_eq("estática de la pausa: fuera de la partida, toda la pantalla", tv_game_rect_gui()[0], 0);
    global.settings.tv_frame = false; global.settings.tv_effect = false;
    selftest_eq("marco y efecto apagados: lo dibuja GameMaker", tv_frame_gameplay(), false);
    global.settings.tv_frame = _old; global.settings.tv_effect = _old_fx;
    selftest_check("marco y efecto: en la pestaña Accesibilidad",
                   array_contains(options_tab_keys(2), "tv_frame") && array_contains(options_tab_keys(2), "tv_effect"));
}
function test_options_tabs() {
    var _s = menu_screen_options();
    selftest_eq("opciones: empieza en Audio", selftest_keys(_s), ["master_volume", "music_volume", "sfx_volume"]);
    var _m = ui_menu_create();
    ui_menu_push(_m, _s);
    ui_menu_step(_m, selftest_nav({ tab: 1 }));   // Q/E o LB/RB
    selftest_eq("opciones: Q/E pasa a Pantalla", array_contains(selftest_keys(ui_menu_top(_m)), "ui_size"), true);
    selftest_eq("opciones: la última fila es Volver", ui_menu_top(_m).items[array_length(ui_menu_top(_m).items) - 1].label, "common.back");
}
function test_options_restore_tab() {
    var _old = variable_clone(global.settings);
    global.settings.music_volume = 0.2;
    global.settings.ui_size = 2;
    options_restore_tab(0);   // Audio
    selftest_eq("restaurar Audio: la música vuelve", global.settings.music_volume, settings_defaults().music_volume);
    selftest_eq("restaurar Audio: no toca Pantalla", global.settings.ui_size, 2);
    global.settings = _old;
    settings_apply();
}
function test_options_display_mode_pc_only() {
    var _s = menu_screen_options();
    _s.tab = 1;
    _s.refresh(_s);
    var _vis = ui_menu_visible(_s);
    var _has = false;
    for (var i = 0; i < array_length(_vis); i++) if ((_s.items[_vis[i]][$ "key"] ?? "") == "display_mode") _has = true;
    selftest_eq("modo de pantalla solo en PC", _has, window_is_desktop());
}
function test_flash_scale() {
    var _old = global.settings.reduce_flashes;
    global.settings.reduce_flashes = false;
    selftest_eq("destello normal", fx_flash_alpha(1), 1);
    global.settings.reduce_flashes = true;
    selftest_eq("destello reducido", fx_flash_alpha(1) < 0.5, true);
    global.settings.reduce_flashes = _old;
}

function test_tabs_tap() {
    var _c = { tab: 0 };
    var _w = ui_tabs(["a", "b", "c", "d"], method(_c, function() { return tab; }), method(_c, function(_t) { tab = _t; }));
    _w.step(_w, selftest_nav({ confirm: true, clicked: true, ptr_x: 250, ptr_y: 20 }), [0, 0, 400, 40]);
    selftest_eq("pestañas: tocar la tercera la elige", _c.tab, 2);
    _w.step(_w, selftest_nav({ confirm: true }), [0, 0, 400, 40]);
    selftest_eq("pestañas: confirmar con teclado pasa a la siguiente", _c.tab, 3);
}
function test_settings_saved_on_change() {
    var _old = global.settings.show_ammo_pips;
    var _w = ui_toggle("x", "show_ammo_pips");
    _w.step(_w, selftest_nav({ confirm: true }), [0, 0, 100, 20]);
    selftest_eq("cambiar un ajuste lo guarda al momento", settings_load().show_ammo_pips, !_old);
    global.settings.show_ammo_pips = _old;
    settings_save();
}
function test_ui_size_choices_pc() {
    var _v = options_ui_size_values();
    selftest_eq("tamaño de interfaz: en PC solo 100 y 200 %", _v, touch_is_mobile() ? _v : [1, 2]);
}
function test_hold_needs_fresh_press() {
    var _c = { n: 0 };
    var _w = ui_hold_button("x", method(_c, function(_m) { n++; }));
    repeat (UI_HOLD_FRAMES + 5) _w.step(_w, selftest_nav({ confirm_held: true }), [0, 0, 100, 20]);
    selftest_eq("mantener: sin apretar de nuevo no restaura", _c.n, 0);
    _w.step(_w, selftest_nav({}), [0, 0, 100, 20]);
    _w.step(_w, selftest_nav({ confirm: true, confirm_held: true }), [0, 0, 100, 20]);
    repeat (UI_HOLD_FRAMES + 5) _w.step(_w, selftest_nav({ confirm_held: true }), [0, 0, 100, 20]);
    selftest_eq("mantener: apretando y manteniendo sí", _c.n, 1);
}

// =============================================================================
// CONTROLES (M6)
// =============================================================================

function test_bindings_defaults() {
    var _d = bindings_defaults();
    selftest_eq("teclado 1: saltar = Espacio", _d.keyboard1.jump, [vk_space]);
    selftest_eq("mando: disparar = RT y RB", _d.gamepad.fire, [gp_shoulderrb, gp_shoulderr]);
}
function test_bindings_conflict_same_profile() {
    selftest_eq("conflicto en el mismo teclado", bindings_conflict("keyboard1", "jump", ord("V")), { profile: "keyboard1", action: "fire" });
}
function test_bindings_conflict_other_keyboard() {
    selftest_eq("conflicto con el otro teclado", bindings_conflict("keyboard1", "jump", vk_numpad0), { profile: "keyboard2", action: "jump" });
}
function test_bindings_start_shared() {
    selftest_eq("Start compartido entre teclados no es conflicto", bindings_conflict("keyboard1", "start", vk_enter), undefined);
}
function test_bindings_swap() {
    bindings_assign("keyboard1", "jump", ord("V"), "swap");
    selftest_eq("intercambiar: saltar toma V", global.bindings.keyboard1.jump, [ord("V")]);
    selftest_eq("intercambiar: disparar toma Espacio", global.bindings.keyboard1.fire, [vk_space]);
}
function test_bindings_replace_keeps_start() {
    selftest_eq("reemplazar que deja Start sin tecla: no", bindings_assign("keyboard1", "fire", vk_enter, "replace"), false);
    selftest_eq("y Start sigue igual", global.bindings.keyboard1.start, [vk_enter]);
}
function test_key_names() {
    selftest_eq("nombre: Espacio", input_code_name("keyboard1", vk_space), text("keys.space"));
    selftest_eq("nombre: letra", input_code_name("keyboard1", ord("V")), "V");
    selftest_eq("nombre: botón A", input_code_name("gamepad", gp_face1), "A");
}
function test_bindings_persist() {
    global.bindings.keyboard1.jump = [ord("J")];
    settings_save("selftest_bind.json");
    selftest_eq("controles: se guardan y se cargan", bindings_load("selftest_bind.json").keyboard1.jump, [ord("J")]);
    selftest_eq("controles: sin archivo = por defecto", bindings_load("no_existe.json").keyboard1.jump, [vk_space]);
    file_delete("selftest_bind.json");
}
function test_controls_capture_assigns() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_controls());
    var _s = ui_menu_top(_m);
    _s.capture = { profile: "keyboard1", action: "jump", age: 2, t: current_time };
    controls_capture_resolve(_m, _s, ord("J"));
    selftest_eq("captura sin conflicto: asigna", global.bindings.keyboard1.jump, [ord("J")]);
    selftest_eq("captura: termina", _s.capture, undefined);
}
function test_controls_capture_conflict_dialog() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_controls());
    var _s = ui_menu_top(_m);
    _s.capture = { profile: "keyboard1", action: "jump", age: 2, t: current_time };
    controls_capture_resolve(_m, _s, ord("V"));
    selftest_eq("captura con conflicto: pregunta", ui_menu_top(_m)[$ "id"], "bind_conflict");
    selftest_eq("y todavía no cambia nada", global.bindings.keyboard1.jump, [vk_space]);
}

function test_bindings_same_code_moves_front() {
    bindings_assign("gamepad", "fire", gp_shoulderr);
    selftest_eq("misma tecla de la acción: pasa adelante, sin repetirse", global.bindings.gamepad.fire, [gp_shoulderr, gp_shoulderrb]);
}
function test_bindings_swap_shared_start_refused() {
    // Start de Teclado 1 = Espacio con Intercambiar dejaría Enter en Saltar (choca con el Start de Teclado 2): no se ofrece.
    selftest_eq("intercambiar Start compartido: no", bindings_try("keyboard1", "start", vk_space, "swap"), undefined);
    selftest_eq("reemplazar sí", bindings_try("keyboard1", "start", vk_space, "replace") != undefined, true);
}
function test_bindings_valid_after_any_choice() {
    var _ok = true;
    var _codes = [vk_space, vk_enter, ord("V"), vk_numpad0, vk_left];
    var _acts = bindings_actions("keyboard1");
    for (var i = 0; i < array_length(_acts); i++) for (var j = 0; j < array_length(_codes); j++) {
        global.bindings = bindings_defaults();
        if (bindings_assign("keyboard1", _acts[i], _codes[j], "swap") && !bindings_valid(global.bindings)) _ok = false;
        global.bindings = bindings_defaults();
        if (bindings_assign("keyboard1", _acts[i], _codes[j], "replace") && !bindings_valid(global.bindings)) _ok = false;
    }
    selftest_eq("cualquier asignación deja los controles válidos (y no se cuelga)", _ok, true);
}
function test_bindings_restore_other_keyboard() {
    bindings_assign("keyboard1", "jump", vk_numpad0, "swap");   // Teclado 2 queda con Espacio para saltar
    bindings_restore("keyboard1");
    selftest_eq("restaurar no deja teclas repetidas con el otro teclado", bindings_valid(global.bindings), true);
}
function test_bindings_capture_reserved() {
    selftest_eq("captura: Retroceso es fija", bindings_capture_accepts("keyboard1", vk_backspace), false);
    selftest_eq("captura: Start del mando es fijo", bindings_capture_accepts("gamepad", gp_start), false);
    selftest_eq("captura: una letra sí", bindings_capture_accepts("keyboard1", ord("J")), true);
}
function test_bindings_pad_start_fixed() {
    selftest_eq("mando: Start no se reasigna (abre la pausa)", array_contains(bindings_actions("gamepad"), "start"), false);
}
function test_bindings_load_invalid() {
    selftest_write_text("selftest_badbind.json", "{ \"version\": 1, \"bindings\": { \"keyboard1\": { \"start\": [] } } }");
    selftest_eq("controles rotos en el archivo = por defecto", bindings_load("selftest_badbind.json").keyboard1.start, [vk_enter]);
    file_delete("selftest_badbind.json");
}

// =============================================================================
// EDITOR DE BOTONES TÁCTILES (M7)
// =============================================================================

function test_touch_roundtrip() {
    var _base = touch_layout_compute(undefined);
    var _norm = touch_norm_from(_base);
    var _again = touch_layout_compute(_norm);
    var _ok = abs(_again.dpad_x - _base.dpad_x) < 1 && abs(_again.btn[TOUCH_BTN.FIRE].y - _base.btn[TOUCH_BTN.FIRE].y) < 1
              && abs(_again.btn[TOUCH_BTN.JUMP].r - _base.btn[TOUCH_BTN.JUMP].r) < 1;
    selftest_eq("táctil: px → relativo → px da lo mismo", _ok, true);
}
function test_touch_mirror() {
    var _n = touch_norm_from(touch_layout_compute(undefined));
    var _x = _n.items.jump.x;
    var _m = touch_mirror(_n);
    selftest_eq("táctil: espejo (zurdo)", round(_m.items.jump.x * 1000), round((1 - _x) * 1000));
}
function test_touch_overlaps() {
    var _n = touch_norm_from(touch_layout_compute(undefined));
    selftest_eq("táctil: por defecto nada encimado", array_length(touch_overlaps(touch_layout_compute(_n))), 0);
    _n.items.fire.x = _n.items.jump.x;
    _n.items.fire.y = _n.items.jump.y;
    selftest_eq("táctil: Disparar sobre Saltar se marca", array_contains(touch_overlaps(touch_layout_compute(_n)), "fire"), true);
}
function test_touch_persist() {
    var _n = touch_norm_from(touch_layout_compute(undefined));
    _n.alpha = 0.7;
    _n.items.jump.x = 0.5;
    global.touch_layout = _n;
    settings_save("selftest_touch.json");
    var _l = touch_layout_load("selftest_touch.json");
    selftest_eq("táctil: se guarda y se carga", [_l.alpha, _l.items.jump.x], [0.7, 0.5]);
    selftest_eq("táctil: sin archivo = el de siempre", touch_layout_load("no_existe.json"), undefined);
    file_delete("selftest_touch.json");
}
function test_touch_alpha() {
    selftest_eq("táctil: transparencia por defecto", touch_alpha(false), TOUCH_ALPHA);
    var _n = touch_norm_from(touch_layout_compute(undefined));
    _n.alpha = 0.7;
    global.touch_layout = _n;
    selftest_eq("táctil: transparencia elegida", touch_alpha(false), 0.7);
}
function test_touch_size_clamp() {
    var _n = touch_norm_from(touch_layout_compute(undefined));
    touch_resize(_n, "jump", 10);
    selftest_eq("táctil: tamaño con tope arriba", _n.items.jump.s, TOUCH_EDIT_SIZE_MAX);
    touch_resize(_n, "jump", -10);
    selftest_eq("táctil: tamaño con tope abajo", _n.items.jump.s, TOUCH_EDIT_SIZE_MIN);
}
function test_touch_default_when_none() {
    var _base = touch_layout_compute(undefined);
    var _live = touch_layout();
    selftest_eq("táctil: sin layout guardado se usa el de siempre", abs(_live.btn[TOUCH_BTN.GRAB].x - _base.btn[TOUCH_BTN.GRAB].x) < 1, true);
}

function test_pause_tap_close_only_root() {
    var _m = ui_menu_create();
    ui_menu_push(_m, pause_screen("local"));
    var _p = { menu: _m };
    selftest_eq("⏸ cierra la pausa en su pantalla", pause_tap_close_allowed(_p), true);
    ui_menu_push(_m, menu_screen_touch_editor());
    selftest_eq("⏸ no cierra la pausa con un submenú abierto (editor)", pause_tap_close_allowed(_p), false);
}
function test_touch_clamp_inside() {
    var _c = touch_clamp_center(0, 500, 80, [0, 0, 1600, 900]);
    selftest_eq("arrastrar: el botón entero queda en pantalla", _c, [80, 500]);
    var _c2 = touch_clamp_center(1590, 890, 80, [0, 0, 1600, 900]);
    selftest_eq("arrastrar: también abajo a la derecha", _c2, [1520, 820]);
}
function test_touch_min_size_default() {
    var _l = touch_layout_compute(undefined);
    var _ok = _l.dpad_r >= touch_min_radius() - 0.01;
    for (var i = 0; i < TOUCH_BTN.COUNT; i++) if (_l.btn[i].r < touch_min_radius() - 0.01) _ok = false;
    selftest_eq("10 mm también en el layout de siempre", _ok, true);
}
function test_touch_overlap_reserved() {
    var _n = touch_norm_from(touch_layout_compute(undefined));
    _n.items.jump.x = 0.5;
    _n.items.jump.y = 0;   // arriba al centro: donde están START y el ⏸
    selftest_eq("encimado con START / ⏸ se marca", array_contains(touch_overlaps(touch_layout_compute(_n)), "jump"), true);
}

function test_lobby_corner_click_opens() {
    var _old = global.settings.touch_controls;
    global.settings.touch_controls = true;   // menú del celular (lobby)
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_main());
    var _s = ui_menu_top(_m);
    var _vis = ui_menu_visible(_s);
    var _r = ui_menu_rects(_m, _s);
    var _k = -1;
    for (var i = 0; i < array_length(_vis); i++) if (_s.items[_vis[i]].label == "menu.options") _k = i;
    var _x = (_r[_k][0] + _r[_k][2]) / 2, _y = (_r[_k][1] + _r[_k][3]) / 2;
    ui_menu_step(_m, selftest_nav({ ptr_x: _x, ptr_y: _y, ptr_pressed: true, ptr_held: true, ptr_moved: true }));
    ui_menu_step(_m, selftest_nav({ ptr_x: _x, ptr_y: _y, ptr_released: true }));
    selftest_eq("lobby: tocar ⚙ abre Opciones", ui_menu_top(_m)[$ "id"], "options");
    global.settings.touch_controls = _old;
}

// =============================================================================
// HUMO CON PANTALLA (solo para el script de Claude): RR_SMOKE_SCREEN abre una pantalla sin tocar el teclado,
// para sacarle una captura a la ventana del juego. "credits" = créditos; "touch" = con botones táctiles;
// "pause" = la casa con la pausa abierta.
// =============================================================================
/// @desc RR_SMOKE_SAME_NAME=1: todos los jugadores se llaman "BRYAN" (como dos equipos LAN con el mismo nombre).
function selftest_smoke_same_names() {
    if (environment_get_variable("RR_SMOKE_SAME_NAME") != "1") return;
    var _pj = global.match.players_joined;
    for (var i = 0; i < array_length(_pj); i++) _pj[i].name = "BRYAN";
}
function selftest_smoke_screen(_m) {
    if (!selftest_smoke()) return;
    if (environment_get_variable("RR_SMOKE_PHONE") == "1") {   // cualquier pantalla como en un celular 20:9 (táctil)
        global.smoke_mobile = true; global.smoke_dpi = 292;   // POCO M8 Pro real: 1280 px de alto a 520 dpi = 62,5 mm; en 720 px eso es 292 dpi
        global.settings.touch_controls = true;
        call_later(3, time_source_units_frames, function() { window_set_size(1600, 720); global.settings.touch_controls = true; });
        call_later(30, time_source_units_frames, function() { show_debug_message("SMOKE PHONE gui " + string(display_get_gui_height()) + " font_h " + string(global.ui_font_h) + " dpi " + string(ui_dpi()) + " escala " + string(ui_scale()) + " fila " + string(ui_menu_row_h()) + " toque " + string(ui_touch_min_px())); });
    }
    switch (environment_get_variable("RR_SMOKE_SCREEN")) {
        case "credits": ui_menu_push(_m, menu_screen_credits()); break;
        case "browse": ui_menu_push(_m, menu_screen_browse()); global.net.status = "Buscando partidas en la red..."; break;
        case "options": ui_menu_push(_m, menu_screen_options()); break;
        case "controls": ui_menu_push(_m, menu_screen_controls()); break;
        case "click_options": case "click_credits":   // el menú real "toca" ⚙ / ★ (sin mouse): ¿abre?
            global.settings.touch_controls = (environment_get_variable("RR_SMOKE_PC") != "1");
            global.smoke_click = (environment_get_variable("RR_SMOKE_SCREEN") == "click_options") ? "menu.options" : "menu.credits";
            call_later(30, time_source_units_frames, function() { with (obj_menu_controller) selftest_smoke_click(menu, global.smoke_click, true); });
            call_later(31, time_source_units_frames, function() { with (obj_menu_controller) selftest_smoke_click(menu, global.smoke_click, false); });
            break;
        case "touch_editor": global.settings.touch_controls = true; ui_menu_push(_m, menu_screen_touch_editor()); break;
        case "controls_capture":   // esperando una tecla (sin teclas simuladas: la captura se cancela sola a los 5 s)
            ui_menu_push(_m, menu_screen_controls());
            ui_menu_top(_m).capture = { profile: "keyboard1", action: "jump", age: 2, t: current_time + 60000 };
            break;
        case "pause_controls":
            room_goto(rm_lobby);
            call_later(60, time_source_units_frames, function() {
                with (obj_game_manager) pause_open(["keyboard", 0]);
                pause_push_osd(global.pause.menu, menu_screen_controls());
            });
            break;
        case "round":   // la cuenta 3, 2, 1, ¡YA! de una ronda (se repite cada 2 s para capturarla)
            debug_sc_fill_players(true);
            selftest_smoke_same_names();
            match_start_from_lobby();
            time_source_start(time_source_create(time_source_global, 120, time_source_units_frames, function() {
                if (global.match.state == MATCH_STATE.PLAYING) {
                    global.match.state = MATCH_STATE.COUNTDOWN;
                    global.match.timer = ROUND_COUNT_STEPS * ROUND_COUNT_STEP_FRAMES;
                }
            }, [], -1));
            break;
        case "round_win":   // el cartel del ganador de la ronda (J1; con RR_SMOKE_DRAW=1, empate) y queda ahí
            debug_sc_fill_players(true);
            selftest_smoke_same_names();
            match_start_from_lobby();
            call_later(100, time_source_units_frames, function() {
                global.match.state = MATCH_STATE.ROUND_OVER;
                global.match.winner = (environment_get_variable("RR_SMOKE_DRAW") == "1") ? -1
                                    : ((environment_get_variable("RR_SMOKE_SAME_NAME") == "1") ? 1 : 0);   // gana "BRYAN (2)"
                global.match.timer = 100000;
            });
            break;
        case "lobby":   // la casa (para ver el juego con el "Marco de tele")
            room_goto(rm_lobby);
            break;
        case "pause_options":   // Opciones dentro de la pausa (menú de la tele a la izquierda)
            room_goto(rm_lobby);
            call_later(60, time_source_units_frames, function() {
                with (obj_game_manager) pause_open(["keyboard", 0]);
                pause_push_osd(global.pause.menu, menu_screen_options());
            });
            break;
        case "options_touch": global.settings.touch_controls = true; ui_menu_push(_m, menu_screen_options()); break;
        case "touch": global.settings.touch_controls = true; break;   // el menú como en el celular (como F9)
        case "phone":   // como un celular acostado: táctil y ventana 20:9
            global.settings.touch_controls = true;
            call_later(2, time_source_units_frames, function() { window_set_size(1600, 720); });
            break;
        case "pause":
            room_goto(rm_lobby);
            call_later(60, time_source_units_frames, function() { with (obj_game_manager) pause_open(["keyboard", 0]); });
            break;
        case "keyboard": case "keyboard_touch":   // teclado en pantalla con un nombre y un error de ejemplo
            if (environment_get_variable("RR_SMOKE_SCREEN") == "keyboard_touch") global.settings.touch_controls = true;
            ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: "TACHO VELOZ",
                on_ok: function(_menu, _name) { ui_menu_pop(_menu); return ""; }, on_cancel: function(_menu) { ui_menu_pop(_menu); } }));
            ui_menu_top(_m).error = "profile.err_taken";
            break;
        case "profile0": case "profile1": case "profile2": case "profile3":   // la ficha con un perfil de ejemplo
            selftest_demo_profiles();
            ui_menu_push(_m, menu_screen_profile());
            ui_menu_top(_m).on_tab(_m, real(string_char_at(environment_get_variable("RR_SMOKE_SCREEN"), 8)));
            break;
        case "main_profile": case "phone_profile":   // el menú principal con el perfil de ejemplo
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);   // sin la "primera vez" (ya hay perfiles)
            global.settings.touch_controls = false;   // PC (sin guardar: solo para la captura)
            if (environment_get_variable("RR_SMOKE_SCREEN") == "phone_profile") {
                global.settings.touch_controls = true;
                call_later(2, time_source_units_frames, function() { window_set_size(1600, 720); });
            }
            break;
        case "first_time_click":   // la primera vez: "toca" la A y después OK por el motor (como el mouse), y lo cuenta en Output
            global.profiles_file = SELFTEST_PROFILES_FILE;
            global.profiles = profiles_defaults();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            menu_main_first_time(_m);
            show_debug_message("DBG valor inicial '" + ui_menu_top(_m).value + "'");
            call_later(30, time_source_units_frames, function() { with (obj_menu_controller) selftest_smoke_click(menu, "A", true); });
            call_later(31, time_source_units_frames, function() { with (obj_menu_controller) { selftest_smoke_click(menu, "A", false); show_debug_message("DBG después de A '" + string(ui_menu_top(menu)[$ "value"]) + "' arriba " + string(ui_menu_top(menu)[$ "id"])); } });
            call_later(40, time_source_units_frames, function() { with (obj_menu_controller) selftest_smoke_click(menu, "keyboard.ok", true); });
            call_later(41, time_source_units_frames, function() { with (obj_menu_controller) { selftest_smoke_click(menu, "keyboard.ok", false); show_debug_message("DBG después de OK arriba " + string(ui_menu_top(menu)[$ "id"]) + " perfiles " + string(profiles_count())); } });
            break;
        case "profile_tab": {   // la ficha en la pestaña RR_SMOKE_TAB (0 resumen, 1 estadísticas, 2 logros, 3 gorros)
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            ui_menu_push(_m, menu_screen_profile());
            var _ps = ui_menu_top(_m);
            _ps.tab = real(environment_get_variable("RR_SMOKE_TAB"));
            _ps.built = "";
            _ps.refresh(_ps);
            break;
        }
        case "profile_click":   // la ficha: "toca" Cambiar perfil y después VICTOR por el motor (como el mouse)
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            ui_menu_push(_m, menu_screen_profile());
            call_later(240, time_source_units_frames, function() { with (obj_menu_controller) selftest_smoke_click(menu, "profile.change", true); });
            call_later(241, time_source_units_frames, function() { with (obj_menu_controller) selftest_smoke_click(menu, "profile.change", false); });
            call_later(250, time_source_units_frames, function() { with (obj_menu_controller) selftest_smoke_click(menu, "VICTOR", true); });
            call_later(251, time_source_units_frames, function() { with (obj_menu_controller) { selftest_smoke_click(menu, "VICTOR", false);
                show_debug_message("SMOKE activo " + profile_get(global.profiles.active).name + " arriba " + string(ui_menu_top(menu)[$ "id"])); } });
            break;
        case "profile_none":   // la ficha sin perfil (se borró el último), en el archivo de prueba
            global.profiles_file = SELFTEST_PROFILES_FILE;
            global.profiles = profiles_defaults();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            ui_menu_push(_m, menu_screen_profile());
            menu_profile_notice(_m, text("profile.deleted"));
            ui_menu_top(_m).notice_until = current_time + 60000;
            break;
        case "first_time":   // como la primera vez: sin perfiles (en el archivo de prueba)
            global.profiles_file = SELFTEST_PROFILES_FILE;
            global.profiles = profiles_defaults();
            menu_main_first_time(_m);
            break;
        case "house_pick":   // la casa: Teclado 1 entra con el perfil activo, Teclado 2 elige sobre su cabeza
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            room_goto(rm_lobby);
            call_later(20, time_source_units_frames, function() {
                var _devs = [["keyboard", 0], ["keyboard2", 0]];
                for (var i = 0; i < 2; i++) {
                    if (!lobby_add_player(_devs[i][0], _devs[i][1])) continue;
                    var _pi = array_length(global.match.players_joined) - 1;
                    with (obj_lobby_controller) lobby_tube_enqueue(_pi);
                    house_pick_on_join(_devs[i]);
                }
            });
            break;
        case "show_intro":   // el show de presentación (los presentadores hablan: ¿se lee la frase?)
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            var _items = debug_shortcuts_items();
            for (var i = 0; i < array_length(_items); i++) if (_items[i].label == "Show de presentación") debug_sc_run(_items[i]);
            break;
        case "podium_paper":   // el podio: foto, La Gaceta y la votación (como si el host apretara START)
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            var _items = debug_shortcuts_items();
            for (var i = 0; i < array_length(_items); i++) if (_items[i].label == "Podio") debug_sc_run(_items[i]);
            call_later(150, time_source_units_frames, function() {
                with (obj_podium_controller) { phase = PODIUM_PHASE.PHOTO; flash = GACETA_FLASH_FRAMES; }
            });
            break;
        case "podium_off":   // la tele del podio que se apaga (se repite cada 1,5 s para capturarla)
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            var _items = debug_shortcuts_items();
            for (var i = 0; i < array_length(_items); i++) if (_items[i].label == "Podio") debug_sc_run(_items[i]);
            time_source_start(time_source_create(time_source_global, 90, time_source_units_frames, function() {
                screen_turn_off();
            }, [], -1));
            break;
        case "podium_rewards":   // el podio con la boleta (perfiles de ejemplo, atajo "Podio")
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            var _items = debug_shortcuts_items();
            for (var i = 0; i < array_length(_items); i++) if (_items[i].label == "Podio") debug_sc_run(_items[i]);
            break;
        case "shop_menu":   // la teletienda desde el menú (perfil de ejemplo con monedas)
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            ui_menu_push(_m, menu_screen_shop());
            shop_current_turn().armed = 1;   // como si hubiera apretado una vez: "¿Comprar?"
            break;
        case "shop_after":   // la teletienda después de la partida: dos jugadores con perfil, por turnos
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            lobby_add_player("keyboard", 0);
            lobby_add_player("keyboard2", 0);
            lobby_set_profile(0, profile_player_info(profile_get(global.profiles.active)));
            lobby_set_profile(1, profile_player_info(global.profiles.list[1]));
            shop_open(true, undefined);
            shop_current_turn().msg = text("shop.bought", { gorro: hat_get_name(hat_index_of("chef")) });
            break;
        case "shop_house":   // la casa después de la partida: dos jugadores comprando (estática y "Comprando...")
            selftest_demo_profiles();
            while (array_length(_m.stack) > 1) ui_menu_pop(_m);
            room_goto(rm_lobby);
            call_later(20, time_source_units_frames, function() {
                var _devs = [[touch_enabled() ? "touch" : "keyboard", 0], ["keyboard2", 0]];   // celular: el táctil compra
                for (var i = 0; i < 2; i++) {
                    if (!lobby_add_player(_devs[i][0], _devs[i][1])) continue;
                    with (obj_lobby_controller) lobby_tube_enqueue(i);
                }
                lobby_set_profile(0, profile_player_info(profile_get(global.profiles.active)));
                lobby_set_profile(1, profile_player_info(global.profiles.list[1]));
                shop_open(true, undefined);
                if (environment_get_variable("RR_SMOKE_SHOP") == "buy") {   // festejo de compra (sin tocar el perfil)
                    call_later(60, time_source_units_frames, function() { array_push(global.shop.fx, { slot: 0, t: 0 }); });
                }
            });
            break;
        case "hats":   // la casa con los 18 gorros cayendo en fila (para ver el arte)
            room_goto(rm_lobby);
            call_later(30, time_source_units_frames, function() {
                for (var i = 1; i < hat_count(); i++) equip_spawn(hat_spec(i), 120 + i * 40, 120);
            });
            break;
        case "map":   // una ronda en un mapa (tachos de los spawners)
            debug_sc_run(debug_shortcuts_items()[2]);
            break;
        case "pause_osd":   // la pausa con "Opciones" abierto (menú de la tele)
            room_goto(rm_lobby);
            call_later(60, time_source_units_frames, function() {
                with (obj_game_manager) pause_open(["keyboard", 0]);
                pause_push_osd(global.pause.menu, menu_screen_options());
            });
            break;
    }
}

/// @desc Humo: aprieta (_down) o suelta el ítem _label del menú _m en su posición real, por el motor de siempre.
function selftest_smoke_click(_m, _label, _down) {
    var _s = ui_menu_top(_m);
    var _vis = ui_menu_visible(_s), _r = ui_menu_rects(_m, _s);
    for (var i = 0; i < array_length(_vis); i++) {
        if (_s.items[_vis[i]].label != _label) continue;
        var _x = (_r[i][0] + _r[i][2]) / 2, _y = (_r[i][1] + _r[i][3]) / 2;
        show_debug_message("SMOKE CLICK " + _label + (_down ? " apretar " : " soltar ") + string(_x) + "," + string(_y));
        ui_menu_step(_m, selftest_nav(_down ? { ptr_x: _x, ptr_y: _y, ptr_pressed: true, ptr_held: true, ptr_moved: true }
                                            : { ptr_x: _x, ptr_y: _y, ptr_released: true }));
        show_debug_message("SMOKE TOP " + string(ui_menu_top(_m)[$ "id"]));
    }
}

// =============================================================================
// PERFILES (scr_profiles)
// =============================================================================

#macro SELFTEST_PROFILES_FILE "selftest_profiles.json"

/// @desc Borra el archivo de perfiles de las pruebas y sus copias (.tmp y .bak).
function selftest_delete_profiles_files() {
    file_delete(SELFTEST_PROFILES_FILE);
    file_delete(SELFTEST_PROFILES_FILE + ".tmp");
    file_delete(SELFTEST_PROFILES_FILE + ".bak");
}

function test_profile_new_defaults() {
    var _p = profile_new(1, "BRYAN");
    selftest_eq("perfil nuevo: 0 monedas", _p.coins, 0);
    selftest_eq("perfil nuevo: gorros iniciales", _p.hats, ["gorra", "lana"]);
    selftest_eq("perfil nuevo: sin título", _p.title, "");
    selftest_eq("perfil nuevo: estadísticas en 0", _p.stats.kills, 0);
}
function test_profile_name_clean() {
    selftest_eq("nombre: mayúsculas y bordes", profile_name_clean("  bryan  "), "BRYAN");
    selftest_eq("nombre: tildes y eñe", profile_name_clean("josé ñu"), "JOSÉ ÑU");
    selftest_eq("nombre: sin caracteres raros", profile_name_clean("a@b#c"), "ABC");
    selftest_eq("nombre: espacios repetidos", profile_name_clean("TACHO  VELOZ"), "TACHO VELOZ");
    selftest_eq("nombre: máximo 12", profile_name_clean("ABCDEFGHIJKLMNO"), "ABCDEFGHIJKL");
    selftest_eq("nombre: solo espacios = vacío", profile_name_clean("   "), "");
}
function test_profile_create_unique() {
    selftest_check("crear perfil", profile_create("Bryan") >= 1);
    selftest_eq("no repite nombre (sin importar mayúsculas)", profile_create("BRYAN"), -1);
    selftest_eq("no acepta nombre vacío", profile_create("  "), -1);
}
function test_profile_max() {
    for (var i = 0; i < PROFILE_MAX; i++) profile_create("P" + string(i));
    selftest_eq("máximo de perfiles", profile_create("OTRO"), -1);
    selftest_eq("cuenta de perfiles", profiles_count(), PROFILE_MAX);
}
function test_profile_ids_not_reused() {
    var _a = profile_create("A");
    var _b = profile_create("B");
    profile_delete(_b);
    selftest_eq("los ids no se reusan", profile_create("C"), _b + 1);
    selftest_eq("primer id", _a, 1);
}
function test_profile_first_is_active() {
    var _a = profile_create("A");
    profile_create("B");
    selftest_eq("el primero queda activo", global.profiles.active, _a);
}
function test_profile_delete_rules() {
    var _a = profile_create("A");
    var _b = profile_create("B");
    selftest_eq("borrar el activo", profile_delete(_a), true);
    selftest_eq("el activo pasa al otro", global.profiles.active, _b);
    selftest_eq("borrar uno que no existe", profile_delete(99), false);
    selftest_eq("el último también se borra", profile_delete(_b), true);
    selftest_eq("sin perfiles: ninguno activo", [profiles_count(), global.profiles.active], [0, -1]);
}
function test_profile_rename() {
    var _a = profile_create("A");
    profile_create("B");
    selftest_eq("renombrar a un nombre ocupado", profile_rename(_a, "b"), false);
    selftest_eq("renombrar a su mismo nombre", profile_rename(_a, "a"), true);
    selftest_eq("renombrar a uno libre", profile_rename(_a, "zorro") && profile_get(_a).name == "ZORRO", true);
}
function test_profiles_roundtrip() {
    var _id = profile_create("BRYAN");
    var _p = profile_get(_id);
    _p.coins = 340;
    array_push(_p.hats, "cono");
    _p.stats.killed_by.VICTOR = 12;
    profile_changed();
    var _l = profiles_load();
    var _q = _l.list[0];
    selftest_eq("perfiles: guardar y cargar monedas", _q.coins, 340);
    selftest_eq("perfiles: guardar y cargar gorros", _q.hats, ["gorra", "lana", "cono"]);
    selftest_eq("perfiles: guardar y cargar peor enemigo", _q.stats.killed_by[$ "VICTOR"], 12);
    selftest_eq("perfiles: guardar y cargar activo y next_id", [_l.active, _l.next_id], [_id, _id + 1]);
}
function test_profiles_missing_file() {
    var _l = profiles_load("no_existe_perfiles.json");
    selftest_eq("perfiles: sin archivo = vacío", [array_length(_l.list), _l.active], [0, -1]);
}
function test_profiles_corrupt_uses_bak() {
    var _id = profile_create("BRYAN");
    profile_get(_id).coins = 10;
    profile_changed();
    profile_get(_id).coins = 20;
    profile_changed();   // ahora el .bak tiene 10
    selftest_write_text(global.profiles_file, "{ roto");
    selftest_eq("perfiles: archivo roto → se usa el .bak", profiles_load().list[0].coins, 10);
    file_delete(global.profiles_file);
    selftest_eq("perfiles: archivo ausente → se usa el .bak", profiles_load().list[0].coins, 10);
}
function test_profiles_no_tmp_left() {
    profile_create("BRYAN");
    profiles_save();
    selftest_eq("perfiles: no queda el .tmp", file_exists(global.profiles_file + ".tmp"), false);
    selftest_eq("perfiles: existe el archivo", file_exists(global.profiles_file), true);
}
function test_profiles_sanitize() {
    selftest_write_text(global.profiles_file, json_stringify({
        version: 1, next_id: 1, active: 99,
        list: [
            { id: 1, name: "un nombre larguisimo", coins: -5, trophies: "x", hack: 1, hats: ["gorra", "gorra", 3] },
            { name: "SIN ID" },
            { id: 2 },
            { id: 1, name: "OTRO MISMO ID" },
            { id: 3, name: "un nombre la" },
            { id: 4, name: "VICTOR", stats: { kills: -3, killed_by: { BRYAN: 2, MALO: "x" } } },
        ]
    }));
    var _l = profiles_load();
    var _p = _l.list[0];
    selftest_eq("limpieza: quedan los válidos sin repetir", array_length(_l.list), 2);
    selftest_eq("limpieza: nombre cortado", _p.name, "UN NOMBRE LA");
    selftest_eq("limpieza: monedas negativas → 0", _p.coins, 0);
    selftest_eq("limpieza: trofeos de otro tipo → 0", _p.trophies, 0);
    selftest_eq("limpieza: claves de más fuera", variable_struct_exists(_p, "hack"), false);
    selftest_eq("limpieza: gorros sin repetir y solo texto", _p.hats, ["gorra"]);
    selftest_eq("limpieza: activo inválido → el primero", _l.active, 1);
    selftest_eq("limpieza: next_id corregido", _l.next_id, 5);
    selftest_eq("limpieza: estadísticas negativas → 0", _l.list[1].stats.kills, 0);
    selftest_eq("limpieza: peor enemigo solo con números", _l.list[1].stats.killed_by, { BRYAN: 2 });
}
function test_profiles_other_version() {
    selftest_write_text(global.profiles_file, json_stringify({ version: 99, list: [{ id: 1, name: "BRYAN", coins: 50 }] }));
    selftest_eq("perfiles: otra versión se carga igual", profiles_load().list[0].coins, 50);
}
function test_profiles_load_uses_tmp() {
    // Corte entre "principal → .bak" y ".tmp → principal": el .tmp completo es lo más nuevo.
    selftest_write_text(global.profiles_file + ".tmp", json_stringify({ version: 1, list: [{ id: 1, name: "A", coins: 30 }] }));
    selftest_write_text(global.profiles_file + ".bak", json_stringify({ version: 1, list: [{ id: 1, name: "A", coins: 10 }] }));
    selftest_eq("perfiles: sin principal, el .tmp antes que el .bak", profiles_load().list[0].coins, 30);
}
function test_profiles_sanitize_refs() {
    selftest_write_text(global.profiles_file, json_stringify({ version: 1, list: [{
        id: 1, name: "A", hat: "corona", title: "pisoton", achievements: ["campeon"],
        shop: { stock: ["chef", 3, "cono"], sold: [true] } }] }));
    var _p = profiles_load().list[0];
    selftest_eq("limpieza: gorro puesto que no tiene → sin gorro", _p.hat, "");
    selftest_eq("limpieza: título de un logro que no tiene → ninguno", _p.title, "");
    selftest_eq("limpieza: surtido solo texto", _p.shop.stock, ["chef", "cono"]);
    selftest_eq("limpieza: vendidos del mismo largo", _p.shop.sold, [false, false]);
    selftest_write_text(global.profiles_file, json_stringify({ version: 1, active: "x", list: [{ id: 1, name: "A" }] }));
    selftest_eq("limpieza: activo de otro tipo → el primero", profiles_load().active, 1);
}
function test_profiles_huge_ids() {
    selftest_write_text(global.profiles_file, json_stringify({ version: 1, next_id: power(10, 17),
        list: [{ id: power(10, 12), name: "GIGANTE" }, { id: 2, name: "B" }] }));
    var _l = profiles_load();
    selftest_eq("limpieza: id gigante descartado", array_length(_l.list), 1);
    selftest_eq("limpieza: next_id gigante corregido", _l.next_id, 3);
}

// =============================================================================
// GORROS (scr_hats)
// =============================================================================

function test_hats_catalog() {
    selftest_eq("gorros: 18 + sin gorro", hat_count(), 19);
    var _ids = [];
    for (var i = 1; i < hat_count(); i++) if (!array_contains(_ids, hat_id(i))) array_push(_ids, hat_id(i));
    selftest_eq("gorros: IDs únicos", array_length(_ids), 18);
    selftest_eq("gorros: índice de lana", hat_index_of("lana"), 4);
    selftest_eq("gorros: sin gorro", [hat_index_of(""), hat_id(0)], [0, ""]);
    selftest_eq("gorros: ID desconocido", hat_index_of("no_existe"), -1);
    selftest_eq("gorros: precio legendario", hat_price(hat_index_of("mago")), HAT_PRICE_LEGENDARY);
    selftest_eq("gorros: precio común", hat_price(hat_index_of("cono")), HAT_PRICE_COMMON);
    selftest_eq("gorros: los de logro no se venden", hat_price(hat_index_of("corona_dorada")), 0);
    selftest_eq("gorros: a la venta", array_length(hats_with_source("shop")), 12);
    selftest_check("gorros: cada uno tiene nombre", text("hat." + hat_id(18)) != "hat." + hat_id(18));
}
function test_hats_owned_guest() {
    selftest_eq("gorros de un invitado = iniciales", hats_owned_by({ hat_index: 0 }), [0, 1, 4]);
}
function test_hats_owned_profile() {
    var _id = profile_create("BRYAN");
    array_push(profile_get(_id).hats, "cono");
    selftest_eq("gorros de un jugador con perfil", hats_owned_by({ hat_index: 0, profile_id: _id }), [0, 1, 4, 5]);
    selftest_eq("gorros que llegan por la red", hats_owned_by({ hat_index: 0, owned_hats: ["mago"] }), [0, 15]);
    selftest_eq("gorros: un remoto no usa perfiles de este equipo", hats_owned_by({ device_type: "net", hat_index: 0, profile_id: _id }), [0, 1, 4]);
}
function test_hat_cycle_owned() {
    var _own = [0, 1, 4];
    selftest_eq("ropero: siguiente", hat_cycle(_own, 0, 1), 1);
    selftest_eq("ropero: salta los que no tiene", hat_cycle(_own, 1, 1), 4);
    selftest_eq("ropero: vuelve al principio", hat_cycle(_own, 4, 1), 0);
    selftest_eq("ropero: hacia atrás", hat_cycle(_own, 0, -1), 4);
    selftest_eq("ropero: gorro que ya no tiene → el primero", hat_cycle(_own, 15, 1), 1);
}
function test_profiles_unknown_hat_dropped() {
    selftest_write_text(global.profiles_file, json_stringify({ version: 1, list: [{
        id: 1, name: "A", hats: ["gorra", "no_existe", "cono"], hat: "no_existe" }] }));
    var _p = profiles_load().list[0];
    selftest_eq("perfiles: gorros desconocidos fuera", _p.hats, ["gorra", "cono"]);
    selftest_eq("perfiles: gorro puesto desconocido → sin gorro", _p.hat, "");
}
function test_spawn_no_hats() {
    spawn_items_init(false);
    selftest_eq("piso: sin gorros", spawn_items_pick_random(SPAWN_GROUP.HAT), -1);
    selftest_check("piso: \"Gorro aleatorio\" no crea gorros", global.spawn_items[spawn_items_from_choice("Gorro aleatorio")].group != SPAWN_GROUP.HAT);
    spawn_items_init(true);
    selftest_check("piso: con depuración sí hay gorros", spawn_items_pick_random(SPAWN_GROUP.HAT) >= 0);
    spawn_items_init();
}

// =============================================================================
// TECLADO EN PANTALLA Y NOMBRES (P3)
// =============================================================================

function test_layout_grid() {
    var _r = ui_layout_grid([{}, {}, { span: 2 }, {}], [0, 0, 210, 0], 2, 20, 10);
    selftest_eq("grilla: primera celda", _r[0], [0, 0, 100, 20]);
    selftest_eq("grilla: segunda celda", _r[1], [110, 0, 210, 20]);
    selftest_eq("grilla: span 2 ocupa la fila", _r[2], [0, 30, 210, 50]);
    selftest_eq("grilla: sigue en la fila de abajo", _r[3], [0, 60, 100, 80]);
}
function test_keyboard_append() {
    selftest_eq("teclado: minúscula → mayúscula", keyboard_append("", "a"), "A");
    selftest_eq("teclado: eñe", keyboard_append("NI", "ñ"), "NIÑ");
    selftest_eq("teclado: espacio", keyboard_append("AB", " "), "AB ");
    selftest_eq("teclado: sin espacio doble", keyboard_append("AB ", " "), "AB ");
    selftest_eq("teclado: sin espacio al principio", keyboard_append("", " "), "");
    selftest_eq("teclado: caracter raro", keyboard_append("A", "@"), "A");
    selftest_eq("teclado: máximo", keyboard_append("ABCDEFGHIJKL", "M"), "ABCDEFGHIJKL");
}
function test_keyboard_backspace() {
    selftest_eq("teclado: borrar", keyboard_backspace("ABÑ"), "AB");
    selftest_eq("teclado: borrar vacío", keyboard_backspace(""), "");
}
function test_profile_name_error() {
    var _a = profile_create("BRYAN");
    selftest_eq("nombre: vacío", profile_name_error("  "), "profile.err_empty");
    selftest_eq("nombre: ocupado", profile_name_error("bryan"), "profile.err_taken");
    selftest_eq("nombre: el suyo al renombrar", profile_name_error("bryan", _a), "");
    selftest_eq("nombre: libre", profile_name_error("VICTOR"), "");
    for (var i = 0; i < PROFILE_MAX - 1; i++) profile_create("P" + string(i));
    selftest_eq("nombre: lleno al crear", profile_name_error("OTRO", -1, true), "profile.err_full");
    selftest_eq("nombre: lleno no importa al renombrar", profile_name_error("OTRO", _a), "");
}
function test_profile_random_name() {
    var _ok = true;
    for (var i = 0; i < 30; i++) {
        var _n = profile_random_name();
        if (_n == "" || string_length(_n) > PROFILE_NAME_MAX || profile_name_clean(_n) != _n || profile_name_error(_n) != "") _ok = false;
        if (profiles_count() < PROFILE_MAX - 1) profile_create(_n);
    }
    selftest_check("nombre al azar: válido, ≤ 12 y libre", _ok);
}
/// @desc Aprieta el botón de etiqueta _label de la pantalla de arriba (como si se confirmara).
function selftest_press_label(_m, _label) {
    var _s = ui_menu_top(_m);
    for (var i = 0; i < array_length(_s.items); i++) if (_s.items[i].label == _label) { _s.items[i].act(_m); return true; }
    return false;
}
function test_keyboard_screen() {
    global.selftest_kb = "";
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_soon("menu.title"));
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: "",
        on_ok: function(_menu, _name) { global.selftest_kb = _name; ui_menu_pop(_menu); return ""; },
        on_cancel: function(_menu) { ui_menu_pop(_menu); } }));
    selftest_press_label(_m, "A");
    selftest_press_label(_m, "B");
    selftest_eq("teclado: lo escrito", ui_menu_top(_m).value, "AB");
    selftest_press_label(_m, "keyboard.ok");
    selftest_eq("teclado: OK entrega el nombre", global.selftest_kb, "AB");
    selftest_eq("teclado: OK cierra", array_length(_m.stack), 1);

    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: "BRYAN",
        on_ok: function(_menu, _name) { return "profile.err_taken"; }, on_cancel: function(_menu) { ui_menu_pop(_menu); } }));
    selftest_press_label(_m, "keyboard.ok");
    selftest_eq("teclado: con error no se cierra", ui_menu_top(_m)[$ "error"], "profile.err_taken");
    selftest_press_label(_m, "keyboard.random");
    selftest_check("teclado: al azar escribe un nombre", ui_menu_top(_m).value != "BRYAN" && ui_menu_top(_m).value != "");
    selftest_eq("teclado: al azar borra el error", ui_menu_top(_m).error, "");
    selftest_press_label(_m, "keyboard.cancel");
    selftest_eq("teclado: cancelar cierra", array_length(_m.stack), 1);
}
function test_keyboard_grid_nav() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: "",
        on_ok: function(_menu, _name) { return ""; }, on_cancel: function(_menu) {} }));
    var _s = ui_menu_top(_m);
    _m.device = "gamepad";   // la grilla de letras solo aparece con mando
    ui_menu_step(_m, selftest_nav({ dy: 1 }));
    selftest_eq("teclado: abajo desde A → K", _s.items[_s.focus].label, "K");
    _s.focus = 9;   // J
    ui_menu_step(_m, selftest_nav({ dx: 1 }));
    selftest_eq("teclado: derecha desde J no se sale", _s.items[_s.focus].label, "J");
}
function test_keyboard_pad_only_and_hold() {
    var _m = ui_menu_create();
    _m.device = "keyboard";
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", on_ok: function(_menu, _name) { return ""; }, on_cancel: function(_menu) {} }));
    var _s = ui_menu_top(_m);
    ui_menu_step(_m, selftest_nav({}));
    selftest_check("teclado: sin mando no hay grilla de letras", !array_contains(selftest_visible_labels(_m), "A"));
    _m.device = "gamepad";
    ui_menu_step(_m, selftest_nav({}));
    selftest_check("teclado: con mando aparece la grilla", array_contains(selftest_visible_labels(_m), "A"));
    _s.value = "ABCDE";
    for (var i = 0; i < array_length(_s.items); i++) if (_s.items[i].label == "keyboard.delete") _s.focus = i;
    _m.hold_t = 0; _m.hold_next = 0;   // ya mantenido un rato
    ui_menu_step(_m, selftest_nav({ confirm_held: true }));
    ui_menu_step(_m, selftest_nav({ confirm_held: true }));   // espera UI_HOLD_REPEAT_MS: borra una sola vez
    selftest_eq("teclado: mantener Borrar sigue borrando", _s.value, "ABCD");
}
function test_keyboard_nav_filter() {
    var _n = keyboard_nav_filter(selftest_nav({ dy: 1, dx: -1, tab: 1, confirm: true }), true, false);
    selftest_eq("teclado: letras apretadas no navegan", [_n.dx, _n.dy, _n.tab, _n.confirm], [0, 0, 0, false]);
    _n = keyboard_nav_filter(selftest_nav({ dy: 1 }), true, true);
    selftest_eq("teclado: con flechas sí navega", _n.dy, 1);
    _n = keyboard_nav_filter(selftest_nav({ dy: 1, confirm: true }), false, false);
    selftest_eq("teclado: sin letras, nada cambia", [_n.dy, _n.confirm], [1, true]);
}
function test_keyboard_physical_ok() {
    selftest_eq("teclado físico: sin dueño en PC", keyboard_physical_ok(undefined, false), true);
    selftest_eq("teclado físico: dueño teclado", keyboard_physical_ok(["keyboard", 0], false), true);
    selftest_eq("teclado físico: dueño mando", keyboard_physical_ok(["gamepad", 0], false), false);
    selftest_eq("teclado físico: dueño teclado 2", keyboard_physical_ok(["keyboard2", 0], false), false);
    selftest_eq("teclado físico: dueño dedo", keyboard_physical_ok(["touch", 0], false), false);
    selftest_eq("teclado físico: en el celular no", keyboard_physical_ok(undefined, true), false);
}
function test_layout_grid_fit() {
    var _items = [{}, {}, {}, {}];   // 2 filas de 2
    var _r = ui_layout_grid_fit(_items, [0, 0, 210, 0], 2, 100, 0.5, 130, 20);
    selftest_check("grilla: se achica para entrar", _r[3][3] <= 130);
    _r = ui_layout_grid_fit(_items, [0, 0, 210, 0], 2, 100, 0.5, 130, 80);
    selftest_check("grilla: con piso propio, entrar manda sobre el mínimo tocable", _r[3][3] <= 130);
}
function test_profile_random_avoid() {
    var _ok = true;
    for (var i = 0; i < 20; i++) if (profile_random_name(-1, "TACHO VELOZ") == "TACHO VELOZ") _ok = false;
    selftest_check("nombre al azar: distinto del que se ve", _ok);
}
function test_keyboard_ok_undefined() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: "AB",
        on_ok: function(_menu, _name) { }, on_cancel: function(_menu) { } }));
    selftest_press_label(_m, "keyboard.ok");
    selftest_eq("teclado: on_ok sin respuesta = sin error", ui_menu_top(_m).error, "");
}

// =============================================================================
// MENÚ Y PANTALLA DE PERFIL (P4)
// =============================================================================

function test_achievements_catalog() {
    var _n = array_length(global.achievements);
    selftest_eq("logros: 10", _n, 10);
    var _ids = [], _hats_ok = true, _texts_ok = true;
    for (var i = 0; i < _n; i++) {
        var _a = global.achievements[i];
        if (!array_contains(_ids, _a.id)) array_push(_ids, _a.id);
        if (_a.hat != "" && hat_index_of(_a.hat) < 1) _hats_ok = false;
        if (text("ach." + _a.id + ".title") == "ach." + _a.id + ".title") _texts_ok = false;
    }
    selftest_eq("logros: IDs únicos", array_length(_ids), _n);
    selftest_check("logros: sus gorros existen", _hats_ok);
    selftest_check("logros: tienen textos", _texts_ok);
    selftest_eq("logros: buscar por ID", achievement_get("pisoton").goal, 25);
}
function test_profile_stat() {
    var _p = profile_new(1, "A");
    _p.stats.stomps = 12;
    _p.trophies = 3;
    selftest_eq("perfil: estadística", profile_stat(_p, "stomps"), 12);
    selftest_eq("perfil: trofeos", profile_stat(_p, "trophies"), 3);
    selftest_eq("perfil: cantidad de gorros", profile_stat(_p, "hats"), 2);
    selftest_eq("logro: progreso con tope", achievement_progress(_p, achievement_get("primera_sangre")), 0);
    _p.stats.kills = 7;
    selftest_eq("logro: progreso no pasa la meta", achievement_progress(_p, achievement_get("primera_sangre")), 1);
}
function test_profile_titles() {
    var _p = profile_new(1, "A");
    selftest_eq("títulos: sin logros, solo 'sin título'", profile_titles(_p), [""]);
    _p.achievements = ["pisoton", "torpe"];
    selftest_eq("títulos: en el orden de los logros", profile_titles(_p), ["", "pisoton", "torpe"]);
    selftest_eq("títulos: el siguiente", profile_title_cycle(_p, "", 1), "pisoton");
    selftest_eq("títulos: da la vuelta", profile_title_cycle(_p, "", -1), "torpe");
}
function test_profile_worst_enemy() {
    var _p = profile_new(1, "A");
    selftest_eq("peor enemigo: nadie", profile_worst_enemy(_p), "");
    _p.stats.killed_by = { VICTOR: 2, ABEL: 5 };
    selftest_eq("peor enemigo: el que más", profile_worst_enemy(_p), "ABEL");
}
/// @desc Etiquetas de los ítems VISIBLES de la pantalla de arriba (después de su refresh).
function selftest_visible_labels(_m) {
    var _s = ui_menu_top(_m);
    if (variable_struct_exists(_s, "refresh")) _s.refresh(_s);
    var _vis = ui_menu_visible(_s), _out = [];
    for (var i = 0; i < array_length(_vis); i++) array_push(_out, _s.items[_vis[i]].label);
    return _out;
}
/// @desc Un menú con la pantalla de Perfil arriba (encima de una pantalla cualquiera).
function selftest_profile_menu() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_soon("menu.title"));
    ui_menu_push(_m, menu_screen_profile());
    return _m;
}
function test_profile_screen_tabs() {
    profile_create("A");
    var _m = selftest_profile_menu();
    var _l = selftest_visible_labels(_m);
    selftest_check("perfil: resumen con sus acciones", array_contains(_l, "profile.change") && array_contains(_l, "profile.new")
        && array_contains(_l, "profile.rename") && array_contains(_l, "common.back"));
    selftest_check("perfil: Borrar también con un solo perfil", array_contains(_l, "profile.delete"));
    var _s = ui_menu_top(_m);
    _s.on_tab(_m, 1);
    selftest_eq("perfil: estadísticas = pestañas y volver", array_length(selftest_visible_labels(_m)), 2);
    _s.on_tab(_m, -2);
    selftest_eq("perfil: pestañas dan la vuelta", _s.tab, 3);
}
function test_profile_screen_new() {
    profile_create("A");
    var _m = selftest_profile_menu();
    selftest_press_label(_m, "profile.new");
    selftest_eq("perfil nuevo: abre el teclado", ui_menu_top(_m).id, "keyboard");
    selftest_eq("perfil nuevo: sin nombre al azar (solo con su botón)", ui_menu_top(_m).value, "");
    ui_menu_top(_m).value = "ZORRO";
    selftest_press_label(_m, "keyboard.ok");
    selftest_eq("perfil nuevo: vuelve a la ficha", ui_menu_top(_m).id, "profile");
    selftest_eq("perfil nuevo: queda activo", profile_get(global.profiles.active).name, "ZORRO");
    selftest_press_label(_m, "profile.new");
    ui_menu_top(_m).value = "zorro";
    selftest_press_label(_m, "keyboard.ok");
    selftest_eq("perfil nuevo: nombre repetido = error", ui_menu_top(_m).error, "profile.err_taken");
}
function test_profile_screen_rename() {
    var _a = profile_create("A");
    var _m = selftest_profile_menu();
    selftest_press_label(_m, "profile.rename");
    selftest_eq("renombrar: el teclado trae el nombre", ui_menu_top(_m).value, "A");
    ui_menu_top(_m).value = "ZORRO";
    selftest_press_label(_m, "keyboard.ok");
    selftest_eq("renombrar: cambia el nombre", profile_get(_a).name, "ZORRO");
    selftest_eq("renombrar: vuelve a la ficha", ui_menu_top(_m).id, "profile");
}
function test_profile_screen_delete() {
    var _a = profile_create("A");
    var _b = profile_create("B");
    var _m = selftest_profile_menu();
    selftest_press_label(_m, "profile.delete");
    selftest_eq("borrar: se fue el activo", profile_get(_a), undefined);
    selftest_eq("borrar: el activo pasa al otro", global.profiles.active, _b);
}
function test_profile_pick() {
    profile_create("A");
    var _b = profile_create("B");
    var _m = selftest_profile_menu();
    selftest_press_label(_m, "profile.change");
    selftest_eq("elegir perfil: abre la lista", ui_menu_top(_m).id, "profile_pick");
    selftest_press_label(_m, "B");
    selftest_eq("elegir perfil: cambia el activo", global.profiles.active, _b);
    selftest_eq("elegir perfil: vuelve a la ficha", ui_menu_top(_m).id, "profile");
}
function test_profile_title_button() {
    var _a = profile_create("A");
    profile_get(_a).achievements = ["torpe"];
    var _m = selftest_profile_menu();
    selftest_press_label(_m, "profile.title");
    selftest_eq("título: elegir el siguiente", profile_get(_a).title, "torpe");
    selftest_eq("título: se guarda", profiles_load().list[0].title, "torpe");
}
function test_menu_first_time() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_main());
    menu_main_first_time(_m);
    selftest_eq("primera vez: pide el nombre", ui_menu_top(_m).id, "keyboard");
    selftest_check("primera vez: con Cancelar (seguir sin perfil)", array_contains(selftest_visible_labels(_m), "keyboard.cancel"));
    selftest_eq("primera vez: arranca vacío", ui_menu_top(_m).value, "");
    selftest_press_label(_m, "keyboard.random");
    selftest_check("primera vez: Al azar pone un nombre", ui_menu_top(_m).value != "");
    selftest_press_label(_m, "keyboard.ok");
    selftest_eq("primera vez: crea el perfil", profiles_count(), 1);
    selftest_eq("primera vez: queda activo", global.profiles.active, global.profiles.list[0].id);
    selftest_eq("primera vez: vuelve al menú", ui_menu_top(_m).id, "main");
    menu_main_first_time(_m);
    selftest_eq("con perfil: no pide nada", ui_menu_top(_m).id, "main");
}
function test_menu_has_profile_button() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_main());
    selftest_press_label(_m, "menu.profile");
    selftest_eq("menú: Perfil abre la ficha", ui_menu_top(_m).id, "profile");
}

/// @desc Humo: perfiles de ejemplo en el archivo de prueba (nunca en el profiles.json real).
function selftest_demo_profiles() {
    global.profiles_file = SELFTEST_PROFILES_FILE;
    global.profiles = profiles_defaults();
    var _p = profile_get(profile_create("BRYAN"));
    _p.coins = 340; _p.trophies = 3; _p.color = 2;
    _p.hats = ["gorra", "lana", "cono", "vikingo", "mago", "corona_lata", "chef"];
    _p.hat = "vikingo";
    _p.achievements = ["primera_sangre", "campeon", "pisoton", "torpe"];
    _p.title = "pisoton";
    var _st = _p.stats;
    _st.matches = 14; _st.wins = 3; _st.round_wins = 31; _st.kills = 88; _st.deaths = 70; _st.stomps = 26; _st.crushes = 9;
    _st.multi_kills = 6; _st.ragdolls = 40; _st.fake_wins = 2; _st.falls = 51; _st.self_kills = 12; _st.coins_earned = 640;
    _st.killed_by = { VICTOR: 21, ABEL: 9 };
    profile_create("VICTOR");
    profile_set_active(_p.id);
    if (environment_get_variable("RR_SMOKE_LONG") == "1") {   // peor caso: nombre ancho de 12, números enormes
        _p.name = "WWWWWWWWWWWW"; _p.coins = 9999999; _p.trophies = 99999; _p.title = "leyenda";
    }
}
function test_menu_rects_fit_column() {
    var _mk = function(_fit) {
        var _items = [];
        repeat (7) array_push(_items, ui_button("common.on", function(_m) { }));
        return { title: "", layout: "column", style: "plate", items: _items, fit: _fit, focus: 0,
                 area: function() { var _r = ui_safe_rect(); var _y = _r[1] + (_r[3] - _r[1]) * 0.6; return [_r[0], _y, _r[0] + 200, _y]; } };
    };
    var _m = ui_menu_create();
    var _a = ui_menu_rects(_m, _mk(false)), _b = ui_menu_rects(_m, _mk(true));
    selftest_check("columna con fit: filas más bajas si no entran", (_b[0][3] - _b[0][1]) < (_a[0][3] - _a[0][1]));
}
function test_text_fit_scale() {
    selftest_eq("texto: entra sin achicar", text_fit_scale(100, 5, 10, 200, 100, 2), 2);
    selftest_eq("texto: se achica por el ancho", text_fit_scale(100, 1, 10, 150, 100, 2), 1.5);
    selftest_eq("texto: se achica por el alto", text_fit_scale(10, 10, 10, 500, 50, 2), 0.5);
}
function test_profile_pick_grid_touch() {
    var _old = global.settings.touch_controls;
    global.settings.touch_controls = true;
    selftest_eq("elegir perfil: grilla en táctil", ui_menu_layout(menu_screen_profile_pick()), "grid");
    global.settings.touch_controls = false;
    selftest_eq("elegir perfil: placas en PC", ui_menu_layout(menu_screen_profile_pick()), "plates");
    global.settings.touch_controls = _old;
}
function test_profile_tab_focus_reset() {
    profile_create("A");
    var _m = selftest_profile_menu();
    var _s = ui_menu_top(_m);
    _s.focus = 3;
    _s.on_tab(_m, 1);
    selftest_eq("pestaña nueva: foco en las pestañas", _s.focus, 0);
}
function test_profile_delete_focus() {
    profile_create("A");
    profile_create("B");
    var _m = selftest_profile_menu();
    var _s = ui_menu_top(_m);
    var _del = -1;
    for (var i = 0; i < array_length(_s.items); i++) if (_s.items[i].label == "profile.delete") _del = i;
    _s.focus = _del;
    _s.items[_del].act(_m);
    _s.refresh(_s);
    selftest_eq("borrar: el foco sigue en Borrar (queda un perfil)", _s.items[_s.focus].label, "profile.delete");
}
function test_profile_new_hidden_full() {
    for (var i = 0; i < PROFILE_MAX; i++) profile_create("P" + string(i));
    var _m = selftest_profile_menu();
    selftest_check("ficha: sin Nuevo con 8 perfiles", !array_contains(selftest_visible_labels(_m), "profile.new"));
}
function test_profiles_unknown_achievement_dropped() {
    selftest_write_text(global.profiles_file, json_stringify({ version: 1, list: [{
        id: 1, name: "A", achievements: ["torpe", "no_existe"], title: "no_existe" }] }));
    var _p = profiles_load().list[0];
    selftest_eq("perfiles: logros desconocidos fuera", _p.achievements, ["torpe"]);
    selftest_eq("perfiles: título de un logro desconocido → ninguno", _p.title, "");
}
function test_menu_plaque_press() {
    profile_create("BRYAN");
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_main());
    var _r = menu_profile_plaque_rect();
    var _x = (_r[0] + _r[2]) / 2, _y = (_r[1] + _r[3]) / 2;
    ui_menu_step(_m, selftest_nav({ ptr_x: _x, ptr_y: _y, ptr_released: true }));
    selftest_eq("plaquita: soltar sin haber apretado ahí no abre", ui_menu_top(_m).id, "main");
    ui_menu_step(_m, selftest_nav({ ptr_x: _x, ptr_y: _y, ptr_pressed: true, ptr_held: true }));
    ui_menu_step(_m, selftest_nav({ ptr_x: _x, ptr_y: _y, ptr_released: true }));
    selftest_eq("plaquita: apretar y soltar abre la ficha", ui_menu_top(_m).id, "profile");
}

// =============================================================================
// CASA: PERFIL DE CADA JUGADOR (P5)
// =============================================================================

/// @desc Un jugador unido de prueba.
function selftest_player(_type, _index, _color) {
    return { device_type: _type, device_index: _index, color_index: _color, hat_index: 0, ready: false };
}
function test_player_display_name() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1)];
    global.match.players_joined[0].name = "BRYAN";
    selftest_eq("nombre: el del perfil", player_display_name(0), "BRYAN");
    selftest_eq("nombre: invitado con su número", player_display_name(1), text("lobby.guest", { n: 2 }));
    global.match.players_joined = _old;
}
function test_player_display_name_dup() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("net", 5, 1),
                                   selftest_player("net", 6, 2), selftest_player("gamepad", 0, 3)];
    global.match.players_joined[0].name = "BRYAN";
    global.match.players_joined[1].name = "BRYAN";
    global.match.players_joined[2].name = "BRYAN";
    global.match.players_joined[3].name = "VICTOR";
    selftest_eq("nombre repetido: el primero queda igual", player_display_name(0), "BRYAN");
    selftest_eq("nombre repetido: el segundo lleva (2)", player_display_name(1), text("lobby.name_dup", { name: "BRYAN", n: 2 }));
    selftest_eq("nombre repetido: el tercero lleva (3)", player_display_name(2), text("lobby.name_dup", { name: "BRYAN", n: 3 }));
    selftest_eq("nombre repetido: otro nombre no cambia", player_display_name(3), "VICTOR");
    selftest_eq("nombre repetido: el texto es BRYAN (2)", player_display_name(1), "BRYAN (2)");
    selftest_eq("nombre repetido: el nombre guardado no cambia", global.match.players_joined[1].name, "BRYAN");
    global.match.players_joined[0].name = "";
    global.match.players_joined[1].name = "";
    selftest_eq("nombre repetido: los invitados no llevan (2)", player_display_name(1), text("lobby.guest", { n: 2 }));
    global.match.players_joined = _old;
}
function test_lobby_set_profile_local() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0)];
    var _p = profile_get(profile_create("BRYAN"));
    _p.color = 3; array_push(_p.hats, "cono"); _p.hat = "cono"; _p.achievements = ["torpe"]; _p.title = "torpe";
    lobby_set_profile(0, profile_player_info(_p));
    var _e = global.match.players_joined[0];
    selftest_eq("perfil en la casa: id, nombre y título", [_e.profile_id, _e.name, _e.title], [_p.id, "BRYAN", "torpe"]);
    selftest_eq("perfil en la casa: su color y su gorro", [_e.color_index, _e.hat_index], [3, hat_index_of("cono")]);
    global.match.players_joined = _old;
}
function test_lobby_set_profile_color_taken() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 3)];
    var _p = profile_get(profile_create("BRYAN"));
    _p.color = 3;
    lobby_set_profile(0, profile_player_info(_p));
    selftest_eq("perfil en la casa: color ocupado → se queda con el suyo", global.match.players_joined[0].color_index, 0);
    global.match.players_joined = _old;
}
function test_lobby_set_profile_hat_not_owned() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("net", 5, 0)];
    lobby_set_profile(0, { profile_id: -1, name: "VICTOR", title: "", color: 0, hat: "mago", hats: ["gorra"] });
    var _e = global.match.players_joined[0];
    selftest_eq("remoto: gorro que no tiene → sin gorro", _e.hat_index, 0);
    selftest_eq("remoto: sus gorros quedan anotados", _e.owned_hats, ["gorra"]);
    selftest_eq("remoto: sin perfil de este equipo", _e.profile_id, -1);
    global.match.players_joined = _old;
}
function test_lobby_set_profile_guest() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0)];
    var _p = profile_get(profile_create("BRYAN"));
    lobby_set_profile(0, profile_player_info(_p));
    lobby_set_profile(0, profile_guest_info());
    var _e = global.match.players_joined[0];
    selftest_eq("invitado: sin perfil ni nombre", [_e.profile_id, _e.name], [-1, ""]);
    global.match.players_joined = _old;
}
function test_wardrobe_saves_profile() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0)];
    var _p = profile_get(profile_create("BRYAN"));
    lobby_set_profile(0, profile_player_info(_p));
    lobby_set_hat(0, 1);
    lobby_set_color(0, 1);
    var _q = profiles_load().list[0];
    selftest_eq("ropero: el gorro queda en el perfil", _q.hat, hat_id(global.match.players_joined[0].hat_index));
    selftest_eq("ropero: el color queda en el perfil", _q.color, global.match.players_joined[0].color_index);
    global.match.players_joined = _old;
}
function test_show_tokens_use_name() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0)];
    global.match.players_joined[0].name = "BRYAN";
    selftest_eq("shows: {jugador} es su nombre", show_player_tokens(0).jugador, "BRYAN");
    global.match.players_joined = _old;
}
function test_show_say_line_text() {
    // Bug del usuario: el campo "text" del beat chocaba con la función text() de scr_text y salía "ref script text".
    var _r = show_runner_create([], {});
    _r.gain = 0;
    var _b = new BeatSay("rocco", "HOLA");
    _b.start(_r);
    repeat (60) _b.step(_r);
    selftest_eq("shows: el presentador dice su frase", _b.subtitle(_r), tv_speaker("rocco").short + ": HOLA");
}
function test_house_pick_options() {
    var _old = global.match.players_joined;
    house_pick_reset();
    var _a = profile_create("A"), _b = profile_create("B"), _c = profile_create("C");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1)];
    lobby_set_profile(0, profile_player_info(profile_get(_a)));
    selftest_eq("selector: perfiles libres + invitado + nuevo", house_pick_options(["gamepad", 0]), [_b, _c, HOUSE_PICK_GUEST, HOUSE_PICK_NEW]);
    global.match.players_joined = _old;
}
function test_house_join_auto_active() {
    var _old = global.match.players_joined;
    house_pick_reset();
    var _a = profile_create("A");
    profile_create("B");
    global.match.players_joined = [selftest_player("keyboard", 0, 0)];
    house_pick_on_join(["keyboard", 0]);
    selftest_eq("unirse: el primero entra con el perfil activo", global.match.players_joined[0].profile_id, _a);
    selftest_eq("unirse: sin selector", house_pick_active(["keyboard", 0]), false);
    array_push(global.match.players_joined, selftest_player("gamepad", 0, 1));
    house_pick_on_join(["gamepad", 0]);
    selftest_eq("unirse: el segundo elige", house_pick_active(["gamepad", 0]), true);
    house_pick_reset();
    global.match.players_joined = _old;
}
function test_house_pick_confirm() {
    var _old = global.match.players_joined;
    house_pick_reset();
    profile_create("A");
    var _b = profile_create("B");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1)];
    house_pick_on_join(["keyboard", 0]);
    house_pick_on_join(["gamepad", 0]);
    house_pick_choose(["gamepad", 0], _b);
    selftest_eq("selector: elegir un perfil", global.match.players_joined[1].profile_id, _b);
    selftest_eq("selector: se cierra", house_pick_active(["gamepad", 0]), false);
    array_push(global.match.players_joined, selftest_player("gamepad", 1, 2));
    house_pick_on_join(["gamepad", 1]);
    house_pick_choose(["gamepad", 1], HOUSE_PICK_GUEST);
    selftest_eq("selector: invitado", [global.match.players_joined[2].profile_id, house_pick_active(["gamepad", 1])], [-1, false]);
    house_pick_reset();
    global.match.players_joined = _old;
}
function test_house_pick_new_keyboard() {
    var _old = global.match.players_joined;
    house_pick_reset();
    profile_create("A");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1)];
    house_pick_on_join(["keyboard", 0]);
    house_pick_on_join(["gamepad", 0]);
    house_pick_choose(["gamepad", 0], HOUSE_PICK_NEW);
    var _m = global.house_pick.menu;
    selftest_eq("nuevo en la casa: abre el teclado", ui_menu_top(_m)[$ "id"], "keyboard");
    selftest_eq("nuevo en la casa: solo para ese control", _m.owner, ["gamepad", 0]);
    ui_menu_top(_m).value = "ZORRO";
    selftest_press_label(_m, "keyboard.ok");
    selftest_eq("nuevo en la casa: crea y usa el perfil", player_display_name(1), "ZORRO");
    selftest_eq("nuevo en la casa: cierra todo", [ui_menu_top(_m), house_pick_active(["gamepad", 0])], [undefined, false]);
    house_pick_reset();
    global.match.players_joined = _old;
}
function test_house_pick_blocks_input() {
    var _old = global.match.players_joined;
    house_pick_reset();
    profile_create("A");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1)];
    house_pick_on_join(["keyboard", 0]);
    house_pick_on_join(["gamepad", 0]);
    selftest_eq("selector: el que elige no se mueve", player_input_blocked(1), true);
    selftest_eq("selector: los demás sí", player_input_blocked(0), false);
    house_pick_reset();
    global.match.players_joined = _old;
}
function test_net_profile_apply() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("net", 7, 0)];
    lobby_set_profile(0, net_profile_info_from({ name: "victor", title: "torpe", color: 2, hat: "mago", hats: ["mago", "no_existe", 3] }));
    var _e = global.match.players_joined[0];
    selftest_eq("LAN: nombre limpio y título", [_e.name, _e.title], ["VICTOR", "torpe"]);
    selftest_eq("LAN: solo gorros que existen", _e.owned_hats, ["mago"]);
    selftest_eq("LAN: su gorro y su color", [_e.hat_index, _e.color_index], [hat_index_of("mago"), 2]);
    selftest_eq("LAN: sin perfil de este equipo", _e.profile_id, -1);
    lobby_set_profile(0, net_profile_info_from({ name: 5, title: "inventado", hats: "x" }));
    selftest_eq("LAN: datos raros no rompen", [_e.name, _e.title, _e.owned_hats], ["", "", []]);
    global.match.players_joined = _old;
}
function test_client_sync_profiles() {
    var _old = global.match.players_joined, _lp = global.net.local_players, _rl = global.net.remote;
    var _p = profile_get(profile_create("BRYAN"));
    global.net.local_players = [{ device_type: "keyboard", device_index: 0, key: 7, profile_id: _p.id }];
    global.net.remote = { list: [{ key: 7 }], where: "" };
    global.match.players_joined = [{ device_type: "net", device_index: 7, color_index: 4, hat_index: hat_index_of("lana") }];
    net_client_apply_look(0, 4, "lana");
    var _q = profiles_load().list[0];
    selftest_eq("cliente: guarda el look que cambió", [_q.color, _q.hat], [4, "lana"]);
    global.net.local_players = _lp; global.net.remote = _rl;
    global.match.players_joined = _old;
}
function test_net_profile_info_fresh() {
    var _lp = global.net.local_players;
    var _p = profile_get(profile_create("BRYAN"));
    global.net.local_players = [{ device_type: "keyboard", device_index: 0, key: 7, profile_id: _p.id }];
    _p.color = 5;
    selftest_eq("cliente: el perfil que manda es el de ahora", net_client_profile_info(0).color, 5);
    global.net.local_players[0].profile_id = -1;
    selftest_eq("cliente: invitado", net_client_profile_info(0).profile_id, -1);
    global.net.local_players = _lp;
}
function test_lobby_set_profile_no_look() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("net", 7, 1)];
    lobby_set_profile(0, { profile_id: -1, name: "VICTOR", title: "", color: 4, hat: "gorra", hats: ["gorra"] }, false);
    var _e = global.match.players_joined[0];
    selftest_eq("volver a unirse en partida: nombre sí, look no", [_e.name, _e.color_index, _e.hat_index], ["VICTOR", 1, 0]);
    global.match.players_joined = _old;
}
function test_house_pick_skips_first_frame() {
    var _old = global.match.players_joined;
    house_pick_reset();
    profile_create("A");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1)];
    house_pick_on_join(["keyboard", 0]);
    house_pick_on_join(["gamepad", 0]);
    house_pick_step();
    var _m = global.house_pick.menu;
    selftest_eq("menú ¿Quién juega?: se abre para el que se unió", [ui_menu_top(_m)[$ "id"], _m.owner], ["house_pick", ["gamepad", 0]]);
    selftest_eq("menú ¿Quién juega?: sus opciones", selftest_visible_labels(_m), ["lobby.pick_guest", "lobby.pick_new"]);
    house_pick_reset();
    global.match.players_joined = _old;
}
function test_house_menu_closes_when_owner_leaves() {
    var _old = global.match.players_joined;
    house_pick_reset();
    profile_create("A");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1)];
    house_pick_on_join(["keyboard", 0]);
    house_pick_on_join(["gamepad", 0]);
    house_pick_choose(["gamepad", 0], HOUSE_PICK_NEW);
    global.match.players_joined[1].left = true;
    house_pick_step();
    selftest_eq("teclado de la casa: se cierra si su dueño se va", ui_menu_top(global.house_pick.menu), undefined);
    house_pick_reset();
    global.match.players_joined = _old;
}
function test_house_hold_after_choose() {
    var _old = global.match.players_joined;
    house_pick_reset();
    profile_create("A");
    var _b = profile_create("B");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1)];
    house_pick_on_join(["keyboard", 0]);
    house_pick_on_join(["gamepad", 0]);
    house_pick_choose(["gamepad", 0], _b);
    selftest_eq("selector: Saltar confirma y no hace saltar", player_input_blocked(1), true);
    house_pick_step(); house_pick_step();
    selftest_eq("selector: después ya se mueve", player_input_blocked(1), false);
    house_pick_reset();
    global.match.players_joined = _old;
}
function test_house_pick_menu_queue() {
    var _old = global.match.players_joined;
    house_pick_reset();
    profile_create("A");
    var _b = profile_create("B");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1), selftest_player("gamepad", 1, 2)];
    house_pick_on_join(["keyboard", 0]);
    house_pick_on_join(["gamepad", 0]);
    house_pick_on_join(["gamepad", 1]);
    house_pick_step();
    var _m = global.house_pick.menu;
    selftest_eq("fila: primero el Mando 1", _m.owner, ["gamepad", 0]);
    selftest_eq("fila: el que espera tampoco se mueve", player_input_blocked(2), true);
    selftest_press_label(_m, "B");
    selftest_eq("fila: el Mando 1 eligió B", global.match.players_joined[1].profile_id, _b);
    house_pick_step();
    selftest_eq("fila: después el Mando 2", _m.owner, ["gamepad", 1]);
    selftest_check("fila: B ya no está para el Mando 2", !array_contains(selftest_visible_labels(_m), "B"));
    house_pick_reset();
    global.match.players_joined = _old;
}

// =============================================================================
// PREMIOS (P6)
// =============================================================================

/// @desc Una partida de prueba con _n jugadores (teclado y mandos), para los premios. Devuelve el global.match viejo.
function selftest_fake_match(_n) {
    var _old = global.match;
    global.match = { players_joined: [], scores: array_create(_n, 0), winner: -1, state: MATCH_STATE.PLAYING,
                     settings: { score_to_win: 5, rounds_per_block: 3 } };
    for (var i = 0; i < _n; i++) array_push(global.match.players_joined, selftest_player(i == 0 ? "keyboard" : "gamepad", i, i));
    match_stats_reset_match();
    return _old;
}
function test_match_killed_by() {
    var _old = selftest_fake_match(2);
    match_stats_on_event(MATCH_EVENT.KILL, { victim: 1, killer: 0, cause: KILL_CAUSE.BULLET, weapon: "" }, {});
    match_stats_on_event(MATCH_EVENT.KILL, { victim: 1, killer: 1, cause: KILL_CAUSE.FALL, weapon: "" }, {});
    selftest_eq("quién mató a quién: 0 mató a 1", global.match.stats.total.killed_by[1][0], 1);
    selftest_eq("quién mató a quién: matarse solo no cuenta", global.match.stats.total.killed_by[1][1], 0);
    global.match = _old;
}
function test_rewards_compute() {
    var _t = new MatchStats(2);
    _t.kills[0] = 3; _t.stomps[0] = 1; _t.crushes[0] = 1; _t.multi_kills[0] = 1; _t.round_wins[0] = 2; _t.fake_wins[0] = 1;
    _t.rounds = 4; _t.deaths[1] = 3; _t.killed_by[1][0] = 3;
    var _r = rewards_compute(_t, 0, ["BRYAN", "VICTOR"]);
    selftest_eq("premios: el campeón (10+6+2+3+10+5+25)", [_r[0].coins, _r[0].trophy], [61, 1]);
    selftest_eq("premios: el otro, solo por jugar", [_r[1].coins, _r[1].trophy], [10, 0]);
    selftest_eq("premios: estadísticas de la partida", [_r[0].stats.matches, _r[0].stats.wins, _r[0].stats.rounds, _r[0].stats.kills], [1, 1, 4, 3]);
    selftest_eq("premios: quién lo mató, por nombre", _r[1].killed_by, { BRYAN: 3 });
}
function test_rewards_guest_enemy_name() {
    var _t = new MatchStats(2);
    _t.killed_by[0][1] = 2;
    var _r = rewards_compute(_t, -1, ["BRYAN", ""]);
    selftest_eq("premios: lo mató un invitado", _r[0].killed_by, { Invitado: 2 });
}
function test_rewards_apply() {
    var _p = profile_get(profile_create("BRYAN"));
    _p.coins = 5; _p.stats.killed_by = { VICTOR: 1 };
    var _r = { coins: 61, trophy: 1, stats: { matches: 1, wins: 1, kills: 3 }, killed_by: { VICTOR: 2, ABEL: 1 } };
    rewards_apply(_p, _r);
    var _q = profiles_load().list[0];
    selftest_eq("aplicar: monedas, trofeo y ganadas en total", [_q.coins, _q.trophies, _q.stats.coins_earned], [66, 1, 61]);
    selftest_eq("aplicar: estadísticas", [_q.stats.matches, _q.stats.wins, _q.stats.kills], [1, 1, 3]);
    selftest_eq("aplicar: peor enemigo suma", [_q.stats.killed_by[$ "VICTOR"], _q.stats.killed_by[$ "ABEL"]], [3, 1]);
}
function test_achievements_check() {
    var _p = profile_get(profile_create("BRYAN"));
    _p.stats.stomps = 25;
    var _new = achievements_check(_p);
    selftest_check("logros: Rey del pisotón", array_contains(_new, "pisoton"));
    selftest_check("logros: da su gorro", array_contains(_p.hats, "corona_lata"));
    selftest_eq("logros: una sola vez", achievements_check(_p), []);
}
function test_rewards_give_once() {
    var _old = selftest_fake_match(2);
    var _p = profile_get(profile_create("BRYAN"));
    lobby_set_profile(0, profile_player_info(_p));
    global.match.winner = 0;
    rewards_give();
    rewards_give();
    selftest_eq("premios: una sola vez por partida", _p.trophies, 1);
    selftest_eq("premios: la boleta", [global.match.rewards[0].coins, global.match.rewards[0].trophy], [35, 1]);
    selftest_eq("premios: el invitado no guarda pero se ve", global.match.rewards[1].coins, 10);
    global.match = _old;
}
function test_client_rewards_apply() {
    var _old = selftest_fake_match(2);
    var _lp = global.net.local_players, _rl = global.net.remote;
    var _p = profile_get(profile_create("BRYAN"));
    _p.stats.stomps = 24;
    global.net.local_players = [{ device_type: "keyboard", device_index: 0, key: 7, profile_id: _p.id }];
    global.net.remote = { list: [{ key: 3 }, { key: 7 }], where: "" };
    global.match.rewards = [{ coins: 10, trophy: 0, ach: [] }, { coins: 12, trophy: 0, ach: [] }];
    net_client_apply_rewards(0, { coins: 12, trophy: 0, stats: { stomps: 1 }, killed_by: {} }, 1);
    selftest_eq("cliente: monedas en su perfil", profile_get(_p.id).coins, 12);
    selftest_eq("cliente: el logro en la boleta de su jugador", global.match.rewards[1].ach, ["pisoton"]);
    global.net.local_players = _lp; global.net.remote = _rl;
    global.match = _old;
}
function test_rewards_skip_debug_fake() {
    var _old = selftest_fake_match(2);
    var _p = profile_get(profile_create("BRYAN"));
    lobby_set_profile(0, profile_player_info(_p));
    global.match.winner = 0;
    global.match.debug_fake = true;   // partida inventada por los atajos de prueba
    rewards_give();
    selftest_eq("atajos: no tocan los perfiles", [_p.coins, _p.trophies], [0, 0]);
    selftest_eq("atajos: la boleta igual se ve", global.match.rewards[0].coins, 35);
    global.match = _old;
}
function test_rewards_pad_lost_still_given() {
    var _old = selftest_fake_match(2);
    var _p = profile_get(profile_create("BRYAN"));
    lobby_set_profile(0, profile_player_info(_p));
    global.match.players_joined[0].pad_lost = true;
    rewards_give();
    selftest_eq("mando desconectado: igual gana", _p.coins, 10);
    global.match = _old;
}
function test_net_rewards_pending_on_entry() {
    var _old = selftest_fake_match(2);
    global.match.players_joined[1].device_type = "net";
    rewards_give();
    var _pr = global.match.players_joined[1][$ "pending_rewards"];
    selftest_check("LAN: los premios del remoto quedan guardados para reenviar", is_struct(_pr) && _pr.r.coins == 10 && _pr.id == (global.match[$ "match_id"] ?? 0));
    global.match = _old;
}
function test_client_rewards_once() {
    var _old = selftest_fake_match(2);
    var _lp = global.net.local_players;
    var _p = profile_get(profile_create("BRYAN"));
    global.net.local_players = [{ device_type: "keyboard", device_index: 0, key: 7, profile_id: _p.id }];
    var _r = { coins: 12, trophy: 0, stats: {}, killed_by: {} };
    net_client_apply_rewards(0, _r, 5);
    net_client_apply_rewards(0, _r, 5);   // reenviado al volver a conectarse
    selftest_eq("cliente: los mismos premios una sola vez", profile_get(_p.id).coins, 12);
    global.net.local_players = _lp;
    global.match = _old;
}
function test_client_rewards_ach_survives_match() {
    var _old = selftest_fake_match(2);
    var _lp = global.net.local_players, _rl = global.net.remote;
    var _p = profile_get(profile_create("BRYAN"));
    _p.stats.stomps = 24;
    global.net.local_players = [{ device_type: "keyboard", device_index: 0, key: 7, profile_id: _p.id }];
    global.net.remote = { list: [{ key: 3 }, { key: 7 }], where: "" };
    global.match.rewards = [{ coins: 10, trophy: 0, ach: [] }, { coins: 12, trophy: 0, ach: [] }];
    net_client_apply_rewards(0, { coins: 12, trophy: 0, stats: { stomps: 1 }, killed_by: {} }, 3);
    net_client_receive({ t: "match", data: { rewards: [{ coins: 10, trophy: 0, ach: [] }, { coins: 12, trophy: 0, ach: [] }] } });
    selftest_eq("cliente: el logro sigue en la boleta después de La Gaceta", global.match.rewards[1].ach, ["pisoton"]);
    global.net.local_players = _lp; global.net.remote = _rl;
    global.match = _old;
}
function test_client_rewards_bad_values() {
    var _old = selftest_fake_match(2);
    var _lp = global.net.local_players;
    var _p = profile_get(profile_create("BRYAN"));
    global.net.local_players = [{ device_type: "keyboard", device_index: 0, key: 7, profile_id: _p.id }];
    net_client_apply_rewards(0, { coins: 12, trophy: 0, stats: { kills: "x", deaths: 2 }, killed_by: { MALO: "y", ABEL: 1 } }, 9);
    var _q = profile_get(_p.id);
    selftest_eq("cliente: datos raros se descartan", [_q.coins, _q.stats.kills, _q.stats.deaths, _q.stats.killed_by], [12, 0, 2, { ABEL: 1 }]);
    global.net.local_players = _lp;
    global.match = _old;
}

// =============================================================================
// TELETIENDA (P7)
// =============================================================================

function test_draw_roll() {
    selftest_eq("sorteo: un solo valor con peso", draw_roll([{ w: 0, v: "a" }, { w: 5, v: "b" }]), "b");
    selftest_eq("sorteo: tabla vacía", draw_roll([]), undefined);
}
function test_shop_roll_stock() {
    var _p = profile_new(1, "A");
    shop_roll_stock(_p);
    var _ok = array_length(_p.shop.stock) == 3 && _p.shop.stock[0] != _p.shop.stock[1] && _p.shop.stock[1] != _p.shop.stock[2]
              && _p.shop.stock[0] != _p.shop.stock[2];
    for (var i = 0; i < 3; i++) if (array_contains(_p.hats, _p.shop.stock[i]) || global.hats[hat_index_of(_p.shop.stock[i])].source != "shop") _ok = false;
    selftest_check("surtido: 3 gorros de tienda distintos que no tiene", _ok);
    selftest_eq("surtido: nada vendido", _p.shop.sold, [false, false, false]);
    var _shop = hats_with_source("shop");
    for (var i = 2; i < array_length(_shop); i++) array_push(_p.hats, hat_id(_shop[i]));   // le faltan solo 2
    shop_roll_stock(_p);
    selftest_eq("surtido: SIN STOCK si faltan", _p.shop.stock[2], "");
}
function test_shop_buy_slot() {
    var _p = profile_get(profile_create("A"));
    _p.shop = { stock: ["cono", "chef", ""], sold: [false, false, false] };
    selftest_eq("comprar: sin monedas", shop_buy_slot(_p, 1), "no_money");
    _p.coins = 200;
    selftest_eq("comprar: ok", shop_buy_slot(_p, 1), "ok");
    selftest_eq("comprar: cobra, da y lo pone", [_p.coins, array_contains(_p.hats, "chef"), _p.hat, _p.shop.sold[1]], [80, true, "chef", true]);
    selftest_eq("comprar: ya vendido", shop_buy_slot(_p, 1), "sold");
    selftest_eq("comprar: sin stock", shop_buy_slot(_p, 2), "empty");
    selftest_eq("comprar: se guarda", profiles_load().list[0].coins, 80);
}
function test_shop_buy_box() {
    var _p = profile_get(profile_create("A"));
    _p.coins = 39;
    selftest_eq("caja: sin monedas", shop_buy_box(_p), "no_money");
    _p.coins = 100;
    var _got = shop_buy_box(_p);
    selftest_check("caja: da un gorro de tienda que no tenía", hat_index_of(_got) >= 1 && global.hats[hat_index_of(_got)].source == "shop");
    selftest_eq("caja: cobra y lo agrega", [_p.coins, array_contains(_p.hats, _got)], [100 - SHOP_BOX_PRICE, true]);
}
function test_shop_box_sold_out() {
    var _p = profile_get(profile_create("A"));
    var _shop = hats_with_source("shop");
    for (var i = 0; i < array_length(_shop); i++) array_push(_p.hats, hat_id(_shop[i]));
    _p.coins = 100;
    selftest_eq("caja: ya tiene todos", shop_buy_box(_p), "sold_out");
    selftest_eq("caja: no cobra", _p.coins, 100);
}
function test_shop_collector() {
    var _p = profile_get(profile_create("A"));
    var _shop = hats_with_source("shop");
    for (var i = 0; i < 7; i++) array_push(_p.hats, hat_id(_shop[i]));   // 2 iniciales + 7 = 9
    _p.shop = { stock: [hat_id(_shop[8]), "", ""], sold: [false, false, false] };
    _p.coins = 500;
    shop_buy_slot(_p, 0);
    selftest_check("comprar el 10.º gorro: Coleccionista", array_contains(_p.achievements, "coleccionista"));
}
function test_new_profile_has_stock() {
    var _p = profile_get(profile_create("A"));
    selftest_eq("perfil nuevo: ya tiene surtido", array_length(_p.shop.stock), 3);
}
function test_rewards_reroll_stock() {
    var _p = profile_get(profile_create("A"));
    _p.shop = { stock: ["", "", ""], sold: [true, true, true] };
    rewards_apply(_p, { coins: 0, trophy: 0, stats: {}, killed_by: {} });
    selftest_check("partida terminada: surtido nuevo", _p.shop.stock[0] != "" && !_p.shop.sold[0]);
}
function test_shop_strip_items() {
    var _p = profile_get(profile_create("A"));
    var _st = shop_turn_create(["keyboard", 0], _p.id);
    selftest_eq("turno: 3 gorros y listo (la caja es de la ruleta)", array_length(selftest_visible_labels(_st.menu)), SHOP_SLOTS + 1);
    selftest_eq("turno: su control", _st.menu.owner, ["keyboard", 0]);
}
function test_shop_strip_confirm() {
    var _p = profile_get(profile_create("A"));
    _p.coins = 200;
    _p.shop = { stock: ["cono", "chef", ""], sold: [false, false, false] };
    var _st = shop_turn_create(["keyboard", 0], _p.id);
    var _s = ui_menu_top(_st.menu);
    _s.items[0].act(_st.menu);
    selftest_eq("franja: la primera vez pregunta", [_p.coins, _st.armed], [200, 0]);
    _s.items[0].act(_st.menu);
    selftest_eq("franja: la segunda compra", [_p.coins, array_contains(_p.hats, "cono"), _st.armed], [140, true, -1]);
    _s.items[SHOP_SLOTS].act(_st.menu);
    selftest_eq("turno: LISTO", _st.done, true);
}
function test_shop_strip_guest() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0)];
    shop_open(true, function() { });
    selftest_eq("teletienda: los invitados no tienen turno", array_length(global.shop.turns), 0);
    global.shop = undefined;
    global.match.players_joined = _old;
}
function test_shop_session_local() {
    var _old = global.match.players_joined;
    global.selftest_shop_end = false;
    var _a = profile_create("A"), _b = profile_create("B");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1)];
    lobby_set_profile(0, profile_player_info(profile_get(_a)));
    lobby_set_profile(1, profile_player_info(profile_get(_b)));
    shop_open(true, function() { global.selftest_shop_end = true; });
    selftest_shop_skip_in();
    selftest_eq("teletienda: un turno por jugador con perfil", array_length(global.shop.turns), 2);
    selftest_eq("teletienda: atiende al primero, con su control", [shop_current_turn().pid, shop_current_turn().menu.owner], [_a, ["keyboard", 0]]);
    shop_current_turn().done = true;
    shop_step();
    selftest_eq("teletienda: pasa al siguiente", [shop_current_turn().pid, global.selftest_shop_end], [_b, false]);
    shop_current_turn().done = true;
    shop_step();
    selftest_eq("teletienda: pasaron todos = el anuncio sale", [global.shop.phase, global.selftest_shop_end], ["out", false]);
    selftest_shop_skip_out();
    selftest_eq("teletienda: terminó de salir = se cierra", [global.selftest_shop_end, global.shop], [true, undefined]);
    global.match.players_joined = _old;
}
function test_shop_session_timeout() {
    var _old = global.match.players_joined;
    global.selftest_shop_end = false;
    global.match.players_joined = [selftest_player("keyboard", 0, 0)];
    lobby_set_profile(0, profile_player_info(profile_get(profile_create("A"))));
    shop_open(true, function() { global.selftest_shop_end = true; });
    selftest_shop_skip_in();
    global.shop.timer = 1;
    shop_step();
    selftest_shop_skip_out();
    selftest_eq("teletienda: se acaba el tiempo del turno = pasa (y se termina)", global.selftest_shop_end, true);
    global.match.players_joined = _old;
}
function test_menu_shop_button() {
    profile_create("A");
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_main());
    selftest_press_label(_m, "menu.shop");
    selftest_eq("menú: Teletienda abre la tienda", [ui_menu_top(_m)[$ "id"], array_length(global.shop.turns)], ["shop", 1]);
    selftest_shop_skip_in();
    shop_current_turn().done = true;
    ui_menu_step(_m, selftest_nav({}));
    for (var i = 0; i < SHOP_AD_OUT_FRAMES + 1; i++) ui_menu_step(_m, selftest_nav({}));
    selftest_eq("menú: LISTO vuelve", [ui_menu_top(_m)[$ "id"], global.shop], ["main", undefined]);
}
function test_profiles_bad_stock_sanitized() {
    selftest_write_text(global.profiles_file, json_stringify({ version: 1, list: [{ id: 1, name: "A",
        shop: { stock: ["no_existe", "corona_dorada", "cono"], sold: [false, false, false] } }] }));
    selftest_eq("surtido: gorros desconocidos o de logro → sin stock", profiles_load().list[0].shop.stock, ["", "", "cono"]);
}
function test_shop_buy_free_hat_refused() {
    var _p = profile_get(profile_create("A"));
    _p.shop = { stock: ["corona_dorada", "", ""], sold: [false, false, false] };
    selftest_eq("comprar: un gorro que no se vende no se regala", shop_buy_slot(_p, 0), "empty");
}
function test_shop_press_no_arm_when_cant() {
    var _p = profile_get(profile_create("A"));
    _p.coins = 0;
    _p.shop = { stock: ["cono", "", ""], sold: [false, false, false] };
    var _t = shop_turn_create(["keyboard", 0], _p.id);
    shop_turn_press(_t, 0);
    selftest_eq("tienda: sin monedas no pregunta, avisa", [_t.armed, _t.msg], [-1, text("shop.no_money")]);
    shop_turn_press(_t, 1);
    selftest_eq("tienda: sin stock no pregunta", _t.armed, -1);
}
function test_shop_back_from_menu_exits() {
    profile_create("A");
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_main());
    ui_menu_push(_m, menu_screen_shop());
    var _t = shop_current_turn();
    var _s = ui_menu_top(_t.menu);
    _s.on_back(_t.menu);
    selftest_eq("tienda del menú: atrás sale", _t.done, true);
    global.shop = undefined;
}
/// @desc Teletienda: pasa la entrada del anuncio (sin atender a nadie todavía).
function selftest_shop_skip_in() {
    for (var i = 0; i < SHOP_AD_IN_FRAMES && global.shop != undefined && global.shop.phase == "in"; i++) shop_step();
}
/// @desc Teletienda: deja salir el anuncio hasta que se cierra.
function selftest_shop_skip_out() {
    for (var i = 0; i < SHOP_AD_OUT_FRAMES + 1 && global.shop != undefined; i++) shop_step();
}
function test_shop_ad_phases() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0)];
    lobby_set_profile(0, profile_player_info(profile_get(profile_create("A"))));
    shop_open(true, undefined);
    var _t = shop_current_turn();
    _t.fresh = false;
    _t.done = true;   // apretar LISTO mientras el anuncio entra no hace nada
    shop_step();
    selftest_eq("anuncio: mientras entra no atiende", [global.shop.phase, global.shop.turn], ["in", 0]);
    selftest_shop_skip_in();
    selftest_eq("anuncio: después de entrar, al aire", global.shop.phase, "on");
    shop_cancel();
    global.match.players_joined = _old;
}
function test_shop_busy_blocks_and_flags() {
    var _old = global.match.players_joined;
    var _a = profile_create("A"), _b = profile_create("B");
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("gamepad", 0, 1), selftest_player("gamepad", 1, 2)];
    lobby_set_profile(0, profile_player_info(profile_get(_a)));
    lobby_set_profile(1, profile_player_info(profile_get(_b)));   // el 3 es invitado: no compra
    shop_open(true, undefined);
    var _pj = global.match.players_joined;
    selftest_eq("comprando: los que tienen turno (el que atiende y el que espera)", [_pj[0].shopping, _pj[1].shopping, _pj[2][$ "shopping"] ?? false], [true, true, false]);
    selftest_eq("comprando: no mueven su mapache", [player_input_blocked(0), player_input_blocked(1), player_input_blocked(2)], [true, true, false]);
    selftest_shop_skip_in();
    shop_current_turn().done = true;
    shop_step();
    selftest_eq("comprando: el que terminó ya se mueve", [_pj[0].shopping, player_input_blocked(0), _pj[1].shopping], [false, false, true]);
    shop_current_turn().done = true;
    shop_step();
    selftest_shop_skip_out();
    selftest_eq("comprando: al cerrarse, nadie", [_pj[1].shopping, player_input_blocked(1), global.shop], [false, false, undefined]);
    global.match.players_joined = _old;
}
function test_shop_lan_busy_from_client() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0), selftest_player("net", net_key_make(5, 0), 1), selftest_player("net", net_key_make(5, 1), 2)];
    net_host_receive_shop_busy(5, { t: "shop_busy", locals: [1] });
    var _pj = global.match.players_joined;
    selftest_eq("LAN: el equipo avisa quién sigue comprando", [_pj[1][$ "shopping"] ?? false, _pj[2][$ "shopping"] ?? false], [false, true]);
    net_host_receive_shop_busy(5, { t: "shop_busy", locals: "basura" });
    selftest_eq("LAN: un aviso roto = nadie compra", _pj[2].shopping, false);
    global.match.players_joined = _old;
}
function test_shop_open_clears_old_flags() {
    // Una marca "comprando" vieja no queda pegada: al abrir, se anota de nuevo quién compra.
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("keyboard", 0, 0)];
    global.match.players_joined[0].shopping = true;   // de la vez anterior
    shop_open(true, undefined);
    selftest_eq("casa: invitado sin turno = no queda comprando", global.match.players_joined[0].shopping, false);
    shop_cancel();
    global.match.players_joined = _old;
}
function test_net_profile_from_shop_hat() {
    var _old = global.match.players_joined;
    global.match.players_joined = [selftest_player("net", 7, 0)];
    net_host_apply_profile(0, { name: "VICTOR", title: "", color: 3, hat: "cono", hats: ["cono"], from_shop: true }, false);
    var _e = global.match.players_joined[0];
    selftest_eq("LAN: lo comprado en la tienda se lo pone (el color no)", [_e.hat_index, _e.color_index], [hat_index_of("cono"), 0]);
    global.match.players_joined = _old;
}
function test_keyboard_suggestion_replaced() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: "CHICLE FEROZ", suggested: true,
        on_ok: function(_menu, _name) { return ""; }, on_cancel: function(_menu) { } }));
    selftest_press_label(_m, "A");
    selftest_eq("teclado: la primera letra reemplaza el nombre sugerido", ui_menu_top(_m).value, "A");
    selftest_press_label(_m, "B");
    selftest_eq("teclado: después se sigue escribiendo", ui_menu_top(_m).value, "AB");
    selftest_press_label(_m, "keyboard.random");
    selftest_press_label(_m, "C");
    selftest_eq("teclado: otro al azar también se reemplaza al escribir", ui_menu_top(_m).value, "C");
}
function test_keyboard_full_warns() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: "ABCDEFGHIJKL",
        on_ok: function(_menu, _name) { return ""; }, on_cancel: function(_menu) { } }));
    selftest_press_label(_m, "M");
    selftest_eq("teclado: lleno avisa", [ui_menu_top(_m).value, ui_menu_top(_m).error], ["ABCDEFGHIJKL", "keyboard.full"]);
}
function test_keyboard_ok_helper() {
    global.selftest_kb = "";
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_soon("menu.title"));
    ui_menu_push(_m, menu_screen_keyboard({ title: "profile.new", value: "ZORRO",
        on_ok: function(_menu, _name) { global.selftest_kb = _name; ui_menu_pop(_menu); return ""; }, on_cancel: function(_menu) { } }));
    ui_menu_top(_m).focus = 0;   // el foco en la A (como después de tocar letras con el mouse)
    menu_keyboard_ok(_m);        // lo que hace Enter del teclado físico
    selftest_eq("teclado: Enter confirma aunque el foco esté en una letra", global.selftest_kb, "ZORRO");
}
function test_profile_pick_notice() {
    profile_create("A");
    profile_create("B");
    var _m = selftest_profile_menu();
    selftest_press_label(_m, "profile.change");
    selftest_press_label(_m, "B");
    selftest_eq("cambiar perfil: vuelve a la ficha avisando", [ui_menu_top(_m).id, ui_menu_top(_m)[$ "notice"]], ["profile", text("profile.now", { nombre: "B" })]);
    selftest_press_label(_m, "profile.new");
    ui_menu_top(_m).value = "ZORRO";
    selftest_press_label(_m, "keyboard.ok");
    selftest_eq("perfil nuevo: también avisa", ui_menu_top(_m)[$ "notice"], text("profile.now", { nombre: "ZORRO" }));
}
function test_profile_delete_last_no_profile() {
    profile_create("A");
    var _m = selftest_profile_menu();
    selftest_press_label(_m, "profile.delete");
    selftest_eq("borrar el último: queda sin perfil", [profiles_count(), ui_menu_top(_m).id], [0, "profile"]);
    var _l = selftest_visible_labels(_m);
    selftest_check("sin perfil: Nuevo perfil y Volver", array_contains(_l, "profile.new") && array_contains(_l, "common.back"));
    selftest_check("sin perfil: sin cambiar, renombrar ni borrar", !array_contains(_l, "profile.change") && !array_contains(_l, "profile.rename") && !array_contains(_l, "profile.delete"));
    selftest_eq("sin perfil: avisa", ui_menu_top(_m)[$ "notice"], text("profile.deleted"));
}
function test_first_time_can_cancel() {
    var _m = ui_menu_create();
    ui_menu_push(_m, menu_screen_main());
    menu_main_first_time(_m);
    selftest_press_label(_m, "keyboard.cancel");
    selftest_eq("primera vez: se puede seguir sin perfil", [ui_menu_top(_m).id, profiles_count()], ["main", 0]);
}

/// @desc PC: Enter en Perfil / Teletienda / Opciones / Créditos abre su pantalla y se queda abierta.
function test_menu_main_enter_opens() {
    var _old = global.settings.touch_controls;
    global.settings.touch_controls = false;
    var _labels = ["menu.profile", "menu.shop", "menu.options", "menu.credits"];
    for (var k = 0; k < array_length(_labels); k++) {
        if (_labels[k] == "menu.shop" && profile_active() == undefined) continue;   // sin perfil no abre (a propósito)
        var _m = ui_menu_create();
        ui_menu_push(_m, menu_screen_main());
        var _s = ui_menu_top(_m);
        for (var i = 0; i < array_length(_s.items); i++) if (_s.items[i].label == _labels[k]) _s.focus = i;
        ui_menu_step(_m, selftest_nav({ confirm: true }));
        var _id1 = ui_menu_top(_m)[$ "id"] ?? ui_menu_top(_m)[$ "title"];
        for (var f = 0; f < 5; f++) ui_menu_step(_m, selftest_nav({}));
        var _id2 = ui_menu_top(_m)[$ "id"] ?? ui_menu_top(_m)[$ "title"];
        selftest_eq("enter abre " + _labels[k], array_length(_m.stack) >= 2 && _id2 != "main", true);
        shop_cancel();
    }
    global.settings.touch_controls = _old;
}

/// @desc La cuenta de inicio de ronda: 3 números rápidos y cada uno arranca grande (k=0) y termina (k=1).
function test_round_intro_count() {
    var _old = global.match[$ "state"], _ot = global.match[$ "timer"];   // puede no haber partida todavía
    global.match.state = MATCH_STATE.COUNTDOWN;
    global.match.timer = ROUND_COUNT_STEPS * ROUND_COUNT_STEP_FRAMES;
    var _a = round_intro_count();
    global.match.timer = ROUND_COUNT_STEP_FRAMES;
    var _b = round_intro_count();
    global.match.timer = 1;
    var _c = round_intro_count();
    global.match.state = _old; global.match.timer = _ot;
    selftest_check("cuenta de ronda: 3 números rápidos", _a.n == 3 && _a.k == 0 && _b.n == 1 && _b.k == 0 && _c.n == 1 && _c.k > 0.9
        && ROUND_COUNT_STEPS * ROUND_COUNT_STEP_FRAMES <= 90);   // frenético: la cuenta entera en 1,5 s o menos
}

/// @desc El cartel del fin de ronda tiene sus textos: el ganador con su número y el empate.
function test_round_outro_texts() {
    var _ok = array_length(text_node("round.win")) >= 10 && array_length(text_node("round.draw")) >= 5;
    var _all = text_node("round.win");
    for (var i = 0; i < array_length(_all); i++) if (string_pos("{name}", _all[i]) == 0) _ok = false;   // todas nombran al ganador
    selftest_check("cartel de fin de ronda: muchas frases", _ok && string_pos("ZORRO", text_pick("round.win", { name: "ZORRO" })) > 0
        && text_pick("round.win", { name: "A" }, 7) == text_pick("round.win", { name: "A" }, 7)   // misma semilla, misma frase (LAN)
        && text_pick("round.draw") != "round.draw");
}

/// @desc La tele que se apaga (podio → casa): al terminar hace lo que sigue una sola vez y la casa se prende.
function test_screen_turn_off() {
    global.selftest_off_calls = 0;
    screen_turn_off(function() { global.selftest_off_calls++; screen_fade_from_black(); });
    var _busy = screen_transition_busy();
    for (var i = 0; i <= SCREEN_OFF_FRAMES + 2; i++) screen_off_draw();
    selftest_check("tele que se apaga: termina y sigue una vez", _busy && global.selftest_off_calls == 1
        && global[$ "screen_off"] == undefined && global.screen_fade == 1);
    global.screen_fade = 0;
}

