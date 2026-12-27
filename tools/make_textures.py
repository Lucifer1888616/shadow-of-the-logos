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

def leaf(d, cx, cy, size, fill, edge=None):
    """A cannabis leaf of seven serrated leaflets - the seven arms of Min-Hapi."""
    for ang, length in ((0, 1.0), (-34, 0.88), (34, 0.88), (-68, 0.7), (68, 0.7), (-108, 0.45), (108, 0.45)):
        a = math.radians(ang)
        ax, ay = math.sin(a), -math.cos(a)
        nx, ny = -ay, ax
        L = size * length
        w = L * 0.15
        left, right = [], []
        for t, k in ((0.15, 0.4), (0.3, 1.0), (0.38, 0.72), (0.52, 1.05), (0.6, 0.62), (0.75, 0.7), (0.8, 0.34)):
            px, py = cx + ax * L * t, cy + ay * L * t
            left.append((px + nx * w * k, py + ny * w * k))
            right.append((px - nx * w * k, py - ny * w * k))
        pts = [(cx, cy)] + left + [(cx + ax * L, cy + ay * L)] + right[::-1]
        d.polygon(pts, fill=fill, outline=edge)
        d.line([cx, cy, cx + ax * L * 0.85, cy + ay * L * 0.85], fill=edge or fill)
    d.line([cx, cy, cx, cy + size * 0.34], fill=edge or fill, width=max(1, int(size / 14)))

def emblem():
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    leaf(d, 32, 45, 43, (70, 186, 62, 255), (240, 204, 84, 255))
    im.save(OUT / "emblem.png")

# --- character atlases (256x256) -------------------------------------------
# torso 0,0 128x128 | arm 128,0 64x128 | leg 192,0 64x128 | head 0,128 256x80
# pelvis 0,208 128x48 | boot 128,208 64x48 | glove 192,208 64x24
# swatches from 192,232: skin, hair, accent, dark (16x24 each)
# In every body region u=0.5 is the front and the two edges meet at the back.

def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)

def rounded(im, x0, y0, w, h):
    """Paints soft form shading into a wrapped region: lit front, darker flanks."""
    px = im.load()
    for x in range(x0, x0 + w):
        u = (x - x0) / w
        k = 0.82 + 0.26 * math.cos((u - 0.5) * 2 * math.pi) * 0.5 + 0.09
        for y in range(y0, y0 + h):
            px[x, y] = shade(px[x, y], k)

def skull_mask(d, trim):
    """A half mask painted with a skull's nose and jaws. It starts below the
    eyes: brow, eyes and shaved scalp stay bare. Returns its cloth colour."""
    cloth, bone, black = (20, 22, 22), (232, 232, 214), (6, 6, 8)
    # The cloth, with a narrow strap round the back of the head.
    d.rectangle([0, 182, 255, 187], fill=cloth)
    d.polygon([72, 182, 112, 180, 128, 177, 144, 180, 184, 182, 180, 207, 76, 207], fill=cloth)
    # Cheekbones, upper jaw and chin.
    d.polygon([92, 183, 108, 182, 114, 188, 102, 192, 94, 189], fill=bone)
    d.polygon([164, 183, 148, 182, 142, 188, 154, 192, 162, 189], fill=bone)
    d.polygon([112, 181, 128, 178, 144, 181, 150, 193, 147, 204, 138, 207, 118, 207, 109, 204, 106, 193], fill=bone)
    # Nose cavity.
    d.polygon([128, 180, 120, 189, 125, 191, 128, 188, 131, 191, 136, 189], fill=black)
    # Two rows of teeth.
    d.line([108, 197, 148, 197], fill=black, width=2)
    d.line([112, 192, 144, 192], fill=black)
    d.line([114, 203, 142, 203], fill=black)
    for x in range(113, 146, 5):
        d.line([x, 192, x, 203], fill=black)
    d.line([104, 193, 108, 201], fill=bone, width=2); d.line([152, 193, 148, 201], fill=bone, width=2)
    d.line([72, 182, 112, 180, 128, 177, 144, 180, 184, 182], fill=trim)
    return cloth

