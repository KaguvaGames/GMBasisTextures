"""Draws the demo's pictures (cartoon sprites and a background) into art/. Everything is made here, nothing is taken from anywhere.

    python tools/make_art.py          needs Pillow
"""
import math, pathlib, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops

OUT = pathlib.Path(__file__).resolve().parents[1] / 'art'
S = 4  # everything is drawn four times larger, then made smaller: smooth edges
INK = (44, 36, 66, 255)


def sheet(w, h):
    im = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def small(im):
    """Smaller without dark edges: colours weighted by alpha, then spread into the empty part"""
    a = im.getchannel('A')
    pre = Image.merge('RGBA', [ImageChops.multiply(im.getchannel(c), a) for c in 'RGB'] + [a]).resize((im.width // S, im.height // S), Image.BOX)
    out = Image.new('RGBA', pre.size)
    src, dst = pre.load(), out.load()
    for y in range(pre.height):
        for x in range(pre.width):
            r, g, b, al = src[x, y]
            dst[x, y] = (min(255, r * 255 // al), min(255, g * 255 // al), min(255, b * 255 // al), al) if al else (0, 0, 0, 0)
    return out


def ell(d, x, y, rx, ry, fill, line=3):
    d.ellipse([(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S], fill=fill, outline=INK, width=line * S)


def box(d, x0, y0, x1, y1, r, fill, line=3):
    d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], r * S, fill=fill, outline=INK, width=line * S)


def shade(im, light=(255, 255, 255), dark=(40, 20, 90), amount=70):
    """A soft light from the top left on everything that is painted"""
    w, h = im.size
    ramp = Image.linear_gradient('L').resize((w, h)).rotate(20, expand=False, fillcolor=128)
    a = im.getchannel('A')
    top = Image.new('RGBA', im.size, light + (0,)); top.putalpha(ramp.point(lambda v: max(0, 128 - v) * amount // 128))
    low = Image.new('RGBA', im.size, dark + (0,)); low.putalpha(ramp.point(lambda v: max(0, v - 128) * amount // 128))
    out = Image.alpha_composite(Image.alpha_composite(im, top), low)
    out.putalpha(a)
    return out


def strip(frames, name):
    w, h = frames[0].size
    im = Image.new('RGBA', (w * len(frames), h))
    for i, f in enumerate(frames):
        im.paste(f, (i * w, 0))
    im.save(OUT / (f'{name}_strip{len(frames)}.png' if len(frames) > 1 else f'{name}.png'), optimize=True)


def robot(t):
    im, d = sheet(128, 128)
    k = math.sin(t * math.tau); bob = abs(math.cos(t * math.tau)) * 5
    for side in (-1, 1):  # legs and arms
        box(d, 64 + side * 16 - 8 + side * k * 6, 92, 64 + side * 16 + 8 + side * k * 6, 120, 6, (108, 122, 160, 255))
        ell(d, 64 + side * 40, 72 + side * k * 10 - bob, 9, 14, (255, 186, 73, 255))
    box(d, 34, 50 - bob, 94, 100 - bob, 14, (72, 182, 214, 255))
    box(d, 46, 74 - bob, 82, 92 - bob, 5, (238, 246, 250, 255), 2)
    for i in range(3):
        ell(d, 54 + i * 10, 83 - bob, 3, 3, [(240, 84, 84, 255), (250, 205, 70, 255), (90, 205, 120, 255)][(i + int(t * 8)) % 3], 1)
    box(d, 30, 16 - bob, 98, 58 - bob, 16, (112, 214, 236, 255))
    box(d, 40, 25 - bob, 88, 48 - bob, 9, (40, 52, 84, 255), 2)
    blink = 1.5 if t > 0.8 else 7
    for x in (54, 74):
        ell(d, x, 36 - bob, 5, blink, (150, 255, 220, 255), 0)
    d.line([(64 * S, (16 - bob) * S), (64 * S, (7 - bob) * S)], fill=INK, width=3 * S)
    ell(d, 64, 6 - bob * 0.6, 5, 5, (240, 84, 84, 255), 2)
    return small(shade(im))


def coin(t):
    im, d = sheet(64, 64)
    r = max(3, abs(math.cos(t * math.pi)) * 26)
    ell(d, 32, 32, r, 26, (255, 200, 46, 255))
    if r > 9:
        ell(d, 32, 32, r * 0.66, 18, (255, 226, 112, 255), 2)
        d.polygon([(32 * S + math.cos(a) * r * 0.42 * S * q, 32 * S + math.sin(a) * 12 * S * q) for i in range(10) for a, q in [(i * math.pi / 5 - math.pi / 2, 1 if i % 2 == 0 else 0.45)]], fill=(214, 140, 24, 255))
    return small(shade(im, amount=90))


def tree(seed):
    rnd = random.Random(seed)
    im, d = sheet(192, 240)
    box(d, 82, 150, 110, 234, 8, (142, 92, 58, 255))
    for i in range(16):
        a, r = i * 2.4, 14 + 48 * (i / 16) ** 0.5
        g = rnd.randint(-16, 16)
        ell(d, 96 + math.cos(a) * r * 1.1, 88 + math.sin(a) * r * 0.9, 34, 31, (74 + g, 176 + g, 92 + g // 2, 255))
    for i in range(14):
        ell(d, 96 + rnd.uniform(-58, 58), 88 + rnd.uniform(-46, 46), 7, 7, (236, 78, 92, 255), 2)
    return small(shade(im, amount=100))


def cloud(seed):
    rnd = random.Random(seed)
    im = Image.new('L', (256 * S, 128 * S), 0); d = ImageDraw.Draw(im)
    for i in range(9):
        x, r = 52 + i * 19, 20 + 22 * math.sin((i + 1) / 10 * math.pi) + rnd.uniform(-4, 4)
        d.ellipse([(x - r) * S, (76 - r) * S, (x + r) * S, (76 + r * 0.7) * S], fill=235)
    im = im.filter(ImageFilter.GaussianBlur(5 * S)).resize((256, 128), Image.LANCZOS)
    out = Image.new('RGBA', im.size); ramp = Image.linear_gradient('L').resize(im.size)
    out.paste(Image.composite(Image.new('RGB', im.size, (188, 208, 240)), Image.new('RGB', im.size, (255, 255, 255)), ramp))
    out.putalpha(im)
    return out


def glow():
    im = Image.new('RGBA', (128, 128)); p = im.load()
    for y in range(128):
        for x in range(128):
            v = max(0.0, 1 - math.hypot(x - 63.5, y - 63.5) / 63)
            p[x, y] = (255, 214, 120, int(255 * v * v))
    return im


def button():
    im, d = sheet(96, 96)
    box(d, 2, 2, 94, 94, 22, (92, 108, 220, 255), 4)
    box(d, 10, 9, 86, 60, 15, (126, 144, 250, 255), 0)
    return small(shade(im))


def bricks():
    rnd = random.Random(5); im, d = sheet(256, 256)
    d.rectangle([0, 0, 256 * S, 256 * S], fill=(96, 78, 92, 255))
    for row in range(8):
        for col in range(-1, 5):
            k = rnd.randint(-18, 18)
            x, y = col * 64 + (row % 2) * 32, row * 32
            d.rounded_rectangle([(x + 2) * S, (y + 2) * S, (x + 62) * S, (y + 30) * S], 5 * S, fill=(196 + k, 112 + k, 88 + k, 255))
            d.line([((x + 6) * S, (y + 5) * S), ((x + 57) * S, (y + 5) * S)], fill=(226 + k // 2, 150 + k, 120 + k, 255), width=2 * S)
    return small(im)


def background():
    w, h = 1280, 720
    im = Image.new('RGB', (w, h)); p = im.load()
    for y in range(h):
        t = y / h
        c = (int(92 + 150 * t), int(164 + 60 * t), int(236 - 20 * t))
        for x in range(w):
            p[x, y] = c
    im = im.convert('RGBA')
    sun = glow().resize((520, 520), Image.LANCZOS); im.alpha_composite(sun, (820, 20))
    rnd = random.Random(9)
    for i in range(6):
        c = cloud(i + 20).resize((rnd.randint(180, 380), rnd.randint(90, 170)), Image.LANCZOS); im.alpha_composite(c, (i * 215 - 40, rnd.randint(10, 190)))
    for layer, (base, col) in enumerate([(420, (128, 176, 206)), (490, (104, 178, 148)), (570, (86, 168, 96)), (640, (62, 138, 78))]):
        big = Image.new('L', (w * 2, h * 2), 0)
        pts = [(x * 2, (base + math.sin(x / (120 + layer * 37) + layer * 2) * (44 - layer * 7) + math.sin(x / (43 + layer * 9)) * 11) * 2) for x in range(0, w + 8, 4)]
        ImageDraw.Draw(big).polygon(pts + [(w * 2 + 8, h * 2), (0, h * 2)], fill=255)
        ramp = Image.linear_gradient('L').resize((w, h))
        im.paste(Image.composite(Image.new('RGB', (w, h), tuple(v * 6 // 10 for v in col)), Image.new('RGB', (w, h), col), ramp), (0, 0), big.resize((w, h), Image.LANCZOS))
    for i in range(9):
        s = rnd.uniform(0.5, 1.0); tr = tree(i).resize((int(192 * s), int(240 * s)), Image.LANCZOS)
        im.alpha_composite(tr, (int(i * 142 + rnd.uniform(-20, 20)), int(660 - 220 * s + rnd.uniform(-10, 20))))
    return im.convert('RGB')


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    strip([robot(i / 8) for i in range(8)], 'spr_robot')
    strip([coin(i / 8) for i in range(8)], 'spr_coin')
    strip([tree(1)], 'spr_tree')
    strip([cloud(3)], 'spr_cloud')
    strip([glow()], 'spr_glow')
    strip([button()], 'spr_button')
    (OUT / 'single').mkdir(exist_ok=True)
    bricks().convert('RGB').save(OUT / 'single' / 'tex_bricks.png', optimize=True)
    background().save(OUT / 'single' / 'bg_hills.png', optimize=True)
    print(sorted((p.name, p.stat().st_size) for p in OUT.rglob('*.png')))
