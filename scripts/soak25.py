"""Write public per-minute counters. No device logs, file names or save data."""
import argparse
import csv
import json
import re
from pathlib import Path


def counters(profile, filename):
    text = filename.read_text()
    assert 'ERROR:' not in text and 'SCRIPT ERROR' not in text
    end = re.search(r'^LONG_END world=([\d.]+) wall=([\d.]+) issues=$', text, re.M)
    assert end and float(end[2]) >= 1800, 'No complete 30-minute session'
    minutes = []
    gameplay = []
    swaps = 0
    phase = None
    for line in text.splitlines():
        if line.startswith('MINUTE '):
            _, n, level, detail, frames = line.split(' ', 4)
            count = json.loads(frames)
            assert int(n) == len(minutes)
            minutes.append(dict(profile=profile, minute=n, selected=level, detail=detail,
                                B=count.get('B', 0), C=count.get('C', 0)))
        if line.startswith('SAMPLE '):
            row = json.loads(line[7:])
            assert row['signal_links'] == 1
            # endurance24 samples once per wall minute. long23 also calls
            # sample() immediately before PLAY23, per simulated minute.
            if 'sec' not in minutes[-1]:
                minutes[-1].update(row)
            else:
                assert phase is None
                phase = row
        if line.startswith('PLAY23 '):
            game = json.loads(line[7:])
            assert game.pop('error') == '' and phase
            game['depths'] = json.dumps(game['depths'], sort_keys=True)
            gameplay.append(dict(profile=profile, **game, **{'sample_'+k:v for k,v in phase.items()}))
            phase = None
        if line.startswith('HOT25 '):
            assert line.split()[-1] == '0'
            swaps += 1
    assert len(minutes) == 31 and minutes[-1]['sec'] >= 1800
    assert gameplay[-1]['saves'] >= 14 and swaps >= 8
    for n in (5, 10, 15, 20, 25, 30):
        r = minutes[n]
        print(profile, n, round(r['rss_kib']/1024, 1), round(r['gpu']/2**20, 1),
              r['nodes'], r['chunks'], r['theme'], r['x'])
    print(profile, 'game/wall', *end.groups(), 'hot', swaps, 'HWM', max(g['peak_kib'] for g in gameplay)/1024,
          'frames', sum(g['frames'] for g in gameplay), 'worst ms', max(g['frame_ms_max'] for g in gameplay))
    print(gameplay[-1])
    return minutes, gameplay


def write(path, rows):
    with path.open('w', newline='') as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0].keys(), lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument('medium', type=Path)
    parser.add_argument('ultra', type=Path)
    args = parser.parse_args()
    a, b = counters('MEDIUM', args.medium)
    c, d = counters('ULTRA', args.ultra)
    write(args.output/'soak25.csv', a+c)
    write(args.output/'intervals25.csv', b+d)
