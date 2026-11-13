// El host puede cambiar el máximo de jugadores en su PC: el sofá se adapta en el momento.
var _n = lobby_get_max_players();
if (_n != array_length(seats)) sofa_set_seats(id, _n);
