"""Reproduce verified, previously signed builds. No signing keys or APK payload in Git.

Godot 4.7.2 randomizes the main node ID. Restore that ID and its sparse PCK
checksum, ZIP timestamps and detached Android signatures. A different export
must fail closed. Only --record reads the original, already signed APK.
"""
import argparse
import base64
import hashlib
import json
import struct
import zipfile
import zlib
from pathlib import Path

DIGESTS = {
    "0.6.0-dev.4": "68cdc024b3540463160d19be3d39ec50dd9a2a0c99c36dfa515cfd461b4b2473",
    "0.6.0-dev.3": "e3538c19e3cfd23243127d1bd6f00d4ec2df99150d8f79eab5d1639b232c0234",
    "0.6.0-dev.2": "f253f138451c0d3b4bc235ec23cf4de6996932d38de237f9d4897677536ab8d3",
    "0.6.0-dev.1": "5ab91e0c95cbfbad77f30653c88652abfb27cbc0f45b2106960b73613ad480d6",
    "0.5.0-dev.12": "d70eb0377dfb32bb1256d9ad1dd9dc7e07361c79bc5476492f28ad60ba36049e",
    "0.5.0-dev.11": "c2c89548e2cf80193bc9b38468ba79e25d9fa0ab9bfa71ab03798ee92270e6f4",
    "0.5.0-dev.10": "c35676c0522331d27817fca023ca114bb0f5603a2cd6ed813eb2af7c8ac036d1",
    "0.5.0-dev.9": "0a383ca08e145d5c580a5fdfd077495c5018b710e29b1ad85c85e1b0bd1093bd",
    "0.5.0-dev.8": "3db4b2e3430381e9b58e5507e6e9eed617a87f9aa3fa0d69a7eb453051f57583",
    "0.5.0-dev.7": "d734993ad8efce35cec6ed48bf79b10cb8d1c53ce50d4511ccfb74e7449671bf",
    "0.5.0-dev.6": "6efa2184857a9548b0c770480e07d86a37630cb434dd3e16dd0815030bd2c400",
    "0.5.0-dev.5": "b189b95b4e6d46ee3da2e527a87fd49312f123f6011c0acd58564f4a7c8f2a29",
    "0.5.0-dev.4": "cae389226c7ff25d9ac12226497d61d061e5fa03d3257e2bed1560e47854d2f5",
    "0.5.0-dev.3": "d18c1ee57abec22a71a626688a5b2d83d2b68cfb285e72af09a7126d20f38e30",
    "0.5.0-dev.2": "7bffa15d4ce3796178347313e1a4139706a79a661f40c72da92924e93c8d78e1",
    "0.5.0-dev": "b9dcd338aa9aba4fe8d285d4e16ff079865e32c4dc2f0a76ce433bc5f29377da",
    "0.4.2-dev.3": "f681b15792e932dceaae44b69d1d572e481d0483db5a6fc8f2adf3ac51af9d6d",
    "0.4.2-dev.2": "d6c7abb863a256c52c9dca3321a8f861550d39dbbe1ced3fdfce5a4a868de695",
    "0.4.2-dev": "74e40328336620c4270a3b435d5e70455d88586ba4c6eabae9c6b993c5f271a4",
    "0.4.0": "b6e4ea59801ba4bbda56adb26bedb1b8a8a096b539784962c0d87a58303dc552",
    "0.4.1": "92fc4eeb4621df4691bbbee972f01b6251c508ff1f959f364b48971cc1bfcd11",
}
META = ["META-INF/ANDROIDD.SF", "META-INF/ANDROIDD.RSA", "META-INF/MANIFEST.MF"]
SCENE = "assets/.godot/exported/133200997/export-3070c538c03ee49b7677ff960a3f5195-main.scn"
PCK = "assets/assets.sparsepck"


def check(data):
    if hashlib.sha256(data).hexdigest() != EXPECTED:
        raise SystemExit("Not the verified APK. Refusing publication.")


def encode(data):
    return base64.b64encode(data).decode("ascii")


def decode(data):
    return base64.b64decode(data, validate=True)


UID = "assets/.godot/uid_cache.bin"


def uid_records(data):
    pos = 4
    result = {}
    for _ in range(struct.unpack_from("<I", data)[0]):
        size = struct.unpack_from("<I", data, pos + 8)[0]
        end = pos + 12 + size
        result[data[pos + 12:end].decode()] = data[pos:end]
        pos = end
    return result


def pck_records(data):
    # Godot 4.7 sparse index. Entries contain names, sizes, checksums and flags.
    pos = 108
    result = {}
    for _ in range(struct.unpack_from("<I", data, 104)[0]):
        size = struct.unpack_from("<I", data, pos)[0]
        end = pos + 4 + size
        name = data[pos + 4:end].rstrip(b"\0").decode()
        result["assets/" + name] = data[pos:end + 36]
        pos = end + 36
    return result


