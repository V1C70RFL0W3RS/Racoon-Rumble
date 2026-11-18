# Íconos de ESTADO que van sobre la cabeza del mapache (spr_status_icons, 15x15, origen al centro):
#   cuadro 0 = mando desconectado (mandito tachado), cuadro 1 = se cortó la conexión LAN (Wi-Fi tachado).
# Estilo del juego: contorno casi negro, pocos tonos. Uso: python -I estado_pixelart.py <carpeta de salida>
# Después: python -I Doc/arte/touch/make_gm_sprite.py spr_status_icons 15 <salida>/status_0.png <salida>/status_1.png
import sys, os, math
from PIL import Image
out = sys.argv[1]
S = 15
OUT   = (27, 24, 34, 255)     # contorno (el mismo de los botones táctiles)
WHITE = (246, 242, 230, 255)  # blanco hueso
GRAY  = (150, 146, 160, 255)  # detalles del mando
RED   = (226, 58, 52, 255)    # la tachadura

def outline(px, pts, diag=False):
    dirs = ((1,0),(-1,0),(0,1),(0,-1)) + (((1,1),(-1,-1),(1,-1),(-1,1)) if diag else ())
    for (x, y) in pts:
        for dx, dy in dirs:
            q = (x+dx, y+dy)
            if q not in pts and 0 <= q[0] < S and 0 <= q[1] < S and px[q][3] == 0:
                px[q] = OUT

def icon(shape, details):
    img = Image.new("RGBA", (S, S), (0,0,0,0)); px = img.load()
    for p in shape: px[p] = WHITE
    for p in details: px[p] = GRAY
    outline(px, shape)
    # DECISIÓN: una X roja chica en la esquina (como el "sin conexión" de los celulares) y no una tachadura en
    # diagonal: a 15 px la tachadura tapaba el dibujo y no se entendía qué era.
    x_pts = {(9 + i, 9 + i) for i in range(5)} | {(13 - i, 9 + i) for i in range(5)}
    ring = {(x + dx, y + dy) for (x, y) in x_pts for dx in (-1, 0, 1) for dy in (-1, 0, 1)} - x_pts
    for q in ring:
        if 0 <= q[0] < S and 0 <= q[1] < S: px[q] = OUT
    for p in x_pts: px[p] = RED
    return img

# --- Mando: cuerpo + agarres, cruceta y dos botones (arriba a la izquierda, deja lugar a la X) ---
pad = {(x, y) for x in range(1, 12) for y in range(2, 6)} | {(1, 6), (2, 6), (3, 6), (9, 6), (10, 6), (11, 6), (1, 7), (2, 7), (10, 7), (11, 7)}
pad_det = {(3, 3), (2, 4), (3, 4), (4, 4), (3, 5), (8, 3), (9, 4)}

# --- Wi-Fi: dos arcos y el punto ---
cx, cy = 6.5, 10.0
wifi = set()
for y in range(S):
    for x in range(S):
        d = math.hypot(x + .5 - cx, y + .5 - cy)
        a = math.degrees(math.atan2(cy - (y + .5), (x + .5) - cx))
        if 35 <= a <= 145 and any(abs(d - r) < 0.7 for r in (3.5, 6.5)): wifi.add((x, y))
wifi |= {(6, 9), (6, 10), (5, 9), (5, 10)}

os.makedirs(out, exist_ok=True)
icon(pad, pad_det).save(os.path.join(out, "status_0.png"))
icon(wifi, set()).save(os.path.join(out, "status_1.png"))
prev = Image.new("RGBA", (S * 2 * 8 + 8, S * 8), (70, 90, 70, 255))
for i in range(2):
    prev.alpha_composite(Image.open(os.path.join(out, f"status_{i}.png")).resize((S * 8, S * 8), Image.NEAREST), (i * (S * 8 + 8), 0))
prev.save(os.path.join(out, "preview.png"))
print("ok")
