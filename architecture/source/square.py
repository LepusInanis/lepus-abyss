"""Set dressing in metres. The custom cobbles are a thin, continuous tessellation."""


def plaza():
    block(0, 0, -0.24, 105, 105, 0.27, "leaf")
    for i in range(36):
        inner = 1.68 + i * 0.48
        outer = inner + 0.472
        count = round(tau * inner / 0.76)
        if far:
            count = round(tau * inner / 1.94)
        for j in range(count):
            a = tau * (j + 0.5 * (i % 2)) / count
            b = a + tau / count - 0.007 / inner

            def p(r, u, z=0):
                return (r * cos(u), r * sin(u), z)

            base = [p(inner, a), p(outer, a), p(outer, b), p(inner, b)]
            tint = rnd(0.78, 1.09) * (1 if i < 17 else 0.89)
            col = "ash" if i in (2, 3, 9, 16, 17, 26) else "rock"
            if i in (4, 15):
                col = "sand"
            if i > 19 and rng.random() < 0.62:
                col = "sand"
            if i > 21 and min(abs(cos(a)), abs(sin(a))) > 0.25 and rng.random() < min(1, (i - 21) * 0.32):
                if not far and rng.random() < 0.18:
                    bloom(*base[0], rnd(0.28, 0.78))
                continue
            if far:
                solid(base, [(0, 1, 2, 3)], col, tint)
            else:
                top = [
                    p(inner + 0.025, a + 0.021 / inner, 0.016),
                    p(outer - 0.025, a + 0.021 / inner, 0.016),
                    p(outer - 0.025, b - 0.021 / inner, 0.016),
                    p(inner + 0.025, b - 0.021 / inner, 0.016),
                ]
                solid(
                    base + top,
                    [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)],
                    col,
                    tint,
                )
    lathe(0, 0, [(-0.09, 19), (-0.023, 19)], "leaf", 96)
    for j in range(8):
        with at(angle=j * pi / 4):
            r = 5.97 if j % 2 == 0 else 4.54
            solid(
                [
                    (2.24, 0, 0.022),
                    (3.37, -0.49, 0.022),
                    (r, 0, 0.022),
                    (3.37, 0.49, 0.022),
                    (3.37, 0, 0.039),
                ],
                [(0, 1, 4), (1, 2, 4)],
                "brass",
            )
            solid(
                [
                    (2.24, 0, 0.022),
                    (3.37, -0.49, 0.022),
                    (r, 0, 0.022),
                    (3.37, 0.49, 0.022),
                    (3.37, 0, 0.039),
                ],
                [(2, 3, 4), (3, 0, 4)],
                "salt",
            )


def grove():
    lathe(0, 0, [(-0.12, 0.71), (0.81, 0.42), (2.06, 0.31), (3.63, 0.2), (4.86, 0.07)], "heart", 9)
    for i in range(10):
        with at(angle=i * 2.4):
            beam((0, 0, 0.69), (1.29, 0, 0.018), 0.41, "heart", n=5, end=0.11)
            r, h = rnd(1.01, 1.93), rnd(2.96, 4.61)
            beam((0, 0, h - 1.6), (r * 0.72, 0, h - 0.48), 0.33, "heart", n=6, end=0.57)
            beam((r * 0.71, 0, h - 0.5), (r, 0, h + 0.31), 0.21, "oak", n=5, end=0.33)
            for k in range(2 if far else 5):
                x, y = r + rnd(-0.67, 0.67), rnd(-0.71, 0.71)
                z = h + rnd(-0.39, 0.66)
                gem(
                    x,
                    y,
                    z,
                    rnd(0.62, 1.23),
                    pick(["leaf", "pine", "herb"] if k > 1 else ["leaf", "pine"]),
                    rnd(0.74, 1.16),
                    7,
                )
                if not far:
                    for m in range(5):
                        with at(x, y, z, rnd(-pi, pi)):
                            a = rnd(0.39, 1.02)
                            beam(
                                (0.28, 0, 0.41),
                                (a, 0, rnd(0.61, 1.04)),
                                0.44,
                                pick(["leaf", "herb", "moss"]),
                                0.17,
                                end=0.18,
                            )
            bloom(rnd(0.46, 1.4), 0, 0.01, 0.85)
    for j in range(7):
        gem(rnd(-1, 1), rnd(-0.83, 0.83), rnd(4.54, 5.43), 1.19, pick(["leaf", "herb"]), 1.06, 7)


def bunting():
    for i in range(21):

        def p(f):
            return (10 * f, 0, 4.23 - 1.24 * sin(f * pi))

        a, b = p(i / 21), p((i + 1) / 21)
        beam(a, b, 0.039, "heart")
        if i % 2 == 0:
            poly(
                [(a[0], a[2]), (b[0], b[2]), ((a[0] + b[0]) / 2, (a[2] + b[2]) / 2 - 0.64)],
                0,
                0.024,
                ["wine", "gilt", "patina"][i % 3],
            )
    for x in [0, 10]:
        lathe(x, 0, [(0, 0.179), (0.34, 0.137), (4.31, 0.065)], "oak", 7)
        gem(x, 0, 4.39, 0.114, "gilt")
        lamp(x, 0, 3.87)


extra.update(plaza=plaza, grove=grove, bunting=bunting)