def character(name, base, accent, trim, skin=(196, 146, 112), hair=(82, 52, 30), eye=(92, 58, 30),
              glove=None, boot=None, mask=None, style="hero", emblem_on=False, beard=False, skull=False, shaved=False):
    glove = glove or shade(base, 0.7)
    boot = boot or glove
    dark = shade(base, 0.45)
    im = new(256, 256, base); d = ImageDraw.Draw(im)
    # Torso.
    if style == "hero":
        d.polygon([20, 0, 36, 0, 46, 70, 42, 127, 24, 127], fill=accent)
        d.polygon([107, 0, 91, 0, 81, 70, 85, 127, 103, 127], fill=accent)
        d.line([36, 0, 46, 70, 42, 127], fill=trim, width=2)
        d.line([91, 0, 81, 70, 85, 127], fill=trim, width=2)
        d.arc([42, 14, 64, 58], 20, 150, fill=shade(base, 1.9), width=1)
        d.arc([64, 14, 86, 58], 30, 160, fill=shade(base, 1.9), width=1)
        for y in (72, 84, 96):
            d.line([53, y, 62, y + 2], fill=shade(base, 1.7)); d.line([66, y + 2, 75, y], fill=shade(base, 1.7))
        d.line([64, 62, 64, 108], fill=shade(base, 1.7))
        d.rectangle([0, 108, 127, 117], fill=trim)
        for x in range(2, 128, 9): d.rectangle([x, 110, x + 3, 115], fill=dark)
        # A trailing hemp vine down the spine.
        for y in range(10, 104, 16):
            leaf(d, 0, y + 9, 11, accent, trim); leaf(d, 127, y + 9, 11, accent, trim)
    elif style == "coat":
        d.polygon([50, 0, 78, 0, 70, 62, 64, 68, 58, 62], fill=accent)
        d.line([50, 0, 58, 62, 62, 127], fill=dark, width=2); d.line([78, 0, 70, 62, 66, 127], fill=dark, width=2)
        d.line([44, 4, 56, 40], fill=shade(base, 1.5), width=3); d.line([84, 4, 72, 40], fill=shade(base, 1.5), width=3)
        for y in (76, 92, 108): d.ellipse([67, y, 71, y + 4], fill=trim)
        d.rectangle([0, 100, 127, 108], fill=dark); d.rectangle([60, 100, 68, 108], fill=trim)
        d.line([28, 80, 44, 82], fill=dark, width=2); d.line([84, 82, 100, 80], fill=dark, width=2)
    elif style == "armor":
        d.polygon([36, 8, 92, 8, 86, 54, 64, 66, 42, 54], fill=accent, outline=dark)
        d.line([64, 8, 64, 66], fill=dark, width=2)
        for y in (72, 86, 100):
            d.rectangle([40, y, 88, y + 10], fill=shade(accent, 0.85), outline=dark)
        d.rectangle([0, 112, 127, 121], fill=dark)
        for x in (10, 30, 92, 112): d.rectangle([x, 20, x + 8, 44], fill=shade(accent, 0.7), outline=dark)
        for x, y in ((40, 12), (86, 12), (44, 50), (82, 50)): d.ellipse([x, y, x + 3, y + 3], fill=trim)
    else:  # plain clothes
        d.line([64, 0, 64, 127], fill=dark, width=2)
        d.polygon([52, 0, 76, 0, 64, 18], fill=accent)
        d.rectangle([0, 112, 127, 120], fill=dark); d.rectangle([80, 40, 96, 56], outline=dark)
    if emblem_on:
        e = Image.open(OUT / "emblem.png").resize((52, 52), Image.NEAREST)
        im.paste(e, (38, 16), e)
    # Arm: shoulder at the top, wrist at the bottom.
    if style == "hero":
        d.rectangle([139, 0, 148, 127], fill=accent); d.rectangle([171, 0, 180, 127], fill=accent)
        d.line([149, 0, 149, 127], fill=trim); d.line([170, 0, 170, 127], fill=trim)
        d.rectangle([128, 92, 191, 127], fill=glove)
        for y in (92, 100): d.line([128, y, 191, y], fill=trim, width=2)
    elif style in ("coat", "armor"):
        d.rectangle([128, 100, 191, 107], fill=accent)
        d.rectangle([128, 108, 191, 127], fill=dark)
        if style == "armor":
            for y in (20, 56): d.rectangle([140, y, 180, y + 22], fill=accent, outline=dark)
    else:
        d.rectangle([128, 72, 191, 127], fill=skin)
    # Leg: hip at the top, ankle at the bottom.
    if style == "hero":
        d.rectangle([203, 0, 212, 127], fill=accent); d.rectangle([236, 0, 245, 127], fill=accent)
        d.line([213, 0, 213, 127], fill=trim); d.line([235, 0, 235, 127], fill=trim)
        d.polygon([214, 60, 234, 60, 224, 74], fill=accent, outline=trim)
    else:
        d.line([224, 0, 224, 127], fill=shade(base, 1.35))
        d.line([214, 62, 234, 66], fill=dark, width=2)
        if style == "armor": d.rectangle([210, 54, 238, 76], fill=accent, outline=dark)
    # Pelvis, boots, gloves.
    d.rectangle([0, 208, 127, 255], fill=base)
    if style == "hero":
        d.rectangle([0, 208, 127, 215], fill=trim)
        d.polygon([52, 216, 76, 216, 64, 252], fill=accent, outline=trim)
        d.ellipse([59, 207, 69, 218], fill=(40, 190, 120), outline=trim)
    else:
        d.rectangle([0, 208, 127, 216], fill=dark); d.rectangle([59, 209, 69, 215], fill=trim)
    d.rectangle([128, 208, 191, 255], fill=boot)
    d.line([128, 213, 191, 213], fill=trim if style == "hero" else dark, width=2)
    d.rectangle([128, 248, 191, 255], fill=shade(boot, 0.45))
    d.rectangle([192, 208, 255, 231], fill=glove)
    # Head.
    d.rectangle([0, 128, 255, 207], fill=skin)
    d.rectangle([0, 128, 255, 153], fill=hair)
    d.rectangle([0, 128, 80, 190], fill=hair); d.rectangle([176, 128, 255, 190], fill=hair)
    for x in range(84, 176, 6): d.line([x, 152, x - 3, 157 + rng.randint(0, 3)], fill=hair, width=3)
    for sx in (104, 138):
        d.line([sx - 1, 167, sx + 15, 166], fill=shade(hair, 0.8), width=3)
        d.rectangle([sx + 1, 171, sx + 13, 176], fill=(236, 232, 224))
        d.rectangle([sx + 5, 171, sx + 10, 176], fill=eye)
        d.rectangle([sx + 7, 172, sx + 8, 174], fill=(10, 8, 8))
        d.line([sx, 170, sx + 14, 170], fill=shade(skin, 0.55))
    d.line([124, 178, 122, 186], fill=shade(skin, 0.75), width=2)
    d.line([117, 195, 139, 195], fill=shade(skin, 0.6), width=2)
    d.line([120, 198, 136, 198], fill=shade(skin, 1.12))
    d.line([92, 180, 98, 192], fill=shade(skin, 0.85), width=3); d.line([164, 180, 158, 192], fill=shade(skin, 0.85), width=3)
    if beard:
        d.polygon([96, 188, 116, 192, 140, 192, 160, 188, 150, 207, 106, 207], fill=shade(hair, 1.1))
    if mask:
        d.polygon([0, 181, 112, 181, 128, 176, 144, 181, 255, 181, 255, 207, 0, 207], fill=mask)
        d.line([0, 181, 112, 181, 128, 176, 144, 181, 255, 181], fill=trim, width=2)
        d.line([128, 184, 128, 204], fill=shade(mask, 1.6))
    if shaved:
        # A close-cropped scalp: skin with stubble where hair would grow.
        d.rectangle([0, 128, 255, 160], fill=skin)
        d.rectangle([0, 128, 80, 191], fill=skin); d.rectangle([176, 128, 255, 191], fill=skin)
        for _ in range(1500):
            x, y = rng.randrange(256), rng.randrange(128, 186)
            if y < 158 or x < 80 or x > 176:
                d.point((x, y), fill=shade(skin, 0.68))
    if skull:
        # The nose pokes through the mask, so it takes the mask's colour.
        hair = skull_mask(d, trim)
    for x, c in ((192, skin), (208, hair), (224, accent), (240, dark)):
        d.rectangle([x, 232, x + 15, 255], fill=c)
    rounded(im, 0, 0, 128, 128); rounded(im, 128, 0, 64, 128); rounded(im, 192, 0, 64, 128); rounded(im, 0, 208, 128, 48)
    save(noise(im, 5), "body_" + name)

