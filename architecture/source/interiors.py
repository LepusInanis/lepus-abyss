"""C02 floor compiler. Executed by export.py. Drawing uses Blender XY, exported bounds use Godot XZ."""

H = 3.44
homes = {}
modules = {}
# Metres before the preview's uniform scale.
plans = {
    "guild": (8.4, 7.55, ["reception", "archive"], "lake"),
    "tavern": (7.88, 6.22, ["taproom", "lodgings"], "wine"),
    "townhouse": (5.44, 5.75, ["kitchen", "bedroom"], "patina"),
    "warehouse": (7.67, 7.87, ["dispatch", "stores"], "gold"),
    "forge": (5.83, 5.24, ["smithy"], "tile"),
    "fishery": (6.72, 5.16, ["tackle"], "lake"),
    "cottage": (5.9, 5.1, ["hearth"], "herb"),
    "workshop": (5.89, 5.09, ["mechanics"], "patina"),
}


def pack(name, origin, kind, sockets):
    objects = []
    verts, faces = [], []
    for data in pieces.values():
        offset = len(verts)
        verts.extend(data.verts)
        faces.extend(tuple(i + offset for i in f) for f in data.faces)
    bvh = BVHTree.FromPolygons(verts, faces)
    bpy.ops.object.select_all(action="DESELECT")
    for part, data in pieces.items():
        obj = assemble(data, name + "_" + part, bvh)
        objects.append(obj)
        obj.select_set(True)
    path = "rooms/" + name + ".glb"
    bpy.ops.export_scene.gltf(
        filepath=str(ROOT / path),
        use_selection=True,
        export_vertex_color="ACTIVE",
        export_animations=False,
        export_cameras=False,
        export_lights=False,
    )
    group = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(group)
    for ob in objects:
        group.objects.link(ob)
        bpy.context.scene.collection.objects.unlink(ob)
        ob.location = origin
        ob.select_set(False)
    modules[name] = dict(
        path=path,
        kind=kind,
        sockets=sockets,
        triangles={o.name: len(o.data.loop_triangles) for o in objects},
    )


# All fixtures register their horizontal footprint at the same origin as the mesh.
@contextmanager
def fixture(key, x, y, w, d, angle=0, action=None):
    if angle % 2:
        w, d = d, w
    rect = [round(n, 4) for n in (x, -y, w, d)]
    info["solids"].append(dict(id=key, rect=rect))
    if action:
        info["stations"].append(dict(id=key, profession=action, anchor=[x, 1.18, -y], radius=1.85))
    with at(x, y, 0, angle * pi / 2):
        yield


def runner(x, y, w, d, color):
    for k, (border, tone) in enumerate([(0, "dark"), (0.045, color), (0.12, "gilt"), (0.157, color)]):
        block(x, y, 0.008 + k * 0.006, w - 2 * border, d - 2 * border, 0.009, tone)
    for j in (-1, 0, 1):
        with at(x, y + j * d * 0.26, 0.034, pi / 4):
            block(0, 0, 0, 0.34, 0.34, 0.008, "flax")
            block(0, 0, 0.006, 0.25, 0.25, 0.005, "gold" if j == 0 else color)
    with at(part="Detail"):
        for j in range(15):
            for s in sides:
                block(x + (j - 7) * w / 16, y + s * d * 0.5, 0.012, 0.031, 0.11, 0.012, "sand")


def chair(x, y, col, angle=0):
    with at(x, y, angle=angle):
        for s in sides:
            for f in sides:
                beam((s * 0.235, f * 0.22, 0.02), (s * 0.185, f * 0.17, 0.48), 0.066, "heart")
            beam((s * 0.2, 0.19, 0.38), (s * 0.2, 0.27, 1.04), 0.071, "oak")
            gem(s * 0.2, 0.27, 1.05, 0.053, "gilt")
        block(0, 0, 0.46, 0.55, 0.52, 0.1, "cedar", 0.034)
        block(0, 0, 0.53, 0.46, 0.46, 0.09, col, 0.04)
        block(0, 0.24, 0.87, 0.45, 0.065, 0.21, col, 0.023)


