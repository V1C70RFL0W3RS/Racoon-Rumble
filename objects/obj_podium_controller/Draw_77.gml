// Post Draw. La foto del podio se saca aquí: la imagen del juego ya está completa y todavía sin los
// agregados de la TV. Después, el podio se ve "EN LA TV" (efecto de TV vieja, logo, EN VIVO y zócalo).
if (phase == PODIUM_PHASE.PHOTO && photo == -1) photo = gaceta_take_photo();
if (PODIUM_ON_TV) tv_present_world();
