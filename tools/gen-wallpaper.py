#!/usr/bin/env python3
"""Generates the Neon HUD wallpaper (theme/backgrounds/1-neon-grid.png).

Writes an SVG to stdout; rasterise it with:

    python3 tools/gen-wallpaper.py > /tmp/neon.svg
    rsvg-convert -w 2560 -h 1440 /tmp/neon.svg -o theme/backgrounds/1-neon-grid.png

The shipped PNG came from exactly this script; edit the constants below to
make a different grid, horizon or HUD ring layout.
"""
import math
import random

W, H = 2560, 1440
HORIZON = 1010
VPX = W / 2
CYAN = "#00e5ff"
MAGENTA = "#ff2bd6"
VIOLET = "#7a5cff"

random.seed(7)

parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">']

parts.append("<defs>")
parts.append(
    '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">'
    '<stop offset="0%" stop-color="#03050c"/><stop offset="45%" stop-color="#070d1e"/>'
    '<stop offset="78%" stop-color="#0b1330"/><stop offset="100%" stop-color="#120b2a"/>'
    "</linearGradient>"
)
parts.append(
    '<radialGradient id="horizonGlow" cx="50%" cy="50%" r="50%">'
    f'<stop offset="0%" stop-color="{CYAN}" stop-opacity="0.55"/>'
    f'<stop offset="45%" stop-color="{VIOLET}" stop-opacity="0.18"/>'
    '<stop offset="100%" stop-color="#000000" stop-opacity="0"/>'
    "</radialGradient>"
)
parts.append(
    '<linearGradient id="horizonLine" x1="0" y1="0" x2="1" y2="0">'
    f'<stop offset="0%" stop-color="{CYAN}" stop-opacity="0"/>'
    f'<stop offset="18%" stop-color="{CYAN}" stop-opacity="0.9"/>'
    '<stop offset="50%" stop-color="#ffffff" stop-opacity="1"/>'
    f'<stop offset="82%" stop-color="{MAGENTA}" stop-opacity="0.9"/>'
    f'<stop offset="100%" stop-color="{MAGENTA}" stop-opacity="0"/>'
    "</linearGradient>"
)
parts.append('<filter id="soft" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="14"/></filter>')
parts.append(
    '<radialGradient id="vignette" cx="50%" cy="52%" r="72%">'
    '<stop offset="45%" stop-color="#000000" stop-opacity="0"/>'
    '<stop offset="100%" stop-color="#000208" stop-opacity="0.85"/>'
    "</radialGradient>"
)
parts.append(
    '<pattern id="scan" width="6" height="6" patternUnits="userSpaceOnUse">'
    '<rect width="6" height="1" fill="#8fd8ff" opacity="0.05"/></pattern>'
)
parts.append(
    '<linearGradient id="floorFade" x1="0" y1="0" x2="0" y2="1">'
    f'<stop offset="0%" stop-color="{CYAN}" stop-opacity="0"/>'
    f'<stop offset="35%" stop-color="{CYAN}" stop-opacity="0.30"/>'
    f'<stop offset="100%" stop-color="{MAGENTA}" stop-opacity="0.10"/>'
    "</linearGradient>"
)
parts.append("</defs>")

parts.append(f'<rect width="{W}" height="{H}" fill="url(#sky)"/>')

for _ in range(190):
    x, y = random.uniform(0, W), random.uniform(0, HORIZON - 60)
    r = random.choice([0.7, 0.9, 1.1, 1.4, 1.8])
    o = random.uniform(0.12, 0.8) * (1.0 - y / (HORIZON * 1.6))
    fill = random.choice(["#dff6ff", "#bfe9ff", "#ffffff", "#ffd9f6"])
    parts.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{fill}" opacity="{o:.2f}"/>')

parts.append(f'<ellipse cx="{W * 0.32:.0f}" cy="{HORIZON - 300:.0f}" rx="1100" ry="420" fill="{VIOLET}" opacity="0.05" filter="url(#soft)"/>')
parts.append(f'<ellipse cx="{W * 0.74:.0f}" cy="{HORIZON - 380:.0f}" rx="980" ry="360" fill="{CYAN}" opacity="0.04" filter="url(#soft)"/>')

parts.append(f'<ellipse cx="{VPX:.0f}" cy="{HORIZON:.0f}" rx="1180" ry="330" fill="url(#horizonGlow)"/>')
parts.append(f'<rect x="0" y="{HORIZON - 5}" width="{W}" height="10" fill="url(#horizonLine)" filter="url(#soft)" opacity="0.85"/>')
parts.append(f'<rect x="0" y="{HORIZON - 1}" width="{W}" height="2" fill="url(#horizonLine)"/>')

floor = []
for i in range(-14, 15):
    floor.append(f'<line x1="{VPX:.0f}" y1="{HORIZON}" x2="{VPX + i * 190:.0f}" y2="{H}" stroke="url(#floorFade)" stroke-width="1.2" opacity="0.55"/>')
