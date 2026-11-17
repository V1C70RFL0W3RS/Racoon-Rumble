// Director de un show a PANTALLA COMPLETA (presentación, entretiempo...). Se crea con un struct:
//   runner    → show_runner_create(...): qué se emite.
//   on_finish → function(): qué pasa al terminar (p. ej. empezar la partida).
// Mientras existe, los jugadores no se mueven (obj_player) y sus botones votan para saltar escenas.
if (!variable_instance_exists(id, "runner"))    runner = show_runner_create([new BeatProgram(tv_program_static, 1)]);
if (!variable_instance_exists(id, "on_finish")) on_finish = function() {};
// LAN: qué show es (net_show_create). En el cliente este director es una marioneta: toma el show que armó
// con la semilla del host y solo lo sigue (Step). Puede llegar antes que la semilla: lo vuelve a buscar.
if (!variable_instance_exists(id, "net_tag")) net_tag = "";
net_has_runner = !net_is_client();
if (net_is_client()) {
    var _r = net_show_runner(net_tag);
    if (_r != undefined) { runner = _r; net_has_runner = true; }
}

skip_votes = array_create(MAX_PLAYERS, false);   // quién tiene el cartel de SKIP levantado
hand_pos   = array_create(MAX_PLAYERS, 0);       // 0 = manito escondida, 1 = afuera del todo
hand_shake = array_create(MAX_PLAYERS, 0);       // frames que le quedan agitando el cartel (impaciencia)

// Cortina musical del noticiero, en loop, de fondo durante todo el show. Se desvanece en el cierre.
music = audio_play_sound(snd_tv_music, SFX_PRIORITY_NORMAL, true, global.settings.music_volume * SHOW_MUSIC_GAIN);
music_fading = false;
