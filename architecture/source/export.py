# Executed in build.py's modelling context.
mat = bpy.data.materials.new("C01 / Pigments")
mat.use_nodes = True
tree = mat.node_tree
attr = tree.nodes.new("ShaderNodeVertexColor")
attr.layer_name = "Pigment"
tree.links.new(attr.outputs[0], tree.nodes.get("Principled BSDF").inputs["Base Color"])
mat.use_backface_culling = True


def assemble(surface, name, bvh):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(surface.verts, [], surface.faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(mat)
    paint = mesh.color_attributes.new(name="Pigment", type="FLOAT_COLOR", domain="CORNER")
    mesh.uv_layers.new(name="Grain")
    mesh.uv_layers.new(name="Signal")
    uv, signal = mesh.uv_layers
    values = []
    grain = []
    codes = []
    # Hemisphere visibility, short radius to keep overhangs readable at noon.
    cache = {}
    for f, (key, tint) in zip(mesh.polygons, surface.paint):
        norm = f.normal
        points = [surface.verts[j] for j in f.vertices]
        edges = [a - b for a, b in zip(points, points[1:] + points[:1])]
        u = max(edges, key=lambda p: p.length_squared).normalized()
        v = norm.cross(u)
        base = colors[key] * tint
        k = signals.get(key, 0)
        for p in points:
            occlusion = 1
            if bvh and not k:
                origin = p.lerp(f.center, 0.055) + norm * 0.027
                tag = tuple(round(j * 9) for j in origin) + tuple(round(j * 2) for j in norm)
                if tag not in cache:
                    hits = 0
                    for r in (norm, norm + u * 1.55, norm - u * 1.55, norm + v * 1.55, norm - v * 1.55):
                        distance = bvh.ray_cast(origin, r, 0.98)[3]
                        if distance is not None:
                            hits += 1 - distance
                    cache[tag] = 1 - 0.124 * hits
                occlusion = cache[tag]
            values.extend((*[min(1, j * occlusion) for j in base], 1))
            grain.extend(
                (p.dot(u) * (0.31 if key in wood else 0.61), p.dot(v) * (2.1 if key in wood else 0.61))
            )
            codes.extend((k, 1 if key in wood else 0))
    paint.data.foreach_set("color", values)
    uv.data.foreach_set("uv", grain)
    signal.data.foreach_set("uv", codes)
    mesh.calc_loop_triangles()
    return obj


catalog = {}


def bake(name, func, index):
    global far, pieces
    catalog[name] = {}
    for far in (False, True):
        rng.seed(name)
        pieces = defaultdict(Surface)
        func()
        tag = "far" if far else "near"
        objects = []
        verts, faces = [], []
        if not far and "--quick" not in sys.argv and name not in ("plaza", "bunting"):
            for section, data in pieces.items():
                if section == "Roof":
                    continue
                offset = len(verts)
                verts.extend(data.verts)
                faces.extend(tuple(i + offset for i in face) for face in data.faces)
        bvh = BVHTree.FromPolygons(verts, faces) if faces else None
        bpy.ops.object.select_all(action="DESELECT")
        for part, data in pieces.items():
            obj = assemble(data, name + "_" + part, bvh if part != "Roof" else None)
            obj.select_set(True)
            objects.append(obj)
        stem = name + "_" + tag
        tris = sum(len(obj.data.loop_triangles) for obj in objects)
        print(stem, tris, flush=True)
        catalog[name][tag] = dict(triangles=tris, surfaces=len(objects))
        bpy.ops.export_scene.gltf(
            filepath=str(ROOT / "models" / (stem + ".glb")),
            use_selection=True,
            export_vertex_color="ACTIVE",
            export_animations=False,
            export_cameras=False,
            export_lights=False,
        )
        if far:
            for obj in objects:
                bpy.data.objects.remove(obj, do_unlink=True)
        else:
            group = bpy.data.collections.new(name)
            bpy.context.scene.collection.children.link(group)
            for obj in objects:
                group.objects.link(obj)
                bpy.context.scene.collection.objects.unlink(obj)
                obj.location = (142, -72, 0) if name == "plaza" else (index % 5 * 18, -(index // 5) * 18, 0)
                obj.select_set(False)


assets = {
    "cottage": lambda: shop("cottage", 5.9, 5.1, 1, 2.93, "tile"),
    "townhouse": lambda: shop("townhouse", 5.44, 5.75, 2, 3.36, "patina"),
    "tavern": lambda: shop("tavern", 7.88, 6.22, 2, 3.72, "tile"),
    "guild": lambda: shop("guild", 8.4, 7.55, 2, 4.6, "slate"),
    "forge": lambda: shop("forge", 5.83, 5.24, 1, 2.51, "slate"),
    "workshop": lambda: shop("workshop", 5.89, 5.09, 1, 3.06, "patina"),
    "warehouse": lambda: shop("warehouse", 7.67, 7.87, 2, 2.31, "tile"),
    "fishery": lambda: shop("fishery", 6.72, 5.16, 1, 3.19, "patina"),
    "lamp_post": post,
    "barrel": barrel,
    "crate": crate,
    "anvil": anvil,
    "table": table,
    "hammer": hammer,
    "lantern": lambda: lamp(0, 0, 0.36),
    "sign": lambda: sign("tavern"),
}
assets.update(extra)
for index, (name, func) in enumerate(assets.items()):
    if "--rooms" not in sys.argv and ("--only" not in sys.argv or name in sys.argv):
        bake(name, func, index)
if "--only" not in sys.argv:
    exec(compile((ROOT / "source/interiors.py").read_text(), "interiors.py", "exec"))
if "--only" not in sys.argv and "--rooms" not in sys.argv:
    (ROOT / "rooms/exteriors.json").write_text(json.dumps(list(catalog), indent=2) + "\n")
    (ROOT / "source" / "catalog.json").write_text(json.dumps(catalog, indent=2) + "\n")
    if "--quick" not in sys.argv:
        for area in bpy.context.screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.shading.color_type = "VERTEX"
                area.spaces.active.region_3d.view_distance = 68
                area.spaces.active.region_3d.view_location = (36, -32, 2)
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source" / "C02.blend"), compress=True)
