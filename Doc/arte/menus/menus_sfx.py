# Sonidos de la interfaz (M4). Suaves y cortos (el usuario pidió sonidos no "demasiado retro"): seno con un poco de
# armónico, ataque rápido y caída exponencial; el control remoto es un clic de plástico (ruido filtrado) + bip corto.
# Uso (desde la carpeta del proyecto): python -I Doc/arte/menus/menus_sfx.py
# Escribe Doc/sfx/<nombre>.wav y crea el asset de GameMaker (sounds/<nombre>/, carpeta Sounds/SFX/UI) si no existe.
import os, io, re, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(15)

def env(n, attack=0.004, decay=0.06):
    t = np.arange(n) / SR
    a = np.clip(t / attack, 0, 1)
    return a * np.exp(-t / decay)

def tone(freq, dur, decay, harm=0.25, glide=0.0):
    n = int(SR * dur); t = np.arange(n) / SR
    f = freq * (1 + glide * t / dur)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + harm * np.sin(2 * ph)) * env(n, decay=decay)

def click(dur=0.012):
    n = int(SR * dur); x = rng.standard_normal(n)
    x = np.convolve(x, np.ones(6) / 6, mode="same")                    # filtro pasa bajos simple
    return x * env(n, attack=0.0005, decay=0.003)

def cat(*parts, gap=0.0):
    out = []
    for p in parts:
        out.append(p); out.append(np.zeros(int(SR * gap)))
    return np.concatenate(out)

def norm(x, peak):
    return x / max(1e-9, np.max(np.abs(x))) * peak

SOUNDS = {
    "snd_ui_move":    norm(tone(880, 0.05, 0.02, harm=0.15), 0.25),
    "snd_ui_confirm": norm(cat(tone(660, 0.05, 0.03), tone(990, 0.09, 0.05)), 0.35),
    "snd_ui_back":    norm(cat(tone(740, 0.05, 0.03), tone(494, 0.09, 0.05)), 0.3),
    "snd_ui_error":   norm(tone(180, 0.16, 0.08, harm=0.5, glide=-0.15), 0.35),
    "snd_ui_remote":  norm(cat(click(), tone(1400, 0.05, 0.015, harm=0.05), gap=0.01), 0.35),
}

def write_wav(path, x):
    pcm = np.int16(np.clip(x, -1, 1) * 32767)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())

tpl = io.open("sounds/snd_card_whoosh/snd_card_whoosh.yy", encoding="utf-8").read()
yyp = [x for x in os.listdir(".") if x.endswith(".yyp")][0]
y = io.open(yyp, encoding="utf-8", newline="").read(); nl = "\r\n" if "\r\n" in y else "\n"; lines = y.split(nl)
os.makedirs("Doc/sfx", exist_ok=True)
for name, x in SOUNDS.items():
    write_wav(f"Doc/sfx/{name}.wav", x)
    d = f"sounds/{name}"
    os.makedirs(d, exist_ok=True)
    write_wav(f"{d}/{name}.wav", x)
    s = tpl.replace("snd_card_whoosh", name)
    s = re.sub(r'"duration":[\d.]+', '"duration":%.2f' % (len(x) / SR), s)
    s = s.replace('"name":"TV",\n    "path":"folders/Sounds/TV.yy"', '"name":"UI",\n    "path":"folders/Sounds/SFX/UI.yy"')
    io.open(f"{d}/{name}.yy", "w", encoding="utf-8", newline="\n").write(s)
    entry = '    {"id":{"name":"%s","path":"sounds/%s/%s.yy",},},' % (name, name, name)
    if entry not in lines:
        idx = next(i for i, l in enumerate(lines) if l.startswith('    {"id":{"name":"snd_') and l > entry)
        lines.insert(idx, entry)
io.open(yyp, "w", encoding="utf-8", newline="").write(nl.join(lines))
print("ok", list(SOUNDS))
