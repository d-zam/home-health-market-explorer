"""Turn the Census county shapefile into ready-to-draw outlines, one group per state.

You only need this if county boundaries change. It needs geopandas:
    python -m pip install geopandas
Download cb_2024_us_county_20m.zip from census.gov (Cartographic Boundary Files, 2024)
and put it in data/raw first.
"""

import json
import sys
from pathlib import Path

import geopandas as gpd

SOURCE = sys.argv[1] if len(sys.argv) > 1 else "data/raw/cb_2024_us_county_20m.zip"
OUTPUT_FILE = Path("docs/data/county_shapes.json")
SIZE = 1000  # the longer side of each state's map

# Alaska and Hawaii need their own flat-map projection. Others get one centered on the state.
PROJECTIONS = {"AK": "EPSG:3338"}


def flat_projection(shapes):
    """A conic projection centered on the state, so it isn't stretched or tilted."""
    west, south, east, north = shapes.total_bounds
    middle = (west + east) / 2
    return (
        f"+proj=aea +lat_1={south + (north - south) / 6} +lat_2={north - (north - south) / 6} "
        f"+lat_0={(south + north) / 2} +lon_0={middle} +datum=NAD83 +units=m"
    )


def to_path(geometry, left, top, scale):
    """Write a county's outline as an SVG path."""
    parts = []
    for polygon in getattr(geometry, "geoms", [geometry]):
        for ring in [polygon.exterior, *polygon.interiors]:
            points = [f"{(x - left) * scale:.1f} {(top - y) * scale:.1f}" for x, y in ring.coords[:-1]]
            parts.append("M" + "L".join(points) + "z")
    return "".join(parts)


def main():
    counties = gpd.read_file(SOURCE)
    states = {}
    for state, shapes in counties.groupby("STUSPS"):
        shapes = shapes.to_crs(PROJECTIONS.get(state) or flat_projection(shapes))
        left, bottom, right, top = shapes.total_bounds
        scale = SIZE / max(right - left, top - bottom)
        states[state] = {
            "width": round((right - left) * scale),
            "height": round((top - bottom) * scale),
            "counties": {
                row.GEOID: to_path(row.geometry, left, top, scale) for row in shapes.itertuples()
            },
        }
    OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT_FILE.write_text(json.dumps(states, separators=(",", ":")))
    print(f"Saved {sum(len(s['counties']) for s in states.values())} counties in {len(states)} states to {OUTPUT_FILE}")


if __name__ == "__main__":
    main()
