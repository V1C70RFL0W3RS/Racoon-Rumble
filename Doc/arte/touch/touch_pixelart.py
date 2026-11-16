# Genera los íconos táctiles de Racoon Rumble en pixel art (estilo del juego: contorno casi negro,
# pocos tonos). Cada botón: 2 cuadros (0 = suelto, 1 = hundido). Uso: python -I make_touch.py <proyecto> <salida>
import sys, os, re, json, math
from PIL import Image
proj, out = sys.argv[1], sys.argv[2]
OUT = (27, 24, 34, 255)          # contorno
WHITE = (246, 242, 230, 255)     # blanco hueso (como el cartel SKIP)
SHADOW = (27, 24, 34, 120)

def frame0(spr):
    yy = open(f"{proj}/sprites/{spr}/{spr}.yy", encoding="utf-8").read()
    fid = re.search(r'"frames":\[\s*\{[^}]*"name":"([0-9a-f-]+)"', yy).group(1)
    return Image.open(f"{proj}/sprites/{spr}/{fid}.png").convert("RGBA")

def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)

def disc(size, cx, cy, r):
    return {(x, y) for y in range(size) for x in range(size) if (x + .5 - cx) ** 2 + (y + .5 - cy) ** 2 <= r * r}

def outline(img, pts):
    px = img.load()
    for (x, y) in pts:
        for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
            q = (x+dx, y+dy)
            if q not in pts and 0 <= q[0] < img.width and 0 <= q[1] < img.height and px[q][3] == 0:
                px[q] = OUT

def button(color, icon, pressed, S=32):
    img = Image.new("RGBA", (S, S), (0,0,0,0)); px = img.load()
    c = S / 2
    R = 13.3   # sin el píxel suelto que deja un radio n.5 en los costados
    lip = 0 if pressed else 2           # suelto: la cara está 2 px más arriba que el labio
    face_cy = c + 1 - lip + (1 if pressed else 0)
    base = set()                         # labio / cuerpo: la cara "barrida" hasta abajo (lados rectos)
    yy = face_cy - 0.5
    while yy <= c + 1.5:
        base |= disc(S, c, yy, R); yy += 0.5
    face = disc(S, c, face_cy - 0.5, R - 0.5)
    for p in base: px[p] = shade(color, 0.45)
    for p in face:
        x, y = p
        d = math.hypot(x + .5 - (c - 4), y + .5 - (face_cy - 5))
        k = 0.9 if pressed else 1.0      # hundido = un poco más oscuro
        px[p] = shade(color, 1.25 * k) if d < 6 else (shade(color, 0.8 * k) if y + .5 > face_cy + 6 else shade(color, k))
    outline(img, base | face)
    # ícono centrado en la cara, con sombra de 1 px
    ix = int(c - icon.width / 2); iy = int(face_cy - icon.height / 2) - 1
    sh = Image.new("RGBA", icon.size, (0,0,0,0)); sp = sh.load(); ip = icon.load()
    for y in range(icon.height):
        for x in range(icon.width):
            if ip[x, y][3]: sp[x, y] = SHADOW
    img.alpha_composite(sh, (ix + 1, iy + 1)); img.alpha_composite(icon, (ix, iy))
    return img

def from_rows(rows, col=WHITE, out_col=OUT):
    """Ícono de texto: '#' = color, 'o' = contorno."""
    h = len(rows); w = max(len(r) for r in rows)
    img = Image.new("RGBA", (w, h), (0,0,0,0)); px = img.load()
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch == "#": px[x, y] = col
            elif ch == "o": px[x, y] = out_col
    return img

ARROW_UP = from_rows([
    "....oo....",
    "...o##o...",
    "..o####o..",
    ".o######o.",
    "o########o",
    "ooo####ooo",
    "..o####o..",
    "..o####o..",
    "..o####o..",
    "..oooooo..",
])
HAND = from_rows([       # mano abierta (agarrar)
    "...o.o.o....",
    "..o#o#o#o...",
    "..o#o#o#oo..",
    "..o#o#o#o#o.",
    "..o#o#o#o#o.",
    ".oo#######o.",
    "o#o#######o.",
    "o##o######o.",
    ".o########o.",
    "..o######o..",
    "...o#####o..",
    "....ooooo...",
])
PLAY = from_rows([       # START: "play"
    "oo......",
    "o#oo....",
    "o###oo..",
    "o#####oo",
    "o#####oo",
    "o###oo..",
    "o#oo....",
    "oo......",
])

def pistol():
    p = frame0("spr_weapon_pistol")
    return p.resize((p.width * 1, p.height * 1), Image.NEAREST)

