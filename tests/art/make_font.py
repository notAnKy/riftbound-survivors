"""Slimehand, the game's lettering.

    python tests/art/make_font.py

Every glyph is written the way a hand writes it: a few pen strokes, each with a
round nib, a little wobble and a width that is never quite even. The strokes
are then turned into outlines and saved as two TrueType fonts, a fat marker for
headings and a lighter pen for everything else. Capitals and small letters are
the same letters drawn twice, so a word never repeats itself exactly.

Needs fontTools. The fonts are original work and belong to this repository.
"""
import math
import os
import random

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

CAP = 700
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "fonts")

# "l" is a run of straight strokes, "c" a curve through every point given.
# Coordinates are on a 0..700 tall box; the number is the letter's width.
G = {
    "A": (430, [("l", [(0, 0), (205, 700), (430, 0)]), ("l", [(75, 220), (355, 225)])]),
    "B": (360, [("l", [(10, 700), (0, 0)]), ("c", [(10, 695), (230, 680), (310, 540), (225, 395), (5, 375)]), ("c", [(5, 375), (270, 360), (365, 195), (260, 25), (0, 0)])]),
    "C": (380, [("c", [(375, 590), (255, 700), (90, 640), (0, 360), (75, 70), (240, -5), (380, 110)])]),
    "D": (400, [("l", [(10, 700), (0, 0)]), ("c", [(10, 695), (250, 670), (400, 380), (270, 60), (0, 0)])]),
    "E": (320, [("l", [(315, 690), (10, 700), (0, 0), (320, 10)]), ("l", [(5, 360), (260, 370)])]),
    "F": (310, [("l", [(310, 690), (10, 700), (0, 0)]), ("l", [(5, 350), (250, 360)])]),
    "G": (410, [("c", [(385, 590), (260, 700), (90, 640), (0, 350), (80, 60), (250, -5), (400, 90)]), ("l", [(400, 90), (405, 320), (240, 315)])]),
    "H": (380, [("l", [(5, 700), (0, 0)]), ("l", [(380, 700), (375, 0)]), ("l", [(0, 355), (375, 360)])]),
    "I": (0, [("l", [(5, 700), (0, 0)])]),
    "J": (300, [("l", [(300, 700), (295, 210)]), ("c", [(295, 210), (240, 25), (100, 0), (0, 130)])]),
    "K": (370, [("l", [(5, 700), (0, 0)]), ("l", [(350, 690), (15, 320)]), ("l", [(120, 420), (370, 0)])]),
    "L": (310, [("l", [(10, 700), (0, 0), (310, 15)])]),
    "M": (500, [("l", [(0, 0), (40, 700), (250, 260), (460, 700), (500, 0)])]),
    "N": (390, [("l", [(0, 0), (10, 700), (380, 0), (390, 700)])]),
    "O": (440, [("o", (220, 350, 220, 352))]),
    "P": (340, [("l", [(10, 700), (0, 0)]), ("c", [(10, 695), (270, 680), (345, 500), (235, 330), (5, 310)])]),
    "Q": (440, [("o", (220, 355, 220, 347)), ("l", [(270, 175), (440, -40)])]),
    "R": (360, [("l", [(10, 700), (0, 0)]), ("c", [(10, 695), (260, 680), (335, 515), (225, 360), (5, 345)]), ("l", [(150, 345), (365, 0)])]),
    "S": (340, [("c", [(325, 600), (180, 705), (25, 610), (55, 440), (190, 370), (320, 280), (330, 100), (180, -5), (0, 95)])]),
    "T": (400, [("l", [(0, 690), (400, 700)]), ("l", [(200, 695), (195, 0)])]),
    "U": (390, [("l", [(0, 700), (5, 230)]), ("c", [(5, 230), (60, 30), (195, -5), (330, 30), (385, 230)]), ("l", [(385, 230), (390, 700)])]),
    "V": (410, [("l", [(0, 700), (210, 0), (410, 700)])]),
    "W": (570, [("l", [(0, 700), (130, 0), (285, 480), (445, 0), (570, 700)])]),
    "X": (390, [("l", [(0, 700), (390, 0)]), ("l", [(380, 700), (0, 0)])]),
    "Y": (390, [("l", [(0, 700), (195, 350), (390, 700)]), ("l", [(195, 350), (190, 0)])]),
    "Z": (370, [("l", [(10, 695), (365, 700), (0, 0), (370, 10)])]),
    "0": (380, [("o", (190, 350, 190, 352))]),
    "1": (170, [("l", [(0, 560), (150, 700), (145, 0)])]),
    "2": (340, [("c", [(10, 560), (130, 700), (300, 640), (315, 470), (190, 230), (0, 5)]), ("l", [(0, 5), (345, 10)])]),
    "3": (330, [("c", [(15, 620), (170, 705), (305, 600), (270, 430), (120, 375)]), ("c", [(120, 375), (300, 345), (345, 170), (215, 10), (0, 65)])]),
    "4": (380, [("l", [(285, 0), (290, 700), (0, 210), (385, 215)])]),
    "5": (330, [("l", [(310, 695), (45, 700), (25, 395)]), ("c", [(25, 395), (200, 440), (335, 330), (320, 110), (170, -5), (0, 60)])]),
    "6": (350, [("c", [(300, 690), (110, 560), (5, 270), (60, 40), (200, -5), (335, 80), (330, 280), (200, 385), (60, 320), (15, 200)])]),
    "7": (340, [("l", [(0, 695), (345, 700), (120, 0)])]),
    "8": (350, [("o", (188, 522, 138, 178)), ("o", (186, 192, 182, 192))]),
    "9": (350, [("c", [(330, 480), (270, 370), (130, 345), (15, 440), (30, 620), (160, 705), (300, 650), (345, 440), (290, 180), (120, 0)])]),
    ".": (0, [("l", [(0, 10), (4, 0)])]),
    ",": (40, [("l", [(45, 30), (0, -130)])]),
    "!": (0, [("l", [(8, 700), (0, 230)]), ("l", [(0, 10), (4, 0)])]),
    "?": (310, [("c", [(0, 570), (110, 700), (280, 650), (300, 480), (160, 360), (140, 210)]), ("l", [(140, 10), (144, 0)])]),
    "'": (0, [("l", [(10, 710), (0, 540)])]),
    '"': (130, [("l", [(8, 710), (0, 540)]), ("l", [(130, 710), (122, 540)])]),
    ":": (0, [("l", [(0, 430), (4, 420)]), ("l", [(0, 70), (4, 60)])]),
    ";": (40, [("l", [(40, 430), (44, 420)]), ("l", [(45, 60), (0, -110)])]),
    "-": (220, [("l", [(0, 330), (220, 335)])]),
    "_": (400, [("l", [(0, -40), (400, -40)])]),
    "+": (300, [("l", [(150, 490), (148, 170)]), ("l", [(0, 330), (300, 332)])]),
    "=": (280, [("l", [(0, 430), (280, 435)]), ("l", [(0, 235), (280, 238)])]),
    "/": (290, [("l", [(290, 740), (0, -40)])]),
    "%": (460, [("o", (90, 560, 88, 118)), ("o", (375, 135, 88, 118)), ("l", [(385, 690), (75, 0)])]),
    "(": (130, [("c", [(130, 780), (15, 560), (0, 340), (30, 110), (135, -80)])]),
    ")": (130, [("c", [(0, 780), (115, 560), (130, 340), (105, 110), (0, -80)])]),
    "[": (120, [("l", [(120, 770), (5, 775), (0, -70), (120, -70)])]),
    "]": (120, [("l", [(0, 770), (120, 775), (118, -70), (0, -70)])]),
    "&": (430, [("c", [(420, 0), (180, 360), (90, 560), (190, 700), (290, 590), (190, 420), (15, 230), (60, 30), (220, -5), (360, 110), (420, 280)])]),
    "#": (400, [("l", [(150, 660), (80, 40)]), ("l", [(330, 660), (260, 40)]), ("l", [(20, 460), (400, 465)]), ("l", [(0, 230), (380, 235)])]),
    "*": (260, [("l", [(130, 690), (128, 400)]), ("l", [(0, 620), (255, 470)]), ("l", [(255, 625), (0, 465)])]),
    "<": (260, [("l", [(260, 560), (0, 340), (260, 120)])]),
    ">": (260, [("l", [(0, 560), (260, 340), (0, 120)])]),
    "×": (250, [("l", [(0, 460), (250, 200)]), ("l", [(250, 465), (0, 195)])]),
    "·": (0, [("l", [(0, 340), (4, 335)])]),
}
KERN = [("A", "V", -70), ("A", "T", -70), ("A", "Y", -70), ("A", "W", -50), ("V", "A", -70), ("T", "A", -80), ("Y", "A", -80), ("W", "A", -50),
        ("L", "T", -90), ("L", "V", -80), ("L", "Y", -90), ("P", "A", -70), ("F", "A", -60), ("T", "O", -30), ("Y", "O", -40), ("R", "V", -30), ("R", "Y", -30), ("O", "V", -25), ("L", "O", -30)]


