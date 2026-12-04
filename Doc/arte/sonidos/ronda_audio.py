"""Sonidos del inicio de ronda y música de la partida (chiptune sintetizado: onda cuadrada, triangular y ruido).
  snd_round_beep : pitido corto de cada número (3, 2, 1); el juego le sube el tono en cada número.
  snd_round_go   : "¡YA!": dos notas hacia arriba con un golpe de ruido.
  snd_round_music: (ya no se usa: ahora es snd_round_music_desc; la música de la pelea la hace musica.py)
  snd_round_win  : fanfarria corta del ganador de la ronda.
  snd_round_draw : "wa-wa-waaa" del empate.
Uso: python -I Doc/arte/sonidos/ronda_audio.py <carpeta_salida>   (después importar_fx.py sonido ...)"""
import sys, os, wave
import numpy as np

SR = 32000
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)   # siempre el mismo ruido


def t(sec):
    return np.arange(int(sec * SR)) / SR


def square(f, sec, duty=0.5):
    ph = np.cumsum(np.full(int(sec * SR), f) / SR) if np.isscalar(f) else np.cumsum(f / SR)
    return np.where((ph % 1.0) < duty, 1.0, -1.0)


def tri(f, sec):
    ph = (np.arange(int(sec * SR)) * f / SR) % 1.0
    return 4 * np.abs(ph - 0.5) - 1


def env(n, a=0.002, d=0.0, total=None):
    """Envolvente: ataque corto y caída exponencial hasta el final."""
    x = np.arange(n) / SR
    e = np.minimum(1, x / max(a, 1e-6))
    dur = n / SR
    return e * np.exp(-x * (4.0 / max(dur, 1e-3)) * (d if d else 1))


def save(name, y, gain=0.9):
    y = y / max(1e-9, np.max(np.abs(y))) * gain
    with wave.open(os.path.join(OUT, name + '.wav'), 'w') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((y * 32767).astype(np.int16).tobytes())


def note(m):   # MIDI -> Hz
    return 440.0 * 2 ** ((m - 69) / 12)


# --- pitido de la cuenta ---
n = int(0.16 * SR)
f = np.linspace(note(76), note(72), n)                       # cae un poco: "golpe"
beep = square(f, 0.16, 0.25) * env(n, 0.001, 1.2)
save('snd_round_beep', beep, 0.8)

# --- ¡YA! ---
a = square(note(79), 0.09, 0.5) * env(int(0.09 * SR), 0.001, 0.4)
b = square(note(84), 0.34, 0.5) * env(int(0.34 * SR), 0.001, 1.0)
go = np.concatenate([a, b])
nz = rng.uniform(-1, 1, len(go)) * env(len(go), 0.001, 2.5) * 0.6
save('snd_round_go', go * 0.8 + nz, 0.9)

# --- música de la partida ---
BPM = 160
beat = 60 / BPM
bars = 8
L = int(round(bars * 4 * beat * SR))
mix = np.zeros(L)


def put(sig, at):
    i = int(round(at * SR))
    j = min(L, i + len(sig))
    mix[i:j] += sig[:j - i]


kick = np.sin(2 * np.pi * np.cumsum(np.linspace(150, 45, int(0.14 * SR))) / SR) * env(int(0.14 * SR), 0.001, 1.0)
snare = (rng.uniform(-1, 1, int(0.12 * SR)) * 0.8 + tri(190, 0.12) * 0.4) * env(int(0.12 * SR), 0.001, 1.2)
hat = rng.uniform(-1, 1, int(0.03 * SR)) * env(int(0.03 * SR), 0.0005, 1.0)
hat = np.diff(hat, prepend=0)   # más agudo
chords = [(57, [57, 60, 64]), (53, [53, 57, 60]), (48, [55, 60, 64]), (55, [55, 59, 62])]   # Am F C G (raíz del bajo, arpegio)
for bar in range(bars):
    root, arp = chords[(bar // 2) % 4]
    t0 = bar * 4 * beat
    for k in range(4):                                   # bombo en negras (a lo loco), redoblante en 2 y 4
        put(kick * 0.9, t0 + k * beat)
        if k % 2 == 1: put(snare * 0.55, t0 + k * beat)
    for k in range(8):                                   # hi-hat en corcheas, el de contratiempo más fuerte
        put(hat * (0.35 if k % 2 else 0.2), t0 + k * beat / 2)
    for k in range(8):                                   # bajo en corcheas: raíz, raíz, octava...
        m = root - 12 + (12 if k % 4 == 2 else 0)
        sig = tri(note(m), beat / 2 * 0.9) * env(int(beat / 2 * 0.9 * SR), 0.002, 0.5)
        put(sig * 0.55, t0 + k * beat / 2)
    for k in range(16):                                  # arpegio en semicorcheas, una octava arriba
        m = arp[k % 3] + 12 + (12 if (bar % 2 == 1 and k >= 12) else 0)
        sig = square(note(m), beat / 4 * 0.8, 0.25) * env(int(beat / 4 * 0.8 * SR), 0.001, 0.8)
        put(sig * 0.16, t0 + k * beat / 4)
    if bar % 2 == 1:                                     # redoble al final de cada 2 compases
        for k in range(4):
            put(snare * 0.35, t0 + 3 * beat + k * beat / 4)
save('snd_round_music', mix, 0.85)
print('ok', L / SR, 's de música')

# --- ganó la ronda: fanfarria corta (Do mayor: arpegio que sube y acorde largo con vibrato) ---
def voice(m, sec, duty=0.5, d=0.6, vib=0.0):
    n = int(sec * SR)
    f = note(m) * (1 + vib * np.sin(2 * np.pi * 6 * np.arange(n) / SR))
    return square(f, sec, duty) * env(n, 0.002, d)


win = np.zeros(int(1.25 * SR))
def put_w(sig, at, buf):
    i = int(round(at * SR)); j = min(len(buf), i + len(sig)); buf[i:j] += sig[:j - i]
for k, m in enumerate([72, 76, 79]):                       # ta-ta-ta...
    put_w(voice(m, 0.11, 0.5, 0.5) * 0.7, k * 0.09, win)
    put_w(voice(m - 12, 0.11, 0.25, 0.5) * 0.35, k * 0.09, win)
for m, g in [(84, 0.7), (79, 0.35), (76, 0.35), (60, 0.4)]: # ...¡taaa!
    put_w(voice(m, 0.95, 0.5 if m > 70 else 0.25, 0.35, 0.006) * g, 0.27, win)
save('snd_round_win', win, 0.85)

# --- empate: "wa-wa-waaa" que baja ---
draw = np.zeros(int(1.3 * SR))
for k, m in enumerate([67, 66, 65]):
    put_w(voice(m, 0.24, 0.5, 0.6) * 0.7, k * 0.27, draw)
n = int(0.55 * SR)
f = np.linspace(note(64), note(62), n) * (1 + 0.012 * np.sin(2 * np.pi * 5 * np.arange(n) / SR))
put_w(square(f, 0.55, 0.5) * env(n, 0.002, 0.5) * 0.7, 0.81, draw)
save('snd_round_draw', draw, 0.8)
