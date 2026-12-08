# pixellab/out/mon_<k>_die → pixellab/fixed/mon_<k>/<동작>/<방향>/<n>.png (빠진 방향은 좌우 뒤집어 채움)
import json, os, sys, shutil
from PIL import Image, ImageOps
MIR = {'east':'west','west':'east','south-east':'south-west','south-west':'south-east','north-east':'north-west','north-west':'north-east','north':'north','south':'south'}
def name(a):
    t = a.get('animation_type') or ''; n = a.get('display_name')
    if n == 'attack': return 'cast'
    if n in ('walk','hit','die','tied','cheer'): return n
    if 'idle' in t: return 'idle'
    if 'walk' in t: return 'walk'
for k in sys.argv[1:]:
    src = f'pixellab/out/mon_{k}_die'; dst = f'pixellab/fixed/mon_{k}'
    shutil.rmtree(dst, ignore_errors=True)
    c = json.load(open(src + '/info.json')); c = c.get('character', c)
    for i, a in enumerate(c['animations']):
        an = name(a)
        if not an: continue
        got = {}
        for j, d in enumerate(a['directions']):
            fs = [Image.open(p) for f in range(len(d['frames'])) if os.path.exists(p := f'{src}/c_animations_{i}_directions_{j}_frames_{f}.png')]
            got[d['direction']] = fs
        for d in MIR:
            fs = got.get(d) or [ImageOps.mirror(x) for x in got.get(MIR[d], [])]
            if not fs: print('없음', k, an, d); continue
            if d not in got: print('뒤집어 채움', k, an, d)
            os.makedirs(f'{dst}/{an}/{d}', exist_ok=True)
            for f, im in enumerate(fs): im.save(f'{dst}/{an}/{d}/{f}.png')
    print(k, sorted(os.listdir(dst)))
