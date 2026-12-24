#!/usr/bin/env python3
"""Generates Vela's app icon and splash artwork (Pillow).

Run from the repo root:  python3 tools/branding/generate_icons.py
Outputs:
  assets/icon/vela_icon.png             1024x1024 full-bleed app icon
  assets/icon/vela_icon_foreground.png  1024x1024 Android adaptive foreground
  assets/splash/vela_splash.png         1024x1024 mark + wordmark (legacy/iOS)
  assets/splash/vela_splash_mark.png    768x768 mark only (Android 12+)
"""
from pathlib import Path
import math
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT_ICON = ROOT / 'assets' / 'icon'
OUT_SPLASH = ROOT / 'assets' / 'splash'
OUT_ICON.mkdir(parents=True, exist_ok=True)
OUT_SPLASH.mkdir(parents=True, exist_ok=True)

DARK = (10, 11, 16)
INK = (26, 11, 5)
TEXT = (244, 238, 230)


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def radial(size, inner, outer, center=(0.5, 0.45), radius=0.75):
    small = 128
    img = Image.new('RGB', (small, small))
    px = img.load()
    cx, cy = center[0] * small, center[1] * small
    max_d = radius * small
    for y in range(small):
        for x in range(small):
            d = min(1.0, math.hypot(x - cx, y - cy) / max_d)
            d = d * d * (3 - 2 * d)
            px[x, y] = lerp(inner, outer, d)
    return img.resize((size, size), Image.LANCZOS).convert('RGBA')


def gradient_square(side):
    """Diagonal ember gradient (top-left light -> bottom-right deep)."""
    small = 96
    tl, tr, bl, br = (255, 158, 112), (255, 132, 86), (250, 106, 58), (240, 84, 42)
    img = Image.new('RGB', (small, small))
    px = img.load()
    for y in range(small):
        ty = y / (small - 1)
        for x in range(small):
            tx = x / (small - 1)
            px[x, y] = lerp(lerp(tl, tr, tx), lerp(bl, br, tx), ty)
    return img.resize((side, side), Image.BICUBIC).convert('RGBA')


def inset_vertex(v, a, b, r):
    """Vertex moved inward so a circle of radius r is tangent to both edges."""
    u1 = (a[0] - v[0], a[1] - v[1])
    u2 = (b[0] - v[0], b[1] - v[1])
    l1 = math.hypot(*u1)
    l2 = math.hypot(*u2)
    u1 = (u1[0] / l1, u1[1] / l1)
    u2 = (u2[0] / l2, u2[1] / l2)
    sin_t = abs(u1[0] * u2[1] - u1[1] * u2[0])
    t = r / sin_t
    return (v[0] + t * (u1[0] + u2[0]), v[1] + t * (u1[1] + u2[1]))


def make_mark(side):
    """Rounded-square gradient tile with a rounded play triangle, RGBA."""
    ss = 4
    s = side * ss
    tile = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    grad = gradient_square(s)
    # Soft top glare for depth.
    glare = Image.new('L', (1, s), 0)
    for y in range(s):
        t = 1 - min(1.0, y / (s * 0.55))
        glare.putpixel((0, y), int(58 * t * t))
    glare = glare.resize((s, s))
    white = Image.new('RGBA', (s, s), (255, 255, 255, 0))
    white.putalpha(glare)
    grad = Image.alpha_composite(grad, white)
    radius = int(s * 0.31)
    mask = Image.new('L', (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, s - 1, s - 1], radius=radius, fill=255)
    tile.paste(grad, (0, 0), mask)

    # Rounded play triangle.
    a = (0.335 * s, 0.232 * s)
    b = (0.335 * s, 0.768 * s)
    c = (0.768 * s, 0.5 * s)
    r = 0.052 * s
    pa = inset_vertex(a, b, c, r)
    pb = inset_vertex(b, a, c, r)
    pc = inset_vertex(c, a, b, r)
    tri = Image.new('L', (s, s), 0)
    d = ImageDraw.Draw(tri)
    # Rounded triangle = convex hull of three circles at the inset vertices.
    pts = []
    for p in (pa, pb, pc):
        for k in range(144):
            ang = 2 * math.pi * k / 144
            pts.append((p[0] + r * math.cos(ang), p[1] + r * math.sin(ang)))
    hull = convex_hull(pts)
    d.polygon(hull, fill=255)
    ink = Image.new('RGBA', (s, s), INK + (255,))
    tile.paste(ink, (0, 0), tri)
    return tile.resize((side, side), Image.LANCZOS)


