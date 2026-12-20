#!/usr/bin/env python3
"""Turn the logo PNG into a truecolor half-block ANSI file for fastfetch (type: file-raw).

Usage: make-ansi-logo.py <logo.png> <out.txt> [width_in_columns]
Needs Pillow (python3-pillow on Fedora). Only used when you change the logo;
the generated file is already committed.
"""
import sys
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 34

img = Image.open(src).convert("RGBA").resize((cols, cols), Image.LANCZOS)
px = img.load()
ESC = "\x1b["


def solid(p):
    return p[3] >= 128


lines = []
for y in range(0, cols, 2):
    row = ""
    for x in range(cols):
        t = px[x, y]
        b = px[x, y + 1] if y + 1 < cols else (0, 0, 0, 0)
        if solid(t) and solid(b):
            row += f"{ESC}38;2;{t[0]};{t[1]};{t[2]}m{ESC}48;2;{b[0]};{b[1]};{b[2]}m▀"
        elif solid(t):
            row += f"{ESC}0m{ESC}38;2;{t[0]};{t[1]};{t[2]}m▀"
        elif solid(b):
            row += f"{ESC}0m{ESC}38;2;{b[0]};{b[1]};{b[2]}m▄"
        else:
            row += f"{ESC}0m "
    lines.append(row + f"{ESC}0m")

with open(out, "w") as fh:
    fh.write("\n".join(lines) + "\n")
print(f"wrote {out}: {cols} cols x {len(lines)} rows")