def bed(x, y, col, angle=0):
    with at(x, y, angle=angle):
        block(0, 0, 0.28, 1.29, 2.1, 0.32, "heart", 0.055)
        block(0, 0, 0.49, 1.22, 2.07, 0.26, "flax", 0.076)
        block(0, -0.29, 0.61, 1.28, 1.55, 0.17, col, 0.066)
        block(0, 0.67, 0.68, 0.91, 0.49, 0.19, "chalk", 0.09)
        for s in sides:
            block(0, s * 1.06, 0.5, 1.41, 0.09, 0.7 if s == 1 else 0.42, "oak", 0.03)
            block(0, -0.75 + s * 0.072, 0.7, 1.27, 0.06, 0.023, "gilt")
            for f in sides:
                lathe(
                    0.63 * f, s * 1.05, [(0, 0.09), (0.77, 0.08), (0.87, 0.12), (0.96, 0.032)], "cedar", 7
                )


def chest(x, y):
    with at(x, y):
        block(0, 0, 0.33, 1.06, 0.58, 0.57, "oak", 0.052)
        block(0, 0, 0.68, 1.13, 0.61, 0.18, "cedar", 0.06)
        for s in sides:
            block(0.39 * s, 0, 0.44, 0.093, 0.63, 0.68, "iron")
        block(0, -0.332, 0.54, 0.16, 0.05, 0.23, "gilt", 0.02)


def shelf(length, stock, n=4):
    h = n * 0.49 + 0.15
    for side in sides:
        block(side * (length * 0.5 - 0.054), 0, h * 0.5, 0.108, 0.49, h, "heart")
    block(0, 0.217, h * 0.5, length, 0.067, h, "dark")
    for k in range(n + 1):
        z = 0.096 + 0.49 * k
        block(0, 0, z, length + 0.034, 0.55, 0.076, "oak")
        if k == n:
            continue
        if stock == "books":
            count = int((length - 0.24) / 0.134)
            for i in range(count):
                x = (i - (count - 1) * 0.5) * 0.134
                height = rnd(0.26, 0.43)
                block(
                    x,
                    -0.035,
                    z + 0.045 + height / 2,
                    0.123,
                    0.35,
                    height,
                    pick(["wine", "lake", "cedar", "herb", "brass", "patina"]),
                )
                with at(part="Detail"):
                    block(x, -0.214, z + 0.14, 0.103, 0.01, 0.029, "gilt")
        elif stock == "goods":
            for j in range(int(length / 0.63)):
                x = -length / 2 + 0.41 + j * 0.62
                block(x, 0, z + 0.24, 0.56, 0.45, 0.39, "cedar", 0.021, t=rnd(0.6, 1))
                block(x, -0.234, z + 0.22, 0.18, 0.02, 0.14, "flax")
                block(x, -0.25, z + 0.22, 0.06, 0.018, 0.075, "wine")
        else:
            for j in range(int((length - 0.27) / 0.24)):
                bottle(
                    -length / 2 + 0.27 + j * 0.24,
                    -0.052,
                    z + 0.04,
                    pick(["lake", "patina", "wine", "gold"]),
                )


def paper(x, y, z):
    block(x, y, z, 0.69, 0.5, 0.021, "flax")
    for s in sides:
        beam((x + s * 0.33, y - 0.29, z + 0.04), (x + s * 0.33, y + 0.29, z + 0.04), 0.074, "chalk", n=7)
    with at(part="Detail"):
        for i in range(4):
            block(x - 0.03, y + i * 0.064 - 0.095, z + 0.015, 0.32 - i * 0.038, 0.019, 0.007, "heart")
        gem(x + 0.21, y - 0.14, z + 0.019, 0.061, "wine", 0.028)


def counter(w, col):
    block(0, 0, 0.49, w, 0.7, 0.94, "heart")
    for i in range(round(w / 0.35)):
        v = round(w / 0.35)
        block(w * ((i + 0.5) / v - 0.5), -0.364, 0.54, w / v - 0.035, 0.075, 0.79, col, 0.018)
    for z in [0.11, 0.89]:
        block(0, -0.4, z, w + 0.04, 0.06, 0.068, "brass")
    block(0, 0, 1.01, w + 0.14, 0.86, 0.132, "cedar", 0.05)
    for side in sides:
        block(side * (w * 0.5 - 0.055), -0.376, 0.48, 0.123, 0.156, 0.91, "oak")


def board(w):
    block(0, 0, 1.44, w, 0.14, 1.47, "heart")
    for s in sides:
        block(s * w * 0.47, 0, 1.14, 0.105, 0.216, 2.26, "cedar")
        block(0, 0, 1.47 + s * 0.669, w + 0.14, 0.21, 0.12, "brass")
    for i in range(7):
        x = (i % 4 - 1.5) * w * 0.213
        z = 1.74 if i < 4 else 1.2
        block(x, -0.092, z, 0.38, 0.029, rnd(0.4, 0.55), pick(["chalk", "flax", "sand"]))
        gem(x, -0.126, z + 0.14, 0.033, "wine")
        with at(part="Detail"):
            for k in range(3):
                block(x, -0.114, z - 0.06 * k, 0.22 - 0.025 * k, 0.011, 0.02, "oak")


