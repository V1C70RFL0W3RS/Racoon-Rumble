/// @file scr_audio
/// Punto ÚNICO para reproducir sonidos. Así, cuando haya sonido por jugador, posicional
/// o en red, se cambia aquí y no en cada arma u objeto.
///
/// Reglas de mezcla (ver guia_audio.md en el Project):
///  - Lo FRECUENTE suena bajo; lo raro e importante (muerte, escopeta) suena fuerte. El nivel
///    de cada sonido viene ya fijado en su .wav: aquí no se compensa.
///  - Variar tono y volumen en cada reproducción reduce la fatiga por repetición.
///  - Limitar copias simultáneas evita que el volumen se dispare y se sature.

/// @desc Prepara el estado del audio. Se llama UNA vez en el Create de obj_game_manager,
///       después de settings_init.
function audio_init() {
    global.sfx_last_played = {};   // ms en que sonó por última vez cada sonido
    global.sfx_voices      = {};   // instancias vivas de cada sonido (para limitar copias)
    music_init();
}

/// @desc Reproduce un efecto de sonido.
///       - Si el MISMO sonido sonó hace menos de SFX_MIN_GAP_MS, no suena (6 perdigones
///         contra una pared = un solo golpe).
///       - Si ya hay SFX_MAX_VOICES copias sonando, corta la más vieja.
///       - Varía un poco tono y volumen para que repetirlo no canse.
///       - Si _snd es un ARRAY de sonidos, elige uno al azar (variantes del mismo evento).
///       - Si es undefined no hace nada (permite programar avisos antes de tener el .wav).
/// @param {Asset.GMSound|Array} _snd Sonido, o array de variantes, o undefined.
/// @param {Real} [_pitch_var] Variación máxima de tono (0.05 = ±5 %).
/// @param {Real} [_priority] Prioridad del canal: si se acaban los canales, se cortan
///        primero los de menor prioridad (la muerte usa SFX_PRIORITY_HIGH).
/// @param {Real} [_gain] Volumen relativo (1 = normal). P. ej. la TV del lobby suena más bajo.
/// @param {Bool} [_net] false = no se manda a los clientes LAN (lo que cada equipo reproduce por su cuenta).
/// @returns {Id.Sound} Instancia del sonido, o -1 si no sonó nada.
function audio_play_sfx(_snd, _pitch_var = 0.05, _priority = SFX_PRIORITY_NORMAL, _gain = 1, _net = true) {
    if (_snd == undefined) return -1;
    if (is_array(_snd)) _snd = _snd[irandom(array_length(_snd) - 1)];
    // LAN: suena también en los clientes. _net = false: sonidos que cada equipo ya hace solo (los shows de la TV).
    if (_net && net_is_host()) net_cosmetic(audio_play_sfx, [_snd, _pitch_var, _priority, _gain]);

    var _key  = string(_snd);
    var _last = global.sfx_last_played[$ _key];
    if (_last != undefined && current_time - _last < SFX_MIN_GAP_MS) return -1;
    global.sfx_last_played[$ _key] = current_time;

    // Copias vivas de este sonido: se descartan las que ya terminaron; si sobran, la más vieja se corta.
    var _voices = global.sfx_voices[$ _key] ?? [];
    for (var i = array_length(_voices) - 1; i >= 0; i--) {
        if (!audio_is_playing(_voices[i])) array_delete(_voices, i, 1);
    }
    if (array_length(_voices) >= SFX_MAX_VOICES) {
        audio_stop_sound(_voices[0]);
        array_delete(_voices, 0, 1);
    }

    var _vol  = global.settings.sfx_volume * _gain * random_range(1 - SFX_GAIN_VAR, 1);
    var _inst = audio_play_sound(_snd, _priority, false, _vol, 0,
                                 1 + random_range(-_pitch_var, _pitch_var));
    array_push(_voices, _inst);
    global.sfx_voices[$ _key] = _voices;
    return _inst;
}
// =============================================================================
// MÚSICA: un solo lugar, así el volumen de Opciones cambia en vivo lo que está sonando.
// Toda la música sale por un BUS propio (emisor): en la pausa se le pone un pasa-bajos y se oye
// "detrás de la pared", mientras los sonidos de la interfaz siguen claros.
// =============================================================================

/// @desc Bus y emisor de la música, filtro de la pausa y estado del director. Lo llama audio_init.
function music_init() {
    var _bus = audio_bus_create();
    var _em  = audio_emitter_create();
    audio_emitter_bus(_em, _bus);
    var _lpf = audio_effect_create(AudioEffectType.LPF2, { cutoff: MUSIC_OPEN_CUTOFF, q: 1, bypass: true });
    _bus.effects[0] = _lpf;
    global.music = { emitter: _em, bus: _bus, lpf: _lpf, id: "", inst: -1, layer: -1, fading: [], duck_until: -1 };
}

