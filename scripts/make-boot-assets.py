#!/usr/bin/env python3
"""Build the PNGs for the GRUB and Plymouth themes from assets/logo (needs Pillow)."""
import os, sys
from PIL import Image, ImageDraw, ImageFilter
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
G = os.path.join(ROOT, 'system/boot/grub/fedora-mac'); P = os.path.join(ROOT, 'system/boot/plymouth/fedora-mac')
LOGO = os.path.join(ROOT, 'assets/logo/fedora-mac-256.png')
os.makedirs(G, exist_ok=True); os.makedirs(P, exist_ok=True)
SS = 4
def hexc(h): return tuple(int(h[i:i+2], 16) for i in (1, 3, 5))
def rr(w, h, r, fill, outline=None, ow=0):
    im = Image.new('RGBA', (w*SS, h*SS), (0, 0, 0, 0))
    ImageDraw.Draw(im).rounded_rectangle([0, 0, w*SS-1, h*SS-1], r*SS, fill=fill, outline=outline, width=ow*SS)
    return im.resize((w, h), Image.LANCZOS)
# GRUB background: diagonal navy gradient with soft glows, small (GRUB stretches it)
W, H = 430, 180
a, m, b = hexc('#0B1430'), hexc('#14275C'), hexc('#0A1026')
bg = Image.new('RGB', (W, H)); px = bg.load()
for y in range(H):
    for x in range(W):
        t = (x / W + y / H) / 2
        c0, c1, u = (a, m, t*2) if t < .5 else (m, b, (t-.5)*2)
        px[x, y] = tuple(round(c0[i] + (c1[i]-c0[i])*u) for i in range(3))
glow = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(glow)
for cx, cy, r, col, al in ((325, 50, 65, '#3C6EB4', 90), (90, 140, 70, '#6E5BD6', 64)):
    d.ellipse([cx-r, cy-r, cx+r, cy+r], fill=hexc(col) + (al,))
d.ellipse([-60, 135, 490, 245], fill=hexc('#51A2DA') + (46,))
glow = glow.filter(ImageFilter.GaussianBlur(24))
bg = Image.alpha_composite(bg.convert('RGBA'), glow)
bg = Image.alpha_composite(bg, Image.new('RGBA', (W, H), (0, 0, 0, 46)))
bg.convert('RGB').save(G + '/background.png', optimize=True)
logo = Image.open(LOGO).convert('RGBA')
logo.resize((96, 96), Image.LANCZOS).save(G + '/logo.png', optimize=True)
# selection pill, 9-slice
R = 10; S = 2*R + 2
pill = rr(S, S, R, (255, 255, 255, 40), (255, 255, 255, 70), 1)
crops = {'nw': (0, 0, R, R), 'n': (R, 0, R+1, R), 'ne': (R+2, 0, S, R), 'w': (0, R, R, R+1), 'c': (R, R, R+1, R+1),
         'e': (R+2, R, S, R+1), 'sw': (0, R+2, R, S), 's': (R, R+2, R+1, S), 'se': (R+2, R+2, S, S)}
for k, box in crops.items(): pill.crop(box).save(f'{G}/select_{k}.png', optimize=True)
# Plymouth: logo, password field, dots, lock
logo.resize((112, 112), Image.LANCZOS).save(P + '/watermark.png', optimize=True)
rr(300, 40, 20, (255, 255, 255, 26), (255, 255, 255, 64), 1).save(P + '/entry.png', optimize=True)
dot = Image.new('RGBA', (40, 40), (0, 0, 0, 0)); ImageDraw.Draw(dot).ellipse([0, 0, 39, 39], fill=(255, 255, 255, 235))
dot.resize((10, 10), Image.LANCZOS).save(P + '/bullet.png', optimize=True)
L = Image.new('RGBA', (88, 88), (0, 0, 0, 0)); d = ImageDraw.Draw(L); wh = (255, 255, 255, 230)
d.arc([24, 8, 64, 52], 180, 360, fill=wh, width=8); d.line([24, 30, 24, 40], fill=wh, width=8); d.line([63, 30, 63, 40], fill=wh, width=8)
d.rounded_rectangle([14, 38, 74, 84], 10, fill=wh); d.ellipse([39, 52, 49, 62], fill=(0, 0, 0, 0)); d.rectangle([42, 58, 46, 72], fill=(0, 0, 0, 0))
L.resize((22, 22), Image.LANCZOS).save(P + '/lock.png', optimize=True)
print('boot assets written to', os.path.join(ROOT, 'system/boot'))