def sack(x, y, z=0):
    lathe(
        x,
        y,
        [
            (z, 0.23),
            (z + 0.16, 0.34),
            (z + 0.46, 0.32),
            (z + 0.68, 0.113),
            (z + 0.73, 0.09),
            (z + 0.85, 0.19),
        ],
        "sand",
        9,
    )
    hoop(x, y, z + 0.69, 0.123, 0.037, 0.062, "heart", 9)


def meal(x, y, z):
    lathe(x, y, [(z, 0.13), (z + 0.04, 0.2), (z + 0.077, 0.195)], "chalk", 10)
    for k in range(3):
        gem(x + 0.064 * (k - 1), y, z + 0.095, 0.071, ["herb", "tile", "butter"][k])
    bottle(x + 0.31, y + 0.16, z, "patina")


def stove():
    with at(0, 0, scale=0.66):
        furnace()
    lathe(0, -0.58, [(0.37, 0.18), (0.52, 0.27), (0.69, 0.21)], "iron", 10)
    hoop(0, -0.58, 0.68, 0.24, 0.045, 0.04, "steel", 10)


def gear(x, y, z, r):
    with at(x, y, z, scale=r):
        beam((0, -0.08, 0), (0, 0.1, 0), 1.62, "brass", n=14)
        for k in range(12):
            a = tau * k / 12
            beam((cos(a) * 0.71, 0, sin(a) * 0.71), (cos(a), 0, sin(a)), 0.203, "gilt")
        for radius, tone, depth in [(1.13, "iron", 0.1), (0.57, "brass", 0.125), (0.22, "silver", 0.15)]:
            beam((0, 0, 0), (0, -depth, 0), radius, tone, n=12)


