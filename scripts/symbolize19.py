"""Read a private dev.9 archive locally. Use only exact Build ID matches."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import zipfile


def reports(path):
    # Never extract any entry or use a filename from the device as a local path.
    if zipfile.is_zipfile(path):
        with zipfile.ZipFile(path) as archive:
            names = [f for f in archive.infolist() if
                     re.fullmatch(r"tombstones/[0-9]+-[0-9]+\.json", f.filename)]
            if not names:
                raise ValueError("No decoded tombstones. Check the Android exit list in the report.")
            for entry in names:
                if entry.file_size > 8 << 20:
                    raise ValueError("Oversized tombstone JSON")
                yield entry.filename, json.loads(archive.read(entry))
    else:
        yield path.name, json.loads(path.read_bytes())


def tool(name):
    found = shutil.which("llvm-" + name) or shutil.which(name)
    if not found:
        raise ValueError("Add llvm-" + name + " from the Android NDK to PATH")
    return found


def run(*args):
    return subprocess.check_output(args, env={**os.environ, "LC_ALL": "C"},
                                   timeout=45, text=True, errors="replace")


def build_id(elf):
    notes = run(tool("readelf"), "-n", str(elf.resolve()))
    match = re.search(r"Build ID:\s*([0-9a-fA-F]+)", notes)
    if not match:
        raise ValueError(f"No GNU Build ID in {elf}")
    return match[1].lower()


def symbolize(report, symbols):
    print("status", ascii(report["status"]), "arch", ascii(report.get("arch")))
    matched = set()
    groups = {}
    for index, frame in enumerate(report.get("backtrace", [])):
        pc = frame["rel_pc"]
        key = frame["build_id"].lower()
        if not re.fullmatch(r"0x[0-9a-fA-F]{1,16}", pc):
            raise ValueError("Invalid rel_pc")
        module = frame["file_name"].rsplit("/", 1)[-1]
        print(f"#{index:02d}", ascii(module), pc, "Build ID", ascii(key or "unknown"),
              ascii(frame["function_name"]), ascii(frame["function_offset"]))
        if key and key in symbols:
            groups.setdefault(key, []).append((index, pc))
    # Pass only validated relative PCs. No ASLR PC, extra mmap offset or function offset.
    for key, frames in groups.items():
        elf = symbols[key]
        print("Matched", elf.name, key, "frames", [i for i, _ in frames], flush=True)
        print(run(tool("addr2line"), "-a", "-f", "-C", "-i", "-e", str(elf.resolve()),
                  *(pc for _, pc in frames)), end="")
        matched.add(key)
    return matched


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=Path, help="ZIP or decoded tombstone JSON")
    parser.add_argument("--elf", type=Path, action="append", default=[],
                        help="Trusted unstripped ELF or debug file. Repeat per library.")
    args = parser.parse_args()
    symbols = {build_id(path): path for path in args.elf}
    matched = set()
    for name, data in reports(args.report):
        print(ascii(name))
        matched.update(symbolize(data, symbols))
    for key in symbols.keys() - matched:
        print("No matching frame for", symbols[key].name, key, file=sys.stderr)
    return int(matched != symbols.keys())


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, subprocess.SubprocessError, ValueError, KeyError, TypeError,
            AttributeError, zipfile.BadZipFile, RuntimeError) as exc:
        sys.exit("Cannot process report: " + ascii(str(exc)))
