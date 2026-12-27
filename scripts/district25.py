#!/usr/bin/env python3
"""Summarise matched district25 samples. No time trimming or outlier rejection."""
import argparse
import csv
from collections import defaultdict
from math import ceil
from pathlib import Path


def percentile(rows, field, quantile, unit=1):
    values = sorted(float(r[field]) for r in rows)
    return round(values[ceil(quantile * len(values)) - 1] / unit, 3)


def summary(rows):
    steady = [r for r in rows if int(r["sample"]) >= 0]
    entry = [r for r in rows if int(r["sample"]) == -6]
    doors = [r for r in entry if int(r["doorway_us"])]
    result = dict(samples=len(steady), transfers=len(entry))
    for label, p in [("p50", .50), ("p95", .95), ("p99", .99), ("max", 1)]:
        result[label + "_ms"] = percentile(steady, "frame_us", p, 1000)
    for ms in (50, 100):
        result[f"over_{ms}"] = sum(int(r["frame_us"]) > ms * 1000 for r in steady)
    for part in ("scene", "sim", "hud", "stream", "npc"):
        result[part + "_p95_ms"] = percentile(steady, part + "_us", .95, 1000)
    for key in ("calls", "triangles", "objects", "chunks", "npcs", "nodes"):
        result[key + "_p50"] = int(percentile(steady, key, .5))
    result["entrance_max_ms"] = percentile(entry, "frame_us", 1, 1000)
    result["doorway_max_ms"] = percentile(doors, "doorway_us", 1, 1000) if doors else ""
    result["all_frames_max_ms"] = percentile(rows, "frame_us", 1, 1000)
    result["all_frames_over_100"] = sum(int(r["frame_us"]) > 100000 for r in rows)
    result["queue_max"] = int(percentile(rows, "pending", 1))
    result["rss_max_mib"] = percentile(rows, "rss_kib", 1, 1024)
    for part in ("heap", "gpu", "texture", "buffer"):
        result[part + "_max_mib"] = percentile(rows, part + "_bytes", 1, 1024 * 1024)
    for key in ("scene", "stream", "npc"):
        result[key + "_all_max_ms"] = percentile(rows, key + "_us", 1, 1000)
    cpu = [r for r in steady if float(r.get("cpu_us", "-1")) >= 0]
    for label, p in [("p50", .50), ("p95", .95), ("p99", .99)]:
        result[f"cpu_{label}_ms"] = percentile(cpu, "cpu_us", p, 1000) if cpu else ""
    return result


def compare(group, before, after):
    paired = defaultdict(lambda: [[], []])
    keys = None
    for i, path in enumerate([before, after]):
        with Path(path).open(encoding="utf-8") as f:
            current = []
            for row in csv.DictReader(f):
                place, lap = row["place"], row["pass"]
                current.append((place, lap, row["sample"], row["style"]))
                for name in (place, "TOTAL"):
                    for run in (lap, "both"):
                        paired[name, run][i].append(row)
            if (not current or len(current) != len(set(current)) or
                    (keys is not None and keys != current)):
                raise ValueError(f"{group} has missing or unpaired samples")
            keys = current
    for place, lap in sorted(paired):
        for version, rows in zip(("dev.3", "dev.4"), paired[place, lap]):
            yield dict(run=group, place=place, lap=lap, version=version, **summary(rows))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--pair", nargs=3, action="append", required=True,
                        metavar=("LABEL", "BASELINE", "CANDIDATE"))
    args = parser.parse_args()
    rows = [r for pair in args.pair for r in compare(*pair)]
    with args.output.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    main()
