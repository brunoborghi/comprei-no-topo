"""Validate raw measurements and write a Markdown percentile table."""
import itertools
import json
import math
import sys
from pathlib import Path

OPS = ("render", "select", "zoom", "pan", "resize", "mask")


def percentiles(samples, scale=1):
    if not samples or not all(math.isfinite(x) and x >= 0 for x in samples):
        raise ValueError("Invalid sample")
    values = sorted(samples)
    return " / ".join(
        f"{values[math.ceil(q * len(values)) - 1] / scale:.1f}" for q in (0.5, 0.95)
    )


def table(path):
    expected = set(itertools.product(("flChart", "graphic"), (365, 3650, 50000), (4, 8, 12)))
    print("| Motor | N | Gráficos | Exibir | Selecionar | Zoom | Pan | Resize | Ocultar | RAF | Heap MiB |")
    print("|" + "---|" * 11)
    for line in path.read_text().splitlines():
        row = json.loads(line)
        key = row["engine"], row["points"], row["charts"]
        expected.remove(key)
        cells = list(map(str, key))
        for op in OPS:
            samples = row["us"][op]
            if len(samples) != 20:
                raise ValueError((key, op))
            cells.append(percentiles(samples, 1000))
        cells.append(percentiles(row["raf_ms"]))
        cells.append(f'{row["heap_after_gc"] / 1048576:.1f}')
        print("| " + " | ".join(cells) + " |")
    if expected:
        raise ValueError(f"Missing cases {expected}")


if __name__ == "__main__":
    table(Path(sys.argv[1]))
