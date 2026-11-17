// Post Draw. La foto del podio se saca aquí: la imagen del juego ya está completa y todavía sin los
// agregados de la TV. Después, el podio se ve "EN LA TV" (efecto de TV vieja, logo, EN VIVO y zócalo).
// LAN: el cliente puede enterarse de la foto un poco tarde (ya en el periódico): la saca igual.
if (photo == -1 && (phase == PODIUM_PHASE.PHOTO || (net_is_client() && phase > PODIUM_PHASE.PHOTO))) photo = gaceta_take_photo();
if (PODIUM_ON_TV) tv_present_world();
