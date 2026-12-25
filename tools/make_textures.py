#!/usr/bin/env python3
"""Paints every texture in the game. Original work; rerun after editing."""
import math, random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parent.parent / "assets" / "tex"
rng = random.Random(1977)

def new(w, h, c):
    return Image.new("RGB", (w, h), c)

def noise(im, amt):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            n = rng.randint(-amt, amt)
            px[x, y] = tuple(max(0, min(255, v + n)) for v in px[x, y][:3])
    return im

def save(im, name):
    im.save(OUT / f"{name}.png")

def brick(name, base, mortar, window=True):
    im = new(64, 64, mortar); d = ImageDraw.Draw(im)
    for row in range(16):
        off = (row % 2) * 4
        for x in range(-8, 64, 8):
            j = rng.randint(-12, 12)
            d.rectangle([x + off, row * 4, x + off + 6, row * 4 + 2], fill=tuple(max(0, v + j) for v in base))
    if window:
        d.rectangle([18, 12, 45, 50], fill=(150, 140, 125))
        d.rectangle([21, 15, 42, 47], fill=(20, 28, 40))
        d.line([31, 15, 31, 47], fill=(150, 140, 125)); d.line([21, 30, 42, 30], fill=(150, 140, 125))
        d.rectangle([22, 16, 26, 22], fill=(60, 80, 100))
    save(noise(im, 9), name)

