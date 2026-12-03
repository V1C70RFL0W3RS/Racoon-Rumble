# Vendedor de la TELETIENDA: "MICHI MILLONES", gato callejero de saco a cuadros y prendedor de oro.
# Mismo formato que spr_tv_hosts: busto 48x48, origen (24,47), 4 cuadros: 0 normal, 1 boca media,
# 2 boca abierta, 3 parpadeo. Contorno oscuro de 1px, 2-3 tonos por color.
# Uso: python -I Doc/arte/tienda/vendedor_pixelart.py <carpeta_salida>
import sys, os
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
W = H = 48
INK = (20, 18, 24, 255)
FUR, FUR_D, FUR_L = (232, 140, 60, 255), (190, 100, 40, 255), (250, 196, 120, 255)
STRIPE = (168, 82, 34, 255)
MUZ, MUZ_D = (252, 236, 210, 255), (220, 200, 176, 255)
EAR_IN = (236, 160, 170, 255)
NOSE = (226, 96, 120, 255)
EYE_W, EYE_G, PUP = (250, 250, 250, 255), (120, 200, 90, 255), (14, 12, 16, 255)
MOUTH, TONGUE, TOOTH = (60, 20, 30, 255), (250, 120, 110, 255), (250, 250, 250, 255)
JK, JK_D, JK_L = (224, 188, 40, 255), (176, 140, 24, 255), (180, 60, 40, 255)   # saco amarillo a cuadros rojos
SHIRT, SHIRT_D = (240, 240, 240, 255), (200, 196, 190, 255)
GOLD, GOLD_D = (255, 214, 64, 255), (200, 150, 30, 255)
WHISK = (240, 240, 240, 255)

def new(): return [[None] * W for _ in range(H)]
def px(g, x, y, c):
    if 0 <= x < W and 0 <= y < H: g[y][x] = c
def ellipse(g, cx, cy, rx, ry, c):
    for y in range(H):
        for x in range(W):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1: g[y][x] = c
def tri(g, a, b, c, col):
    def s(p, q, r): return (p[0] - r[0]) * (q[1] - r[1]) - (q[0] - r[0]) * (p[1] - r[1])
    for y in range(H):
        for x in range(W):
            p = (x + 0.5, y + 0.5); d1, d2, d3 = s(p, a, b), s(p, b, c), s(p, c, a)
            if not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0)): g[y][x] = col
def rect(g, x1, y1, x2, y2, c):
    for y in range(y1, y2 + 1):
        for x in range(x1, x2 + 1): px(g, x, y, c)

