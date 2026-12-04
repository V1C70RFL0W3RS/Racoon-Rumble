/// @file scr_boot_intro
/// Animación al abrir el juego (pedido del usuario): un cuarto oscuro y vacío visto de lejos, con un puff,
/// la tele en un mueble, la consola y el control en el piso. La tele muestra estática; la cámara se acerca
/// y a mitad de camino la tele cambia (clic del control remoto) a la PANTALLA DE TÍTULO, como en los juegos de antes:
/// el logo y "PRESIONÁ START" parpadeando (heredado del "attract mode" de los arcades, que llamaba a jugar). Al
/// llenar la pantalla espera; al apretar, el texto parpadea rápido y la tele cambia al menú.
/// Una tecla durante el acercamiento lo apura hasta el título (ver boot_intro_step). Solo la primera vez que se entra al menú.
/// El cuarto se dibuja en px de la TV (BI_W x BI_H) y se agranda con la cámara; el menú se dibuja de verdad
/// en una surface del tamaño de la GUI (Draw GUI del menú) y se pone dentro de la pantalla de la tele.

#macro BI_W  320
#macro BI_H  180
#macro BI_TV_X  104                              // spr_tv, esquina de arriba a la izquierda
#macro BI_TV_Y  52
#macro BI_SCR_X (BI_TV_X + TV_SET_SCREEN_X)      // pantalla de la tele en el cuarto
#macro BI_SCR_Y (BI_TV_Y + TV_SET_SCREEN_Y)
#macro BI_FLOOR 140                              // donde la pared se junta con el piso

/// @desc Empieza la intro (Create del menú). Solo una vez por ejecución; no en las capturas de prueba.
function boot_intro_start() {
    if (global[$ "boot_intro"] != undefined) return;
    var _smoke = selftest_smoke() && environment_get_variable("RR_SMOKE_SCREEN") != "intro";
    global.boot_intro = { at: -1, wait: 0, done: _smoke, ch: false, ch_at: 0, rsurf: -1, msurf: -1, tsurf: -1,
                          press_at: -1, menu_at: -1,     // apretó en el título / la tele pasó al menú
                          rush: false, title_at: -1, done_at: -1 };   // apurada / llegó al título / terminó
}

function boot_intro_active() {
    return global[$ "boot_intro"] != undefined && !global.boot_intro.done;
}

/// @desc Al terminar o saltearla, se liberan las surfaces.
function boot_intro_finish() {
    var _b = global.boot_intro;
    _b.done = true;
    _b.done_at = current_time;
    if (surface_exists(_b.rsurf)) surface_free(_b.rsurf);
    if (surface_exists(_b.msurf)) surface_free(_b.msurf);
    if (surface_exists(_b.tsurf)) surface_free(_b.tsurf);
}

