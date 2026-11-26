# Arte de los perfiles (P2): los 14 gorros nuevos de spr_hats y el tacho del spawner de los mapas (spr_trashcan).
# Uso (desde la carpeta del proyecto): python -I Doc/arte/perfiles/perfiles_pixelart.py
# Salida: Doc/arte/perfiles/out/ (un PNG por cuadro) y una lámina ampliada para revisar (preview_*.png).
# Los gorros miden 16x16, miran a la DERECHA (como el mapache) y se apoyan en la fila 15, como los que ya había.
# Cada gorro es un dibujo en texto: una letra = un color de su paleta, "." = transparente. Las filas se apoyan
# abajo solas (se agregan filas vacías arriba) y se completan con "." a la derecha.
import os, re
from PIL import Image, ImageDraw

OUT = "Doc/arte/perfiles/out"
os.makedirs(OUT, exist_ok=True)
INK = (20, 16, 20, 255)   # contorno (el mismo de los gorros de antes)

def art(rows, pal, w=16, h=16):
    assert len(rows) <= h, "demasiadas filas"
    rows = ["." * w] * (h - len(rows)) + rows
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    full = {"a": INK, **pal}
    for y, r in enumerate(rows):
        assert len(r) <= w, f"fila demasiado larga: {r!r}"
        for x, ch in enumerate(r.ljust(w, ".")):
            if ch != ".":
                c = full[ch]
                im.putpixel((x, y), c if len(c) == 4 else c + (255,))
    return im

HATS = {}   # id -> imagen (en el orden de scr_hats: frames 5..18)

HATS["cono"] = art([
    ".......aa",
    "......ahba",
    "......ahba",
    ".....awwwwa",
    ".....ahbbba",
    "....ahbbbbba",
    "....awwwwwwa",
    "...ahbbbbbbba",
    "..aaaaaaaaaaaaa",
    "..addddddddddda",
    "..aaaaaaaaaaaaa",
], {"b": (240, 120, 30), "h": (255, 170, 90), "w": (240, 240, 240), "d": (150, 60, 20)})

HATS["bolsa"] = art([
    "...a.a.a.a.a",
    "...ahahahaha",
    "...ahbbbbbbda",
    "..ahbbbbbbbbda",
    "..ahbbbbbbbbda",
    "..ahbbbdbbbbda",
    "..ahbbbbdbbbda",
    "..adddddddddda",
    "..aaaaaaaaaaaa",
], {"b": (190, 150, 100), "h": (225, 190, 140), "d": (145, 105, 65)})

HATS["fiesta"] = art([
    ".......aa",
    "......awwa",
    "......awwa",
    ".......apa",
    "......appka",
    "......ayyya",
    ".....apppkpa",
    ".....ayyyyya",
    "....appppkppa",
    "....ayyyyyyya",
    "...apppppkpppa",
    "..aaaaaaaaaaaaa",
], {"p": (230, 80, 160), "k": (170, 40, 110), "y": (250, 210, 60), "w": (255, 255, 255)})

HATS["bandana"] = art([
    ".....aaaaaa",
    "....arrwrrra",
    "...arrrrrwrra",
    "..arwrrrrrrrra",
    "..arrrrwrrrwra",
    "adaddddddddddda",
    "adra",
    ".aa",
], {"r": (200, 40, 40), "w": (245, 235, 230), "d": (130, 20, 25)})

HATS["helice"] = art([
    ".aaaaaa.aaaaaa",
    ".agggggagggggа".replace("а", "a"),
    ".aaaaaaaaaaaaa",
    ".......a",
    ".....aaaaa",
    "....abbyyrra",
    "...abbbyyrrra",
    "..abbbbyyrrrra",
    "..abbbbyyrrrraaa",
    "..addddddddddddd",
    "..aaaaaaaaaaaaaa",
], {"g": (60, 200, 90), "b": (55, 100, 200), "y": (240, 200, 50), "r": (210, 50, 50), "d": (40, 60, 120)})

