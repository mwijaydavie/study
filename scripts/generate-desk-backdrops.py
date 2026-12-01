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
        (0, '10213e'), (.27, '1b3967'), (.49, '2b5497'), (.66, '487fcc'),
        (.85, '71a9ec'), (1, '9bd6ff'),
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


def planner():
    # Blue notebook tiles for the Flutter study-plan hero. Transparent padding
    # lets the same artwork sit on either the Light or Dark palette.
    w, h = 520, 444
    image = Image.new('RGBA', (w, h))
    halo = Image.new('RGBA', (w, h))
    hl = ImageDraw.Draw(halo)
    for i in range(3):
        pad = i * 19
        hl.ellipse((26+pad, 22+pad, 507-pad, 423-pad), outline=(73, 134, 218, 48+i*11), width=2)
    image.alpha_composite(halo)
    board = Image.new('RGBA', (345, 352))
    d = ImageDraw.Draw(board)
    d.rounded_rectangle((20, 22, 326, 339), 37, fill=(26, 69, 137, 53))
    d.rounded_rectangle((10, 10, 317, 326), 36, fill='#ddeaff', outline='#f3f8ff', width=4)
    d.rounded_rectangle((31, 31, 296, 305), 23, fill='#f2f8ff', outline='#a9c9f3', width=2)
    d.rounded_rectangle((54, 57, 272, 107), 12, fill='#1e4793')
    d.rounded_rectangle((68, 74, 153, 81), 4, fill='#d8eaff')
    d.rounded_rectangle((68, 88, 124, 93), 3, fill='#a7c9fb')
    for n in range(5):
        y = 125 + n*33
        d.rounded_rectangle((54, y, 271, y+25), 8, fill='#dfedff')
        d.rounded_rectangle((64, y+7, 90, y+18), 5, fill='#8bb7f4')
        d.rounded_rectangle((98, y+8, 165+(n*29)%94, y+17), 4, fill='#4c7dca')
    board = board.rotate(-13, resample=Image.Resampling.BICUBIC, expand=True)
    image.alpha_composite(board, ((w-board.width)//2-12, (h-board.height)//2))
    d = ImageDraw.Draw(image)
    d.rounded_rectangle((371, 283, 472, 384), 25, fill='#87b8fb', outline='#d9ecff', width=3)
    d.line([(394, 332), (414, 352), (449, 314)], fill='#15356a', width=10, joint='curve')
    image.save(ART / 'planner.webp', quality=88, method=6)


if __name__ == '__main__':
    ART.mkdir(parents=True, exist_ok=True)
    horizon()
    grain()
    planner()
