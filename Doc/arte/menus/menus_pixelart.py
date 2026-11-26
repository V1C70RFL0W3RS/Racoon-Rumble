# Arte de los menús (M4, estilo TCTV). Dibuja cada sprite píxel a píxel y guarda los cuadros en Doc/arte/menus/out/.
# Uso (desde la carpeta del proyecto): python -I Doc/arte/menus/menus_pixelart.py
# Colores clave del mapache (sh_player_tint): KEY_MID #726D67 y KEY_LIGHT #B1A8A1 -> se tiñen con el color del jugador.
import os, random
from PIL import Image, ImageDraw

OUT = "Doc/arte/menus/out"
os.makedirs(OUT, exist_ok=True)
INK = (20, 16, 24, 255)          # contorno
KEY_MID = (114, 109, 103, 255)
KEY_LIGHT = (177, 168, 161, 255)
PAW = (52, 46, 44, 255)          # mano oscura (no se tiñe)
PAW_HI = (78, 70, 66, 255)

def save(im, name):
    im.save(f"{OUT}/{name}.png")

def rect(d, x1, y1, x2, y2, c):
    d.rectangle([x1, y1, x2, y2], fill=c)

# --- spr_ui_button: 3 cuadros (normal / foco / apretado), 32x16, se dibuja como nine-slice de borde 4 ---------------
def button(fill, hi, lo, pressed=False):
    im = Image.new("RGBA", (32, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rect(d, 1, 0, 30, 15, INK); rect(d, 0, 1, 31, 14, INK)          # contorno con esquinas recortadas
    rect(d, 1, 1, 30, 14, fill)
    top, bot = (lo, hi) if pressed else (hi, lo)
    rect(d, 2, 1, 29, 2, top); rect(d, 1, 2, 2, 13, top)              # relieve
    rect(d, 2, 13, 29, 14, bot); rect(d, 29, 2, 30, 13, bot)
    return im
for i, args in enumerate([((18, 58, 28, 255), (44, 106, 58, 255), (10, 36, 18, 255)),
                          ((60, 230, 90, 255), (157, 255, 176, 255), (31, 154, 55, 255)),
                          ((60, 230, 90, 255), (157, 255, 176, 255), (31, 154, 55, 255), True)]):
    save(button(*args), f"spr_ui_button_{i}")

# --- spr_menu_tv_frame: marco de la tele (nine-slice de borde 16), 48x48, centro transparente -------------------------
im = Image.new("RGBA", (48, 48), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
PL, PL_HI, PL_LO = (52, 50, 56, 255), (78, 76, 84, 255), (30, 28, 34, 255)
rect(d, 0, 0, 47, 47, INK); rect(d, 1, 1, 46, 46, PL)
rect(d, 1, 1, 46, 2, PL_HI); rect(d, 1, 1, 2, 46, PL_HI); rect(d, 1, 45, 46, 46, PL_LO); rect(d, 45, 1, 46, 46, PL_LO)
rect(d, 13, 13, 34, 34, INK)                                           # borde de la pantalla
d.rectangle([14, 14, 33, 33], fill=(0, 0, 0, 0))
for (x, y) in ((14, 14), (33, 14), (14, 33), (33, 33)):                # esquinas redondeadas de la pantalla
    im.putpixel((x, y), INK)
save(im, "spr_menu_tv_frame_0")

# --- spr_trashcity_sky: cielo de noche 320x180 con luna y estrellas ---------------------------------------------------
random.seed(15)
im = Image.new("RGBA", (320, 180)); d = ImageDraw.Draw(im)
top, mid, bot = (11, 15, 42), (42, 29, 74), (90, 45, 74)
for y in range(180):
    t = y / 179
    a, b, u = (top, mid, t / 0.55) if t < 0.55 else (mid, bot, (t - 0.55) / 0.45)
    c = tuple(round(a[k] + (b[k] - a[k]) * min(1, u)) for k in range(3))
    c = tuple(v - (v % 6) for v in c)                                   # bandas (pixel art, sin degradé liso)
    d.line([(0, y), (319, y)], fill=c + (255,))
for _ in range(70):
    x, y = random.randrange(320), random.randrange(110)
    im.putpixel((x, y), (255, 255, 230, 255) if random.random() < 0.3 else (180, 180, 210, 255))
mx, my, r = 252, 34, 13                                                 # luna
d.ellipse([mx - r - 2, my - r - 2, mx + r + 2, my + r + 2], fill=(70, 60, 110, 255))
d.ellipse([mx - r, my - r, mx + r, my + r], fill=(242, 230, 176, 255))
for (cx, cy, cr) in ((-4, -3, 3), (5, 4, 2), (3, -6, 2), (-5, 6, 2)):
    d.ellipse([mx + cx - cr, my + cy - cr, mx + cx + cr, my + cy + cr], fill=(214, 200, 150, 255))
save(im, "spr_trashcity_sky_0")

# --- spr_trashcity_city: 4 cuadros 320x120 (edificios con distintas ventanas prendidas), origen abajo a la izquierda ---
random.seed(7)
far = []; x = 0
while x < 320:
    w = random.randint(18, 34); h = random.randint(40, 80); far.append((x, w, h)); x += w + random.randint(0, 4)
near = []; x = -6
while x < 320:
    w = random.randint(24, 46); h = random.randint(26, 64); near.append((x, w, h)); x += w + random.randint(2, 8)
FAR, NEAR, NEAR_HI = (44, 34, 72, 255), (20, 15, 36, 255), (34, 26, 56, 255)
WIN_OFF, WIN_ON, WIN_ON2 = (36, 28, 58, 255), (255, 216, 106, 255), (255, 180, 80, 255)
windows = []
base = Image.new("RGBA", (320, 120), (0, 0, 0, 0)); d = ImageDraw.Draw(base)
for (x, w, h) in far:
    rect(d, x, 120 - h, x + w - 1, 119, FAR)
    if random.random() < 0.5: rect(d, x + w // 2, 120 - h - 6, x + w // 2, 120 - h - 1, FAR)   # antena
for (x, w, h) in near:
    rect(d, x, 120 - h, x + w - 1, 119, NEAR); rect(d, x, 120 - h, x + w - 1, 120 - h, NEAR_HI)
    if random.random() < 0.4: rect(d, x + 4, 120 - h - 7, x + 11, 120 - h - 1, NEAR)          # tanque de agua
    for wy in range(120 - h + 5, 112, 7):
        for wx in range(x + 4, x + w - 5, 6):
            if 0 <= wx < 317: windows.append((wx, wy)); rect(d, wx, wy, wx + 2, wy + 3, WIN_OFF)
rect(d, 0, 112, 319, 119, (14, 10, 24, 255))                            # calle
for f in range(4):
    im = base.copy(); d = ImageDraw.Draw(im); rnd = random.Random(100 + f)
    for (wx, wy) in windows:
        if rnd.random() < 0.33: rect(d, wx, wy, wx + 2, wy + 3, WIN_ON if rnd.random() < 0.7 else WIN_ON2)
    save(im, f"spr_trashcity_city_{f}")

# --- spr_pause_remote: control remoto 64x140 (los botones del menú se dibujan encima, zona y 26..104) ----------------
im = Image.new("RGBA", (64, 140), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
BODY, BODY_HI, BODY_LO = (38, 38, 44, 255), (66, 66, 76, 255), (22, 22, 26, 255)
d.rounded_rectangle([0, 0, 63, 139], 10, fill=INK)
d.rounded_rectangle([1, 1, 62, 138], 9, fill=BODY)
rect(d, 4, 2, 59, 3, BODY_HI); rect(d, 2, 6, 3, 132, BODY_HI); rect(d, 60, 6, 61, 132, BODY_LO)
d.ellipse([27, 5, 36, 14], fill=INK); d.ellipse([28, 6, 35, 13], fill=(210, 40, 40, 255)); im.putpixel((30, 8), (255, 140, 140, 255))  # encendido
rect(d, 8, 9, 10, 10, (120, 20, 20, 255))                               # led
rect(d, 6, 22, 57, 107, BODY_LO)                                        # panel de los botones del menú
cols = [(200, 60, 60, 255), (60, 170, 80, 255), (230, 200, 60, 255), (60, 110, 210, 255)]
for i, c in enumerate(cols):                                            # botones de colores de abajo
    rect(d, 9 + i * 12, 113, 17 + i * 12, 117, INK); rect(d, 10 + i * 12, 114, 16 + i * 12, 116, c)
for row in range(2):
    for col in range(4):
        x, y = 10 + col * 12, 122 + row * 7
        rect(d, x, y, x + 6, y + 4, INK); rect(d, x + 1, y + 1, x + 5, y + 3, (90, 90, 100, 255))
save(im, "spr_pause_remote_0")

# --- spr_pause_hand: mano de mapache que agarra el control desde abajo, 80x60 (pelaje en colores clave: se tiñe) -----
im = Image.new("RGBA", (80, 60), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.polygon([(22, 59), (30, 26), (54, 22), (66, 59)], fill=INK)            # antebrazo
d.polygon([(24, 59), (31, 28), (53, 24), (64, 59)], fill=KEY_MID)
for y0 in (34, 44, 54):                                                 # rayas del pelaje
    d.line([(29, y0), (57, y0 - 3)], fill=KEY_LIGHT, width=3)
d.rounded_rectangle([6, 10, 74, 34], 8, fill=INK)                       # palma
d.rounded_rectangle([7, 11, 73, 33], 7, fill=PAW)
rect(d, 10, 12, 70, 13, PAW_HI)
for i in range(4):                                                      # dedos sobre el control
    fx = 9 + i * 16
    d.rounded_rectangle([fx, 2, fx + 12, 16], 5, fill=INK)
    d.rounded_rectangle([fx + 1, 3, fx + 11, 15], 4, fill=PAW)
    rect(d, fx + 3, 4, fx + 8, 5, PAW_HI)
save(im, "spr_pause_hand_0")

# --- spr_touch_pause: botón táctil de pausa (estilo de spr_touch_*), 2 cuadros 32x32 ---------------------------------
def touch_pause(pressed):
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    oy = 1 if pressed else 0
    base, hi, lo = (70, 74, 96, 255), (110, 116, 146, 255), (44, 46, 64, 255)
    d.ellipse([1, 1 + oy, 30, 30], fill=INK)
    d.ellipse([2, 2 + oy, 29, 29], fill=lo)
    d.ellipse([2, 2 + oy, 29, 26 + oy], fill=base)
    if not pressed: d.ellipse([6, 5, 17, 14], fill=hi)
    for x in (11, 18):                                                  # ícono II
        rect(d, x, 10 + oy, x + 3, 21 + oy, INK); rect(d, x, 9 + oy, x + 2, 20 + oy, (240, 236, 220, 255))
    return im
save(touch_pause(False), "spr_touch_pause_0"); save(touch_pause(True), "spr_touch_pause_1")

print("ok", sorted(os.listdir(OUT)))

# --- spr_ui_icons: íconos de 12x12 para las placas táctiles (blancos: se tiñen al dibujar) ---------------------------
# 0 jugar · 1 crear (+) · 2 unirse (flechas) · 3 opciones (engranaje) · 4 créditos (estrella) · 5 salir (puerta) · 6 volver
# 7 perfil (cabeza de mapache) · 8 teletienda (bolsa)
ICONS = [
    ["............", ".##.........", ".###........", ".####.......", ".#####......", ".######.....",
     ".######.....", ".#####......", ".####.......", ".###........", ".##.........", "............"],
    ["............", ".....##.....", ".....##.....", ".....##.....", ".....##.....", ".##########.",
     ".##########.", ".....##.....", ".....##.....", ".....##.....", ".....##.....", "............"],
    ["............", "........#...", "........##..", ".##########.", "........##..", "........#...",
     "...#........", "..##........", ".##########.", "..##........", "...#........", "............"],
    ["............", ".....##.....", "..#.####.#..", "..########..", "...##..##...", ".###....###.",
     ".###....###.", "...##..##...", "..########..", "..#.####.#..", ".....##.....", "............"],
    ["............", ".....##.....", ".....##.....", "....####....", ".##########.", "..########..",
     "...######...", "...######...", "..###..###..", "..##....##..", ".##......##.", "............"],
    ["............", ".#######....", ".#.....#....", ".#.....#....", ".#.....#.#..", ".#...#.#.##.",
     ".#.....#.##.", ".#.....#.#..", ".#.....#....", ".#.....#....", ".#######....", "............"],
    ["............", "....#.......", "...##.......", "..##########", ".###########", "..##########",
     "...##.......", "....#.......", "............", "............", "............", "............"],
    # 7 perfil (cabeza de mapache con su antifaz: los ojos quedan huecos)
    ["............", ".##......##.", ".###....###.", ".##########.", "############", "##..####..##",
     "#...####...#", "############", ".##########.", "..########..", "....####....", "............"],
    # 8 teletienda (bolsa de compras con manija)
    ["............", "....####....", "...#....#...", "...#....#...", ".##########.", ".##########.",
     ".###.##.###.", ".##########.", ".##########.", ".##########.", "..########..", "............"],
]
for i, rows in enumerate(ICONS):
    im = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == "#": im.putpixel((x, y), (255, 255, 255, 255))
    save(im, f"spr_ui_icons_{i}")
print("iconos ok")