def knocked_head():
    """Cabeza del mapache (spr_player_run, recorte RACOON_HEAD_*) acostada, con ojos en X."""
    run = frame0("spr_player_run")
    h = run.crop((7, 5, 7 + 17, 5 + 14))
    px = h.load()
    reds = [(x, y) for y in range(h.height) for x in range(h.width) if px[x, y][0] > 150 and px[x, y][1] < 90]
    for q in reds: px[q] = (40, 36, 44, 255)   # apaga los ojos rojos
    # dos X de 3×3 sobre cada ojo
    if reds:
        xs = sorted({q[0] for q in reds}); ey = min(q[1] for q in reds)
        groups = [xs[0]] + [x for i, x in enumerate(xs[1:]) if x - xs[i] > 1]
        for gx in groups[:2]:
            for d in (-1, 0, 1):
                for (x, y) in ((gx + d, ey + d), (gx + d, ey - d)):
                    if 0 <= x < h.width and 0 <= y < h.height: px[x, y] = WHITE
    return h

def dpad(pressed_dir=None, S=48):
    img = Image.new("RGBA", (S, S), (0,0,0,0)); px = img.load()
    c = S / 2
    base = disc(S, c, c, 22.5)
    for p in base:
        x, y = p; d = math.hypot(x + .5 - c, y + .5 - c)
        px[p] = (58, 54, 70, 255) if d > 20 else (44, 41, 54, 255)
    outline(img, base)
    W, L = 6, 18                         # medio ancho y largo de cada brazo
    arm = {(x, y) for y in range(S) for x in range(S)
           if (abs(x + .5 - c) <= W and abs(y + .5 - c) <= L) or (abs(y + .5 - c) <= W and abs(x + .5 - c) <= L)}
    G, GL, GD = (160, 158, 170, 255), (204, 202, 212, 255), (104, 100, 118, 255)
    for (x, y) in arm:
        fx, fy = x + .5 - c, y + .5 - c
        edge_lo = (fy > 0 and abs(fx) <= W and fy > L - 2) or (abs(fy) <= W and fy > W - 2) and abs(fx) > W
        px[x, y] = GD if edge_lo else (GL if (fy < -L + 2 or (abs(fy) <= W and fy < -W + 2 and abs(fx) > W)) else G)
    outline(img, arm)
    # flechitas en cada brazo: filas de 2, 4 y 6 px (centradas entre los 2 píxeles del medio)
    ci = S // 2
    for r in range(3):
        for a in range(ci - 1 - r, ci + r + 1):
            for (x, y) in ((a, ci - 16 + r), (a, ci + 15 - r), (ci - 16 + r, a), (ci + 15 - r, a)):
                px[x, y] = (84, 80, 98, 255)
    # centro hundido
    for p in disc(S, c, c, 3.2): px[p] = GD
    return img

BUTTONS = {
    "spr_touch_jump":    ((70, 196, 92), ARROW_UP),
    "spr_touch_fire":    ((222, 62, 58), pistol()),
    "spr_touch_grab":    ((242, 176, 46), HAND),
    "spr_touch_ragdoll": ((128, 98, 206), knocked_head()),
    "spr_touch_start":   ((64, 142, 232), PLAY),
}
os.makedirs(out, exist_ok=True)
for name, (col, icon) in BUTTONS.items():
    for f in (0, 1):
        button(col + (255,), icon, f == 1).save(f"{out}/{name}_{f}.png")
dpad().save(f"{out}/spr_touch_dpad_0.png")
# hoja de vista previa (×6) sobre un fondo como el del juego
names = list(BUTTONS) 
sheet = Image.new("RGBA", (6 * (48 * 6 + 12) , 2 * 48 * 6 + 24), (52, 60, 74, 255))
sheet.alpha_composite(Image.open(f"{out}/spr_touch_dpad_0.png").resize((288, 288), Image.NEAREST), (6, 6))
for i, n in enumerate(names):
    for f in (0, 1):
        im = Image.open(f"{out}/{n}_{f}.png").resize((192, 192), Image.NEAREST)
        sheet.alpha_composite(im, (300 + i * 204, 6 + f * 300))
sheet.save(f"{out}/preview_touch.png")

def dpad_press(S=48, W=6, L=18):
    """Brazo DERECHO de la cruceta hundido (se dibuja girado para las otras direcciones).
    Mismo lienzo y centro que spr_touch_dpad: no toca el contorno."""
    img = Image.new("RGBA", (S, S), (0,0,0,0)); px = img.load(); c = S / 2; ci = S // 2
    P, RIM, LIT = (118, 114, 132, 255), (86, 82, 100, 255), (246, 242, 230, 255)
    for y in range(S):
        for x in range(S):
            fx, fy = x + .5 - c, y + .5 - c
            if W < fx <= L and abs(fy) <= W:                 # desde el borde del cuadrado central: los brazos nunca se pisan
                rim = abs(fy) > W - 1 or fx > L - 1 or fx < W + 1   # borde en sombra alrededor (sirve girado)
                px[x, y] = RIM if rim else P
    for r in range(3):                                         # flechita encendida
        for a in range(ci - 1 - r, ci + r + 1):
            px[ci + 15 - r, a] = LIT
    return img

