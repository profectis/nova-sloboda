"""Writes data/maps/dykanka.json, a placeholder until the real terrain is derived from elevation data.

Usage: python tools/map/make_placeholder_dykanka.py
The result is always the same. Do not edit the map by hand, change this script instead.
"""
import json
import math
from pathlib import Path

WIDTH, HEIGHT = 40, 24
LEGEND = {".": "meadow", "T": "forest", "~": "water", "=": "road"}
FORESTS = [(4, 4, 6.5, 4.5), (22, 2, 4.5, 2.8), (8, 21, 6.0, 3.2), (37, 18, 3.2, 5.5)]  # x, y, radius x, radius y


def tile(x, y):
    stream = 31 + 2.2 * math.sin(y / 4.0)
    road = 12 + 1.6 * math.sin(x / 6.0)
    if round(road) == y:
        return "="  # The road crosses the stream at a ford.
    if stream <= x < stream + 2:
        return "~"
    for cx, cy, rx, ry in FORESTS:
        edge = 1 + 0.18 * math.sin(x * 2.3 + y * 1.7)
        if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < edge:
            return "T"
    return "."


rows = ["".join(tile(x, y) for x in range(WIDTH)) for y in range(HEIGHT)]
target = Path(__file__).resolve().parents[2] / "data" / "maps" / "dykanka.json"
target.write_bytes((json.dumps({"legend": LEGEND, "rows": rows}, indent="\t") + "\n").encode("utf-8"))