def curve(points, step=16.0):
    """Catmull-Rom through every point, evenly sampled."""
    pts = [points[0]] + list(points) + [points[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1:i + 3]
        n = max(3, int(math.dist(p1, p2) / step))
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * p1[a] + (p2[a] - p0[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t * t
                                    + (3 * p1[a] - p0[a] - 3 * p2[a] + p3[a]) * t ** 3) for a in (0, 1)))
    out.append(points[-1])
    return out


def nib(path, width, rng):
    """One stroke of the pen as a closed outline with round ends."""
    n = len(path)
    phase, swell = rng.random() * 6.28, rng.uniform(0.035, 0.07)
    left, right = [], []
    for i, (x, y) in enumerate(path):
        a, b = path[max(0, i - 1)], path[min(n - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        size = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / size, dx / size
        w = width * 0.5 * (1.0 + swell * math.sin(phase + i / max(1, n - 1) * 4.0))
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))

    def cap(at, start):
        a0 = math.atan2(start[1] - at[1], start[0] - at[0])
        r = math.dist(at, start)
        return [(at[0] + math.cos(a0 - math.pi * k / 9) * r, at[1] + math.sin(a0 - math.pi * k / 9) * r) for k in range(1, 9)]
    return left + cap(path[-1], left[-1]) + right[::-1] + cap(path[0], right[0])