HATS["vikingo"] = art([
    ".a...........a",
    ".ha.........ah",
    ".hha.aaaaa.ahh",
    "..hhaglllgahh",
    "...aglllllga",
    "..aggllllllga",
    "..agggggggggga",
    "..aBBBBBBBBBBa",
    "..aBrBBrBBrBBa",
    "..aaaaaaaaaaaa",
], {"h": (235, 220, 180), "g": (140, 145, 155), "l": (195, 200, 210), "B": (120, 78, 44), "r": (235, 190, 50)})

HATS["pirata"] = art([
    "....aaaaaaa",
    "...akkkkkkka",
    "..akkkkwkkkka",
    "..akkkwwwkkka",
    ".aakkkkwkkkkaa",
    "akkkkkkkkkkkkka",
    "aGGGGGGGGGGGGGa",
    ".aaaaaaaaaaaaa",
], {"k": (40, 36, 44), "w": (240, 240, 230), "G": (235, 190, 50)})

HATS["chef"] = art([
    ".....aaa.aaa",
    "....awwwawwwa",
    "...awwwwwwwwwa",
    "...awwwwwwwwsa",
    "...awwwwwwwwsa",
    "....awwwwwwsa",
    "....awwwwwwsa",
    "...aaaaaaaaaaa",
    "...awwwwwwwwsa",
    "...asssssssssa",
    "...aaaaaaaaaaa",
], {"w": (250, 250, 250), "s": (200, 200, 210)})

HATS["casco_obra"] = art([
    "......aaa",
    "....aaYYYaa",
    "...aYyYYYYYa",
    "..aYyYYYYYYYa",
    "..aYYYYYYYYYa",
    "aaaYYYYYYYYYaaa",
    "aDDDDDDDDDDDDDa",
    "aaaaaaaaaaaaaaa",
], {"Y": (240, 200, 40), "y": (255, 240, 140), "D": (180, 130, 20)})

HATS["copa"] = art([
    "...aaaaaaaaa",
    "...akKkkkkka",
    "...akKkkkkka",
    "...akKkkkkka",
    "...akKkkkkka",
    "...aRRRRRRRa",
    "...aRRRRRRRa",
    "aaaakkkkkkkaaaa",
    "akkkkkkkkkkkkka",
    "aaaaaaaaaaaaaaa",
], {"k": (40, 36, 44), "K": (90, 84, 100), "R": (200, 40, 50)})

HATS["mago"] = art([
    ".........aa",
    "........apa",
    ".......appa",
    "......appPa",
    "......apppa",
    ".....appyppa",
    ".....apPppa",
    "....appppypa",
    "....apPpppppa",
    "...appypPppppa",
    "aaaaaaaaaaaaaaa",
    "adddddddddddddda",
    "aaaaaaaaaaaaaaaa",
], {"p": (110, 60, 180), "P": (160, 110, 230), "y": (250, 220, 80), "d": (70, 35, 120)})

HATS["corona_lata"] = art([
    "...a...a...a",
    "..ala.ala.ala",
    "..allaalllaalla",
    "..alllllllllla",
    "..aLlllbllllLa",
    "..alblllllblla",
    "..aLLLLLLLLLLa",
    "..aaaaaaaaaaaa",
], {"l": (175, 180, 190), "L": (120, 125, 135), "b": (85, 90, 100)})

HATS["calavera"] = art([
    "....aaaaaa",
    "...awwwwwwa",
    "..awwwwwwwwa",
    "..awaawwaawa",
    "..awaawwaawa",
    "..awwwwawwsa",
    "...awwwwwsa",
    "...awawawaa",
    "....aaaaaa",
], {"w": (240, 235, 220), "s": (190, 185, 170)})

HATS["tapa_tacho"] = art([
    "......aaaa",
    "......aMMa",
    "...aaaaaaaaaa",
    "..aMmmmmmmmmMa",
    ".aMMMMMMMMMMMMa",
    ".aDDDDDDDDDDDDa",
    ".aaaaaaaaaaaaaa",
], {"M": (110, 130, 120), "m": (160, 180, 170), "D": (70, 85, 78)})

ORDER = ["cono", "bolsa", "fiesta", "bandana", "helice", "vikingo", "pirata", "chef", "casco_obra",
         "copa", "mago", "corona_lata", "calavera", "tapa_tacho"]