/// @desc Toca música en loop con volumen = Música de Opciones × _gain. Devuelve la instancia.
///       (La cortina de los shows; la música de fondo la elige el director: music_step.)
function audio_music_play(_snd, _gain = 1) {
    var _inst = audio_play_sound_on(global.music.emitter, _snd, true, SFX_PRIORITY_NORMAL,
                                    global.settings.music_volume * _gain);
    global.music_now = { inst: _inst, gain: _gain, fading: false };
    return _inst;
}

/// @desc Desvanece la música que suena (ya no la toca el volumen de Opciones).
function audio_music_fade(_ms) {
    var _m = global[$ "music_now"];
    if (_m == undefined) return;
    _m.fading = true;
    audio_sound_gain(_m.inst, 0, _ms);
}

/// @desc Aplica el volumen de Música de Opciones a lo que está sonando (cortina del show y música de fondo).
function audio_music_refresh() {
    var _m = global[$ "music_now"];
    if (_m != undefined && !_m.fading && audio_is_playing(_m.inst)) {
        audio_sound_gain(_m.inst, global.settings.music_volume * _m.gain, 0);
    }
    var _mu = global[$ "music"];
    if (_mu == undefined || _mu.id == "") return;
    var _th = music_themes()[$ _mu.id];
    music_apply_gain(_mu, _th);
}

/// @desc Volumen de lo que suena: base × energía de la pelea (si el tema tiene capa) y la capa frenética.
function music_apply_gain(_mu, _th) {
    if (_th[$ "layer"] == undefined) {
        if (audio_is_playing(_mu.inst)) audio_sound_gain(_mu.inst, music_target_gain(_th.gain), 0);
        return;
    }
    var _e = music_round_energy(current_time - global.round_fx.go_at);
    if (audio_is_playing(_mu.inst))  audio_sound_gain(_mu.inst, music_target_gain(_th.gain * lerp(MUSIC_CALM_MIN, 1, _e)), 0);
    if (audio_is_playing(_mu.layer)) audio_sound_gain(_mu.layer, music_target_gain(MUSIC_GAIN_ROUND_HOT * _e), 0);
}

// -----------------------------------------------------------------------------
// DIRECTOR DE MÚSICA DE FONDO (declarativo): cada Step mira el estado del juego y decide qué tema
// corresponde (music_wanted). Ninguna pantalla tiene que acordarse de prender o apagar música.
// DECISIÓN: un solo TEMA con un arreglo por momento (título, menú, casa, tienda, podio, pelea) para que el
// juego tenga identidad; si se pide el tema que ya suena NO se reinicia (sigue donde iba).
// LAN: cada equipo decide con el estado que ya recibe del host; no se manda nada por la red.
// -----------------------------------------------------------------------------

/// @desc Temas de fondo: sonido, volumen relativo y capa tensa opcional (mismo largo y tempo, en sincronía).
function music_themes() {
    static _t = {
        title:  { snd: snd_mus_title,  gain: MUSIC_GAIN_TITLE, loop_start: MUSIC_TITLE_LOOP_S },   // fanfarria + loop
        menu:   { snd: snd_mus_menu,   gain: MUSIC_GAIN_MENU },
        lobby:  { snd: snd_mus_lobby,  gain: MUSIC_GAIN_LOBBY },
        shop:   { snd: snd_mus_shop,   gain: MUSIC_GAIN_SHOP },
        podium: { snd: snd_mus_podium, gain: MUSIC_GAIN_PODIUM },
        // La pelea entra de GOLPE en el ¡YA! (sin fundido: sigue el compás del 3-2-1) con la capa frenética encima.
        round:  { snd: snd_mus_round,  gain: ROUND_MUSIC_GAIN, layer: snd_mus_round_hot, fade_in: 0 },
    };
    return _t;
}

function music_target_gain(_gain) { return global.settings.music_volume * _gain; }

/// @desc Regla pura: qué tema va según un resumen del estado (así se prueba sin cambiar de room).
///       _s: { intro, title, shop, show, place: "menu"|"lobby"|"podium"|"map"|"", playing }
function music_pick(_s) {
    if (_s.intro) return _s.title ? "title" : "";   // el cuarto oscuro va en silencio; el título con el tema
    if (_s.shop) return "shop";                      // la teletienda (después de la partida o desde el menú)
    if (_s.show) return "";                          // el show de la tele trae su cortina (snd_tv_music)
    switch (_s.place) {
        case "menu":   return "menu";
        case "lobby":  return "lobby";
        case "podium": return "podium";
        case "map":    return _s.playing ? "round" : "";   // la cuenta 3-2-1 y el cartel del ganador sin música
    }
    return "";
}

