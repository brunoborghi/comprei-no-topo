"""Collect synthetic profile samples from the dedicated CI emulator only."""
import itertools
import json
import math
import os
import re
import subprocess
from pathlib import Path

APP = 'dev.compreinotopo.chart_bench'
OPS = ('render', 'select', 'zoom', 'pan', 'resize', 'mask')


def collect():
    # The benchmark pauses between cases. Sample process memory outside its
    # timed loop, once per case. PSS includes code, VM, native and graphics.
    with subprocess.Popen(
        ['adb', 'logcat', '-v', 'raw', '-s', 'flutter'],
        stdout=subprocess.PIPE, text=True
    ) as log, open('metrics.jsonl', 'w') as output:
        try:
            for line in log.stdout:
                if 'CNT002_DONE' in line:
                    return
                if 'CNT002 {' not in line:
                    continue
                row = json.loads(line.split('CNT002 ', 1)[1])
                info = subprocess.check_output(
                    ['adb', 'shell', 'dumpsys', 'meminfo', APP], text=True, timeout=10
                )
                match = re.search(r'TOTAL PSS:\s*(\d+)', info)
                row['pss_kib'] = int(match[1]) if match else None
                print(json.dumps(row), file=output, flush=True)
                print(row['engine'], row['points'], row['charts'], flush=True)
        finally:
            log.terminate()
    raise RuntimeError('missing CNT002_DONE')


def summarize(rows):
    expected = set(itertools.product(('flChart', 'graphic'), (365, 3650, 50000), (4, 8, 12)))
    report = ['### CNT-002 · Android emulator · profile',
              'End-of-frame latency in ms (P50 / P95, nearest rank). PSS after each case.',
              '| engine | points | charts | ' + ' | '.join(OPS) + ' | PSS MiB |',
              '|' + '---|' * (len(OPS) + 4)]
    for row in rows:
        key = row['engine'], row['points'], row['charts']
        expected.remove(key)
        cells = list(map(str, key))
        for op in OPS:
            values = sorted(row['us'][op])
            if len(values) != 20 or not all(isinstance(v, int) and v >= 0 for v in values):
                raise ValueError((key, op))
            cells.append(' / '.join(f'{values[math.ceil(p * len(values)) - 1] / 1000:.2f}'
                                    for p in (.5, .95)))
        cells.append(f"{row['pss_kib'] / 1024:.1f}" if row.get('pss_kib') else 'N/D')
        report.append('| ' + ' | '.join(cells) + ' |')
    if expected:
        raise ValueError(f'Missing cases {expected}')
    return '\n'.join(report) + '\n'


if __name__ == '__main__':
    collect()
    report = summarize(map(json.loads, Path('metrics.jsonl').read_text().splitlines()))
    print(report)
    with open(os.environ['GITHUB_STEP_SUMMARY'], 'a') as summary:
        summary.write(report)