def furnish(kind):
    if kind == "reception":
        runner(-0.2, -0.59, 1.61, 4.79, "lake")
        with fixture("registry", -0.53, 1.61, 3.12, 0.9, action="registration"):
            counter(3, "patina")
            paper(-0.49, 0, 1.09)
            lathe(0.65, 0, [(1.08, 0.17), (1.12, 0.17), (1.25, 0.115), (1.3, 0.04)], "gilt", 9)
            with at(0, -0.435, 0.52, scale=0.69):
                crest("guild")
            lamp(1.25, 0, 1.46)
        with fixture("orders", -3.72, 0.22, 2.78, 0.37, 1, "orders"):
            board(2.64)
        with fixture("lounge", -2.5, -2.24, 2.16, 1.83):
            table(1.66, 0.76)
            for s in sides:
                chair(0.14, s * 0.69, "lake", pi if s < 0 else 0)
                meal(s * 0.43, 0, 0.85)
        with fixture("standard", 1.74, 2.68, 0.79, 0.87):
            lathe(0, 0, [(0, 0.31), (0.16, 0.35), (0.25, 0.067), (2.88, 0.067)], "brass", 8)
            banner(0, -0.08, 2.69, "lake", 1.43)
        with fixture("records", -1.37, 3.23, 4.63, 0.59):
            shelf(4.52, "books")
    elif kind == "archive":
        runner(-0.91, 0.4, 2.53, 4.8, "plum")
        with fixture("folios", -1.35, 3.26, 4.86, 0.59, action="archive"):
            shelf(4.77, "books")
        with fixture("atlases", -3.67, -0.19, 4.63, 0.6, 1):
            shelf(4.58, "books")
        with fixture("cartography", -0.9, 0.43, 2.64, 1.66, action="maps"):
            table(2.46, 1.22, 0.91)
            chair(0, 0.82, "plum")
            paper(-0.39, -0.1, 0.93)
            with at(0.62, 0, 0.92):
                lathe(0, 0, [(0, 0.24), (0.065, 0.22), (0.21, 0.067)], "gilt", 9)
                gem(0, 0, 0.53, 0.39, "lake", n=11)
                hoop(0, 0, 0.51, 0.411, 0.036, 0.036, "gilt")
                gem(0, 0, 0.94, 0.075, "brass")
            lamp(-0.98, 0.28, 1.26)
        with fixture("seal", 0.74, -2.96, 1.25, 0.7):
            chest(0, 0)
    elif kind == "taproom":
        with fixture("bar", -1.03, 1.09, 3.84, 0.97, action="service"):
            counter(3.65, "wine")
            for i in range(5):
                bottle(i * 0.25 - 1.46, 0, 1.08, pick(["patina", "gold", "wine"]))
            meal(0.76, 0, 1.08)
            with at(0, -0.44, 0.49, scale=0.68):
                crest("tavern")
        with fixture("cellar", -1.57, 2.61, 3.54, 0.59):
            shelf(3.5, "ale", 3)
        with fixture("oven", 1.13, 2.32, 1.62, 1.33, action="cooking"):
            stove()
        for i, x in enumerate([-2.63, 0.04]):
            with fixture("dining" + str(i), x, -0.68, 1.82, 1.42):
                table(1.21, 0.78)
                for s in sides:
                    chair(0.84 * s, 0, "wine", -s * pi / 2)
                meal(-0.23, 0, 0.85)
                bottle(0.38, -0.2, 0.85, "gold")
        with fixture("ale", -3.14, -2.36, 1.04, 1.04):
            barrel()
    elif kind == "lodgings":
        for j, x in enumerate([-2.71, 0.26]):
            with fixture("berth" + str(j), x, 1.55, 1.48, 2.31, action="lodging"):
                bed(0, 0, ["wine", "lake"][j])
            runner(x, -0.84, 1.42, 2.36, ["wine", "lake"][j])
            with fixture("trunk" + str(j), x, -2.47, 1.13, 0.68):
                chest(0, 0)
        with fixture("partition", -1.25, 1.12, 0.19, 3.49):
            for j in range(10):
                block(0, (j - 4.5) * 0.34, 0.88, 0.12, 0.331, 1.76, "oak", t=rnd(0.73, 1))
            block(0, 0, 1.78, 0.2, 3.51, 0.1, "gilt")
            lamp(0, -1.67, 2.13)
    elif kind == "kitchen" or kind == "hearth":
        compact = kind == "kitchen"
        x = -1.59 if compact else -1.8
        with fixture("hearth", x, 1.67, 1.6, 1.38, action="cooking"):
            stove()
        with fixture("pantry", 0.44, 2.0, 1.84, 0.59):
            shelf(1.76, "food", 3)
        with fixture("breakfast", x, -0.39, 1.31, 1.69):
            table(1.26, 0.82)
            chair(0, -0.7, "herb", pi)
            meal(-0.23, 0, 0.85)
            bottle(0.42, 0.06, 0.85)
        if compact:
            with fixture("trunk", -1.57, -2.21, 1.24, 0.7):
                chest(0, 0)
            runner(-0.16, -0.49, 1.23, 2.85, "patina")
        else:
            with fixture("alcove", 1.89, -0.45, 1.43, 2.34):
                bed(0, 0, "herb")
            with fixture("trunk", 1.88, 1.51, 1.25, 0.7):
                chest(0, 0)
            runner(0.14, -0.46, 1.39, 2.86, "herb")
    elif kind == "bedroom":
        with fixture("bed", -1.64, 1.17, 1.45, 2.36):
            bed(0, 0, "patina")
        with fixture("linen", -1.72, -2.27, 1.22, 0.7):
            chest(0, 0)
        with fixture("writing", -2.14, -0.94, 1.17, 0.72, 1, "writing"):
            table(1.16, 0.65)
            paper(0, 0, 0.87)
            lamp(0.43, 0.12, 1.21)
        runner(-0.06, 0, 1.35, 3.84, "plum")
    elif kind == "smithy":
        with fixture("forge", -1.42, 1.39, 2.29, 2.08, action="smelting"):
            with at(scale=0.92):
                furnace()
        with fixture("anvil", -0.75, -0.69, 1.5, 0.94, action="smithing"):
            anvil()
        with fixture("tools", 1.99, 0.11, 2.53, 1.12, -1, "tempering"):
            table(2.45, 0.96)
            with at(-0.63, 0, 0.85):
                hammer()
            for s in sides:
                beam((-0.18, -0.31 + s * 0.093, 0.897), (0.34, 0.26 - s * 0.094, 0.897), 0.052, "steel")
                beam((0.34, 0.26 - s * 0.094, 0.897), (0.44, 0.3, 0.9), 0.077, "iron")
            for i in range(3):
                block(0.81, (i - 1) * 0.186, 0.956, 0.48, 0.151, 0.17, "steel", 0.04)
        with fixture("blades", 1.18, 2.06, 2.63, 0.68):
            for z in [0.3, 1.12]:
                block(0, 0, z, 2.56, 0.21, 0.16, "oak")
            for s in sides:
                block(s * 1.14, 0, 0.68, 0.14, 0.37, 1.36, "heart")
            for k in range(5):
                x = (k - 2) * 0.435
                beam((x, -0.137, 0.25), (x, -0.14, 1.38), 0.142, "steel", 0.075, end=0.61)
                beam((x, -0.14, 1.4), (x, -0.14, 1.82), 0.088, "heart")
                block(x, -0.15, 1.41, 0.38, 0.106, 0.074, "gilt")
                gem(x, -0.14, 1.82, 0.08, "brass")
        with fixture("coal", -2.18, -1.56, 0.87, 0.94):
            lathe(0, 0, [(0, 0.29), (0.52, 0.39)], "iron", 9)
            for i in range(16):
                gem(rnd(-0.24, 0.24), rnd(-0.24, 0.24), rnd(0.52, 0.66), 0.124, "ink")
    elif kind == "mechanics":
        with fixture("bench", -0.66, 1.6, 3.24, 1.26, action="fabrication"):
            table(3.18, 1.15, 0.91)
            block(0, 0.51, 1.6, 3.14, 0.092, 1.5, "heart")
            for i in range(5):
                x = -1.23 + i * 0.29
                block(x, 0.386, 1.63, 0.075, 0.105, 0.58, "cedar")
                block(x, 0.378, 1.93, 0.22, 0.111, 0.128, "silver")
            gear(0.76, 0.31, 1.78, 0.47)
            gear(0.11, 0.31, 1.47, 0.29)
            with at(-0.66, -0.13, 0.92):
                hammer()
            for i in range(3):
                block(0.65, -0.33 + i * 0.176, 0.989, 0.96, 0.159, 0.137, "sand")
        with fixture("plans", 2.11, 0.14, 1.95, 0.97, -1, "drafting"):
            table(1.88, 0.96)
            block(0, 0, 0.87, 1.43, 0.79, 0.024, "lake")
            for i in range(3):
                hoop(-0.4 + i * 0.39, 0, 0.886, 0.18 - i * 0.02, 0.021, 0.01, "chalk", 10)
            beam((-0.42, 0.31, 0.89), (0.44, -0.23, 0.89), 0.017, "chalk")
            lamp(-0.77, 0.24, 1.22)
        with fixture("boards", -2.14, -0.87, 0.94, 2.06):
            for i in range(8):
                block(
                    (i % 3 - 1) * 0.258,
                    0,
                    0.085 + i // 3 * 0.16,
                    0.25,
                    rnd(1.59, 2.02),
                    0.147,
                    "cedar",
                    0.02,
                    rnd(0.69, 1.2),
                )
        with fixture("lathe", 1.83, -1.89, 1.57, 0.8):
            table(1.47, 0.72, 0.73)
            for s in sides:
                block(0.51 * s, 0, 0.96, 0.13, 0.58, 0.57, "iron")
            beam((-0.45, 0, 1.1), (0.45, 0, 1.1), 0.241, "oak", n=10)
            gear(0.5, -0.28, 1.03, 0.29)
    elif kind == "tackle":
        with fixture("tackle", -0.31, 0.43, 3.1, 0.92, action="tackle"):
            counter(2.89, "lake")
            for i in range(5):
                x = i * 0.18 - 0.97
                lathe(x, 0.05, [(1.08, 0.067), (1.19, 0.065), (1.32, 0.01)], "chalk", 8)
                gem(x, 0.05, 1.23, 0.072, "rose")
            with at(0.68, 0, 1.26, scale=0.71):
                fish()
        with fixture("rods", -2.78, 0.1, 2.85, 0.72, 1, "rod_repair"):
            block(0, 0, 0.14, 2.74, 0.59, 0.28, "heart")
            for k in range(7):
                x = k * 0.34 - 1.02
                beam((x, 0, 0.2), (x + 0.145, 0.07, 2.73 - 0.17 * (k % 3)), 0.063, "sand", n=6, end=0.19)
                beam((x, -0.18, 0.69), (x, 0.02, 0.69), 0.23, "brass", n=10)
                beam((x, -0.21, 0.69), (x, -0.18, 0.69), 0.137, "iron", n=8)
        with fixture("net", 0.32, 2.125, 3.71, 0.4):
            block(0, 0, 2.19, 3.64, 0.14, 0.094, "oak")
            for s in sides:
                block(1.75 * s, 0, 1.1, 0.11, 0.13, 2.19, "heart")
            for j in range(11):
                x = j * 0.286 - 1.43
                for s in sides:
                    beam((x, 0, 2.16), (x + s * 0.36, 0, 0.74), 0.023, "flax")
                gem(x, 0, 2.13, 0.081, "gold")
            for i in range(6):
                block(0, 0, 0.8 + i * 0.224, 3.41, 0.024, 0.024, "sand")
        for i in range(3):
            with fixture("bait" + str(i), 2.48, 1.33 - i * 1.21, 0.94, 0.92):
                lathe(0, 0, [(0, 0.31), (0.59, 0.42)], "oak", 12)
                for j in range(5):
                    hoop(0, 0, 0.09 + j * 0.114, 0.342 + j * 0.022, 0.032, 0.051, "sand", 12)
                for j in range(9):
                    gem(rnd(-0.24, 0.24), rnd(-0.18, 0.18), 0.62, 0.097, ["tile", "herb", "gold"][i])
    elif kind in ("dispatch", "stores"):
        upper = kind == "stores"
        for j in range(2):
            with fixture("rack" + str(j), -3.27, (j - 0.5) * 3.2, 2.95, 0.61, 1):
                shelf(2.92, "goods")
        with fixture("stock", -1.28, 3.34, 4.06, 0.61):
            shelf(4, "goods" if upper else "ale")
        for i in range(3):
            with fixture("pallet" + str(i), -1.68, 1.73 - i * 1.76, 1.39, 1.27):
                for j in range(5):
                    block((j - 2) * 0.26, 0, 0.066, 0.23, 1.21, 0.125, "oak")
                with at(z=0.13):
                    if upper or i == 1:
                        for k in range(3):
                            sack((k - 1) * 0.36, 0.23 if k == 1 else -0.28)
                    else:
                        crate()
                        block(0, -0.498, 0.47, 0.31, 0.055, 0.25, "flax")
                        for j in range(i + 1):
                            block(-0.072 + 0.071 * j, -0.531, 0.48, 0.029, 0.02, 0.13, "wine")
        if upper:
            with fixture("inventory", 0.33, 0.11, 1.74, 1.12, action="inventory"):
                table(1.72, 1.07)
                paper(0.21, 0, 0.88)
                lamp(-0.6, 0.12, 1.23)
        else:
            with fixture("weigh", 1.14, 0.24, 1.35, 1.38, action="loading"):
                table(1.23, 1.17)
                block(0, 0, 1.24, 0.106, 0.106, 0.79, "brass")
                block(0, 0, 1.63, 1.18, 0.08, 0.075, "gilt")
                for s in sides:
                    for f in sides:
                        beam((s * 0.42, 0, 1.62), (s * 0.42, f * 0.24, 1.19), 0.027, "brass")
                    lathe(s * 0.42, 0, [(1.14, 0.13), (1.21, 0.275)], "brass", 10)
            for side in sides:
                for k in range(6):
                    block(side * 0.73, -3.42 + k * 0.32, 0.014, 0.084, 0.222, 0.012, "butter")
    else:
        raise ValueError(kind)


