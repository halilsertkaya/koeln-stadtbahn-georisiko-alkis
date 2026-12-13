"""
Aufbringung eines zweistufigen rechtlichen Planvermerks & Kartenfeld-Wasserzeichens
auf alle 300-DPI-A3-Planunterlagen und Vorschaubilder (DIN-orientierter Studienvermerk).

1. Dezentrales Diagonal-Wasserzeichen (ca. 9 % Deckkraft) innerhalb des Kartenfelds.
2. Halbtransparenter Planvermerk-Stempel unten links im Kartenfeld:
   „PLANVERMERK · UNABHÄNGIGE GIS-PORTFOLIOSTUDIE (NICHT KOMMERZIELL)
    Keine amtliche Auskunft der Stadt Köln · Kein Baugrund- oder Sachverständigengutachten“
"""

from __future__ import annotations

import os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

REPO_DIR = Path(__file__).resolve().parent.parent
DOCS_DIR = REPO_DIR / "docs"
THUMBS_DIR = DOCS_DIR / "thumbs"

# Inneres Kartenfeld auf dem 300-DPI-A3-Blatt (4960 x 3507 px)
MAP_BOX = (126, 126, 3548, 3384)

WATERMARK_TEXT = "PORTFOLIOSTUDIE · KEIN AMTLICHER PLAN · KEIN GUTACHTEN"
STAMP_LINE_1 = "PLANVERMERK · UNABHÄNGIGE GIS-PORTFOLIOSTUDIE (NICHT KOMMERZIELL)"
STAMP_LINE_2 = "Keine amtliche Auskunft der Stadt Köln · Kein Baugrund- oder Sachverständigengutachten"


def build_watermark_overlay(size: tuple[int, int], map_box: tuple[int, int, int, int]) -> Image.Image:
    overlay = Image.new("RGBA", size, (0, 0, 0, 0))
    x0, y0, x1, y1 = map_box
    mw, mh = x1 - x0, y1 - y0

    font_wm = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", 52)
    font_s1 = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", 28)
    font_s2 = ImageFont.truetype(r"C:\Windows\Fonts\arial.ttf", 24)

    # 1. Diagonal watermark layer strictly clipped to inner map canvas (~9% opacity = alpha 23)
    wm_canvas = Image.new("RGBA", (mw, mh), (0, 0, 0, 0))
    tile = Image.new("RGBA", (1850, 420), (0, 0, 0, 0))
    tdraw = ImageDraw.Draw(tile)
    tdraw.text((40, 160), WATERMARK_TEXT, font=font_wm, fill=(11, 60, 93, 23))
    rot_tile = tile.rotate(24, expand=True, resample=Image.Resampling.BICUBIC)

    positions = [
        (80, 140),
        (1480, 140),
        (80, 1180),
        (1480, 1180),
        (780, 2120),
    ]
    for px, py in positions:
        wm_canvas.alpha_composite(rot_tile, dest=(px, py))

    overlay.alpha_composite(wm_canvas, dest=(x0, y0))

    # 2. Semi-transparent DIN-style Planvermerk badge in bottom-left inner corner of map canvas
    draw = ImageDraw.Draw(overlay)
    bx0 = x0 + 36
    by1 = y1 - 36
    bw = 1280
    bh = 114
    by0 = by1 - bh
    bx1 = bx0 + bw

    # Outer frame & crisp semi-transparent white background
    draw.rectangle([bx0, by0, bx1, by1], fill=(255, 255, 255, 232), outline=(148, 163, 184, 245), width=2)
    # Left dark-blue authority-distinction accent bar
    draw.rectangle([bx0, by0, bx0 + 12, by1], fill=(11, 60, 93, 245))

    draw.text((bx0 + 28, by0 + 18), STAMP_LINE_1, font=font_s1, fill=(11, 60, 93, 250))
    draw.text((bx0 + 28, by0 + 60), STAMP_LINE_2, font=font_s2, fill=(51, 65, 85, 248))

    return overlay


def main() -> None:
    sample_files = sorted(p for p in DOCS_DIR.glob("0*.png"))
    if not sample_files:
        raise FileNotFoundError(f"Keine PNG-Pläne in {DOCS_DIR} gefunden.")

    first_im = Image.open(sample_files[0])
    overlay = build_watermark_overlay(first_im.size, MAP_BOX)
    first_im.close()

    THUMBS_DIR.mkdir(parents=True, exist_ok=True)
    for png_path in sample_files:
        base = Image.open(png_path).convert("RGBA")
        combined = Image.alpha_composite(base, overlay)
        combined.save(png_path, format="PNG", dpi=(300, 300), compress_level=6)

        thumb = combined.convert("RGB").resize((800, 566), Image.Resampling.LANCZOS)
        thumb.save(THUMBS_DIR / png_path.name, format="PNG")
        print(f"[Planvermerk] Aktualisiert: {png_path.name}")


if __name__ == "__main__":
    main()
