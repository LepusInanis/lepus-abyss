"""Blender 4.3 background build. Local coordinates in metres, street faces -Y."""

import bpy
import random
import sys
import json
from collections import defaultdict
from contextlib import contextmanager
from math import pi, sin, cos, tau, sqrt
from pathlib import Path
from mathutils import Vector as V, Matrix
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random()
pick = rng.choice
rnd = rng.uniform
sides = (-1, 1)
palette = dict(
    oak="995c32",
    cedar="bc7944",
    heart="623824",
    dark="40282a",
    seam="291f26",
    gilt="efaf46",
    brass="bc6930",
    steel="8c9da2",
    iron="353543",
    silver="dfebdc",
    lime="f2d4a0",
    chalk="ffeac1",
    clay="da9b66",
    rock="a39a8a",
    ash="766f70",
    salt="ccbea4",
    coal="4a4650",
    slate="39516a",
    tile="ad4430",
    patina="23727a",
    wine="a02e39",
    plum="672d50",
    lake="1a566c",
    sky="68cdd1",
    flax="efdbac",
    leaf="518534",
    herb="92b63f",
    pine="305738",
    gold="e88a1c",
    rose="ee5056",
    butter="ffce45",
    glass="ffcb6b",
    fire="ff7925",
    rune="a276ee",
    water="389da4",
    ink="25202f",
    sand="c59c6d",
    moss="66883d",
    violet="673a96",
    plumage="85deb3",
)
wood = {"oak", "cedar", "heart", "dark"}
signals = {"glass": 0.2, "fire": 0.4, "rune": 0.6, "water": 0.8, "violet": 0.6}
colors = {k: V([(int(v[i : i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)]) for k, v in palette.items()}
frame = Matrix.Identity(4)
section = "Body"
far = False


@contextmanager
def at(x=0, y=0, z=0, angle=0, scale=1, part=None):
    global frame, section
    old = frame, section
    frame = frame @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(angle, 4, "Z") @ Matrix.Scale(scale, 4)
    section = part or section
    yield
    frame, section = old


class Surface:
    def __init__(self):
        self.verts, self.faces, self.paint = [], [], []

    def add(self, points, faces, key, tint):
        idx = len(self.verts)
        self.verts.extend(frame @ V(p) for p in points)
        for f in faces:
            self.faces.append(tuple(i + idx for i in f))
            self.paint.append((key, tint))


def solid(points, faces, key, tint=1):
    pieces[section].add(points, faces, key, tint)


def loft(rings, c, tint=1, caps=True):
    n = len(rings[0])
    faces = []
    for j in range(len(rings) - 1):
        for i in range(n):
            a, b = n * j + i, n * j + (i + 1) % n
            faces.append((a, b, b + n, a + n))
    if caps:
        faces += [tuple(reversed(range(n))), tuple(range(n * (len(rings) - 1), n * len(rings)))]
    solid(sum(rings, []), faces, c, tint)


def block(x, y, z, w, d, h, c, b=0, t=1):
    # Octagonal plan and narrowed shoulders on dressed masonry.
    w, d, h = w / 2, d / 2, h / 2
    b = min(b, w * 0.6, d * 0.6, h * 0.65) if not far else 0

    def outline(z, k):
        a, l = w - k, d - k
        pts = [(-a, -l), (a, -l), (a, l), (-a, l)]
        if b:
            pts = [
                (-a + b, -l),
                (a - b, -l),
                (a, -l + b),
                (a, l - b),
                (a - b, l),
                (-a + b, l),
                (-a, l - b),
                (-a, -l + b),
            ]
        return [(x + i, y + j, z) for i, j in pts]

    rings = [outline(z - h, 0), outline(z + h, 0)]
    if b:
        rings = [
            outline(z - h, b * 0.48),
            outline(z - h + b * 0.6, 0),
            outline(z + h - b * 0.6, 0),
            outline(z + h, b * 0.48),
        ]
    loft(rings, c, t)


def beam(a, b, w, c, d=None, t=1, n=4, end=1):
    a, b = V(a), V(b)
    axis = (b - a).normalized()
    u = axis.cross(V((0, 0, 1)) if abs(axis.z) < 0.999 else V((0, 1, 0))).normalized()
    v = axis.cross(u)

    def ring(p, k):
        if n == 4:
            return [
                p + (u * i * w + v * j * (d or w)) * 0.5 * k for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
            ]
        return [p + (u * cos(tau * i / n) + v * sin(tau * i / n)) * w * 0.5 * k for i in range(n)]

    loft([ring(a, 1), ring(b, end)], c, t)


def lathe(x, y, profile, c, n=10, t=1, phase=0, caps=True):
    loft(
        [
            [(x + cos(phase + i * tau / n) * r, y + sin(phase + i * tau / n) * r, h) for i in range(n)]
            for h, r in profile
        ],
        c,
        t,
        caps,
    )


def poly(points, y, d, c, t=1):
    # Counterclockwise in the X/Z elevation.
    area = sum(a[0] * b[1] - a[1] * b[0] for a, b in zip(points, points[1:] + points[:1]))
    if area < 0:
        points = points[::-1]
    loft([[(x, j, z) for x, z in points] for j in [y + d / 2, y - d / 2]], c, t)


def gem(x, y, z, r, c, h=None, n=6, t=1):
    h = h or r
    lathe(x, y, [(z - h, r * 0.38), (z - h * 0.28, r), (z + h * 0.45, r * 0.86), (z + h, r * 0.24)], c, n, t)


def chain(pts, w, c, n=4):
    for a, b in zip(pts, pts[1:]):
        beam(a, b, w, c, n=n)


def arch(x, y, z, r, b, d, c, count=11, height=None, until=None):
    height = height or r
    for i in range(until or count):
        a = pi * i / count + 0.006
        e = pi * (i + 1) / count - 0.006
        k = 1.3 if i == count // 2 else 1
        poly(
            [
                (x + (r + j) * cos(u), z + (height + j) * sin(u))
                for j, u in [(0, a), (b * k, a), (b * k, e), (0, e)]
            ],
            y,
            d * k,
            c,
            rnd(0.81, 1.12),
        )


def hoop(x, y, z, r, width, h, c, n=16):
    lathe(x, y, [(z, r - width), (z, r), (z + h, r), (z + h, r - width), (z, r - width)], c, n, caps=False)


def lamp(x, y, z):
    if far:
        block(x, y, z, 0.33, 0.33, 0.61, "glass")
        return
    with at(x, y, z):
        lathe(0, 0, [(-0.33, 0.07), (-0.25, 0.19), (-0.18, 0.2), (0.22, 0.24), (0.27, 0.25)], "glass", 6)
        lathe(0, 0, [(0.2, 0.28), (0.26, 0.29), (0.44, 0.085), (0.51, 0.055)], "iron", 6)
        lathe(0, 0, [(-0.36, 0.06), (-0.23, 0.21), (-0.18, 0.21)], "brass", 6)
        if not far:
            for i in range(6):
                with at(angle=tau * i / 6):
                    beam((0.19, 0, -0.21), (0.245, 0, 0.22), 0.036, "iron")
            hoop(0, 0, 0.16, 0.252, 0.03, 0.045, "gilt", 6)


def post():
    lathe(0, 0, [(0, 0.36), (0.17, 0.36), (0.23, 0.27), (0.64, 0.22), (0.75, 0.17)], "ash", 8)
    lathe(0, 0, [(0.65, 0.16), (2.86, 0.106), (3.02, 0.18), (3.25, 0.035)], "heart", 8)
    beam((-0.3, 0, 2.91), (0.94, 0, 2.91), 0.14, "oak")
    beam((0, 0, 2.27), (0.61, 0, 2.91), 0.09, "heart")
    for z in (0.7, 0.92, 2.65, 3.01):
        lathe(0, 0, [(z, 0.18), (z + 0.09, 0.18)], "brass", 8)
    lamp(0.8, 0, 2.37)


def barrel():
    prof = [(0, 0.32), (0.16, 0.355), (0.47, 0.39), (0.8, 0.36), (0.96, 0.32)]
    lathe(0, 0, prof, "oak", 7 if far else 12)
    if far:
        return
    for z, r in [(0.08, 0.352), (0.27, 0.387), (0.64, 0.387), (0.83, 0.352)]:
        hoop(0, 0, z, r, 0.024, 0.071, "iron", 12)
    if far:
        return
    hoop(0, 0, 0.94, 0.33, 0.034, 0.06, "heart", 12)
    for i in range(12):
        with at(angle=i * pi / 6):
            solid(
                [(r, s * 0.007, z) for z, r in prof for s in sides],
                [(j, j + 1, j + 3, j + 2) for j in range(0, 8, 2)],
                "heart",
            )
    for i in range(-2, 3):
        block(0, i * 0.105, 0.963, 2 * sqrt(0.28**2 - (i * 0.105) ** 2), 0.099, 0.012, "cedar", t=rnd(0.8, 1))


def crate():
    block(0, 0, 0.4, 0.77, 0.77, 0.77, "oak")
    if far:
        return
    for i in range(4):
        with at(angle=i * pi / 2):
            for z in (0.075, 0.725):
                block(0, -0.4, z, 0.83, 0.086, 0.13, "cedar")
            if not far:
                block(-0.34, -0.396, 0.4, 0.11, 0.08, 0.57, "heart")
                beam((-0.32, -0.41, 0.12), (0.32, -0.41, 0.68), 0.08, "cedar", 0.115)
    for i in range(5):
        block(i * 0.152 - 0.304, 0, 0.8, 0.143, 0.77, 0.04, "cedar", t=rnd(0.7, 1))


def table(w=1.9, d=0.86, h=0.85):
    for s in sides:
        for j in sides:
            beam((s * w * 0.41, j * d * 0.36, 0), (s * w * 0.36, j * d * 0.32, h), 0.106, "heart")
        block(s * w * 0.37, 0, h * 0.3, 0.1, d * 0.84, 0.11, "oak")
    block(0, 0, h * 0.3, w * 0.84, 0.1, 0.1, "heart")
    for i in range(4):
        block(0, d * (i - 1.5) / 4, h - 0.06, w, d * 0.243, 0.12, "cedar", 0.021, rnd(0.8, 1.1))


def hammer():
    beam((-0.37, 0, 0.05), (0.26, 0, 0.09), 0.075, "cedar", n=7)
    block(0.21, 0, 0.1, 0.17, 0.39, 0.19, "steel", 0.04)
    block(0.21, 0, 0.1, 0.19, 0.15, 0.21, "iron", 0.025)


def anvil():
    lathe(0, 0, [(0, 0.43), (0.16, 0.38), (0.57, 0.32), (0.61, 0.33)], "heart", 9)
    hoop(0, 0, 0.43, 0.36, 0.042, 0.08, "iron", 9)
    poly(
        [
            (-0.36, 0.59),
            (0.36, 0.59),
            (0.18, 0.78),
            (0.19, 0.86),
            (0.46, 0.95),
            (0.46, 1.09),
            (-0.44, 1.09),
            (-0.39, 0.94),
            (-0.17, 0.86),
            (-0.17, 0.77),
        ],
        0,
        0.35,
        "iron",
    )
    beam((-0.43, 0, 1), (-0.89, 0, 1.045), 0.23, "steel", n=8, end=0.08)
    block(0, 0, 1.09, 0.95, 0.38, 0.048, "steel", 0.016)
    with at(0.06, 0, 1.12, -0.45, 0.83):
        hammer()


def bottle(x, y, z, c="patina"):
    lathe(x, y, [(z, 0.085), (z + 0.23, 0.09), (z + 0.29, 0.044), (z + 0.38, 0.038), (z + 0.4, 0.053)], c, 7)
    lathe(x, y, [(z + 0.4, 0.039), (z + 0.45, 0.037)], "sand", 7)


def bloom(x, y, z, r=0.48):
    if far:
        return
    for i in range(6):
        with at(x, y, z, i * 2.4):
            h = r * rnd(0.5, 1.25)
            beam(
                (0, 0, 0),
                (rnd(0.18, 0.76) * r, 0, h),
                r * 0.27,
                pick(["herb", "leaf", "pine"]),
                0.05,
                end=0.04,
            )
            if i % 3 == 0:
                beam(
                    (0.24 * r, 0, h * 0.75),
                    (0.24 * r, 0, h * 1.1),
                    r * 0.29,
                    pick(["rose", "butter", "chalk"]),
                    n=5,
                    end=0.62,
                )


def fish():
    poly(
        [
            (-0.57, 0.24),
            (-0.31, 0.08),
            (-0.05, 0.21),
            (0.26, 0.17),
            (0.54, 0.01),
            (0.32, -0.13),
            (-0.05, -0.18),
            (-0.31, -0.05),
            (-0.55, -0.19),
        ],
        0,
        0.13,
        "sky",
    )
    poly([(-0.28, -0.04), (0.47, -0.01), (0.24, -0.14), (-0.06, -0.18)], -0.071, 0.018, "silver")
    beam((0.29, -0.06, 0.052), (0.29, -0.095, 0.052), 0.085, "ink", n=7)


def crest(kind):
    # Enamel trade pictograms. Origin at the centre of the plaque.
    if kind == "fishery":
        fish()
    elif kind == "tavern":
        block(0.27, 0, 0, 0.33, 0.09, 0.45, "gilt", 0.04)
        block(0.27, -0.05, 0, 0.2, 0.08, 0.29, "heart")
        block(-0.09, -0.08, -0.03, 0.52, 0.09, 0.66, "gold", 0.04)
        for x in [-0.25, -0.1, 0.05]:
            block(x, -0.13, -0.03, 0.03, 0.04, 0.49, "brass")
        for i in range(4):
            gem(i * 0.13 - 0.29, -0.12, 0.29, 0.126, "chalk")
    elif kind == "forge":
        poly(
            [
                (-0.55, 0.24),
                (0.51, 0.24),
                (0.51, 0.06),
                (0.19, 0.02),
                (0.09, -0.12),
                (0.34, -0.29),
                (-0.34, -0.29),
                (-0.13, -0.1),
                (-0.26, 0.04),
            ],
            0,
            0.08,
            "silver",
        )
    elif kind == "warehouse":
        for x, z in [(-0.2, -0.18), (0.2, -0.18), (0, 0.21)]:
            block(x, 0, z, 0.34, 0.08, 0.32, "gilt")
            beam((x - 0.14, -0.06, z - 0.12), (x + 0.14, -0.06, z + 0.12), 0.04, "heart")
    elif kind == "workshop":
        for i in range(8):
            a = tau * i / 8
            beam((cos(a) * 0.16, 0, sin(a) * 0.16), (cos(a) * 0.43, 0, sin(a) * 0.43), 0.12, "gilt")
        beam((0, 0.04, 0), (0, -0.07, 0), 0.62, "gilt", n=12)
        beam((0, -0.07, 0), (0, -0.09, 0), 0.26, "ink", n=12)
    else:
        for s in sides:
            beam((s * 0.32, 0, -0.33), (-s * 0.33, 0, 0.38), 0.084, "silver")
            beam((s * 0.05, -0.05, -0.26), (s * 0.34, -0.05, -0.015), 0.062, "gilt")
        poly([(-0.23, 0.23), (0.23, 0.23), (0.19, -0.08), (0, -0.28), (-0.19, -0.08)], -0.1, 0.09, "gilt")
        poly(
            [(-0.16, 0.17), (0.16, 0.17), (0.12, -0.045), (0, -0.185), (-0.12, -0.045)], -0.16, 0.04, "patina"
        )


def sign(kind):
    beam((0, 0.77, 0.91), (0, -0.12, 0.91), 0.106, "heart")
    block(0, 0, 0.87, 1.58, 0.16, 0.12, "oak")
    for s in sides:
        beam((s * 0.39, 0, 0.9), (s * 0.39, 0, 0.34), 0.04, "iron")
    for r, y, c in [(1, 0, "brass"), (0.9, -0.041, "ink")]:
        poly(
            [(cos(tau * i / 8 + pi / 8) * 0.78 * r, sin(tau * i / 8 + pi / 8) * 0.57 * r) for i in range(8)],
            y,
            0.12,
            c,
        )
    if not far:
        with at(0, -0.117, 0):
            crest(kind)


def roof(w, d, h, rise, c, trim="cedar"):
    # Bell-cast eaves. Individual courses overlap in elevation and flare at the hem.
    span = w / 2 + 0.55
    depth = d + 0.98
    rows = max(4, round(span * 1.85))

    def slope(q):
        return h + rise * (1 - q) - 0.17 * rise * sin(q * pi)

    for s in sides:
        for i in range(rows):
            a, b = i / rows, (i + 1) / rows
            x, X = s * span * a, s * span * b
            z, Z = slope(a), slope(b)
            beam((x, 0, z - 0.08), (X, 0, Z - 0.08), depth, "heart" if not far else c, 0.19)
            if not far:
                cols = round(depth / 0.57)
                step = depth / cols
                bounds = (
                    [-depth / 2]
                    + [-depth / 2 + step * (k + 0.5 * (i % 2)) for k in range(1 - i % 2, cols)]
                    + [depth / 2]
                )
                for l, u in zip(bounds, bounds[1:]):
                    y = (l + u) / 2
                    # A narrow dark lip casts a contact shadow onto the row below.
                    beam(
                        (x, y, z + 0.024),
                        (X + s * 0.044, y, Z + 0.074 + rnd(-0.019, 0.019)),
                        u - l - 0.009,
                        c,
                        0.103,
                        rnd(0.68, 1.22),
                    )
            for j in sides:
                y = j * (depth / 2 + 0.012)
                beam((x, y, z - 0.042), (X, y, Z - 0.042), 0.23, "dark", 0.33)
                beam((x, y + j * 0.121, z + 0.02), (X, y + j * 0.121, Z + 0.02), 0.045, trim, 0.107)
        block(s * span, 0, h - 0.155, 0.24, depth + 0.32, 0.29, "heart", 0.045)
        for j in sides:
            block(s * span, j * (depth / 2 + 0.175), h - 0.14, 0.19, 0.047, 0.19, "gilt")
        for i in range(round(d / 1.2) + 1):
            y = d * (i / round(d / 1.2) - 0.5)
            beam((s * (span - 0.6), y, h - 0.77), (s * span, y, h - 0.15), 0.15, "oak")
    beam((0, -depth / 2 - 0.2, h + rise + 0.07), (0, depth / 2 + 0.2, h + rise + 0.07), 0.35, trim, n=8)
    for s in sides:
        y = s * (depth / 2 + 0.17)
        lathe(0, y, [(h + rise, 0.18), (h + rise + 0.31, 0.135), (h + rise + 0.65, 0.018)], "brass", 7)


def window(x, y, z, shutters=True):
    if far:
        block(x, y, z, 1.09, 0.14, 1.34, "heart")
        block(x, y - 0.08, z, 0.84, 0.05, 1.11, "glass")
        return
    with at(x, y, z):
        block(0, 0, 0, 1.09, 0.12, 1.34, "dark")
        block(0, -0.073, 0.02, 0.86, 0.05, 1.11, "glass")
        for a in [-0.45, 0, 0.45]:
            block(a, -0.12, 0, 0.066, 0.095, 1.25, "heart")
        for a in [-0.18, 0.21, 0.6]:
            block(0, -0.124, a, 0.93, 0.09, 0.054, "heart")
        block(0, -0.096, -0.67, 1.41, 0.39, 0.135, "cedar", 0.031)
        block(0, -0.06, 0.72, 1.28, 0.23, 0.125, "heart")
        if far or not shutters:
            return
        for s in sides:
            with at(s * 0.56, -0.03, 0, -s * 0.22):
                for i in range(3):
                    block(s * (0.07 + 0.135 * i), 0, 0, 0.128, 0.1, 1.17, "patina", t=rnd(0.67, 1.1))
                for a in sides:
                    block(s * 0.21, -0.08, 0.38 * a, 0.45, 0.07, 0.078, "lake")
                beam((s * 0.04, -0.09, -0.4), (s * 0.4, -0.09, 0.38), 0.061, "lake")
        block(0, -0.23, -0.83, 1.13, 0.33, 0.27, "heart", 0.024)
        for a in [-0.39, -0.13, 0.13, 0.39]:
            bloom(a, -0.31, -0.71, 0.36)


def door(w=1.54):
    r = w / 2
    z = 1.86
    block(0, 0, 1.11, w + 0.05, 0.19, 1.98, "dark")
    if far:
        block(0, -0.136, 1.19, w, 0.08, 2.2, "oak")
        return
    for i in range(10):
        x = (i - 4.5) * w / 10
        top = z + 0.57 * sqrt(1 - (x / r) ** 2)
        block(x, -0.109, (top + 0.16) / 2, w * 0.096, 0.096, top - 0.16, "oak", t=rnd(0.75, 1.15))
    arch(0, -0.08, z, r, 0.22, 0.43, "salt", 9, 0.57)
    for s in sides:
        block(s * (r + 0.107), 0, 1, 0.21, 0.37, 1.77, "heart")
        for k in [0.32, 1.73]:
            block(s * (r + 0.116), -0.036, k, 0.31, 0.47, 0.18, "salt", 0.035)
        for k in [0.55, 1.5]:
            block(s * r * 0.63, -0.18, k, r * 0.74, 0.056, 0.104, "iron")
            if not far:
                for f in [0.38, 0.83]:
                    gem(s * r * f, -0.22, k, 0.044, "gilt")
        gem(s * 0.137, -0.23, 1.06, 0.081, "gilt")
    block(0, -0.49, 0.109, w + 0.92, 1.23, 0.21, "ash", 0.062)
    block(0, -0.92, 0.047, w + 1.28, 0.91, 0.094, "rock", 0.04)


def chimney(height):
    block(0, 0, height / 2, 0.93, 0.87, height, "ash")
    for i in range(round(height / 0.39)):
        z = 0.21 + i * 0.39
        if far:
            continue
        for s in sides:
            block(s * 0.234, 0, z, 0.457, 0.9, 0.38, pick(["salt", "rock", "ash"]), 0.044, rnd(0.7, 1))
    for z, w in [(height - 0.38, 1.04), (height - 0.09, 1.19)]:
        block(0, 0, z, w, w, 0.195, "coal", 0.035)
    for s in sides:
        lathe(
            s * 0.23,
            0,
            [(height, 0.19), (height + 0.34, 0.17), (height + 0.4, 0.21), (height + 0.5, 0.21)],
            "tile",
            8,
        )
        lathe(s * 0.23, 0, [(height + 0.501, 0.153), (height + 0.51, 0.153)], "ink", 8)


def banner(x, y, z, c="wine", length=2.2):
    with at(x, y, z):
        block(0, 0, 0, 1.29, 0.11, 0.1, "brass")
        for w, a, k in [(0.51, -0.01, "gilt"), (0.446, -0.041, c)]:
            poly([(-w, 0), (w, 0), (w, -length + 0.35), (0, -length), (-w, -length + 0.35)], a, 0.051, k)
        with at(0, -0.09, -0.82, scale=0.84):
            crest("guild")


def room(kind, w, d):
    # The fitted room stays on the ground floor, below the roof cut.
    for i in range(1, 4):
        length, depth = (w, d) if i % 2 == 0 else (d, w)
        with at(angle=i * pi / 2):
            with at(0, -depth / 2 + 0.19):
                block(0, 0, 0.37, length - 0.32, 0.13, 0.36, "oak")
                block(0, 0, 3.33, length - 0.32, 0.18, 0.24, "heart")
                for x in (-length / 2 + 0.23, 0, length / 2 - 0.23):
                    block(x, 0, 1.78, 0.145, 0.16, 3.1, "oak")
                if i != 2:
                    with at(0, 0.06, 1.96, pi, 0.91):
                        window(0, 0, 0, False)
                else:
                    with at(-0.88, 0.08, 3, pi, 0.89):
                        banner(0, 0, 0, "wine", 1.81)
    for i in range(14):
        block(w * (i - 6.5) / 14, 0, 0.132, w / 14 - 0.009, d - 0.32, 0.072, "cedar", t=rnd(0.65, 1))
    block(0, 0, 0.178, 2.36, 3.21, 0.018, "wine")
    for s in sides:
        block(s * 1.07, 0, 0.191, 0.05, 3.15, 0.012, "gilt")
        block(0, s * 1.49, 0.191, 2.21, 0.05, 0.012, "gilt")
    with at(-w / 2 + 0.67, d / 2 - 0.54, 0.17):
        for z in [0.17, 0.78, 1.38, 1.98]:
            block(0.79, 0, z, 2.08, 0.49, 0.077, "oak")
            if z < 1.9:
                for i in range(6):
                    bottle(i * 0.297, 0, z + 0.04, pick(["wine", "patina", "leaf", "brass"]))
        for s in sides:
            block(0.79 + s * 0.98, 0, 1.02, 0.11, 0.46, 2.04, "heart")
    if kind in ("cottage", "townhouse"):
        with at(w / 2 - 1.24, d / 2 - 1.73, 0.17):
            block(0, 0, 0.29, 1.68, 2.52, 0.52, "heart", 0.08)
            block(0, 0, 0.59, 1.59, 2.42, 0.26, "flax", 0.126)
            block(0, -0.36, 0.72, 1.63, 1.73, 0.15, "patina", 0.069)
            block(0, 0.82, 0.79, 1.18, 0.6, 0.23, "chalk", 0.1)
            block(0, 1.22, 0.64, 1.71, 0.14, 1.14, "oak", 0.05)
    elif kind == "warehouse":
        for i in range(3):
            for j in range(3 - i):
                with at(w * 0.32 - i * 0.9, d * 0.34, 0.17 + j * 0.84):
                    crate()
    else:
        with at(w * 0.24, d * 0.2, 0.17):
            table(w * 0.39, 1, 1.01)
            for x in [-0.7, -0.4, 0.59]:
                bottle(x, 0, 1.01)
            if kind in ("forge", "workshop"):
                with at(0, -0.13, 1.01):
                    hammer()
    with at(0, -0.32, 0.2):
        table()
        for s in sides:
            with at(0, s * 0.82):
                table(1.66, 0.41, 0.46)
        for i in range(2):
            bottle(-0.39 + i * 0.29, 0, 0.85)
        block(0.46, 0, 0.87, 0.63, 0.45, 0.03, "flax")
        with at(-0.74, 0.17, 0.86, 0.07, 0.66):
            lamp(0, 0, 0.36)
    with at(-w * 0.35, -0.75, 0.17):
        barrel()


def gable(w, d, h, rise, c):
    for s in sides:
        with at(0, s * (d / 2), 0, pi if s == 1 else 0):
            # Follow the curved underside of the roof.
            for j in sides:
                for i in range(4):
                    a, b = i / 4, (i + 1) / 4
                    poly(
                        [
                            (a * j * w / 2, h - 0.17),
                            (b * j * w / 2, h - 0.17),
                            (b * j * w / 2, h + rise * (1 - b - 0.17 * sin(pi * b))),
                            (a * j * w / 2, h + rise * (1 - a - 0.17 * sin(pi * a))),
                        ],
                        0,
                        0.23,
                        "lime",
                    )
                beam((0, -0.15, h + 0.12), (j * w * 0.27, -0.15, h + rise * 0.34), 0.16, "heart")
                block(j * w * 0.226, -0.15, h + rise * 0.186, 0.152, 0.18, rise * 0.39, "oak")
            block(0, -0.145, h + rise * 0.47, 0.22, 0.21, rise * 0.95, "heart")
            block(0, -0.158, h + 0.02, w + 0.31, 0.21, 0.25, "heart")
            beam((0, -0.21, h + rise * 0.39), (0, -0.33, h + rise * 0.39), 1.02, "dark", n=12)
            beam((0, -0.33, h + rise * 0.39), (0, -0.36, h + rise * 0.39), 0.78, "glass", n=12)
            for j in sides:
                beam(
                    (-0.31, -0.386, h + rise * 0.39 + j * 0.31),
                    (0.31, -0.386, h + rise * 0.39 - j * 0.31),
                    0.076,
                    "oak",
                )
    roof(w, d, h, rise, c)


def awning(w, d, h, c, posts=True):
    n = max(5, round(w / 0.51))
    for i in range(n):
        x = w * ((i + 0.5) / n - 0.5)
        k = c if i % 2 == 0 else "flax"
        for j in range(4):

            def pt(f):
                return (x, -f * d, h - 0.7 * f - 0.21 * sin(f * pi))

            beam(pt(j / 4), pt((j + 1) / 4), w / n + 0.002, k, 0.054)
        q = w / n / 2
        poly(
            [
                (x - q, h - 0.7),
                (x + q, h - 0.7),
                (x + q * 0.93, h - 0.9),
                (x, h - 1.025),
                (x - q * 0.93, h - 0.9),
            ],
            -d,
            0.059,
            k,
        )
    block(0, -d + 0.052, h - 0.78, w + 0.3, 0.12, 0.138, "heart")
    if posts:
        for s in sides:
            x = s * (w * 0.5 - 0.085)
            block(x, -d + 0.08, (h - 0.71) / 2, 0.146, 0.15, h - 0.71, "oak")
            beam((x, -d + 0.08, h - 1.38), (x - s * 0.62, -d + 0.08, h - 0.8), 0.099, "heart")
            block(x, -d + 0.08, 0.27, 0.24, 0.24, 0.54, "ash", 0.033)


def furnace():
    for s in sides:
        block(s * 0.89, 0, 0.85, 0.46, 1.42, 1.7, "ash", 0.08)
    block(0, 0, 0.38, 2.32, 1.67, 0.76, "coal", 0.1)
    block(0, -0.23, 0.76, 2.33, 1.91, 0.17, "ash", 0.04)
    block(0, -0.13, 1.38, 1.45, 0.26, 1.26, "ink")
    arch(0, -0.58, 1.53, 0.69, 0.35, 0.76, "rock", 9)
    poly([(-1.16, 1.94), (1.16, 1.94), (0.54, 3.36), (-0.54, 3.36)], 0, 1.31, "coal")
    block(0, 0, 2.41, 1.89, 1.42, 0.15, "iron")
    for i in range(18):
        x, y = rnd(-0.59, 0.59), rnd(-0.96, -0.35)
        beam(
            (x, y, 0.82),
            (x + rnd(-0.15, 0.15), y, 0.97 + rnd(0.13, 0.73)),
            0.24,
            pick(["glass", "fire"]),
            n=5,
            end=0.06,
        )


def wheel(r=1):
    for i in range(12):
        a, b = i * pi / 6, (i + 1) * pi / 6
        beam((r * cos(a), 0, r * sin(a)), (r * cos(b), 0, r * sin(b)), 0.145, "cedar")
        beam((0, 0, 0), (r * cos(a), 0, r * sin(a)), 0.075, "heart")
        block(r * cos(a), 0, r * sin(a), 0.16, 0.57, 0.15, "oak")
    beam((0, -0.44, 0), (0, 0.49, 0), 0.32, "iron", n=10)


def shop(kind, w, d, levels, rise, c):
    H = 3.44
    h = H + (levels - 1) * 2.63
    block(0, 0, 0.074, w + 0.28, d + 0.28, 0.148, "ash", 0.046)
    if not far:
        with at(part="Inside"):
            room(kind, w, d)
    for i in range(4):
        length, depth = (w, d) if i % 2 == 0 else (d, w)
        with at(angle=i * pi / 2):
            with at(0, -depth / 2, part="Front" if i == 0 else "Body"):
                for floor in range(levels):
                    with at(z=H * floor, part="Roof" if floor else None):
                        a = H if not floor else 2.63
                        opening = (
                            (2.38 if kind in ("warehouse", "guild") else 1.54) if i == 0 and floor == 0 else 0
                        )
                        for s in sides:
                            block(
                                s * (length + opening) * 0.25,
                                0,
                                a / 2,
                                (length - opening) * 0.5,
                                0.24,
                                a,
                                "lime" if not floor else "chalk",
                            )
                        if opening:
                            block(0, 0, (a + 1.93) / 2, opening, 0.24, a - 1.93, "lime")
                            door(opening)
                            lamp(-opening / 2 - 0.54, -0.36, 2.22)
                            block(-opening / 2 - 0.54, -0.17, 2.72, 0.1, 0.6, 0.12, "heart")
                        block(0, -0.094, a - 0.153 - i * 0.003, length + 0.25, 0.32, 0.28, "heart")
                        block(0, -0.158, a - 0.32, length + 0.19, 0.19, 0.088, "cedar")
                        if floor:
                            block(0, -0.16, 0.13, length + 0.39, 0.28, 0.22, "oak")
                        for s in sides:
                            x = s * (length / 2 - 0.086)
                            block(x, -0.127, a * 0.5, 0.253, 0.29, a, "heart")
                            beam((x, -0.16, a - 1.16), (x - s * 0.93, -0.16, a - 0.22), 0.187, "oak")
                            if not floor:
                                block(x, -0.097, 0.5, 0.44, 0.46, 1, "ash", 0.047)
                            if length > 5.4:
                                block(s * length * 0.187, -0.128, a / 2, 0.145, 0.176, a, "heart")
                        if not floor and not far:
                            n = round(length / 0.79)
                            for j in range(n):
                                x = length * ((j + 0.5) / n - 0.5)
                                if opening and abs(x) < opening / 2 + 0.32:
                                    continue
                                block(
                                    x,
                                    -0.098,
                                    0.395,
                                    length / n - 0.009,
                                    0.311,
                                    0.546,
                                    "rock",
                                    0.047,
                                    rnd(0.75, 1.18),
                                )
                        if (i == 0 or i == 2 or depth > 4) and not (
                            i == 1 and kind in ("warehouse", "forge", "workshop")
                        ):
                            for s in sides:
                                window(s * length * 0.319, -0.176, 1.71 if not floor else 1.32, length > 6.3)
                        if not opening and length > 5.7 and not (i == 1 and kind == "warehouse"):
                            if floor and i == 0 and kind == "guild":
                                banner(0, -0.36, 2.38, "lake", 2.07)
                            else:
                                window(0, -0.157, a * 0.51, False)
    with at(part="Roof"):
        gable(w, d, h, rise, c)
        if kind == "guild":
            with at(w * 0.477, -d * 0.28, h - 2.61):
                lathe(0, 0, [(0, 0.48), (0.68, 1.04), (5.39, 1.04)], "lime", 10)
                for z in [0.68, 1.02, 3.1, 5.21]:
                    lathe(0, 0, [(z, 1.107), (z + 0.135, 1.107)], "heart", 10)
                for i in range(5):
                    with at(angle=i * tau / 5):
                        with at(0, -1, 4.19, scale=0.61):
                            window(0, 0, 0, False)
                        block(0, -1.01, 2.09, 0.13, 0.12, 1.86, "heart")
                spire(5.48, 1.43, 3.13, "slate")
        if kind == "townhouse":
            with at(-w * 0.439, d * 0.21, h - 2.28):
                lathe(0, 0, [(0, 0.23), (0.58, 1.16), (3.48, 1.16)], "clay", 8)
                for z in [0.65, 3.38]:
                    lathe(0, 0, [(z, 1.24), (z + 0.14, 1.24)], "heart", 8)
                for i in range(4):
                    with at(angle=(i + 0.25) * pi / 2):
                        with at(0, -1.11, 2.17, scale=0.78):
                            window(0, 0, 0, False)
                spire(3.53, 1.38, 2.07, "patina")
        if kind in ("townhouse", "tavern"):
            for j in sides:
                with at(w * 0.351, j * d * 0.249, h + 0.43, pi / 2, 0.68):
                    block(0, 0.54, 0.62, 2.06, 1.71, 1.35, "lime")
                    poly([(-1.06, 1.24), (1.06, 1.24), (0, 2.68)], 0.52, 1.65, "chalk")
                    window(0, -0.38, 0.8, False)
                    roof(2.09, 2.34, 1.37, 1.59, c)
        if kind == "warehouse":
            with at(0, -d * 0.5 - 0.47, h + 1.06):
                beam((0, 0, 0), (0, -0.08, 0), 1.34, "oak", n=10)
                beam((0, -0.07, 0), (0, -0.16, 0), 0.72, "iron", n=10)
            beam((0, -d * 0.5 + 1, h + 1.06), (0, -d * 0.5 - 2.94, h + 1.06), 0.26, "heart")
            beam((0, -d * 0.5, h - 0.65), (0, -d * 0.5 - 2.05, h + 1.06), 0.18, "oak")
            beam((0, -d * 0.5 - 2.71, 1.84), (0, -d * 0.5 - 2.71, h + 1.08), 0.046, "sand")
            with at(0, -d * 0.5 - 2.71, 1):
                crate()
            for s in sides:
                beam((0, -d * 0.5 - 2.71, 1.96), (s * 0.34, -d * 0.5 - 2.71, 1.68), 0.05, "sand")
        with at(-w * 0.29, d * (-0.29 if kind == "townhouse" else 0.23)):
            chimney(h + rise * 0.86)
        if kind in ("guild", "townhouse", "tavern"):
            with at(0, -d / 2 - 0.81, H - 0.14):
                block(0, 0, 0, w * 0.69, 1.61, 0.22, "oak", 0.032)
                for j in range(13):
                    block((j - 6) * w * 0.054, -0.74, 0.49, 0.093, 0.095, 1.03, "heart")
                block(0, -0.74, 1.02, w * 0.69, 0.15, 0.133, "cedar")
                for s in sides:
                    block(s * w * 0.323, 0, 1.01, 0.14, 1.5, 0.14, "cedar")
                    beam((s * w * 0.29, 0.72, -1), (s * w * 0.29, -0.73, -0.073), 0.17, "heart")
                    if kind == "guild":
                        banner(s * w * 0.225, -1.18, 1.05, "lake", 2.03)
    with at(0, -d / 2, part="Front"):
        if kind not in ("cottage", "townhouse"):
            with at(w * 0.34, -0.95, 2.12, scale=0.96):
                sign(kind)
        if kind in ("fishery", "tavern"):
            awning(
                w * 0.65,
                2.23,
                3.26,
                "wine" if kind == "tavern" else ("lake" if kind == "fishery" else "gold"),
            )
        if kind == "guild":
            for s in sides:
                x = s * 1.91
                lathe(x, -1.56, [(0, 0.36), (0.4, 0.33), (0.53, 0.23), (2.82, 0.19), (3.11, 0.34)], "salt", 8)
                block(x, -1.56, 2.66, 0.51, 0.51, 0.14, "brass")
        if kind == "cottage":
            with at(0, -0.74, 2.72, scale=0.73):
                poly([(-1.51, 0), (1.51, 0), (0, 1.02)], 0, 2.08, "oak")
                roof(3, 1.88, 0, 1, "tile")
            for s in sides:
                beam((s * 1.14, -0.14, 1.98), (s * 1.14, -1.43, 2.64), 0.13, "heart")
        for j in range(0 if kind == "fishery" else 3):
            with at(-w * 0.42 + j * 0.67, -0.81 - rnd(0, 0.5), angle=rnd(-0.4, 0.4), scale=rnd(0.71, 0.97)):
                if j == 1:
                    crate()
                else:
                    barrel()
        if kind == "fishery":
            with at(w * 0.374, -1.26):
                barrel()
                for j in range(9):
                    a, b = pi * j / 9, pi * (j + 1) / 9
                    beam(
                        (0.46 * cos(a), -0.46, 0.72 + 0.46 * sin(a)),
                        (0.46 * cos(b), -0.46, 0.72 + 0.46 * sin(b)),
                        0.12,
                        "flax" if j % 3 else "wine",
                        n=6,
                    )
                    beam(
                        (0.46 * cos(a), -0.46, 0.72 - 0.46 * sin(a)),
                        (0.46 * cos(b), -0.46, 0.72 - 0.46 * sin(b)),
                        0.12,
                        "flax" if j % 3 else "wine",
                        n=6,
                    )
            with at(-1.88, -1.91):
                table(2.24)
                for j in range(4):
                    with at(-0.82 + 0.54 * j, 0, 0.99, pi / 2, 0.69):
                        fish()
                for j in range(3):
                    beam(
                        (-1.36 + j * 0.13, 0, 0),
                        (-1.78 + j * 0.35, 0, 3.44 + j * 0.25),
                        0.054,
                        "cedar",
                        end=0.29,
                    )
        for s in sides:
            bloom(s * w * 0.48, -0.6, 0, 0.81)
    if kind in ("forge", "workshop", "warehouse"):
        with at(w / 2 + 1.75, -0.49):
            with at(part="Roof"):
                beam((-1.97, 0, 4.54), (2, 0, 3.21), d + 0.65, "heart" if not far else c, 0.21)
                if not far:
                    step = (d + 0.65) / round((d + 0.65) / 0.73)
                    for row in range(6):
                        x = -1.97 + row * 0.663
                        for col in range(round((d + 0.65) / 0.73)):
                            y = step * (col + 0.5) - (d + 0.65) / 2
                            beam(
                                (x, y, 4.674 - 0.222 * row),
                                (x + 0.68, y, 4.504 - 0.222 * row),
                                step - 0.012,
                                c,
                                0.093,
                                rnd(0.7, 1.07),
                            )
                for s in sides:
                    beam(
                        (-1.96, s * (d + 0.67) / 2, 4.52),
                        (2.12, s * (d + 0.67) / 2, 3.17),
                        0.19,
                        "heart",
                        0.31,
                    )
                block(2.02, 0, 3.11, 0.16, d + 0.84, 0.32, "oak")
                for j in range(6):
                    y = (j / 5 - 0.5) * (d + 0.56)
                    beam((-1.97, y, 4.42), (2.16, y, 3.04), 0.15, "heart", 0.21)
                if kind == "forge":
                    with at(-0.39, 0.26, 3.23):
                        chimney(3.41)
            for s in sides:
                block(-1.63, s * d / 2, 2.14, 0.21, 0.21, 4.28, "heart")
                block(1.86, s * d / 2, 1.57, 0.23, 0.24, 3.14, "oak")
                beam((1.86, s * d / 2, 2.17), (0.83, s * d / 2, 3.47), 0.163, "heart")
            if kind == "forge":
                with at(-0.39, 0.26):
                    furnace()
                with at(0.41, 1.69):
                    table(1.59)
                    for i in range(3):
                        with at(0, i * 0.22 - 0.2, 0.85):
                            hammer()
                with at(0.33, -1.86, 0, -0.29):
                    anvil()
            elif kind == "workshop":
                with at(0, -1.28, 1.39):
                    wheel(1.31)
                    beam((0, -0.68, 0), (0, 0.69, 0), 0.19, "iron", n=8)
                    for j in sides:
                        for s in sides:
                            beam((s * 0.54, j * 0.55, -1.36), (0, j * 0.55, 0.03), 0.17, "oak")
                with at(0.13, 0.42):
                    table()
                    with at(0, 0, 0.85):
                        hammer()
            else:
                for i in range(3):
                    for j in range(3 - i):
                        with at(i * 0.86 - 0.93, -1, 0.84 * j):
                            crate()


def flag(x, y, z, c):
    beam((x, y, z), (x, y, z + 1.96), 0.088, "brass", n=7)
    gem(x, y, z + 1.96, 0.109, "gilt")
    for i in range(5):
        a, b = i / 5, (i + 1) / 5

        def p(f, k):
            return (x + 1.98 * f, y + 0.22 * sin(f * tau), z + 1.48 + 0.1 * sin(f * tau) + k * (1 - f) * 0.49)

        face = [p(a, -1), p(b, -1), p(b, 1), p(a, 1)] if b < 1 else [p(a, -1), p(b, 0), p(a, 1)]
        loft([[(x, y + dy, z) for x, y, z in face] for dy in (0.013, -0.013)], c if i != 1 else "gilt")


def spire(z, r, h, c):
    n = 10
    lathe(0, 0, [(z - 0.24, r * 0.92), (z - 0.11, r * 1.1), (z, r * 1.1)], "heart", n)
    for i in range(6):
        q = (1 - i / 6) ** 1.35
        Q = (1 - (i + 1) / 6) ** 1.35
        a = z + i * h / 6
        lathe(
            0,
            0,
            [(a, r * (q + 0.09)), (a + 0.09, r * (q + 0.09)), (a + h / 6, r * (Q + 0.036))],
            c,
            n,
            1 - i * 0.034,
        )
    lathe(0, 0, [(z + h - 0.43, r * 0.17), (z + h + 0.14, 0.056)], "gilt", n)
    flag(0, 0, z + h, "wine")


def turret(h, r, cap=True):
    n = 10
    lathe(0, 0, [(0, r * 1.17), (0.57, r * 1.16), (1, r), (h - 0.68, r), (h, r * 1.22)], "ash", n)
    for z, q in [(0.12, 1.22), (0.87, 1.09), (h * 0.49, 1.07), (h - 0.73, 1.07), (h, 1.26)]:
        lathe(0, 0, [(z, r * q), (z + 0.19, r * q), (z + 0.26, r * (q - 0.06))], "salt", n)
    for j in range(n):
        with at(angle=(j + 0.5) * tau / n):
            with at(angle=pi / 2):
                block(0, -r * 0.964, h * 0.68, 0.34, 0.12, 1.08, "coal")
                block(0, -r * 0.99, h * 0.68, 0.145, 0.1, 0.89, "glass")
                if not far:
                    for i in range(1, int(h / 0.51) - 1):
                        if abs(i * 0.51 - h * 0.68) < 0.73 or rng.random() < 0.36:
                            continue
                        block(
                            rnd(-0.12, 0.12),
                            -r * 0.946,
                            i * 0.51,
                            r * 0.41,
                            0.119,
                            0.38,
                            "rock",
                            0.048,
                            rnd(0.73, 1.22),
                        )
            beam((r, 0, h - 0.88), (r * 1.32, 0, h + 0.14), 0.16, "heart")
            if not cap:
                block(r * 1.079, 0, h + 0.61, 0.51, 0.52, 0.82, "rock", 0.072)
    if cap:
        lathe(0, 0, [(h + 0.2, r * 1.17), (h + 1.66, r * 1.17)], "heart", n)
        for j in range(n):
            with at(angle=j * tau / n):
                block(r * 1.18, 0, h + 0.93, 0.16, 0.16, 1.47, "oak")
                with at(r * 1.124, 0, h + 0.94, pi / 2, 0.61 * r):
                    window(0, 0, 0, False)
        spire(h + 1.67, r * 1.41, r * 2.25, "slate")


def gate():
    for s in sides:
        with at(s * 4.08, 0):
            turret(6.53, 1.62, False)
        block(s * 2.58, 0, 2.01, 0.91, 2.28, 4.02, "rock")
        for i in range(7):
            block(s * 2.49, -1.12, 0.28 + i * 0.551, 0.78, 0.49, 0.548, "salt", 0.041, rnd(0.68, 1.06))
        banner(s * 4.08, -1.81, 5.49, "wine", 3.14)
        lamp(s * 2.57, -1.55, 2.85)
        beam((s * 2.57, -1, 3.35), (s * 2.57, -1.56, 3.35), 0.12, "iron")
    arch(0, 0, 3.77, 2.11, 0.71, 2.65, "salt", 15, 1.68)
    for i in range(14):
        a, b = pi * i / 14, pi * (i + 1) / 14
        poly(
            [
                (2.33 * cos(u), v)
                for u, v in [(a, 3.78 + 1.74 * sin(a)), (b, 3.78 + 1.74 * sin(b)), (b, 6.49), (a, 6.49)]
            ],
            0,
            2.24,
            "ash",
        )
    for i in range(-5, 6):
        x = i * 0.379
        z = 3.77 + 1.68 * sqrt(1 - (x / 2.11) ** 2)
        beam((x, 0, z + 0.22), (x, 0, z - 0.52), 0.135, "iron", end=0.5)
    block(0, 0, 6.43, 6.38, 2.71, 0.33, "rock")
    for i in range(-2, 3):
        block(i * 1.16, -1.09, 6.98, 0.73, 0.54, 0.88, "salt", 0.071)
    for s in sides:
        flag(4.08 * s, 0, 6.66, "wine")
    with at(0, -1.57, 5.99, scale=1.52):
        crest("guild")


def bridge():
    # The abutments stand two metres below the approach plane.
    def deck(f):
        return 1.63 * cos(f * pi / 2)

    for i in range(22):
        a, b = 2 * i / 22 - 1, 2 * (i + 1) / 22 - 1
        x, X = a * 6, b * 6
        z, Z = deck(a), deck(b)

        def under(u):
            return -1.96 + 4.97 * sqrt(max(0.0, 0.57 - u * u))

        poly([(x, under(a) - 0.28), (X, under(b) - 0.28), (X, Z - 0.11), (x, z - 0.11)], 0, 3.52, "ash")
        beam((x, 0, z - 0.106), (X, 0, Z - 0.106), 4.01, "salt", 0.22, rnd(0.76, 1.1))
        for s in sides:
            y = s * 1.81
            beam((x, y, z + 0.32), (X, y, Z + 0.32), 0.34, "rock", 0.65, rnd(0.71, 1.09))
            beam((x, y, z + 0.72), (X, y, Z + 0.72), 0.49, "salt", 0.18)
            if not far:
                for j in range(5):
                    beam(
                        (x + 0.012, (j - 2) * 0.629, z + 0.009),
                        (X - 0.012, (j - 2) * 0.629, Z + 0.009),
                        0.61,
                        "rock",
                        0.043,
                        rnd(0.79, 1.17),
                    )
    for s in sides:
        arch(0, s * 1.65, -2.21, 3.97, 0.56, 0.63, "salt", 23, 3.29)
        for j in sides:
            with at(j * 4.97, s * 1.81, deck(4.97 / 6)):
                block(0, 0, -0.87, 1.03, 0.93, 4.05, "ash", 0.069)
                block(0, 0, 1.13, 1.12, 1.02, 0.26, "salt", 0.04)
                lamp(0, 0, 1.69)
            for i in range(5):
                block(j * 5.32, s * 1.79, -1.82 + i * 0.438, 1.21, 0.37, 0.417, "rock", 0.031)


def ruins():
    for j, (x, y, h) in enumerate(
        [(-3, -1, 4.36), (-3, 2.36, 4.38), (0.13, 2.36, 4.37), (3.26, 2.36, 2.64), (3.26, -1, 1.18)]
    ):
        with at(x, y):
            block(0, 0, 0.23, 1.38, 1.38, 0.46, "ash", 0.09)
            lathe(0, 0, [(0.44, 0.64), (0.61, 0.61), (0.81, 0.45)], "rock", 8)
            for i in range(round((h - 0.8) / 0.45)):
                lathe(
                    rnd(-0.04, 0.04),
                    0,
                    [(0.79 + i * 0.45, 0.403), (1.2 + i * 0.45, 0.397), (1.24 + i * 0.45, 0.36)],
                    "rock",
                    9,
                    rnd(0.66, 1.14),
                )
            block(0, 0, h, 0.99, 0.99, 0.31, "salt", 0.065)
            for i in range(4):
                bloom(rnd(-0.86, 0.86), rnd(-0.76, 0.76), 0, 0.72)
    arch(-1.44, 2.36, 4.47, 1.19, 0.55, 0.78, "salt")
    with at(1.69, 2.36, 0, pi):
        arch(0, 0, 4.47, 1.19, 0.55, 0.78, "rock", 11, until=4)
    with at(-3, 0.68, 0, pi / 2):
        arch(0, 0, 4.47, 1.35, 0.52, 0.77, "rock", 11, until=3)
    for i in range(33):
        x, y = rnd(-3.89, 3.96), rnd(-2.29, 3.41)
        with at(x, y, 0, rnd(-2, 2)):
            gem(0, 0, 0.16, rnd(0.19, 0.57), pick(["rock", "ash", "moss"]), rnd(0.18, 0.41), 5)
    for i in range(6):
        x = -2.94 + 0.11 * i
        for k in range(9 - i):
            gem(x + 0.13 * sin(k), 1.93, 4.91 - 0.26 * k, 0.24, pick(["pine", "moss", "herb"]), 0.29, 5)


def crystal(x, y, z, h):
    beam((x, y, z), (x + x * 0.13, y + 0.04, z + h * 0.72), 0.32 * h, "violet", n=5, end=0.83)
    beam(
        (x + x * 0.13, y + 0.04, z + h * 0.72),
        (x + x * 0.24, y + 0.08, z + h),
        0.27 * h,
        "rune",
        n=5,
        end=0.02,
    )


def abyss_gate():
    for s in sides:
        for i in range(9):
            x = rnd(2.44, 4.59)
            h = (5.14 - x) * rnd(0.89, 2.62)
            beam((x * s, rnd(0.12, 2), 0), ((x - 0.6) * s, 0.86, h), 1.81, "coal", n=6, end=0.31)
        for i in range(7):
            block(2.04 * s, 0, 0.224 + i * 0.453, 1.06, 1.91, 0.448, "ash", 0.077, rnd(0.48, 0.9))
        for i in range(5):
            crystal(s * rnd(2.52, 3.66), rnd(-1.82, -0.94), 0, rnd(0.55, 2.19))
        for i in range(4):
            z = 0.67 + i * 0.66
            poly(
                [(s * 2 - 0.13, z), (s * 2, z + 0.22), (s * 2 + 0.13, z), (s * 2, z - 0.22)],
                -1,
                0.066,
                "rune",
            )
    for i in range(6):
        block(0, -2.92 + i * 0.499, 0.078 * (i + 1), 4.2 - i * 0.153, 0.51, 0.156 * (i + 1), "ash", 0.04)
    arch(0, 0, 3.14, 1.49, 0.97, 1.96, "coal", 13, 2.66)
    arch(0, -1, 3.14, 1.66, 0.104, 0.16, "rune", 17, 2.84)
    poly(
        [(-1.71, 0), (1.71, 0)]
        + [(1.73 * cos(i * pi / 16), 3.23 + 2.84 * sin(i * pi / 16)) for i in range(17)],
        0.84,
        0.41,
        "ink",
    )
    for i in range(11):
        gem(rnd(-1.39, 1.39), rnd(-0.78, 0.39), rnd(0.9, 4.14), 0.042, "rune", 0.073, 4)
    with at(0, -1.26, 6.06):
        for q, k, y in [(1, "brass", 0), (0.74, "violet", -0.11), (0.41, "rune", -0.18)]:
            poly([(-q * 0.66, 0), (0, q * 1.12), (q * 0.66, 0), (0, -q * 1.12)], y, 0.21, k)
    for i in range(6):
        gem(rnd(-1.57, 1.57), 1, 4.77, rnd(0.78, 1.21), "coal", rnd(1.14, 2.04))


def stall(c="wine"):
    with at(0, 1.3):
        awning(3.78, 2.64, 3.11, c)
    for s in sides:
        block(s * 1.74, 1.19, 1.55, 0.162, 0.17, 3.1, "heart")
        beam((s * 1.74, 1.21, 3.08), (s * 1.74, -1.24, 2.39), 0.11, "oak")
    block(0, 1.19, 3, 3.99, 0.18, 0.15, "heart")
    with at(0, -0.63):
        table(3.64, 1.14, 0.94)
        for i in range(14):
            block((i - 6.5) * 0.25, -0.51, 0.46, 0.246, 0.1, 0.81, "oak", t=rnd(0.67, 1.24))
        for i in range(4):
            x = (i - 1.5) * 0.862
            for s in sides:
                block(x + s * 0.397, 0, 1.06, 0.064, 0.92, 0.26, "cedar")
                block(x, s * 0.43, 1.03, 0.78, 0.073, 0.2, "heart")
            if far:
                block(x, 0, 1.15, 0.71, 0.72, 0.24, "rose" if i % 2 else "gold")
            elif c == "wine":
                for j in range(12):
                    gem(
                        x + (j % 4 - 1.5) * 0.17,
                        (j // 4 - 1) * 0.235,
                        1.14 + rnd(-0.04, 0.09),
                        0.118,
                        ["rose", "herb", "gold", "plum"][i],
                        n=5,
                    )
            else:
                for j in range(3):
                    bottle(x - 0.21 + j * 0.22, -0.22, 1.02, ["patina", "wine", "leaf", "brass"][i])
                with at(x, 0.22, 1.26, scale=0.64):
                    fish()
    lamp(-1.45, 1, 2.41)
    with at(-1.09, 0.65, 0):
        crate()


def fountain():
    # Solid foot below the pavers and a recessed, closed stone bed. Both water
    # disks overlap the inner walls of the lip, including on the reduced LOD.
    n = 16 if far else 24
    lathe(0, 0, [(-0.16, 2.38), (0.1, 2.38), (0.18, 2.26), (0.44, 2.13)], "coal", n)
    lathe(0, 0, [(0.14, 2.29), (0.24, 2.28), (0.54, 2.13), (0.65, 2.15)], "rock", n)
    hoop(0, 0, 0.27, 2.29, 0.13, 0.07, "brass", n)
    hoop(0, 0, 0.53, 2.24, 0.32, 0.31, "salt", n)
    hoop(0, 0, 0.76, 2.26, 0.08, 0.055, "gilt", n)
    lathe(0, 0, [(0.61, 2.01), (0.723, 2.01)], "water", n)
    if not far:
        hoop(0, 0, 0.724, 1.89, 0.04, 0.008, "sky", n)
        hoop(0, 0, 0.724, 0.91, 0.026, 0.008, "sky", n)
    lathe(
        0,
        0,
        [(0.67, 0.78), (0.91, 0.75), (1.12, 0.43), (1.68, 0.34), (1.79, 0.56), (2.08, 1.18), (2.19, 1.21)],
        "salt",
        12,
    )
    hoop(0, 0, 1.09, 0.49, 0.12, 0.1, "brass", 12)
    hoop(0, 0, 2.14, 1.25, 0.18, 0.21, "gilt", 12)
    lathe(0, 0, [(2.18, 1.14), (2.29, 1.14)], "water", 12)
    # A single enamelled lantern in a bronze mount replaces the loose crystal cluster.
    lathe(0, 0, [(2.26, 0.52), (2.42, 0.46), (2.59, 0.31)], "brass", 8)
    lathe(0, 0, [(2.55, 0.29), (2.88, 0.46), (3.19, 0.39), (3.63, 0.13)], "rune", 8)
    lathe(0, 0, [(3.42, 0.31), (3.54, 0.34), (3.72, 0.12), (4.0, 0.035)], "gilt", 8)
    for i in range(8):
        with at(angle=i * pi / 4):
            if i % 2 == 0:
                chain([(0.34, 0, 2.49), (0.49, 0, 2.91), (0.27, 0, 3.52)], 0.068, "gilt")
            if not far:
                points = [
                    (1.02 + 0.59 * sin(j * pi / 12), 0, 2.28 + 1.35 * j / 6 - 2.92 * (j / 6) ** 2)
                    for j in range(7)
                ]
                # Continuous square-section arcs rather than capped segments.
                loft(
                    [
                        [
                            (x + dx, dy, z + dx * (1 - j / 6))
                            for dx, dy in [(0.042, -0.042), (-0.042, -0.042), (-0.042, 0.042), (0.042, 0.042)]
                        ]
                        for j, (x, _, z) in enumerate(points)
                    ],
                    "sky",
                    caps=False,
                )
                hoop(1.61, 0, 0.732, 0.175, 0.037, 0.009, "silver", 8)
                gem(1.61, 0, 0.751, 0.096, "sky", 0.067, 5)
                beam((2.14, 0, 0.455), (2.208, 0, 0.455), 0.172, "gilt", n=6)


extra = {
    "watchtower": lambda: turret(6.66, 1.71),
    "gate": gate,
    "bridge": bridge,
    "ruins": ruins,
    "dungeon": abyss_gate,
    "produce": stall,
    "apothecary": lambda: stall("lake"),
    "fountain": fountain,
}
exec(compile((ROOT / "source/square.py").read_text(), "square.py", "exec"))
exec(compile((ROOT / "source/export.py").read_text(), "export.py", "exec"))
