# 정면 가구(픽셀랩 furn_*) → godot/art. 인물 키 = 1.2칸, 1칸 = 158px 로 통일해 그림 크기 자체가 비율이 되게 함
import json
from PIL import Image
R = __file__.rsplit('/', 2)[0]; OUT = R + '/pixellab/out/furn_'; ART = R + '/godot/art/'; U = 158
# 묶음.번호: (높이 칸, [그림 이름들])
M = {'g1.0': (2.25, ['prop_dorm_bed']), 'g1.1': (2.25, ['prop_dorm_bed_messy']), 'g1.2': (2.4, ['prop_noble_bed']), 'g1.3': (1.1, ['prop_dorm_nightstand']),
 'g2.0': (2.3, ['prop_dorm_wardrobe']), 'g2.1': (2.25, ['prop_lib_bookcase']), 'g2.2': (2.25, ['prop_lib_bookcase_b']), 'g2.3': (.85, ['prop_dorm_trunk']),
 'g3.0': (1.7, ['sp_c07_2', 'prop_desk']), 'g3.1': (1.5, ['prop_meet_chair']), 'g3.2': (1.45, ['prop_chair_back']), 'g3.3': (.75, ['prop_dining_bench']),
 'g4.0': (1.5, ['prop_lib_desk']), 'g4.1': (1.45, ['prop_dining_table']), 'g4.2': (1.7, ['sp_c01_1']), 'g4.3': (1.25, ['sp_c02_2']),
 'g5.0': (1.65, ['prop_meet_table']), 'g5.1': (1.55, ['prop_meet_table_broken']), 'g5.2': (1.25, ['prop_meet_chair_broken']), 'g5.3': (1.6, ['prop_lib_stand']),
 'g6.0': (1.95, ['prop_lab_table']), 'g6.1': (2.25, ['prop_lab_shelf']), 'g6.2': (2.2, ['prop_store_shelf']), 'g6.3': (1.35, ['sp_c04_3']),
 'g7.0': (2.0, ['sp_c02_0']), 'g7.1': (1.5, ['sp_c02_1']), 'g7.2': (2.4, ['sp_c02_3']), 'g7.3': (2.2, ['sp_c07_0']),
 'g8.0': (1.4, ['bld_bench']), 'g8.1': (.95, ['prop_crate_a']), 'g8.2': (1.75, ['prop_crate_b']), 'g8.3': (.95, ['prop_crate_c']),
 'g9.0': (1.15, ['bld_flowerpot']), 'g9.1': (1.6, ['prop_ritual_altar']), 'g9.2': (3.2, ['sp_c01_2']), 'g9.3': (2.3, ['sp_c01_0']),
 'g10.0': (1.75, ['prop_candle_stand']), 'g10.1': (1.0, ['prop_barrel_a']), 'g10.2': (1.1, ['prop_barrel_c']), 'g10.3': (1.0, ['prop_barrel_b']),
 'g11.0': (1.0, ['prop_sack_a', 'prop_sack_b']), 'g11.1': (.85, ['prop_jar_a']), 'g11.2': (.85, ['prop_jar_b']), 'g11.3': (.55, ['prop_lib_books']),
 'g12.0': (2.6, ['dec_c02_rug']), 'g12.1': (1.95, ['sp_c04_0']), 'g12.2': (1.6, ['sp_c07_1']), 'g12.3': (1.9, ['sp_c01_3']),
 'g13.0': (1.35, ['sp_c04_1']), 'g13.1': (1.25, ['sp_c04_2']), 'g13.2': (1.0, ['prop_torch_wall']), 'g13.3': (1.4, ['prop_banner_a']),
 'g14.0': (1.4, ['prop_banner_b']), 'g14.1': (1.8, ['prop_armory_rack']), 'g14.2': (1.15, ['prop_armory_shield']), 'g14.3': (2.7, ['bld_stall']),
 'g15.0': (.85, ['prop_chest_closed']), 'g15.1': (1.27, ['prop_chest_open']), 'g15.2': (.95, ['prop_chest_coin']), 'g15.3': (1.23, ['prop_chest_coin_open']),
 'g16.0': (1.05, ['prop_chest_boss']), 'g16.1': (1.32, ['prop_chest_boss_open']), 'g16.2': (1.05, ['prop_chest_rare_closed']), 'g16.3': (1.3, ['prop_chest_rare_open']),
 # 스토리 던전 소품: 놓을 때 .72(큰 것)·.8(중간) 배로 줄여 쓰므로 그만큼 크게 저장
 'g17.0': (1.625, ['sp_d01_0']), 'g17.1': (1.562, ['sp_d01_1']), 'g17.2': (2.917, ['sp_d02_0']), 'g17.3': (3.056, ['sp_d02_1']), 'g18.0': (1.875, ['sp_d02_3']), 'g18.1': (3.056, ['sp_d03_1']), 'g8.2b': (2.431, ['sp_d03_3']), 'g18.3': (2.5, ['sp_d04_1']), 'g19.0': (3.194, ['sp_d04_2']), 'g19.1': (1.875, ['sp_d04_3']), 'g19.2': (2.361, ['sp_d05_1']), 'g19.3': (2.639, ['sp_d06_1']), 'g20.0': (2.222, ['sp_d06_2']), 'g20.1': (1.688, ['sp_d07_2']), 'g20.2': (2.222, ['sp_d09_0']), 'g20.3': (2.917, ['sp_d09_3'])}
meta = json.load(open(ART + 'art.json'))
for k, (h, ids) in M.items():
    g, i = k.split('.'); i = i[0]
    im = Image.open(f'{OUT}{g}/job_storage_urls_frame_{i}.png').convert('RGBA'); im = im.crop(im.getbbox())
    H = round(h * U); W = round(im.width * H / im.height)
    im = im.resize((im.width * 8, im.height * 8), Image.NEAREST).resize((W, H), Image.BOX)
    o = Image.new('RGBA', (W + 8, H + 8)); o.paste(im, (4, 4))
    for n in ids:
        o.save(ART + n + '.png'); meta[n] = {'w': W + 8, 'h': H + 8, 'n': 1, 'b': [[4, 4, W + 3, H + 3]]}
json.dump(meta, open(ART + 'art.json', 'w'), separators=(',', ':'))
print(len(M), '개')
