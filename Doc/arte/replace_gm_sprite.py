# Reemplaza los cuadros de un sprite de GameMaker QUE YA EXISTE (conserva su carpeta, capa, colisión y quién lo usa).
# Uso (desde la carpeta del proyecto):
#   python -I Doc/arte/replace_gm_sprite.py <nombre> [<ancho>x<alto>@<ox>,<oy>] <png0> [png1 ...]
#   (sin tamaño, los cuadros deben medir lo mismo que el sprite actual y el origen no cambia)
# Hermano de Doc/arte/touch/make_gm_sprite.py (que crea sprites nuevos).
import sys, os, io, uuid, shutil, re
from PIL import Image

args = sys.argv[1:]
name = args.pop(0)
size = None
m = re.fullmatch(r"(\d+)x(\d+)@(-?\d+),(-?\d+)", args[0]) if args else None
if m:
    size = tuple(int(g) for g in m.groups()); args.pop(0)
files = args
d = f"sprites/{name}"
path = f"{d}/{name}.yy"
s = io.open(path, encoding="utf-8", newline="").read()
nl = "\r\n" if "\r\n" in s else "\n"
w = int(re.search(r'"width":(\d+)', s).group(1)); h = int(re.search(r'"height":(\d+)', s).group(1))
if size:
    w, h, ox, oy = size
for f in files:
    assert Image.open(f).size == (w, h), f"{f} no mide {w}x{h}"

old_fr = re.findall(r'"\$GMSpriteFrame":"v1","%Name":"([0-9a-f-]+)"', s)
lid = re.search(r'"\$GMImageLayer":"","%Name":"([0-9a-f-]+)"', s).group(1)
fids = [str(uuid.uuid4()) for _ in files]
frames = "".join(('    {"$GMSpriteFrame":"v1","%%Name":"%s","name":"%s","resourceType":"GMSpriteFrame","resourceVersion":"2.0",},' + nl) % (f, f) for f in fids)
keys = "".join(('            {"$Keyframe<SpriteFrameKeyframe>":"","Channels":{' + nl +
    '                "0":{"$SpriteFrameKeyframe":"","Id":{"name":"%s","path":"sprites/%s/%s.yy",},"resourceType":"SpriteFrameKeyframe","resourceVersion":"2.0",},' + nl +
    '              },"Disabled":false,"id":"%s","IsCreationKey":false,"Key":%d.0,"Length":1.0,"resourceType":"Keyframe<SpriteFrameKeyframe>","resourceVersion":"2.0","Stretch":false,},' + nl) % (f, name, name, uuid.uuid4(), i) for i, f in enumerate(fids))
a = s.index('  "frames":[' + nl) + len('  "frames":[' + nl); b = s.index('  ],' + nl, a); s = s[:a] + frames + s[b:]
a = s.index('"Keyframes":[' + nl, s.index('"$KeyframeStore<SpriteFrameKeyframe>"')) + len('"Keyframes":[' + nl)
b = s.index('          ],"resourceType":"KeyframeStore<SpriteFrameKeyframe>"', a); s = s[:a] + keys + s[b:]
s = re.sub(r'"length":[\d.]+', '"length":%d.0' % len(files), s)
if size:
    for k, v in (("bbox_bottom", h - 1), ("bbox_right", w - 1), ("bbox_left", 0), ("bbox_top", 0),
                 ("height", h), ("width", w), ("xorigin", ox), ("yorigin", oy)):
        s = re.sub(r'"%s":-?\d+' % k, '"%s":%d' % (k, v), s)
    s = re.sub(r'"origin":\d+', '"origin":9', s)   # 9 = origen a medida
assert not any(f in s for f in old_fr)

for f in old_fr:                                   # fuera los cuadros viejos
    if os.path.exists(f"{d}/{f}.png"): os.remove(f"{d}/{f}.png")
    shutil.rmtree(f"{d}/layers/{f}", ignore_errors=True)
for fid, f in zip(fids, files):
    os.makedirs(f"{d}/layers/{fid}"); shutil.copy(f, f"{d}/{fid}.png"); shutil.copy(f, f"{d}/layers/{fid}/{lid}.png")
io.open(path, "w", encoding="utf-8", newline="").write(s)
ims = [Image.open(f) for f in files]; strip = Image.new("RGBA", (w * len(ims), h))
for i, im in enumerate(ims): strip.paste(im, (i * w, 0))
strip.save(f"Doc/art/{name}" + (f"_strip{len(ims)}" if len(ims) > 1 else "") + ".png")
print("ok:", name, len(files), "cuadros", f"{w}x{h}")
