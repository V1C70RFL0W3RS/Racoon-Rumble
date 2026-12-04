"""MÚSICA DE FONDO de Racoon Rumble: un mini tracker chiptune (onda cuadrada, triangular y ruido) hecho a medida.
Un solo TEMA (melodía + acordes, secciones A y B) y un ARREGLO por momento del juego, así todo suena a lo mismo:
  snd_mus_title     : pantalla de título (PRESIONÁ START), a lo consola de 8 bits (pedido del usuario): solo 2 cuadradas,
                      triangular y ruido, acordes que "tiemblan" (arpegio rapidísimo), eco falso con un canal repetido.
                      Empieza con una FANFARRIA que suena una sola vez; el loop arranca después (MUSIC_TITLE_LOOP_S en scr_config).
  snd_mus_menu      : menú: mismo estilo 8 bits, tranquilo, como una pantalla de "elegir partida".
  snd_mus_lobby     : la casa: versión relajada, saltarina (con swing).
  snd_mus_shop      : teletienda: jingle de comercial (órgano y "um-pa").
  snd_mus_podium    : podio: fiesta del campeón (rápida, palmas y un "¡hey!" del público).
  snd_mus_round     : la pelea: 150 BPM en Do, igual que el 3-2-1 (24 cuadros por número = 150 BPM; Do-Mi-Sol y ¡YA!
                      en el Do de arriba): arranca en el ¡YA! y sigue el compás de la cuenta.
  snd_mus_round_hot : CAPA FRENÉTICA (mismo largo y tempo, platillo en el ¡YA!): suena a full al empezar y el juego
                      la baja de a poco si la ronda dura mucho.
  snd_tv_music      : cortina del noticiero = previa de torneo: base con empuje, bajo que camina y golpes de bronces
                      en los acentos, sin melodía continua. En el juego BAJA sola mientras habla un presentador.
  CORTOS (mono, no loop; se reemplazan con importar_fx.py reemplazar):
  snd_tv_jingle     : la cortinita del noticiero = las 4 primeras notas del tema + acorde que tiembla.
  snd_round_win     : fanfarria del ganador de la ronda, con el comienzo del tema.
  snd_round_draw    : empate: el comienzo del tema que se tuerce hacia abajo ("wa-wa-waaa").
Cada tema es un LOOP perfecto: lo que se pasa del final (colas, eco) vuelve a entrar por el principio.
Uso: python -I Doc/arte/sonidos/musica.py <carpeta_salida> [funcion ...]   (sin funciones: todos los del juego)
     después: python -I Doc/arte/importar_fx.py musica <snd_nombre> <carpeta_salida>/<snd_nombre>.wav (por cada uno)"""
import sys, os, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 32000
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)   # siempre el mismo ruido: el WAV sale igual cada vez

# ----------------------------------------------------------------------------------------------------------
# EL TEMA (datos). Melodía en CORCHEAS: 8 por compás. "-" = sigue la nota anterior, "." = silencio.
# ----------------------------------------------------------------------------------------------------------
MEL_A = """E5 G5 A5 G5 E5 - C5 D5 | E5 - D5 C5 A4 - - . | E5 G5 A5 C6 B5 A5 G5 E5 | G5 - - . . . . . |
           A5 G5 E5 G5 A5 - C6 A5 | G5 E5 D5 C5 D5 - E5 - | F5 E5 D5 C5 D5 E5 G5 - | C5 - - - . . G4 B4"""
MEL_B = """A5 - C6 - B5 A5 G5 E5 | F5 - A5 - G5 F5 E5 D5 | E5 - G5 - C6 B5 A5 G5 | G5 A5 B5 - D6 - B5 G5 |
           A5 - C6 - B5 A5 G5 E5 | F5 - A5 - G5 F5 E5 D5 | E5 G5 C6 E6 D6 C6 B5 A5 | G5 - - - . . . ."""
# Acordes: uno por medio compás (dos por compás).
CH_A = "C C Am Am F F G G F F C C Dm G C C"
CH_B = "Am Am F F C C G G Am Am F F C C G G"
CHORDS = {"C": [48, 52, 55], "Am": [45, 48, 52], "F": [41, 45, 48], "G": [43, 47, 50], "Dm": [38, 41, 45]}
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(tok):
    n = NOTE[tok[0]] + (1 if "#" in tok else 0) - (1 if "b" in tok[1:] else 0)
    return n + 12 * (int(tok[-1]) + 1)


