# 메뉴 UI 그림을 코드로 만든다: 패널 틀(미니맵 틀 모서리 재활용) · 버튼 · 탭 · 칩
import random
from PIL import Image, ImageDraw, ImageFilter
R = 'godot/art/ui/'; O = R + 'menu/'
random.seed(7)

def grad(w, h, top, bot):
    im = Image.new('RGBA', (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / max(1, h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(4)))
    return im

def noise(im, amt=6):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                n = random.randint(-amt, amt); px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)
    return im

def rmask(w, h, rad, ss=4):
    m = Image.new('L', (w * ss, h * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, w * ss - 1, h * ss - 1], rad * ss, fill=255)
    return m.resize((w, h), Image.LANCZOS)

# ---- 1. 패널 틀: 192×192, 9분할 여백 64
fr = Image.open(R + 'ui_hud_minimap_frame.png').convert('RGBA')
P = Image.new('RGBA', (192, 192), (0, 0, 0, 0))
fill = noise(grad(172, 168, (34, 26, 46, 248), (17, 13, 24, 250)), 4)
P.paste(fill, (10, 14), rmask(172, 168, 10))
def put(crop, size, at):
    c = fr.crop(crop).resize(size, Image.LANCZOS); P.alpha_composite(c, at)
put((70, 0, 170, 64), (64, 64), (64, 0)); put((70, 276, 170, 340), (64, 64), (64, 128))
put((0, 70, 64, 115), (64, 64), (0, 64)); put((456, 70, 520, 115), (64, 64), (128, 64))
put((0, 0, 64, 64), (64, 64), (0, 0)); put((456, 0, 520, 64), (64, 64), (128, 0))
put((0, 276, 64, 340), (64, 64), (0, 128)); put((456, 276, 520, 340), (64, 64), (128, 128))
P.save(O + 'panel.png')

# ---- 2. 버튼(3배 해상도로 그려 0.33배로 그림): 금빛 · 어두운 · 눌림
def button(name, top, mid, bot, rim, hi, w=192, h=96, rad=16, bevel=7):
    ss = 4; W, H = w * ss, h * ss
    base = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    d.rounded_rectangle([0, 0, W - 1, H - 1], rad * ss, fill=rim)                       # 바깥 테두리
    body = Image.new('RGBA', (W, H))
    bd = ImageDraw.Draw(body)
    for y in range(H):
        t = y / (H - 1)
        c = [int(top[i] + (mid[i] - top[i]) * (t / .5)) if t < .5 else int(mid[i] + (bot[i] - mid[i]) * ((t - .5) / .5)) for i in range(3)]
        bd.line([(0, y), (W, y)], fill=tuple(c) + (255,))
    m = Image.new('L', (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle([3 * ss, 3 * ss, W - 1 - 3 * ss, H - 1 - (3 + bevel) * ss], (rad - 3) * ss, fill=255)
    base.paste(body, (0, 0), m)
    # 윗면 반사광
    g = Image.new('L', (W, H), 0)
    ImageDraw.Draw(g).rounded_rectangle([6 * ss, 5 * ss, W - 1 - 6 * ss, int(H * .42)], (rad - 6) * ss, fill=hi)
    g = g.filter(ImageFilter.GaussianBlur(3 * ss))
    white = Image.new('RGBA', (W, H), (255, 248, 225, 255)); base.paste(white, (0, 0), Image.composite(g, Image.new('L', (W, H), 0), m))
    # 안쪽 얇은 금선
    d2 = ImageDraw.Draw(base)
    d2.rounded_rectangle([6 * ss, 6 * ss, W - 1 - 6 * ss, H - 1 - (6 + bevel) * ss], (rad - 6) * ss, outline=(255, 236, 180, 70), width=ss)
    out = base.resize((w, h), Image.LANCZOS)
    out.save(O + name + '.png')
button('btn_gold', (252, 220, 140), (226, 166, 70), (170, 108, 34), (52, 30, 10, 255), 60)
button('btn_gold_hi', (255, 236, 170), (240, 186, 92), (188, 124, 44), (52, 30, 10, 255), 85)
button('btn_gold_dn', (210, 150, 60), (190, 128, 44), (150, 94, 28), (52, 30, 10, 255), 40, bevel=3)
button('btn_dark', (62, 48, 78), (40, 30, 52), (26, 19, 34), (120, 92, 52, 255), 40)
button('btn_dark_hi', (80, 62, 98), (52, 40, 66), (32, 24, 42), (170, 130, 70, 255), 55)
button('btn_dark_dn', (34, 26, 44), (28, 21, 37), (22, 16, 29), (120, 92, 52, 255), 10, bevel=3)
# 잠김·비활성
button('btn_off', (58, 54, 62), (44, 40, 48), (32, 29, 36), (70, 64, 74, 255), 20)
print('ok')