def wall(length, height, color, door_width):
    # Inward facing finish panels. The opaque sill is continuous through every camera yaw.
    def panel(x, z, w, h, c, inset=0.0):
        a, b = x - w / 2, x + w / 2
        solid([(a, inset, z), (a, inset, z + h), (b, inset, z + h), (b, inset, z)], [(0, 1, 2, 3)], c)

    for side in sides:
        w = (length - door_width) / 2
        x = side * (length - w) / 2
        block(x, 0, 0.24, w, 0.22, 0.48, "heart")
        block(x, 0, 0.49, w, 0.25, 0.084, "cedar")
        count = round(w / 0.44)
        for index in range(count):
            cx = x - w * 0.5 + (index + 0.5) * w / count
            block(cx, 0.115, 0.267, 0.925 * w / count, 0.033, 0.34, "oak", t=0.84 + 0.12 * (index % 2))
        for side_y in sides:
            block(x, side_y * 0.115, 0.118, w, 0.041, 0.041, "brass")
        panel(x, 0.41, w, height - 0.41, "lime")
        panel(x, height - 0.28, w, 0.26, "heart", 0.018)
        panel(x, 0.8, w, 0.086, color, 0.02)
        for edge in sides:
            panel(x + edge * (w * 0.5 - 0.076), 0.45, 0.15, height - 0.45, "oak", 0.04)
        if w > 1.68:
            panel(x, 1.02, 1.08, 1.19, "heart", 0.015)
            for i in sides:
                for j in sides:
                    panel(x + i * 0.225, 1.58 + j * 0.258 - 0.205, 0.386, 0.437, "glass", 0.029)
            panel(x, 0.961, 1.27, 0.115, "cedar", 0.05)
        if door_width:
            block(side * (door_width / 2 + 0.061), 0, 0.79, 0.112, 0.23, 1.58, "brass")
            gem(side * (door_width / 2 + 0.061), 0, 1.62, 0.113, "gilt")
    if door_width:
        panel(0, 2.53, door_width, height - 2.53, "oak")
        block(0, 0, 0.028, door_width, 0.35, 0.05, "brass")