def parse_mel(txt, step):
    """Lista de (inicio en pasos, largo en pasos, midi)."""
    toks = [t for t in txt.replace("|", " ").split()]
    out = []
    for i, t in enumerate(toks):
        if t == "-" and out and out[-1][0] + out[-1][1] == i: out[-1] = (out[-1][0], out[-1][1] + 1, out[-1][2])
        elif t not in "-.": out.append((i, 1, midi(t)))
    return [(a * step, b * step, m) for a, b, m in out]


def hz(m): return 440.0 * 2 ** ((m - 69) / 12)


# ----------------------------------------------------------------------------------------------------------
# INSTRUMENTOS
# ----------------------------------------------------------------------------------------------------------
def env(n, a, d, s, r):
    """ADSR en muestras (a, d, r en segundos; s = nivel de sostén). El release va dentro del largo."""
    e = np.full(n, s, float)
    na, nd, nr = int(a * SR), int(d * SR), min(n, int(r * SR))
    if na: e[:na] = np.linspace(0, 1, na, endpoint=False)[:n]
    if nd and na < n: e[na:na + nd] = np.linspace(1, s, nd)[:max(0, n - na)]
    if nr: e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def osc(kind, f, sec, duty=0.5, vib=0.0, slide=0.0):
    n = max(1, int(sec * SR))
    t = np.arange(n) / SR
    fi = f * (1 + vib * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - 0.12) * 6, 0, 1)) * (1 + slide * np.exp(-t * 40))
    ph = np.cumsum(fi) / SR
    p = ph % 1.0
    if kind == "pulse": return np.where(p < duty, 1.0, -1.0)
    if kind == "tri": return 2 * np.abs(2 * p - 1) - 1
    return np.sin(2 * np.pi * ph)


def inst_note(kind, m, sec, gain, duty=0.5, adsr=(0.004, 0.08, 0.6, 0.03), vib=0.0, detune=0.0):
    y = osc(kind, hz(m), sec, duty, vib)
    if detune: y = 0.6 * y + 0.4 * osc(kind, hz(m) * (1 + detune), sec, duty, vib)
    return y * env(len(y), *adsr) * gain


def shimmer(ms, sec, gain, duty=0.125, rate=0.02, adsr=(0.002, 0.1, 0.6, 0.03)):
    """Acorde de consola vieja: un solo canal salta entre las notas del acorde cada `rate` segundos."""
    n = max(1, int(sec * SR))
    t = np.arange(n) / SR
    f = np.array([hz(m) for m in ms])[(t / rate).astype(int) % len(ms)]
    p = (np.cumsum(f) / SR) % 1.0
    return np.where(p < duty, 1.0, -1.0) * env(n, *adsr) * gain


def kick(g=1.0):
    n = int(0.16 * SR)
    return np.sin(2 * np.pi * np.cumsum(np.geomspace(170, 42, n)) / SR) * env(n, 0.001, 0.15, 0.0, 0.0) * g


def snare(g=1.0):
    n = int(0.14 * SR)
    nz = rng.uniform(-1, 1, n)
    return (nz * 0.8 + osc("tri", 185, n / SR) * 0.5) * np.exp(-np.arange(n) / SR * 24) * g


def hat(g=1.0, open_=False):
    n = int((0.16 if open_ else 0.035) * SR)
    nz = np.diff(rng.uniform(-1, 1, n + 1))
    return nz * np.exp(-np.arange(n) / SR * (14 if open_ else 90)) * g


def clap(g=1.0):
    n = int(0.12 * SR)
    nz = np.diff(rng.uniform(-1, 1, n + 1)) * 0.7
    e = np.exp(-np.arange(n) / SR * 30)
    for k in (0.008, 0.016): e[:int(k * SR)] *= 0.5 + 0.5 * (np.arange(int(k * SR)) % 200 < 100)
    return nz * e * g


def crash(g=1.0):
    n = int(1.2 * SR)
    return np.diff(rng.uniform(-1, 1, n + 1)) * np.exp(-np.arange(n) / SR * 3.2) * g