def characters():
    green, gold = (88, 170, 54), (232, 188, 72)
    hero = dict(style="hero", emblem_on=True)
    BLUE = (48, 132, 255)
    character("suit", (22, 48, 30), green, gold, glove=(58, 124, 44), skull=True, shaved=True, eye=BLUE, **hero)
    character("unmasked", (22, 48, 30), green, gold, glove=(58, 124, 44), shaved=True, eye=BLUE, **hero)
    character("suit_classic", (20, 22, 22), (74, 96, 42), (170, 146, 90), skull=True, shaved=True, eye=BLUE, **hero)
    character("suit_emerald", (40, 132, 60), (168, 206, 62), (244, 208, 100), glove=(226, 188, 80), skull=True, shaved=True, eye=BLUE, **hero)
    character("suit_pleiadian", (170, 186, 180), (60, 142, 110), (170, 244, 200), skull=True, shaved=True, eye=BLUE, **hero)
    character("suit_kemetic", (222, 212, 180), (74, 140, 52), (230, 180, 52), glove=(170, 148, 90), skull=True, shaved=True, eye=BLUE, **hero)
    character("suit_obsidian", (20, 14, 30), (92, 46, 110), (130, 190, 80), skull=True, shaved=True, eye=BLUE, **hero)
    character("thug", (78, 54, 44), (160, 140, 110), (190, 160, 90), skin=(172, 126, 100), hair=(36, 30, 28), glove=(40, 30, 26), style="coat", beard=True)
    character("gunner", (46, 50, 66), (120, 30, 36), (170, 170, 180), skin=(182, 138, 104), hair=(22, 20, 20), mask=(100, 26, 26), style="coat")
    character("brute", (74, 76, 58), (112, 108, 92), (190, 164, 70), skin=(166, 118, 94), hair=(40, 34, 30), glove=(36, 32, 30), style="armor", beard=True)
    character("jackal", (58, 50, 44), (164, 130, 74), (232, 128, 40), skin=(140, 110, 90), hair=(60, 50, 34), eye=(255, 90, 40), mask=(150, 118, 68), style="armor")
    character("civ", (60, 96, 140), (220, 210, 190), (60, 50, 40), skin=(152, 104, 76), hair=(30, 20, 14), glove=(152, 104, 76), boot=(70, 50, 36), style="plain")
    character("civ_coat", (150, 122, 82), (210, 200, 180), (70, 50, 36), skin=(204, 158, 124), hair=(150, 108, 52), glove=(204, 158, 124), boot=(60, 40, 30), style="coat")
    character("civ_red", (150, 44, 46), (232, 226, 214), (50, 40, 50), skin=(112, 76, 56), hair=(18, 14, 14), eye=(50, 30, 20), glove=(112, 76, 56), boot=(34, 30, 34), style="plain")
    character("burner", (120, 58, 30), (60, 56, 52), (240, 160, 40), skin=(170, 120, 94), hair=(30, 24, 20), mask=(48, 48, 46), glove=(40, 36, 32), style="armor")
    character("broker", (34, 32, 40), (150, 40, 52), (232, 196, 90), skin=(198, 150, 120), hair=(190, 190, 196), glove=(30, 26, 30), style="coat", beard=True)
    character("amphi", (46, 96, 76), (170, 190, 130), (230, 200, 60), skin=(74, 140, 96), hair=(40, 90, 66), eye=(255, 190, 30), glove=(70, 130, 90), boot=(40, 80, 60), style="armor")
    character("serpent", (206, 218, 196), (120, 160, 130), (200, 90, 70), skin=(216, 228, 204), hair=(150, 180, 150), eye=(255, 40, 40), glove=(190, 210, 180), style="armor")
    character("mantid", (110, 130, 60), (190, 180, 110), (150, 70, 190), skin=(150, 168, 84), hair=(90, 100, 50), eye=(210, 60, 230), glove=(130, 150, 70), boot=(80, 90, 46), style="armor")
    character("mantis", (188, 178, 140), (120, 80, 150), (226, 90, 220), skin=(210, 204, 170), hair=(150, 140, 110), eye=(255, 40, 220), glove=(170, 160, 120), style="armor")
    character("hollow", (14, 12, 18), (40, 24, 52), (110, 60, 150), skin=(96, 92, 108), hair=(20, 16, 26), eye=(230, 230, 255), glove=(26, 18, 34), skull=True, shaved=True, style="hero", emblem_on=True)
    character("sentinel", (74, 80, 92), (178, 186, 198), (255, 40, 60), skin=(96, 102, 114), hair=(50, 54, 62), eye=(255, 30, 50), glove=(60, 64, 74), boot=(44, 46, 56), style="armor")
    character("aion", (150, 156, 170), (214, 186, 100), (90, 220, 255), skin=(184, 190, 204), hair=(120, 126, 140), eye=(120, 230, 255), glove=(120, 126, 140), style="armor")
    character("minhapi", (232, 228, 214), (232, 188, 72), (48, 170, 170), skin=(24, 122, 80), hair=(10, 10, 14), eye=(255, 210, 60), glove=(24, 122, 80), boot=(226, 180, 60), style="plain")

