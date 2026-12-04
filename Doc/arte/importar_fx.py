# Importa al proyecto lo que generan las herramientas externas (C:\Users\bryan\GameMakerProjects\herramientas):
#   sprite: una tira de pixelfx (node tools/render.mjs <id> --sheet) -> sprite de GameMaker, recortado al área usada,
#           con el origen en el pivote del efecto. Cada cuántos cuadros quedarse (paso) para que pese menos.
#   sonido: un .wav (rFXGen: rfxgen -g coin -o x.wav) -> sonido de GameMaker (carpeta Sounds/SFX/UI).
#   musica: un .wav de Doc/arte/sonidos/musica.py -> sonido en Sounds/Music, estéreo, OGG comprimido y en STREAMING
#           (no ocupa memoria entera en el celular). No se copia a Doc/sfx: se regenera con musica.py.
# Uso (desde la carpeta del proyecto):
#   python -I Doc/arte/importar_fx.py sprite <nombre> <tira.json> [paso]
#   python -I Doc/arte/importar_fx.py sonido <nombre> <archivo.wav>
#   python -I Doc/arte/importar_fx.py musica <nombre> <archivo.wav>
#   python -I Doc/arte/importar_fx.py desc <nombre> [extra]            (copia del sonido descartado: <nombre>[_extra]_desc)
#   python -I Doc/arte/importar_fx.py reemplazar <nombre> <archivo.wav> (otro audio, mismos ajustes)
import sys, os, io, re, json, shutil, tempfile, subprocess, wave

kind, name = sys.argv[1], sys.argv[2]


def yyp_register(name):
    """Agrega el sonido al .yyp (en orden alfabético) si no estaba."""
    yyp = [x for x in os.listdir(".") if x.endswith(".yyp")][0]
    y = io.open(yyp, encoding="utf-8", newline="").read(); nl = "\r\n" if "\r\n" in y else "\n"; lines = y.split(nl)
    entry = '    {"id":{"name":"%s","path":"sounds/%s/%s.yy",},},' % (name, name, name)
    if entry not in lines:
        idx = next(i for i, l in enumerate(lines) if l.startswith('    {"id":{"name":"snd_') and l > entry)
        lines.insert(idx, entry)
    io.open(yyp, "w", encoding="utf-8", newline="").write(nl.join(lines))

if kind == "sprite":
    from PIL import Image
    meta_path = sys.argv[3]; step = int(sys.argv[4]) if len(sys.argv) > 4 else 1
    d = json.load(open(meta_path, encoding="utf-8"))
    sheet = Image.open(os.path.join(os.path.dirname(meta_path), d["meta"]["image"])).convert("RGBA")
    fr = d["frames"]; fr = list(fr.values()) if isinstance(fr, dict) else fr
    px, py = d["meta"]["pixelfx"]["pivot"]
    ims = [sheet.crop((f["frame"]["x"], f["frame"]["y"], f["frame"]["x"] + f["frame"]["w"], f["frame"]["y"] + f["frame"]["h"])) for f in fr[::step]]
    ims = [im for im in ims if im.getbbox()] or ims[:1]          # sin cuadros vacíos al final
    box = None
    for im in ims:
        b = im.getbbox()
        box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    tmp = tempfile.mkdtemp()
    files = []
    for i, im in enumerate(ims):
        p = os.path.join(tmp, f"{i:03d}.png"); im.crop(box).save(p); files.append(p)
    w, h = box[2] - box[0], box[3] - box[1]
    subprocess.check_call([sys.executable, "-I", "Doc/arte/touch/make_gm_sprite.py", name,
                           f"{w}x{h}@{px - box[0]},{py - box[1]}"] + files)
    shutil.rmtree(tmp)
elif kind in ("sonido", "musica"):
    src = sys.argv[3]
    with wave.open(src) as wv: dur = wv.getnframes() / wv.getframerate()
    with wave.open(src) as wv: ch, rate = wv.getnchannels(), wv.getframerate()
    if kind == "sonido": os.makedirs("Doc/sfx", exist_ok=True); shutil.copy(src, f"Doc/sfx/{name}.wav")
    dd = f"sounds/{name}"; os.makedirs(dd, exist_ok=True); shutil.copy(src, f"{dd}/{name}.wav")
    s = io.open("sounds/snd_ui_confirm/snd_ui_confirm.yy", encoding="utf-8").read().replace("snd_ui_confirm", name)
    s = re.sub(r'"duration":[\d.]+', '"duration":%.2f' % dur, s)
    if kind == "musica":   # 3 = comprimido en streaming; carpeta Music; estéreo
        s = re.sub(r'"compression":\d+', '"compression":3', s)
        s = re.sub(r'"channelFormat":\d+', '"channelFormat":%d' % (1 if ch == 2 else 0), s)
        s = re.sub(r'"sampleRate":\d+', '"sampleRate":%d' % rate, s)
        s = re.sub(r'("parent":\{\s*"name":)"[^"]+",(\s*"path":)"[^"]+"', r'\1"Music",\2"folders/Sounds/Music.yy"', s)
    io.open(f"{dd}/{name}.yy", "w", encoding="utf-8", newline="\n").write(s)
    yyp_register(name)
    print("ok:", name, "%.2f s" % dur)
elif kind == "desc":   # sonido descartado: queda una copia <nombre>_desc (regla del proyecto: no se borra)
    new = name + ("_" + sys.argv[3] if len(sys.argv) > 3 else "") + "_desc"   # [extra]: si ya hay un _desc
    src_dir, dd = f"sounds/{name}", f"sounds/{new}"
    os.makedirs(dd, exist_ok=True)
    for f in os.listdir(src_dir):
        shutil.copy(f"{src_dir}/{f}", f"{dd}/{f.replace(name, new)}")
    p = f"{dd}/{new}.yy"
    s = io.open(p, encoding="utf-8").read().replace(f'"{name}"', f'"{new}"').replace(f"{name}.", f"{new}.")
    io.open(p, "w", encoding="utf-8", newline="\n").write(s)
    yyp_register(new)
    print("ok:", new)
elif kind == "reemplazar":   # cambia el audio de un sonido que ya existe; sus ajustes (carpeta, compresión) quedan
    src = sys.argv[3]
    with wave.open(src) as wv: dur, ch, rate = wv.getnframes() / wv.getframerate(), wv.getnchannels(), wv.getframerate()
    p = f"sounds/{name}/{name}.yy"
    s = io.open(p, encoding="utf-8").read()
    s = re.sub(r'"duration":[\d.]+', '"duration":%.2f' % dur, s)
    s = re.sub(r'"channelFormat":\d+', '"channelFormat":%d' % (1 if ch == 2 else 0), s)
    s = re.sub(r'"sampleRate":\d+', '"sampleRate":%d' % rate, s)
    io.open(p, "w", encoding="utf-8", newline="\n").write(s)
    shutil.copy(src, f"sounds/{name}/{name}.wav")
    print("ok:", name, "%.2f s" % dur)