/// @desc Step del menú: true mientras la intro se queda con el input.
/// DECISIÓN (pedido del usuario: tocar durante la intro hacía cosas raras): un toque ya no SALTA el acercamiento
/// de golpe, lo APURA (BOOT_INTRO_RUSH veces más rápido); el título acepta START recién a los BOOT_INTRO_TITLE_MIN_MS
/// (si no, dos toques seguidos se comían el título); y al terminar, el menú no recibe nada hasta que se suelta todo
/// y pasan BOOT_INTRO_GRACE_MS (si no, los toques de más apretaban botones del menú).
function boot_intro_step() {
    if (global[$ "boot_intro"] == undefined) return false;
    var _b = global.boot_intro;
    if (_b.done) return _b.done_at >= 0 && (current_time - _b.done_at < BOOT_INTRO_GRACE_MS || boot_intro_input_held());
    var _any = keyboard_check_pressed(vk_anykey) || mouse_check_button_pressed(mb_any) || device_mouse_check_button_pressed(0, mb_left);
    for (var g = 0; g < 4 && !_any; g++) {
        if (gamepad_is_connected(g) && (gamepad_button_check_pressed(g, gp_face1) || gamepad_button_check_pressed(g, gp_start))) _any = true;
    }
    if (_b.at < 0) {   // el reloj arranca cuando la ventana ya está dibujando (no durante la carga)
        if (++_b.wait >= BOOT_INTRO_WAIT_FRAMES) _b.at = current_time;
        return true;
    }
    var _end = BOOT_INTRO_HOLD + BOOT_INTRO_ZOOM;
    var _t = current_time - _b.at;
    if (selftest_smoke()) _any = _any || boot_intro_fake_tap(_b, _t);   // capturas: toques de mentira (RR_SMOKE_INTRO_TAPS)
    if (_any && _t < _end) { _b.rush = true; _any = false; }   // apurado: la cámara llega rápido (no cuenta como START)
    if (_b.rush && _t < _end) {   // el reloj de la intro corre más rápido hasta el título
        _b.at -= min(_end - _t, delta_time / 1000 * (BOOT_INTRO_RUSH - 1));
        _t = current_time - _b.at;
    }
    if (!_b.ch && _t >= BOOT_INTRO_HOLD + BOOT_INTRO_ZOOM * BOOT_INTRO_CHANNEL) {
        _b.ch = true; _b.ch_at = current_time;
        ui_sfx("remote");   // la tele cambia de la estática al título
        _any = false;
    }
    if (_t >= _end && _b.title_at < 0) _b.title_at = current_time;
    // En el título: START (cualquier tecla, botón o toque) → parpadeo rápido → la tele cambia al menú.
    if (_any && _b.press_at < 0 && _b.title_at >= 0 && current_time - _b.title_at >= BOOT_INTRO_TITLE_MIN_MS) {
        _b.press_at = current_time; ui_sfx("confirm");
    }
    if (_b.press_at >= 0 && _b.menu_at < 0 && current_time - _b.press_at >= BOOT_INTRO_START_MS) {
        _b.menu_at = current_time; ui_sfx("remote");
    }
    if (_b.menu_at >= 0 && current_time - _b.menu_at >= BOOT_INTRO_SWITCH_MS) boot_intro_finish();
    return true;   // la pulsación no llega al menú
}

/// @desc ¿Sigue apretado algo (tecla, mouse/dedo, botón de mando)? Al terminar la intro se espera a que se suelte.
function boot_intro_input_held() {
    if (keyboard_check(vk_anykey) || mouse_check_button(mb_any) || device_mouse_check_button(0, mb_left)) return true;
    for (var g = 0; g < 4; g++) {
        if (!gamepad_is_connected(g)) continue;
        if (gamepad_button_check(g, gp_face1) || gamepad_button_check(g, gp_face2) || gamepad_button_check(g, gp_start)) return true;
    }
    return false;
}

/// @desc Solo capturas de prueba: RR_SMOKE_INTRO_TAPS="800,900,2000" = toques a esos ms del reloj de la intro (nunca
///       teclas de verdad en la PC: es un toque dentro del juego).
function boot_intro_fake_tap(_b, _t) {
    var _list = string_split(environment_get_variable("RR_SMOKE_INTRO_TAPS"), ",", true);
    var _last = _b[$ "fake_t"] ?? -1;
    _b.fake_t = _t;
    for (var i = 0; i < array_length(_list); i++) {
        var _at = real(_list[i]);
        if (_at > _last && _at <= _t) return true;
    }
    return false;
}

/// @desc ¿Qué dice el cartel? Celular: tocá; con un mando conectado: START; si no: cualquier tecla.
function boot_intro_prompt_key() {
    if (touch_is_mobile()) return "intro.press_touch";
    for (var g = 0; g < 4; g++) if (gamepad_is_connected(g)) return "intro.press_pad";
    return "intro.press_key";
}