def minhapi_fix():
    """Bare emerald arms, linen dress, broad Wesekh collar of gold, turquoise and lapis."""
    im = Image.open(OUT / "body_minhapi.png"); d = ImageDraw.Draw(im)
    skin, gold, turq, lapis = (24, 122, 80), (232, 188, 72), (48, 176, 170), (36, 60, 140)
    d.rectangle([128, 0, 191, 127], fill=skin)
    for y in (28, 108): d.rectangle([128, y, 191, y + 8], fill=gold); d.line([128, y + 4, 191, y + 4], fill=turq)
    for i, c in enumerate((gold, lapis, turq, gold)):
        d.rectangle([0, i * 7, 127, i * 7 + 6], fill=c)
    d.rectangle([0, 28, 127, 29], fill=gold)
    for x in range(0, 128, 6): d.ellipse([x, 29, x + 4, 34], fill=turq if x % 12 else lapis)
    d.rectangle([0, 92, 127, 103], fill=gold)
    for x in range(30, 100, 8): d.line([x, 44, x + (x - 64) // 6, 90], fill=(196, 190, 176))
    rounded(im, 128, 0, 64, 128)
    im.save(OUT / "body_minhapi.png")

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
    billboard("bill_herb", (20, 64, 30), (236, 204, 90), "GREEN NILE", "HERB CO-OP  EST. 1971")
    characters()
    minhapi_fix()
    sigil("sigil_cube", (190, 60, 200))
