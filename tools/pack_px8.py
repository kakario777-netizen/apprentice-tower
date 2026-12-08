# pixellab/fixed/<이름> → godot/art/px8/hero_<이름>.png(+json): 줄 = 동작×8방향, 칸 = 장면
import json, os, sys
from PIL import Image
DIRS = ['east', 'south-east', 'south', 'south-west', 'west', 'north-west', 'north', 'north-east']
ANIMS = ['idle', 'walk', 'cast', 'hit', 'die']
src, out = sys.argv[1], sys.argv[2]
fr = {}
for a in ANIMS:
    for d in DIRS:
        p = f'{src}/{a}/{d}'
        fr[a, d] = [Image.open(f'{p}/{k}.png').convert('RGBA') for k in range(len(os.listdir(p)))]
C = fr['idle', 'south'][0].width
ncol = max(len(v) for v in fr.values())
sheet = Image.new('RGBA', (C * ncol, C * len(ANIMS) * 8))
meta = {'cell': C, 'dirs': DIRS, 'anims': {}}
for i, a in enumerate(ANIMS):
    meta['anims'][a] = {'row': i * 8, 'n': [len(fr[a, d]) for d in DIRS]}
    for j, d in enumerate(DIRS):
        for k, im in enumerate(fr[a, d]): sheet.paste(im, (k * C, (i * 8 + j) * C))
bb = fr['idle', 'south'][0].getbbox()
meta['foot'] = bb[3]; meta['hgt'] = bb[3] - bb[1]
sheet.save(out + '.png', optimize=True)
json.dump(meta, open(out + '.json', 'w'))
print(out, sheet.size, meta['foot'], meta['hgt'])
