"""Writes data/region.json, the region map around 1700. Coasts, rivers and borders are rough outlines from
longitudes and latitudes, a placeholder until the real topography is derived from elevation data.

Usage: python tools/map/make_placeholder_region.py
The result is always the same. Do not edit the map by hand, change this script instead.
"""
import json
from pathlib import Path

WIDTH, HEIGHT = 240, 180
WEST, EAST, SOUTH, NORTH = 22.6, 39.3, 44.1, 52.4
LEGEND = {"h": "hetmanate", "p": "poland", "z": "zaporizhzhia", "m": "muscovy", "c": "crimea", "o": "ottoman",
          "u": "hungary", "~": "sea", "=": "river", "^": "mountains"}

HETMANATE_EAST = [(33.8, 52.4), (34.2, 51.7), (34.4, 51.2), (34.9, 50.6), (35.0, 50.0), (35.2, 49.6), (35.1, 49.1)]
LANDS = [  # Later ones lie on top.
    ("m", HETMANATE_EAST + [(36.6, 49.1), (38.5, 48.7), (38.2, 47.2), (39.4, 47.1), (39.4, 52.5), (33.8, 52.5)]),
    ("h", HETMANATE_EAST + [(34.5, 48.8), (33.4, 49.05), (32.1, 49.4), (31.4, 49.8), (30.9, 50.2), (30.3, 50.1),
                            (29.9, 50.4), (30.3, 50.7), (30.6, 51.0), (30.6, 51.5), (30.9, 52.0), (30.6, 52.5), (33.8, 52.5)]),
    ("z", [(32.9, 49.12), (30.6, 48.9), (30.8, 48.1), (31.6, 47.5), (34.0, 47.3), (38.2, 47.2), (38.5, 48.7),
           (36.6, 49.1), (35.1, 49.1), (34.5, 48.8), (33.4, 49.05)]),
    ("c", [(29.2, 47.9), (30.8, 48.1), (31.6, 47.5), (34.0, 47.3), (38.2, 47.2), (39.4, 47.1), (39.4, 44.0), (30.0, 44.0), (30.3, 46.2)]),
    ("o", [(25.0, 47.8), (25.4, 48.1), (26.3, 48.4), (27.6, 48.4), (28.6, 48.1), (29.2, 47.9), (29.8, 46.8), (30.3, 46.2),
           (30.3, 44.0), (25.5, 44.0), (25.6, 46.5)]),
    ("u", [(22.5, 49.0), (23.6, 48.5), (24.6, 48.0), (25.0, 47.8), (25.6, 46.5), (25.5, 44.0), (22.5, 44.0)]),
    ("~", [(29.6, 44.0), (29.7, 45.2), (30.3, 46.0), (30.75, 46.5), (31.5, 46.6), (32.0, 46.45), (31.9, 46.2), (32.8, 46.05),
           (33.6, 46.1), (33.0, 45.7), (32.5, 45.35), (33.3, 45.2), (33.6, 44.95), (33.4, 44.55), (34.0, 44.4), (34.8, 44.75),
           (35.4, 45.0), (36.4, 45.05), (36.9, 45.05), (37.6, 44.65), (38.4, 44.3), (38.6, 44.0)]),
    ("~", [(36.5, 45.35), (35.4, 45.3), (35.0, 45.7), (34.85, 46.15), (35.4, 46.4), (36.7, 46.7), (37.5, 47.05), (38.6, 47.2),
           (39.4, 47.1), (38.8, 46.8), (38.0, 46.6), (37.9, 46.1), (37.6, 45.6), (37.0, 45.35)]),
]
MOUNTAINS = [(22.8, 49.0), (23.6, 48.6), (24.5, 48.1), (25.0, 47.6), (25.5, 46.8), (25.7, 46.0), (25.3, 45.5), (24.0, 45.5)]
RIVERS = [  # Width in tiles and course. The Dnipro is the river before the reservoirs.
    (2, [(30.4, 52.5), (30.8, 52.0), (30.5, 51.3), (30.55, 50.45), (31.4, 49.8), (32.06, 49.44), (32.9, 49.12), (33.4, 49.05),
         (34.3, 48.75), (35.0, 48.5), (35.2, 48.1), (35.1, 47.8), (34.6, 47.55), (34.1, 47.55), (33.6, 47.1), (33.3, 46.8),
         (32.6, 46.63), (31.9, 46.55)]),
    (1, [(30.55, 50.55), (31.3, 51.45), (32.3, 51.55), (32.9, 51.9), (33.5, 52.5)]),  # Desna
    (1, [(30.5, 51.2), (29.2, 51.9), (27.0, 52.1), (25.0, 52.0)]),  # Prypiat
    (1, [(27.0, 49.5), (28.5, 49.2), (29.8, 48.2), (30.8, 48.0), (31.6, 47.4), (31.97, 46.95), (31.9, 46.6)]),  # Southern Bug
    (1, [(23.0, 49.5), (24.7, 49.1), (26.5, 48.55), (27.8, 48.4), (28.9, 47.9), (29.6, 47.0), (30.4, 46.2)]),  # Dniester
    (1, [(35.3, 50.6), (34.9, 50.0), (34.62, 49.6), (34.1, 48.95)]),  # Vorskla
    (1, [(35.9, 49.25), (35.2, 49.1), (34.6, 48.75)]),  # Oril
    (1, [(36.9, 50.5), (36.7, 49.8), (37.3, 49.1), (38.4, 48.9), (39.4, 48.5)]),  # Donets
    (1, [(36.8, 48.7), (35.2, 48.5)]),  # Samara
]
LABELS = [  # Text key, kind, longitude, latitude
    ("REGION_HETMANATE", "land", 32.9, 50.6), ("REGION_POLAND", "land", 27.2, 50.4), ("REGION_ZAPORIZHZHIA", "land", 33.0, 48.25),
    ("REGION_MUSCOVY", "land", 37.2, 51.3), ("REGION_CRIMEA", "land", 35.6, 46.95), ("REGION_OTTOMAN", "land", 27.6, 46.6),
    ("REGION_HUNGARY", "land", 24.0, 46.9), ("REGION_BLACK_SEA", "sea", 31.3, 45.2), ("REGION_AZOV", "sea", 36.6, 46.1),
    ("REGION_KYIV", "town", 30.52, 50.45), ("REGION_CHERNIHIV", "town", 31.29, 51.49), ("REGION_BATURYN", "town", 32.88, 51.34),
    ("REGION_LVIV", "town", 24.03, 49.84), ("REGION_LUTSK", "town", 25.33, 50.75), ("REGION_KAMIANETS", "town", 26.58, 48.68),
    ("REGION_BILA_TSERKVA", "town", 30.12, 49.80), ("REGION_CHYHYRYN", "town", 32.66, 49.08), ("REGION_KHARKIV", "town", 36.23, 49.99),
    ("REGION_CHORTOMLYK", "sich", 34.15, 47.60), ("REGION_OCHAKIV", "town", 31.55, 46.61), ("REGION_BAKHCHYSARAI", "town", 33.86, 44.75),
]
START_PLACES = {"dykanka": (34.53, 49.82), "poltava": (34.55, 49.59), "khortytsia": (35.1, 47.83)}


