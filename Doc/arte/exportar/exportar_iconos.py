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
    for w, hh, name in [(1280, 720, 'splash_horizontal_1280x720'), (720, 1280, 'splash_vertical_720x1280')]:
        s = bg(w, hh)
        ic = icon(5)
        y0 = (hh - (ic.height + 150)) // 2
        paste(s, ic, (w - ic.width) // 2, y0)
        text(s, (w // 2, y0 + ic.height + 50), 'RACOON RUMBLE', 40, anchor='ma')
        save(s, name)


if __name__ == '__main__':
    main()
