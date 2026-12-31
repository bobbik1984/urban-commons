"""Build a 2D offline map layer from the three local GIS files (Shapely 2.1+, pyproj)."""
import json
from pathlib import Path
from pyproj import Transformer
from shapely import constrained_delaunay_triangles, union_all
from shapely.affinity import rotate, translate
from shapely.geometry import shape, box
from shapely.geometry.polygon import orient
from shapely.ops import transform

root = Path(__file__).resolve().parent
site = root.parents[2] / "references/bryant-park/site"
tr = Transformer.from_crs(4326, 32618, always_xy=True)
region = box(-310, -255, 370, 255)
block = box(-88, -75, 205, 76)
result = dict(buildings=[], roads=[], walks=[], trees=[], subway=[], bus=[],
              sources=["NYC Open Data OTI", "MTA 2024", "OpenStreetMap contributors ODbL"])
surfaces = {"NYC_ROAD": [], "NYC_WALK": []}


def polygons(g):
    if g.is_empty or g.area < 0.04:
        return
    if g.geom_type == "Polygon":
        yield orient(g, 1)
    elif hasattr(g, "geoms"):
        for part in g.geoms:
            yield from polygons(part)


def point(pt):
    return [round(v, 3) for v in pt[:2]]


def outline(poly):
    rings = [poly.exterior, *poly.interiors]
    return [[point(p) for p in r.coords[:-1]] for r in rings]


def cap(poly):
    return [[point(p) for p in t.exterior.coords[:3]]
            for t in constrained_delaunay_triangles(poly).geoms]


for source in ["NYC", "MTA", "OSM"]:
    features = json.loads((site / (source + ".geojson")).read_text(encoding="utf-8"))["features"]
    for feature in features:
        p = feature["properties"]
        k = p["layer"]
        if k not in (*surfaces, "NYC_BLDG", "MTA_ENTRY", "OSM_TREE", "OSM_BUS", "OSM_PARK"):
            continue
        g = rotate(translate(transform(tr.transform, shape(feature["geometry"])),
                             -585800, -4511920), 28.45, origin=(0, 0))
        if not region.intersects(g):
            continue
        if k == "OSM_PARK":
            park = g
        elif k in surfaces:
            surfaces[k].append(g.intersection(region))
        elif k == "NYC_BLDG" and not block.contains(g.centroid):
            for poly in polygons(g.simplify(.11)):
                result["buildings"].append([p["id"], p["height_m"], int(p["year"] or 0),
                                            outline(poly), cap(poly), point(poly.representative_point().coords[0])])
        elif k == "MTA_ENTRY" and str(p["complex_id"]) == "609":
            result["subway"].append([*point(g.coords[0]), p["type"], p["station"]])
        elif k == "OSM_BUS" and g.distance(block) < 30:
            result["bus"].append(point(g.coords[0]))
    if source == "OSM":
        for f in features:
            if f["properties"]["layer"] == "OSM_TREE":
                pt = rotate(translate(transform(tr.transform, shape(f["geometry"])),
                                      -585800, -4511920), 28.45, origin=(0, 0))
                if not park.contains(pt):
                    result["trees"].append(point(pt.coords[0]))

for k, target in [("NYC_ROAD", "roads"), ("NYC_WALK", "walks")]:
    for poly in polygons(union_all(surfaces[k]).simplify(.08)):
        result[target].append([outline(poly), cap(poly)])
result["records"] = len(set(b[0] for b in result["buildings"]))
print("Exterior buildings", result["records"], "pieces", len(result["buildings"]),
      "trees", len(result["trees"]), "MTA", len(result["subway"]), "bus", len(result["bus"]))
assert len(result["subway"]) == 14 and result["records"] > 120
(root / "district-data.js").write_text(
    "const districtMap=" + json.dumps(result, separators=(",", ":"), allow_nan=False) + ";\n",
    encoding="utf-8")
