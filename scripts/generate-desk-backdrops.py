"""Render the static StudyDesk art used when the live shaders aren't running.

Run with Pillow installed: python scripts/generate-desk-backdrops.py
"""

import math
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw, ImageFont

ART = Path(__file__).resolve().parents[1] / 'public' / 'art'
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf'


def rgb(hex_color):
    return tuple(bytes.fromhex(hex_color))


def clamp(x):
    return min(1, max(0, x))


def ramp(x, stops):
    for (a, lo), (b, hi) in zip(stops, stops[1:]):
        if x <= b:
            f = clamp((x - a) / (b - a))
            return tuple(aa + (bb - aa) * f for aa, bb in zip(lo, hi))
    return stops[-1][1]


def channel(value):
    return max(0, min(255, round(value)))


def horizon():
    w, h = 1024, 456
    colors = [(x, rgb(c)) for x, c in [
        (0, '14151f'), (.13, '181e38'), (.35, '1b347c'), (.57, '345fc8'),
        (.73, '5594e9'), (.89, '9ec6f9'), (1, 'd4e9fc'),
    ]]
    random = Random(187)
    image = Image.new('RGB', (w, h))
    dst = image.load()

    def strength(x, y):
        u = x / w
        v = y / h
        arc = .10 * (u - .43) ** 2 + .026 * math.sin(u * 6 - 1)
        return clamp(1.02 - v * 1.08 + arc)

    for y in range(h):
        for x in range(w):
            shade = ramp(strength(x, y), colors)
            grain = random.gauss(0, 2.7)
            dst[x, y] = tuple(channel(c + grain) for c in shade)

    marks = Image.new('RGBA', (w, h))
    draw = ImageDraw.Draw(marks)
    font = ImageFont.truetype(FONT, 18)
    glyphs = ' .:-+=xX0S8#@'
    for y in range(8, h + 8, 24):
        for x in range(8, w + 8, 15):
            t = strength(x, y)
            if random.random() > .80 * (.25 + .75 * t):
                continue
            glyph = glyphs[round(clamp(t + random.uniform(-.19, .18)) * (len(glyphs) - 1))]
            alpha = round(172 * clamp((t - .08) / .78) ** 1.38 * random.uniform(.52, 1))
            draw.text((x, y), glyph, (211, 235, 255, alpha), font=font, anchor='mm')
    Image.alpha_composite(image.convert('RGBA'), marks).convert('RGB').save(ART / 'desk-horizon.webp', quality=84, method=6)


def grain():
    w, h = 640, 360
    colors = [(x, rgb(c)) for x, c in [
        (0, '1b1622'), (.27, '2c1b30'), (.49, '653647'), (.66, 'a35e53'),
        (.85, 'df965c'), (1, 'f5ba7b'),
    ]]
    random = Random(921)
    image = Image.new('RGB', (w, h))
    dst = image.load()
    for y in range(h):
        v = y / h
        for x in range(w):
            u = x / w
            wave = .17 * math.sin(8 * v + 4.8 * u) + .095 * math.sin(9 * u - 4 * v)
            falloff = 1 - .37 * (v - .3) ** 2
            shade = ramp(clamp((u * .75 + (1 - v) * .20 + wave) * falloff), colors)
            grain = random.gauss(0, 2.8)
            dst[x, y] = tuple(channel(c + grain) for c in shade)
    image.save(ART / 'desk-grain.webp', quality=84, method=6)


if __name__ == '__main__':
    ART.mkdir(parents=True, exist_ok=True)
    horizon()
    grain()