/// @desc La pantalla de título (en una surface del tamaño de la GUI): el canal de noche, el logo grande que ondea,
///       "PRESIONÁ START" que parpadea (más rápido después de apretar) y el crédito del canal abajo.
function boot_intro_title_draw(_b) {
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    menu_theme_draw(tv_program_menu);
    var _sc = ui_scale();
    draw_set_font(fnt_title);
    var _ls = max(1, min(_sc * 2, floor(_gw * 0.7 / max(1, string_width("RACOON")) * 2) / 2));
    var _lines = ["RACOON", "RUMBLE"];
    for (var i = 0; i < 2; i++) {
        text_fx_draw(_gw / 2, _gh * BOOT_INTRO_LOGO_Y + i * string_height("M") * _ls * 1.1, "[wave]" + _lines[i] + "[/wave]",
                     fnt_title, _ls, TV_COL_GOLD, fa_center, fa_top, -1, -1, 3 * _ls, UI_LOGO_SHADOW);
    }
    var _blink = (_b.press_at >= 0) ? BOOT_INTRO_BLINK_FAST : BOOT_INTRO_BLINK_MS;
    if ((current_time div _blink) mod 2 == 0) {
        draw_set_font(fnt_body);
        var _ps = max(1, _sc * 1.5);
        text_fx_draw(_gw / 2, _gh * BOOT_INTRO_PROMPT_Y, tv_upper(text(boot_intro_prompt_key())), fnt_body, _ps,
                     c_white, fa_center, fa_middle, -1, -1, 2 * _ps, c_black);
    }
    ui_draw_body(text("intro.credit"), BOOT_INTRO_CREDIT_Y, c_ltgray);
}

/// @desc Draw GUI del menú, antes de dibujarlo: si hay intro, el menú se dibuja en una surface. true = hay que
///       cerrar con surface_reset_target() después de dibujar el menú.
function boot_intro_menu_begin() {
    if (!boot_intro_active()) return false;
    var _b = global.boot_intro;
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    if (surface_exists(_b.msurf) && (surface_get_width(_b.msurf) != _gw || surface_get_height(_b.msurf) != _gh)) surface_free(_b.msurf);
    if (!surface_exists(_b.msurf)) _b.msurf = surface_create(_gw, _gh);
    surface_set_target(_b.msurf);
    draw_clear(c_black);
    return true;
}

/// @desc Draw GUI del menú, encima de todo.
function boot_intro_draw() {
    if (!boot_intro_active()) return;
    var _b = global.boot_intro;
    var _gw = display_get_gui_width(), _gh = display_get_gui_height();
    if (_b.at < 0) { draw_rectangle_colour(0, 0, _gw, _gh, c_black, c_black, c_black, c_black, false); return; }
    var _t = current_time - _b.at;

    // Cámara: de todo el cuarto a la pantalla de la tele llenando la ventana (zoom suave, entra y frena)
    var _z = clamp((_t - BOOT_INTRO_HOLD) / BOOT_INTRO_ZOOM, 0, 1);
    _z = _z * _z * (3 - 2 * _z);
    var _s0 = max(_gw / BI_W, _gh / BI_H);
    var _s1 = max(_gw / TV_SET_SCREEN_W, _gh / TV_SET_SCREEN_H);
    var _s = _s0 * power(_s1 / _s0, _z);
    var _fx = lerp(BI_W / 2, BI_SCR_X + TV_SET_SCREEN_W / 2, _z);
    var _fy = lerp(BI_H / 2, BI_SCR_Y + TV_SET_SCREEN_H / 2, _z);
    var _ox = _gw / 2 - _fx * _s, _oy = _gh / 2 - _fy * _s;

    // El cuarto, en px de la TV
    if (!surface_exists(_b.rsurf)) _b.rsurf = surface_create(BI_W, BI_H);
    surface_set_target(_b.rsurf);
    boot_intro_room(_t, _b.ch);
    surface_reset_target();
    gpu_set_texfilter(false);
    draw_surface_ext(_b.rsurf, _ox, _oy, _s, _s, 0, c_white, 1);

    // Lo que muestra la tele, a la resolución de la ventana
    var _x1 = _ox + BI_SCR_X * _s, _y1 = _oy + BI_SCR_Y * _s;
    var _x2 = _x1 + TV_SET_SCREEN_W * _s, _y2 = _y1 + TV_SET_SCREEN_H * _s;
    // DECISIÓN: al final del acercamiento la pantalla de la tele pasa a ser justo la ventana (en un celular 20:9 la
    // tele 16:9 llenando el ancho se cortaba arriba y abajo); así el título y el menú se ven enteros.
    var _fit = clamp((_z - 0.85) / 0.15, 0, 1);
    _x1 = lerp(_x1, 0, _fit); _y1 = lerp(_y1, 0, _fit); _x2 = lerp(_x2, _gw, _fit); _y2 = lerp(_y2, _gh, _fit);
    if (!_b.ch) {
        shop_draw_static(_x1, _y1, _x2, _y2, 0.9);
    } else if (_b.menu_at >= 0) {   // ya apretó START: el menú
        if (surface_exists(_b.msurf)) draw_surface_stretched(_b.msurf, _x1, _y1, _x2 - _x1, _y2 - _y1);
        shop_draw_static(_x1, _y1, _x2, _y2, 0.9 * (1 - clamp((current_time - _b.menu_at) / BOOT_INTRO_SWITCH_MS, 0, 1)));
    } else {   // la pantalla de título
        if (surface_exists(_b.tsurf) && (surface_get_width(_b.tsurf) != _gw || surface_get_height(_b.tsurf) != _gh)) surface_free(_b.tsurf);
        if (!surface_exists(_b.tsurf)) _b.tsurf = surface_create(_gw, _gh);
        surface_set_target(_b.tsurf);
        draw_clear(c_black);
        boot_intro_title_draw(_b);
        surface_reset_target();
        draw_surface_stretched(_b.tsurf, _x1, _y1, _x2 - _x1, _y2 - _y1);
        shop_draw_static(_x1, _y1, _x2, _y2, 0.9 * (1 - clamp((current_time - _b.ch_at) / 300, 0, 1)));   // el cambio de canal
    }

    // Sale de negro
    var _k = 1 - clamp(_t / BOOT_INTRO_FADE, 0, 1);
    if (_k > 0) {
        draw_set_alpha(_k);
        draw_rectangle_colour(0, 0, _gw, _gh, c_black, c_black, c_black, c_black, false);
        draw_set_alpha(1);
    }
}

