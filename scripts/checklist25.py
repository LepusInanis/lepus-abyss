"""Cross-check exported card results, mechanics probes, real purchases and image readbacks.

Use --baseline only with a local copy of the owner's input; it is never copied.
"""
import argparse
import csv
import json
import math
from collections import Counter
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--baseline", type=Path)
    args = parser.parse_args()
    folder = args.run
    suite = {}
    raw = {}
    for test in ("core25", "schools23", "field_deltas23", "trade_schools23b", "home_schools23b"):
        log = (folder / f"{test}.txt").read_text()
        assert "ERROR:" not in log
        for line in log.splitlines():
            if not line.startswith("PAIR "):
                continue
            node, n, a, b, _, _ = json.loads(line[5:])
            assert (node, n) not in raw and a != b
            raw[node, n] = (a, b)
            suite[node, n] = test
    access = json.loads((folder / "access.json").read_text())
    routes = {(k, r): (links, cost, desc) for k, r, links, cost, desc in access}
    with (folder / "compare-final.csv").open() as f:
        art = {(r["id"], int(r["rank"])): r for r in csv.DictReader(f)}
    assert len(art) == len(raw) == len(routes) == 541
    assert raw.keys() == routes.keys() == art.keys()
    if args.baseline:
        base = json.loads(args.baseline.read_text())["rows"]
        assert len(base) == len(raw)
        assert {(r["id"], r["rank"]) for r in base} == raw.keys()
    renders = json.loads((folder / "reels-final.json").read_text())
    assert len(renders) == 541
    log = (folder / "final-reels25.log").read_text()
    assert "REELS [true, 541, 630," in log and "REELS DONE 541 unchanged true" in log
    assert "ERROR:" not in log
    rows = []
    observed = set()
    for k, r, track, title, kind, desc, metric, subject, a, b, action, other in renders:
        key = k, r
        assert key not in observed and a != b
        observed.add(key)
        req, cost, source = routes[key]
        assert cost == 1 and desc == source
        # The only transformations permitted between signal and display are
        # normalised percentages, booleans and rounding to six decimal places.
        if metric == "Сход":
            # The fishing state records a reason for failure, empty on success.
            assert k in ("an_reeds", "an_soft")
            assert all(isinstance(x, str) and bool(x) is y
                       for x, y in zip(raw[key], (a, b))), key
        elif k in {"field_bestiary", "field_terrace", "field_campnote"}:
            assert all(bool(x) is y for x, y in zip(raw[key], (a, b))), key
        else:
            factors = (1, 100) if metric.endswith(", %") else (1,)
            assert any(all(math.isclose(float(x) * factor, float(y), abs_tol=0.0000006)
                           for x, y in zip(raw[key], (a, b))) for factor in factors), key
        change = int(art[key]["changed"])
        rows.append(dict(id=k, rank=r, track=track, name=title, type=kind, requires_any=req, cost=cost,
                         status="measured" if change else "captions_only_at_sample",
                         scenario=desc, metric=metric, subject=subject, before=a, after=b,
                         preview=dict(action=action, other=other, seconds=4.8, frames_checked=24),
                         evidence=dict(mechanics="tests/"+suite[key]+".gd", raw=raw[key],
                                       changed_samples=change, inner_samples=int(art[key]["changed_body"]))))
    distinct = {r["id"]: r["track"] for r in rows}
    assert observed == raw.keys() and len(distinct) == 520
    assert len(set(distinct.values())) == 13 and set(Counter(distinct.values()).values()) == {40}
    report = dict(nodes=len(distinct), ranks=len(rows), titles=len({r["name"] for r in rows}),
                  methods=["tests/access25.gd", "tests/reels25.gd", "tests/picture25.gd"],
                  status=Counter(r["status"] for r in rows), rows=rows)
    print("Roster", report["nodes"], report["ranks"], report["titles"], report["status"])
    print("Sources", Counter(suite.values()))
    args.output.write_text(json.dumps(report, ensure_ascii=False, indent=1) + "\n")


if __name__ == "__main__":
    main()
