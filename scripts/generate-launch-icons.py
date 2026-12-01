"""Generate the cool launch marks with Pillow; no external art needed."""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ICONS = ROOT / 'public/icons'
IOS = ROOT / 'mobile/ios/Runner/Assets.xcassets/LaunchImage.imageset'


def mark(size, *, opaque=False, maskable=False):
    high = 512
    base = Image.new('RGBA', (high, high), '#d8e6fc' if opaque else (0, 0, 0, 0))
    tile = Image.new('RGBA', (high, high))
    draw = ImageDraw.Draw(tile)
    draw.rounded_rectangle((0, 0, high - 1, high - 1), 141, fill='#e4efff')
    draw.rounded_rectangle((2, 2, high - 3, high - 3), 139, outline='#f7faff', width=4)
    ink = '#243d6b'
    geometry = [(13, 20), (18, 19), (23, 19), (28, 20.4), (32, 23),
                (36, 20.4), (41, 19), (46, 19), (51, 20), (51, 43),
                (45, 42), (40, 42), (36, 43.5), (32, 46.6), (28, 43.5),
                (24, 42), (19, 42), (13, 43), (13, 20)]
    draw.line([(int(x * 8), int(y * 8)) for x, y in geometry], ink, width=22, joint='curve')
    draw.line([(32 * 8, 23 * 8), (32 * 8, 46 * 8)], ink, width=22)
    if maskable:
        inset = 68
        tile = tile.resize((high - 2 * inset,) * 2, Image.Resampling.LANCZOS)
        base.alpha_composite(tile, (inset, inset))
    else:
        base.alpha_composite(tile)
    return base.resize((size, size), Image.Resampling.LANCZOS)


if __name__ == '__main__':
    for size in (192, 512):
        mark(size).save(ICONS / f'studio-{size}.png', optimize=True)
    mark(512, opaque=True, maskable=True).convert('RGB').save(ICONS / 'studio-maskable.png', optimize=True)
    mark(180, opaque=True).convert('RGB').save(ICONS / 'studio-touch.png', optimize=True)
    for scale in range(1, 4):
        suffix = '' if scale == 1 else f'@{scale}x'
        mark(64 * scale).save(IOS / f'LaunchImage{suffix}.png', optimize=True)
