#!/usr/bin/env python3
"""Generate launcher icons and the splash bitmap for Talabat Al Beit.

Design (docs/DESIGN_SYSTEM.md): a house mark in secondary mint (#84A98C) with
a knocked-out door on the dark-green brand background (#354F52). The geometry
mirrors lib's home icon, scaled into the 108dp adaptive-icon grid with the
glyph inside the 66dp safe zone.

Usage: python3 tool/generate_icons.py   (requires Pillow)
Rewrites:
  android/app/src/main/res/mipmap-{mdpi..xxxhdpi}/ic_launcher.png
  android/app/src/main/res/drawable-nodpi/splash_icon.png
The adaptive-icon foreground (res/drawable/ic_launcher_foreground.xml) is a
hand-maintained vector with the same geometry; keep them in sync.
"""
import os
from PIL import Image, ImageDraw

RES = os.path.join(os.path.dirname(__file__), "..", "android/app/src/main/res")
MINT = (132, 169, 140, 255)      # #84A98C
BRAND = (53, 79, 82, 255)        # #354F52

# House glyph in 108x108 adaptive-icon space (safe zone honored).
HOUSE = [
    (54.0, 29.25), (26.5, 54.0), (34.75, 54.0), (34.75, 78.75),
    (73.25, 78.75), (73.25, 54.0), (81.5, 54.0),
]
DOOR = (48.5, 59.5, 59.5, 78.75)  # x0, y0, x1, y1


def draw(canvas_px, background):
    ss = 4  # supersample for smooth edges
    n = canvas_px * ss
    img = Image.new("RGBA", (n, n), background if background else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k = n / 108.0
    d.polygon([(x * k, y * k) for x, y in HOUSE], fill=MINT)
    door_fill = background if background else (0, 0, 0, 0)
    d.rectangle([c * k for c in DOOR], fill=door_fill)
    return img.resize((canvas_px, canvas_px), Image.LANCZOS)


def main():
    for dpi, px in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96),
                    ("xxhdpi", 144), ("xxxhdpi", 192)]:
        out = os.path.join(RES, f"mipmap-{dpi}", "ic_launcher.png")
        draw(px, BRAND).save(out)
        print("wrote", out)
    splash = os.path.join(RES, "drawable-nodpi")
    os.makedirs(splash, exist_ok=True)
    out = os.path.join(splash, "splash_icon.png")
    draw(288, None).save(out)
    print("wrote", out)


if __name__ == "__main__":
    main()
