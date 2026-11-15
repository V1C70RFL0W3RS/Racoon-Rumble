podium_confetti_destroy(confetti);
if (sprite_exists(photo)) sprite_delete(photo);
if (sprite_exists(paper)) sprite_delete(paper);
application_surface_draw_enable(true);   // las otras rooms se ven normal