def frame(pose):
    g = new()
    # --- Cuerpo: saco a cuadros (hombros anchos) ---
    for y in range(36, 48):
        half = min(19, 9 + (y - 36) * 2)
        for x in range(24 - half, 24 + half):
            check = ((x // 3) + (y // 3)) % 2 == 0
            g[y][x] = JK if check else JK_D
            if x % 6 == 0 or y % 6 == 0: g[y][x] = JK_L   # líneas rojas del cuadrillé
    # Camisa en V y solapas oscuras
    for y in range(36, 48):
        w = max(0, 6 - (y - 36) // 2)
        for x in range(24 - w, 24 + w): g[y][x] = SHIRT if abs(x + 0.5 - 24) < w - 1 else SHIRT_D
        px(g, 24 - w - 1, y, JK_D); px(g, 24 + w, y, JK_D)
    # Moño rojo
    tri(g, (19, 36), (19, 41), (24, 38.5), JK_L); tri(g, (29, 36), (29, 41), (24, 38.5), JK_L); rect(g, 23, 37, 24, 39, (150, 30, 34, 255))
    rect(g, 13, 40, 15, 42, GOLD); px(g, 15, 42, GOLD_D); px(g, 14, 41, GOLD_D)   # prendedor de oro en la solapa
    # Cuello
    rect(g, 19, 32, 28, 36, FUR_D)
    # --- Orejas ---
    tri(g, (9, 2), (7, 18), (21, 12), FUR); tri(g, (39, 2), (41, 18), (27, 12), FUR)
    tri(g, (10, 6), (9, 15), (17, 12), EAR_IN); tri(g, (38, 6), (39, 15), (31, 12), EAR_IN)
    for y in range(0, 6):   # oreja mordida (gato de la calle)
        for x in range(36, 41):
            if (x - 38) ** 2 + (y - 3) ** 2 <= 3: g[y][x] = None
    # --- Cabeza ---
    ellipse(g, 24, 20, 15, 13, FUR)
    ellipse(g, 24, 14, 12, 6, FUR_L)
    # Rayas de atigrado en la frente y los cachetes
    for x0 in (20, 24, 28):
        rect(g, x0 - 1 + (1 if x0 == 24 else 0), 8, x0 - (0 if x0 == 24 else 0), 11, STRIPE)
    for y0 in (19, 22):
        rect(g, 9, y0, 12, y0, STRIPE); rect(g, 36, y0, 39, y0, STRIPE)
    # Hocico claro
    ellipse(g, 24, 26, 9, 6, MUZ)
    ellipse(g, 24, 29, 6, 3, MUZ_D)
    # Ojos (o parpadeo)
    for ex in (17, 31):
        if pose == 3:
            rect(g, ex - 3, 18, ex + 2, 18, INK); px(g, ex - 3, 17, INK); px(g, ex + 2, 17, INK)
        else:
            rect(g, ex - 3, 15, ex + 2, 19, EYE_W)
            rect(g, ex - 2, 15, ex + 1, 19, EYE_G)
            rect(g, ex - 1, 15, ex, 19, PUP)
            px(g, ex - 2, 15, EYE_W)                        # brillo
            rect(g, ex - 3, 14, ex + 2, 14, INK)            # párpado de vendedor (ojos entrecerrados, pícaro)
    # Ceja levantada (la derecha: "¡oferta!")
    rect(g, 27, 11, 33, 11, STRIPE); px(g, 34, 12, STRIPE)
    rect(g, 13, 12, 19, 12, STRIPE)
    # Nariz
    tri(g, (21.5, 22), (26.5, 22), (24, 25), NOSE)
    # Boca
    if pose in (0, 3):
        for x, y in [(19, 27), (20, 28), (21, 28), (22, 28), (23, 27), (24, 26), (25, 27), (26, 28), (27, 28), (28, 28), (29, 27)]: px(g, x, y, INK)
        px(g, 21, 29, TOOTH); px(g, 27, 29, TOOTH)   # colmillitos
    elif pose == 1:
        rect(g, 20, 27, 28, 29, MOUTH); rect(g, 22, 29, 26, 29, TONGUE); px(g, 21, 27, TOOTH); px(g, 27, 27, TOOTH)
        rect(g, 19, 26, 29, 26, INK); px(g, 24, 25, INK)
    elif pose == 2:
        ellipse(g, 24, 29, 5.5, 3.5, MOUTH); rect(g, 21, 30, 27, 31, TONGUE)
        rect(g, 20, 26, 28, 26, INK); px(g, 24, 25, INK); rect(g, 21, 27, 22, 27, TOOTH); rect(g, 26, 27, 27, 27, TOOTH)
    # Bigotes (sobresalen de la cara)
    for (x1, x2, y, d) in [(2, 12, 24, 0), (2, 12, 27, 1), (36, 46, 24, 0), (36, 46, 27, 1)]:
        for x in range(x1, x2):
            yy = y + (d if (x < 7 or x > 41) and d else 0)
            px(g, x, yy, WHISK)
    # --- Contorno: todo pixel vacío al lado de uno pintado (salvo los bigotes) se pinta de tinta ---
    out = [row[:] for row in g]
    for y in range(H):
        for x in range(W):
            if g[y][x] is not None: continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < W and 0 <= yy < H and g[yy][xx] is not None and g[yy][xx] != WHISK:
                    out[y][x] = INK; break
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y in range(H):
        for x in range(W):
            if out[y][x]: im.putpixel((x, y), out[y][x])
    return im

os.makedirs(OUT, exist_ok=True)
fr = [frame(p) for p in range(4)]
for i, im in enumerate(fr): im.save(os.path.join(OUT, f"vendedor_{i}.png"))
prev = Image.new("RGBA", (W * 4, H), (40, 40, 60, 255))
for i, im in enumerate(fr): prev.alpha_composite(im, (i * W, 0))
prev.resize((W * 4 * 6, H * 6), Image.NEAREST).save(os.path.join(OUT, "vendedor_preview.png"))
print("ok")