DRUM = {"K": lambda: kick(0.9), "k": lambda: kick(0.55), "S": lambda: snare(0.6), "s": lambda: snare(0.3),
        "H": lambda: hat(0.32), "h": lambda: hat(0.16), "O": lambda: hat(0.25, True), "C": lambda: clap(0.5),
        "X": lambda: crash(0.35)}


# ----------------------------------------------------------------------------------------------------------
# EL MEZCLADOR: pistas con paneo y eco, todo CIRCULAR (loop perfecto)
# ----------------------------------------------------------------------------------------------------------
class Song:
    def __init__(self, bpm, bars, swing=0.0, key=0, intro_bars=0, oneshot=False):
        self.beat = 60 / bpm
        self.bars, self.swing, self.key = bars, swing, key
        self.off = intro_bars * 4                                   # las piezas del loop van después de la intro
        self.L = int(round((bars + intro_bars) * 4 * self.beat * SR))
        self.loop0 = int(round(self.off * self.beat * SR))          # muestra donde arranca el loop
        self.oneshot = oneshot
        if oneshot: self.L += SR                                     # corto: lugar para la cola (no se envuelve)
        self.tracks = []   # (mono, pan, eco)

    def track(self, pan=0.0, echo=0.0, lp=None):
        buf = np.zeros(self.L)
        self.tracks.append([buf, pan, echo, lp])
        return buf

    def t(self, beats):
        """Beats → segundos, con swing en las semicorcheas/corcheas impares (contratiempo)."""
        b = beats + self.off
        if self.swing and abs(b % 1 - 0.5) < 1e-6: b += self.swing * 0.5   # corchea del contratiempo atrasada
        return b * self.beat

    def put(self, buf, sig, beats):
        i = int(round(self.t(beats) * SR))
        n = len(sig)
        idx = np.arange(n) + i
        over = idx >= self.L                                         # lo que se pasa vuelve al INICIO DEL LOOP
        idx[over] = self.loop0 + (idx[over] - self.L) % (self.L - self.loop0)
        np.add.at(buf, idx, sig)

    def chord_at(self, half, section):
        names = (CH_A if section == "A" else CH_B).split()
        return names[half % len(names)]

    def render(self, name, gain=1.0):
        left, right = np.zeros(self.L), np.zeros(self.L)
        for buf, pan, echo, lp in self.tracks:
            y = buf
            assert not (self.loop0 and (lp or echo)), "con intro: sin filtro ni eco circular"
            if lp:   # pasa-bajos sin costura: se filtra dos vueltas y se queda con la segunda
                sos = butter(2, lp, fs=SR, output="sos")
                y = sosfilt(sos, np.tile(y, 2))[self.L:]
            if echo:   # eco de 3 corcheas con rebote izquierda/derecha
                d = int(self.beat * 0.75 * SR)
                el, er = np.zeros(self.L), np.zeros(self.L)
                for k in range(1, 6):
                    tap = np.roll(y, k * d) * echo ** k
                    if k % 2: er += tap
                    else: el += tap
            else: el = er = 0
            gl, gr = np.sqrt((1 - pan) / 2), np.sqrt((1 + pan) / 2)
            left += y * gl + el
            right += y * gr + er
        st = np.stack([left, right], 1)
        if self.oneshot:   # corto: mono, sin el silencio del final, con un fundido mínimo
            st = st.mean(1, keepdims=True)
            loud = np.nonzero(np.abs(st[:, 0]) > 1e-3)[0]
            st = st[:loud[-1] + 1] if len(loud) else st
            st[-200:] *= np.linspace(1, 0, min(200, len(st)))[:, None]
        st = st / (np.sqrt(np.mean(st ** 2)) + 1e-9) * 0.16 * gain   # mismo volumen percibido en todos los temas
        st = np.tanh(st * 1.3) / 1.3                                  # recorta los picos suave
        st = np.clip(st, -0.98, 0.98)
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
            w.setnchannels(st.shape[1]); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((st * 32767).astype("<i2").tobytes())
        if self.oneshot:
            print("ok:", name, "%.2f s (corto)" % (len(st) / SR))
        elif self.loop0:   # el juego lee dónde empieza el loop (scr_audio, music_themes)
            print("ok:", name, "%.1f s, loop desde %.4f s" % (self.L / SR, self.loop0 / SR))
        else:
            print("ok:", name, "%.1f s" % (self.L / SR))


