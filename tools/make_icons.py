"""Gera os ícones do app: estrela de terracota sobre creme."""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "web" / "icons"
FAVICON = ROOT / "web" / "favicon.png"

CREAM = (250, 249, 245, 255)
TERRA = (217, 119, 87, 255)


def draw_sunburst(size: int, background: tuple[int, int, int, int] | None, inset: float) -> Image.Image:
    scale = 4
    canvas = size * scale
    img = Image.new("RGBA", (canvas, canvas), background or (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    center = canvas / 2
    outer = canvas * inset
    inner = outer * 0.30
    width = max(2, int(outer * 0.105))

    for i in range(12):
        angle = (math.tau / 12) * i - math.pi / 2
        length = outer if i % 2 == 0 else outer * 0.78
        x1 = center + math.cos(angle) * inner
        y1 = center + math.sin(angle) * inner
        x2 = center + math.cos(angle) * length
        y2 = center + math.sin(angle) * length
        draw.line((x1, y1, x2, y2), fill=TERRA, width=width)
        r = width / 2
        draw.ellipse((x2 - r, y2 - r, x2 + r, y2 + r), fill=TERRA)

    r = inner * 0.55
    draw.ellipse((center - r, center - r, center + r, center + r), fill=TERRA)

    return img.resize((size, size), Image.LANCZOS)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)

    regular = {192: 0.44, 512: 0.44}
    for size, inset in regular.items():
        draw_sunburst(size, CREAM, inset).save(OUT / f"Icon-{size}.png")

    for size in (192, 512):
        draw_sunburst(size, CREAM, 0.34).save(OUT / f"Icon-maskable-{size}.png")

    draw_sunburst(64, None, 0.46).save(FAVICON)
    print("icons written to", OUT)


if __name__ == "__main__":
    main()
