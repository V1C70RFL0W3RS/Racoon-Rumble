# Importa al proyecto lo que generan las herramientas externas (C:\Users\bryan\GameMakerProjects\herramientas):
#   sprite: una tira de pixelfx (node tools/render.mjs <id> --sheet) -> sprite de GameMaker, recortado al área usada,
#           con el origen en el pivote del efecto. Cada cuántos cuadros quedarse (paso) para que pese menos.
#   sonido: un .wav (rFXGen: rfxgen -g coin -o x.wav) -> sonido de GameMaker (carpeta Sounds/SFX/UI).
# Uso (desde la carpeta del proyecto):
#   python -I Doc/arte/importar_fx.py sprite <nombre> <tira.json> [paso]
#   python -I Doc/arte/importar_fx.py sonido <nombre> <archivo.wav>
import sys, os, io, re, json, shutil, tempfile, subprocess, wave

kind, name = sys.argv[1], sys.argv[2]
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
elif kind == "sonido":
    src = sys.argv[3]
    with wave.open(src) as wv: dur = wv.getnframes() / wv.getframerate()
    os.makedirs("Doc/sfx", exist_ok=True); shutil.copy(src, f"Doc/sfx/{name}.wav")
    dd = f"sounds/{name}"; os.makedirs(dd, exist_ok=True); shutil.copy(src, f"{dd}/{name}.wav")
    s = io.open("sounds/snd_ui_confirm/snd_ui_confirm.yy", encoding="utf-8").read().replace("snd_ui_confirm", name)
    s = re.sub(r'"duration":[\d.]+', '"duration":%.2f' % dur, s)
    io.open(f"{dd}/{name}.yy", "w", encoding="utf-8", newline="\n").write(s)
    yyp = [x for x in os.listdir(".") if x.endswith(".yyp")][0]
    y = io.open(yyp, encoding="utf-8", newline="").read(); nl = "\r\n" if "\r\n" in y else "\n"; lines = y.split(nl)
    entry = '    {"id":{"name":"%s","path":"sounds/%s/%s.yy",},},' % (name, name, name)
    if entry not in lines:
        idx = next(i for i, l in enumerate(lines) if l.startswith('    {"id":{"name":"snd_') and l > entry)
        lines.insert(idx, entry)
    io.open(yyp, "w", encoding="utf-8", newline="").write(nl.join(lines))
    print("ok:", name, "%.2f s" % dur)