def scenes():
    # GLB import assigns random IDs to subresources. Only use reviewed Godot
    # imports for matching source models (see export.sh). No executable scripts.
    source_version = "0.5.0-dev.5" if VERSION in ("0.5.0-dev.6","0.5.0-dev.7","0.5.0-dev.8","0.5.0-dev.9","0.5.0-dev.10","0.5.0-dev.11","0.5.0-dev.12","0.6.0-dev.1","0.6.0-dev.2","0.6.0-dev.3","0.6.0-dev.4") else VERSION
    folder = Path(__file__).with_name(f"{source_version}.scenes")
    return {"assets/.godot/imported/" + p.name: p.read_bytes()
            for p in folder.glob("*.glb-*.scn")}


def normalized_assets(apk, manifest):
    scene = bytearray(apk.read(SCENE))
    scene[492:496] = bytes.fromhex(manifest["node_id"])
    cache = apk.read(UID)
    records = uid_records(cache)
    cache = cache[:4] + b"".join(records[key] for key in manifest["uids"])
    index = apk.read(PCK)
    items = pck_records(index)
    replacements = {SCENE: scene, UID: cache, **scenes()}
    for name, payload in replacements.items():
        # Godot compresses scene blocks before adding them to the sparse PCK.
        # Different subresource IDs change both the digest and the byte count.
        checksum = bytes.fromhex(manifest["checksums"][name])
        length = struct.pack("<Q", len(payload))
        items[name] = items[name][:-28] + length + checksum + items[name][-4:]
    index = index[:108] + b"".join(items[n] for n in manifest["order"] if n in items)
    replacements[PCK] = index
    return replacements


def process(path, record):
    data = path.read_bytes()
    with zipfile.ZipFile(path) as apk:
        if apk.namelist()[-3:] != META or apk.testzip() is not None:
            raise SystemExit("Unexpected ZIP or v1 signature layout")
        entries = apk.infolist()[:-3]
        cursor = apk.start_dir
        headers = {}
        for info in entries:
            end = cursor + 46 + sum(struct.unpack_from("<3H", data, cursor + 28))
            headers[info.filename] = bytearray(data[cursor:end])
            cursor = end
        if record:
            check(data)
            items = pck_records(apk.read(PCK))
            start = apk.getinfo(META[0]).header_offset
            manifest = {
                "order": list(headers),
                "uids": list(uid_records(apk.read(UID))),
                "node_id": apk.read(SCENE)[492:496].hex(),
                "checksums": {n: items[n][-20:-4].hex() for n in (SCENE, UID, *scenes())},
                "dos_time": data[10:14].hex(),
                # An export can cross one or more two-second DOS time ticks.
                "time_changes": {
                    info.filename: data[info.header_offset + 10:info.header_offset + 14].hex()
                    for info in entries
                    if data[info.header_offset + 10:info.header_offset + 14] != data[10:14]
                },
                "v1_and_apk_signing_block": encode(data[start:apk.start_dir]),
                "v1_directory_and_end": encode(data[cursor:]),
            }
            SIGNATURE.write_text(json.dumps(manifest, indent=2) + "\n")
            return

        manifest = json.loads(SIGNATURE.read_text())
        if set(headers) != set(manifest["order"]):
            raise SystemExit("Export file list differs from the original")
        changes = manifest.get("time_changes", {})
        replacements = normalized_assets(apk, manifest)
        output = bytearray()
        directory = bytearray()
        for name in manifest["order"]:
            info = apk.getinfo(name)
            header = headers[name]
            local = info.header_offset
            length, extra = struct.unpack_from("<HH", data, local + 26)
            start = local + 30 + length
            offset = start + extra
            payload = data[offset:offset + info.compress_size]
            prefix = bytearray(data[local:start])
            padding = data[start:offset]
            if name in replacements:
                raw = replacements[name]
                payload = raw
                if info.compress_type == zipfile.ZIP_DEFLATED:
                    compressor = zlib.compressobj(6, zlib.DEFLATED, -15)
                    payload = compressor.compress(raw) + compressor.flush()
                for buf, pos in ((prefix, 14), (header, 16)):
                    struct.pack_into("<III", buf, pos, zlib.crc32(raw), len(payload), len(raw))
            if name.startswith("assets/") and info.compress_type == zipfile.ZIP_STORED:
                # apksigner 36 aligns uncompressed Godot data to four bytes.
                pad = -(len(output) + len(prefix) + 6) % 4
                padding = struct.pack("<HHH", 0xd935, 2 + pad, 4) + bytes(pad)
                struct.pack_into("<H", prefix, 28, len(padding))
            stamp = bytes.fromhex(changes.get(name, manifest["dos_time"]))
            prefix[10:14] = header[12:16] = stamp
            struct.pack_into("<I", header, 42, len(output))
            directory.extend(header)
            output.extend(prefix)
            output.extend(padding)
            output.extend(payload)
        output.extend(decode(manifest["v1_and_apk_signing_block"]))
        output.extend(directory)
        output.extend(decode(manifest["v1_directory_and_end"]))
        check(output)
        Path(f"lepus-{VERSION}.apk").write_bytes(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--record", action="store_true")
    parser.add_argument("--version", choices=DIGESTS, default="0.4.0")
    args = parser.parse_args()
    VERSION = args.version
    EXPECTED = DIGESTS[VERSION]
    SIGNATURE = Path(__file__).with_name(f"{VERSION}.signature.json")
    process(args.apk, args.record)
