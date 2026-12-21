"""Read-only check of exported glTF data and authored LOD contracts."""

import json
import struct
from pathlib import Path

root = Path(__file__).resolve().parents[1]
catalog = json.loads((root / "source" / "catalog.json").read_text())
manifest = json.loads((root / "rooms/manifest.json").read_text())
assert len(catalog) == 27 and list(catalog) == json.loads((root / "rooms/exteriors.json").read_text())
assert len(manifest["homes"]) == 8 and len(manifest["modules"]) == 22
assert len(list((root / "models").glob("*.glb"))) == len(catalog) * 2
for name, levels in catalog.items():
    assert levels["far"]["triangles"] < levels["near"]["triangles"], name
    for lod, stats in levels.items():
        data = (root / "models" / f"{name}_{lod}.glb").read_bytes()
        magic, v, size, n, tag = struct.unpack_from("<4sIII4s", data)
        assert magic == b"glTF" and v == 2 and size == len(data) and tag == b"JSON"
        doc = json.loads(data[20 : 20 + n])
        assert len(doc["meshes"]) == stats["surfaces"]
        assert len(doc["materials"]) == 1
        triangles = 0
        for mesh in doc["meshes"]:
            assert len(mesh["primitives"]) == 1
            p = mesh["primitives"][0]
            assert {"POSITION", "TEXCOORD_0", "TEXCOORD_1", "NORMAL", "COLOR_0"} <= p["attributes"].keys()
            triangles += doc["accessors"][p["indices"]]["count"] // 3
        assert stats["triangles"] == triangles, (name, triangles, stats)
        if name in manifest["homes"]:
            parts = {node["name"].split("_")[-1].split(".")[0] for node in doc["nodes"]}
            assert {"Roof", "Front", "Body"} <= parts and "Inside" not in parts
print(f"{len(catalog)} assets, {2*len(catalog)} files checked")
# The floor library and neighbourhood data are loaded independently of the shells.
for key, module in manifest["modules"].items():
    data = (root / module["path"]).read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20 : 20 + length])
    counts = {}
    for obj in doc["nodes"]:
        if "mesh" not in obj:
            continue
        batch = doc["meshes"][obj["mesh"]]["primitives"]
        assert len(batch) == 1 and "COLOR_0" in batch[0]["attributes"]
        counts[obj["name"]] = doc["accessors"][batch[0]["indices"]]["count"] // 3
    assert counts == module["triangles"], key
    assert len(doc["materials"]) == 1


# Four-neighbour sweep from the landing, approximating an equipped 85 cm capsule.
def reachable(home, plan, index):
    d, w = home["depth"] / 2, home["width"] / 2
    start = (0, round((d - 0.63) * 10)) if not index else (round((w - 0.95) * 10), round((-d + 0.63) * 10))
    todo = [start]
    visited = set(todo)
    for i, j in todo:
        for a, b in [(i - 1, j), (i + 1, j), (i, j - 1), (i, j + 1)]:
            if (a, b) in visited:
                continue
            x, z = a * 0.1, b * 0.1
            if abs(x) > w - 0.51 or abs(z) > d - 0.51:
                continue
            if home.get("stairs") and x > w - 2.07 and abs(z) < d - 0.85:
                continue
            if any(
                abs(x - u) < width / 2 + 0.38 and abs(z - v) < r / 2 + 0.38
                for u, v, width, r in (it["rect"] for it in plan["solids"])
            ):
                continue
            visited.add((a, b))
            todo.append((a, b))
    for st in plan["stations"]:
        x, _, z = st["anchor"]
        assert min((x - a * 0.1) ** 2 + (z - b * 0.1) ** 2 for a, b in visited) < st["radius"] ** 2, st


uses = set()
stations = 0
for name, home in manifest["homes"].items():
    assert ("stairs" in home) == (len(home["floors"]) == 2)
    for i, plan in enumerate(home["floors"]):
        assert plan["asset"] == f"{name}_{i}"
        assert plan["asset"] in manifest["modules"] and plan["use"] not in uses
        uses.add(plan["use"])
        stations += len(plan["stations"])
        reachable(home, plan, i)
assert len(uses) == 12
print(f"C02: 12 floors, {stations} reachable stations, 10 reusable modules")
