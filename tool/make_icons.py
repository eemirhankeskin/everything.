"""everything. marka simgelerini üretir (iOS AppIcon + web/PWA).

Kullanım: python tool/make_icons.py   (Pillow gerektirir: pip install pillow)
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONT = ROOT / "assets" / "fonts" / "InterDisplay-ExtraBold.ttf"

TOP = (14, 116, 236)       # #0E74EC
BOTTOM = (86, 168, 255)    # #56A8FF
GLOW = (255, 255, 255)


def _gradient(size: int) -> Image.Image:
    img = Image.new("RGB", (size, size), TOP)
    px = img.load()
    for y in range(size):
        t = y / (size - 1)
        # yumuşak hızlandırılmış geçiş
        k = t * t * (3 - 2 * t)
        r = round(TOP[0] + (BOTTOM[0] - TOP[0]) * k)
        g = round(TOP[1] + (BOTTOM[1] - TOP[1]) * k)
        b = round(TOP[2] + (BOTTOM[2] - TOP[2]) * k)
        for x in range(size):
            # çapraz hafif ışık
            d = (x / (size - 1)) * 0.35 + (1 - t) * 0.35
            px[x, y] = (
                min(255, round(r + 26 * d)),
                min(255, round(g + 22 * d)),
                min(255, round(b + 6 * d)),
            )
    return img


def _glow(size: int) -> Image.Image:
    layer = Image.new("RGB", (size, size), (0, 0, 0))
    d = ImageDraw.Draw(layer)
    # sağ üst buz parlaması
    cx, cy, r = int(size * 0.78), int(size * 0.16), int(size * 0.46)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(70, 84, 70))
    # sol alt ikincil ışık
    cx2, cy2, r2 = int(size * 0.12), int(size * 0.92), int(size * 0.40)
    d.ellipse((cx2 - r2, cy2 - r2, cx2 + r2, cy2 + r2), fill=(28, 30, 46))
    return layer.filter(ImageFilter.GaussianBlur(size * 0.16))


def render(size: int = 1024) -> Image.Image:
    base = _gradient(size)
    glow = _glow(size)
    # screen benzeri ışık ekleme
    px = base.load()
    gp = glow.load()
    for y in range(size):
        for x in range(size):
            gr, gg, gb = gp[x, y]
            a = max(gr, gg, gb) / 255.0
            if a <= 0:
                continue
            r, g, b = px[x, y]
            px[x, y] = (
                min(255, round(r + (236 - r) * a * 0.55)),
                min(255, round(g + (244 - g) * a * 0.55)),
                min(255, round(b + (255 - b) * a * 0.55)),
            )

    # yazı
    font_px = int(size * 0.60)
    font = ImageFont.truetype(str(FONT), font_px)
    text = "e."
    tmp = ImageDraw.Draw(base)
    bbox = tmp.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]

    # hafif gölge
    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    ox = (size - tw) / 2 - bbox[0]
    oy = (size - th) / 2 - bbox[1] - size * 0.012
    sd.text((ox, oy + size * 0.018), text, font=font, fill=(6, 44, 110, 90))
    shadow = shadow.filter(ImageFilter.GaussianBlur(size * 0.022))
    rgba = base.convert("RGBA")
    rgba = Image.alpha_composite(rgba, shadow)

    d = ImageDraw.Draw(rgba)
    d.text((ox, oy), text, font=font, fill=(255, 255, 255, 255))

    # nokta yerine sıcak buz vurgusu: '.' beyaz kalır, ince buz halkası üstte
    return rgba.convert("RGB")


def main() -> None:
    master = render(1024)
    master.save(ROOT / "tool" / "icon_preview.png")

    ios_dir = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    ios_sizes = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    for name, px in ios_sizes.items():
        target = ios_dir / name
        if not target.exists():
            print("atlandı (yok):", name)
            continue
        img = master if px == 1024 else master.resize((px, px), Image.LANCZOS)
        img.save(target, "PNG")

    # web / PWA
    web_icons = ROOT / "web" / "icons"
    for name, px in {
        "Icon-192.png": 192,
        "Icon-512.png": 512,
        "Icon-maskable-192.png": 192,
        "Icon-maskable-512.png": 512,
    }.items():
        img = master.resize((px, px), Image.LANCZOS)
        img.save(web_icons / name, "PNG")
    master.resize((48, 48), Image.LANCZOS).save(ROOT / "web" / "favicon.png", "PNG")
    print("simgeler güncellendi.")


if __name__ == "__main__":
    main()
