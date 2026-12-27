# 세레나 추락 그림: 픽셀랩 시안(cs_fall_n21)의 머리 색을 게임 속 세레나 머리 색으로 맞춤 → godot/art/cs/serena_fall.png
from PIL import Image
import colorsys, collections, os
R = os.path.join(os.path.dirname(__file__), '..')
def lum(c): return .3*c[0] + .59*c[1] + .11*c[2]
s = Image.open(f'{R}/godot/art/cs/serena.png').convert('RGBA').crop((0, 84*3, 84, 84*4))   # 뒷모습 = 거의 머리카락
cnt = collections.Counter(p[:3] for p in s.get_flattened_data() if p[3] > 200)
def hair(c):
    h, sa, v = colorsys.rgb_to_hsv(*[x/255 for x in c]); return (h < .045 or h > .9) and sa > .2 and v > .28
ramp = sorted([c for c, n in cnt.items() if hair(c) and n > 6], key=lum)
im = Image.open(f'{R}/pixellab/out/cs_fall_n21/r_image.png').convert('RGBA'); px = im.load()
def pink(c):
    h, sa, v = colorsys.rgb_to_hsv(*[x/255 for x in c]); return (h > .9 or h < .02) and sa > .3 and v > .25
P = [(x, y) for y in range(im.height) for x in range(im.width) if px[x, y][3] > 0 and pink(px[x, y][:3])]
L = sorted(lum(px[p][:3]) for p in P); lo, hi = L[len(L)//50], L[-len(L)//50]
print('hair px', len(P), 'ramp', ramp)
a, b = lum(ramp[0]), lum(ramp[-4])          # 가장 밝은 색은 빼서 원래 머리처럼 차분하게
for p in P:
    c = px[p]; t = a + (b - a) * min(1, max(0, (lum(c) - lo) / (hi - lo))) ** 1.25
    n = min(ramp, key=lambda q: abs(lum(q) - t)); px[p] = (*n, c[3])
im.save(f'{R}/godot/art/cs/serena_fall.png')
