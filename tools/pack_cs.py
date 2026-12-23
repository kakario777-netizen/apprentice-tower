# PixelLab 결과(pixellab/out) → 컷신용 캐릭터 시트(godot/art/cs/<id>.png + .json)
# 줄 = 동작×4방향(남·서·동·북), 칸 = 장면. 없는 방향은 반대쪽을 좌우로 뒤집거나 서쪽 그림으로 채움.
import json, glob, os
from PIL import Image, ImageOps
OUT = 'pixellab/out'; DST = 'godot/art/cs'; os.makedirs(DST, exist_ok=True)
D4 = ['south', 'west', 'east', 'north']
MIR = {'west': 'east', 'east': 'west'}
def load_anims(folder):
    j = json.load(open(f'{OUT}/{folder}/info.json'))
    res = {}
    for i, a in enumerate(j['animations']):
        nm = a['display_name'] or a['animation_type']
        nm = 'walk3' if nm == 'v3:walking' else nm
        dirs = {}
        for jd, x in enumerate(a['directions']):
            fr = sorted(glob.glob(f'{OUT}/{folder}/c_animations_{i}_directions_{jd}_frames_*.png'), key=lambda p: int(p.rsplit('_', 1)[1][:-4]))
            if fr: dirs[x['direction']] = [Image.open(p).convert('RGBA') for p in fr]
        if dirs: res[nm] = dirs
    return res
def fill(dirs):
    o = {}
    for d in D4:
        if d in dirs: o[d] = dirs[d]
        elif d in MIR and MIR[d] in dirs: o[d] = [ImageOps.mirror(f) for f in dirs[MIR[d]]]
        else:
            src = dirs.get('west') or dirs.get('east') or next(iter(dirs.values()))
            o[d] = src
    return o
def rot(folder):
    r = {}
    for d in D4:
        p = f'{OUT}/{folder}/c_rotation_urls_{d}.png'
        if os.path.exists(p): r[d] = [Image.open(p).convert('RGBA')]
    return r
def pack(cid, anims):
    cell = max(f.width for A in anims.values() for fs in A.values() for f in fs)
    rows = []; meta = {}
    for nm, A in anims.items():
        A = fill(A); meta[nm] = {'row': len(rows), 'n': [len(A[d]) for d in D4]}
        for d in D4: rows.append(A[d])
    W = max(len(r) for r in rows)
    sheet = Image.new('RGBA', (W * cell, len(rows) * cell))
    for y, r in enumerate(rows):
        for x, f in enumerate(r): sheet.paste(f, (x * cell + (cell - f.width) // 2, y * cell + (cell - f.height) // 2), f)
    # 발 위치·키(남쪽 서 있는 그림 기준)
    idle = anims['idle'].get('south') or next(iter(anims['idle'].values()))
    bb = idle[0].getbbox() or (0, 0, cell, cell)
    off = (cell - idle[0].height) // 2
    sheet.save(f'{DST}/{cid}.png')
    json.dump({'cell': cell, 'dirs': D4, 'anims': meta, 'foot': bb[3] + off, 'hgt': bb[3] - bb[1]}, open(f'{DST}/{cid}.json', 'w'))
    print(cid, cell, {k: v['n'] for k, v in meta.items()}, 'foot', bb[3] + off, 'hgt', bb[3] - bb[1])
# 평민·귀족 인물
chars = sorted({f.split('_')[1] if not f.startswith('cs_villager_b') else 'villager_b' for f in os.listdir(OUT) if f.startswith('cs_')})
chars = sorted({('villager_b' if f.startswith('cs_villager_b') else '_'.join(f.split('_')[1:-1])) for f in os.listdir(OUT) if f.startswith('cs_')})
for c in chars:
    anims = {'idle': rot(f'c_cs_{c}')}
    for folder in sorted(glob.glob(f'{OUT}/cs_{c}_*')):
        folder = os.path.basename(folder)
        if c != 'villager_b' and folder.startswith('cs_villager_b'): continue
        for nm, A in load_anims(folder).items():
            if nm not in anims or sum(map(len, A.values())) > sum(map(len, anims[nm].values())): anims[nm] = A
    if 'walk' not in anims: anims['walk'] = anims.pop('walk3')
    else: anims.pop('walk3', None)
    # 손보기: 세레나 남쪽 달리기는 뒤돌아 작아지는 이상한 그림 → 걷기로, 귀부인B 북쪽 걷기 2번째 장 점 튐 → 1번째 장
    if c == 'serena': anims['run']['south'] = anims['walk']['south']
    if c == 'lady_b':
        n = anims['walk'].get('north')
        if n: n[1] = n[0]
    pack(c, anims)
# 기사단(달리기는 서쪽만 → 동쪽은 뒤집기)
for k in ['archer', 'banner', 'captain', 'halberd', 'rider', 'spear', 'torch']:
    anims = {'idle': rot(f'c_ch_{k}')}
    anims.update(load_anims(f'kn_{k}_run'))
    wk = load_anims(f'kn_{k}_walk').get('walk', {}) if os.path.isdir(f'{OUT}/kn_{k}_walk') else {}
    anims['walk'] = dict(anims['run'])
    for d in ('south', 'north'):        # 위아래 걷기를 따로 뽑은 병사는 그 그림으로
        if d in wk: anims['walk'][d] = wk[d][2:] if k == 'spear' and d == 'south' else wk[d]      # 창병 남쪽 앞 2장은 창이 옆으로 누운 준비 자세
    if k == 'captain':
        # 새 기사단장: 달리기 앞 3장은 비스듬한 준비 자세 → 옆모습 6장만, 걷기 그림은 비스듬해서 달리기로, 서 있을 땐 네 발로 선 옆모습(회전 그림 south-west)
        r = anims['run']['west'][3:]
        anims['run'] = {'west': r}; anims['walk'] = {'west': r}
        anims['idle']['west'] = [Image.open(f'{OUT}/c_ch_captain/c_rotation_urls_south-west.png').convert('RGBA')]; anims['idle'].pop('east', None)
    pack('kn_' + k, anims)
