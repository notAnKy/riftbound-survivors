"""The game's icon.

    python tests/art/make_icon.py [path to the website]

Two drawings, not one shrunk. Big sizes get Grunt as he is in the game, in
front of a blot of goo. At the size of a browser tab that is only grey noise,
so small sizes get a plainer face: a bandana and two very angry eyes.

Writes icon.png and icon.ico, and the website's icons too when told where it is.
Needs Pillow.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
INK = (23, 16, 18, 255)
CREAM = (246, 236, 216, 255)
GOO = (123, 166, 58, 255)
RED = (212, 58, 47, 255)
RED_DARK = (143, 33, 27, 255)
N = 1024


def curve(points, steps=14):
    """A closed smooth line through every point."""
    out = []
    n = len(points)
    for i in range(n):
        a, b, c, d = (points[(i + k) % n] for k in (-1, 0, 1, 2))
        for s in range(steps):
            t = s / steps
            out.append(tuple(0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - u) * t * t + (3 * q - p - 3 * r + u) * t ** 3)
                             for p, q, r, u in zip(a, b, c, d)))
    return out


def inked(d, shape, fill, width):
    d.line(shape + shape[:2], fill=INK, width=width, joint="curve")
    d.polygon(shape, fill=fill)


def big():
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rnd = random.Random(5)
    ring = [(N / 2 + math.cos(i / 14 * math.tau) * N * 0.44 * rnd.uniform(0.95, 1.05),
             N / 2 + math.sin(i / 14 * math.tau) * N * 0.44 * rnd.uniform(0.95, 1.05)) for i in range(14)]
    inked(d, ring, GOO, 74)
    sprites = os.path.join(ROOT, "assets", "sprites")
    grunt = Image.open(os.path.join(sprites, "char_runner.png")).convert("RGBA")
    grunt.alpha_composite(Image.open(os.path.join(sprites, "char_runner_face.png")).convert("RGBA"))
    grunt = grunt.crop(grunt.getbbox())
    w = int(N * 0.9)
    grunt = grunt.resize((w, grunt.height * w // grunt.width), Image.LANCZOS)
    im.alpha_composite(grunt, ((N - w) // 2 - 14, (N - grunt.height) // 2 + 20))
    return im


def small():
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    body = curve([(70, 700), (110, 420), (270, 170), (520, 90), (770, 170), (920, 420), (955, 700), (900, 900), (520, 935), (120, 900)])
    inked(d, body, CREAM, 96)
    # The bandana is whatever part of the head is above the brow.
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).polygon(body, fill=255)
    band = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    b = ImageDraw.Draw(band)
    b.rectangle((0, 0, N, 400), fill=INK)
    b.rectangle((0, 0, N, 345), fill=RED)
    im.paste(band, (0, 0), Image.composite(band.getchannel("A"), Image.new("L", (N, N), 0), mask))
    for side in (-1, 1):
        x = 520 + side * 205
        # Flat along the brow, and the brow runs down to the nose.
        eye = [(x - side * 165, 640), (x + side * 170, 470), (x + side * 185, 660), (x + side * 60, 790), (x - side * 110, 770)]
        d.polygon(eye, fill=INK)
        d.ellipse((x - side * 30 - 62, 620, x - side * 30 + 62, 744), fill=(255, 208, 60, 255))
    return im


def at(im, size):
    return im.resize((size, size), Image.LANCZOS)


def main():
    large, tiny = big(), small()
    at(large, 256).save(os.path.join(ROOT, "icon.png"))
    ico = [at(tiny, s) for s in (16, 24, 32, 48)] + [at(large, s) for s in (64, 128, 256)]
    ico[-1].save(os.path.join(ROOT, "icon.ico"), sizes=[i.size for i in ico], append_images=ico[:-1])
    if len(sys.argv) > 1:
        app = os.path.join(sys.argv[1], "app")
        at(tiny, 96).save(os.path.join(app, "icon.png"))
        web = [at(tiny, s) for s in (16, 32, 48)]
        web[-1].save(os.path.join(app, "favicon.ico"), sizes=[i.size for i in web], append_images=web[:-1])
        # Phones round the corners off themselves and want no see-through.
        tile = Image.new("RGBA", (N, N), (89, 92, 65, 255))
        tile.alpha_composite(at(large, 900), (62, 62))
        at(tile, 180).convert("RGB").save(os.path.join(app, "apple-icon.png"))


main()
