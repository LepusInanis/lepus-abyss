"""Offline smoke test with a temporary local debug ELF, no device data."""
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
from symbolize19 import build_id

program = Path(__file__).resolve().parents[1] / "scripts/symbolize19.py"
with TemporaryDirectory() as folder:
    elf = Path(folder) / "draw.so"
    src = elf.with_suffix(".c")
    src.write_text("int draw(void) {return 42;}\n")
    subprocess.run(["cc", "-g", "-shared", "-Wl,--build-id", "-o", elf, src], check=True)
    table = subprocess.check_output(["nm", elf], text=True)
    pc = "0x" + next(row.split()[0] for row in table.splitlines() if row.endswith(" T draw"))
    frame = dict(file_name="draw.so", build_id=build_id(elf), rel_pc=pc,
                 function_name="", function_offset="0x0")
    data = dict(status="ok", backtrace=[frame])
    archive = elf.with_suffix(".zip")
    with ZipFile(archive, "w") as z:
        z.writestr("tombstones/73-100.json", json.dumps(data))
        z.writestr("tombstones/73-100.pb", b"ignored")
        z.writestr("journal.json", b"ignored")
    out = subprocess.check_output([sys.executable, program, archive, "--elf", elf], text=True)
    assert "draw.c:1" in out and "Matched" in out, out
    frame["build_id"] = "wrong"
    report = elf.with_suffix(".json")
    report.write_text(json.dumps(data))
    result = subprocess.run([sys.executable, program, report, "--elf", elf],
                            capture_output=True, text=True)
    assert result.returncode == 1 and "No matching frame" in result.stderr
    assert "draw.c:" not in result.stdout
print("Symbolizer19 OK, ZIP + matched debug ELF and mismatched standalone JSON")
