#!/usr/bin/env python3
"""Generates Resources/AppIcon.icns (and a 1024 px PNG preview) for Shouty.

Design: macOS-style green squircle, a bold white Caps Lock arrow (⇪)
and two "shout" sound waves on the right. Requires Pillow.
Usage: python3 tools/make_icon.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

S = 1024           # canvas
SS = 4             # supersampling factor
W = S * SS
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "Resources"


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def make() -> Image.Image:
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))

    # Squircle body (Apple grid: 824 px tile inset 100 px, radius ~185).
    inset, size, radius = 100 * SS, 824 * SS, 185 * SS
    box = (inset, inset, inset + size, inset + size)

    # Soft drop shadow.
    shadow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (box[0], box[1] + 12 * SS, box[2], box[3] + 12 * SS), radius, fill=(0, 0, 0, 110))
    shadow = shadow.filter(ImageFilter.GaussianBlur(18 * SS))
    img.alpha_composite(shadow)

    # Vertical green gradient.
    top, bottom = (72, 222, 112), (22, 150, 66)
    grad = Image.new("RGBA", (W, W))
    gd = ImageDraw.Draw(grad)
    for y in range(box[1], box[3]):
        t = (y - box[1]) / size
        gd.line([(box[0], y), (box[2], y)], fill=lerp(top, bottom, t) + (255,))
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).rounded_rectangle(box, radius, fill=255)
    img.paste(grad, (0, 0), mask)

    d = ImageDraw.Draw(img)
    white = (255, 255, 255, 255)

    def P(x, y):  # design coordinates (1024 grid) -> canvas, nudged to optical centre
        return (x * SS, (y + 20) * SS)

    # Caps Lock arrow: head (pentagon-like) + stem + base bar.
    cx = 430
    head = [P(cx, 250), P(cx + 190, 470), P(cx + 85, 470), P(cx + 85, 600),
            P(cx - 85, 600), P(cx - 85, 470), P(cx - 190, 470)]
    d.polygon(head, fill=white)
    d.rounded_rectangle((P(cx - 85, 655)[0], P(0, 655)[1], P(cx + 85, 0)[0], P(0, 735)[1]),
                        14 * SS, fill=white)

    # "Shout" waves.
    wave_w = 30 * SS
    for r, alpha in ((120, 255), (205, 200)):
        bb = (P(cx + 150 - r, 430 - r)[0], P(0, 430 - r)[1],
              P(cx + 150 + r, 0)[0], P(0, 430 + r)[1])
        d.arc(bb, start=-42, end=42, fill=(255, 255, 255, alpha), width=wave_w)

    return img.resize((S, S), Image.LANCZOS)


def main():
    OUT.mkdir(exist_ok=True)
    icon = make()
    icon.save(OUT / "AppIcon.png")
    icon.save(OUT / "AppIcon.icns",
              sizes=[(16, 16), (32, 32), (64, 64), (128, 128), (256, 256), (512, 512), (1024, 1024)])
    print("wrote", OUT / "AppIcon.icns")


if __name__ == "__main__":
    main()