def to_tile(longitude, latitude):
    return (longitude - WEST) / (EAST - WEST) * WIDTH, (NORTH - latitude) / (NORTH - SOUTH) * HEIGHT


def contains(polygon, x, y):
    inside = False
    for (x1, y1), (x2, y2) in zip(polygon, polygon[1:] + polygon[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            inside = not inside
    return inside


def draw_line(tiles, points, width, mark, may_cover):
    points = [to_tile(*point) for point in points]
    for (x1, y1), (x2, y2) in zip(points, points[1:]):
        steps = int(max(abs(x2 - x1), abs(y2 - y1)) * 2) + 1
        for i in range(steps + 1):
            x, y = x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps
            for dx in range(width):
                column, row = int(x) + dx, int(y)
                if 0 <= column < WIDTH and 0 <= row < HEIGHT and tiles[row][column] in may_cover:
                    tiles[row][column] = mark


tiles = [["p"] * WIDTH for _ in range(HEIGHT)]
for mark, outline in LANDS:
    polygon = [to_tile(*point) for point in outline]
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if contains(polygon, x + 0.5, y + 0.5):
                tiles[y][x] = mark
lands = "hpzmcou"
points = [to_tile(*point) for point in MOUNTAINS]
for (x1, y1), (x2, y2) in zip(points, points[1:]):
    for i in range(5):  # Peaks in two rows
        for shift in (0, 5):
            x, y = int(x1 + (x2 - x1) * i / 5) + shift, int(y1 + (y2 - y1) * i / 5) + (i % 2) * 2
            for row in range(3):
                for column in range(-row, row + 1):
                    if 0 <= x + column < WIDTH and 0 <= y + row < HEIGHT and tiles[y + row][x + column] in lands:
                        tiles[y + row][x + column] = "^"
for width, course in RIVERS:
    draw_line(tiles, course, width, "=", lands)


def record(longitude, latitude):
    x, y = to_tile(longitude, latitude)
    return {"x": int(x), "y": int(y)}


region = {
    "legend": LEGEND,
    "labels": [{"text": text, "kind": kind, **record(x, y)} for text, kind, x, y in LABELS],
    "start_places": [{"id": id, **record(*position)} for id, position in START_PLACES.items()],
    "rows": ["".join(row) for row in tiles],
}
target = Path(__file__).resolve().parents[2] / "data" / "region.json"
target.write_bytes((json.dumps(region, indent="\t") + "\n").encode("utf-8"))
