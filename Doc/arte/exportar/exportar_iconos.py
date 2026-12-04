"""Imágenes para exportar el juego (las pone el usuario a mano en Game Options):
instalador de Windows (header 150x57 y lateral 164x314, en .bmp como pide NSIS, y .png para ver), el .ico,
los íconos de Android (36 a 192) y pantallas de inicio (splash) 16:9 y vertical.
Uso: python Doc/arte/exportar/exportar_iconos.py   -> Doc/arte/exportar/salida/"""
import os, shutil
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(os.path.dirname(__file__), 'salida')
FONT = os.path.join(os.environ['LOCALAPPDATA'], 'Microsoft', 'Windows', 'Fonts', 'PressStart2P-Regular.ttf')
ICON = Image.open(os.path.join(ROOT, 'Doc', 'art', 'icono_juego_px.png')).convert('RGBA')   # 68x57, pixel art

GOLD, SHADOW = (240, 196, 70), (160, 40, 40)        # logo del juego (TV_COL_GOLD y su sombra)
BG_TOP, BG_BOT = (20, 14, 36), (42, 28, 66)          # violeta de la noche (mismo fondo que el ícono adaptativo)
STAR = (200, 190, 230)


def bg(w, h):
    im = Image.new('RGB', (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):   # degradé en franjas de 2 px (se ve pixel art)
        k = (y // 2 * 2) / max(1, h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(a + (b - a) * k) for a, b in zip(BG_TOP, BG_BOT)))
    for i in range(w * h // 900):   # estrellitas fijas (siempre las mismas)
        x, y = (i * 97 + 13) % w, (i * 53 + 7) % int(h * 0.6)
        d.point((x, y), fill=STAR)
    return im


def icon(scale):
    return ICON.resize((ICON.width * scale, ICON.height * scale), Image.NEAREST)


def text(im, xy, s, size, anchor='la', col=GOLD, shadow=True):
    """Press Start 2P (la letra del logo) sin suavizado: tamaño múltiplo de 8 para que quede nítida."""
    d = ImageDraw.Draw(im)
    d.fontmode = '1'
    f = ImageFont.truetype(FONT, size)
    o = max(1, size // 8)
    if shadow:
        d.text((xy[0] + o, xy[1] + o), s, font=f, fill=SHADOW, anchor=anchor)
    d.text(xy, s, font=f, fill=col, anchor=anchor)


def paste(im, ic, x, y):
    im.paste(ic, (x, y), ic)


def save(im, name, bmp=False):
    im.save(os.path.join(OUT, name + '.png'))
    if bmp:
        im.convert('RGB').save(os.path.join(OUT, name + '.bmp'))


def sprite(name, frame=0):
    """Un frame de un sprite del proyecto, en el orden del .yy."""
    import re
    d = os.path.join(ROOT, 'sprites', name)
    t = open(os.path.join(d, name + '.yy'), encoding='utf-8').read()
    ids = re.findall(r'"name":"([0-9a-f-]+)"', re.search(r'"frames":\[(.*?)\]', t, re.S).group(1))
    return Image.open(os.path.join(d, ids[frame] + '.png')).convert('RGBA')


def splash(bw, bh, name, k=4):
    """Trash City de noche (el cielo y la ciudad del menú), el tacho con un mapache encima, la cara del mapache y el
    nombre, y abajo "Hecho con GameMaker". Se arma en px del juego (bw x bh) y se agranda x k sin suavizado."""
    sky, city = sprite('spr_trashcity_sky'), sprite('spr_trashcity_city', 1)
    base = Image.new('RGBA', (bw, bh), sky.getpixel((0, sky.height - 1)))
    cx = (bw - sky.width) // 2   # centrado (en vertical se recortan los costados)
    base.paste(sky, (cx, 0), sky)
    base.paste(city, (cx, bh - city.height), city)
    can = sprite('spr_menu_trashcan')
    can_x = bw - can.width - (14 if bw > bh else 8)
    can_y = bh - can.height - 14   # encima de la franja de abajo (56 px / 4)
    paste(base, can, can_x, can_y)
    rac = sprite('spr_player_run')
    paste(base, rac, can_x + (can.width - rac.width) // 2, can_y - rac.height + 7)
    face = ICON
    fy = 18 if bw > bh else 40
    paste(base, face, (bw - face.width) // 2, fy)
    im = base.resize((bw * k, bh * k), Image.NEAREST).convert('RGB')
    W, H = im.size
    ty = (fy + face.height) * k + 24
    if bw > bh:
        text(im, (W // 2, ty), 'RACOON RUMBLE', 48, anchor='ma')
    else:
        text(im, (W // 2, ty), 'RACOON', 64, anchor='ma')
        text(im, (W // 2, ty + 80), 'RUMBLE', 64, anchor='ma')
    # Franja de abajo: "Hecho con GameMaker" (solo texto; el logo de GameMaker es de ellos)
    d = ImageDraw.Draw(im, 'RGBA')
    bh2 = 56
    d.rectangle([0, H - bh2, W, H], fill=(8, 6, 14, 210))
    d.line([(0, H - bh2), (W, H - bh2)], fill=GOLD + (255,), width=2)
    text(im, (W // 2, H - bh2 // 2), 'Hecho con GameMaker', 16, anchor='mm', col=(235, 235, 245))
    im.save(os.path.join(OUT, name + '.png'))


def banner():
    """Banner de Android TV (320x180, lo que se ve en la fila de apps del televisor): la ciudad de noche, la cara del
    mapache a la izquierda y el nombre grande a la derecha. Sin letra chica: se mira desde el sillón."""
    sky, city = sprite('spr_trashcity_sky'), sprite('spr_trashcity_city', 1)
    im = Image.new('RGBA', (320, 180))
    im.paste(sky, (0, 0), sky)
    im.paste(city, (0, 180 - city.height), city)
    shade = Image.new('RGBA', (320, 180), (8, 6, 14, 90))   # oscurece un poco para que resalte el nombre
    im = Image.alpha_composite(im, shade)
    paste(im, ICON, 22, (180 - ICON.height) // 2 - 6)
    im = im.convert('RGB')
    text(im, (206, 62), 'RACOON', 24, anchor='ma')
    text(im, (206, 98), 'RUMBLE', 24, anchor='ma')
    im.save(os.path.join(OUT, 'android_tv_banner_320x180.png'))


DENS = [('ldpi', 0.75), ('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)]


def adaptive():
    """Íconos adaptativos de Android (108dp por lado; el sistema recorta círculo, gota o cuadrado y solo se ve el
    centro de 72dp): el frente es el mapache de options/android/icons_adaptive; el fondo, el cielo de noche con
    estrellas. Se arma a 108 px y se agranda sin suavizado a cada densidad. También actualiza el proyecto."""
    base = bg(108, 108).convert('RGBA')
    for dens, k in DENS:
        n = int(108 * k)
        b = base.resize((n, n), Image.NEAREST)
        f = Image.open(os.path.join(ROOT, 'options', 'android', 'icons_adaptive', dens + '.png')).convert('RGBA')
        assert f.size == (n, n), (dens, f.size)
        b.save(os.path.join(ROOT, 'options', 'android', 'icons_adaptivebg', dens + '.png'))
        b.save(os.path.join(OUT, 'android_adaptativo_fondo_%s_%dx%d.png' % (dens, n, n)))
        f.save(os.path.join(OUT, 'android_adaptativo_frente_%s_%dx%d.png' % (dens, n, n)))


def main():
    os.makedirs(OUT, exist_ok=True)
    # Instalador: header (arriba a la derecha de cada paso)
    h = bg(150, 57)
    paste(h, icon(1), 2, 0)
    text(h, (72, 17), 'RACOON', 8)
    text(h, (72, 31), 'RUMBLE', 8)
    save(h, 'win_instalador_header_150x57', bmp=True)
    # Instalador: imagen lateral (bienvenida y final)
    f = bg(164, 314)
    ic = icon(2)
    paste(f, ic, (164 - ic.width) // 2, 50)
    text(f, (82, 190), 'RACOON', 16, anchor='ma')
    text(f, (82, 214), 'RUMBLE', 16, anchor='ma')
    text(f, (82, 290), 'TC15  2026', 8, anchor='ma', col=STAR, shadow=False)
    save(f, 'win_instalador_lateral_164x314', bmp=True)
    # Ícono de Windows (el mismo del juego)
    shutil.copy(os.path.join(ROOT, 'options', 'windows', 'icons', 'icon.ico'), os.path.join(OUT, 'win_icono.ico'))
    # Android: los mismos que usa el proyecto, con el nombre de cada densidad
    for dens, px in [('ldpi', 36), ('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
        im = Image.open(os.path.join(ROOT, 'options', 'android', 'icons', dens + '.png'))
        assert im.size == (px, px), (dens, im.size)
        im.save(os.path.join(OUT, 'android_icono_%s_%dx%d.png' % (dens, px, px)))
    # Pantalla de inicio (splash): horizontal 1280x720 (PC y celular acostado) y vertical 720x1280
    splash(320, 180, 'splash_horizontal_1280x720')
    shutil.copy(os.path.join(OUT, 'splash_horizontal_1280x720.png'), os.path.join(OUT, 'win_pantalla_inicial_1280x720.png'))   # la misma, con nombre de Windows
    splash(180, 320, 'splash_vertical_720x1280')
    banner()
    adaptive()


if __name__ == '__main__':
    main()