/// @desc El cuarto oscuro (en la surface de BI_W x BI_H). La única luz es la de la tele, que parpadea.
function boot_intro_room(_t, _ch) {
    var _f = _t / 1000;
    var _glow = _ch ? 0.9 + 0.05 * sin(_f * 7) : 0.55 + 0.25 * random(1);   // la estática titila
    var _gc = _ch ? make_colour_rgb(150, 110, 210) : make_colour_rgb(120, 140, 190);

    // Pared y piso
    var _wt = make_colour_rgb(8, 6, 14), _wb = make_colour_rgb(20, 16, 32);
    draw_rectangle_colour(0, 0, BI_W, BI_FLOOR, _wt, _wt, _wb, _wb, false);
    var _ft = make_colour_rgb(22, 17, 30), _fb = make_colour_rgb(10, 8, 15);
    draw_rectangle_colour(0, BI_FLOOR, BI_W, BI_H, _ft, _ft, _fb, _fb, false);
    draw_set_colour(make_colour_rgb(27, 21, 38));
    for (var i = -7; i <= 7; i++) draw_line(160 + i * 16, BI_FLOOR, 160 + i * 52, BI_H);   // tablas del piso
    draw_set_colour(make_colour_rgb(30, 24, 44));
    draw_rectangle(0, BI_FLOOR - 3, BI_W, BI_FLOOR - 1, false);   // zócalo

    // Mueble de la tele, con la consola en el hueco y dos cajones
    var _top = BI_TV_Y + sprite_get_height(spr_tv);
    draw_set_colour(make_colour_rgb(46, 34, 40));
    draw_rectangle(92, _top, 228, _top + 2, false);
    draw_set_colour(make_colour_rgb(32, 24, 30));
    draw_rectangle(94, _top + 3, 226, 146, false);
    draw_set_colour(make_colour_rgb(20, 15, 20));
    draw_rectangle(96, 147, 99, 149, false);
    draw_rectangle(221, 147, 224, 149, false);
    draw_set_colour(make_colour_rgb(10, 8, 12));
    draw_rectangle(100, _top + 6, 156, 143, false);                     // hueco
    draw_set_colour(make_colour_rgb(44, 44, 56));
    draw_rectangle(104, 136, 142, 142, false);                          // consola
    draw_set_colour(make_colour_rgb(70, 70, 86));
    draw_line(104, 136, 142, 136);
    if (frac(_f * 0.8) < 0.7) { draw_set_colour(make_colour_rgb(80, 230, 120)); draw_point(138, 139); }   // la luz de la consola
    draw_set_colour(make_colour_rgb(24, 18, 23));
    draw_rectangle(162, _top + 6, 222, 134, true);                       // cajones
    draw_rectangle(162, 137, 222, 143, true);
    draw_set_colour(make_colour_rgb(70, 56, 50));
    draw_point(192, 131); draw_point(192, 140);

    // La tele (la pantalla la tapa lo que se dibuja encima en boot_intro_draw)
    draw_sprite(spr_tv, 0, BI_TV_X, BI_TV_Y);
    draw_set_colour(c_black);
    draw_rectangle(BI_SCR_X, BI_SCR_Y, BI_SCR_X + TV_SET_SCREEN_W - 1, BI_SCR_Y + TV_SET_SCREEN_H - 1, false);

    // El cable y el control en el piso
    draw_set_colour(make_colour_rgb(18, 16, 22));
    var _cx = [124, 128, 140, 162, 184, 194], _cy = [143, 150, 157, 162, 163, 161];
    for (var i = 0; i < 5; i++) draw_line(_cx[i], _cy[i], _cx[i + 1], _cy[i + 1]);
    var _pc = make_colour_rgb(54, 54, 66);
    draw_set_colour(_pc);
    draw_ellipse(190, 157, 201, 166, false);
    draw_ellipse(207, 157, 218, 166, false);
    draw_rectangle(195, 156, 213, 162, false);
    draw_set_colour(make_colour_rgb(20, 20, 26));
    draw_rectangle(196, 159, 200, 159, false); draw_rectangle(198, 157, 198, 161, false);   // cruz
    draw_set_colour(make_colour_rgb(170, 60, 60)); draw_point(211, 158);
    draw_set_colour(make_colour_rgb(60, 90, 170)); draw_point(213, 160);

    // El puff, adelante a la izquierda
    draw_set_alpha(0.6);
    draw_set_colour(c_black);
    draw_ellipse(22, 164, 102, 177, false);
    draw_set_alpha(1);
    draw_set_colour(make_colour_rgb(92, 34, 34));
    draw_ellipse(26, 130, 98, 172, false);
    draw_set_colour(make_colour_rgb(112, 42, 40));
    draw_ellipse(38, 120, 90, 150, false);
    draw_set_colour(make_colour_rgb(76, 28, 30));
    draw_ellipse(38, 120, 90, 150, true);
    draw_ellipse(52, 128, 76, 140, false);   // el hundido donde uno se sienta

    // La luz de la tele: en la pared detrás, en el piso de adelante y en el costado del puff
    gpu_set_blendmode(bm_add);
    draw_set_colour(_gc);
    var _cxs = BI_SCR_X + TV_SET_SCREEN_W / 2, _cys = BI_SCR_Y + TV_SET_SCREEN_H / 2;
    for (var r = 0; r < 5; r++) {
        draw_set_alpha(0.035 * _glow);
        draw_ellipse(_cxs - 70 - r * 22, _cys - 40 - r * 12, _cxs + 70 + r * 22, _cys + 40 + r * 12, false);
        draw_set_alpha(0.05 * _glow);
        draw_ellipse(_cxs - 40 - r * 26, 150 - r * 2, _cxs + 40 + r * 26, 166 + r * 3, false);
    }
    draw_set_alpha(0.22 * _glow);
    draw_ellipse(62, 124, 98, 170, false);
    draw_set_alpha(0.25 * _glow);
    draw_ellipse(190, 155, 218, 165, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_colour(c_white);
}