dpad_press().save(f"{out}/spr_touch_dpad_press_0.png")
# vista: cruceta con derecha + arriba apretados (×6)
base = Image.open(f"{out}/spr_touch_dpad_0.png").copy(); pr = Image.open(f"{out}/spr_touch_dpad_press_0.png")
base.alpha_composite(pr); base.alpha_composite(pr.rotate(90))
v = Image.new("RGBA", (600, 300), (52, 60, 74, 255))
v.alpha_composite(Image.open(f"{out}/spr_touch_dpad_0.png").resize((288, 288), Image.NEAREST), (6, 6))
v.alpha_composite(base.resize((288, 288), Image.NEAREST), (306, 6))
v.save(f"{out}/preview_dpad.png")

def skip_letters():
    """Las letras SKIP del cartel del show (spr_skip_hand, filas 4-8), con su mismo rojo."""
    sign = frame0("spr_skip_hand"); sp = sign.load()
    red = sp[5, 4]
    rows = []
    for y in range(4, 9):
        rows.append("".join("#" if sp[x, y][0] > 150 and sp[x, y][1] < 90 else "." for x in range(5, 20)))
    return from_rows(rows, col=red)

for f in (0, 1):
    button((236, 226, 204, 255), skip_letters(), f == 1).save(f"{out}/spr_touch_skip_{f}.png")
# cuadro 2: YA VOTÓ (cara verde, letras blancas; suelto, no hundido)
_l = skip_letters(); _lp = _l.load()
for y in range(_l.height):
    for x in range(_l.width):
        if _lp[x, y][3]: _lp[x, y] = WHITE
button((70, 196, 92, 255), _l, False).save(f"{out}/spr_touch_skip_2.png")
v = Image.new("RGBA", (630, 210), (52, 60, 74, 255))
for f in (0, 1, 2): v.alpha_composite(Image.open(f"{out}/spr_touch_skip_{f}.png").resize((192, 192), Image.NEAREST), (6 + f * 210, 6))
v.save(f"{out}/preview_skip.png")

def tri_mask(S, oy, inset=0.0):
    """Triángulo que apunta a la DERECHA, desplazado oy px hacia abajo (píxeles cuyo centro cae adentro)."""
    A, B, C = (5 + inset, 4 + oy + inset * 1.6), (5 + inset, 27 + oy - inset * 1.6), (28 - inset * 2, 15.5 + oy)
    def side(p, q, r): return (q[0]-p[0])*(r[1]-p[1]) - (q[1]-p[1])*(r[0]-p[0])
    pts = set()
    for y in range(S):
        for x in range(S):
            P = (x + .5, y + .5)
            d1, d2, d3 = side(A, B, P), side(B, C, P), side(C, A, P)
            if (d1 >= 0 and d2 >= 0 and d3 >= 0) or (d1 <= 0 and d2 <= 0 and d3 <= 0): pts.add((x, y))
    return pts

def vote_button(color, pressed, S=32):
    img = Image.new("RGBA", (S, S), (0,0,0,0)); px = img.load()
    face_oy = 0 if not pressed else 2
    base = set()
    for oy in (face_oy, 1, 2): base |= tri_mask(S, oy - 1)
    face = tri_mask(S, face_oy - 1)
    hi = tri_mask(S, face_oy - 1, inset=3)
    k = 0.9 if pressed else 1.0
    for p in base: px[p] = shade(color, 0.45)
    for p in face:
        x, y = p
        px[p] = shade(color, 0.8 * k) if y > 15 + face_oy + 4 else shade(color, k)
    for p in hi:                                   # brillo arriba (solo la mitad de arriba del triángulo interior)
        if p[1] < 13 + face_oy: px[p] = shade(color, 1.22 * k)
    outline(img, base | face)
    return img

for f in (0, 1):
    vote_button((242, 176, 46, 255), f == 1).save(f"{out}/spr_touch_vote_{f}.png")
v = Image.new("RGBA", (630, 210), (90, 100, 120, 255))
r0 = Image.open(f"{out}/spr_touch_vote_0.png").resize((192, 192), Image.NEAREST)
v.alpha_composite(r0.transpose(Image.FLIP_LEFT_RIGHT), (6, 6)); v.alpha_composite(r0, (216, 6))
v.alpha_composite(Image.open(f"{out}/spr_touch_vote_1.png").resize((192, 192), Image.NEAREST), (426, 6))
v.save(f"{out}/preview_vote.png")