for i in range(1, 17):
    t = i / 16.0
    y = HORIZON + (H - HORIZON) * (t ** 2.25)
    floor.append(f'<line x1="0" y1="{y:.1f}" x2="{W}" y2="{y:.1f}" stroke="{CYAN}" stroke-width="1" opacity="{0.10 + 0.40 * (t ** 2):.2f}"/>')
parts.append("<g>" + "".join(floor) + "</g>")
parts.append(f'<rect x="0" y="{HORIZON}" width="{W}" height="{H - HORIZON}" fill="url(#floorFade)" opacity="0.10"/>')


def ring(cx, cy, r, color, opacity, width=1.2, dash=None, arc=None):
    d = f' stroke-dasharray="{dash}"' if dash else ""
    if arc is not None:
        a0, a1 = math.radians(arc[0]), math.radians(arc[1])
        x0, y0 = cx + r * math.cos(a0), cy + r * math.sin(a0)
        x1, y1 = cx + r * math.cos(a1), cy + r * math.sin(a1)
        large = 1 if abs(arc[1] - arc[0]) > 180 else 0
        return (f'<path d="M {x0:.2f} {y0:.2f} A {r} {r} 0 {large} 1 {x1:.2f} {y1:.2f}" '
                f'fill="none" stroke="{color}" stroke-width="{width}" opacity="{opacity}"{d}/>')
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{color}" '
            f'stroke-width="{width}" opacity="{opacity}"{d}/>')


rings = []
rcx, rcy = W * 0.80, 360
rings += [ring(rcx, rcy, 300, CYAN, 0.14), ring(rcx, rcy, 252, CYAN, 0.20, 1.4, "2 10"),
          ring(rcx, rcy, 196, MAGENTA, 0.30, 2.4, None, (-120, 40)),
          ring(rcx, rcy, 168, CYAN, 0.35, 1.6, None, (60, 220)),
          ring(rcx, rcy, 96, CYAN, 0.22), ring(rcx, rcy, 60, MAGENTA, 0.45, 3.0, None, (0, 300))]
for i in range(72):
    a = math.radians(i * 5)
    r0, r1 = (300 if i % 6 else 286), (316 if i % 6 == 0 else 306)
    rings.append(f'<line x1="{rcx + r0 * math.cos(a):.1f}" y1="{rcy + r0 * math.sin(a):.1f}" '
                 f'x2="{rcx + r1 * math.cos(a):.1f}" y2="{rcy + r1 * math.sin(a):.1f}" '
                 f'stroke="{CYAN}" stroke-width="1.4" opacity="{0.34 if i % 6 == 0 else 0.14:.2f}"/>')
lcx, lcy = W * 0.14, H * 0.24
rings += [ring(lcx, lcy, 150, CYAN, 0.12), ring(lcx, lcy, 112, MAGENTA, 0.22, 1.6, "6 8"),
          ring(lcx, lcy, 74, CYAN, 0.30, 2.2, None, (200, 25))]
for i in range(36):
    a = math.radians(i * 10)
    outer = 160 if i % 4 == 0 else 156
    rings.append(f'<line x1="{lcx + 150 * math.cos(a):.1f}" y1="{lcy + 150 * math.sin(a):.1f}" '
                 f'x2="{lcx + outer * math.cos(a):.1f}" y2="{lcy + outer * math.sin(a):.1f}" '
                 f'stroke="{CYAN}" stroke-width="1.2" opacity="0.18"/>')
parts.append("<g>" + "".join(rings) + "</g>")

ruler = []
for i in range(-30, 31):
    x, long_tick = VPX + i * 42, i % 5 == 0
    ruler.append(f'<line x1="{x:.0f}" y1="{HORIZON - 26}" x2="{x:.0f}" y2="{HORIZON - 26 - (18 if long_tick else 8)}" '
                 f'stroke="{CYAN}" stroke-width="1.2" opacity="{0.5 if long_tick else 0.22}"/>')
parts.append("<g>" + "".join(ruler) + "</g>")


def bracket(x, y, dx, dy):
    arm = 74
    return (f'<path d="M {x} {y + dy * arm} L {x} {y} L {x + dx * arm} {y}" fill="none" '
            f'stroke="{CYAN}" stroke-width="2" opacity="0.5"/>')


parts += [bracket(48, 48, 1, 1), bracket(W - 48, 48, -1, 1), bracket(48, H - 48, 1, -1), bracket(W - 48, H - 48, -1, -1)]

tele = []
for x in (70, W - 70):
    for i in range(9):
        w = 26 if i % 3 == 0 else 14
        tele.append(f'<rect x="{x - w / 2:.0f}" y="{300 + i * 26}" width="{w}" height="2" '
                    f'fill="{MAGENTA if i % 3 == 0 else CYAN}" opacity="0.28"/>')
parts.append("<g>" + "".join(tele) + "</g>")

parts += [f'<rect width="{W}" height="{H}" fill="url(#scan)"/>',
          f'<rect width="{W}" height="{H}" fill="url(#vignette)"/>', "</svg>"]

print("".join(parts))