def convex_hull(points):
    """Monotonic-chain convex hull (counter-clockwise)."""
    pts = sorted(set((round(x, 3), round(y, 3)) for x, y in points))
    if len(pts) <= 2:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower = []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    upper = []
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def paste_with_shadow(canvas, mark, x, y, shadow_alpha=150, shadow_blur=None, shadow_drop=None):
    side = mark.size[0]
    blur = int(side * 0.11) if shadow_blur is None else shadow_blur
    drop = int(side * 0.07) if shadow_drop is None else shadow_drop
    pad = blur * 3
    sh = Image.new('RGBA', (side + pad * 2, side + pad * 2), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        [pad, pad, pad + side - 1, pad + side - 1],
        radius=int(side * 0.31),
        fill=(0, 0, 0, shadow_alpha),
    )
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    layer = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    layer.alpha_composite(sh, (x - pad, y - pad + drop))
    canvas.alpha_composite(layer)
    canvas.alpha_composite(mark, (x, y))


def app_icon():
    size = 1024
    img = radial(size, (26, 19, 27), (5, 6, 10), center=(0.5, 0.43), radius=0.72)
    glow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([512 - 360, 500 - 360, 512 + 360, 500 + 360], fill=(255, 107, 61, 64))
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    img.alpha_composite(glow)
    mark_side = 604
    mark = make_mark(mark_side)
    paste_with_shadow(img, mark, (size - mark_side) // 2, (size - mark_side) // 2 + 4, shadow_alpha=170, shadow_blur=42, shadow_drop=26)
    img.convert('RGB').save(OUT_ICON / 'vela_icon.png', optimize=True)


def adaptive_foreground():
    size = 1024
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    mark_side = 468
    mark = make_mark(mark_side)
    paste_with_shadow(img, mark, (size - mark_side) // 2, (size - mark_side) // 2, shadow_alpha=110, shadow_blur=26, shadow_drop=16)
    img.save(OUT_ICON / 'vela_icon_foreground.png', optimize=True)


def splash_mark():
    size = 768
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    mark_side = 452
    mark = make_mark(mark_side)
    paste_with_shadow(img, mark, (size - mark_side) // 2, (size - mark_side) // 2, shadow_alpha=140, shadow_blur=32, shadow_drop=20)
    img.save(OUT_SPLASH / 'vela_splash_mark.png', optimize=True)


def splash_full():
    size = 1024
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    mark_side = 288
    mark = make_mark(mark_side)
    paste_with_shadow(img, mark, (size - mark_side) // 2, 170, shadow_alpha=140, shadow_blur=26, shadow_drop=16)
    font_path = '/System/Library/Fonts/Avenir Next.ttc'
    draw = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype(font_path, 132, index=8)
    except Exception:
        font = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 128)
    # Small letter-spacing for the wordmark.
    text = 'Vela'
    widths = [draw.textlength(ch, font=font) for ch in text]
    spacing = 6
    total = sum(widths) + spacing * (len(text) - 1)
    x = (size - total) / 2
    bbox = font.getbbox('Vela')
    y = 590 - (bbox[1] + bbox[3]) / 2
    for ch, w in zip(text, widths):
        draw.text((x, y), ch, font=font, fill=TEXT)
        x += w + spacing
    img.save(OUT_SPLASH / 'vela_splash.png', optimize=True)


if __name__ == '__main__':
    app_icon()
    adaptive_foreground()
    splash_mark()
    splash_full()
    for p in [OUT_ICON / 'vela_icon.png', OUT_ICON / 'vela_icon_foreground.png', OUT_SPLASH / 'vela_splash.png', OUT_SPLASH / 'vela_splash_mark.png']:
        im = Image.open(p)
        print(p.relative_to(ROOT), im.size, im.mode, p.stat().st_size)
