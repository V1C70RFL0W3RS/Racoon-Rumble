/// @file scr_camera
/// Movimientos de cámara DIRIGIDOS (no los del juego, que hace obj_camera_controller solo): por ahora,
/// el zoom hacia un rectángulo del mundo, como el acercamiento a la TV del lobby antes del show.

/// @desc Lleva la cámara, suavemente, hasta encuadrar el rectángulo (_x, _y, _w, _h) en _frames.
///       Conviene que el rectángulo sea 16:9 (la TV lo es): si no, se encuadra por el alto.
function camera_zoom_to(_x, _y, _w, _h, _frames) {
    var _wa = _h * CAMERA_ASPECT;   // pantalla más ancha que el rectángulo: se agranda a los costados, sin deformar
    if (_wa > _w) { _x -= (_wa - _w) / 2; _w = _wa; }
    with (obj_camera_controller) {
        zoom = {
            x0: camera_get_view_x(cam), y0: camera_get_view_y(cam),
            w0: camera_get_view_width(cam), h0: camera_get_view_height(cam),
            x1: _x, y1: _y, w1: _w, h1: _h,
            frames: max(1, _frames), t: 0
        };
    }
}

/// @desc ¿Terminó el zoom dirigido? (true también si no hay ninguno)
function camera_zoom_done() {
    var _c = instance_find(obj_camera_controller, 0);
    return _c == noone || _c.zoom == undefined || _c.zoom.t >= _c.zoom.frames;
}

/// @desc Cuánto avanzó el zoom dirigido (0..1). 1 si no hay ninguno.
function camera_zoom_progress() {
    var _c = instance_find(obj_camera_controller, 0);
    if (_c == noone || _c.zoom == undefined) return 1;
    return _c.zoom.t / _c.zoom.frames;
}

/// @desc Avance de la cámara durante el zoom. Ejecuta obj_camera_controller (Step). La curva acelera
///       al final (como cuando la cámara se "zambulle" en la pantalla).
function camera_zoom_update(_cam_ctrl) {
    with (_cam_ctrl) {
        var _z = zoom;
        if (_z.t < _z.frames) _z.t++;
        var _p = power(_z.t / _z.frames, CAMERA_ZOOM_EASE);
        view_w = lerp(_z.w0, _z.w1, _p);
        view_h = lerp(_z.h0, _z.h1, _p);
        camera_set_view_size(cam, view_w, view_h);
        camera_set_view_pos(cam, lerp(_z.x0, _z.x1, _p), lerp(_z.y0, _z.y1, _p));
    }
}

/// @desc Pantalla más ancha que 16:9 (celular): la imagen del juego toma el ancho de la pantalla, así GameMaker no
///       le pone franjas negras a los costados. La cámara ve más mundo a los lados con el mismo alto (los mapaches
///       se ven del mismo tamaño). Se llama en Room Start y en cada Step de obj_camera_controller.
function camera_aspect() {
    var _w = window_get_width(), _h = window_get_height();
    if (_w <= 0 || _h <= 0) return CAMERA_ASPECT_BASE;
    if (room == rm_podium && PODIUM_ON_TV) return CAMERA_ASPECT_BASE;   // el podio se ve EN la tele (16:9)
    return clamp(_w / _h, CAMERA_ASPECT_BASE, CAMERA_ASPECT_MAX);
}

/// @desc Formato del puerto y de la application_surface: SIEMPRE el de la pantalla (también en el podio, donde la vista
///       queda en 16:9 y se estira). DECISIÓN: si la application_surface es 16:9 en un celular más ancho, GameMaker
///       encaja la interfaz (Draw GUI) en ese 16:9: el periódico y la votación del podio salían apretados y sin
///       oscurecer los costados.
function camera_port_aspect() {
    var _w = window_get_width(), _h = window_get_height();
    if (_w <= 0 || _h <= 0) return CAMERA_ASPECT_BASE;
    return clamp(_w / _h, CAMERA_ASPECT_BASE, CAMERA_ASPECT_MAX);
}

/// @desc El puerto de la vista y la application_surface con el mismo formato que la pantalla.
function camera_fit_port() {
    var _hp = view_hport[0];
    var _wp = round(_hp * camera_port_aspect());
    if (view_wport[0] != _wp) view_wport[0] = _wp;
    if (surface_exists(application_surface)
        && (surface_get_width(application_surface) != _wp || surface_get_height(application_surface) != _hp)) {
        surface_resize(application_surface, _wp, _hp);
    }
}
