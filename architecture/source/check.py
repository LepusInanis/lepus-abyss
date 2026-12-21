"""Read-only check of exported glTF data and authored LOD contracts."""

import json
import struct
from pathlib import Path

root = Path(__file__).resolve().parents[1]
catalog = json.loads((root / "source" / "catalog.json").read_text())
assert len(catalog) == 27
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
        if levels["near"]["surfaces"] == 4:
            parts = {node["name"].split("_")[-1].split(".")[0] for node in doc["nodes"]}
            assert {"Roof", "Front", "Body"} <= parts and ("Inside" in parts) == (lod == "near")
print(f"{len(catalog)} assets, {2*len(catalog)} files checked")
