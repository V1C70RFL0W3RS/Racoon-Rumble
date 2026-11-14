// La música del show no puede quedar sonando si el director desaparece (fin del show o cambio de room).
if (audio_is_playing(music)) audio_stop_sound(music);
