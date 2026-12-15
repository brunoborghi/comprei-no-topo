#!/usr/bin/env python3
"""Render the approved v2 SVGs with Inkscape and Pillow."""

from io import BytesIO
from pathlib import Path
import subprocess

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / "assets/brand/v2"
WEB = ROOT / "web"
RES = ROOT / "android/app/src/main/res"
BACKGROUND = "#151126"


def render(name, width):
    raw = subprocess.check_output([
        "inkscape", str(BRAND / f"{name}.svg"), "--export-type=png",
        f"--export-width={width}", "--export-filename=-",
    ])
    return Image.open(BytesIO(raw)).convert("RGBA")


def square(image, size, color=BACKGROUND):
    canvas = Image.new("RGBA", (size, size), color)
    canvas.alpha_composite(image, ((size-image.width)//2, (size-image.height)//2))
    return canvas


def check_mask(image, diameter):
    size = image.width
    for y in range(size):
        for x in range(size):
            if image.getpixel((x, y))[3]:
                assert (2*x+1-size)**2 + (2*y+1-size)**2 <= diameter**2, (x, y)


def main():
    for size in [192, 512]:
        render("app-icon", size).save(WEB / f"icons/Icon-{size}.png")
        mark = render("logo-mark", round(size*.68))
        check_mask(square(mark, size, None), .8*size)
        square(mark, size).save(WEB / f"icons/Icon-maskable-{size}.png")
    render("favicon", 16).save(WEB / "favicon-16.png")
    render("favicon", 32).save(WEB / "favicon.png")
    render("favicon", 48).save(WEB / "favicon.ico", sizes=[(16,16), (32,32), (48,48)])

    for dpi, scale in zip(["mdpi","hdpi","xhdpi","xxhdpi","xxxhdpi"], [1,1.5,2,3,4]):
        render("app-icon", int(48*scale)).save(RES / f"mipmap-{dpi}/ic_launcher.png")
        size = int(108*scale)
        foreground = render("adaptive-foreground", size)
        mono = square(render("logo-mark-mono-light", round(size*.49)), size, None)
        for layer, image in [("foreground", foreground), ("monochrome", mono)]:
            check_mask(image, 66*scale)
            image.save(RES / f"drawable-{dpi}/ic_launcher_{layer}.png")
    render("logo-mark", 369).save(RES / "drawable-xxhdpi/splash_mark.png")


if __name__ == "__main__":
    main()