# ----------------------------------------------------------------------------------------------------------
# PIEZAS DE ARREGLO (se reusan entre temas)
# ----------------------------------------------------------------------------------------------------------
def sections(song):
    """Secciones del tema según el largo: 8 compases = A; 16 = A + B."""
    return ["A"] if song.bars == 8 else ["A", "B"]


def add_melody(song, buf, kind="pulse", duty=0.5, gain=0.3, octave=0, adsr=(0.004, 0.06, 0.7, 0.04),
               vib=0.004, staccato=1.0, detune=0.0, delay=0.0):
    for si, sec in enumerate(sections(song)):
        for st, ln, m in parse_mel(MEL_A if sec == "A" else MEL_B, 0.5):
            dur = ln * song.beat * staccato * 0.95
            song.put(buf, inst_note(kind, m + 12 * octave + song.key, dur, gain, duty, adsr, vib, detune),
                     si * 32 + st + delay)


def add_drums(song, buf, bar_patterns, fill=None):
    """bar_patterns: lista de compases en 16avos ('K..hS..h...'); se repite. fill: último compás de cada 4."""
    for bar in range(song.bars):
        pat = bar_patterns[bar % len(bar_patterns)]
        if fill and bar % 4 == 3: pat = fill
        for k, c in enumerate(pat.replace(" ", "")):
            if c in DRUM: song.put(buf, DRUM[c](), bar * 4 + k / 4)


