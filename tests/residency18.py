"""Linux soak companion. Only inspect the child launched here, never export mapping names."""
import csv
import pathlib
import subprocess
import sys
import time

COLUMNS = ("heap", "anonymous", "jit", "file", "shared", "stack")


def totals(pid):
    values = dict.fromkeys(COLUMNS, 0)
    with pathlib.Path(f"/proc/{pid}/smaps").open(errors="replace") as mappings:
        column = None
        for row in mappings:
            head = row.split(None, 1)[0]
            if "-" in head and not head.endswith(":"):
                fields = row.split(maxsplit=5)
                flags = fields[1]
                label = fields[5].strip() if len(fields) > 5 else ""
                if label == "[heap]":
                    column = "heap"
                elif label.startswith("[stack"):
                    column = "stack"
                elif flags.endswith("s"):
                    column = "shared"
                elif label.startswith("/"):
                    column = "file"
                else:
                    column = "jit" if "x" in flags else "anonymous"
            elif head == "Rss:" and column:
                values[column] += int(row.split()[1])
    return values


def run(output, argv):
    # No elevated access, environment capture or attachment to existing processes.
    with open(output, "x", newline="") as data:
        writer = csv.DictWriter(data, fieldnames=("elapsed_s", *COLUMNS), lineterminator="\n")
        writer.writeheader()
        start = time.monotonic()
        with subprocess.Popen(["godot", *argv]) as game:
            while game.poll() is None:
                try:
                    values = totals(game.pid)
                except OSError:
                    return game.wait()
                if sum(values.values()):
                    writer.writerow(dict(elapsed_s=round(time.monotonic()-start, 2), **values))
                    data.flush()
                try:
                    return game.wait(timeout=15)
                except subprocess.TimeoutExpired:
                    continue
            return game.returncode


if __name__ == "__main__":
    sys.exit(run(sys.argv[1], sys.argv[2:]))
