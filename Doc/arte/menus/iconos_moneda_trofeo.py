# Íconos de moneda y trofeo (12x12, a color) para la ficha del jugador en el menú: spr_ui_stat_icons.
# Uso (desde la carpeta del proyecto): python -I Doc/arte/menus/iconos_moneda_trofeo.py
import os, subprocess, sys, tempfile
from PIL import Image
P = {".": None, "k": (20, 16, 24), "y": (240, 196, 70), "Y": (255, 236, 140), "o": (196, 128, 40), "w": (255, 255, 255)}
COIN = [
    "....kkkk....",
    "..kkyyyykk..",
    ".kyYYyyyyok.",
    ".kyYyyyyyok.",
    "kyYyykkyyyok",
    "kyYyykyyyyok",
    "kyyyykyyyyok",
    "kyyyykkyyook",
    ".kyyyyyyyok.",
    ".kooyyyyook.",
    "..kkooookk..",
    "....kkkk....",
]
TROPHY = [
    "..kkkkkkkk..",
    "kkkYYyyyyokk",
    "k.kYyyyyyk.k",
    "k.kYyyyyyk.k",
    "kkkyyyyyokkk",
    "..kyyyyyok..",
    "...kyyyok...",
    "....kyok....",
    "....kyok....",
    "...kkyokk...",
    "..kyyyyyok..",
    "..kkkkkkkk..",
]
def img(rows):
    im = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if P[c]: im.putpixel((x, y), P[c] + (255,))
    return im
tmp = tempfile.mkdtemp(); files = []
for i, rows in enumerate([COIN, TROPHY]):
    p = os.path.join(tmp, f"{i}.png"); img(rows).save(p); files.append(p)
subprocess.check_call([sys.executable, "-I", "Doc/arte/touch/make_gm_sprite.py", "spr_ui_stat_icons", "12x12@6,6"] + files)
