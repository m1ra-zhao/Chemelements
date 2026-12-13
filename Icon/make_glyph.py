#!/usr/bin/env python3
"""Draw the foreground glyph asset for the Elements app icon.

1024x1024 transparent PNG: a 3x3 periodic-table tile grid.
The top-left tile (H, first element) is amber with a white "H";
the remaining tiles are near-white. The Liquid Glass material,
specular highlight, refraction and shadow are applied by the
.icon package (Icon Composer), not baked into this asset.
"""

from PIL import Image, ImageDraw, ImageFont

CANVAS = 1024
TILE = 210
GAP = 50
RADIUS = 42
ORIGIN = (CANVAS - (3 * TILE + 2 * GAP)) // 2

WHITE = (243, 245, 247, 255)
AMBER = (242, 166, 90, 255)
INK = (255, 255, 255, 255)

FONT_PATH = "/System/Library/Fonts/HelveticaNeue.ttc"
FONT_INDEX_BOLD = 1
FONT_SIZE = 116


def tile_rect(col: int, row: int):
    x0 = ORIGIN + col * (TILE + GAP)
    y0 = ORIGIN + row * (TILE + GAP)
    return (x0, y0, x0 + TILE, y0 + TILE)


def main() -> None:
    img = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    for row in range(3):
        for col in range(3):
            rect = tile_rect(col, row)
            fill = AMBER if (col == 0 and row == 0) else WHITE
            draw.rounded_rectangle(rect, radius=RADIUS, fill=fill)

    font = ImageFont.truetype(FONT_PATH, FONT_SIZE, index=FONT_INDEX_BOLD)
    h_rect = tile_rect(0, 0)
    cx = (h_rect[0] + h_rect[2]) // 2
    cy = (h_rect[1] + h_rect[3]) // 2
    draw.text((cx, cy), "H", font=font, fill=INK, anchor="mm")

    img.save("/Users/zmm_/Desktop/Elements/Icon/Assets/glyph.png")
    print("wrote Icon/Assets/glyph.png")


if __name__ == "__main__":
    main()
