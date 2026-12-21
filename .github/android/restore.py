"""Reproduce the *one* verified 0.4.0 file. No signing keys or APK payload in Git.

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

EXPECTED = "b6e4ea59801ba4bbda56adb26bedb1b8a8a096b539784962c0d87a58303dc552"
SIGNATURE = Path(__file__).with_name("0.4.0.signature.json")
META = ["META-INF/ANDROIDD.SF", "META-INF/ANDROIDD.RSA", "META-INF/MANIFEST.MF"]
SCENE = "assets/.godot/exported/133200997/export-3070c538c03ee49b7677ff960a3f5195-main.scn"
PCK = "assets/assets.sparsepck"


def check(data):
    if hashlib.sha256(data).hexdigest() != EXPECTED:
        raise SystemExit("Not the verified Living World APK. Refusing publication.")


def encode(data):
    return base64.b64encode(data).decode("ascii")


def decode(data):
    return base64.b64decode(data, validate=True)


def process(path, record):
    data = bytearray(path.read_bytes())
    with zipfile.ZipFile(path) as apk:
        if apk.namelist()[-3:] != META or apk.testzip() is not None:
            raise SystemExit("Unexpected ZIP or v1 signature layout")
        start = apk.getinfo(META[0]).header_offset
        directory = apk.start_dir
        entries = apk.infolist()[:-3]
        cursor = directory
        for info in entries:
            if data[cursor:cursor + 4] != b"PK\x01\x02":
                raise SystemExit("Invalid directory")
            cursor += 46 + sum(struct.unpack_from("<3H", data, cursor + 28))
        if record:
            check(data)
            manifest = {
                "node_id": apk.read(SCENE)[492:496].hex(),
                "scene_checksum": apk.read(PCK)[4744:4760].hex(),
                "dos_time": data[10:14].hex(),
                "v1_and_apk_signing_block": encode(data[start:directory]),
                "v1_directory_and_end": encode(data[cursor:]),
            }
            SIGNATURE.write_text(json.dumps(manifest, indent=2) + "\n")
            return

        manifest = json.loads(SIGNATURE.read_text())
        fields = {
            SCENE: (492, bytes.fromhex(manifest["node_id"])),
            PCK: (4744, bytes.fromhex(manifest["scene_checksum"])),
        }
        stamp = bytes.fromhex(manifest["dos_time"])
        pos = directory
        for info in entries:
            local = info.header_offset
            data[local + 10:local + 14] = stamp
            data[pos + 12:pos + 16] = stamp
            if info.filename in fields:
                if info.compress_type != zipfile.ZIP_STORED:
                    raise SystemExit("Expected uncompressed Godot metadata")
                offset, value = fields[info.filename]
                payload = local + 30 + sum(struct.unpack_from("<HH", data, local + 26))
                data[payload + offset:payload + offset + len(value)] = value
                crc = zlib.crc32(data[payload:payload + info.file_size])
                struct.pack_into("<I", data, local + 14, crc)
                struct.pack_into("<I", data, pos + 16, crc)
            pos += 46 + sum(struct.unpack_from("<3H", data, pos + 28))
        output = (data[:start] + decode(manifest["v1_and_apk_signing_block"])
                  + data[directory:cursor] + decode(manifest["v1_directory_and_end"]))
        if hashlib.sha256(output).hexdigest() != EXPECTED:
            print("Export layout", len(entries), start, pos - directory)
            for info in entries:
                local = info.header_offset
                payload = local + 30 + sum(struct.unpack_from("<HH", data, local + 26))
                end = payload + info.compress_size
                print("ZIP", info.filename, info.file_size, info.compress_size,
                      hashlib.sha256(data[local:end]).hexdigest()[:16],
                      hashlib.sha256(data[payload:end]).hexdigest()[:16],
                      data[local + 14:local + 18].hex())
        check(output)
        Path("lepus-0.4.0.apk").write_bytes(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--record", action="store_true")
    args = parser.parse_args()
    process(args.apk, args.record)
