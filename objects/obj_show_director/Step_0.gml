if (net_is_client()) {
    // LAN: el host decide (votos, saltos, cuándo termina); aquí se sigue su beat y se animan las manitos.
    if (!net_has_runner) {
        var _r = net_show_runner(net_tag);
        if (_r != undefined) { runner = _r; net_has_runner = true; }
    }
    var _was_ff = runner.ff;
    net_show_step(runner, net_show_target(net_tag));
    if (_was_ff != runner.ff) audio_sound_pitch(music, runner.ff ? SHOW_FF_MUSIC_PITCH : 1);   // cinta acelerada
    for (var i = 0; i < array_length(skip_votes); i++) {
        hand_pos[i] = approach(hand_pos[i], skip_votes[i] ? 1 : 0, SKIP_HAND_SPEED);
    }
    if (!music_fading && runner.i >= runner.skip_to) {
        music_fading = true;
        audio_sound_gain(music, 0, SHOW_MUSIC_FADE_MS);
    }
    exit;
}

// SKIP: cada jugador levanta su cartel con SALTAR. DECISIÓN: no se puede bajar (no hay "me arrepiento");
// volver a presionar lo AGITA, para apurar a los demás. Con TODOS levantados se salta TODO el programa
// (va a su cierre: estática y la tele que se apaga). Los carteles quedan arriba hasta el final.
// Si el show tiene AVANCE RÁPIDO (entretiempo), el primer salto adelanta hasta ese punto; al llegar, los
// carteles bajan solos y se puede volver a votar para saltar el resto.
var _n = array_length(global.match.players_joined);
var _votes = 0;
for (var i = 0; i < _n; i++) {
    if (lobby_is_dummy(i)) skip_votes[i] = true;   // relleno de los atajos de prueba: ya votó
    if (get_player_input(i).jump_pressed) {
        if (!skip_votes[i]) skip_votes[i] = true;
        else hand_shake[i] = SKIP_SHAKE_FRAMES;
    }
    if (hand_shake[i] > 0) hand_shake[i]--;
    if (skip_votes[i]) _votes++;
    hand_pos[i] = approach(hand_pos[i], skip_votes[i] ? 1 : 0, SKIP_HAND_SPEED);
}
if (_n > 0 && _votes >= _n && runner.i < runner.skip_to && !runner.ff) {
    show_runner_skip(runner);
    audio_play_sfx(snd_pickup, 0.05, SFX_PRIORITY_HIGH);   // PLACEHOLDER: snd_skip_slap
    if (runner.ff) audio_sound_pitch(music, SHOW_FF_MUSIC_PITCH);   // la cinta acelerada: música aguda
}

var _was_ff = runner.ff;
show_runner_step(runner);
if (_was_ff && !runner.ff) {   // terminó el avance rápido: música normal y los carteles bajan
    audio_sound_pitch(music, 1);
    for (var _k = 0; _k < _n; _k++) { skip_votes[_k] = false; hand_shake[_k] = 0; }
}

// En el cierre (estática y la tele que se apaga, con o sin SKIP) la música se desvanece.
if (!music_fading && runner.i >= runner.skip_to) {
    music_fading = true;
    audio_sound_gain(music, 0, SHOW_MUSIC_FADE_MS);
}

net_show_beat(net_tag, runner);   // LAN: los clientes siguen este beat

if (runner.done) {
    var _finish = on_finish;
    instance_destroy();   // Clean Up corta la música
    _finish();
}
