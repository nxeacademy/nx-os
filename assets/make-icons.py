#!/usr/bin/env python3
"""Generate NX icon-theme tiles: rounded navy tiles with violet gradient + simple white glyphs."""
import os
from PIL import Image, ImageDraw

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "branding", "overlay", "usr", "share", "icons", "NX")
NAVY = (23, 29, 66); EDGE = (115, 40, 250); WHITE = (238, 240, 255); DIM = (168, 178, 230); GREEN = (35, 199, 27)

def tile(size):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r = int(size * 0.22)
    d.rounded_rectangle([size*0.04, size*0.04, size*0.96, size*0.96], radius=r, fill=NAVY + (255,), outline=EDGE + (255,), width=max(1, size//32))
    return img, d

def save(img, name, size):
    for ctx in ("apps",):
        p = os.path.join(BASE, f"{ctx}/{size}x{size}")
        os.makedirs(p, exist_ok=True)
        img.save(os.path.join(p, name + ".png"))
    p = os.path.join(BASE, "scalable/apps"); os.makedirs(p, exist_ok=True)

def folder(size):
    img, d = tile(size)
    d.rounded_rectangle([size*0.18, size*0.36, size*0.84, size*0.74], radius=size*0.05, fill=(88, 101, 242, 255))
    d.rounded_rectangle([size*0.18, size*0.28, size*0.48, size*0.40], radius=size*0.04, fill=(88, 101, 242, 255))
    return img

def terminal(size):
    img, d = tile(size)
    w = max(2, size // 14)
    d.line([size*0.26, size*0.30, size*0.46, size*0.48], fill=WHITE, width=w)
    d.line([size*0.46, size*0.48, size*0.26, size*0.66], fill=WHITE, width=w)
    d.line([size*0.52, size*0.70, size*0.76, size*0.70], fill=GREEN, width=w)
    return img

def gear(size):
    img, d = tile(size)
    cx = cy = size / 2; import math
    for i in range(8):
        a = i * math.pi / 4
        x = cx + math.cos(a) * size * 0.26; y = cy + math.sin(a) * size * 0.26
        d.ellipse([x - size*0.07, y - size*0.07, x + size*0.07, y + size*0.07], fill=DIM + (255,))
    d.ellipse([cx - size*0.26, cy - size*0.26, cx + size*0.26, cy + size*0.26], fill=DIM + (255,))
    d.ellipse([cx - size*0.11, cy - size*0.11, cx + size*0.11, cy + size*0.11], fill=NAVY + (255,))
    return img

def globe(size):
    img, d = tile(size)
    cx = cy = size / 2; r = size * 0.30
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(96, 165, 250, 255), width=max(2, size//16))
    d.ellipse([cx - r*0.45, cy - r, cx + r*0.45, cy + r], outline=(96, 165, 250, 255), width=max(2, size//20))
    d.line([cx - r, cy, cx + r, cy], fill=(96, 165, 250, 255), width=max(2, size//20))
    return img

def bag(size):
    img, d = tile(size)
    d.rounded_rectangle([size*0.26, size*0.36, size*0.74, size*0.76], radius=size*0.05, fill=(245, 158, 11, 255))
    d.arc([size*0.36, size*0.16, size*0.64, size*0.48], 180, 360, fill=WHITE, width=max(2, size//14))
    return img

def wrench(size):
    img, d = tile(size)
    w = max(2, size // 10)
    d.line([size*0.32, size*0.68, size*0.62, size*0.38], fill=GREEN, width=w)
    d.ellipse([size*0.55, size*0.20, size*0.78, size*0.43], outline=GREEN, width=w)
    return img

def doc(size):
    img, d = tile(size)
    d.rounded_rectangle([size*0.30, size*0.20, size*0.70, size*0.80], radius=size*0.04, fill=WHITE)
    for i, yy in enumerate((0.38, 0.50, 0.62)):
        d.line([size*0.37, size*yy, size*0.63, size*yy], fill=NAVY, width=max(2, size//22))
    return img

ICONS = {"org.gnome.Nautilus": folder, "org.gnome.Terminal": terminal, "org.gnome.Settings": gear,
         "firefox": globe, "org.gnome.Software": bag, "nx-driver-manager": wrench,
         "org.gnome.TextEditor": doc, "nx-welcome": None}
for size in (48, 64, 128, 256):
    for name, fn in ICONS.items():
        if fn is None: continue
        save(fn(size), name, size)
# start-here / distributor logo from main logo asset
logo = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "nx-logo.png"))
for size in (48, 64, 128, 256):
    p = os.path.join(BASE, f"places/{size}x{size}"); os.makedirs(p, exist_ok=True)
    logo.resize((size, size)).save(os.path.join(p, "start-here.png"))
    p2 = os.path.join(BASE, f"apps/{size}x{size}"); os.makedirs(p2, exist_ok=True)
    logo.resize((size, size)).save(os.path.join(p2, "nx-welcome.png"))
    logo.resize((size, size)).save(os.path.join(p2, "distributor-logo.png"))
with open(os.path.join(BASE, "index.theme"), "w") as f:
    f.write("""[Icon Theme]
Name=NX
Comment=NX OS icon theme
Inherits=Adwaita,Yaru,hicolor
Directories=apps/48x48,apps/64x64,apps/128x128,apps/256x256,places/48x48,places/64x64,places/128x128,places/256x256

[apps/48x48]
Size=48
Context=Applications
Type=Fixed
[apps/64x64]
Size=64
Context=Applications
Type=Fixed
[apps/128x128]
Size=128
Context=Applications
Type=Fixed
[apps/256x256]
Size=256
Context=Applications
Type=Fixed
[places/48x48]
Size=48
Context=Places
Type=Fixed
[places/64x64]
Size=64
Context=Places
Type=Fixed
[places/128x128]
Size=128
Context=Places
Type=Fixed
[places/256x256]
Size=256
Context=Places
Type=Fixed
""")
print("icons ok")