def ring(cx, cy, rx, ry, width, rng):
    """A closed letter O: a slightly squashed loop and the hole in it."""
    tilt, flat = rng.uniform(-0.07, 0.07), rng.uniform(0.02, 0.05)
    def loop(grow):
        out = []
        for k in range(44):
            a = 2 * math.pi * k / 44
            sq = 1.0 - flat * math.cos(4 * a + 0.3)
            x, y = math.cos(a) * max(26, rx + grow) * sq, math.sin(a) * max(24, ry + grow) * sq
            out.append((cx + x - y * tilt, cy + y + x * tilt * 0.4))
        return out
    return [loop(width * 0.5)[::-1], loop(-width * 0.5)]


def letter(spec, width, stretch, rng):
    w, strokes = spec
    lean, drop = rng.uniform(-0.028, 0.03), rng.uniform(-9, 9)
    def place(p):
        x, y = p[0] * stretch + rng.uniform(-7, 7), p[1] + rng.uniform(-8, 8)
        return (x + y * lean, y + drop)
    half = width * 0.5
    shapes = []
    for kind, data in strokes:
        if kind == "o":
            cx, cy, rx, ry = data
            cx, cy = place((cx, cy))
            shapes += ring(cx, cy, rx * stretch, ry - half, width, rng)
            continue
        # The box is the outside of the letter, so the pen stays half a nib in.
        pts = []
        for p in data:
            y = p[1] if p[1] < -20 or p[1] > 705 else half + p[1] * (CAP - width) / CAP
            pts.append(place((p[0], y)))
        if kind == "c":
            shapes.append(nib(curve(pts), width, rng))
        else:
            for a, b in zip(pts, pts[1:]):
                n = max(2, int(math.dist(a, b) / 40))
                bow = rng.uniform(-5, 5) if math.dist(a, b) > 120 else 0
                dx, dy = b[0] - a[0], b[1] - a[1]
                size = math.hypot(dx, dy) or 1.0
                shapes.append(nib([(a[0] + dx * k / n - dy / size * bow * math.sin(math.pi * k / n),
                                    a[1] + dy * k / n + dx / size * bow * math.sin(math.pi * k / n)) for k in range(n + 1)], width, rng))
    return w * stretch, shapes


def build(name, file, width, stretch, gap, seed):
    rng = random.Random(seed)
    glyphs, metrics, cmap = {}, {}, {}
    order = [".notdef", "space"]
    pen = TTGlyphPen(None)
    glyphs[".notdef"] = pen.glyph()
    glyphs["space"] = TTGlyphPen(None).glyph()
    metrics[".notdef"], metrics["space"] = (400, 0), (int(230 * stretch + gap * 0.4), 0)
    cmap[32] = cmap[160] = "space"

    def add(char, key):
        gname = "u%04X" % ord(char)
        w, shapes = letter(G[key], width, stretch, rng)
        pen = TTGlyphPen(None)
        shift = width * 0.5 + gap * 0.5
        for shape in shapes:
            pts = [(round(x + shift), round(y)) for x, y in shape]
            pen.moveTo(pts[0])
            for p in pts[1:]:
                pen.lineTo(p)
            pen.closePath()
        g = pen.glyph()
        order.append(gname)
        glyphs[gname] = g
        g.recalcBounds(None)
        metrics[gname] = (int(w + width + gap), g.xMin)
        cmap[ord(char)] = gname
        return gname

    names = {}
    for key in G:
        names[key] = [add(key, key)]
        if key.isalpha():
            names[key].append(add(key.lower(), key))
    cmap[0x2019] = cmap[ord("'")]
    cmap[0x2014] = cmap[0x2013] = cmap[ord("-")]
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(order)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=860, descent=-220)
    fb.setupNameTable({"familyName": name, "styleName": "Regular", "copyright": "Original lettering for Riftbound Survivors"})
    fb.setupOS2(sTypoAscender=860, sTypoDescender=-220, usWinAscent=860, usWinDescent=220, sCapHeight=700, sxHeight=700)
    fb.setupPost()
    pairs = ""
    for a, b, amount in KERN:
        pairs += "pos [%s] [%s] %d;\n" % (" ".join(names[a]), " ".join(names[b]), int(amount * stretch))
    addOpenTypeFeaturesFromString(fb.font, "feature kern {\n%s} kern;" % pairs)
    path = os.path.join(OUT, file)
    fb.save(path)
    print(file, len(order), "glyphs", os.path.getsize(path) // 1024, "KB")


build("Slimehand Marker", "Slimehand-Marker.ttf", 172, 0.98, 46, 7)
build("Slimehand", "Slimehand.ttf", 112, 0.90, 60, 11)