/// @desc Energía de la pelea (1 = frenética, 0 = calmada) según cuánto lleva la ronda desde el ¡YA!.
///       DECISIÓN (pedido del usuario): arranca frenética con el 3-2-1 y se va calmando si la ronda dura mucho.
function music_round_energy(_ms) {
    return 1 - clamp((_ms - MUSIC_CALM_AFTER_MS) / MUSIC_CALM_FADE_MS, 0, 1);
}

/// @desc El tema que corresponde AHORA (lee el estado real del juego).
function music_wanted() {
    var _b  = global[$ "boot_intro"];
    var _st = global.match[$ "state"] ?? -1;
    var _place = "";
    if (room == rm_menu) _place = "menu";
    else if (room == rm_lobby) _place = "lobby";
    else if (room == rm_podium) _place = "podium";
    else if (string_starts_with(room_get_name(room), "rm_map_")) _place = "map";
    return music_pick({
        intro: _b != undefined && !_b.done, title: _b != undefined && _b.title_at >= 0,
        shop: global[$ "shop"] != undefined, show: instance_exists(obj_show_director),
        place: _place, playing: _st == MATCH_STATE.PLAYING,
    });
}

/// @desc Cambia al tema _id ("" = silencio) con fundido. Si ya suena ese tema no hace nada. Devuelve la instancia.
function music_set(_id) {
    var _mu = global.music;
    if (_id == _mu.id && (_id == "" || audio_is_playing(_mu.inst))) return _mu.inst;
    // El que sonaba se va de a poco (y se corta del todo al terminar el fundido: music_step).
    for (var i = 0; i < 2; i++) {
        var _old = (i == 0) ? _mu.inst : _mu.layer;
        if (!audio_is_playing(_old)) continue;
        audio_sound_gain(_old, 0, MUSIC_FADE_MS);
        array_push(_mu.fading, { inst: _old, until: current_time + MUSIC_FADE_MS });
    }
    _mu.id = _id; _mu.inst = -1; _mu.layer = -1;
    if (!(global[$ "selftest_running"] ?? false)) show_debug_message("música: \"" + _id + "\"");   // se ve en el registro
    if (_id == "") return -1;
    var _th = music_themes()[$ _id];
    var _fade = _th[$ "fade_in"] ?? MUSIC_FADE_MS;
    _mu.inst = audio_play_sound_on(_mu.emitter, _th.snd, true, SFX_PRIORITY_NORMAL, _fade > 0 ? 0 : music_target_gain(_th.gain));
    if (_fade > 0) audio_sound_gain(_mu.inst, music_target_gain(_th.gain), _fade);
    if (_th[$ "loop_start"] != undefined) audio_sound_loop_start(_mu.inst, _th.loop_start);   // la intro no se repite
    // La capa arranca JUNTO con el tema (mismo frame): así quedan en compás.
    if (_th[$ "layer"] != undefined) {
        _mu.layer = audio_play_sound_on(_mu.emitter, _th.layer, true, SFX_PRIORITY_NORMAL, 0);
        music_apply_gain(_mu, _th);
    }
    return _mu.inst;
}

/// @desc Habla un presentador (un blip de su voz): la música se corre para que se entienda (music_step la baja).
function music_duck() {
    global.music.duck_until = current_time + MUSIC_DUCK_HOLD_MS;
}

/// @desc Regla pura del "corrimiento" de la música: volumen del bus en el próximo Step.
function music_duck_next(_cur, _talking) {
    return _talking ? max(MUSIC_DUCK_GAIN, _cur - MUSIC_DUCK_DOWN) : min(1, _cur + MUSIC_DUCK_UP);
}

/// @desc Step (obj_game_manager): tema según el estado, capa tensa, fundidos que terminaron y filtro de la pausa.
function music_step() {
    var _mu = global.music;
    music_set(music_wanted());
    if (audio_is_playing(_mu.layer)) music_apply_gain(_mu, music_themes()[$ _mu.id]);   // la pelea se calma de a poco
    for (var i = array_length(_mu.fading) - 1; i >= 0; i--) {
        if (current_time < _mu.fading[i].until) continue;
        audio_stop_sound(_mu.fading[i].inst);
        array_delete(_mu.fading, i, 1);
    }
    // Presentadores hablando: baja TODO el bus de música (la cortina del show y la de fondo), no los efectos.
    _mu.bus.gain = music_duck_next(_mu.bus.gain, current_time < _mu.duck_until);
    // Pausa: el filtro baja de a poco; con el filtro del todo abierto se apaga (no gasta nada).
    var _lpf = _mu.lpf;
    var _goal = pause_is_open() ? MUSIC_PAUSE_CUTOFF : MUSIC_OPEN_CUTOFF;
    var _cut  = lerp(_lpf.cutoff, _goal, MUSIC_CUTOFF_SPEED);
    if (abs(_cut - _goal) < 5) _cut = _goal;
    _lpf.cutoff = _cut;
    _lpf.bypass = (_cut >= MUSIC_OPEN_CUTOFF);
}
