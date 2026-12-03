#!/usr/bin/env python3
"""Generate NX OS brand assets: logo (SVG+PNG sizes), wallpaper set, app-tile icons.
Palette (NX brand): bg #0A0D29, panel #171D42, violet #632AF8 -> #7328FA, blue #2563EB, green #23C71B."""
import math, os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.dirname(os.path.abspath(__file__))

def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
VIOLET = (0x73, 0x28, 0xFA); VIOLET2 = (0x63, 0x2A, 0xF8); BLUE = (0x25, 0x63, 0xEB)
NAVY = (0x0A, 0x0D, 0x29); PANEL = (0x17, 0x1D, 0x42); WHITE = (240, 242, 255)

def vgrad(w, h, top, bottom):
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        c = lerp(top, bottom, y / max(h - 1, 1))
        for x in range(w): px[x, y] = c
    return img

def diag_grad(w, h, c1, c2):
    img = Image.new("RGB", (w, h)); px = img.load()
    for y in range(h):
        for x in range(w):
            px[x, y] = lerp(c1, c2, (x + y) / max(w + h - 2, 1))
    return img

def draw_nx(draw, cx, cy, s, color, width_ratio=0.16):
    """Draw a bold geometric 'NX' monogram centred at (cx,cy), height s."""
    w = max(3, int(s * width_ratio)); h2 = s / 2
    # N: two stems + diagonal
    nx0 = cx - s * 0.52
    draw.rectangle([nx0, cy - h2, nx0 + w, cy + h2], fill=color)
    draw.rectangle([nx0 + s * 0.46, cy - h2, nx0 + s * 0.46 + w, cy + h2], fill=color)
    steps = 24
    for i in range(steps + 1):
        t = i / steps
        x = nx0 + w * 0.5 + t * s * 0.46
        y = cy - h2 + t * s
        r = w * 0.62
        draw.ellipse([x - r, y - r, x + r, y + r], fill=color)
    # X: two crossing strokes
    xx0 = cx + s * 0.14
    for (x1, y1, x2, y2) in [(xx0, cy - h2, xx0 + s * 0.52, cy + h2), (xx0, cy + h2, xx0 + s * 0.52, cy - h2)]:
        for i in range(steps + 1):
            t = i / steps
            x = x1 + (x2 - x1) * t; y = y1 + (y2 - y1) * t
            r = w * 0.62
            draw.ellipse([x - r, y - r, x + r, y + r], fill=color)

def logo_png(size, bg=None, fg=WHITE):
    img = Image.new("RGBA", (size, size), bg if bg else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_nx(d, size / 2, size / 2, size * 0.52, fg)
    return img

# --- Logo files ---
logo_png(512).save(f"{OUT}/nx-logo.png")
logo_png(256).save(f"{OUT}/nx-logo-256.png")
for s in (16, 22, 24, 32, 48, 64, 128, 256, 512):
    logo_png(s).save(f"{OUT}/nx-logo-{s}.png")
logo_png(512, bg=(0x17, 0x1D, 0x42, 255)).save(f"{OUT}/nx-logo-tile.png")
with open(f"{OUT}/nx-logo.svg", "w") as f:
    f.write('''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
<stop offset="0" stop-color="#632AF8"/><stop offset="1" stop-color="#2563EB"/></linearGradient></defs>
<g stroke="url(#g)" stroke-width="11" stroke-linecap="round" fill="none">
<path d="M14 78 V22 L44 78 V22"/>
<path d="M58 22 L86 78 M86 22 L58 78"/></g></svg>\n''')

# --- Wallpaper 1920x1080: diagonal navy->indigo gradient, soft glow, NX mark, subtle grid ---
W, H = 1920, 1080
wp = diag_grad(W, H, (0x07, 0x09, 0x22), (0x1B, 0x14, 0x4A)).convert("RGB")
ov = Image.new("RGB", (W, H), (0, 0, 0)); od = ImageDraw.Draw(ov)
od.ellipse([W * 0.55, -H * 0.35, W * 1.25, H * 0.55], fill=(46, 24, 96))
od.ellipse([-W * 0.25, H * 0.6, W * 0.35, H * 1.3], fill=(16, 40, 90))
wp = Image.blend(wp, Image.blend(wp, ov, 0.55), 0.5).filter(ImageFilter.GaussianBlur(0.6))
d = ImageDraw.Draw(wp, "RGBA")
for gx in range(0, W, 96):
    d.line([(gx, 0), (gx, H)], fill=(255, 255, 255, 10), width=1)
for gy in range(0, H, 96):
    d.line([(0, gy), (W, gy)], fill=(255, 255, 255, 10), width=1)
mark = logo_png(430, fg=(235, 238, 255))
wp.paste(mark, (W // 2 - 215, H // 2 - 250), mark)
try:
    from PIL import ImageFont
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 92)
    font2 = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 34)
except Exception:
    font = font2 = None
d.text((W / 2, H / 2 + 205), "NX OS", fill=(240, 242, 255), font=font, anchor="mm")
d.text((W / 2, H / 2 + 268), "Simple. Fast. Yours.", fill=(168, 178, 230), font=font2, anchor="mm")
wp.save(f"{OUT}/nx-wallpaper.png")
wp.resize((1280, 720)).save(f"{OUT}/nx-wallpaper-1280.png")
# Lock/login variant: darker, mark smaller, centred higher
lock = diag_grad(W, H, (0x05, 0x06, 0x18), (0x10, 0x0C, 0x30)).convert("RGB")
ld = ImageDraw.Draw(lock, "RGBA")
m2 = logo_png(300, fg=(225, 230, 255))
lock.paste(m2, (W // 2 - 150, 150), m2)
lock.save(f"{OUT}/nx-wallpaper-lock.png")
# GRUB/boot background 1920x1080 plain gradient + small mark bottom-right
grub = diag_grad(W, H, (0x07, 0x09, 0x22), (0x14, 0x10, 0x38)).convert("RGB")
gm = logo_png(150, fg=(200, 208, 245))
grub.paste(gm, (W - 210, H - 210), gm)
grub.save(f"{OUT}/nx-grub-bg.png")
print("assets done:", sorted(os.listdir(OUT)))
