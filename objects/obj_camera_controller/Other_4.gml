// Cada room tiene su propia cámara nueva; hay que volver a tomarla.
cam = view_camera[0];
camera_fit_port();   // pantalla de celular más ancha: sin franjas (scr_camera)
view_w = CAMERA_VIEW_H * CAMERA_ASPECT;
view_h = CAMERA_VIEW_H;
snap_next = true;
zoom = undefined;   // un zoom dirigido no sobrevive al cambio de room

// Posición provisoria, se pisa en el primer Step; evita un frame en (0,0).
center_x = room_width  / 2;
center_y = room_height / 2;
// Rooms con cámara FIJA (el lobby, como en Duck Game): encuadra la room entera y no se mueve.
// Si la room no es 16:9, se muestra un poco de fuera de la room en vez de recortarla.
fixed = array_contains(CAMERA_FIXED_ROOMS, room);
if (fixed) {
    if (room_width / room_height < CAMERA_ASPECT) {   // pantalla más ancha que la room (celular): se ve entera a lo
        view_w = room_width;                           // ancho y se recorta arriba (el piso queda a la vista)
        view_h = view_w / CAMERA_ASPECT;
        center_y = room_height - view_h / 2;
    } else {
        view_h = max(room_height, room_width / CAMERA_ASPECT);
        view_w = view_h * CAMERA_ASPECT;
    }
}

camera_set_view_size(cam, view_w, view_h);
camera_set_view_pos(cam, round(center_x - view_w / 2), round(center_y - view_h / 2));