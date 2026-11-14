/// @file scr_camera
/// Movimientos de cámara DIRIGIDOS (no los del juego, que hace obj_camera_controller solo): por ahora,
/// el zoom hacia un rectángulo del mundo, como el acercamiento a la TV del lobby antes del show.

/// @desc Lleva la cámara, suavemente, hasta encuadrar el rectángulo (_x, _y, _w, _h) en _frames.
///       Conviene que el rectángulo sea 16:9 (la TV lo es): si no, se encuadra por el alto.
function camera_zoom_to(_x, _y, _w, _h, _frames) {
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
