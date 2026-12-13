#!/usr/bin/env python3
"""Gera PNG da marca a partir dos SVG em assets/brand. Sem pacote novo: rsvg-convert."""

import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / "assets" / "brand"
MARK = (BRAND / "logo-mark.svg").read_text()
SIMPLE = (BRAND / "logo-mark-simple.svg").read_text()
NAVY = "#080E1C"


def place(mark_svg: str, size: int, width_ratio: float, background: str | None) -> str:
    vb_w, vb_h = 788.0, 514.0
    rendered_w = size * width_ratio
    scale = rendered_w / vb_w
    rendered_h = vb_h * scale
    x = (size - rendered_w) / 2
    y = (size - rendered_h) / 2
    inner = mark_svg.replace(
        'viewBox="118 230 788 514"',
        f'x="{x:.2f}" y="{y:.2f}" width="{rendered_w:.2f}" height="{rendered_h:.2f}" viewBox="118 230 788 514"',
        1,
    )
    bg = f'<rect width="{size}" height="{size}" fill="{background}"/>' if background else ""
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">'
        f"{bg}{inner}</svg>"
    )


def square(mark_svg: str, size: int, width_ratio: float) -> str:
    """Centraliza o viewBox 118 230 788 514 num quadrado navy.

    width_ratio é a largura do viewBox em fração do lado. O viewBox já inclui
    a área de respiro; as bases do traço ficam mais para dentro.
    """
    vb_w, vb_h = 788.0, 514.0
    rendered_w = size * width_ratio
    scale = rendered_w / vb_w
    rendered_h = vb_h * scale
    x = (size - rendered_w) / 2
    y = (size - rendered_h) / 2
    inner = mark_svg.replace(
        'viewBox="118 230 788 514"',
        f'x="{x:.2f}" y="{y:.2f}" width="{rendered_w:.2f}" height="{rendered_h:.2f}" viewBox="118 230 788 514"',
        1,
    )
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">'
        f'<rect width="{size}" height="{size}" fill="{NAVY}"/>'
        f"{inner}</svg>"
    )


def render(svg: str, dest: Path, size: int) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(dest)],
        input=svg.encode(),
        check=True,
    )


def main() -> None:
    # PWA quadrado: marca mais presente. Maskable e launcher circular usam
    # a zona segura (bases dentro do círculo de 80% e da zona de 66 dp).
    icon = square(MARK, 512, 0.70)
    mask = square(MARK, 512, 0.60)
    simple32 = square(SIMPLE, 32, 0.84)
    simple16 = square(SIMPLE, 16, 0.90)

    web_icons = ROOT / "web" / "icons"
    render(icon, web_icons / "Icon-512.png", 512)
    render(icon, web_icons / "Icon-192.png", 192)
    render(mask, web_icons / "Icon-maskable-512.png", 512)
    render(mask, web_icons / "Icon-maskable-192.png", 192)
    render(simple32, ROOT / "web" / "favicon.png", 32)
    render(simple16, ROOT / "web" / "favicon-16.png", 16)

    # Legado Android: mdpi 48 até xxxhdpi 192. Geometria completa.
    legacy = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    res = ROOT / "android" / "app" / "src" / "main" / "res"
    for folder, size in legacy.items():
        render(square(MARK, size, 0.60), res / folder / "ic_launcher.png", size)

    # Foreground adaptativo (108 dp) e silhueta monocromática, fundo transparente.
    silhouette = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="118 230 788 514" fill="none">
      <path d="M186 675 L236 675 L345 528 L389 581 L544 378 L786 675 L837 675" fill="none" stroke="#FFFFFF" stroke-width="33" stroke-linecap="round" stroke-linejoin="round"/>
      <circle cx="544" cy="348" r="25.5" fill="#FFFFFF"/>
    </svg>"""
    densities = {"drawable-mdpi": 108, "drawable-hdpi": 162, "drawable-xhdpi": 216, "drawable-xxhdpi": 324, "drawable-xxxhdpi": 432}
    for folder, size in densities.items():
        render(place(MARK, size, 0.60, None), res / folder / "ic_launcher_foreground.png", size)
        render(place(silhouette, size, 0.60, None), res / folder / "ic_launcher_monochrome.png", size)

    # Splash nativa: marca larga transparente, centrada sobre o navy do layer-list.
    # xxhdpi: ~200 dp de largura -> 600 px.
    splash = MARK.replace(
        'viewBox="118 230 788 514"',
        'width="600" height="392" viewBox="118 230 788 514"',
        1,
    )
    splash_path = res / "drawable-xxhdpi" / "splash_mark.png"
    splash_path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["rsvg-convert", "-w", "600", "-h", "392", "-o", str(splash_path)],
        input=splash.encode(),
        check=True,
    )

    preview = Path("/tmp/brand-preview.png")
    render(icon, preview, 512)
    render(square(SIMPLE, 128, 0.84), Path("/tmp/brand-simple.png"), 128)
    render(mask, Path("/tmp/brand-mask.png"), 512)
    print("ok", preview)


if __name__ == "__main__":
    main()