def office(name, wall, glass, lit_chance):
    im = new(64, 64, wall); d = ImageDraw.Draw(im)
    for gy in range(2):
        for gx in range(4):
            x, y = gx * 16 + 2, gy * 32 + 5
            c = (214, 190, 110) if rng.random() < lit_chance else glass
            d.rectangle([x, y, x + 11, y + 21], fill=c)
            d.line([x, y, x + 11, y], fill=(10, 10, 14))
            d.line([x + 2, y + 2, x + 6, y + 10], fill=tuple(min(255, v + 35) for v in c))
        d.line([0, gy * 32 + 30, 63, gy * 32 + 30], fill=tuple(v // 2 for v in wall), width=2)
    save(noise(im, 6), name)

def flat(name, c, amt, lines=None, step=32):
    im = new(64, 64, c); d = ImageDraw.Draw(im)
    if lines:
        for i in range(0, 64, step):
            d.line([0, i, 63, i], fill=lines); d.line([i, 0, i, 63], fill=lines)
    save(noise(im, amt), name)

def asphalt():
    flat("asphalt", (40, 40, 46), 8)

def glyphs(name, base, ink):
    im = new(64, 64, base); d = ImageDraw.Draw(im)
    for y in (0, 31): d.line([0, y, 63, y], fill=(90, 70, 40), width=2)
    for gy in range(2):
        for gx in range(4):
            x, y = gx * 16 + 4, gy * 32 + 8
            k = (gx + gy * 4) % 8
            if k == 0: d.ellipse([x, y, x + 8, y + 6], outline=ink); d.line([x + 4, y + 6, x + 4, y + 16], fill=ink)
            elif k == 1: d.polygon([x, y + 16, x + 4, y, x + 8, y + 16], outline=ink)
            elif k == 2:
                for i in range(3): d.line([x, y + 3 + i * 5, x + 3, y + i * 5, x + 8, y + 3 + i * 5], fill=ink)
            elif k == 3: d.arc([x, y, x + 8, y + 12], 180, 360, fill=ink); d.line([x, y + 14, x + 8, y + 14], fill=ink)
            elif k == 4: d.rectangle([x + 1, y, x + 7, y + 4], outline=ink); d.line([x + 4, y + 4, x + 4, y + 16], fill=ink); d.line([x, y + 8, x + 8, y + 8], fill=ink)
            elif k == 5: d.ellipse([x, y + 4, x + 9, y + 10], outline=ink); d.point((x + 4, y + 7), fill=ink)
            elif k == 6: d.line([x, y, x + 8, y + 8, x, y + 16], fill=ink)
            else: d.polygon([x + 4, y, x + 8, y + 8, x + 4, y + 16, x, y + 8], outline=ink)
    save(noise(im, 10), name)

def crate():
    im = new(32, 32, (122, 90, 50)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 31, 31], outline=(60, 42, 22), width=3)
    d.line([2, 2, 29, 29], fill=(60, 42, 22), width=3)
    save(noise(im, 10), "crate")

def font(size):
    return ImageFont.load_default(size=size)

def billboard(name, bg, fg, a, b):
    im = new(128, 64, bg); d = ImageDraw.Draw(im); d.fontmode = "1"
    d.rectangle([2, 2, 125, 61], outline=fg, width=2)
    d.text((64, 22), a, fill=fg, font=font(18), anchor="mm")
    d.text((64, 45), b, fill=(235, 235, 225), font=font(11), anchor="mm")
    save(noise(im, 8), name)

def sky():
    w, h = 512, 128
    im = new(w, h, (0, 0, 0)); d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / h
        c = (int(10 + 80 * t * t), int(10 + 46 * t), int(34 + 52 * t))
        d.line([0, y, w, y], fill=c)
    for _ in range(260):
        d.point((rng.randrange(w), rng.randrange(70)), fill=(150, 150, 170))
    d.ellipse([380, 14, 404, 38], fill=(216, 214, 190))
    for layer, col, hmin, hmax in ((0, (34, 30, 58), 24, 60), (1, (20, 22, 38), 10, 42)):
        x = 0
        while x < w:
            bw = rng.randint(8, 24); bh = rng.randint(hmin, hmax)
            d.rectangle([x, h - bh - 6, x + bw, h], fill=col)
            if layer and rng.random() < .2: d.polygon([x, h - bh - 6, x + bw // 2, h - bh - 22, x + bw, h - bh - 6], fill=col)
            if layer:
                for _ in range(bw * bh // 60):
                    d.point((x + rng.randrange(bw), h - rng.randrange(bh)), fill=(190, 160, 90))
            x += bw + rng.randint(0, 4)
    save(im, "sky")

def emblem():
    """Seven arms: three symmetrical pairs and one central, above a golden disc."""
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    gold = (232, 188, 70, 255)
    d.line([16, 20, 16, 2], fill=gold, width=2); d.ellipse([14, 1, 18, 5], fill=gold)
    for dx, dy in ((14, 6), (15, 16), (10, 27)):
        for s in (-1, 1):
            d.line([16, 20, 16 + s * dx // 2, (20 + dy) // 2 + 2, 16 + s * dx, dy], fill=gold, width=2)
    d.ellipse([12, 17, 20, 25], fill=(40, 190, 120, 255), outline=gold)
    im.save(OUT / "emblem.png")

def suit(name, base, stripe, trim):
    im = new(32, 32, base); d = ImageDraw.Draw(im)
    # The texture wraps with the back of the body at its two edges.
    d.rectangle([0, 0, 1, 31], fill=stripe); d.rectangle([30, 0, 31, 31], fill=stripe)
    d.line([2, 0, 2, 31], fill=trim); d.line([29, 0, 29, 31], fill=trim)
    d.rectangle([7, 0, 9, 31], fill=stripe); d.rectangle([22, 0, 24, 31], fill=stripe)
    for y in (3, 28): d.line([0, y, 31, y], fill=trim)
    save(noise(im, 6), name)

def face(name, mask=None, skin=(196, 146, 112), hair=(82, 52, 30), eye=(92, 58, 30)):
    # The head is wrapped: the middle of the texture is the front.
    im = new(64, 32, skin); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 8], fill=hair)
    d.rectangle([0, 0, 17, 22], fill=hair); d.rectangle([47, 0, 63, 22], fill=hair)
    for x in (25, 35):
        d.line([x, 12, x + 4, 12], fill=hair)
        d.rectangle([x, 14, x + 4, 15], fill=(235, 232, 225)); d.rectangle([x + 2, 14, x + 3, 15], fill=eye)
    d.line([32, 16, 32, 20], fill=tuple(v - 30 for v in skin))
    d.line([28, 24, 36, 24], fill=(130, 70, 60))
    if mask:
        d.rectangle([0, 19, 63, 31], fill=mask); d.line([0, 19, 63, 19], fill=(230, 188, 70))
    save(noise(im, 5), name)

def sigil(name, fg):
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([16, 2, 29, 9, 29, 23, 16, 30, 3, 23, 3, 9], outline=fg + (255,), width=2)
    d.line([3, 9, 16, 16, 29, 9], fill=fg + (255,), width=2); d.line([16, 16, 16, 30], fill=fg + (255,), width=2)
    im.save(OUT / f"{name}.png")

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    brick("brick_red", (128, 64, 50), (70, 56, 52))
    brick("brick_dark", (78, 66, 74), (40, 34, 42))
    brick("brownstone", (110, 78, 58), (66, 50, 42))
    brick("brick_plain", (100, 58, 48), (60, 48, 44), False)
    office("office_blue", (86, 92, 104), (30, 48, 78), .12)
    office("office_tan", (132, 118, 94), (34, 40, 52), .18)
    office("office_green", (58, 76, 70), (20, 44, 46), .22)
    flat("concrete", (108, 104, 100), 10, (80, 78, 76))
    flat("roof", (62, 58, 60), 16)
    flat("sidewalk", (98, 94, 90), 9, (66, 62, 60), 16)
    flat("metal", (92, 100, 108), 7, (52, 58, 66), 16)
    flat("white", (255, 255, 255), 0)
    asphalt()
    glyphs("sandstone", (176, 144, 96), (96, 66, 34))
    glyphs("temple_green", (38, 92, 70), (222, 180, 76))
    crate(); sky(); emblem()
    billboard("bill_video", (30, 24, 96), (248, 206, 40), "REEL PALACE", "VHS + DVD RENTALS")
    billboard("bill_phone", (104, 18, 30), (240, 240, 240), "ORBITEL", "900 FREE MINUTES!")
    billboard("bill_cafe", (16, 66, 58), (240, 200, 90), "NET@CAFE", "56K IS HISTORY  $3/HR")
    billboard("bill_meridian", (20, 20, 26), (190, 196, 210), "MERIDIAN", "A PERPETUAL TOMORROW")
    billboard("bill_news", (200, 194, 172), (30, 30, 30), "THE ASTERIONITE", "")
    suit("suit", (24, 26, 30), (20, 122, 82), (224, 180, 68))
    suit("suit_classic", (20, 20, 22), (30, 60, 48), (170, 140, 70))
    suit("suit_emerald", (22, 118, 80), (14, 66, 48), (240, 204, 96))
    suit("suit_pleiadian", (168, 178, 196), (70, 96, 150), (120, 220, 240))
    suit("suit_kemetic", (226, 220, 200), (30, 100, 140), (228, 178, 50))
    suit("suit_obsidian", (12, 12, 18), (54, 30, 70), (120, 100, 160))
    face("face_mask", mask=(18, 40, 34))
    face("face_bare")
    face("face_hood", mask=(14, 16, 18), hair=(14, 40, 32))
    face("face_thug", skin=(170, 126, 100), hair=(36, 30, 28))
    face("face_gunner", mask=(92, 24, 24), skin=(180, 136, 104), hair=(20, 20, 20))
    face("face_civ", skin=(150, 104, 76), hair=(30, 20, 14))
    face("face_jackal", mask=(120, 100, 66), skin=(140, 110, 90), hair=(60, 50, 34), eye=(255, 90, 40))
    suit("cloth_thug", (60, 44, 40), (90, 66, 50), (40, 30, 28))
    suit("cloth_gunner", (44, 46, 58), (96, 28, 32), (20, 20, 24))
    suit("cloth_brute", (70, 70, 54), (40, 40, 34), (150, 130, 60))
    suit("cloth_jackal", (138, 112, 70), (70, 60, 48), (214, 120, 40))
    suit("cloth_civ", (60, 90, 130), (200, 190, 170), (40, 40, 60))
    sigil("sigil_cube", (190, 60, 200))
