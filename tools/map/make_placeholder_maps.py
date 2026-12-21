"""Writes the settlement maps in data/maps/, placeholders until the real terrain is derived from elevation data.

Usage: python tools/map/make_placeholder_maps.py
The result is always the same. Do not edit the maps by hand, change this script instead.
"""
import json
import math
from pathlib import Path

LEGEND = {".": "meadow", "T": "forest", "~": "water", "=": "road"}


def in_forest(x, y, forests):
    """Forests are ellipses with a ragged edge: x, y, radius x, radius y"""
    edge = 1 + 0.18 * math.sin(x * 2.3 + y * 1.7)
    return any(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < edge for cx, cy, rx, ry in forests)


def dykanka(x, y):
    """A clearing between forests, with a stream."""
    stream = 31 + 2.2 * math.sin(y / 4.0)
    if round(12 + 1.6 * math.sin(x / 6.0)) == y:
        return "="  # The road crosses the stream at a ford.
    if stream <= x < stream + 2:
        return "~"
    return "T" if in_forest(x, y, [(4, 4, 6.5, 4.5), (22, 2, 4.5, 2.8), (8, 21, 6.0, 3.2), (37, 18, 3.2, 5.5)]) else "."


def poltava(x, y):
    """Open land above the Vorskla, forest mostly on the other bank."""
    river = 29 + 2.6 * math.sin(y / 5.0 + 1.0)
    if round(14 + 1.3 * math.sin(x / 7.0 + 2.0)) == y:
        return "="
    if river <= x < river + 3:
        return "~"
    return "T" if in_forest(x, y, [(37, 5, 4.5, 6.0), (36, 22, 4.0, 5.0), (5, 3, 5.5, 3.0), (13, 24, 5.0, 2.6)]) else "."


def khortytsia(x, y):
    """An island: the narrow Old Dnipro in the west, the main river in the east."""
    west = 5 + 1.6 * math.sin(y / 5.0)
    east = 33 + 2.0 * math.sin(y / 6.0 + 2.0)
    if x < 20 and round(13 + 1.2 * math.sin(x / 5.0)) == y:
        return "="  # The only way to the bank
    if west <= x < west + 3 or east <= x:
        return "~"
    if x < west:
        return "T" if in_forest(x, y, [(0, 3, 3.0, 5.0), (0, 23, 3.0, 5.0)]) else "."
    return "T" if in_forest(x, y, [(13, 3, 4.5, 2.6), (26, 5, 4.0, 3.4), (12, 23, 4.0, 2.8), (28, 21, 3.4, 3.4)]) else "."


for name, tile, width, height in (("dykanka", dykanka, 40, 24), ("poltava", poltava, 42, 27), ("khortytsia", khortytsia, 40, 27)):
    rows = ["".join(tile(x, y) for x in range(width)) for y in range(height)]
    target = Path(__file__).resolve().parents[2] / "data" / "maps" / (name + ".json")
    target.write_bytes((json.dumps({"legend": LEGEND, "rows": rows}, indent="\t") + "\n").encode("utf-8"))