for i, k in enumerate(ORDER):
    HATS[k].save(f"{OUT}/hat_{5 + i:02d}_{k}.png")

# --- spr_trashcan: tacho ABIERTO del spawner de los mapas, 24x16, origen abajo al centro --------------------------
# Se ve la boca oscura arriba (de ahí "sale" el objeto), aros de metal y una abolladura.
def trashcan_map():
    W, H = 24, 16
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    body, hi, lo, dark = (96, 118, 108, 255), (146, 170, 158, 255), (62, 78, 70, 255), (26, 30, 30, 255)
    rim, rim_hi = (128, 150, 140, 255), (188, 206, 196, 255)
    # Boca (borde de arriba) un poco más ancha que el cuerpo.
    d.rectangle([1, 0, 22, 4], fill=INK)
    d.rectangle([2, 1, 21, 3], fill=rim)
    d.line([(3, 1), (20, 1)], fill=rim_hi)
    d.rectangle([4, 2, 19, 3], fill=dark)                    # adentro, oscuro: se ve que está abierto
    d.line([(5, 3), (18, 3)], fill=(40, 46, 44, 255))
    # Cuerpo que se angosta un poco hacia abajo.
    for y in range(5, 16):
        x1 = 3 + (y - 4) // 6; x2 = 20 - (y - 4) // 6
        d.line([(x1, y), (x2, y)], fill=INK)
        if y < 15:
            d.line([(x1 + 1, y), (x2 - 1, y)], fill=body)
            im.putpixel((x1 + 2, y), hi); im.putpixel((x1 + 3, y), hi)    # brillo a la izquierda
            im.putpixel((x2 - 2, y), lo)                                   # sombra a la derecha
    for x in (8, 12, 16):                                                  # costillas verticales
        for y in range(5, 15):
            im.putpixel((x, y), lo)
    for y in (7, 12):                                                      # aros
        x1 = 4 + (y - 4) // 6; x2 = 19 - (y - 4) // 6
        d.line([(x1, y), (x2, y)], fill=rim)
    im.putpixel((14, 9), dark); im.putpixel((15, 9), lo); im.putpixel((14, 10), lo)   # abolladura
    return im

trashcan_map().save(f"{OUT}/spr_trashcan_0.png")

