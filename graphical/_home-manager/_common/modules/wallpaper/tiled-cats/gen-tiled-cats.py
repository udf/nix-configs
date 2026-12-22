#!/usr/bin/env python3
"""Generate the tiled cats layer SVG from an svgo-cleaned cat tile.

Reads the tile svg from --input and writes the layer svg to --output,
placing one <use> per position of the sheared cat lattice on a
--width x --height canvas with tiles scaled by --scale, so the
rasterizer needs no resize step.

Placements are emitted directly rather than via an SVG <pattern>: the
lattice is sheared and its shift percentages are decimal approximations,
so no exactly-axis-aligned pattern supercell exists; tiling one would
introduce residual drift and double-draw cats in bands.
"""

import argparse
import sys
import xml.etree.ElementTree as ET

SVG_NS = "http://www.w3.org/2000/svg"
XLINK_NS = "http://www.w3.org/1999/xlink"

ET.register_namespace("", SVG_NS)
ET.register_namespace("xlink", XLINK_NS)

# legacy tiled-cats.svg viewBox size
CANVAS = 1333.5

# pixels the native rendering maps CANVAS units onto at scale=1
NATIVE_PX = 5040.0

# stagger shifts as percentages of the tile document size, from the
# "Tiled clones shift" note in the legacy tiled-cats.svg
ROW_X_PCT = -14.777
ROW_Y_PCT = -39.470
COL_X_PCT = -19.430
COL_Y_PCT = -1.585

# conservative reach of one tile's content past its anchor, in native px
TILE_REACH_PX = 100.0


def extract_tile_inner(text: str) -> tuple[float, float, str, str]:
  """Split an svgo-cleaned tile svg into (tile_w, tile_h, hoisted defs, body)."""
  root = ET.fromstring(text)
  _, _, tile_w, tile_h = (float(v) for v in root.attrib["viewBox"].split())
  defs_parts = []
  body_parts = []
  for child in root:
    tag = child.tag.split("}", 1)[-1]
    if tag == "defs":
      defs_parts.append(ET.tostring(child, encoding="unicode"))
    else:
      body_parts.append(ET.tostring(child, encoding="unicode"))
  return tile_w, tile_h, "\n    ".join(defs_parts), "\n".join(body_parts)


def lattice_basis(tile_w: float, tile_h: float):
  """Lattice basis (v1 = row step, v2 = neighbor column step), canvas units."""
  v1 = (ROW_X_PCT / 100.0 * tile_w, (100.0 + ROW_Y_PCT) / 100.0 * tile_h)
  v2 = ((100.0 + COL_X_PCT) / 100.0 * tile_w, COL_Y_PCT / 100.0 * tile_h)
  return v1, v2


def main() -> None:
  parser = argparse.ArgumentParser(description=__doc__)
  parser.add_argument("--width", type=int, required=True, help="output canvas width in pixels")
  parser.add_argument("--height", type=int, required=True, help="output canvas height in pixels")
  parser.add_argument(
    "--scale", type=float, default=1.0, help="tile scale factor (1.0 = native size)"
  )
  parser.add_argument("--input", required=True, help="path to the svgo-cleaned tile svg")
  parser.add_argument("--output", required=True, help="path to write the layer svg to")
  args = parser.parse_args()

  with open(args.input, encoding="utf-8") as f:
    tile_w, tile_h, hoisted_defs, tile_body = extract_tile_inner(f.read())

  units_per_px = CANVAS / (NATIVE_PX * args.scale)

  # visible window, centered on the native canvas so scale=1 reproduces
  # the legacy center-crop framing
  cx = cy = CANVAS / 2.0
  x_lo, x_hi = cx - args.width / 2.0 * units_per_px, cx + args.width / 2.0 * units_per_px
  y_lo, y_hi = cy - args.height / 2.0 * units_per_px, cy + args.height / 2.0 * units_per_px

  v1, v2 = lattice_basis(tile_w, tile_h)
  print(
    f"lattice basis (canvas units): v1={v1[0]:.4f},{v1[1]:.4f} "
    f"v2={v2[0]:.4f},{v2[1]:.4f}",
    file=sys.stderr
  )

  reach = TILE_REACH_PX * units_per_px
  span_x = max(cx - x_lo, x_hi - cx) + reach
  span_y = max(cy - y_lo, y_hi - cy) + reach
  # v1's row step is the smallest basis component, so it bounds both axes
  n = int(max(span_x, span_y) / min(abs(v1[0]), abs(v1[1]))) + 2

  uses = []
  for i in range(-n, n + 1):
    for j in range(-n, n + 1):
      x = i * v1[0] + j * v2[0]
      y = i * v1[1] + j * v2[1]
      # skip placements whose content cannot reach the window
      if (x_lo - reach <= x <= x_hi + reach and y_lo - reach <= y <= y_hi + reach):
        uses.append(f'    <use xlink:href="#cat-tile" '
                    f'x="{x:.4f}" y="{y:.4f}"/>')

  svg = f"""<?xml version="1.0" encoding="UTF-8"?>
<svg width="{args.width}" height="{args.height}" viewBox="{x_lo:.4f} {y_lo:.4f} {x_hi - x_lo:.4f} {y_hi - y_lo:.4f}" version="1.1"
     xmlns="{SVG_NS}"
     xmlns:xlink="{XLINK_NS}">
  <defs>
    {hoisted_defs}
    <g id="cat-tile">
{tile_body}
    </g>
  </defs>
{chr(10).join(uses)}
</svg>
"""
  with open(args.output, "w", encoding="utf-8") as f:
    f.write(svg)
  print(f"wrote {len(uses)} placements to {args.output}", file=sys.stderr)


if __name__ == "__main__":
  main()
