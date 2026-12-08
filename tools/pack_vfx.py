# pixellab/out/vfx_<이름> → godot/art/fx_<이름>.png (가로 한 줄) + art.json, 옛 그림과 같은 비율로 맞춤
import json, glob, sys
from PIL import Image
ART = 'godot/art/art.json'; art = json.load(open(ART)); Z = 4
def ext(bs):
    x0 = min(b[0] for b in bs); y0 = min(b[1] for b in bs); x1 = max(b[2] for b in bs); y1 = max(b[3] for b in bs)
    return max(x1 - x0, y1 - y0)
for d in sorted(glob.glob('pixellab/out/vfx_*')):
    nm = 'fx_' + d.split('vfx_')[1]
    j = json.load(open(d + '/job.json'))['last_response']; n = j['frames']; W = j['canvas']['w']; H = j['canvas']['h']
    ax, ay = j['anchor']['x'], j['anchor']['y']
    sh = Image.open(glob.glob(d + '/job_files_*.png')[0]).convert('RGBA'); cols = sh.width // W
    fr = [sh.crop(((i % cols) * W, (i // cols) * H, (i % cols) * W + W, (i // cols) * H + H)) for i in range(n)]
    fr = [f for f in fr if f.getbbox()] or fr
    bs = [f.getbbox() for f in fr if f.getbbox()]
    if nm == 'fx_lightning_beam':          # 가로로 긴 번개 줄기: 캔버스 그대로
        out = Image.new('RGBA', (W * 2 * len(fr), H * 2)); B = []
        for i, f in enumerate(fr):
            g = f.resize((W * 2, H * 2), Image.NEAREST); out.paste(g, (i * W * 2, 0)); B.append(list(g.getbbox() or (0, 0, 1, 1)))
        out.save(f'godot/art/{nm}.png', optimize=True); art[nm] = {'w': W * 2 * len(fr), 'h': H * 2, 'n': len(fr), 'b': B}; print(nm, W, H); continue
    old = art.get(nm); r_old = ext(old['b']) / (old['w'] / old['n']) if old else .6
    c = int(round(ext(bs) / r_old / 2)) * 2; c = max(c, 16)
    out = Image.new('RGBA', (c * Z * len(fr), c * Z))
    B = []
    for i, f in enumerate(fr):
        cell = Image.new('RGBA', (c, c)); cell.paste(f, (c // 2 - ax, c // 2 - ay))
        cell = cell.resize((c * Z, c * Z), Image.NEAREST); out.paste(cell, (i * c * Z, 0))
        bb = cell.getbbox() or (0, 0, 1, 1); B.append(list(bb))
    out.save(f'godot/art/{nm}.png', optimize=True)
    art[nm] = {'w': c * Z * len(fr), 'h': c * Z, 'n': len(fr), 'b': B}
    print(nm, len(fr), 'cell', c, 'old', round(r_old, 2))
json.dump(art, open(ART, 'w'))