# --- spr_menu_trashcan: el tacho del menú del celular (el mapache del perfil se para en la tapa), 48x56 ------------
# Tapa algo ladeada con manija, una abolladura, aros, una pegatina de TC15 y una cáscara de banana colgando.
# El mapache se apoya en la tapa: UI_MENU_CAN_LID (scr_config) = 56 - fila de arriba de la tapa (sin la manija).
MENU_CAN_LID_TOP = 9
def trashcan_menu():
    W, H = 48, 56
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    body, hi, hi2, lo, lo2 = (92, 118, 112, 255), (140, 168, 158, 255), (190, 214, 202, 255), (60, 78, 74, 255), (40, 52, 50, 255)
    gap = (24, 22, 26, 255)
    # Cuerpo: se angosta un poco hacia abajo, contorno, brillo a la izquierda y sombra a la derecha.
    for y in range(17, 56):
        k = (y - 17) // 13
        x1, x2 = 6 + k, 41 - k
        d.line([(x1, y), (x2, y)], fill=INK)
        if y < 55:
            d.line([(x1 + 1, y), (x2 - 1, y)], fill=body)
            d.line([(x1 + 3, y), (x1 + 5, y)], fill=hi); im.putpixel((x1 + 4, y), hi2)
            d.line([(x2 - 4, y), (x2 - 1, y)], fill=lo); im.putpixel((x2 - 1, y), lo2)
    for x in (15, 24, 33):                                   # costillas
        for y in range(20, 53):
            im.putpixel((x, y), lo); im.putpixel((x + 1, y), hi)
    for y in (23, 46):                                       # aros
        k = (y - 17) // 13
        d.line([(7 + k, y), (40 - k, y)], fill=lo2); d.line([(7 + k, y - 1), (40 - k, y - 1)], fill=hi)
    # Abolladura (abajo a la derecha).
    for (x, y) in ((28, 36), (29, 35), (30, 35), (31, 36), (32, 37), (29, 37), (30, 38), (31, 38)):
        im.putpixel((x, y), lo2)
    for (x, y) in ((29, 36), (30, 36), (30, 37)):
        im.putpixel((x, y), lo)
    # Pegatina TC15 (naranja del canal), un poco torcida.
    d.rectangle([9, 29, 26, 37], fill=INK); d.rectangle([10, 30, 25, 36], fill=(232, 112, 40, 255))
    for (x, y) in ((12, 31), (13, 31), (14, 31), (13, 32), (13, 33), (13, 34),                  # T
                   (16, 31), (17, 31), (18, 31), (16, 32), (16, 33), (16, 34), (17, 34), (18, 34)):  # C
        im.putpixel((x, y), (255, 236, 200, 255))
    for (x, y) in ((20, 31), (20, 32), (20, 33), (20, 34),                                   # 1
                   (22, 31), (23, 31), (24, 31), (22, 32), (22, 33), (23, 33), (24, 33), (24, 34), (22, 35), (23, 35), (24, 35)):  # 5
        im.putpixel((x, y), (255, 236, 200, 255))
    # Boca del tacho que asoma bajo la tapa ladeada (basura oscura con algo verde).
    d.rectangle([5, 15, 42, 17], fill=INK); d.rectangle([7, 16, 40, 16], fill=gap)
    for x in (10, 11, 19, 27, 28, 35):
        im.putpixel((x, 16), (70, 150, 60, 255))
    # Tapa: un poco más ancha, ladeada (más alta a la izquierda), con borde claro y manija en el centro.
    lid, lid_hi, lid_lo = (120, 146, 138, 255), (196, 220, 208, 255), (70, 90, 84, 255)
    for x in range(2, 46):
        top = MENU_CAN_LID_TOP + (x - 2) * 4 // 44       # 9 a la izquierda, 13 a la derecha
        d.line([(x, top), (x, top + 4)], fill=INK)
        if 2 < x < 45:
            d.line([(x, top + 1), (x, top + 3)], fill=lid)
            im.putpixel((x, top + 1), lid_hi)
            im.putpixel((x, top + 3), lid_lo)
    d.rectangle([20, 5, 27, 9], fill=INK); d.rectangle([21, 6, 26, 8], fill=lid); d.line([(21, 6), (26, 6)], fill=lid_hi)
    d.rectangle([22, 8, 25, 9], fill=INK)                  # hueco de la manija
    # Cáscara de banana colgando del borde derecho.
    ban, ban_lo, ban_dk = (250, 214, 70, 255), (214, 164, 40, 255), (120, 80, 30, 255)
    for (x, y, c) in ((40, 14, ban), (41, 14, ban), (42, 15, ban), (43, 16, ban), (43, 17, ban_lo), (44, 18, ban_lo),
                      (44, 19, ban), (44, 20, ban_lo), (43, 21, ban_dk), (39, 15, ban_lo), (38, 16, ban), (38, 17, ban_lo),
                      (37, 18, ban_dk), (42, 14, ban_dk)):
        im.putpixel((x, y), c)
    return im

trashcan_menu().save(f"{OUT}/spr_menu_trashcan_0.png")

# --- Láminas de revisión (ampliadas, sobre fondo oscuro) ---------------------------------------------------------
def sheet(ims, z, name):
    w = sum(i.width for i in ims) * z + (len(ims) + 1) * 8
    h = max(i.height for i in ims) * z + 16
    sh = Image.new("RGBA", (w, h), (40, 40, 60, 255)); x = 8
    for i in ims:
        r = i.resize((i.width * z, i.height * z), Image.NEAREST); sh.paste(r, (x, 8), r); x += r.width + 8
    sh.save(f"{OUT}/{name}.png")

sheet([HATS[k] for k in ORDER], 6, "preview_hats")
sheet([trashcan_map()], 8, "preview_trashcan")
sheet([trashcan_menu()], 6, "preview_menu_trashcan")
print("ok:", len(ORDER), "gorros + tacho en", OUT)
