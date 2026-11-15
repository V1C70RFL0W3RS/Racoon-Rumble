/// @file scr_show_final
/// FINAL de la partida en la TV (plan §6.2, ajustado con el usuario). La premiación NO es un programa de TV:
/// es una room jugable (rm_podium, scr_podium). La TV solo hace el PASE: Rocco anuncia al campeón y manda a
/// todos al podio.
///   - Si alguien gana en el ENTRETIEMPO, ese mismo show sigue con el pase (show_final_beats_to_podium):
///     el programa no se apaga para volver a prenderse.
///   - Si gana un DESEMPATE (se decide en un mapa), un show corto: show_final_create.
/// DECISIÓN: no hay prueba final (el cohete se quitó a pedido del usuario: no aportaba).

/// @desc Beats del pase al podio: Rocco (y compañía) despiden la transmisión y mandan a todos al podio.
///       Textos: "to_podium" de "final" en tv_es.json ({jugador} y {apodo} = el campeón).
function show_final_beats_to_podium() {
    var _tok = show_player_tokens(global.match.winner, { puntos: global.match.scores[global.match.winner] });
    return show_beats_from_lines(show_pick_lines(global.tv_final[$ "to_podium"] ?? []), show_scene_stage, _tok);
}

/// @desc Show corto cuando el campeón sale de un DESEMPATE: cortina, Rocco lo anuncia y el pase al podio.
function show_final_create() {
    var _g   = 0;
    var _tok = show_player_tokens(global.match.winner, { puntos: global.match.scores[global.match.winner] });
    var _beats = show_group([show_beat_sfx(new BeatProgram(tv_program_sting, SHOW_STING_FRAMES), snd_tv_jingle)], _g++);
    show_append(_beats, show_group([show_beat_cut()], _g));
    show_append(_beats, show_group(show_beats_from_lines(show_pick_lines(global.tv_final[$ "tiebreak_win"] ?? []),
                                                         show_scene_stage, _tok), _g++));
    show_append(_beats, show_group(show_final_beats_to_podium(), _g++));
    var _r = show_runner_create(_beats, show_intermission_tokens());
    _r.skip_to = array_length(_beats);
    show_append(_beats, show_group(show_beats_ending(), _g++));
    return _r;
}
