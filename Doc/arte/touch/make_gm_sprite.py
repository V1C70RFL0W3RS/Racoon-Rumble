# Crea un sprite de GameMaker (carpeta UI, origen al centro) desde PNGs de cuadros y lo registra en el .yyp.
# Uso (desde la carpeta del proyecto): python -I make_gm_sprite.py <nombre> <tamaño> <png0> [png1 ...]
import sys, os, io, uuid, shutil, re
from PIL import Image
name, size, files = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
art = "Doc/art"   # se corre desde la carpeta del proyecto
tpl = io.open("sprites/spr_touch_jump/spr_touch_jump.yy", encoding="utf-8").read()   # 2 cuadros, UI
old_fr = re.findall(r'"\$GMSpriteFrame":"v1","%Name":"([0-9a-f-]+)"', tpl)
old_ly = re.search(r'"\$GMImageLayer":"","%Name":"([0-9a-f-]+)"', tpl).group(1)
fids = [str(uuid.uuid4()) for _ in files]; lid = str(uuid.uuid4())
frames = "".join('    {"$GMSpriteFrame":"v1","%%Name":"%s","name":"%s","resourceType":"GMSpriteFrame","resourceVersion":"2.0",},\n' % (f, f) for f in fids)
keys = "".join(('            {"$Keyframe<SpriteFrameKeyframe>":"","Channels":{\n'
    '                "0":{"$SpriteFrameKeyframe":"","Id":{"name":"%s","path":"sprites/%s/%s.yy",},"resourceType":"SpriteFrameKeyframe","resourceVersion":"2.0",},\n'
    '              },"Disabled":false,"id":"%s","IsCreationKey":false,"Key":%d.0,"Length":1.0,"resourceType":"Keyframe<SpriteFrameKeyframe>","resourceVersion":"2.0","Stretch":false,},\n') % (f, name, name, uuid.uuid4(), i) for i, f in enumerate(fids))
s = tpl
a = s.index('  "frames":[\n') + len('  "frames":[\n'); b = s.index('  ],\n', a); s = s[:a] + frames + s[b:]
a = s.index('"Keyframes":[\n', s.index('"$KeyframeStore<SpriteFrameKeyframe>"')) + len('"Keyframes":[\n')
b = s.index('          ],"resourceType":"KeyframeStore<SpriteFrameKeyframe>"', a); s = s[:a] + keys + s[b:]
s = s.replace(old_ly, lid).replace("spr_touch_jump", name)
for k, v in (("bbox_bottom", size-1), ("bbox_right", size-1), ("height", size), ("width", size), ("xorigin", size//2), ("yorigin", size//2)):
    s = re.sub(r'"%s":\d+' % k, '"%s":%d' % (k, v), s)
s = re.sub(r'"length":[\d.]+', '"length":%d.0' % len(files), s)
assert not any(f in s for f in old_fr)
d = f"sprites/{name}"; os.makedirs(d)
for fid, f in zip(fids, files):
    os.makedirs(f"{d}/layers/{fid}"); shutil.copy(f, f"{d}/{fid}.png"); shutil.copy(f, f"{d}/layers/{fid}/{lid}.png")
io.open(f"{d}/{name}.yy", "w", encoding="utf-8", newline="\n").write(s)
ims = [Image.open(f) for f in files]; strip = Image.new("RGBA", (size * len(ims), size))
for i, im in enumerate(ims): strip.paste(im, (i * size, 0))
strip.save(f"{art}/{name}" + (f"_strip{len(ims)}" if len(ims) > 1 else "") + ".png")
yyp = [x for x in os.listdir(".") if x.endswith(".yyp")][0]
y = io.open(yyp, encoding="utf-8", newline="").read(); nl = "\r\n" if "\r\n" in y else "\n"
lines = y.split(nl); entry = '    {"id":{"name":"%s","path":"sprites/%s/%s.yy",},},' % (name, name, name)
idx = next(i for i, l in enumerate(lines) if l.startswith('    {"id":{"name":"spr_') and l > entry)
lines.insert(idx, entry); io.open(yyp, "w", encoding="utf-8", newline="").write(nl.join(lines))
print("ok", name, idx)
