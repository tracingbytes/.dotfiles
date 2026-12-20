#!/usr/bin/env python3
"""Pre-size the GRUB background to 3440x1440 so GRUB does not have to scale it at boot.
Run after make-boot-assets.py (it reads the small background.png that one writes)."""
import os
from PIL import Image, ImageFilter
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
G = os.path.join(ROOT, 'system/boot/grub/fedora-mac')
src = Image.open(os.path.join(G, 'background.png')).convert('RGB')
big = src.resize((3440, 1440), Image.BICUBIC).filter(ImageFilter.GaussianBlur(radius=6))
png = os.path.join(G, 'background-3440x1440.png')
big.save(png, optimize=True)
out = png
if os.path.getsize(png) > 1.5 * 1024 * 1024:
    os.remove(png)
    out = os.path.join(G, 'background-3440x1440.jpg')
    big.save(out, quality=90, optimize=True)
print(out, os.path.getsize(out), 'bytes')