def add_bass(song, buf, pattern, gain=0.5, kind="tri", duty=0.5):
    """pattern: por compás en corcheas, números = grado del acorde (0 raíz, 1 tercera, 2 quinta, 8 raíz+octava), '.' nada."""
    toks = pattern.split()
    for bar in range(song.bars):
        sec = sections(song)[bar // 8]
        for k, tk in enumerate(toks):
            if tk == ".": continue
            beat = bar * 4 + k * 4 / len(toks)
            ch = CHORDS[song.chord_at(((bar % 8) * 2 + int(k * 2 / len(toks))), sec)]
            m = ch[0] + 12 if tk == "8" else ch[int(tk)]
            m -= 12
            dur = 4 / len(toks) * song.beat * 0.9
            song.put(buf, inst_note(kind, m + song.key, dur, gain, duty, (0.003, 0.05, 0.8, 0.02)), beat)


def add_arp(song, buf, per_bar=16, gain=0.1, duty=0.25, octave=1, kind="pulse", order=(0, 1, 2), decay=0.6):
    for bar in range(song.bars):
        sec = sections(song)[bar // 8]
        for k in range(per_bar):
            ch = CHORDS[song.chord_at((bar % 8) * 2 + int(k * 2 / per_bar), sec)]
            m = ch[order[k % len(order)]] + 12 * octave
            dur = 4 / per_bar * song.beat * 0.85
            song.put(buf, inst_note(kind, m + song.key, dur, gain, duty, (0.002, dur * decay, 0.15, 0.01)), bar * 4 + k * 4 / per_bar)


def add_shimmer(song, buf, gain=0.07, octave=1, per_bar=4, duty=0.125, staccato=0.8):
    """Acordes 'temblando' (arpegio rapidísimo) per_bar golpes por compás."""
    for bar in range(song.bars):
        sec = sections(song)[bar // 8]
        for k in range(per_bar):
            ch = CHORDS[song.chord_at((bar % 8) * 2 + int(k * 2 / per_bar), sec)]
            dur = 4 / per_bar * song.beat * staccato
            song.put(buf, shimmer([m + 12 * octave + song.key for m in ch], dur, gain, duty), bar * 4 + k * 4 / per_bar)


def add_pad(song, buf, gain=0.07, duty=0.125, octave=1, hits=2, adsr=(0.06, 0.3, 0.7, 0.2)):
    """Acordes sostenidos (hits por compás)."""
    for bar in range(song.bars):
        sec = sections(song)[bar // 8]
        for h in range(hits):
            ch = CHORDS[song.chord_at((bar % 8) * 2 + int(h * 2 / hits), sec)]
            dur = 4 / hits * song.beat * 0.95
            for m in ch:
                song.put(buf, inst_note("pulse", m + 12 * octave + song.key, dur, gain, duty, adsr, 0.003), bar * 4 + h * 4 / hits)


# ----------------------------------------------------------------------------------------------------------
# ARREGLOS (uno por momento del juego)
# ----------------------------------------------------------------------------------------------------------
def title():
    """Pantalla de título 8 bits: fanfarria de 2 compases (una vez) y el tema A en loop, como marcha."""
    s = Song(150, 8, intro_bars=2)
    p1, p2, tr, nz = s.track(-0.15), s.track(0.15), s.track(0.0), s.track(0.0)
    # FANFARRIA (antes del loop: s.off = 0 mientras se escribe)
    off, s.off = s.off, 0
    for k, m in enumerate([55, 60, 64, 67, 72, 76]):                       # sube de a saltos: ta-ta-ta-ta-ta-ta
        s.put(p1, inst_note("pulse", m + 12, s.beat * 0.22, 0.32, 0.25, (0.002, 0.05, 0.7, 0.02)), k * 0.25)
        s.put(p2, inst_note("pulse", m, s.beat * 0.22, 0.16, 0.5, (0.002, 0.05, 0.7, 0.02)), k * 0.25)
    s.put(p1, shimmer([84, 88, 91], s.beat * 2.4, 0.3, 0.25, 0.025, (0.002, 0.3, 0.7, 0.3)), 2)   # ¡TAAAN! que tiembla
    s.put(p2, inst_note("pulse", 72, s.beat * 2.4, 0.18, 0.5, (0.002, 0.3, 0.7, 0.3), 0.006), 2)
    s.put(tr, inst_note("tri", 36, s.beat * 2.4, 0.6, adsr=(0.002, 0.3, 0.8, 0.2)), 2)
    for k in range(8): s.put(nz, snare(0.22 + 0.04 * k), 5.5 + k * 0.25)    # redoble que crece
    s.put(tr, inst_note("tri", 43, s.beat * 0.45, 0.6), 7.5)
    s.off = off
    # EL LOOP: melodía (cuadrada 25 %), eco falso (cuadrada 12,5 % una semicorchea después), bajo triangular, ruido
    add_melody(s, p1, duty=0.25, gain=0.32, vib=0.0, adsr=(0.002, 0.05, 0.75, 0.02))
    add_melody(s, p2, duty=0.125, gain=0.11, vib=0.0, adsr=(0.002, 0.05, 0.75, 0.02), delay=0.25)
    add_shimmer(s, p2, 0.06, 1, 8, staccato=0.45)
    add_bass(s, tr, "0 8 0 8 2 8 0 8", 0.6)
    add_drums(s, nz, ["K...S...K.K.S...", "K...S...K.K.S.SS"], fill="K.S.S.S.SSSSSSSS")
    s.render("snd_mus_title")


def menu():
    """Menú 8 bits tranquilo: acordes que tiemblan, melodía suave con su eco falso, bajo triangular en negras."""
    s = Song(112, 16)
    p1, p2, tr, nz = s.track(-0.15), s.track(0.15), s.track(0.0), s.track(0.0)
    add_melody(s, p1, duty=0.5, gain=0.24, vib=0.005, adsr=(0.01, 0.12, 0.6, 0.06), staccato=0.9)
    add_melody(s, p1, duty=0.5, gain=0.08, vib=0.005, adsr=(0.01, 0.12, 0.6, 0.06), staccato=0.9, delay=0.375)
    add_shimmer(s, p2, 0.07, 0, 4, staccato=0.6)
    add_bass(s, tr, "0 . 2 . 8 . 2 .", 0.5)
    add_drums(s, nz, ["h...h...h...h.h.", "h...h...h...hhh."])
    s.render("snd_mus_menu", 0.85)


def lobby():
    s = Song(116, 16, swing=0.33, key=2)
    add_melody(s, s.track(0.1, 0.3), duty=0.5, gain=0.3, staccato=0.75, adsr=(0.003, 0.08, 0.5, 0.03))
    add_bass(s, s.track(0.0), "0 . 2 . 8 . 2 .", 0.55)
    st = s.track(-0.35, 0.0, 5000)   # acordes cortos en el contratiempo
    for bar in range(s.bars):
        for k in (1, 3, 5, 7):
            ch = CHORDS[s.chord_at((bar % 8) * 2 + k // 4, sections(s)[bar // 8])]
            for m in ch: s.put(st, inst_note("pulse", m + 12 + s.key, s.beat * 0.3, 0.06, 0.25, (0.002, 0.08, 0.2, 0.02)), bar * 4 + k * 0.5)
    add_drums(s, s.track(), ["K.h.C.h.K.hKC.h.", "K.h.C.h.K.h.C.hh"])
    s.render("snd_mus_lobby", 0.9)


def shop():
    s = Song(124, 8, swing=0.2, key=5)
    add_melody(s, s.track(0.0, 0.2, 6000), duty=0.5, gain=0.26, detune=0.004, staccato=0.85, vib=0.008)
    add_bass(s, s.track(0.0), "0 . 2 . 0 . 2 .", 0.5)
    om = s.track(0.3, 0.0, 5000)     # "um-pa": el acorde en 2 y 4
    for bar in range(s.bars):
        for k in (1, 3):
            ch = CHORDS[s.chord_at((bar % 8) * 2 + k // 2, "A")]
            for m in ch: s.put(om, inst_note("pulse", m + 12 + s.key, s.beat * 0.45, 0.07, 0.5, (0.003, 0.1, 0.4, 0.03)), bar * 4 + k)
    add_arp(s, s.track(-0.4, 0.3), 8, 0.08, 0.5, 2, "tri", (0, 2, 1, 2), 0.5)   # "vibráfono"
    add_drums(s, s.track(), ["k...s...k.k.s...", "k...s...k...s.hh"])
    s.render("snd_mus_shop", 0.85)


def round_():
    def base():
        return Song(150, 16, key=0)   # tempo y tono del 3-2-1 (scr_round_intro)
    s = base()
    add_melody(s, s.track(0.0, 0.22), duty=0.5, gain=0.3, adsr=(0.003, 0.05, 0.7, 0.03))
    add_bass(s, s.track(0.0), "0 8 0 8 0 8 0 8", 0.55)
    add_arp(s, s.track(0.3, 0.0, 6000), 16, 0.07, 0.25, 0)
    add_drums(s, s.track(), ["K.h.S.hKK.h.S.h.", "K.h.S.h.K.hKS.hh"], fill="K.h.S.hKS.ssSSSS")
    s.render("snd_mus_round")
    # CAPA TENSA: mismo largo y tempo; se toca encima, en sincronía.
    h = base()
    add_arp(h, h.track(-0.4, 0.2, 7000), 16, 0.06, 0.125, 2, order=(2, 1, 0, 1))
    add_bass(h, h.track(0.0, 0.0, 3000), "0 0 0 0 0 0 0 0", 0.35, "pulse", 0.5)
    add_drums(h, h.track(0.2), ["hhhHhhhHhhhHhhhH", "hhhHhhhHhhhHhhOH"], fill="hhhHhhhHSsSsSSSS")
    add_drums(h, h.track(), ["K.......K......."])   # bombo extra: más empuje
    h.put(h.tracks[-1][0], crash(0.45), 0)              # platillo justo en el ¡YA!
    h.render("snd_mus_round_hot", 0.6)


def timpani(m, g=0.6):
    """Timbal 8 bits: triangular que cae un poco de tono, con golpe de ruido."""
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    ph = np.cumsum(hz(m) * (1 + 0.25 * np.exp(-t * 30))) / SR
    y = (2 * np.abs(2 * (ph % 1) - 1) - 1) * np.exp(-t * 7) + rng.uniform(-1, 1, n) * np.exp(-t * 60) * 0.3
    return y * g


def brass(ms, sec, gain, adsr=(0.01, 0.12, 0.7, 0.06)):
    """'Bronces' 8 bits: acorde con dos cuadradas un poquito desafinadas entre sí (más gordo)."""
    y = 0
    for m in ms:
        y = y + inst_note("pulse", m, sec, gain, 0.5, adsr, 0.0, 0.005) + inst_note("pulse", m, sec, gain * 0.5, 0.25, adsr)
    return y


def tom(m, g=0.7, sec=0.5):
    """Tambor grande: triangular que cae de tono, larga, con golpe de ruido."""
    n = int(sec * SR)
    t = np.arange(n) / SR
    ph = np.cumsum(hz(m) * (1 + 0.6 * np.exp(-t * 18))) / SR
    y = (2 * np.abs(2 * (ph % 1) - 1) - 1) * np.exp(-t * 5) + rng.uniform(-1, 1, n) * np.exp(-t * 40) * 0.35
    return y * g


def news():
    """Cortina del noticiero = PREVIA DE TORNEO (elegida por el usuario entre 2 candidatas): como la tele deportiva: base rítmica con empuje, bajo que camina y golpes de
    bronces en los acentos, SIN melodía continua; cada 4 compases un redoble y un golpe que suben la tensión.
    En el juego la música baja sola mientras habla un presentador."""
    s = Song(128, 8)
    dr, bs, br, cr = s.track(0.0), s.track(0.0), s.track(0.0), s.track(0.0)
    add_drums(s, dr, ["K.h.S.hKK.h.S.h.", "K.h.S.h.K.hKS.hh"], fill="K.h.S.hKSsSsSSSS")
    add_bass(s, bs, "0 0 2 0 8 0 2 1", 0.5)
    for bar in range(s.bars):
        ch = CHORDS[s.chord_at((bar % 8) * 2, "A")]
        for at, ln in ((0, 0.4), (1.5, 0.3), (2.5, 0.3)) if bar % 4 != 3 else ((0, 0.4), (1.5, 0.3)):
            s.put(br, brass([m + 12 for m in ch], s.beat * ln, 0.07), bar * 4 + at)
        if bar % 4 == 3:   # crece hacia el compás siguiente
            s.put(br, brass([m + 12 for m in ch], s.beat * 1.4, 0.07, (0.5, 0.1, 1.0, 0.05)), bar * 4 + 2.5)
        if bar % 4 == 0: s.put(cr, crash(0.3), bar * 4)
    s.render("snd_tv_music", 0.85)


def news_epico():
    """Candidata DESCARTADA por el usuario (ganó la previa); queda por si sirve para otro momento (p. ej. la final):
    épico de película, tambores grandes, acordes largos de bronces, más lento. No se genera (no está en la lista de abajo)."""
    s = Song(90, 8)
    dr, br, bs, cr = s.track(0.0), s.track(0.0, 0.25), s.track(0.0), s.track(0.0)
    for bar in range(s.bars):
        ch = CHORDS[s.chord_at((bar % 8) * 2, "B")]
        for at, g in ((0, 0.8), (1.5, 0.5), (2, 0.7), (3.5, 0.45)):
            s.put(dr, tom(ch[0] - 24 + (12 if ch[0] - 24 < 33 else 0), g), bar * 4 + at)
        s.put(dr, snare(0.35), bar * 4 + 2)
        s.put(br, brass([m + 12 for m in ch] + [ch[0]], s.beat * 3.8, 0.05, (0.35, 0.3, 0.9, 0.4)), bar * 4)
        s.put(bs, inst_note("tri", ch[0] - 12, s.beat * 3.8, 0.5, adsr=(0.05, 0.3, 0.8, 0.3)), bar * 4)
        if bar % 4 == 3:
            for k in range(8): s.put(dr, tom(ch[0] - 24 + (12 if ch[0] - 24 < 33 else 0), 0.2 + 0.07 * k, 0.25), bar * 4 + 2 + k * 0.25)
        if bar % 4 == 0: s.put(cr, crash(0.35), bar * 4)
    s.render("snd_tv_music_epico_desc", 0.85)


def podium():
    """PODIO = fiesta del campeón (elegida por el usuario entre 2 candidatas; la ceremonia y la fanfarria lenta no): rápida y alegre, palmas, el tema con una cuadrada brillante y un
    ¡hey! de público (ruido con forma de grito) cada 4 compases."""
    s = Song(140, 8)
    m1, bs, dr, hy = s.track(0.0, 0.2), s.track(0.0), s.track(0.0), s.track(0.0)
    add_melody(s, m1, duty=0.25, gain=0.3, adsr=(0.003, 0.06, 0.7, 0.03), staccato=0.8)
    add_bass(s, bs, "0 8 0 8 2 8 0 8", 0.55)
    add_shimmer(s, m1, 0.04, 1, 8, staccato=0.4)
    add_drums(s, dr, ["K.h.CChKK.h.CCh.", "K.h.CCh.K.hKCChh"], fill="K.CCK.CCSsSsSSSS")
    for bar in range(0, s.bars, 4):
        n = int(0.25 * SR)
        t = np.arange(n) / SR
        hey = np.diff(rng.uniform(-1, 1, n + 1)) * np.sin(2 * np.pi * 350 * t) ** 2 * env(n, 0.01, 0.1, 0.6, 0.12)
        s.put(hy, hey * 0.35, bar * 4 + 3)
    s.render("snd_mus_podium", 0.9)


MOTIF = [76, 79, 81, 79]   # E5 G5 A5 G5: las 4 primeras notas del tema (lo que más se reconoce)


def jingle():
    s = Song(180, 1, oneshot=True)
    a, b, t = s.track(), s.track(), s.track()
    for k, m in enumerate(MOTIF):
        s.put(a, inst_note("pulse", m, s.beat * 0.45, 0.32, 0.25, (0.002, 0.05, 0.7, 0.02)), k * 0.5)
        s.put(b, inst_note("pulse", m - 12, s.beat * 0.45, 0.14, 0.5, (0.002, 0.05, 0.7, 0.02)), k * 0.5)
    s.put(a, shimmer([84, 88, 91], 0.55, 0.3, 0.25, 0.025, (0.002, 0.15, 0.6, 0.25)), 2)
    s.put(t, timpani(48, 0.7), 2)
    s.render("snd_tv_jingle", 1.3)


def win():
    s = Song(200, 1, oneshot=True)
    a, b, t, n = s.track(), s.track(), s.track(), s.track()
    for k, m in enumerate(MOTIF + [84]):   # el tema, rápido, y arriba al Do
        s.put(a, inst_note("pulse", m, s.beat * 0.42, 0.32, 0.25, (0.002, 0.04, 0.8, 0.02)), k * 0.5)
    s.put(a, shimmer([84, 88, 91, 96], 0.8, 0.3, 0.25, 0.022, (0.002, 0.2, 0.7, 0.35)), 2.5)
    s.put(b, inst_note("pulse", 72, 0.8, 0.16, 0.5, (0.002, 0.2, 0.7, 0.35), 0.008), 2.5)
    s.put(t, inst_note("tri", 36, 0.9, 0.6, adsr=(0.002, 0.2, 0.8, 0.3)), 2.5)
    for k in range(4): s.put(n, snare(0.25), k * 0.5)
    s.put(n, crash(0.3), 2.5)
    s.render("snd_round_win", 1.5)


def draw():
    """Empate: arranca el tema y se tuerce: wa - wa - waaa (bajando medio tono cada vez, el último con vibrato)."""
    s = Song(150, 1, oneshot=True)
    a, t = s.track(), s.track()
    for k, m in enumerate(MOTIF[:2]):
        s.put(a, inst_note("pulse", m, s.beat * 0.4, 0.3, 0.25, (0.002, 0.04, 0.8, 0.02)), k * 0.5)
    for k, (m, ln) in enumerate([(80, 0.45), (79, 0.45), (78, 1.4)]):
        y = inst_note("pulse", m, s.beat * ln * (2 if k == 2 else 1), 0.3, 0.5, (0.01, 0.1, 0.8, 0.25), 0.03 if k == 2 else 0.0)
        s.put(a, y, 1.2 + k * 0.6)
        s.put(t, inst_note("tri", m - 24, s.beat * ln * (2 if k == 2 else 1), 0.4), 1.2 + k * 0.6)
    s.render("snd_round_draw", 1.6)


ONLY = sys.argv[2:]   # nombres de funciones: genera solo esas (p. ej. las candidatas)
for f in ([globals()[n] for n in ONLY] if ONLY else (title, menu, lobby, shop, podium, round_, news, jingle, win, draw)):
    f()
