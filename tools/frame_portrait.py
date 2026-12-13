# 주인공 초상(크림 바탕 정사각) → 아치형 금테 액자 그림(pt_hero_<who>_frame.png)
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import math, sys
D = 'godot/art/ui/v2/'
def arch_poly(x0, y0, x1, y1, steps=90):
    r = (x1 - x0) / 2; cx = (x0 + x1) / 2; cy = y0 + r
    pts = [(x0, y1), (x0, cy)]
    for i in range(steps + 1):
        a = math.pi + math.pi * i / steps; pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts + [(x1, cy), (x1, y1)]
def mask(W, H, box, blur=0):
    m = Image.new('L', (W, H), 0); ImageDraw.Draw(m).polygon(arch_poly(*box), fill=255)
    return m.filter(ImageFilter.GaussianBlur(blur)) if blur else m
for who in ['girl', 'boy']:
    src = Image.open(f'{D}pt_hero_{who}.png').convert('RGBA')
    filled = src.copy()
    for p in [(0, 0), (399, 0), (0, 399), (399, 399), (200, 2)]:
        if filled.getpixel(p)[:3] != (255, 0, 255): ImageDraw.floodfill(filled, p, (255, 0, 255, 255), thresh=22)
    px = filled.load(); a = Image.new('L', src.size, 255); ap = a.load()
    for y in range(400):
        for x in range(400):
            if px[x, y][:3] == (255, 0, 255): ap[x, y] = 0
    src.putalpha(a.filter(ImageFilter.GaussianBlur(1.2)))
    W, H = 460, 560; inner = (48, 44, 412, 516)
    g = Image.new('RGBA', (W, H)); gd = ImageDraw.Draw(g)
    for y in range(H):
        t = y / H; gd.line([(0, y), (W, y)], fill=(int(96 + 140 * t ** 1.2), int(50 + 166 * t ** 1.2), int(74 + 124 * t ** 1.2), 255))
    glow = Image.new('L', (W, H), 0); ImageDraw.Draw(glow).ellipse([60, 60, 400, 400], fill=170); glow = glow.filter(ImageFilter.GaussianBlur(70))
    g = Image.composite(Image.new('RGBA', (W, H), (255, 238, 220, 255)), g, glow)
    pr = src.resize((476, 476), Image.LANCZOS); g.alpha_composite(pr, (-8, 66))
    win = Image.new('RGBA', (W, H), (0, 0, 0, 0)); win.paste(g, (0, 0), mask(W, H, inner))
    sh = Image.new('RGBA', (W, H), (30, 10, 20, 0)); m2 = ImageChops.subtract(mask(W, H, inner), mask(W, H, (inner[0] + 14, inner[1] + 14, inner[2] - 14, inner[3] - 2), 8))
    sh.putalpha(m2.point(lambda v: int(v * .55))); win.alpha_composite(sh)
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ds = Image.new('RGBA', (W, H), (0, 0, 0, 0)); ds.putalpha(mask(W, H, (30, 30, 430, 548), 10).point(lambda v: int(v * .5))); out.alpha_composite(ds, (4, 8))
    for box, col in [((22, 18, 438, 546), (58, 34, 16)), ((26, 22, 434, 542), (150, 104, 44)), ((31, 27, 429, 537), (214, 170, 92)),
                     ((36, 32, 424, 532), (246, 222, 150)), ((40, 36, 420, 528), (196, 146, 70)), ((44, 40, 416, 524), (70, 40, 18))]:
        out.paste(Image.new('RGBA', (W, H), col + (255,)), (0, 0), mask(W, H, box))
    out.alpha_composite(win)
    d = ImageDraw.Draw(out)
    def gem(cx, cy, r, col):
        d.polygon([(cx, cy - r), (cx + r * .8, cy), (cx, cy + r), (cx - r * .8, cy)], fill=(70, 40, 18))
        d.polygon([(cx, cy - r + 4), (cx + r * .8 - 4, cy), (cx, cy + r - 4), (cx - r * .8 + 4, cy)], fill=(246, 222, 150))
        d.ellipse([cx - r * .38, cy - r * .38, cx + r * .38, cy + r * .38], fill=col, outline=(70, 40, 18), width=2)
    gem(230, 24, 24, (176, 52, 84)); gem(60, 532, 16, (176, 52, 84)); gem(400, 532, 16, (176, 52, 84))
    for s in (-1, 1):
        for i in range(3): d.ellipse([230 + s * (36 + i * 16) - 4, 18 + i * 2, 230 + s * (36 + i * 16) + 4, 26 + i * 2], fill=(246, 222, 150), outline=(70, 40, 18))
    out.save(f'{D}pt_hero_{who}_frame.png'); print(who)