def stairs(x, start, end):
    n = 16
    for i in range(n):
        run = (end - start) / n
        y = start + (i + 0.5) * run
        z = (i + 1) * H / n
        block(x, y, z - 0.112, 1.42, run + 0.008, 0.211, "heart")
        block(x, y, z - 0.03, 1.47, run + 0.018, 0.06, "cedar", t=1 - 0.095 * (i % 2))
        block(x, y - run * 0.5, z + 0.003, 1.43, 0.034, 0.012, "gilt")
    for s in sides:
        xx = x + s * 0.686
        beam((xx, start, 0.04), (xx, end, H - 0.099), 0.14, "oak")
        beam((xx, start, 0.87), (xx, end, H + 0.87), 0.085, "brass")
        for j in range(6):
            h = j * H / 5
            y = start + (end - start) * j / 5
            block(xx, y, h + 0.39, 0.093, 0.093, 0.99, "heart")
            gem(xx, y, h + 0.9, 0.084, "gilt")
    for s in sides:
        beam((x + s * 0.29, start - 0.57, 0.028), (x, start - 0.29, 0.028), 0.076, "butter", 0.035)


def flooring(width, depth, slot, stone):
    def patch(x1, x2, y1, y2):
        n = round((x2 - x1) / (0.69 if stone else 0.346))
        for j in range(n):
            step = (x2 - x1) / n
            m = max(1, round((y2 - y1) / (0.71 if stone else 1.26)) + (j % 2 if not stone else 0))
            for k in range(m):
                row = (y2 - y1) / m
                block(
                    x1 + (j + 0.5) * step,
                    y1 + (k + 0.5) * row,
                    -0.061,
                    step - 0.006,
                    row - 0.005,
                    0.122,
                    pick(["rock", "ash"]) if stone else "cedar",
                    t=rnd(0.74, 1),
                )
        block((x1 + x2) / 2, (y1 + y2) / 2, -0.129, x2 - x1, y2 - y1, 0.066, "dark")

    if slot:
        x = width - 1.72
        patch(-width, x, -depth, depth)
        patch(x, width, -depth, -depth + 1.28)
        patch(x, width, depth - 1.28, depth)
        block(width - 0.86, -depth + 1.26, 0.399, 1.62, 0.085, 0.106, "oak")
        block(width - 0.86, -depth + 1.26, 0.84, 1.62, 0.085, 0.106, "oak")
    else:
        patch(-width, width, -depth, depth)


