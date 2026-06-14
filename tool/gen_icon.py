#!/usr/bin/env python3
"""Generates the Spendly launcher icons: a gold ₹ coin (real font glyph) on a
green background. Writes adaptive foreground PNGs + legacy square icons."""
import os
from PIL import Image, ImageDraw, ImageFont

RES = os.path.join(os.path.dirname(__file__), "..", "android", "app", "src",
                   "main", "res")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

GREEN_TOP = (11, 61, 46)      # #0B3D2E
GREEN_BOT = (17, 83, 59)      # #11533B
RIM = (201, 136, 26)         # #C9881A darker gold
FACE = (237, 162, 43)        # #EDA22B gold
SHEEN = (255, 235, 166)      # #FFEBA6 light gold
RUPEE = (122, 75, 14)        # #7A4B0E bronze

# Adaptive foreground densities (108dp canvas).
ADAPTIVE = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}
# Legacy full-bleed launcher densities.
LEGACY = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}


def vgrad(size, top, bot):
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        t = y / (size - 1)
        px[0, y] = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
    for x in range(1, size):
        for y in range(size):
            px[x, y] = px[0, y]
    return img


def draw_coin(img, cx, cy, r):
    """Gold coin with rim, face, sheen, inner ring — centered at (cx,cy)."""
    d = ImageDraw.Draw(img)
    # Rim
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=RIM)
    # Face
    fr = int(r * 0.88)
    d.ellipse([cx - fr, cy - fr, cx + fr, cy + fr], fill=FACE)
    # Sheen highlight (upper-left), blended.
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sr = int(fr * 0.92)
    sox, soy = int(fr * 0.28), int(fr * 0.30)
    sd.ellipse([cx - sr - sox, cy - sr - soy, cx + sr - sox, cy + sr - soy],
               fill=SHEEN + (90,))
    # Clip the sheen to the face.
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).ellipse([cx - fr, cy - fr, cx + fr, cy + fr], fill=255)
    img.paste(Image.alpha_composite(img.convert("RGBA"), sh).convert("RGB"),
              (0, 0), mask)
    # Inner ring
    ir = int(fr * 0.80)
    d = ImageDraw.Draw(img)
    d.ellipse([cx - ir, cy - ir, cx + ir, cy + ir],
              outline=(215, 154, 40), width=max(1, int(r * 0.03)))
    return fr


def draw_rupee(img, cx, cy, face_r):
    """Real ₹ glyph from the font, centered on the coin face."""
    target = int(face_r * 1.25)            # cap height roughly = glyph box
    fs = target
    font = ImageFont.truetype(FONT, fs)
    # Measure tight bbox and scale font so the glyph fills the target height.
    box = font.getmask("₹").getbbox()
    gh = box[3] - box[1]
    if gh:
        fs = max(8, int(fs * target / gh))
        font = ImageFont.truetype(FONT, fs)
    # Render glyph to its own layer, then center by its actual ink bbox.
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.text((cx, cy), "₹", font=font, fill=RUPEE + (255,), anchor="mm")
    bb = layer.getbbox()
    if bb:
        gcx = (bb[0] + bb[2]) // 2
        gcy = (bb[1] + bb[3]) // 2
        layer = ImageChops_offset(layer, cx - gcx, cy - gcy)
    img.paste(layer, (0, 0), layer)


def ImageChops_offset(im, dx, dy):
    from PIL import ImageChops
    return ImageChops.offset(im, dx, dy)


def make_foreground(size):
    """Transparent adaptive foreground: coin + ₹, within the safe zone."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    cx = cy = size // 2
    r = int(size * 0.26)                   # reduced coin, well inside safe zone
    fr = draw_coin(img, cx, cy, r)
    draw_rupee(img, cx, cy, fr)
    return img


def make_legacy(size):
    """Full-bleed square: green bg + coin + ₹, rounded corners."""
    img = vgrad(size, GREEN_TOP, GREEN_BOT).convert("RGBA")
    cx = cy = size // 2
    r = int(size * 0.34)
    fr = draw_coin(img, cx, cy, r)
    draw_rupee(img, cx, cy, fr)
    # Rounded mask.
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1],
                                           radius=int(size * 0.22), fill=255)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


for dens, px in ADAPTIVE.items():
    d = os.path.join(RES, f"mipmap-{dens}")
    os.makedirs(d, exist_ok=True)
    make_foreground(px).save(os.path.join(d, "ic_launcher_foreground.png"))

for dens, px in LEGACY.items():
    d = os.path.join(RES, f"mipmap-{dens}")
    os.makedirs(d, exist_ok=True)
    legacy = make_legacy(px)
    legacy.save(os.path.join(d, "ic_launcher.png"))
    legacy.save(os.path.join(d, "ic_launcher_round.png"))

print("Icons generated.")