for idx, (house, (w, d, uses, tone)) in enumerate(plans.items()):
    door_width = 2.38 if house in ("guild", "warehouse") else 1.54
    model = homes[house] = dict(width=w, depth=d, door=door_width, lintel=2.53, base=0.216, floors=[])
    x = w / 2 - 0.95
    end = d / 2 - 1.28
    if len(uses) > 1:
        model["stairs"] = dict(x=x, front=end, back=-end, width=1.37, rise=H, steps=16, landing=1.28)
    for level, use in enumerate(uses):
        name = house + "_" + str(level)
        rng.seed(name)
        pieces = defaultdict(Surface)
        far = False
        info = dict(
            asset=name, use=use, offset=level * H, ceiling=2.63 if level else H, solids=[], stations=[]
        )
        model["floors"].append(info)
        with at(part="Deck"):
            flooring(w / 2, d / 2, level, house == "forge")
        with at(part="Walls"):
            for j in range(4):
                length, depth = (w, d) if j % 2 == 0 else (d, w)
                with at(angle=j * pi / 2):
                    with at(0, -depth / 2):
                        wall(length, info["ceiling"], tone, door_width if j == 0 and not level else 0)
        if len(uses) > 1 and not level:
            with at(part="Flight"):
                stairs(x, -end, end)
        with at(part="Fixtures"):
            furnish(use)
        pack(
            name,
            ((idx % 4) * 13, 22 + (idx // 4) * 30 + level * 12, 0),
            "floor",
            ["door" if not level else "landing", use],
        )


def vault():
    for j in range(7):
        y = (j - 3) * 0.86
        for s in sides:
            for i in range(5):
                block(
                    s * 2.02, y, 0.282 + 0.562 * i, 0.48, 0.851, 0.551, pick(["ash", "rock", "coal"]), 0.042
                )
        for i in range(5):
            block((i - 2) * 0.795, y, -0.081, 0.79, 0.851, 0.162, "ash", 0.024)
    for y in [-2.72, 0, 2.72]:
        arch(0, y, 2.46, 1.59, 0.36, 0.54, "rock", 13, 1.32)
        for s in sides:
            for i in range(6):
                block(s * 1.78, y, 0.21 + i * 0.41, 0.49, 0.56, 0.4, "salt", 0.042, t=rnd(0.69, 0.95))
            block(s * 1.78, y, 2.41, 0.66, 0.71, 0.19, "brass", 0.023)
            lamp(1.52 * s, y, 1.74)
    for j in range(5):
        with at(0, j * 0.76 - 1.52, 0.015, pi / 4):
            block(0, 0, 0, 0.42, 0.42, 0.021, "brass")
            block(0, 0, 0.017, 0.285, 0.285, 0.021, "rune")


def balcony():
    for i in range(12):
        block((i - 5.5) * 0.31, 0, -0.09, 0.305, 1.36, 0.18, "oak", 0.023)
    for i in range(13):
        x = (i - 6) * 0.29
        lathe(x, -0.61, [(0, 0.057), (0.39, 0.093), (0.64, 0.041), (0.94, 0.057)], "cedar", 6)
    for z in [0.19, 0.97]:
        block(0, -0.61, z, 3.72, 0.14, 0.13, "heart", 0.033)
    for s in sides:
        beam((s * 1.49, 0.53, -1.08), (s * 1.49, -0.53, -0.15), 0.16, "oak")
        block(s * 1.75, 0, 0.97, 0.14, 1.33, 0.13, "oak")
        gem(s * 1.75, -0.61, 1.08, 0.147, "gilt")


def bay(mode):
    gap = 1.52 if mode == "portal" else 0
    for s in sides:
        block(s * (2 + gap) / 4, 0, H * 0.5, (2 - gap) / 2, 0.22, H, "lime")
        block(s * 0.904, -0.103, H * 0.5, 0.182, 0.209, H, "heart")
        block(s * 0.904, -0.125, 0.28, 0.189, 0.27, 0.56, "rock", 0.031)
        beam((s * 0.92, -0.119, H - 0.81), (s * 0.29, -0.119, H - 0.2), 0.132, "oak")
    block(0, -0.109, H - 0.1, 2, 0.24, 0.2, "heart")
    if gap:
        block(0, 0, (H + 2.53) / 2, gap, 0.22, H - 2.53, "oak")
        arch(0, -0.14, 2.51, 0.76, 0.131, 0.24, "salt", 11, 0.466)
    elif mode == "oriel":
        window(0, -0.17, 1.72, False)
    else:
        for s in sides:
            beam((s * 0.776, -0.126, 0.23), (-s * 0.776, -0.126, 1.81), 0.106, "oak")
        for k in range(4):
            block((k - 1.5) * 0.415, -0.118, 0.236, 0.407, 0.18, 0.432, "rock", 0.025)


bay_sockets = [[-1, 0, 0, -90], [1, 0, 0, 90]]

for idx, (key, fn, ports) in enumerate(
    [
        ("braced", lambda: bay("braced"), bay_sockets),
        ("oriel", lambda: bay("oriel"), bay_sockets),
        ("portal", lambda: bay("portal"), bay_sockets),
        ("roof_coast", lambda: gable(6, 4, 0, 2.73, "patina"), [[0, 0, 0, 0]]),
        ("roof_frost", lambda: gable(6, 4, 0, 4.1, "slate"), [[0, 0, 0, 0]]),
        ("vault", vault, [[0, 0, 3, 0], [0, 0, -3, 180]]),
        ("balcony", balcony, [[0, 0, -0.68, 180]]),
        ("tower_flight", lambda: stairs(0, -2.2, 2.2), [[0, 0, 2.2, 0], [0, H, -2.2, 180]]),
        ("arcade", lambda: wall(4.8, H, "lake", 1.74), [[0, 0, 0, 0]]),
        ("tower_cap", lambda: spire(0, 2, 3.6, "patina"), [[0, 0, 0, 0]]),
    ]
):
    pieces = defaultdict(Surface)
    rng.seed(key)
    fn()
    pack(key, (idx * 10, 78, 0), "kit", ports)

(ROOT / "rooms/manifest.json").write_text(
    json.dumps(dict(version=1, homes=homes, modules=modules), indent=2) + "\n"
)
