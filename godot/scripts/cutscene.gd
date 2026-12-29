extends Control
class_name Cutscene
# 쯔꾸르(RPG 만들기)식 컷신 — 진짜 맵 위에서 픽셀 인물들이 걷고 뛰며 연기한다.
#  맵: 바닥·벽 타일을 깔고 소품을 세운 작은 장면(MAPS). 같은 맵이 이어지면 인물은 그대로 남아 이어서 움직인다.
#  인물: art/cs/<시트>.png(+json) — 줄 = 동작×방향(남·서·동·북), 칸 = 장면. 주인공 소녀는 art/px8/hero_girl.
#  말풍선은 말하는 인물 머리 위에 붙어 따라다니고, 그림(일러스트)은 인물에게서 작은 팝업 말풍선으로 잠깐만 뜬다.
# 칸마다 저절로 넘어감 · 누르면 다음 · 길게 누르면(0.8초) 전체 건너뛰기 · 패드 A 다음 / B 길게 건너뛰기.
# 어두운 장면(dark): 모든 그림 채도 낮춤+푸른 회색, 위에 흐르는 안개·비·가장자리 어둡게.
#
# 비트 = 한 장면: {map, dark, rain, put, rm, cmds, lines, fx, cam, crowd, lead}
#  put:  [[id, x, y, 방향, 동작?], ...]  — 바로 그 자리에 세움(없으면 만듦). 좌표 단위 = 타일 한 칸.
#  rm:   [id, ...]                         — 치움
#  cmds: [[초, "move", id, x, y, "walk"/"run", 뒷걸음?], [초, "face", id, 방향], [초, "anim", id, 동작, "loop"/"hold"/"rev"],
#         [초, "pop", id, 그림, 보일 초], [초, "emote", id, "!"], [초, "fx", 종류], [초, "topple", 소품이름], [초, "rm", id],
#         [초, "troop", [시트...], y, 시작x, 끝x]]
#  cam:  [x, y] 고정 · "id" 그 인물 따라가기
#   초 대신 "L1" = 둘째 줄이 뜨는 순간, "L1-.3" = 그 0.3초 앞, "E" = 마지막 줄을 다 읽은 때 → 몸짓을 말에 맞춤(줄 번호는 0부터, 쉼 "w"는 안 셈)
#         [초, "sink", id, 걸리는 초] 멀리 떨어지며 작아지고 흐려짐 · 비트 fade = 끝에 어두워지는 초 · [초, "mem", 그림, 가로 자리(0~1), 높이(화면 비율), 초] 스쳐 가는 기억 · [초, "glow", id]
#  줄: ["w", 초] 잠깐 쉼 · ["m", 글] 화면 가운데 독백(말풍선 없음) · ["n", 글] 내레이션 · ["t", 글] 속마음(lead 인물 위) · ["x", 글] 효과음 · ["c", 글] 군중(crowd 인물들 위) · ["s", 인물id, 글] 대사
#  fx: shake · thunder · light · white
const NAMES := {shadow = "???", granny = "할머니", envoy = "왕실 사자", serena = "세레나", leonard = "레너드", maid = "로라", captain = "기사단장", father = "아버지", martha = "마사",
	girl = "", paperbird = "루멘 교수의 편지", lady_a = "귀부인", lady_b = "귀부인", knight = "기사", villager = "마을 사람", noble = "귀족"}
const SHEET := {shadow = "shadow", granny = "granny", envoy = "envoy", g1 = "lady_a", g2 = "noble", g3 = "lady_b", g4 = "noble", g5 = "maid", g6 = "lady_a", v3 = "villager", v4 = "villager_b", serena = "serena", leonard = "leonard", maid = "maid", lady_a = "lady_a", lady_b = "lady_b", noble = "noble", noble2 = "noble",
	father = "father", martha = "martha", captain = "kn_captain", knight = "kn_spear", knight2 = "kn_halberd", knight3 = "kn_torch",
	villager = "villager", villager2 = "villager_b", girl = "girlnight"}

const T := 96.0            # 타일 한 칸(월드 단위)
const S := 2.0             # 픽셀 인물 한 점 = 월드 2 (화면 720p에서 2배, 1080p에서 3배로 딱 맞음)
const VIEW_H := 520.0      # 화면 세로에 보이는 월드 높이(약 5.4칸) — 인물이 크게, 빈 바닥이 덜 보이게

# 소품 크기(그림 칸 256×512 기준 배율)
const PSC := {sp_c01_0 = .6076, sp_c01_1 = .6076, sp_c01_2 = .6076, sp_c01_3 = .6076, sp_c02_0 = .6076, sp_c02_1 = .6076, sp_c02_2 = .6076, sp_c02_3 = .6076,
	sp_c03_0 = .84, sp_c03_1 = .5, sp_c03_2 = .67, sp_c03_3 = .87, sp_c04_0 = .6076, sp_c04_1 = .6076, sp_c04_2 = .6076, sp_c04_3 = .6076,
	sp_c05_0 = 1.35, sp_c05_1 = 1.1, sp_c05_2 = 1.65, sp_c05_3 = .7, sp_c06_0 = .87, sp_c06_1 = 1.45, sp_c06_2 = .75, sp_c06_3 = .68,
	sp_c07_0 = .6076, sp_c07_1 = .6076, sp_c07_2 = .6076, bld_rowen_gate = .78, dec_c02_rug = .45}

# 맵: w·h 칸, floor 바닥 타일, wall(+top) 위쪽 두 줄 벽, road 길 띠, void 벼랑 아래, props [[그림, x, y, 이름?, 벽?, 뒤집기?]]
const MAPS := {
	ballroom = {w = 18, h = 7.4, floor = "tile_s_c01_floor_a", wall = "tile_s_c01_wall_front", top = "tile_s_c01_wall_top",
		props = [["sp_c01_2", 1.2, 2.5], ["sp_c01_0", 4.6, 2.4], ["sp_c01_2", 6.0, 2.5], ["sp_c01_1", 7.9, 2.75], ["sp_c01_1", 10.1, 2.75], ["sp_c01_2", 12.0, 2.5],
			["sp_c01_0", 13.4, 2.4], ["sp_c01_2", 16.8, 2.5], ["sp_c01_3", .7, 4.6], ["sp_c01_3", 17.3, 4.6]],
		add = [["prop_banner_a", 9.0, 1.6, 1.4, "w"], ["prop_meet_chair", 2.6, 2.65, 1.5], ["prop_meet_chair", 3.5, 2.65, 1.5], ["prop_meet_chair", 14.5, 2.65, 1.5],
			["prop_meet_chair", 15.4, 2.65, 1.5], ["dec_f02_0", 7.0, 6.4, 1.0, "d"], ["dec_f02_0", 12.0, 7.2, 1.0, "d"], ["dec_f02_0", 4.6, 5.0, .9, "d"]]},
	parlor = {w = 11, h = 5.6, floor = "tile_s_c01_floor_a", wall = "tile_s_c02_wall_front", top = "tile_s_c02_wall_top",
		props = [["sp_c02_0", 5.5, 2.3], ["sp_c02_1", 9.0, 4.1], ["sp_c02_2", 9.0, 5.1]],
		add = [["dec_c02_rug", 5.5, 4.3, 2.6, "d"], ["prop_noble_bed", 1.8, 3.6, 2.4], ["prop_dorm_nightstand", 3.4, 2.5, 1.1], ["prop_lib_bookcase", 8.1, 2.4, 2.25],
			["prop_dorm_wardrobe", 9.9, 2.4, 2.3], ["prop_candle_stand", 7.0, 2.5, 1.75], ["prop_dorm_trunk", 1.8, 4.6, .85], ["prop_jar_b", .5, 2.5, 1.0]]},
	gate = {w = 20, h = 10, floor = "tile_s_c03_ground", sky = 3.2,
		props = [["sp_c03_0", 1.0, 4.0], ["sp_c03_0", 3.0, 4.0], ["sp_c03_0", 5.0, 4.0], ["bld_rowen_gate", 10.0, 4.3], ["sp_c03_0", 15.0, 4.0],
			["sp_c03_0", 17.0, 4.0], ["sp_c03_0", 19.0, 4.0], ["sp_c03_2", 6.4, 4.4, "flag"], ["sp_c03_2", 13.6, 4.4, "flag2"],
			["sp_c03_1", 7.6, 4.9], ["sp_c03_1", 12.4, 4.9], ["sp_c03_3", 2.4, 9.6], ["sp_c03_3", 17.6, 9.6]],
		add = [["nat_bush_a", 4.0, 4.7, .9], ["nat_bush_b", 16.0, 4.7, .9], ["nat_bush_c", 18.6, 4.8, .7], ["bld_cart", 2.8, 7.8, 1.6], ["prop_barrel_a", 1.2, 6.0, 1.1],
			["prop_barrel_b", 1.9, 6.4, 1.1], ["prop_crate_b", 18.6, 5.2, 1.75], ["prop_crate_a", 17.8, 5.4, .95], ["nat_grass_a", 5.4, 9.0, .5], ["nat_grass_b", 15.0, 9.2, .5],
			["nat_flower_c", 8.4, 9.6, .45], ["nat_grass_c", 11.6, 9.7, .45], ["dec_f02_7", 11.0, 8.7, 1.0, "d"], ["dec_f10_4", 6.0, 8.6, 1.4, "d"], ["dec_f01_0", 14.2, 5.6, .9, "d"]]},
	corridor = {w = 20, h = 5.2, floor = "tile_s_c04_floor_a", wall = "tile_s_c04_wall_front", top = "tile_s_c04_wall_top",
		props = [["sp_c04_0", 1.6, 2.0, "door_l"], ["sp_c04_1", 5.2, 2.6], ["sp_c04_2", 9.6, 2.5], ["sp_c04_3", 13.0, 2.45], ["sp_c04_0", 18.4, 2.0, "door_r"]],
		add = [["prop_torch_wall", 3.4, 1.55, 1.0, "w"], ["prop_torch_wall", 10.6, 1.55, 1.0, "w"], ["prop_torch_wall", 16.8, 1.55, 1.0, "w"],
			["prop_barrel_a", 7.0, 2.6, 1.1], ["prop_barrel_c", 7.95, 2.65, 1.0], ["prop_crate_b", 11.4, 2.55, 1.75], ["prop_jar_a", 14.6, 2.6, .85], ["prop_sack_b", 15.7, 2.65, 1.0],
			["dec_f06_6", 9.6, 4.7, 1.2, "d"], ["dec_f11_7", 14.6, 4.6, 1.0, "d"]]},
	mud = {w = 60, h = 9, rep = 28.0, floor = "tile_s_c05_ground", road = ["tile_s_c05_path", 4.2, 8.8],
		props = [["sp_c05_2", 4.0, 3.9], ["sp_c05_1", 7.4, 4.0], ["sp_c05_0", 10.5, 3.6], ["sp_c05_3", 13.0, 4.0], ["sp_c05_1", 16.0, 4.0],
			["sp_c05_2", 20.0, 3.9], ["sp_c05_1", 23.4, 4.0], ["sp_c05_0", 27.0, 3.6], ["sp_c06_0", 2.0, 8.7], ["sp_c06_0", 12.0, 8.7],
			["sp_c05_0", 18.0, 8.9], ["sp_c06_0", 25.0, 8.7], ["sp_c05_2", 30.0, 3.9]],
		add = [["nat_bush_a", 1.2, 3.9, .9], ["nat_bush_c", 14.6, 4.0, .8], ["prop_barrel_a", 6.2, 4.0, 1.1], ["prop_crate_a", 22.5, 4.1, .95], ["prop_sack_a", 9.2, 4.0, 1.0],
			["bld_cart", 28.0, 8.9, 1.5], ["nat_grass_a", 3.0, 8.5, .5], ["nat_grass_b", 9.0, 8.7, .5], ["nat_grass_c", 15.0, 8.5, .5], ["nat_grass_a", 21.0, 8.6, .5],
			["nat_grass_b", 30.0, 8.7, .5], ["nat_rock_b", 6.2, 8.9, .5], ["nat_rock_a", 22.4, 8.9, .6], ["nat_flower_b", 26.0, 8.4, .4],
			["dec_f10_4", 6.0, 6.0, 1.4, "d"], ["dec_f07_0", 14.0, 5.2, 1.3, "d"], ["dec_f01_5", 23.0, 6.6, 1.4, "d"], ["dec_f09_5", 29.0, 5.4, 1.3, "d"],
			["dec_f08_3", 17.0, 5.9, 1.0, "d"], ["dec_f07_2", 26.0, 6.2, 1.0, "d"], ["dec_f04_5", 10.5, 6.6, 1.4, "d"]]},
	cliff = {w = 20, h = 8, floor = "tile_s_c06_ground", drop = 3.0,
		props = [["sp_c05_0", 8.0, 2.4], ["sp_c06_1", 15.0, 2.5], ["sp_c06_2", 5.4, 7.3], ["sp_c06_2", 12.0, 7.6], ["sp_c06_3", 17.4, 6.9],
			["sp_c06_0", 18.6, 3.0]],
		add = [["nat_deadtree_b", 11.4, 2.6, 2.2], ["nat_rock_c", 4.0, 2.6, .9], ["nat_grass_a", 6.4, 3.0, .5], ["nat_grass_c", 13.4, 5.2, .5], ["nat_grass_b", 9.0, 7.5, .5],
			["nat_bush_b", 17.2, 4.6, .8], ["nat_log", 14.6, 7.5, .7], ["nat_stump", 7.0, 6.9, .6], ["nat_rock_b", 15.8, 3.2, .5], ["nat_grass_a", 3.8, 7.2, .5],
			["dec_f11_7", 10.0, 6.1, 1.2, "d"], ["dec_f04_4", 6.4, 5.6, 1.3, "d"], ["dec_f01_0", 12.8, 3.9, 1.0, "d"],
			["nat_rock_a", 6.0, 2.9, .6], ["nat_bush_c", 9.5, 2.8, .7], ["nat_grass_c", 4.6, 6.8, .5], ["nat_rock_b", 8.6, 7.4, .5], ["nat_grass_b", 11.6, 6.9, .45],
			["dec_f02_7", 5.6, 3.8, 1.0, "d"], ["dec_f11_7", 8.0, 5.3, 1.0, "d"]]},
	garden = {w = 20, h = 10, floor = "tile_s_c06_ground", sky = 2.4, road = ["tile_s_c03_ground", 6.3, 8.1],
		props = [["sp_c03_0", 1.0, 3.0], ["sp_c03_0", 3.0, 3.0], ["sp_c03_0", 5.0, 3.0], ["bld_rowen_gate", 10.0, 3.3], ["sp_c03_0", 15.0, 3.0], ["sp_c03_0", 17.0, 3.0],
			["sp_c03_0", 19.0, 3.0], ["sp_c03_3", 4.0, 4.6], ["sp_c03_3", 16.0, 4.6], ["sp_c03_3", 3.6, 9.6], ["sp_c03_3", 16.4, 9.6]],
		add = [["bld_fountain", 10.6, 6.2, 2.0], ["nat_oak_a", 1.4, 5.8, 3.0], ["nat_oak_b", 18.6, 5.8, 3.0], ["bld_bench", 6.6, 9.0, 1.4], ["bld_bench", 14.4, 9.0, 1.4, "f"],
			["nat_bush_a", 6.0, 4.3, .8], ["nat_bush_b", 14.2, 4.3, .8], ["nat_flower_a", 5.0, 5.6, .45], ["nat_flower_c", 15.4, 5.7, .45], ["nat_flower_b", 12.6, 8.9, .45],
			["nat_flower_a", 2.6, 7.4, .45], ["nat_flower_c", 17.8, 7.6, .45], ["nat_bush_c", 8.6, 9.5, .6], ["dec_f02_0", 9.0, 7.9, 1.0, "d"], ["dec_f02_4", 13.6, 6.0, 1.2, "d"],
			["dec_f02_0", 4.6, 8.2, .9, "d"],
			["nat_flower_b", 4.2, 5.9, .5], ["nat_flower_a", 6.0, 5.8, .5], ["nat_flower_c", 8.4, 5.3, .5], ["nat_flower_a", 13.0, 5.5, .5], ["nat_flower_b", 14.2, 5.9, .5],
			["nat_flower_a", 5.4, 8.8, .5], ["nat_flower_b", 8.0, 8.9, .5], ["nat_flower_c", 10.2, 8.8, .5], ["nat_flower_a", 11.6, 9.0, .5], ["bld_flowerpot", 8.7, 6.1, 1.15], ["bld_flowerpot", 12.5, 6.1, 1.15],
			["nat_grass_a", 3.4, 6.4, .4], ["nat_grass_b", 15.8, 6.4, .4], ["nat_grass_c", 13.2, 8.6, .4], ["nat_bush_a", 3.0, 9.0, .7], ["nat_bush_b", 13.0, 9.4, .6]],
		grow = ["nat_flower_c", 6.7, 6.95, .8]},
	market = {w = 20, h = 9, floor = "tile_s_c05_ground", road = ["tile_s_c05_path", 4.4, 8.0],
		props = [["sp_c05_2", 2.8, 4.0], ["sp_c05_2", 17.4, 4.0], ["sp_c05_3", 12.0, 4.2]],
		add = [["bld_stall", 7.2, 4.2, 2.7], ["bld_stall", 14.4, 4.2, 2.7, "f"], ["prop_barrel_a", 5.2, 4.3, 1.1], ["prop_crate_a", 9.6, 4.3, .95], ["prop_sack_a", 10.2, 4.4, 1.0],
			["bld_well", 15.6, 8.8, 1.2], ["bld_cart", 4.0, 8.9, 1.5], ["nat_grass_a", 1.0, 8.7, .5], ["nat_grass_b", 19.2, 8.6, .5], ["nat_flower_b", 11.0, 8.8, .4],
			["dec_f07_2", 12.0, 6.4, 1.0, "d"], ["dec_f04_5", 6.0, 6.8, 1.4, "d"], ["dec_f08_3", 15.0, 5.6, 1.0, "d"],
			["prop_crate_b", 5.0, 8.7, 1.75], ["prop_sack_b", 6.0, 8.6, 1.0], ["prop_barrel_b", 13.2, 8.7, 1.1], ["prop_jar_a", 12.5, 8.6, .85], ["nat_flower_a", 8.4, 8.7, .45], ["nat_grass_c", 9.6, 8.5, .4],
			["prop_jar_b", 8.9, 4.4, 1.0], ["prop_barrel_c", 12.8, 4.5, 1.1], ["nat_grass_a", 11.2, 4.7, .35], ["nat_grass_b", 6.0, 4.75, .35], ["nat_bush_a", 1.0, 4.3, .8]]},
	study = {w = 10, h = 5.6, floor = "tile_s_c04_floor_a", wall = "tile_s_c02_wall_front", top = "tile_s_c02_wall_top",
		props = [["sp_c04_0", 1.1, 2.0, "door_l"], ["sp_c07_2", 6.2, 3.2], ["sp_c02_3", 9.4, 2.35]],
		add = [["prop_lib_bookcase", 2.8, 2.35, 2.25], ["prop_lib_bookcase", 4.6, 2.35, 2.25], ["prop_lib_bookcase", 8.1, 2.35, 2.25], ["dec_c02_rug", 6.2, 4.4, 2.0, "d"],
			["prop_banner_b", 6.35, 1.55, 1.2, "w"], ["prop_candle_stand", 9.4, 3.7, 1.75], ["prop_meet_chair", 9.2, 5.0, 1.5],
			["prop_dorm_trunk", .95, 5.0, .85], ["prop_lib_books", 2.3, 5.0, .55]]},
	balcony = {w = 18, h = 7, floor = "tile_s_c01_floor_a", sky = 2.6,
		props = [["sp_c03_0", 1.0, 2.9], ["sp_c03_0", 3.0, 2.9], ["sp_c03_0", 5.0, 2.9], ["sp_c03_0", 7.0, 2.9], ["sp_c03_0", 9.0, 2.9], ["sp_c03_0", 11.0, 2.9],
			["sp_c03_0", 13.0, 2.9], ["sp_c03_0", 15.0, 2.9], ["sp_c03_0", 17.0, 2.9], ["sp_c01_3", 3.4, 3.6], ["sp_c01_3", 14.6, 3.6]],
		add = [["prop_candle_stand", 6.0, 3.4, 1.75], ["prop_candle_stand", 12.0, 3.4, 1.75], ["nat_bush_a", 1.2, 6.6, .8], ["nat_bush_b", 16.8, 6.6, .8], ["dec_f02_0", 9.4, 5.4, .9, "d"]]},
	abyss = {w = 12, h = 6, hollow = true, floor = ""},
	attic = {w = 10, h = 5.6, floor = "tile_s_c04_floor_a", wall = "tile_s_c04_wall_front", top = "tile_s_c04_wall_top",
		props = [["sp_c07_1", 4.4, 1.72, "", true], ["sp_c07_0", 6.3, 2.35], ["sp_c07_2", 8.5, 2.75], ["sp_c04_1", 8.9, 5.0]],
		add = [["dec_c02_rug", 4.4, 4.3, 2.4, "d"], ["prop_dorm_bed", 1.3, 3.5, 2.25, "", "bed"], ["prop_dorm_nightstand", 2.7, 2.45, 1.1], ["prop_dorm_trunk", 1.3, 4.9, .85],
			["prop_lib_books", 2.6, 5.0, .55], ["prop_cobweb_l", .55, 1.1, 1.0, "w"], ["prop_cobweb_r", 9.45, 1.1, 1.0, "w"], ["dec_f09_0", 6.4, 4.7, .7, "d"]]},
}

const PROLOGUE := [
	# ───── 맨 앞: 벼랑 끝을 먼저 잠깐 보여 주고 → 보름 전으로 ─────
	{music = "cs_chase", map = "cliff", dark = true, rain = true, cam = [6.6, 4.4], put = [["serena", 5.6, 4.6, "east"], ["captain", 11.4, 4.6, "west"], ["knight", 12.6, 3.6, "west"], ["knight3", 12.7, 5.9, "west"]],
		cmds = [[.7, "snd", "sword"], [0.3, "fx", "thunder"], [0.4, "move", "captain", 9.0, 4.6, "run"], [0.5, "move", "knight", 11.2, 3.6, "run"], [0.5, "move", "knight3", 11.3, 5.9, "run"], ["L1+.8", "move", "serena", 3.9, 4.6, "walk", true]],
		line_at = .5, lines = [["x", "콰르릉!"], ["s", "captain", "더는 도망칠 곳이 없다, 마녀!"], ["w", .5], ["t", "한 걸음만 더 물러서면… 끝이야."]]},
	{cmds = [["L0-.8", "snd", "heart", .9], ["L0-.6", "pop", "serena", "p_mouth", 3.0], ["E+.2", "fx", "white"]], line_at = .9, lines = [["s", "serena", "살려 줘."], ["w", .6], ["t", "겨우 보름 전만 해도… 난 웃고 있었는데."]]},
	# ───── 기: 빛나던 날들 ─────
	# 로웬 저택 정원, 봄 아침
	{music = "cs_spring", map = "garden", white = true, line_at = 1.5, place = "보름 전 봄날 · 로웬 백작가의 정원", cam = [10.0, 6.0], put = [["serena", 15.0, 7.3, "west"], ["martha", 16.4, 7.5, "west"]],
		cmds = [[0.9, "move", "serena", 8.0, 7.2, "walk"], [0.9, "move", "martha", 9.6, 7.5, "walk"]],
		lines = [["n", "나는 로웬 백작가의 외동딸, 세레나 로웬."], ["n", "그 봄날까지, 내 세상은 꽃처럼 환했다."]]},
	{line_at = 2.4, cmds = [[0.0, "move", "serena", 7.8, 7.1, "walk"], [0.4, "face", "serena", "west"], [0.8, "anim", "serena", "cast", "hold"], [1.2, "spark", "serena", "#ffd6ef"], [1.4, "grow"],
			["L1-.2", "anim", "martha", "gasp", "hold"], ["L1+.2", "anim", "serena", "idle"], ["L2-.3", "face", "serena", "east"], ["L2+1.2", "anim", "martha", "idle"], ["E", "emote", "martha", "♪"]],
		lines = [["t", "…또 피었네."], ["s", "martha", "아, 아가씨! 또…! 누가 보면 어쩌시려고요."], ["s", "serena", "쉿, 마사. 우리 둘만의 비밀이야."], ["w", .5]]},
	{put = [["father", 16.4, 7.0, "west"]], cmds = [[0.0, "anim", "martha", "idle"], [0.0, "move", "martha", 5.7, 7.8, "walk"], [0.0, "move", "father", 9.2, 7.0, "walk"], [1.7, "face", "martha", "east"], [1.2, "face", "serena", "east"],
			["L1-.7", "anim", "father", "give", "hold"], ["L1+.3", "pop", "serena", "p_brooch", 4.6]],
		lines = [["s", "father", "세레나, 생일 축하한다."], ["w", .6], ["s", "father", "네 어머니가 꼭 너에게 주라고 했던 브로치란다."], ["s", "serena", "어머니의… 평생 소중히 할게요, 아버지."]]},
	{cmds = [[0.0, "anim", "father", "idle"], ["L1+1.0", "emote", "father", "…"], ["L3-.3", "face", "father", "south"], ["L3+1.6", "face", "father", "west"]], line_at = .6,
		lines = [["s", "serena", "어머니는… 어떤 분이셨어요?"], ["w", .4], ["s", "father", "너처럼, 손끝이 참 따뜻한 사람이었지."], ["s", "serena", "초상화 한 장 없잖아요. 왜 다들 어머니 이야기만 나오면 조용해져요?"], ["w", 1.6], ["s", "father", "…네가 조금 더 크면, 그때 다 말해 주마."], ["w", .4]]},
	{put = [["leonard", 16.4, 7.1, "west"]], cmds = [[0.0, "move", "father", 11.0, 7.9, "walk"], [0.2, "move", "leonard", 9.2, 7.1, "walk"], [1.4, "face", "father", "west"],
			["L0-.8", "anim", "leonard", "kneel", "hold"], ["L1+1.0", "emote", "martha", "♪"], ["L2", "anim", "leonard", "idle"]],
		lines = [["w", .8], ["s", "leonard", "세레나 영애. 이번 황궁 무도회, 제 팔을 잡아 주시겠습니까?"], ["s", "serena", "…기꺼이요, 레너드 경."], ["n", "그때는 몰랐다. 그 손이 가장 먼저 나를 놓을 줄은."]]},
	# ───── 승: 금이 가다 ─────
	# 로라: 자매 같은 하녀 → 아픈 동생(테오) → 협박 → 목걸이 → 고발 → 고백
	{map = "parlor", place = "다음 날 아침 · 세레나의 방", cam = [5.5, 3.9], put = [["serena", 5.0, 4.4, "south"], ["maid", 5.9, 4.1, "west"]],
		cmds = [["L0-.4", "snd", "brush", .9], ["L1-.3", "face", "serena", "east"], ["L1+1.6", "emote", "maid", "♪"]], line_at = 1.0,
		lines = [["s", "maid", "아가씨, 가만히 좀 계세요. 머리가 또 엉켰잖아요."], ["s", "serena", "로라 손이 제일 편한걸. 어릴 때부터 그랬어."], ["n", "로라는 하녀였지만, 내게는 언니나 다름없었다."]]},
	{cmds = [["L1-.3", "face", "maid", "south"], ["L2-.4", "emote", "serena", "!"], ["L3-.3", "face", "maid", "west"], ["L5-.3", "face", "maid", "south"]],
		lines = [["s", "serena", "참, 테오는 좀 어때? 열은 내렸어?"], ["w", .4], ["s", "maid", "…아직이요. 의원님이 약을 바꿔야 한대요. 금화 서른 닢이라고…"], ["s", "serena", "서른 닢? 왜 이제 말해. 아버지께 말씀드릴게!"], ["s", "maid", "안 돼요! 벌써 세 번이나 도와주셨잖아요. 더는, 염치가 없어요."], ["s", "serena", "염치는 무슨. 우린 가족이잖아."], ["w", 1.3], ["s", "maid", "네… 아가씨."]]},
	{lead = "maid", talk_moving = true, cmds = [["L0+4.0", "snd", "dooropen"], ["L0+1.4", "move", "serena", 6.6, 7.2, "walk"], ["L0+4.6", "rm", "serena"], ["L1-.6", "face", "maid", "south"], ["L2+1.0", "emote", "maid", "…"]],
		lines = [["s", "serena", "장터에서 테오 줄 사과라도 사 올게. 기다려!"], ["w", 1.8], ["t", "금화 서른 닢. 내 십 년 치 품삯."], ["w", 1.2], ["t", "고마운데… 고마운데 왜 이렇게, 비참하지."], ["w", .6]]},
	# 마을 장터, 낮
	{map = "market", place = "며칠 뒤 · 마을 장터", cam = [10.0, 5.2], crowd = ["v4", "g3"], put = [["serena", 15.4, 6.2, "west"], ["martha", 16.6, 6.5, "west"], ["granny", 5.0, 6.6, "east"],
			["v4", 6.6, 5.2, "south"], ["g3", 13.8, 5.2, "south"]],
		cmds = [[0.2, "move", "serena", 11.2, 6.3, "walk"], [0.2, "move", "martha", 12.5, 6.6, "walk"], ["L1-.3", "face", "serena", "east"], ["L1+.6", "move", "granny", 8.4, 6.6, "walk"],
			["L2-.5", "anim", "granny", "fall", "hold"], ["L2+.2", "face", "serena", "west"], ["L2+.3", "emote", "serena", "!"], ["L2+.4", "emote", "martha", "!"]],
		lines = [["s", "martha", "로라 동생 줄 사과요? 제일 붉은 걸로 고르세요."], ["s", "serena", "응. 테오가 사과를 제일 좋아한댔어."], ["w", .7], ["s", "granny", "아이고, 내 손…!"], ["w", .4]]},
	{crowd = ["v4", "g3"], cmds = [[0.0, "move", "serena", 9.5, 6.6, "run"], ["L0+1.5", "anim", "serena", "cast", "hold"], ["L0+2.0", "spark", "serena", "#fff1a8"], ["L1-.2", "anim", "granny", "idle"], ["L1+1.2", "anim", "serena", "idle"],
			["L3-.4", "face", "v4", "east"], ["L3-.3", "emote", "v4", "!"], ["L4-.4", "face", "g3", "west"], ["L4-.3", "emote", "g3", "!"]],
		lines = [["s", "serena", "괜찮으세요? 잠깐만요…"], ["w", .8], ["s", "granny", "…어? 하나도 안 아프네?"], ["s", "granny", "참 따뜻한 손이구먼. 고마워요, 아가씨."], ["w", .3], ["c", "방금… 손이 빛나지 않았어?"], ["c", "로웬가 아가씨가…?"], ["w", .3]]},
	{crowd = ["v4"], cmds = [["L1-.4", "face", "granny", "west"], ["L1-.2", "emote", "serena", "!"], ["L2-.6", "move", "martha", 10.6, 6.8, "run"], ["L2+.3", "face", "serena", "east"]],
		lines = [["c", "요즘 저런 걸 두고 마녀라고 한다던데…"], ["w", .3], ["s", "granny", "떼끼! 고쳐 줬으면 고마운 줄 알아야지!"], ["w", .3], ["s", "martha", "아가씨, 어서 가요. 다들 보고 있어요."]]},
	{music = "cs_shadow", lead = "shadow", cam = [8.4, 5.2], put = [["shadow", 5.4, 5.3, "east"]], cmds = [[0.6, "emote", "shadow", "…"], ["E-.2", "move", "shadow", 1.0, 5.2, "walk"], ["E+.2", "face", "serena", "west"], ["E+2.0", "rm", "shadow"]],
		line_at = 1.6, lines = [["t", "…찾았다. 로웬의 딸."], ["w", .4]]},
	{lead = "serena", cmds = [["L0-.3", "emote", "serena", "…"]], line_at = .6, lines = [["t", "…방금, 누가 보고 있었던 것 같은데."]]},
	# 아버지 서재, 그날 밤
	{map = "study", dark = true, place = "그날 밤 · 아버지의 서재", cam = [7.4, 4.0], put = [["father", 4.9, 4.4, "east"], ["envoy", 7.5, 4.5, "west"], ["serena", 1.6, 3.0, "east"]],
		cmds = [["L1+1.5", "emote", "father", "!"]],
		line_at = .9, lines = [["s", "father", "이 밤중에, 왕실에서 무슨 일이오."], ["s", "envoy", "장터에서 따님이 노파의 손을 고쳤다지요. 본 사람이 여럿입니다."], ["w", 1.3], ["s", "father", "…약초를 발라 준 것뿐이오."], ["s", "envoy", "지난달 벨로아 남작도 그렇게 말했지요. 그 집은 지금, 재만 남았습니다만."]]},
	{cmds = [["L0-.3", "emote", "serena", "!"], ["L1+.2", "anim", "father", "block", "hold"], ["L2", "anim", "father", "idle"]],
		lines = [["s", "father", "지금, 나를 협박하는 거요?"], ["s", "envoy", "충고입니다. 황궁 무도회에는 꼭 따님과 함께 오십시오."], ["s", "envoy", "오지 않으면… 숨기는 게 있다고 여길 테니까요."], ["w", .4]]},
	{lead = "serena", cam = [6.0, 4.0], cmds = [["L0-.3", "emote", "serena", "…"], ["L1-.2", "face", "serena", "south"]], line_at = .9, lines = [["t", "마녀 사냥…? 내가, 그 손을 고쳐 줘서…?"], ["w", 1.4], ["t", "나 때문에, 우리 집이."]]},
	{rm = ["envoy"], cam = [7.4, 4.0], cmds = [[0.6, "move", "serena", 3.8, 4.5, "walk"], [1.0, "face", "father", "west"], ["L3-.2", "emote", "father", "…"]],
		lines = [["w", .3], ["s", "serena", "아버지… 다 들었어요. 제가 그 손을 못 본 척했으면…"], ["w", 1.0], ["s", "father", "아니다. 그건 잘못이 아니야. 절대로."], ["w", 1.0], ["s", "father", "무도회만 넘기자. 그다음엔, 네 어머니 고향으로 가자꾸나. 둘이서."], ["s", "serena", "거기선… 꽃을 피워도 돼요?"], ["w", 1.3], ["s", "father", "그래. 온 들판에 피워도 된다."], ["w", .6]]},
	# 같은 밤, 정원 뒤편
	{map = "garden", dark = true, place = "같은 시각 · 저택 뒤뜰", cam = [14.6, 6.6], lead = "maid", put = [["maid", 13.6, 7.4, "south"]],
		cmds = [["L1-.3", "anim", "maid", "tremble", "hold"]], line_at = 1.3,
		lines = [["t", "내일까지 서른 닢을 못 내면… 의원님이 더는 안 오신대."], ["t", "테오… 누나가, 어떡하면 좋지."], ["w", .4]]},
	{put = [["shadow", 19.6, 7.3, "west"]], talk_moving = true, cmds = [[0.2, "move", "shadow", 15.2, 7.3, "walk"], ["L1-.4", "anim", "maid", "idle"], ["L1-.4", "face", "maid", "east"], ["L1-.3", "emote", "maid", "!"], ["L2-.4", "anim", "shadow", "give", "hold"], ["L4-.3", "emote", "maid", "…"]], line_at = 1.9,
		lines = [["s", "shadow", "동생이, 많이 아프다지."], ["s", "maid", "누, 누구세요? 테오를 어떻게…"], ["w", .4], ["x", "짤랑"], ["s", "shadow", "금화 백 닢이다. 약값을 치르고도, 남쪽에 집 한 채를 살 돈이지."], ["s", "maid", "저한테 왜… 이런 큰돈을…"], ["w", .3]]},
	{cmds = [["L1-.4", "emote", "maid", "!"], ["L2-.2", "anim", "maid", "shout", "hold"], ["L3-.2", "anim", "maid", "idle"]],
		lines = [["s", "shadow", "별것 아니다. 이 목걸이를, 네 아가씨 방 서랍에 넣어 두어라."], ["s", "maid", "이건, 왕녀 전하의 목걸이잖아요! 그럼 아가씨가 도둑으로 몰려요!"], ["w", 1.1], ["s", "maid", "못 해요. 아가씨는 저를… 가족이라고 하신 분이에요."], ["w", 1.2], ["s", "shadow", "가족? 가족이 남의 머리를 빗기고, 품삯을 받던가."], ["w", .5]]},
	{cmds = [[0.0, "face", "maid", "south"], ["L1-.3", "anim", "maid", "tremble", "hold"], ["L2-.3", "anim", "maid", "idle"], ["L2-.3", "face", "maid", "east"]],
		lines = [["s", "shadow", "저 아이는 백작가 아가씨다. 하룻밤 꾸중이면 끝날 일이야."], ["s", "shadow", "하지만 네 동생은… 하룻밤도 못 버티겠지."], ["w", 2.0], ["s", "maid", "정말… 꾸중으로 끝나는 거죠? 아무도, 안 다치는 거죠?"], ["w", 1.1], ["s", "shadow", "물론이다."], ["w", .5]]},
	{lead = "maid", cmds = [[0.0, "anim", "shadow", "idle"], [0.2, "move", "shadow", 20.4, 7.0, "walk"], [2.8, "rm", "shadow"], ["L0-.3", "face", "maid", "south"], ["L1-.3", "anim", "maid", "tremble", "hold"]], line_at = 2.2, lines = [["t", "하룻밤이면 된댔어. 하룻밤이면…"], ["w", 1.2], ["t", "아가씨라면… 용서해 주실 거야."], ["w", .6]]},
	# 무도회 날 저녁: 목걸이를 넣고 — 하필 그때, 아가씨가 약값을 건넴
	{map = "parlor", dark = true, place = "무도회 날 저녁 · 세레나의 방", cam = [5.5, 3.9], lead = "maid", put = [["maid", 6.6, 4.4, "west"]],
		cmds = [[0.8, "move", "maid", 3.6, 3.3, "walk"], [2.6, "face", "maid", "north"], ["L0+.8", "emote", "maid", "…"]], line_at = 2.9, lines = [["x", "드르륵"], ["w", .8], ["t", "넣었어. 이제… 모른 척하기만 하면 돼."], ["w", .3]]},
	{put = [["serena", 6.6, 6.9, "north"]], talk_moving = true, cmds = [[0.0, "snd", "dooropen"], [0.0, "move", "serena", 5.0, 3.8, "walk"], ["L0+.4", "face", "maid", "east"], ["L0+.4", "emote", "maid", "!"], ["L1-.3", "face", "serena", "west"], ["L2-.2", "anim", "serena", "cast", "hold"], ["L4+.5", "anim", "serena", "idle"]], line_at = 1.4,
		lines = [["s", "serena", "로라? 거기서 뭐 해?"], ["w", 1.0], ["s", "maid", "아, 아니에요! 머리핀을… 찾느라고요."], ["w", 0.9], ["s", "serena", "마침 잘됐다. 손 좀 줘 봐."], ["x", "짤랑"], ["s", "serena", "테오 약값이야. 귀걸이를 하나 팔았어. 아버지껜 비밀이다?"], ["w", .8]]},
	{talk_moving = true, cmds = [["L2+2.0", "snd", "dooropen", .8], ["L0-.3", "anim", "maid", "tremble", "hold"], ["L1+.6", "emote", "serena", "♪"], ["L2+.8", "move", "serena", 6.6, 7.4, "run"], ["L2+2.6", "rm", "serena"]],
		lines = [["s", "maid", "아가씨가 왜… 저 같은 걸 위해서…"], ["s", "serena", "또 그런다. 가족이라니까."], ["s", "serena", "앗, 늦겠다! 다녀올게, 로라!"], ["w", 1.4]]},
	{lead = "maid", cmds = [["L0-.3", "anim", "maid", "idle"], ["L0-.3", "face", "maid", "north"], ["L0-.4", "emote", "maid", "!"]], lines = [["w", .5], ["t", "꺼내야 해. 지금이라도… 지금이라도!"], ["w", .3]]},
	{put = [["shadow", 7.3, 4.6, "west"]], cmds = [["L0+.3", "face", "maid", "east"], ["L0+.4", "emote", "maid", "!"], ["L1+1.8", "move", "shadow", 5.0, 3.9, "walk"], ["L2-.3", "anim", "maid", "tremble", "hold"]], line_at = 1.0,
		lines = [["s", "shadow", "서랍은… 잘 닫았나?"], ["w", 1.2], ["s", "maid", "이제 돈은 필요 없어요. 돌려드릴게요! 그러니까 제발…"], ["w", 1.3], ["s", "shadow", "늦었다. 넌 이미, 이쪽 사람이야."], ["w", .7]]},
	# 황궁 무도회 — 행복의 정점
	{music = "cs_ball", map = "ballroom", place = "그날 밤 · 황궁 무도회", cam = [9.0, 3.7],
		put = [["lady_a", 5.0, 4.1, "east"], ["lady_b", 6.1, 4.7, "west"], ["noble", 13.0, 3.9, "east"], ["noble2", 14.2, 3.9, "west"],
			["g1", 3.6, 5.7, "east"], ["g2", 4.8, 6.0, "west"], ["g3", 13.7, 6.3, "west"], ["g4", 12.5, 6.5, "east"], ["serena", 14.4, 5.0, "west"], ["leonard", 15.4, 4.9, "west"]],
		cmds = [[0.3, "move", "serena", 9.2, 5.1, "walk"], [0.3, "move", "leonard", 10.3, 5.0, "walk"], [2.9, "face", "serena", "east"], ["L2+.8", "emote", "serena", "♪"]],
		line_at = .8, lines = [["n", "그날 밤, 나는 세상에서 가장 행복한 아가씨였다."], ["s", "leonard", "오늘 밤은, 그대가 가장 아름답소."], ["s", "serena", "후훗. 레너드 경도 근사하세요."]]},
	{crowd = ["lady_a", "lady_b", "lady_a"], cmds = [["L0+1.2", "face", "serena", "west"], ["L1-.2", "face", "lady_b", "east"], ["L1+.6", "emote", "serena", "…"], ["L2-.2", "face", "lady_b", "west"]],
		lines = [["c", "장터에서 손이 빛났다던데요?"], ["c", "로웬가 근처에선 겨울에도 꽃이 핀대요."], ["c", "요즘 마녀 사냥이 한창인데…"], ["w", .4]]},
	{lead = "serena", cmds = [["L1+.4", "snd", "cloth", .5], [0.2, "face", "serena", "east"], ["L2+.9", "move", "leonard", 16.6, 4.8, "walk"], ["L2+3.8", "rm", "leonard"]], talk_moving = true,
		lines = [["t", "…괜찮아. 레너드가 곁에 있으니까."], ["s", "leonard", "잠시 바람 좀 쐬고 오겠소."], ["s", "serena", "네. 금방 돌아오셔야 해요."], ["w", 1.6]]},
	# 발코니 — 밀담
	{music = "cs_shadow", map = "balcony", dark = true, place = "같은 시각 · 황궁 발코니", cam = [9.0, 4.0], put = [["leonard", 2.6, 5.0, "east"], ["shadow", 10.6, 4.7, "west"]],
		cmds = [[0.2, "move", "leonard", 7.4, 4.7, "walk"], ["L2+1.0", "emote", "leonard", "…"]],
		lines = [["s", "shadow", "늦었군, 레너드 경."], ["s", "leonard", "하나만 묻겠소. 그녀는… 정말 마녀요?"], ["s", "shadow", "그게 중요한가? 다들 그렇게 믿게 될 거라는 게 중요하지."], ["w", .4]]},
	{cmds = [["L1-.3", "face", "leonard", "south"], ["L3-.3", "face", "leonard", "east"], ["L3-.2", "anim", "leonard", "cold", "hold"]],
		lines = [["s", "shadow", "마녀의 약혼자로 함께 타겠나, 마녀를 고발한 영웅이 되겠나."], ["w", 1.5], ["s", "leonard", "방금 나더러… 근사하다고 했소. 그렇게, 웃으면서."], ["s", "shadow", "로웬의 영지 절반. 그리고 경의 목숨. 값은 충분할 텐데."], ["w", 1.8], ["s", "leonard", "…오늘 밤, 끝내겠소."]]},
	{lead = "shadow", cmds = [[0.2, "move", "leonard", 1.6, 5.0, "walk"], [2.9, "rm", "leonard"], ["L0-.4", "emote", "shadow", "…"]], line_at = 1.8, lines = [["t", "약혼자도, 하녀도. 사람은 참… 쉽게 무너져."], ["w", .5]]},
	# ───── 전: 무너지다 ─────
	{music = "cs_betray", map = "ballroom", dark = true, cam = [9.0, 3.7], crowd = ["g4"], put = [["lady_a", 5.0, 4.1, "east"], ["lady_b", 6.1, 4.7, "east"], ["noble", 13.0, 3.9, "west"], ["noble2", 14.2, 3.9, "west"],
			["g1", 3.6, 5.7, "east"], ["g2", 4.8, 6.0, "east"], ["g3", 13.7, 6.3, "west"], ["g4", 12.5, 6.5, "west"], ["serena", 9.0, 5.1, "east"], ["leonard", 14.6, 5.0, "west"]],
		cmds = [["L2-.3", "snd", "gasp"], [0.4, "move", "leonard", 10.9, 5.0, "walk"], ["L1-.6", "anim", "leonard", "cold", "hold"]], talk_moving = true,
		lines = [["s", "serena", "레너드 경! 어디 계셨어요, 한참 찾았…"], ["w", 1.1], ["s", "leonard", "세레나 영애. 이 약혼은, 없던 일로 하겠소."], ["w", 1.6], ["c", "…지금, 뭐라고 했지?"]]},
	{cmds = [[0.0, "emote", "serena", "!"], [0.3, "pop", "serena", "p_teacup", 2.2], [0.3, "fx", "shake", 1.2]],
		line_at = .3, lines = [["x", "쨍그랑"], ["w", 1.1], ["s", "serena", "레너드…? 갑자기 왜 그래요."], ["w", 1.1], ["s", "leonard", "장터에서 그대 손이 빛나는 걸 본 사람이, 한둘이 아니오."]]},
	{crowd = ["lady_a"], cmds = [["L1+.3", "emote", "serena", "!"], ["L2-.3", "face", "serena", "east"]],
		lines = [["s", "serena", "그건… 다친 분을 도와드린 것뿐이에요!"], ["c", "어머, 인정했어. 방금 인정한 거 맞지?"], ["w", .3], ["s", "serena", "레너드, 저를 보세요. 제 눈을 보고 말해 주세요."], ["w", .4]]},
	{cmds = [[0.0, "anim", "leonard", "idle"], [0.0, "face", "leonard", "east"], ["L1-.4", "face", "leonard", "west"], ["L1-.3", "anim", "leonard", "scorn", "hold"]], line_at = .9,
		lines = [["s", "leonard", "…그 눈이, 무서운 거요."], ["w", 1.5], ["s", "leonard", "마녀와 혼인할 생각은 없소. 그 손, 두 번 다시 내게 내밀지 마시오."], ["w", .4]]},
	{put = [["maid", 3.2, 5.3, "east"]], cmds = [["L0+2.6", "snd", "gasp"], [0.0, "move", "maid", 7.3, 5.3, "run"], [0.9, "face", "serena", "west"], ["L0-.4", "anim", "maid", "shout", "hold"], ["L1-.5", "emote", "serena", "!"], ["L2-.3", "face", "maid", "south"], ["L2-.2", "anim", "maid", "tremble", "hold"]],
		lines = [["w", .4], ["s", "maid", "사라진 왕녀 전하의 목걸이가… 아가씨 방 서랍에서 나왔어요!"], ["w", 1.6], ["s", "serena", "로라…? 네가 왜…"], ["w", 1.2], ["s", "maid", "죄송해요… 죄송해요, 아가씨. 테오가… 테오가…"]]},
	{lead = "serena", cmds = [["L0-.2", "emote", "serena", "…"]], line_at = .7, lines = [["t", "탓할 수가 없었다. 그 애 손이, 나보다 더 떨리고 있어서."], ["w", .4]]},
	{crowd = ["lady_a", "g4"], cmds = [["L1-.2", "face", "serena", "south"], ["L2-.2", "face", "serena", "east"], ["L3-.3", "face", "serena", "south"]],
		lines = [["s", "serena", "아니에요! 전 그런 목걸이, 본 적도 없어요!"], ["c", "어머, 마녀에 도둑이기까지."], ["c", "로웬가도 끝이군."], ["s", "serena", "제발… 한 분이라도 믿어 주세요!"]]},
	{put = [["father", 14.6, 5.5, "west"]], cmds = [[0.0, "move", "father", 8.2, 5.6, "run"], ["L0-.6", "anim", "father", "block", "hold"], ["L1-.2", "face", "serena", "west"], ["L2-.3", "anim", "father", "idle"], ["L2-.3", "face", "father", "east"]],
		lines = [["w", .6], ["s", "father", "내 딸에게서 물러서시오!"], ["s", "serena", "아버지…!"], ["s", "father", "고개 숙이지 마라, 세레나. 넌 잘못한 게 없어. 집에 가자."]]},
	{map = "parlor", dark = true, place = "그날 밤 · 세레나의 방", cam = [9.0, 4.4], lead = "serena", put = [["serena", 5.4, 5.2, "north"]],
		cmds = [[0.4, "move", "serena", 5.4, 4.5, "walk"], [1.0, "face", "serena", "south"], ["L2-.8", "anim", "serena", "cry", "hold"]], line_at = 1.4,
		lines = [["t", "울면 지는 거야. 내일도 웃어야 해."], ["t", "날이 밝으면 다들 오해였다고 해 줄 거야."], ["w", 1.5], ["t", "…그런데 왜, 눈물이 멈추지 않지."], ["w", .6]]},
	{put = [["father", 7.2, 7.0, "north"]], cmds = [[0.0, "snd", "dooropen", .8], [0.0, "move", "father", 6.6, 4.6, "walk"], [1.5, "face", "father", "west"], ["L1-.6", "anim", "serena", "idle"], ["L1-.6", "face", "serena", "east"], ["L3-.4", "face", "father", "south"], ["L4-.4", "emote", "serena", "!"], ["L5-.3", "face", "father", "west"]],
		lines = [["s", "father", "세레나. 짐은 꾸려 두었다. 날이 밝기 전에 떠나자."], ["s", "serena", "도망치면… 제가 마녀라고 인정하는 거잖아요."], ["s", "serena", "전 아무 잘못도 안 했어요. 재판에서 전부 말할게요!"], ["w", 1.8], ["s", "father", "…네 어머니도, 꼭 그렇게 말했단다."], ["w", 1.3], ["s", "serena", "네…? 어머니가, 왜…"], ["w", 1.4], ["s", "father", "나는 두 번은 못 잃는다. 가자, 세레나."], ["w", .5]]},
	# 3장. 잡으러 오다 — 성문
	{map = "gate", dark = true, place = "날이 밝기 전 · 로웬 저택 정문", cam = [10.0, 5.9], put = [["father", 7.6, 6.7, "east"], ["serena", 6.2, 7.2, "east"], ["captain", 17.4, 7.0, "west"], ["knight", 18.4, 6.0, "west"],
			["knight2", 18.8, 7.9, "west"], ["knight3", 20.0, 6.4, "west"]],
		cmds = [[0.0, "snd", "hooves", .55], ["L1+.2", "snd", "neigh", .6], [0.5, "fx", "shake"], [1.0, "move", "captain", 11.8, 7.0, "run"], [1.2, "move", "knight", 13.6, 6.0, "run"], [1.3, "move", "knight2", 13.8, 7.9, "run"],
			[1.5, "move", "knight3", 15.0, 6.6, "run"], [0.8, "emote", "serena", "!"], [0.8, "emote", "father", "!"]], line_at = .5,
		lines = [["x", "쾅! 쾅!"], ["w", .5], ["s", "serena", "아버지, 우리 마차가 온 거예요?"], ["w", 1.4], ["s", "father", "…아니다. 우리 마차가 아니야."], ["s", "father", "내 뒤에 있거라, 세레나."]]},
	{cmds = [["L4+.3", "snd", "sword"], ["L1-.2", "emote", "father", "!"], ["L3-.3", "emote", "serena", "!"]], lines = [["s", "captain", "왕명이다. 로웬가는 마녀를 품은 죄로 작위와 재산을 몰수한다!"], ["s", "father", "재판도 없이, 이게 무슨 짓이오!"], ["s", "captain", "재판은 필요 없다. 증인이 둘이나 나섰으니까."], ["w", 1.0], ["s", "serena", "증인이… 둘?"], ["s", "captain", "백작을 끌어내라!"]]},
	# 붙잡혀 끌려가는 동안은 말이 없고, 멈춰 세워진 뒤에야 돌아보며 외친다
	# 병사가 아버지를 마주 본 채 바로 옆에 붙어 뒷걸음으로 천천히 끌고 감
	{cam = [10.0, 6.3], cmds = [[0.0, "move", "knight2", 8.2, 6.65, "run"], [0.0, "move", "knight", 8.7, 5.9, "run"], [1.3, "fx", "shake", 1.5], [1.35, "emote", "father", "!"], [1.5, "face", "father", "west"], [1.7, "move", "father", 10.0, 7.7, "drag", true], [1.7, "move", "knight2", 10.6, 7.65, "drag", true], [1.8, "move", "knight", 8.8, 6.5, "walk"],
			["L0", "move", "serena", 7.3, 7.3, "run"], ["L1-.3", "anim", "father", "struggle", "hold"]], talk_moving = true,
		line_at = 2.1, lines = [["s", "serena", "아버지!"], ["w", 1.2], ["s", "father", "세레나! 그 브로치를 절대 놓지 마라!"], ["s", "serena", "싫어요! 아버지를 놔주세요!"], ["s", "father", "뒤돌아보지 말고 가거라! 어서!"], ["w", .4]]},
	{lead = "serena", cam = [10.0, 5.9], cmds = [[0.0, "anim", "father", "idle"], [0.0, "move", "father", 16.4, 7.9, "drag", true], [0.0, "move", "knight2", 17.0, 7.85, "drag", true], [1.4, "topple", "flag"], [1.8, "face", "serena", "north"],
			["L2-.3", "face", "captain", "west"], ["L2+.2", "emote", "serena", "!"], ["L2+1.2", "move", "serena", 3.6, 6.8, "run"], ["L2+1.7", "move", "knight", 3.4, 6.5, "run"], ["L2+2.2", "rm", "serena"], ["L2+2.9", "rm", "knight"], [6.0, "rm", "father"], [6.0, "rm", "knight2"]], talk_moving = true,
		line_at = 1.6, lines = [["x", "촤악—"], ["w", .4], ["t", "로웬의 깃발이… 찢겨 내려왔다."], ["s", "captain", "딸도 놓치지 마라! 쫓아!"], ["w", .6]]},
	{lead = "shadow", cam = [14.0, 5.9], put = [["shadow", 18.8, 5.9, "west"]], cmds = [[0.0, "move", "captain", 6.0, 6.8, "run"], [0.1, "move", "knight3", 7.4, 6.2, "run"], [0.4, "move", "shadow", 17.0, 5.9, "walk"], [1.4, "emote", "shadow", "…"]], line_at = 2.4,
		lines = [["t", "…이제, 저 아이뿐이군."], ["t", "서두를 것 없지. 달아날 곳은 하나뿐이니."]]},
	# 4장. 뒷문 — 하인 복도
	{map = "corridor", dark = true, place = "잠시 뒤 · 하인 복도", cam = [10.0, 2.7], put = [["serena", 8.6, 3.9, "east"], ["martha", 15.4, 3.9, "west"]],
		cmds = [[0.3, "move", "martha", 10.2, 3.9, "run"]], lines = [["s", "martha", "아가씨, 이쪽으로요!"], ["s", "serena", "마사! 아버지가, 아버지가…!"], ["s", "martha", "알아요. 그러니 더더욱 가셔야 해요."]]},
	{cmds = [["L0", "snd", "keys"], ["L1-.3", "emote", "serena", "!"]], lines = [["s", "martha", "뒷문 열쇠예요. …로라가, 두고 갔어요."], ["w", 1.0], ["s", "serena", "로라가…?"], ["s", "martha", "울면서 다 털어놨어요. 누가 시켰는지는, 무서워서 말 못 하겠대요."], ["w", 1.4], ["s", "serena", "…테오는? 테오 약은, 샀대?"], ["w", 1.2], ["s", "martha", "이 마당에 그 걱정이세요. 정말이지… 마님을 꼭 닮으셨어요."]]},
	{cmds = [["L0+.6", "pop", "serena", "p_grip", 4.6]],
		lines = [["s", "martha", "그 브로치가 로웬가의 전부예요. 언젠가… 누군가는 알아줄 거예요."], ["s", "serena", "뭘…? 마사, 뭘 알아준다는 거야?"], ["s", "martha", "지금은 몰라도 돼요. 살아만 계세요."]]},
	{cam = [7.0, 2.7], talk_moving = true, line_at = .5, cmds = [["L2+2.4", "snd", "dooropen", .9], ["L2-.2", "move", "martha", 10.6, 3.9, "walk", true], ["L2+1.2", "move", "serena", 1.6, 2.6, "run"], ["L2+3.0", "rm", "serena"]], lines = [["s", "serena", "마사도 같이 가!"], ["s", "martha", "늙은이 걸음으로는, 둘 다 잡혀요."], ["w", .4], ["s", "martha", "가세요! 돌아보지 말고!"], ["w", .9]]},
	{cam = [13.0, 2.7], lead = "martha", put = [["knight", 18.4, 3.6, "west"], ["knight2", 19.4, 4.4, "west"]],
		cmds = [[0.4, "fx", "shake"], [0.6, "face", "martha", "east"], [0.7, "move", "knight", 14.4, 3.6, "run"], [0.8, "move", "knight2", 15.7, 4.4, "run"], ["L2-.5", "anim", "martha", "block", "hold"]],
		lines = [["x", "쾅!"], ["w", .3], ["s", "knight", "저기다! 로웬의 딸이 뒷문으로 빠졌다!"], ["w", .3], ["s", "martha", "못 지나가요!"], ["t", "부디… 살아 주세요, 아가씨."], ["w", .4]]},
	# 5장. 진흙 길(비)
	{music = "cs_chase", map = "mud", dark = true, rain = true, place = "마을로 가는 길", cam = ["serena", 2.0], put = [["serena", 58.0, 6.0, "west"]], talk_moving = true,
		cmds = [[0.0, "move", "serena", 32.5, 6.0, "jog"]], lines = [["x", "철벅 철벅"], ["n", "어제까지 비단 구두를 신던 발이었다."], ["n", "마을까지만 가면… 누군가는, 나를 믿어 줄 거야."]]},
	{lead = "serena", talk_moving = true, cam = ["serena", 4.0], put = [["captain", 38.5, 5.4, "west"]], cmds = [[0.0, "move", "serena", 6.6, 6.2, "jog"],
			[0.0, "troop", ["kn_spear", "kn_banner", "kn_rider", "kn_torch", "kn_spear"], 6.9, 41.0, 14.6], [0.0, "move", "captain", 11.6, 5.4, "jog"]],
		line_at = .3, lines = [["x", "두두두두—"], ["s", "captain", "마을 쪽으로 몰아라!"], ["t", "마을 불빛이다…! 조금만, 조금만 더…!"]]},
	{crowd = ["villager", "villager2", "v4"], cam = ["serena", 0.0], put = [["villager", 2.2, 5.2, "east"], ["villager2", 3.0, 7.0, "east"], ["v4", 1.2, 6.2, "east"]],
		cmds = [[0.0, "move", "villager", 3.8, 5.3, "walk"], [0.0, "move", "villager2", 4.4, 7.0, "walk"], [0.0, "move", "v4", 2.6, 6.2, "walk"], [0.4, "emote", "serena", "!"]],
		lines = [["s", "serena", "도와주세요! 저예요, 세레나예요!"], ["c", "마녀다! 마녀가 마을로 왔다!"], ["c", "저 여자 때문에 기사들이 온 거야!"], ["w", .3]]},
	{crowd = ["villager", "villager2"], put = [["granny", 0.4, 6.1, "east"]], talk_moving = true, cmds = [[0.0, "move", "granny", 5.4, 5.8, "walk"], [1.6, "emote", "serena", "!"], ["L0-.2", "face", "granny", "west"], ["L1+1.4", "anim", "granny", "fall", "hold"], ["L1+1.5", "fx", "shake", 1.0], ["L3-.2", "emote", "serena", "!"]], line_at = 2.4,
		lines = [["s", "granny", "비키게! 이 아이가 내 손을 고쳐 줬어! 착한 아이야!"], ["c", "할멈도 마녀한테 홀린 거야!"], ["w", .4], ["s", "granny", "얘야… 도망치거라. 어서…"], ["s", "serena", "할머니!"], ["w", .3]]},
	{lead = "serena", cmds = [[0.0, "anim", "villager2", "throw", "hold"], [0.6, "anim", "serena", "hit", "hold"], [0.7, "fx", "shake"], ["L0+.8", "anim", "serena", "idle"]], line_at = 1.5,
		lines = [["s", "serena", "난 마녀가 아니야! 난 아무것도… 아무것도 안 했어!"], ["w", 1.2], ["t", "지난주엔, 내게 웃어 주던 사람들이었는데."], ["w", .3]]},
	# 6장. 벼랑(비·번개)
	{map = "cliff", dark = true, rain = true, place = "마을 끝 · 벼랑", cam = [6.6, 4.4], put = [["serena", 12.8, 4.6, "west"]],
		cmds = [[0.4, "fx", "thunder"], [0.2, "move", "serena", 4.6, 4.6, "run"], ["L1-.4", "emote", "serena", "!"], ["L2-.4", "face", "serena", "east"]], lines = [["x", "콰르릉!"], ["w", .9], ["t", "길이… 없어."], ["w", 1.2], ["t", "돌아갈 곳도, 이제는."]]},
	{rain = true, put = [["captain", 13.6, 4.6, "west"], ["knight", 14.6, 3.5, "west"], ["knight3", 14.8, 5.8, "west"]],
		cmds = [[.9, "snd", "sword"], [0.0, "move", "captain", 9.0, 4.6, "run"], [0.2, "move", "knight", 11.2, 3.6, "run"], [0.3, "move", "knight3", 11.3, 5.9, "run"],
			["L1-.3", "emote", "serena", "!"], ["L4+.8", "move", "captain", 8.2, 4.6, "walk"], ["L5-.8", "emote", "serena", "!"], ["L5-.5", "move", "serena", 3.9, 4.6, "walk", true]],
		lines = [["s", "captain", "끝이다, 마녀. 네 약혼자도, 네 하녀도 전부 증언했다."], ["w", 1.0], ["s", "serena", "로라는… 그 애는 잘못 없어요."], ["s", "captain", "죽을 마당에, 남 걱정인가."], ["w", 1.1], ["s", "serena", "아버지는요? 아버지는… 어떻게 되셨어요?"], ["w", 1.6], ["s", "captain", "…곧 만나게 될 거다."], ["w", 1.8], ["s", "serena", "누가… 누가 좀…"], ["w", .4]]},
	{rain = true, full = {img = "p_mouth", from = 0, to = 1, lead = 1.9, hold = 1.6, z = [1.0, 1.14], f = [[.5, .42], [.5, .33]]}, cmds = [["L0-1.6", "snd", "heart"]], line_at = .5, lines = [["s", "serena", "살려 줘."], ["w", 1.8], ["n", "대답은 없었다. 빗소리뿐이었다."], ["w", .4]]},
	{rain = true, lead = "serena", full = {img = "p_burst", from = 2, to = 1, lead = 3.0, fin = .35, z = [1.28, 1.0], f = [[.56, .46], [.5, .40]]}, cmds = [[0.2, "emote", "serena", "!"], ["L1-.8", "anim", "serena", "burst", "hold"], ["L1", "fx", "light"], ["L1+.3", "move", "captain", 10.0, 4.6, "run", true], ["L1+.3", "move", "knight", 11.9, 3.6, "run", true], ["L1+.4", "move", "knight3", 12.0, 5.9, "run", true]], line_at = .5,
		lines = [["t", "브로치가… 뜨거워…?"], ["w", .5], ["x", "번쩍——!"], ["w", .5], ["s", "captain", "크윽… 뭐, 뭐냐 이 빛은!"]]},
	{rain = true, cmds = [[0.0, "anim", "serena", "idle"], [0.0, "face", "serena", "south"], ["L2-.2", "face", "serena", "east"], ["L2+.5", "move", "serena", 3.65, 4.6, "walk", true]],
		lines = [["s", "serena", "…이게, 뭐야? 내가… 이걸…?"], ["s", "knight", "보, 봐라! 진짜 마녀다!"], ["w", 1.0], ["s", "serena", "아니야… 난, 난 그냥…"], ["w", .3]]},
	# 발밑이 무너져 균형을 잃는 순간까지만 보여 주고 천천히 어두워짐. 떨어지는 모습은 다음 검은 화면에서
	{rain = true, fade = 1.3, cmds = [[0.3, "fx", "shake", 3.0], [0.6, "emote", "serena", "!"], [1.1, "fx", "shake", 4.0], ["L1+.7", "fx", "shake", 5.0], ["L1+.8", "anim", "serena", "fall", "hold:4"]], line_at = .4, lines = [["x", "우르르——"], ["w", .7], ["s", "captain", "발밑이…!"], ["w", .4]]},
	# ───── 떨어지는 동안의 독백 ─────
	{music = "cs_void", map = "abyss", mood = "abyss", put = [["serena", 6.0, 2.9, "east"]], cmds = [[0.0, "sink", "serena", 9.0]], line_at = 2.6,
		lines = [["m", "…아."], ["w", .8], ["m", "떨어지고 있구나, 나."], ["w", 1.6]]},
	{rm = ["serena"], cmds = [[0.2, "mem", "p_fall", .5, 1.5, 9.5]], line_at = 1.4,
		lines = [["m", "이상하다. 하나도 무섭지 않아."], ["m", "빗방울들이, 나랑 나란히 떨어지고 있어."]]},
	{cmds = [["L0-.4", "mem", "ch_leonard", .36, .92, 4.0], ["L1-.4", "mem", "ch_maid", .64, .92, 4.6], ["L2-.4", "mem", "ch_martha", .36, .92, 4.6], ["L3-.4", "mem", "ch_father", .64, .92, 5.0]], line_at = 1.2,
		lines = [["m", "레너드. 끝까지, 내 눈을 안 봐 줬네."], ["m", "테오 약은… 구했을까. 로라, 또 울고 있으면 안 되는데."], ["m", "마사는 무사할까. 돌아보지 말라던 목소리가, 떨리고 있었는데."], ["m", "아버지… 어머니 고향, 같이 가기로 했잖아요."]]},
	{cmds = [["L0", "snd", "heart", .6], ["L2", "snd", "heart", .6], ["L0-.2", "mem", "p_mouth", .5, 1.3, 16.0]], line_at = .9,
		lines = [["m", "난 뭘 그렇게 잘못했을까."], ["m", "시든 꽃을 피운 것? 다친 손을 낫게 해 준 것?"], ["m", "그게… 죽어야 할 만큼의 죄였을까."], ["m", "한 번쯤은, 누가 물어봐 주길 바랐는데. 정말 네가 그랬느냐고."]]},
	{cmds = [["L0-.3", "mem", "p_grip", .5, 1.3, 17.5], ["L2+1.0", "glow"], ["E+.2", "fx", "white"]], line_at = .9,
		lines = [["m", "만약에. 정말 만약에, 다음이 있다면…"], ["m", "온 들판에, 꽃을 피워도 되는 곳에서."], ["m", "이 손을, 숨기지 않아도 되는 곳에서…"], ["m", "다시 한번, 웃어 보고 싶어."]]},
	{map = "abyss", mood = "abyss", white = true, cmds = [["L1+.6", "calm"]], line_at = 2.0, lines = [["m", "……"], ["m", "얼마나 오래, 잠들어 있었을까."], ["m", "빗소리가 멎고… 어디선가, 작은 소리가 들린다."], ["x", "째깍… 째깍…"], ["w", .8]]},
	# 7장. 눈을 뜨다(색이 돌아옴) — 다락방
	{music = "cs_wake", map = "attic", mood = "now", wake = true, place = "……어딘가의 다락방", cam = "girl", lead = "girl", put = [["girl", 1.3, 2.72, "south", "bed"]],
		cmds = [[0.0, "bed", "sleep"], ["L0+1.6", "bed", "open"]], line_at = 2.4, lines = [["t", "…따뜻해. 비가… 그쳤나."], ["w", .8]]},
	{cmds = [[0.0, "snd", "blanket"], [0.1, "bed", "sit"], [.5, "emote", "girl", "!"]], line_at = 1.0,
		lines = [["s", "girl", "하아…! 살아… 있어?"], ["w", 1.2], ["s", "girl", "분명히, 벼랑에서 떨어졌는데…"], ["w", 1.2], ["s", "girl", "상처가… 없어. 누가, 치료해 준 거야?"], ["w", .6]]},
	{cmds = [[0.0, "snd", "blanket"], [0.1, "rise", "girl", 2.75, 3.3], [.9, "move", "girl", 6.3, 3.2, "walk"], [3.2, "face", "girl", "north"], ["L0-.1", "emote", "girl", "!"]],
		full = {img = "p_mirror", from = 0, to = 2, lead = 4.4, hold = 1.5, z = [1.0, 1.12], f = [[.5, .37], [.5, .39]]},
		lines = [["w", .5], ["s", "girl", "이 얼굴… 누구야?"], ["w", 1.6], ["s", "girl", "…나야. 나인데… 어려졌어."], ["w", 1.2], ["s", "girl", "머리도, 눈도… 왜 달라진 거지?"]]},
	{cmds = [[0.0, "face", "girl", "south"], [0.3, "anim", "girl", "hold", "hold"], ["L0-.4", "pop", "girl", "p_brooch", 4.4]], line_at = 1.1, lines = [["s", "girl", "어머니의 브로치… 빛이, 꺼져 있어."], ["w", 1.6], ["s", "girl", "꿈이 아니었어. 전부… 진짜였어."]]},
	{cmds = [[0.0, "move", "girl", 4.4, 3.1, "walk"], [1.0, "face", "girl", "north"], ["E-.2", "emote", "girl", "…"]], full = {img = "p_window", from = 0, to = 2, lead = 3.6, hold = 2.2, z = [1.45, 1.0], f = [[.28, .32], [.5, .39]]}, lines = [["w", .6], ["s", "girl", "사람이… 하늘을 날고 있어?"], ["w", 1.6], ["s", "girl", "…마법? 저게 전부… 마법이야?"], ["w", 1.6], ["s", "girl", "그런데 아무도, 도망치지 않아…."]]},
	{lead = "girl", cmds = [[0.0, "move", "girl", 8.0, 3.5, "walk"], [1.8, "face", "girl", "north"], ["L4-.3", "face", "girl", "south"]],
		line_at = 2.0, lines = [["n", "책상 위 학생증 — 「아르카나 마법학원 신입생」 이름 칸은 비어 있다."], ["w", .8], ["n", "곁에 놓인 쪽지 — ‘갈 곳이 정해질 때까지, 이 방을 쓰게.’"], ["w", 1.2], ["t", "마녀라고 불태우던 세상이… 마법을 가르친다고?"], ["w", 1.5], ["t", "이번엔… 숨기지 않아도, 되는 걸까."], ["w", .8]]},
	# 8장. 종이새 편지 — 루멘 교수가 몸은 괜찮은지 묻고 첫 수업에 부름
	{lead = "girl", cam = [5.4, 3.0], cmds = [["L0+.9", "emote", "girl", "!"], ["L1-.2", "face", "girl", "west"]], line_at = .5, lines = [["x", "땡——"], ["w", 1.6], ["s", "girl", "종소리…? 방금, 무슨 종이야?"], ["w", .3]]},
	{lead = "girl", put = [["paperbird", 4.4, 1.9, "east"]], cmds = [[0.2, "move", "paperbird", 6.3, 3.5, "walk"], [0.0, "snd", "paper", 1.2], ["L1+.2", "emote", "girl", "!"], ["L2-.5", "snd", "paper", .8], ["L3-.4", "snd", "paper", .7]], line_at = .5,
		lines = [["x", "파닥파닥"], ["w", .3], ["s", "paperbird", "깨어났군. 다행일세. 몸은 좀 괜찮은가?"], ["w", .5], ["s", "girl", "편지가… 말을 하네?"], ["w", .4], ["s", "paperbird", "나는 루멘 교수일세. 자네는 분수 앞에 쓰러져 있었네. 꼬박 사흘을 잤지."], ["w", .4]]},
	{lead = "girl", cmds = [["L0-.3", "move", "paperbird", 6.8, 3.7, "walk"], ["L0-.2", "snd", "paper", .8], ["L2+.4", "emote", "girl", "…"], ["L2-.3", "face", "girl", "south"]], line_at = .4,
		lines = [["s", "paperbird", "방금 그 종은 첫 수업을 알리는 종일세."], ["s", "paperbird", "무리가 아니라면, 광장 분수 앞으로 나와 보겠나."], ["w", .6], ["t", "쫓아내는 게 아니라… 와 보라고?"], ["w", 1.2], ["t", "…나를, 기다려 주는 사람이 있구나."], ["w", .5]]},
	{lead = "girl", talk_moving = true, fade = .8, cmds = [["L0-.3", "face", "girl", "west"], ["L1+1.5", "move", "girl", 5.4, 6.6, "walk"], ["L1+3.2", "snd", "dooropen"], ["L1+2.2", "move", "paperbird", 5.6, 6.4, "walk"], ["L1+2.1", "snd", "paper"]], line_at = .3,
		lines = [["s", "paperbird", "천천히 오게. 계단이 가파르니 조심하고."], ["s", "girl", "…네. 갈게요."], ["w", 2.6]]},
]

const HOLD_SKIP := .8
var cuts: Array = []
var idx := -1
var t_cut := 0.0
var dur := 3.0
var hold := 0.0
var pressing := false
var done_cb: Callable
var font: Font
var view: Control           # 맵을 담는 화면(잘라 보임)
var world: Node2D           # 맵 전체(카메라 = 이 노드 이동)
var ysort: Node2D           # 인물·소품(발 위치 순서로 겹침)
var cur_map := ""
var cur_dark := false
var cur_mood := "memory"     # memory = 밝은 회상(따뜻하게 바래고 가장자리 흐릿) · dark = 답답한 어둠 · now = 지금(그대로)
var map_sz := Vector2.ZERO
var cam := Vector2.ZERO
var cam_follow := ""
var cam_lead := 0.0        # 따라갈 때 인물 오른쪽(뒤쫓는 쪽)으로 비워 둘 칸
var acts := {}              # id → {n: Node2D, spr: Sprite2D, sh: Dictionary, dir, anim, t, mode, tw}
var props := {}             # 이름 → Sprite2D
var pend: Array = []        # 이번 비트에 아직 안 한 명령
var shown: Array = []       # 이번 비트 글 [{node, at, who, placed}]
var fog: ColorRect
var txt: Control
var pops: Control
var skip_bar: ProgressBar
var hint: Label
var flash: ColorRect
var voice_pl: AudioStreamPlayer
var mems: Control            # 독백 뒤로 스쳐 가는 기억 그림
var fulls: Control            # 화면을 가득 채우는 그림
var full_at := -1.0
var full_end := -1.0
var full_n: Control = null
var line_t: Array = []        # 이번 비트 각 줄이 뜨는 때
var line_end := 0.0
var plan_end := 0.0
var shake_t := 0.0
var shake_a := 3.0          # 흔들림 세기(점), 점점 잦아듦
var rain: CPUParticles2D
var splash: CPUParticles2D
var rain_dim: ColorRect
var veil: ColorRect           # 장면이 바뀔 때 어두워졌다 밝아지는 막
var place_l: Label            # 왼쪽 아래 장소·때 자막
var veil_in := 0.0
var veil_len := .5
var snd = null                # 소리(없으면 조용히)

# 비: 기울어진 가는 빗줄기(굵기·길이·밝기 제각각) + 땅에 튀는 작은 물방울 고리 + 화면 살짝 어둡게
func _make_rain() -> void:
	var v := vs()
	rain_dim = ColorRect.new(); rain_dim.color = Color(.05, .07, .12, .05); rain_dim.size = v; rain_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; rain_dim.visible = false; add_child(rain_dim)
	var img := Image.create(4, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		var a: float = pow(float(y) / 47.0, 1.6)
		for x in 4: img.set_pixel(x, y, Color(1, 1, 1, a * (1.0 if x in [1, 2] else .35)))
	rain = CPUParticles2D.new(); rain.texture = ImageTexture.create_from_image(img)
	rain.amount = 380; rain.lifetime = .6; rain.preprocess = 1.0; rain.local_coords = false
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; rain.emission_rect_extents = Vector2(v.x * .65, 8)
	rain.position = Vector2(v.x * .58, -40); rain.direction = Vector2(-.2, 1); rain.spread = 1.5; rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = v.y * 1.7; rain.initial_velocity_max = v.y * 2.3; rain.particle_flag_align_y = true
	rain.scale_amount_min = .45 * k(); rain.scale_amount_max = 1.0 * k()
	var g := Gradient.new(); g.set_color(0, Color(.75, .82, .95, .16)); g.set_color(1, Color(.85, .9, 1.0, .5))
	rain.color_initial_ramp = g; rain.emitting = false; add_child(rain)
	var ring := Image.create(32, 14, false, Image.FORMAT_RGBA8)
	for y in 14:
		for x in 32:
			var d: float = Vector2((x - 15.5) / 15.5, (y - 6.5) / 6.5).length()
			ring.set_pixel(x, y, Color(1, 1, 1, clamp(1.0 - abs(d - .8) * 6.0, 0.0, 1.0)))
	splash = CPUParticles2D.new(); splash.texture = ImageTexture.create_from_image(ring)
	splash.amount = 70; splash.lifetime = .35; splash.preprocess = .5; splash.local_coords = false
	splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; splash.emission_rect_extents = Vector2(v.x * .5, v.y * .3)
	splash.position = Vector2(v.x * .5, v.y * .64); splash.gravity = Vector2.ZERO; splash.initial_velocity_min = 0; splash.initial_velocity_max = 0
	var cv := Curve.new(); cv.add_point(Vector2(0, .25)); cv.add_point(Vector2(1, 1.0)); splash.scale_amount_curve = cv
	splash.scale_amount_min = .7 * k(); splash.scale_amount_max = 1.2 * k()
	var g2 := Gradient.new(); g2.set_color(0, Color(.85, .9, 1, .55)); g2.set_color(1, Color(.85, .9, 1, 0)); splash.color_ramp = g2
	splash.emitting = false; add_child(splash)
static var _grade_sh: Shader
static var _fog_sh: Shader
static var _sheets := {}
var _gmat: ShaderMaterial

func play(list: Array, f: Font, on_done: Callable) -> void:
	cuts = list; font = f; done_cb = on_done; get_viewport().gui_snap_controls_to_pixels = false
	set_anchors_preset(Control.PRESET_FULL_RECT); size = vs(); mouse_filter = Control.MOUSE_FILTER_STOP
	var bgc := ColorRect.new(); bgc.color = Color("#08070c"); bgc.size = vs(); bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bgc)
	view = Control.new(); view.size = vs(); view.clip_contents = true; view.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(view)
	mems = Control.new(); mems.size = vs(); mems.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(mems)
	_make_rain()
	fog = ColorRect.new(); fog.size = vs(); fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := ShaderMaterial.new(); fm.shader = _fog_shader(); fog.material = fm; add_child(fog)
	for top in [true, false]:       # 위아래 검은 띠(영화처럼)
		var bar := ColorRect.new(); bar.color = Color("#08070c"); bar.size = Vector2(vs().x, vs().y * .06); bar.position = Vector2(0, 0 if top else vs().y * .94)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bar)
	pops = Control.new(); pops.size = vs(); pops.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(pops)
	fulls = Control.new(); fulls.size = vs(); fulls.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(fulls)
	txt = Control.new(); txt.size = vs(); txt.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(txt)
	flash = ColorRect.new(); flash.color = Color(1, 1, 1, 0); flash.size = vs(); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(flash)
	place_l = Label.new(); place_l.add_theme_font_override("font", f); place_l.add_theme_font_size_override("font_size", int(21 * k()))
	place_l.add_theme_color_override("font_color", Color("#f7e7bf")); place_l.add_theme_color_override("font_outline_color", Color("#1a0c06")); place_l.add_theme_constant_override("outline_size", 8)
	place_l.mouse_filter = Control.MOUSE_FILTER_IGNORE; place_l.modulate.a = 0.0
	veil = ColorRect.new(); veil.color = Color("#08070c"); veil.size = vs(); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(veil); add_child(place_l)
	hint = Label.new(); hint.text = "누르면 다음 · 길게 누르면 건너뛰기"; hint.add_theme_font_override("font", f); hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, .45)); hint.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(hint)
	skip_bar = ProgressBar.new(); skip_bar.show_percentage = false; skip_bar.max_value = 1.0; skip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fg := StyleBoxFlat.new(); fg.bg_color = Color("#f3e6c8"); var bgs := StyleBoxFlat.new(); bgs.bg_color = Color(1, 1, 1, .12)
	skip_bar.add_theme_stylebox_override("fill", fg); skip_bar.add_theme_stylebox_override("background", bgs); skip_bar.visible = false; add_child(skip_bar)
	_next()

# 실제 화면의 점 하나에 맞춤(떨림 방지). 고도의 기본 맞춤은 논리 단위라 폰에서는 3점씩 끊김 → 꺼 두고 직접 맞춘다
func _sc() -> float: return maxf(.5, get_viewport().get_final_transform().get_scale().y)
func _snap(p: Vector2) -> Vector2: return (p * _sc()).round() / _sc()
func _exit_tree() -> void: get_viewport().gui_snap_controls_to_pixels = true
func vs() -> Vector2: return get_viewport_rect().size
func k() -> float: return clamp(vs().y / 620.0, .85, 1.8)      # 글자 크기 배율(화면 높이 기준)
func zoom() -> float: return vs().y / VIEW_H

func _process(dt: float) -> void:
	var v := vs()
	if snd != null and voice_pl != null and not voice_pl.playing: snd.duck(false)
	hint.position = Vector2(v.x - hint.get_minimum_size().x - 18, v.y - 30)
	hint.visible = idx < 2
	skip_bar.size = Vector2(160, 5); skip_bar.position = Vector2(v.x - 178, v.y - 38)
	if pressing:
		hold += dt; skip_bar.visible = hold > .15; skip_bar.value = hold / HOLD_SKIP
		if hold >= HOLD_SKIP: _finish(); return
	t_cut += dt; t_all += dt
	while pend.size() > 0 and t_cut >= float(pend[0][0]):
		var m: Array = pend.pop_front(); _cmd(m, false)
		var late: float = t_cut - float(m[0])            # 눌러서 건너뛴 만큼 걸음도 앞당김
		if late > .15 and String(m[1]) == "move" and acts.has(String(m[2])) and acts[String(m[2])].tw: (acts[String(m[2])].tw as Tween).custom_step(late)
	for id in acts.keys(): _tick_actor(acts[id], dt); _footstep(acts[id], dt)
	_camera(dt)
	if full_at >= 0.0 and full_n == null and t_cut >= full_at and t_cut < full_end: _full_in(cuts[idx].full)
	if full_n != null and t_cut >= full_end: _full_out(.6)
	_tick_lines()
	# 다음이 다른 장소면 끝 0.35초 동안 어두워짐. 새 장소는 0.5초에 걸쳐 밝아짐
	var va := 0.0
	if veil_in > 0.0: veil_in -= dt; va = clamp(veil_in / veil_len, 0.0, 1.0)
	if idx + 1 < cuts.size() and cuts[idx + 1].has("map") and flash.color.a < .5: va = max(va, clamp(1.0 - (dur - t_cut) / float(cuts[idx].get("fade", .35)), 0.0, 1.0))
	veil.color.a = va
	if t_cut >= dur: _next()

# 한 번 누르면: 아직 안 나온 말이 있으면 그 말로, 다 나왔으면 다음 장면으로
func _tap() -> void:
	for s in shown:
		if s.placed: continue
		var step: float = float(s.at) - t_cut
		if step > 0.0:
			for id in acts:
				var tw = acts[id].tw
				if tw and (tw as Tween).is_valid() and (tw as Tween).is_running(): (tw as Tween).custom_step(step)
			t_cut = float(s.at)
		return
	var fd: float = float(cuts[idx].get("fade", 0.0)) if idx < cuts.size() else 0.0
	if fd > 0.0 and t_cut < dur - fd: t_cut = dur - fd; return          # 천천히 어두워지는 장면은 눌러도 어두워진 뒤 넘어감
	if fd > 0.0 and t_cut < dur: return
	_next()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventScreenTouch:
		if e.pressed: pressing = true; hold = 0.0
		else:
			if pressing and hold < .35: _tap()
			pressing = false; hold = 0.0; skip_bar.visible = false
		accept_event()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventKey:
		if e.is_action_pressed("ui_accept"): _tap(); get_viewport().set_input_as_handled()
		elif e.is_action_pressed("ui_cancel"): pressing = true; hold = 0.0; get_viewport().set_input_as_handled()
		elif e.is_action_released("ui_cancel"): pressing = false; skip_bar.visible = false

func _finish() -> void:
	set_process(false)
	if snd != null: snd.duck(false); snd.amb("")
	var cb := done_cb; done_cb = Callable()
	queue_free()
	if cb.is_valid(): cb.call()

func _next() -> void:
	if voice_pl: voice_pl.stop()
	if full_n != null: _full_out(.3)
	# 이전 비트에서 못 끝낸 명령은 결과만 바로 적용(이동은 도착 자리로)
	for c in pend: _cmd(c, true)
	pend = []
	for id in acts.keys(): _snap_actor(acts[id])
	idx += 1
	if idx >= cuts.size(): _finish(); return
	var c: Dictionary = cuts[idx]
	t_cut = 0.0
	if c.get("wake", false): veil_in = 1.6; veil_len = 1.6
	elif c.has("map"): veil_len = .5; veil_in = .5 if String(c.get("mood", "")) != "now" and not c.get("white", false) else 0.0
	if c.has("place"):
		place_l.text = String(c.place); place_l.reset_size(); place_l.position = Vector2(34, vs().y * .92 - place_l.size.y)
		place_l.modulate.a = 0.0
		var pt := create_tween()
		if c.get("white", false): pt.tween_interval(1.1)
		pt.tween_property(place_l, "modulate:a", 1.0, .4); pt.tween_interval(2.2); pt.tween_property(place_l, "modulate:a", 0.0, .5)
	if snd != null and c.has("music"): snd.music(String(c.music))
	if c.has("map") and (String(c.map) != cur_map or bool(c.get("dark", false)) != cur_dark): _build_map(String(c.map), bool(c.get("dark", false)))
	var fm := fog.material as ShaderMaterial
	if c.has("map"): cur_mood = String(c.get("mood", "dark" if cur_dark else "memory"))
	fm.set_shader_parameter("mode", {"memory": 1.0, "dark": 2.0}.get(cur_mood, 0.0))
	fm.set_shader_parameter("fog", .28 if cur_dark else 0.0)
	var raining: bool = c.get("rain", false if c.has("map") else rain.emitting)      # 같은 장소에서는 비가 계속 옴
	fm.set_shader_parameter("rain", 1.0 if raining else 0.0)      # 비 오는 밤은 너무 가라앉지 않게 살짝 들어 올림
	rain.emitting = raining; splash.emitting = raining; rain_dim.visible = raining
	fm.set_shader_parameter("vig", .0 if cur_mood != "now" else .15)
	if c.has("cam"):
		cam_lead = 0.0
		if c.cam is String: cam_follow = c.cam
		elif c.cam[0] is String: cam_follow = c.cam[0]; cam_lead = float(c.cam[1])
		else: cam_follow = ""; cam = Vector2(c.cam[0], c.cam[1]) * T
	if snd != null:
		var am := _ambient(); snd.amb(String(am[0]), float(am[1]))
	for id in c.get("rm", []): _remove(String(id))
	for p in c.get("put", []): _put(p)
	_plan(c, false)                       # 먼저 초로 적은 움직임만 → 대사가 뜨는 때를 정하고
	line_end = _lines(c)
	pend = _plan(c, true)                 # 대사에 묶인 몸짓까지 다시 정리
	var last: bool = idx + 1 >= cuts.size() or cuts[idx + 1].has("map")      # 장소가 바뀌기 전에는 여운을 더 둠
	dur = max(3.0, max(line_end + (1.3 if last else .75), plan_end + .7))
	_fx(String(c.get("fx", "")))
	if idx == 0 or c.has("map"): _camera(10.0)

# 명령 시간 정리: 걷는 중인 인물의 몸짓·그림·반짝임은 도착한 뒤로 미룸(걸으면서 미끄러지지 않게).
#  stops[id] = 그 인물이 마지막으로 멈춰 서는 때 → 대사도 그 뒤에 시작
var stops := {}
func _when(v) -> float:
	if not (v is String): return float(v)
	var s: String = v; var cut := s.length()
	for i in range(1, s.length()):
		if s[i] in ["+", "-"]: cut = i; break
	var off: float = float(s.substr(cut)) if cut < s.length() else 0.0
	var base: float = line_end
	if s[0] == "L": base = float(line_t[mini(int(s.substr(1, cut - 1)), line_t.size() - 1)])
	return max(0.0, base + off)

func _plan(c: Dictionary, full: bool) -> Array:
	plan_end = 0.0
	var out: Array = []; var busy := {}; var at_pos := {}
	stops = {}
	var src: Array = []; var i := 0
	for m in c.get("cmds", []):
		if m[0] is String and not full: continue
		src.append([_when(m[0]), i, m]); i += 1
	src.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for e in src:
		var m: Array = (e[2] as Array).duplicate(); var id := String(m[2]) if m.size() > 2 and not (m[2] is Array) else ""
		var kind := String(m[1]); var t: float = e[0]
		if kind in ["anim", "pop", "spark", "face", "rm"] and busy.has(id) and t > float(busy[id][0]) and t < float(busy[id][1]): t = float(busy[id][1]) + .05
		if kind == "move" and acts.has(id):
			if busy.has(id): t = max(t, float(busy[id][1]))
			var from: Vector2 = at_pos.get(id, (acts[id].n as Node2D).position)
			var to := Vector2(m[3], m[4]) * T
			busy[id] = [t, t + from.distance_to(to) / _speed(String(m[5]))]; at_pos[id] = to
			stops[id] = busy[id][1]; plan_end = max(plan_end, float(stops[id]))
		plan_end = max(plan_end, t + _cmd_len(m))
		m[0] = t; out.append([t, out.size(), m])
	out.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return out.map(func(e): return e[2])

# 한 줄을 읽는 데 걸리는 시간(말 속도 기준). 효과음은 짧게, 대사는 글자 수만큼
# 음성(나중): 줄마다 고유 이름 = 말하는 사람 + 글에서 뽑은 번호(장면을 끼워 넣거나 옮겨도 안 바뀜, 글을 고치면 새 번호)
func voice_id(kind: String, who: String, t: String) -> String:
	if kind == "x": return ""
	return "%s_%s" % [who if who != "" else ("crowd" if kind == "c" else "serena"), t.md5_text().left(8)]
func _voice(vid: String) -> AudioStream:
	var p := "res://voice/pro/%s.ogg" % vid
	return load(p) if vid != "" and ResourceLoader.exists(p) else null

func _read_time(l: Array) -> float:
	var n: int = String(l[-1]).length()
	match String(l[0]):
		"w": return float(l[1])
		"x": return 1.0
		"c": return 1.2 + n * .07
		"n": return 1.5 + n * .08
		"m": return 2.0 + n * .09
	return 1.2 + n * .08

func _cmd_len(m: Array) -> float:
	match String(m[1]):
		"pop": return float(m[4])
		"anim": return .9
		"fx": return .8 if String(m[2]) == "white" else 0.0
	return 0.0

func _speed(how: String) -> float: return T * (4.6 if how == "run" else (1.1 if how == "drag" else (3.4 if how == "jog" else 2.2)))

# ================= 맵 =================
func _build_map(id: String, dark: bool) -> void:
	acts = {}; props = {}
	if world: world.queue_free()
	cur_map = id; cur_dark = dark
	_gmat = null
	var M: Dictionary = MAPS[id]
	map_sz = Vector2(M.w, M.h) * T
	world = Node2D.new(); view.add_child(world)
	var y0 := 0.0
	for x in mems.get_children(): x.queue_free()
	if M.has("hollow"):
		_build_void(); ysort = Node2D.new(); world.add_child(ysort); world.scale = Vector2.ONE * zoom(); return
	if M.has("wall"):
		_tile(world, String(M.wall), Rect2(0, 0, map_sz.x, 2.0 * T), 4.0 * T / 512.0)
		for sx in [-.4 * T, map_sz.x]: _tile(world, String(M.top), Rect2(sx, 0, .4 * T, map_sz.y), T / 512.0)
		y0 = 2.0 * T
	_tile(world, String(M.floor), Rect2(0, y0, map_sz.x, map_sz.y - y0), T * 2.0 / 512.0)
	if M.has("sky"):
		var sky := ColorRect.new(); sky.color = Color("#1a2030") if dark else Color("#a9cdea"); sky.size = Vector2(map_sz.x, float(M.sky) * T); world.add_child(sky)
		if dark: sky.material = _gmat
	if M.has("road"):
		var r: Array = M.road
		var rs := _tile(world, String(r[0]), Rect2(0, 0, float(r[2] - r[1]) * T, map_sz.x), T * 2.0 / 512.0)
		rs.material = _road_mat(rs.region_rect.size.x)
		rs.rotation = -PI / 2; rs.position = Vector2(0, float(r[2]) * T)        # 세로 바퀴 자국 → 가로 길
	if M.has("drop"):
		var vw: float = float(M.drop) * T
		var dk := ColorRect.new(); dk.color = Color("#05060a"); dk.size = Vector2(vw, map_sz.y); world.add_child(dk)
		var ed := _tile(world, "tile_s_c06_edge", Rect2(0, 0, map_sz.y, T * 1.2), T * 1.2 / 256.0)
		ed.rotation = PI / 2; ed.position = Vector2(vw + T * .5, 0)        # 바위 면이 풀밭 쪽, 어둠이 바깥쪽
	var deco := Node2D.new(); world.add_child(deco)
	ysort = Node2D.new(); ysort.y_sort_enabled = true; world.add_child(ysort)
	for p in _repeat(M, "props"):
		var tex := _tex(String(p[0]))
		if tex == null: continue
		var sp := Sprite2D.new(); sp.texture = tex; sp.centered = false
		var sc: float = PSC.get(String(p[0]), .6)
		var base: float = 494.0 if tex.get_height() == 512 and tex.get_width() == 256 else 494.0
		if String(p[0]) == "dec_c02_rug": base = 256.0
		if absf(sc - .6076) < .001: base = tex.get_height() - 4.0      # 정면 가구: 그림 아래 끝이 바닥
		sp.offset = Vector2(-tex.get_width() / 2.0, -base); sp.scale = Vector2(sc, sc)
		sp.position = Vector2(p[1], p[2]) * T
		if p.size() > 5 and p[5]: sp.flip_h = true
		if dark: sp.material = _gmat
		if p.size() > 4 and p[4]: deco.add_child(sp)
		else: ysort.add_child(sp)
		if p.size() > 3 and String(p[3]) != "": props[String(p[3])] = sp
	# 꾸밈 소품: [그림, x, y, 크기(칸), 표시] — 크기는 세운 물건이면 높이, 바닥 장식(d)이면 너비.
	#  표시 d = 바닥에 깔기(가운데 기준), w = 벽에 걸기(아래 기준, 인물 뒤), f = 좌우 뒤집기
	for p in _repeat(M, "add"):
		var tex := _tex(String(p[0]))
		if tex == null: continue
		var ur := _used(tex)
		var fl: String = String(p[4]) if p.size() > 4 else ""
		var flat := fl.contains("d")
		var sp := Sprite2D.new(); sp.texture = tex; sp.centered = false
		var sc: float = float(p[3]) * T / max(1.0, float(ur.size.x if flat else ur.size.y))
		var ay: float = (ur.position.y + ur.size.y / 2.0) if flat else float(ur.end.y)
		sp.offset = Vector2(-(ur.position.x + ur.size.x / 2.0), -ay); sp.scale = Vector2(sc, sc)
		sp.position = Vector2(p[1], p[2]) * T
		if fl.contains("f"): sp.flip_h = true
		if dark: sp.material = _gmat
		if flat or fl.contains("w"): deco.add_child(sp)
		else: ysort.add_child(sp)
		if p.size() > 5: props[String(p[5])] = sp; sp.set_meta("tex0", tex); sp.set_meta("sc0", sc); sp.set_meta("off0", sp.offset)
	if M.has("grow"):
		var g: Array = M.grow
		var tex := _tex(String(g[0]))
		if tex:
			var ur := _used(tex)
			var sp := Sprite2D.new(); sp.texture = tex; sp.centered = false
			var sc: float = float(g[3]) * T / max(1.0, float(ur.size.y))
			sp.offset = Vector2(-(ur.position.x + ur.size.x / 2.0), -float(ur.end.y)); sp.scale = Vector2(sc, sc) * .55
			sp.position = Vector2(g[1], g[2]) * T; sp.modulate = Color(.55, .5, .45)
			if dark: sp.material = _gmat
			ysort.add_child(sp); props["grow"] = sp; sp.set_meta("sc", sc)
	world.scale = Vector2.ONE * zoom()

# 긴 길: 같은 꾸밈을 rep 칸 뒤에 한 번 더 세움
func _repeat(M: Dictionary, key: String) -> Array:
	var l: Array = (M.get(key, []) as Array).duplicate()
	if M.has("rep"):
		for p in M.get(key, []):
			if float(p[1]) < 3.0: continue
			var q: Array = (p as Array).duplicate(); q[1] = float(q[1]) + float(M.rep); l.append(q)
	return l

func _road_mat(w: float) -> ShaderMaterial:
	var sh := Shader.new(); sh.code = """
shader_type canvas_item;
uniform float w = 100.0;
varying vec2 lp;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
void vertex(){ lp = VERTEX; }
void fragment(){
	float d = min(lp.x, w - lp.x);
	float k = n(lp / 42.0) * 46.0 + n(lp / 13.0) * 16.0;
	COLOR.a *= smoothstep(k - 5.0, k + 5.0, d);
	COLOR.rgb *= mix(.72, 1.0, smoothstep(k, k + 16.0, d));
}
"""
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("w", w)
	return m

static var _ur_cache := {}
func _used(tex: Texture2D) -> Rect2i:
	var key := tex.resource_path
	if not _ur_cache.has(key):
		var img := tex.get_image()
		if img and img.is_compressed(): img.decompress()
		_ur_cache[key] = img.get_used_rect() if img else Rect2i(0, 0, tex.get_width(), tex.get_height())
	return _ur_cache[key]

func _tile(parent: Node, tid: String, r: Rect2, sc: float) -> Sprite2D:
	var sp := Sprite2D.new(); var tex := _tex(tid)
	sp.texture = tex; sp.centered = false; sp.region_enabled = true
	sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sp.region_rect = Rect2(0, 0, r.size.x / sc, r.size.y / sc); sp.scale = Vector2(sc, sc); sp.position = r.position
	if cur_dark: sp.material = _gmat
	parent.add_child(sp)
	return sp

func _camera(dt: float) -> void:
	if world == null: return
	var z := zoom(); var half := vs() / z / 2.0
	var want := cam
	if cam_follow != "" and acts.has(cam_follow): want = (acts[cam_follow].n as Node2D).position + Vector2(cam_lead * T, -T * .9)
	want.x = map_sz.x / 2 if map_sz.x <= half.x * 2 else clamp(want.x, half.x, map_sz.x - half.x)
	want.y = map_sz.y / 2 if map_sz.y <= half.y * 2 else clamp(want.y, half.y, map_sz.y - half.y)
	var cur: Vector2 = world.get_meta("cam", want)
	cur = cur.lerp(want, clamp(dt * 4.0, 0.0, 1.0))
	world.set_meta("cam", cur)
	var off := Vector2.ZERO
	if shake_t > 0.0:
		shake_t -= dt; var sa: float = shake_a * clamp(shake_t / .35, 0.0, 1.0); off = Vector2(randf_range(-1, 1), randf_range(-.6, .6)) * sa
	world.position = _snap(vs() / 2 - cur * z + off)
	for id in acts:      # 인물도 화면 점에 맞춰 그림(걸을 때 점이 일렁이지 않게)
		var a: Dictionary = acts[id]
		if a.has("sink"): continue
		var sp := _to_screen((a.n as Node2D).position); (a.spr as Sprite2D).position = (_snap(sp) - sp) / z

func _to_screen(p: Vector2) -> Vector2: return world.position + p * world.scale.x

# ================= 인물 =================
func _sheet(name: String) -> Dictionary:
	if _sheets.has(name): return _sheets[name]
	var path := "res://art/cs/%s" % name
	if name.begins_with("px8:"): path = "res://art/px8/%s" % name.substr(4)
	var f := FileAccess.open(path + ".json", FileAccess.READ)
	if f == null: return {}
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	d.tex = load(path + ".png")
	_sheets[name] = d
	return d

func _put(p: Array) -> void:
	var id := String(p[0])
	var a: Dictionary = acts.get(id, {})
	if a.is_empty():
		if id == "shadow": _snd("cs_shadow", .7)
		var sh := _sheet(String(_sheets_alias.get(id, SHEET.get(id, id))))
		if sh.is_empty(): return
		var n := Node2D.new()
		var shadow := Sprite2D.new(); shadow.texture = _shadow_tex(); shadow.scale = Vector2(1.0, .45) * (float(sh.hgt) * S / 110.0); shadow.modulate = Color(0, 0, 0, .45)
		n.add_child(shadow)
		var spr := Sprite2D.new(); spr.texture = sh.tex; spr.region_enabled = true; spr.centered = false
		var c: float = float(sh.cell)
		spr.offset = Vector2(-c / 2.0, -float(sh.foot)); spr.scale = Vector2(S, S); spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if cur_dark: spr.material = _gmat
		n.add_child(spr)
		ysort.add_child(n)
		a = {n = n, spr = spr, sh = sh, dir = "south", anim = "idle", t = 0.0, mode = "loop", tw = null, dest = Vector2.ZERO}
		a.id = id; acts[id] = a
		n.modulate.a = 0.0; create_tween().tween_property(n, "modulate:a", 1.0, .3)
	(a.n as Node2D).position = Vector2(p[1], p[2]) * T
	a.dest = (a.n as Node2D).position
	if p.size() > 3: a.dir = String(p[3])
	a.anim = "idle"; a.mode = "loop"; a.t = 0.0
	if p.size() > 4 and String(p[4]) == "lie":         # 누워 있음 = 쓰러지기 마지막 장면에 멈춤
		a.anim = "die"; a.mode = "hold"; a.t = 99.0
	(a.n as Node2D).visible = not (p.size() > 4 and String(p[4]) == "bed")      # 침대에 누워 있는 동안은 침대 그림이 대신함

# 침대 그림 바꾸기: sleep(눈 감고 누움) · open(눈 뜸) · sit(일어나 앉음) · ""(빈 침대)
func _bed(st: String) -> void:
	var sp: Sprite2D = props.get("bed")
	if sp == null: return
	var k := 1.0 if st == "" else 3.0
	sp.texture = sp.get_meta("tex0") if st == "" else load("res://art/cs/bed_%s.png" % st)
	sp.scale = Vector2.ONE * float(sp.get_meta("sc0")) / k; sp.offset = (sp.get_meta("off0") as Vector2) * k

func _remove(id: String) -> void:
	if not acts.has(id): return
	var n: Node2D = acts[id].n; acts.erase(id)
	var tw := create_tween(); tw.tween_property(n, "modulate:a", 0.0, .3); tw.tween_callback(n.queue_free)

func _snap_actor(a: Dictionary) -> void:
	if a.tw and (a.tw as Tween).is_valid(): (a.tw as Tween).kill(); (a.n as Node2D).position = a.dest
	a.tw = null
	if a.anim in ["walk", "run"]: a.anim = "idle"; a.mode = "loop"

func _tick_actor(a: Dictionary, dt: float) -> void:
	a.t = float(a.t) + dt
	if a.has("sink"):          # 위에서 내려다본 추락: 점점 작아지고 흐려지며 어둠에 잠김
		var q: float = a.sink_t + dt; a.sink_t = q
		var u: float = clamp(q / float(a.sink_len), 0.0, 1.0); var e: float = 1.0 - pow(1.0 - u, 1.7)
		var nd: Node2D = a.n; nd.position = (a.sink as Vector2) + Vector2(sin(q * 1.1) * 14.0, 20.0 * e)
		nd.rotation = -.15 + .75 * e + sin(q * 1.6) * .06; nd.scale = Vector2.ONE * lerpf(1.25, .07, e)
		var bm: ShaderMaterial = (a.spr as Sprite2D).material
		bm.set_shader_parameter("blur", 6.0 * u * u); bm.set_shader_parameter("dark", u); bm.set_shader_parameter("fade", 1.0 - smoothstep(.62, 1.0, u))
		return
	var sh: Dictionary = a.sh
	var anims: Dictionary = sh.anims
	var nm: String = a.anim if anims.has(a.anim) else ("walk" if a.anim == "run" and anims.has("walk") else "idle")
	var A: Dictionary = anims[nm]
	var dirs: Array = sh.dirs
	var d: int = max(0, dirs.find(a.dir))
	var n: int = int(A.n[d])
	var fps: float = 12.0 if nm == "run" else (9.0 if nm == "walk" else (6.0 if nm == "idle" else 8.0))
	var spr: Sprite2D = a.spr
	if a.get("drag", false):
		if not a.has("oy"): a.oy = spr.offset.y
		if String(a.id) == "father": fps = 14.0; spr.offset.y = float(a.oy) - absf(sin(float(a.t) * 11.0)) * 2.6      # 버티며 발을 동동
		else: fps = 5.0
	elif a.has("oy"): spr.offset.y = float(a.oy)
	var f: int = int(float(a.t) * fps)
	var kf: int
	match String(a.mode):
		"hold": kf = mini(n - 1, f)
		"hold:4": kf = mini(4, f)          # 휘청하는 순간에서 멈춤
		"rev": kf = maxi(0, n - 1 - f)
		_: kf = (n - 1 - f % n) if a.get("drag", false) and String(a.id) != "father" else f % n      # 끄는 병사는 뒷걸음
	var c: float = float(sh.cell)
	(a.spr as Sprite2D).region_rect = Rect2(kf * c, (int(A.row) + d) * c, c, c)

func _set_anim(a: Dictionary, nm: String, mode: String) -> void:
	a.anim = nm; a.mode = mode; a.t = 0.0

func _dir_of(v: Vector2) -> String:
	if abs(v.x) >= abs(v.y): return "east" if v.x > 0 else "west"
	return "south" if v.y > 0 else "north"

# ================= 명령 =================
func _cmd(m: Array, instant: bool) -> void:
	var kind := String(m[1])
	var id := String(m[2]) if m.size() > 2 and not (m[2] is Array) else ""
	var a: Dictionary = acts.get(id, {})
	if not instant: _cmd_sound(kind, id, m)
	match kind:
		"move":
			if a.is_empty(): return
			var to := Vector2(m[3], m[4]) * T
			var n: Node2D = a.n
			if a.tw and (a.tw as Tween).is_valid(): (a.tw as Tween).kill()
			a.dest = to
			if instant: n.position = to; _set_anim(a, "idle", "loop"); return
			var back: bool = m.size() > 6 and m[6]
			if not back: a.dir = _dir_of(to - n.position)
			if String(a.anim) != "struggle": _set_anim(a, {"drag": "walk", "jog": "run"}.get(String(m[5]), String(m[5])), "loop")
			a.drag = String(m[5]) == "drag"          # 끌고 끌려가는 느린 걸음
			var tw := create_tween(); tw.tween_property(n, "position", to, n.position.distance_to(to) / _speed(String(m[5])))
			tw.tween_callback(func():
				a.drag = false
				if String(a.anim) in ["walk", "run"]: _set_anim(a, "idle", "loop"))
			a.tw = tw
		"face":
			if not a.is_empty(): a.dir = String(m[3])
		"anim":
			if a.is_empty() or instant: return
			_set_anim(a, String(m[3]), String(m[4]) if m.size() > 4 else "loop")
		"rm": _remove(id)
		"bed": _bed(id)
		"rise":                 # 침대에서 내려와 바닥에 섬
			_bed(""); var ra: Dictionary = acts.get(id, {})
			if not ra.is_empty(): (ra.n as Node2D).position = Vector2(m[3], m[4]) * T; ra.dest = (ra.n as Node2D).position; ra.dir = "south"; (ra.n as Node2D).visible = true
		"pop":
			if not instant and not a.is_empty(): _popup(a, String(m[3]), float(m[4]))
		"emote":
			if not instant and not a.is_empty(): _emote(a, String(m[3]))
		"fx":
			if not instant: _fx(String(m[2]), float(m[3]) if m.size() > 3 else 3.0)
		"topple":
			var sp: Sprite2D = props.get(id)
			if sp == null: return
			if instant: sp.rotation = deg_to_rad(-80); sp.modulate.a = .5; return
			var tw := create_tween(); tw.tween_property(sp, "rotation", deg_to_rad(-80), .7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(sp, "modulate:a", .5, .4)
		"sink":
			if a.is_empty(): return
			var sp: Sprite2D = a.spr
			(a.n as Node2D).get_child(0).visible = false; sp.material = _blur_mat()
			# 떨어지는 자세 전용 그림(위에서 내려다본, 등으로 떨어지며 손을 뻗은 모습)
			sp.texture = load("res://art/cs/serena_fall.png"); sp.region_enabled = false; sp.centered = true; sp.offset = Vector2.ZERO; sp.position = Vector2.ZERO
			a.sink = (a.n as Node2D).position; a.sink_t = 0.0; a.sink_len = float(m[3])
		"mem":
			if not instant: _memory(id, float(m[3]), float(m[4]), float(m[5]))
		"calm":                 # 허공의 비가 그침
			if world.has_meta("rain"): (world.get_meta("rain") as CPUParticles2D).emitting = false
		"glow":
			if not instant: _emote_glow()
		"grow":
			var sp: Sprite2D = props.get("grow")
			if sp == null: return
			var full := Vector2.ONE * float(sp.get_meta("sc"))
			if instant: sp.scale = full; sp.modulate = Color.WHITE; return
			var tw := create_tween(); tw.set_parallel(true)
			tw.tween_property(sp, "scale", full, .8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(sp, "modulate", Color.WHITE, .8)
		"spark":
			if not instant and not a.is_empty(): _spark(a, Color(String(m[3])) if m.size() > 3 else Color("#fff1a8"))
		"troop":
			if instant: return
			var i := 0
			for sid in m[2]:
				var tid := "tr%d_%d" % [idx, i]
				var lane: float = float(m[3]) + [0.0, -1.1, .9, -.5, .5][i % 5]
				var sx: float = float(m[4]) + i * 1.6
				_put_sheet(tid, String(sid), sx, lane, "west")
				if not acts.has(tid): continue
				var t2: Dictionary = acts[tid]
				var to := Vector2(float(m[5]) + i * 1.4, lane) * T
				t2.dest = to; _set_anim(t2, "run", "loop")
				var spd: float = _speed("jog") * (1.15 if String(sid) in ["kn_rider", "kn_captain"] else 1.0)
				var tw := create_tween(); tw.tween_interval(i * .15)
				tw.tween_property(t2.n, "position", to, (t2.n as Node2D).position.distance_to(to) / spd)
				tw.tween_callback(func(): _set_anim(t2, "idle", "loop"))
				t2.tw = tw
				i += 1

# 몸짓에 저절로 붙는 소리
var armor_at := -9.0
func _cmd_sound(kind: String, id: String, m: Array) -> void:
	match kind:
		"snd": _snd("cs_" + id, float(m[3]) if m.size() > 3 else 1.0)
		"move":
			if String(m[5]) == "drag":
				if id == "father": _snd("cs_drag", 1.1)
			elif String(m[5]) in ["run", "jog"] and (id.begins_with("knight") or id == "captain") and t_all - armor_at > 2.2: armor_at = t_all; _snd("cs_armor", .9)
		"grow": _snd("cs_bloom")
		"spark": _snd("cs_bloom", .8)
		"pop":
			if String(m[3]) in ["p_brooch", "p_grip"]: _snd("cs_brooch", .9)
		"anim":
			match String(m[3]):
				"kneel": _snd("cs_cloth", .9)
				"give": _snd("cs_cloth", .5)
				"fall":
					if id == "granny": _snd("cs_bodyfall", .9)
				"throw": _snd("cs_stone")
		"troop": _snd("cs_neigh", .7)

# 이름 없는 엑스트라(추격대 병사): 시트를 직접 지정
var _sheets_alias := {}
func _put_sheet(id: String, sheet: String, x: float, y: float, dir: String) -> void:
	_sheets_alias[id] = sheet
	_put([id, x, y, dir])

func _shadow_tex() -> Texture2D:
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1, .5)
	t.width = 64; t.height = 64
	return t

# 인물 머리 위 화면 좌표
func _head(a: Dictionary) -> Vector2:
	var n: Node2D = a.n
	return _to_screen(n.position - Vector2(0, float(a.sh.hgt) * S + 6))

# 그림 팝업: 인물 머리 위에 작은 말풍선 모양 그림이 톡 떴다가 사라짐
func _popup(a: Dictionary, img: String, life: float) -> void:
	var tex := _art(img)
	if tex == null: return
	var v := vs()
	var h: float = v.y * .34; var w: float = h * float(tex.get_width()) / max(1.0, float(tex.get_height()))
	w = min(w, v.x * .42); h = w * float(tex.get_height()) / max(1.0, float(tex.get_width()))
	var box := Control.new(); box.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.size = Vector2(w, h)
	var fr := Panel.new(); var fs := StyleBoxFlat.new(); fs.bg_color = Color("#fffdf8"); fs.border_color = Color("#241713"); fs.set_border_width_all(2)
	fs.set_corner_radius_all(3); fs.shadow_color = Color(0, 0, 0, .38); fs.shadow_size = 7; fs.shadow_offset = Vector2(2, 4); fs.anti_aliasing = true
	fr.add_theme_stylebox_override("panel", fs); fr.size = box.size + Vector2(16, 16); fr.position = Vector2(-8, -8); fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fr)
	var clip := Control.new(); clip.clip_contents = true; clip.size = box.size; clip.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(clip)
	var im := TextureRect.new(); im.texture = tex; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	im.size = box.size; im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cur_dark: im.material = _grade_mat_soft()
	clip.add_child(im)
	var hd := _head(a) + Vector2(0, float(a.sh.hgt) * S * zoom() * .35)
	# 자리 후보: 머리 오른쪽 위 → 왼쪽 위 → 오른쪽 아래 → 왼쪽 아래. 떠 있는 말풍선과 안 겹치는 첫 자리
	var texts: Array = []
	for t in shown:
		if t.placed and is_instance_valid(t.node) and (t.node as Control).visible: texts.append(Rect2((t.node as Control).position, (t.node as Control).size).grow(8))
	var first_right: bool = hd.x < v.x * .5
	var pos := Vector2.ZERO; var right := first_right
	var best := 1e12
	for cand in [[first_right, -.8], [not first_right, -.8], [first_right, -.25], [not first_right, -.25], [first_right, -1.3], [not first_right, -1.3], [first_right, -.05], [not first_right, -.05]]:
		for dx in [46.0, 90.0]:
			var q := Vector2(hd.x + dx if cand[0] else hd.x - dx - w, hd.y + h * float(cand[1])); var q0 := q
			q.x = clamp(q.x, 16, v.x - w - 16); q.y = clamp(q.y, v.y * .07, v.y * .93 - h - 8)
			var mr := Rect2(q, Vector2(w, h)).grow(8); var cost: float = q.distance_to(q0) * 2.0 + dx * .3 + abs(float(cand[1]) + .8) * 40.0
			for r in texts:
				if mr.intersects(r): cost += 5000.0 + mr.intersection(r).get_area()
			for id in acts:
				var bd := _body(acts[id])
				if mr.intersects(Rect2(bd.position, Vector2(bd.size.x, bd.size.y * .7))): cost += 3000.0 if acts[id] == a else 700.0
			if cost < best: best = cost; pos = q; right = cand[0]
	box.position = pos
	var near: float = 18.0 if right else w - 18.0
	box.pivot_offset = Vector2(near, h * .74)
	box.rotation = deg_to_rad(1.3 if right else -1.3)          # 웹툰 칸처럼 살짝 기울임
	box.scale = Vector2(.2, .2); box.modulate.a = 0.0
	pops.add_child(box)
	var tw := create_tween(); tw.set_parallel(true)
	tw.tween_property(box, "scale", Vector2.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "modulate:a", 1.0, .15)
	tw.chain().tween_interval(life)
	tw.chain().tween_callback(func(): box.set_meta("gone", true))
	tw.chain().tween_property(box, "modulate:a", 0.0, .3)
	tw.chain().tween_callback(box.queue_free)

# 화면을 가득 채우는 그림: 스르르 나타나 천천히 움직임(z 배율, f 바라보는 곳 — 처음 → 끝). 가장자리에 옅은 그늘
func _full_in(F: Dictionary) -> void:
	var tex := _art(String(F.img)); if tex == null: return
	var v := vs(); var box := Control.new(); box.size = v; box.clip_contents = true; box.mouse_filter = Control.MOUSE_FILTER_IGNORE; fulls.add_child(box); full_n = box
	var im := Sprite2D.new(); im.texture = tex; im.centered = false; im.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; box.add_child(im)      # UI 칸(TextureRect)은 자리가 화면 점에 끊겨 맞춰져 확대할 때 떨림
	var base: float = maxf(v.x / tex.get_width(), v.y / tex.get_height())
	var z: Array = F.get("z", [1.0, 1.06]); var f: Array = F.get("f", [[.5, .5], [.5, .5]])
	var place := func(u: float) -> void:
		var sz := Vector2(tex.get_width(), tex.get_height()) * base * lerpf(float(z[0]), float(z[1]), u)
		var c := Vector2(f[0][0], f[0][1]).lerp(Vector2(f[1][0], f[1][1]), u)
		im.scale = Vector2(sz.x / tex.get_width(), sz.y / tex.get_height()); im.position = Vector2(clampf(v.x / 2 - c.x * sz.x, v.x - sz.x, 0.0), clampf(v.y / 2 - c.y * sz.y, v.y - sz.y, 0.0))
	place.call(0.0)
	var g := Gradient.new(); g.set_color(0, Color(.04, .02, .07, 0.0)); g.set_color(1, Color(.04, .02, .07, .62)); g.set_offset(0, .55)
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1); gt.width = 4; gt.height = 128
	var sh := TextureRect.new(); sh.texture = gt; sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sh.size = v; sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if int(F.get("to", -1)) >= int(F.get("from", 0)): box.add_child(sh)
	box.modulate.a = 0.0
	box.create_tween().tween_property(box, "modulate:a", 1.0, float(F.get("fin", .7)))
	box.create_tween().tween_method(place, 0.0, 1.0, maxf(1.0, full_end - full_at + .6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for o in shown:      # 떠 있던 말은 치움
		if o.placed and String(o.kind) != "x" and is_instance_valid(o.node): _fade(o.node)
	for pp in pops.get_children(): if pp is Control: _fade(pp)
func _fade(n: Control) -> void:
	var tw := create_tween(); tw.tween_property(n, "modulate:a", 0.0, .25); tw.tween_callback(func(): if is_instance_valid(n): n.visible = false)
func _full_out(len: float) -> void:
	var b := full_n; full_n = null; full_at = -1.0
	var tw := create_tween(); tw.tween_property(b, "modulate:a", 0.0, len).set_trans(Tween.TRANS_SINE); tw.tween_callback(b.queue_free)
	for o in shown:
		if bool(o.cap) and o.placed and is_instance_valid(o.node): _fade(o.node)

# 스쳐 가는 기억: 말풍선 틀 없이, 가장자리가 어둠에 녹은 그림이 천천히 떠오르며(내가 떨어지므로) 사라짐
static var _mem_sh: Shader
func _memory(img: String, fx: float, fh: float, life: float) -> void:
	var tex := _art(img)
	if tex == null: return
	if _mem_sh == null:
		_mem_sh = Shader.new()
		_mem_sh.code = """
shader_type canvas_item;
uniform float cut = 0.0;      // 1 = 오려 낸 인물(아래만 녹임)
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	vec2 p = (UV - .5) * 2.0;
	float m = cut > .5 ? 1.0 - smoothstep(.45, .85, UV.y) : 1.0 - smoothstep(.55, 1.0, length(p * vec2(.98, .94)));
	float l = dot(c.rgb, vec3(.299, .587, .114));
	COLOR = vec4(mix(vec3(l), c.rgb, .55) * vec3(.80, .86, 1.05), c.a * m * COLOR.a);
}
"""
	var v := vs(); var h: float = v.y * fh; var chr := img.begins_with("ch_")
	if chr: h *= 1.35
	var w: float = h * float(tex.get_width()) / float(tex.get_height())
	var im := Sprite2D.new(); im.texture = tex; im.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; var sc0 := Vector2(w / tex.get_width(), h / tex.get_height()); im.scale = sc0
	var mt := ShaderMaterial.new(); mt.shader = _mem_sh; mt.set_shader_parameter("cut", 1.0 if chr else 0.0); im.material = mt
	var y: float = v.y * .06 if chr else (v.y - h) / 2.0
	im.position = Vector2(v.x * fx, y + h / 2.0 + v.y * .05); im.modulate.a = 0.0; mems.add_child(im)
	var mv := im.create_tween(); mv.set_parallel(true)
	mv.tween_property(im, "position:y", y + h / 2.0 - v.y * .06, life + 1.0)
	if not chr: mv.tween_property(im, "scale", sc0 * 1.07, life + 1.0)
	if not chr:                                    # 큰 그림이 뜬 동안 가운데 작은 인물은 숨김(겹쳐 비치지 않게)
		for id in acts:
			var st := (acts[id].spr as Sprite2D).create_tween(); st.tween_property(acts[id].spr, "modulate:a", 0.0, .3); st.tween_interval(max(.1, life - .9)); st.tween_property(acts[id].spr, "modulate:a", 1.0, .6)
	var tw := im.create_tween(); tw.tween_property(im, "modulate:a", .78 if chr else .92, .9); tw.tween_interval(max(.1, life - 1.8)); tw.tween_property(im, "modulate:a", 0.0, .9); tw.tween_callback(im.queue_free)

# 허공: 아래에서 위로 스치는 빗줄기(떨어지는 느낌) + 깊은 남색 어둠
func _build_void() -> void:
	var g := Gradient.new(); g.set_color(0, Color("#1b2145")); g.set_color(1, Color("#05060d"))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .45); gt.fill_to = Vector2(1.0, .95); gt.width = 256; gt.height = 128
	var bg := TextureRect.new(); bg.texture = gt; bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.size = map_sz * 1.6; bg.position = -map_sz * .3; world.add_child(bg)
	var p := CPUParticles2D.new(); p.amount = 90; p.lifetime = 1.6; p.preprocess = 2.0; p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; p.emission_rect_extents = Vector2(map_sz.x * .6, 40)
	p.position = Vector2(map_sz.x / 2, map_sz.y + 60); p.direction = Vector2(0, -1); p.spread = 0; p.gravity = Vector2.ZERO; p.initial_velocity_min = 380; p.initial_velocity_max = 760
	var img := Image.create(2, 26, false, Image.FORMAT_RGBA8)
	for y in 26:
		for x in 2: img.set_pixel(x, y, Color(.75, .83, 1.0, sin(PI * y / 25.0) * .55))
	p.texture = ImageTexture.create_from_image(img); world.add_child(p); world.set_meta("rain", p)

func _emote_glow() -> void:
	flash.color = Color(.75, .88, 1.0, 0.0)
	var tw := create_tween(); tw.tween_property(flash, "color:a", .28, .8); tw.tween_property(flash, "color:a", .08, .8)

# 손끝에서 반짝이는 빛(꽃을 피우거나 상처를 낫게 할 때)
func _spark(a: Dictionary, col: Color) -> void:
	var p := CPUParticles2D.new(); p.one_shot = true; p.amount = 26; p.lifetime = 1.1; p.explosiveness = .7
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		for x in 8:
			var d: float = Vector2(x - 3.5, y - 3.5).length() / 3.5
			img.set_pixel(x, y, Color(1, 1, 1, clamp(1.0 - d, 0.0, 1.0)))
	p.texture = ImageTexture.create_from_image(img)
	p.direction = Vector2(0, -1); p.spread = 70; p.gravity = Vector2(0, -30 * k()); p.initial_velocity_min = 30 * k(); p.initial_velocity_max = 90 * k()
	p.scale_amount_min = .6 * k(); p.scale_amount_max = 1.4 * k()
	var g := Gradient.new(); g.set_color(0, col); g.set_color(1, Color(col.r, col.g, col.b, 0)); p.color_ramp = g
	var hd := _head(a); p.position = hd + Vector2(0, float(a.sh.hgt) * S * zoom() * .55)
	pops.add_child(p); p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)

# 머리 위 느낌표(쯔꾸르 말풍선 아이콘)
func _emote(a: Dictionary, s: String) -> void:
	var l := Label.new(); l.text = s; l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", int(30 * k()))
	l.add_theme_color_override("font_color", Color("#ffe066")); l.add_theme_color_override("font_outline_color", Color("#2a1406")); l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; pops.add_child(l); l.reset_size()
	var hd := _head(a); l.position = hd - Vector2(l.size.x / 2, l.size.y + 4)
	var y := l.position.y
	var tw := create_tween(); tw.tween_property(l, "position:y", y - 16, .12); tw.tween_property(l, "position:y", y, .18).set_trans(Tween.TRANS_BOUNCE)
	tw.tween_interval(.8); tw.tween_property(l, "modulate:a", 0.0, .25); tw.tween_callback(l.queue_free)

# ================= 연출 =================
const SFX := {"쨍그랑": "cs_teacup", "쾅! 쾅!": "cs_gatebang", "쾅!": "cs_gatebang", "콰르릉!": "cs_thunder", "번쩍——!": "cs_burst", "우르르——": "cs_crumble", "짤랑": "cs_pouch", "드르륵": "cs_drawer",
	"철벅 철벅": "cs_smud1", "두두두두—": "cs_hooves", "촤악—": "cs_tear", "째깍… 째깍…": "cs_tick", "땡——": "cs_bell", "파닥파닥": "cs_paper"}
const SFX_VOL := {cs_thunder = 1.5, cs_burst = 1.4, cs_crumble = 1.4, cs_gatebang = 1.3, cs_hooves = 1.1, cs_teacup = 1.2, cs_bell = .9, cs_tick = .8}
func _snd(name: String, vol := 1.0, pv := .04) -> void:
	if snd != null: snd.play(name, vol * float(SFX_VOL.get(name, 1.0)), pv)
# 장소마다 깔리는 둘레 소리 [이름, 크기]
func _ambient() -> Array:
	if rain.emitting: return ["cs_rain", .75]
	match cur_map:
		"garden": return ["cs_night", .5] if cur_dark else ["cs_birds", .6]
		"gate", "balcony": return ["cs_night", .5]
		"market": return ["cs_market", .6]
		"ballroom": return ["cs_ball", .3 if cur_dark else .55]
		"attic": return ["cs_birds", .35]
		"abyss": return ["", 0.0] if cuts[idx].get("white", false) else ["cs_fallwind", .5]
		"parlor": return ["cs_night", .22] if cur_dark else ["cs_birds", .28]
	return ["", 0.0]
# 발소리: 걷거나 뛰는 인물의 걸음에 맞춰 바닥에 맞는 소리(화면 안에 있는 사람만)
const STEP_ON := {ballroom = "smarble", balcony = "smarble", parlor = "swood", study = "swood", corridor = "swood", attic = "swood", mud = "smud"}
var step_last := 0.0
func _footstep(a: Dictionary, dt: float) -> void:
	if snd == null or String(a.id) == "paperbird" or not (String(a.anim) in ["walk", "run"]) or a.tw == null: return
	a.st = float(a.get("st", .0)) - dt
	if float(a.st) > 0.0: return
	var run: bool = String(a.anim) == "run"
	a.st = (.5 if a.get("drag", false) else (.29 if run else .42)) * randf_range(.95, 1.05)
	var sx: float = _to_screen((a.n as Node2D).position).x
	if sx < -30 or sx > vs().x + 30 or t_all - step_last < .07: return
	step_last = t_all
	var sf: String = "smud" if rain.emitting else String(STEP_ON.get(cur_map, "sgrass"))
	_snd("cs_%s%d" % [sf, randi() % 4 + 1], (.5 if run else .34) * (1.0 if String(a.id) in ["serena", "girl"] else .7), .1)
var t_all := 0.0
func _fx(kd: String, amp := 3.0) -> void:
	match kd:
		"shake": shake_t = .35; shake_a = amp
		"thunder":
			flash.color = Color(.85, .9, 1, .8); create_tween().tween_property(flash, "color:a", 0.0, .5)
		"light":
			flash.color = Color(1, 1, 1, 1); var tw := create_tween(); tw.tween_interval(.15); tw.tween_property(flash, "color:a", 0.0, 1.2)
		"white":
			flash.color = Color(1, 1, 1, 0)
			var tw := create_tween(); tw.tween_property(flash, "color:a", 1.0, 1.2); tw.tween_interval(.6); tw.tween_property(flash, "color:a", 0.0, .8)

# ================= 글 =================
# 말풍선: 크림색 종이 + 진갈색 테두리, 이름은 인물별 색 이름표, 꼬리는 테두리까지 이어 그림.
# 속마음은 구름처럼 둥근 풍선 + 동글동글 점 세 개, 내레이션은 위쪽 금색 줄 띠, 효과음은 큰 만화 글씨.
const NAME_COL := {serena = "#8c3b5e", leonard = "#33467a", maid = "#6b5847", captain = "#7a2a1a", father = "#47603c", martha = "#7a5230",
	knight = "#555a6e", girl = "#a3526f", villager = "#6e5a3c"}
const INK := Color("#3d2414")
const PAPER := Color("#fff8ea")

# 숨 고르기: 앞 말이 끝나고 다음 말이 나오기까지. 말끝을 흐리거나 머뭇거리며 시작하면 길게, 서로 소리칠 때는 바짝
func _breath(a: Array, b: Array) -> float:
	if a.is_empty() or String(a[0]) in ["x", "m"] or String(b[0]) in ["x", "m"]: return .3
	var ta := String(a[-1]); var tb := String(b[-1]); var same: bool = String(a[0]) == String(b[0]) and (a.size() < 3 or a[1] == b[1])
	if ta.ends_with("!") and tb.ends_with("!") and not same: return .15
	if String(a[0]) == "c" and String(b[0]) == "c": return .3
	var g := .4 if same else .5
	if ta.ends_with("…") or ta.ends_with("…?"): g += .55
	elif ta.ends_with("?"): g += .2
	if tb.begins_with("…"): g += .7
	elif tb.substr(0, 6).contains("…"): g += .3
	if String(b[0]) == "t" or String(a[0]) == "t": g += .35      # 속으로 생각하는 틈
	if String(b[0]) == "n" or String(a[0]) == "n": g += .3
	return minf(g, 1.7)

func _lines(c: Dictionary) -> float:
	for ch in txt.get_children(): ch.queue_free()
	shown = []
	var v := vs()
	var n := 0; var crowd := 0
	var crowd_ids: Array = c.get("crowd", [])
	var lead: String = String(c.get("lead", "serena" if acts.has("serena") else "girl"))
	var at: float = float(c.get("line_at", .4))
	line_t = []
	full_at = -1.0; full_end = -1.0
	var F: Dictionary = c.get("full", {}); var f0: int = int(F.get("from", 0)); var f1: int = int(F.get("to", -1))
	var prev: Array = []; var rest := 0.0
	for l in c.get("lines", []):
		var kind: String = l[0]
		if kind == "w": rest += float(l[1]); continue
		if n > 0: at += maxf(rest, _breath(prev, l)) + minf(rest, .2)
		else: at += rest + (.35 if String(l[-1]).begins_with("…") else 0.0)
		rest = 0.0; prev = l
		if not F.is_empty() and n == f0:      # 큰 그림: 먼저 가만히 바라보고(lead) → 대사 → 잠깐 더(hold) → 빠져나옴
			if stops.has(lead): at = max(at, float(stops[lead]) + .5)
			full_at = at; at += float(F.get("lead", 2.4))
			if f1 < f0: full_end = at; at += .7
		var t: String = l[-1]
		var who := ""; var over := ""; var nm := ""
		match kind:
			"t": over = lead
			"c":
				if crowd_ids.size() > 0: over = String(crowd_ids[crowd % crowd_ids.size()]); who = over
				crowd += 1
			"s":
				who = l[1]; over = who
				nm = String(NAMES.get(who.rstrip("0123456789"), who))
		var cap: bool = full_at >= 0.0 and full_end < 0.0 and kind != "x"
		var node := _bubble(kind, t, nm, who if who != "" else over, cap)
		node.modulate.a = 0.0; txt.add_child(node); _fit(node)
		match kind:
			"n": node.set_meta("fixed", Vector2((v.x - node.size.x) / 2.0, v.y * .075))
			"m": node.set_meta("fixed", Vector2((v.x - node.size.x) / 2.0, v.y * .78 - node.size.y / 2.0))
			"x": node.set_meta("fixed", Vector2(v.x * .56, v.y * .10)); node.rotation = deg_to_rad(-6)
			"c":
				if over == "": node.set_meta("fixed", Vector2([.06, .5, .2][crowd % 3] * v.x, [.12, .2, .3][crowd % 3] * v.y))
		if cap: node.set_meta("fixed", Vector2((v.x - node.size.x) / 2.0, v.y * .93 - node.size.y))
		if over != "" and stops.has(over) and not c.get("talk_moving", false): at = max(at, float(stops[over]) + .15)
		line_t.append(at)
		shown.append({node = node, text = t, kind = kind, at = at, who = who, over = over, placed = false, off = Vector2.ZERO, i = n, cap = cap})
		var vid := voice_id(kind, who if kind in ["s", "c"] else over, t); var vs0 := _voice(vid)
		shown[-1].voice = vs0
		if OS.has_environment("VOICEIDS") and kind != "x": print("VID ", vid, "|", kind, "|", vs0 != null, "|", t)
		at += max(_read_time(l), vs0.get_length()) if vs0 else _read_time(l)
		if full_at >= 0.0 and full_end < 0.0 and n >= f1: at += float(F.get("hold", 1.6)); full_end = at; at += .5
		n += 1
	if not prev.is_empty() and (String(prev[-1]).ends_with("…") or String(prev[0]) == "t"): rest = maxf(rest, .5)      # 여운
	return at + rest

func _sb(bg: Color, bc: Color, bw: int, rad: int, ml: int, mt: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new(); st.bg_color = bg; st.set_corner_radius_all(rad); st.corner_detail = 10
	if bw > 0: st.border_color = bc; st.set_border_width_all(bw)
	st.content_margin_left = ml; st.content_margin_right = ml; st.content_margin_top = mt; st.content_margin_bottom = mt + 2
	return st

func _lbl(t: String, fs: int, col: Color, wrap: bool) -> Label:
	var l := Label.new(); l.text = t; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", int(fs * k())); l.add_theme_color_override("font_color", col)
	if wrap:
		# 한 줄이 길면 띄어쓰기에서만 나눔(낱말 중간에서 끊기지 않게), 두 줄 길이가 가장 비슷한 자리
		var fz := int(fs * k())
		var wid := func(x: String) -> float: return font.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, fz).x
		if wid.call(t) > 300.0 * k():
			var bi := -1; var bw := 1e9
			for i in t.length():
				if t[i] != " ": continue
				var w: float = max(wid.call(t.substr(0, i)), wid.call(t.substr(i + 1)))
				if t[i - 1] in [".", "!", "?", ",", "…"]: w *= .86        # 말이 쉬는 자리를 좋아함
				if w < bw: bw = w; bi = i
			if bi > 0: l.text = t.substr(0, bi) + "\n" + t.substr(bi + 1)
	return l

# 픽셀 한 점의 크기(논리 단위). 화면에서는 늘 정수 점(1080p에서 3점)이라 고르게 보임
func _px() -> float:
	var sc: float = maxf(.5, get_viewport().get_final_transform().get_scale().y)
	return maxf(2.0, roundf(1.1 * sc)) / sc

func _bubble(kind: String, t: String, nm: String, who: String, cap := false) -> Control:
	var h := Control.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bub := VBoxContainer.new(); bub.name = "bub"; bub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bub.add_theme_constant_override("separation", int(-1 * k())); bub.alignment = BoxContainer.ALIGNMENT_CENTER
	var l: Label; var art: Balloon = null
	var id := who.rstrip("0123456789"); var ac := Color(String(NAME_COL.get(id, "#a8845a"))); var ncol := ac
	if cap and kind != "x":        # 큰 그림 위: 아래쪽 자막판
		art = Balloon.new(); art.kind = "cap"; art.fill = Color(.07, .05, .11, .74); art.line = Color("#0d0814"); art.accent = Color("#d9b66a"); nm = ""
		l = _lbl(t, 20, Color("#fff6e2") if kind != "t" else Color("#e9defc"), true)
	else: match kind:
		"n":
			art = Balloon.new(); art.kind = "band"; art.fill = Color(.10, .07, .12, .80); art.line = Color("#120a14"); art.accent = Color("#b8935a")
			l = _lbl(t, 18, Color("#fbf1dc"), true)
		"t":
			art = Balloon.new(); art.kind = "cloud"
			if id == "shadow": art.fill = Color("#33254d"); art.line = Color("#0f0819"); art.accent = Color("#7d5fb8"); l = _lbl(t, 18, Color("#eadcff"), true)
			else: art.fill = Color("#f6f1ff"); art.line = Color("#443866"); art.accent = Color("#a795d6"); l = _lbl(t, 18, Color("#46366e"), true)
		"m":
			l = _lbl(t, 25, Color("#f4efff"), true)
			l.add_theme_color_override("font_outline_color", Color(.03, .03, .09, .9)); l.add_theme_constant_override("outline_size", 10); l.add_theme_constant_override("line_spacing", 8)
		"x":
			l = _lbl(t, 44, Color("#fff1c9"), false)
			l.add_theme_color_override("font_outline_color", Color("#1a0c06")); l.add_theme_constant_override("outline_size", 12)
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .5)); l.add_theme_constant_override("shadow_offset_y", 4)
		"c":
			art = Balloon.new(); art.kind = "crowd"; art.fill = Color("#e9e3d8"); art.line = Color("#4d4238"); art.accent = Color("#9a8a74")
			l = _lbl(t, 15, Color("#3a2f26"), true)
		_:
			art = Balloon.new(); art.accent = ac.lightened(.25)
			if id == "shadow":
				art.kind = "dark"; art.fill = Color("#2a1c40"); art.line = Color("#0c0614"); art.accent = Color("#8a63cc"); ncol = Color("#b99aec"); l = _lbl(t, 18, Color("#f1e6ff"), true)
			elif id == "paperbird":
				art.kind = "letter"; art.fill = Color("#fbf0d2"); art.line = Color("#4a2f1c"); art.accent = Color("#bf9458"); l = _lbl(t, 18, Color("#4a2f1c"), true)
			elif t.ends_with("!") and not t.contains("…"):
				art.kind = "shout"; art.fill = Color("#fffdf6"); art.line = Color("#2a100e"); art.accent = Color("#e07a5a"); l = _lbl(t, 21, Color("#3a120c"), true)
			elif t.begins_with("…") or t.count("…") >= 2:
				art.kind = "weak"; art.fill = Color("#f3f3f8"); art.line = Color("#5d5a72"); art.accent = Color("#a9a8c4"); l = _lbl(t, 17, Color("#3e3b52"), true)
			else: art.kind = "say"; l = _lbl(t, 19, Color("#2a1a14"), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if nm != "":          # 이름은 딱지 대신, 풍선 안 첫 줄에 인물 색 작은 글씨로
		var tl := _lbl(nm, 13, ncol, false)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bub.add_child(tl)
	bub.add_child(l)
	if art: art.name = "art"; art.px = _px(); art.rng_seed = hash(t); h.add_child(art)
	h.add_child(bub)
	return h

# 말풍선 그림(픽셀): 글 크기에 맞춰 그 자리에서 점으로 찍음 → 늘리거나 줄이지 않아 점 크기가 늘 같음.
#  say 말 · weak 머뭇거림(흔들리는 테두리) · shout 외침(뾰족) · cloud 생각(뭉게구름) · dark 그림자(검은 연기) · crowd 군중 · letter 종이새 편지 · band 내레이션 · cap 큰 그림 위 자막
class Balloon extends Node2D:
	const MODE := {say = 0, weak = 1, shout = 2, cloud = 3, dark = 4, letter = 5, band = 6, crowd = 0, cap = 6}
	const PAD := {say = Vector2(11, 6), weak = Vector2(16, 7), shout = Vector2(13, 9), cloud = Vector2(12, 8), dark = Vector2(13, 8), letter = Vector2(13, 8), band = Vector2(20, 7), crowd = Vector2(9, 5), cap = Vector2(22, 8)}
	const GROW := {shout = 8.0, cloud = 5.0, dark = 3.0}
	var kind := "say"; var fill := Color("#fffaf0"); var line := Color("#2b1a18"); var accent := Color("#c9a878"); var night := false
	var px := 1.0; var hs := Vector2(40, 16); var rng_seed := 0
	static var _sh: Shader
	static var _white: Texture2D
	func fit(txt: Vector2) -> Vector2:
		var pd: Vector2 = PAD[kind]
		hs = Vector2(ceilf(txt.x * .5 / px + pd.x), ceilf(txt.y * .5 / px + pd.y))
		if _sh == null: _sh = Shader.new(); _sh.code = CODE
		if _white == null:
			var im := Image.create(2, 2, false, Image.FORMAT_RGBA8); im.fill(Color.WHITE); _white = ImageTexture.create_from_image(im)
		var m := ShaderMaterial.new(); m.shader = _sh; material = m
		m.set_shader_parameter("mode", int(MODE[kind])); m.set_shader_parameter("px", px); m.set_shader_parameter("hs", hs); m.set_shader_parameter("seed", float(absi(rng_seed) % 97))
		m.set_shader_parameter("fill", fill); m.set_shader_parameter("ink", line); m.set_shader_parameter("acc", accent); m.set_shader_parameter("tail", 0)
		m.set_shader_parameter("plain", kind == "crowd"); queue_redraw()
		var g: float = GROW.get(kind, 0.0)
		return (hs + Vector2(g, g) * .7) * 2.0 * px
	# 꼬리: 말하는 사람과 가장 가까운 아래(위) 모서리에서 짧게 뻗음
	func aim(head: Vector2) -> void:
		if MODE[kind] == 6 or material == null: return
		var h := head / px; var dn := 1.0 if h.y >= 0.0 else -1.0
		var root := Vector2(clampf(h.x, -hs.x + 15.0, hs.x - 15.0) if hs.x > 16.0 else 0.0, dn * (hs.y - 2.0))
		var d := h - root; var ln := clampf(d.length() - 3.0, 9.0, 24.0 if kind == "cloud" else 19.0)
		var tip := (root + d.normalized() * ln).round()
		if dn * tip.y < hs.y + 5.0: tip.y = dn * (hs.y + 5.0)
		var m := material as ShaderMaterial
		m.set_shader_parameter("tail", 2 if kind == "cloud" else 1); m.set_shader_parameter("root", root.round()); m.set_shader_parameter("tip", tip)
	func _draw() -> void:
		var R := (hs + Vector2(34, 34)) * px
		draw_texture_rect(_white, Rect2(-R, R * 2.0), false)
	const CODE := """
shader_type canvas_item;
uniform int mode; uniform float px; uniform vec2 hs; uniform float seed;
uniform vec4 fill : source_color; uniform vec4 ink : source_color; uniform vec4 acc : source_color;
uniform int tail; uniform vec2 root; uniform vec2 tip; uniform bool plain;
varying vec2 pos;
void vertex(){ pos = VERTEX; }
float h1(float n){ return fract(sin(n * 91.7 + seed * 3.1) * 4375.5); }
float around(vec2 a, vec2 b, float r){          // 위 가운데 → 모서리 → 옆 가운데까지 테두리를 따라간 거리
	if (a.x < b.x && a.y > b.y - 2.0) return a.x;
	if (a.y > b.y) return b.x + r * atan(a.x - b.x, a.y - b.y);
	return b.x + r * 1.5708 + (b.y - a.y);
}
float body(vec2 q){
	vec2 a = abs(q);
	if (mode == 6) return max(max(a.x - hs.x, a.y - hs.y), a.x + a.y - (hs.x + hs.y - 5.0));
	if (mode == 5) return max(max(a.x - hs.x, a.y - hs.y), q.x - q.y - (hs.x + hs.y - 8.0));
	float r = min(mode == 0 ? 8.0 : (mode == 1 ? 40.0 : (mode == 3 ? 12.0 : 10.0)), hs.y - 1.0);
	vec2 b = hs - r; vec2 d = a - b;
	float sd = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - r;
	if (mode == 0 || sd < -4.0) return sd;
	float s = around(a, b, r); float per = b.x + r * 1.5708 + b.y;
	float qd = (q.x > 0.0 ? 1.0 : 0.0) + (q.y > 0.0 ? 2.0 : 0.0);
	float tk = floor(TIME * 4.0);
	if (mode == 1) return sd + .75 * sin(s * .19 + qd * 1.7 + tk * 1.3);
	if (mode == 2){
		float n = max(2.0, floor(per / 15.0 + .5)); float u = s / per * n; float i = floor(u); float f = abs(fract(u) - .5) * 2.0;
		return sd - (1.0 - f) * (4.0 + 8.0 * h1(i + qd * 13.0)) + .5;
	}
	if (mode == 3){
		float n = max(2.0, floor(per / 15.0 + .5)); float u = s / per * n; float f = (fract(u) - .5) * 2.0;
		return sd - 5.0 * sqrt(max(0.0, 1.0 - f * f)) + .5;
	}
	float w = sin(s * .42 + qd * 2.3 + tk * .55) + .6 * sin(s * .83 - tk * .8 + qd);
	return sd - 2.4 * max(0.0, w);
}
float tl(vec2 q){
	if (tail == 0) return 9.0;
	vec2 d = tip - root; float L = max(1.0, length(d)); d /= L;
	if (tail == 2){
		vec2 o = root + d * 2.0;
		return min(min(length(q - o - d * L * .42) - 3.4, length(q - o - d * L * .74) - 2.3), length(q - o - d * L) - 1.4);
	}
	float u = dot(q - root, d) / L; if (u < -.1 || u > 1.0) return 9.0;
	float o = dot(q - root, vec2(-d.y, d.x)) - sign(tip.x + .01) * 1.6 * sin(clamp(u, 0.0, 1.0) * 3.1416);
	return abs(o) - (mode == 2 ? 5.0 : 4.4) * (1.0 - u) - .3;
}
bool in_(vec2 q){ return min(body(q), tl(q)) < 0.0; }
void fragment(){
	vec2 q = floor(pos / px) + .5; vec4 c = vec4(0.0);
	if (in_(q)){
		float b = body(q); c = fill;
		if (!in_(q + vec2(0.0, 1.0)) || !in_(q + vec2(0.0, 2.0)) || !in_(q + vec2(1.0, 0.0))) c.rgb = mix(fill.rgb, acc.rgb, .42);      // 아래·오른쪽 그늘
		else if (!in_(q - vec2(0.0, 1.0)) || !in_(q - vec2(1.0, 0.0))) c.rgb = mix(fill.rgb, vec3(1.0), mode == 4 ? .22 : .9);            // 위 반짝임
		if (!plain && (mode == 0 || mode == 5) && tl(q) > 1.5){                       // 안쪽 가는 테 + 네 귀 점장식
			vec2 a = abs(q); vec2 e = hs - 4.0;
			if (b < -3.0 && b >= -4.0 && !(mode == 5 && mod(floor(q.x + q.y), 4.0) < 2.0)) c.rgb = mix(c.rgb, acc.rgb, .38);
			if (mode == 0 && abs(a.x - e.x + 2.0) + abs(a.y - e.y + 2.0) < 1.6) c.rgb = mix(c.rgb, acc.rgb, .8);
		}
		if (mode == 6){
			vec2 a = abs(q); float i = b;
			if (i < -2.0 && i >= -3.0) c = vec4(acc.rgb, .85);
			if (abs(a.x - hs.x + 9.0) + a.y < 3.2) c = vec4(acc.rgb, 1.0);
		}
		if (mode == 5 && q.x > hs.x - 8.0 && q.y < -hs.y + 8.0){ c.rgb = mix(fill.rgb, acc.rgb, .55); if (q.x < hs.x - 7.0 || q.y > -hs.y + 7.0) c.rgb = ink.rgb; }      // 접힌 귀
	}
	else if (in_(q + vec2(1.0, 0.0)) || in_(q - vec2(1.0, 0.0)) || in_(q + vec2(0.0, 1.0)) || in_(q - vec2(0.0, 1.0))) c = mode == 6 ? vec4(ink.rgb, .9) : ink;
	else if (mode == 2 && (in_(q - vec2(1.0)) || in_(q - vec2(0.0, 2.0)) || in_(q - vec2(2.0, 0.0)))) c = ink;                          // 외침은 굵은 테
	else if (mode == 4 && (in_(q + vec2(2.0, 0.0)) || in_(q - vec2(2.0, 0.0)) || in_(q + vec2(0.0, 2.0)) || in_(q - vec2(0.0, 2.0)))) c = vec4(acc.rgb, .55);
	else if (mode != 6 && in_(q - vec2(1.0, 3.0))) c = vec4(.05, .02, .06, .30);
	if (mode == 5){                                                                    // 붉은 봉랍
		vec2 e = q - vec2(-hs.x + 9.0, hs.y - 1.0); float r = length(e);
		if (r < 5.2) c = vec4(.36, .06, .09, 1.0);
		if (r < 4.2) c = vec4(.76, .17, .20, 1.0);
		if (r < 4.2 && e.x + e.y < -2.2) c = vec4(.93, .45, .42, 1.0);
		if (abs(e.x) + abs(e.y) < 1.6) c = vec4(.50, .08, .11, 1.0);
	}
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
"""

# 풍선 크기 맞추기
func _fit(h: Control) -> void:
	var bub: Control = h.get_node("bub"); bub.reset_size()
	var ts := bub.get_combined_minimum_size(); bub.size = ts
	h.size = (h.get_node("art") as Balloon).fit(ts) if h.has_node("art") else ts
	bub.position = _snap((h.size - ts) / 2.0)
	if h.has_node("art"): (h.get_node("art") as Node2D).position = _snap(h.size / 2.0)

# 꼬리를 말하는 사람 머리(풍선이 아래에 있으면 발) 쪽으로
func _aim(h: Control, over: String) -> void:
	if not h.has_node("art") or not acts.has(over): return
	var me := _body(acts[over]); var mid := h.position + h.size / 2.0
	var to := Vector2(me.get_center().x, me.position.y - 2.0) if mid.y < me.get_center().y else Vector2(me.get_center().x, me.end.y + 2.0)
	(h.get_node("art") as Balloon).aim(to - mid)

# 인물이 화면에서 차지하는 자리(머리·몸)
func _body(a: Dictionary) -> Rect2:
	var h: float = float(a.sh.hgt) * S * zoom(); var foot := _to_screen((a.n as Node2D).position)
	var w: float = h * (.95 if h > 80 * S * zoom() else .62)
	return Rect2(foot.x - w / 2, foot.y - h, w, h)

# 말풍선 자리 고르기: 말하는 사람 가까이(위 → 옆으로 비킨 위 → 아래)에서, 다른 글과 안 겹치고 누구의 얼굴도 가리지 않는 곳.
# 꼬리는 늘 말하는 사람을 가리킴(아래에 놓이면 위로 뒤집음)
func _place_bubble(node: Control, over: String, blocks: Array, area: Rect2) -> void:
	var me := _body(acts[over]); var sz := node.size; var gap := 20.0 * k()
	if node.has_node("art") and (node.get_node("art") as Balloon).kind == "cloud": gap = 34.0 * k()
	var best := Vector2.ZERO; var bs := 1e12
	for up in [true, false]:
		for lift in ([0.0, .5, 1.0, 1.6, 2.3] if up else [0.0, .5]):
			for sh in [0.0, -.25, .25, -.45, .45]:
				var q := Vector2(me.get_center().x - sz.x / 2 + sh * sz.x, (me.position.y - sz.y - gap - lift * sz.y) if up else (me.end.y + gap + lift * sz.y))
				var c := q
				q.x = clamp(q.x, area.position.x, max(area.position.x, area.end.x - sz.x)); q.y = clamp(q.y, area.position.y, max(area.position.y, area.end.y - sz.y))
				var r := Rect2(q, sz)
				var cost: float = q.distance_to(c) * 2.0 + abs(sh) * 60.0 + float(lift) * 70.0 + (0.0 if up else 150.0)
				for b in blocks:
					if r.intersects(b): cost += 5000.0 + r.intersection(b).get_area()
				for id in acts:
					var bd := _body(acts[id]).grow(3)
					var hd := Rect2(bd.position, Vector2(bd.size.x, bd.size.y * .62))       # 얼굴 쪽은 더 크게 침
					if r.intersects(hd): cost += 400.0 * (2.0 if id == over else 1.0) + r.intersection(hd).get_area() * .2
					elif r.intersects(bd): cost += 120.0
				var tx: float = q.x + clamp(me.get_center().x - q.x, 30.0, max(30.0, sz.x - 30.0))
				var lane := Rect2(tx - 8, q.y + sz.y, 16, max(0.0, me.position.y - q.y - sz.y)) if up else Rect2(tx - 8, me.end.y, 16, max(0.0, q.y - me.end.y))
				for id in acts:
					if id != over and lane.size.y > 4 and lane.intersects(_body(acts[id])): cost += 500.0
				if cost < bs: bs = cost; best = q
	node.position = _snap(best)
	_aim(node, over)

func _tick_lines() -> void:
	var v := vs()
	var area := Rect2(Vector2(6, v.y * .065), Vector2(v.x - 12, v.y * .87))
	# 떠 있는 말풍선은 말하는 사람을 따라간다(걷거나 화면이 움직여도 혼자 남지 않게). 화면 밖으로 나가면 사라짐
	for s in shown:
		if not s.placed or not s.has("anc") or not is_instance_valid(s.node) or not (s.node as Control).visible: continue
		var nd: Control = s.node
		if not acts.has(String(s.over)): nd.modulate.a = move_toward(nd.modulate.a, 0.0, .12); continue
		var bc: Vector2 = _body(acts[s.over]).get_center(); var mv: Vector2 = bc - (s.anc as Vector2)
		if mv.length() < .5: continue
		if bc.x < -20 or bc.x > v.x + 20: nd.modulate.a = move_toward(nd.modulate.a, 0.0, .12); continue
		var want: Vector2 = (s.base as Vector2) + mv
		nd.position = Vector2(clamp(want.x, area.position.x, max(area.position.x, area.end.x - nd.size.x)), clamp(want.y, area.position.y, max(area.position.y, area.end.y - nd.size.y)))
		nd.position = _snap(nd.position); _aim(nd, String(s.over))
	for s in shown:       # 효과음 글씨는 소리처럼 잠깐만
		if String(s.kind) == "x" and s.placed and not s.has("off_x") and t_cut > float(s.at) + 1.7 and is_instance_valid(s.node):
			s.off_x = true; var xn: Control = s.node; var tx0 := create_tween(); tx0.tween_property(xn, "modulate:a", 0.0, .35); tx0.tween_callback(func(): xn.visible = false)
	for s in shown:
		var node: Control = s.node
		if not is_instance_valid(node) or s.placed or t_cut < float(s.at): continue
		s.placed = true
		if s.get("voice") != null:
			if voice_pl == null: voice_pl = AudioStreamPlayer.new(); add_child(voice_pl)
			voice_pl.stream = s.voice; voice_pl.volume_db = linear_to_db(clampf(snd.sfx_vol / .9, .0001, 1.0)) if snd != null else 0.0      # 효과음 크기 설정을 따름
			voice_pl.play(); if snd != null: snd.duck(true)
		if SFX.has(String(s.text)): _snd(String(SFX[String(s.text)]))
		for o in shown:        # 같은 인물의 앞 말, 두 줄 이상 지난 말은 치움(화면에 많아야 두 개)
			if o == s or not o.placed or not is_instance_valid(o.node): continue
			if (String(s.over) != "" and String(o.over) == String(s.over)) or String(o.kind) == "m" or bool(o.cap) or bool(s.cap) or (String(o.kind) == "n" and String(s.kind) == "n") or int(s.i) - int(o.i) >= 2:
				var on: Control = o.node
				if on.visible: var tw0 := create_tween(); tw0.tween_property(on, "modulate:a", 0.0, .15); tw0.tween_callback(func(): on.visible = false)
		var pos: Vector2
		var blocks: Array = []           # 떠 있는 글·그림 팝업(겹치면 안 됨)
		for o in shown:
			if o == s: break
			if not o.placed or not is_instance_valid(o.node) or not (o.node as Control).visible or int(s.i) - int(o.i) >= 2: continue
			if (String(s.over) != "" and String(o.over) == String(s.over)) or String(o.kind) == "m" or bool(o.cap) or bool(s.cap) or (String(o.kind) == "n" and String(s.kind) == "n"): continue
			blocks.append(Rect2((o.node as Control).position, (o.node as Control).size).grow(6))
		for pp in pops.get_children():
			if pp is Control and not (pp is Label) and not pp.has_meta("gone"): blocks.append(Rect2(pp.position, pp.size).grow(12))
		if node.has_meta("fixed"):
			pos = node.get_meta("fixed")
			for r in blocks:
				if Rect2(pos, node.size).intersects(r): pos.y = r.end.y + 4
			pos.x = clamp(pos.x, area.position.x, max(area.position.x, area.end.x - node.size.x))
			node.position = _snap(pos)
		elif acts.has(String(s.over)):
			_place_bubble(node, String(s.over), blocks, area)
			var me := _body(acts[s.over]); var tx: float = node.position.x + clamp(me.get_center().x - node.position.x, 30.0, max(30.0, node.size.x - 30.0))
			var y1: float = node.position.y + node.size.y; var y2: float = me.position.y
			if y2 > y1 + 10:
				var lane := Rect2(tx - 14, y1 + 2, 28, y2 - y1); var crossed := false
				for o in shown:
					if o == s: break
					if not o.placed or not is_instance_valid(o.node) or not (o.node as Control).visible: continue
					if lane.intersects(Rect2((o.node as Control).position, (o.node as Control).size)):
						crossed = true; blocks.erase(Rect2((o.node as Control).position, (o.node as Control).size).grow(6))
						var on: Control = o.node; var tw1 := create_tween(); tw1.tween_property(on, "modulate:a", 0.0, .15); tw1.tween_callback(func(): on.visible = false)
				if crossed: _place_bubble(node, String(s.over), blocks, area)
			# 새 말풍선이 앞 말풍선의 꼬리를 덮으면 앞 말풍선을 치움(누구 말인지 헷갈리지 않게)
			for o in shown:
				if o == s: break
				if not o.placed or not is_instance_valid(o.node) or not (o.node as Control).visible or not acts.has(String(o.over)): continue
				var ob := _body(acts[o.over]); var oc: Control = o.node
				var ol := Rect2(ob.get_center().x - 10, oc.position.y + oc.size.y, 20, max(0.0, ob.position.y - oc.position.y - oc.size.y))
				if ol.size.y > 4 and ol.intersects(Rect2(node.position, node.size)):
					var tw2 := create_tween(); tw2.tween_property(oc, "modulate:a", 0.0, .15); tw2.tween_callback(func(): oc.visible = false)
		else: node.position = Vector2(v.x * .3, v.y * .2)
		if acts.has(String(s.over)) and not node.has_meta("fixed"): s.anc = _body(acts[s.over]).get_center(); s.base = node.position
		node.pivot_offset = Vector2(node.size.x / 2, node.size.y)
		if String(s.kind) == "m":          # 독백은 튀어나오지 않고 스르르 떠오름
			create_tween().tween_property(node, "modulate:a", 1.0, .7).set_delay(.15); continue
		var tw := create_tween(); tw.set_parallel(true)
		tw.tween_property(node, "modulate:a", 1.0, .18)
		node.scale = Vector2(1.4, 1.4) if not node.has_node("art") else Vector2(.9, .9)
		tw.tween_property(node, "scale", Vector2.ONE, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ================= 그림 =================
func _tex(id: String) -> Texture2D:
	var p := "res://art/%s.png" % id
	return load(p) if ResourceLoader.exists(p) else null

func _art(id: String) -> Texture2D:
	for ext in [".png", ".jpg", ".webp"]:
		var p := "res://art/cut/%s%s" % [id, ext]
		if ResourceLoader.exists(p): return load(p)
	return null

# 그림 자체: 채도 낮춤 + 푸른 회색 + 조금 어둡게(밤)
func _grade_mat(sat := .38, tint := Vector3(.62, .68, .84)) -> ShaderMaterial:
	if _grade_sh == null:
		_grade_sh = Shader.new()
		_grade_sh.code = """
shader_type canvas_item;
uniform float sat = 0.3;
uniform vec3 tint = vec3(0.58, 0.64, 0.78);
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(.299, .587, .114));
	COLOR = vec4(mix(vec3(l), c.rgb, sat) * tint, c.a * COLOR.a);
}
"""
	var m := ShaderMaterial.new(); m.shader = _grade_sh
	m.set_shader_parameter("sat", sat); m.set_shader_parameter("tint", tint)
	return m

# 멀어지며 흐려지는 인물(색은 어두운 장면과 같게)
static var _blur_sh: Shader
func _blur_mat() -> ShaderMaterial:
	if _blur_sh == null:
		_blur_sh = Shader.new()
		_blur_sh.code = """
shader_type canvas_item;
uniform float blur = 0.0;
uniform float dark = 0.0;
uniform float fade = 1.0;
void fragment(){
	vec4 s = vec4(0.0); float w = 0.0;
	for(int y = -2; y <= 2; y++) for(int x = -2; x <= 2; x++){
		float g = exp(-float(x * x + y * y) * .35);
		vec4 c = texture(TEXTURE, UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE * blur * .5);
		s += vec4(c.rgb * c.a, c.a) * g; w += g;
	}
	vec3 c = s.rgb / max(s.a, .001); float l = dot(c, vec3(.299, .587, .114));
	COLOR = vec4(mix(vec3(l), c, .38) * vec3(.62, .68, .84) * mix(vec3(1.0), vec3(.85, .92, 1.15), dark), s.a / w * fade);
}
"""
	var m := ShaderMaterial.new(); m.shader = _blur_sh; m.set_shader_parameter("blur", 0.0); return m
func _grade_mat_soft() -> ShaderMaterial: return _grade_mat(.45, Vector3(.8, .84, .92))

# 화면 위 막: 흐르는 안개 + 비 + 가장자리 어둡게(밝은 장면은 가장자리만 살짝)
static func _fog_shader() -> Shader:
	if _fog_sh: return _fog_sh
	_fog_sh = Shader.new()
	_fog_sh.code = """
shader_type canvas_item;
// 화면 전체 연출: 밑에 그려진 맵·인물을 읽어서 색을 바꿈
//  mode 1 = 밝은 회상: 따뜻하게 바랜 색, 살짝 뽀얀 빛, 가장자리는 흐릿하게 번지며 크림빛으로 어두워짐, 옛 필름 같은 잔 알갱이
//  mode 2 = 어두운 장면: 색이 빠지고 차갑게 가라앉음, 대비는 무겁게, 가장자리부터 조여 오는 어둠, 흐르는 안개
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform float mode = 1.0;
uniform float fog = 0.0;
uniform float rain = 0.0;
uniform float vig = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float v = 0.0; float a = .5; for(int i=0;i<4;i++){ v += a*n(p); p *= 2.0; a *= .5; } return v; }
vec3 blur(vec2 uv, float r){
	vec3 b = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		b += texture(scr, uv + vec2(cos(a), sin(a)) * r).rgb;
		b += texture(scr, uv + vec2(cos(a + .39), sin(a + .39)) * r * .5).rgb;
	}
	return b / 16.0;
}
void fragment(){
	vec2 uv = SCREEN_UV;
	vec3 c = texture(scr, uv).rgb;
	float r = length((uv - vec2(.5, .48)) * vec2(1.0, .82));
	float lum = dot(c, vec3(.299, .587, .114));
	float grain = h(uv * 900.0 + fract(TIME * 7.0)) - .5;
	if (mode > .5 && mode < 1.5) {
		float e = smoothstep(.30, .78, r);
		c = mix(c, blur(uv, .010 * e + .002), e * .9);
		lum = dot(c, vec3(.299, .587, .114));
		c = mix(c, vec3(lum) * vec3(1.10, .99, .82), .30);          // 바랜 세피아
		c = c * .96 + vec3(.06, .045, .02);                          // 뽀얗게 들뜬 빛
		c += smoothstep(.55, 1.0, lum) * vec3(.06, .05, .03);         // 밝은 곳 살짝 번짐
		c = mix(c, vec3(.42, .33, .24), e * .55);                     // 가장자리: 흐릿한 갈색 어둠
		c += grain * .035;
	} else if (mode > 1.5) {
		float e = smoothstep(.22, .80, r);
		c = mix(c, blur(uv, .006 * e), e * .7);
		lum = dot(c, vec3(.299, .587, .114));
		c = mix(vec3(lum), c, .32) * vec3(.74, .82, .90);             // 색이 빠지고 차갑게
		c = clamp((c - .45) * 1.18 + .38, 0.0, 1.0);                  // 무거운 대비
		c = mix(c, c * 1.45 + vec3(.035, .045, .06), rain);
		float br = .5 + .5 * sin(TIME * 1.3);
		c *= 1.0 - e * (.72 + br * .06);                              // 조여 오는 어둠(천천히 숨 쉬듯)
		float t = TIME * .04;
		float f = fbm(uv * vec2(3.0, 2.0) + vec2(t, t * .3)) * .7 + fbm(uv * 6.0 - vec2(t * 1.7, 0.0)) * .3;
		c = mix(c, vec3(.55, .6, .66), clamp(f * fog * (.4 + e * .7), 0.0, .5));
		c += grain * .045;
	} else {
		c *= 1.0 - smoothstep(.45, .95, r) * vig;
	}
	COLOR = vec4(c, 1.0);
}
"""
	return _fog_sh

# 테스트용: 지금 화면의 글이 화면 밖으로 나가거나 보이는 말풍선끼리 겹치는지
func audit(tag: String) -> void:
	var vr := Rect2(Vector2.ZERO, vs()).grow(1)
	var on: Array = []
	for s in shown:
		var n: Control = s.node
		if not is_instance_valid(n) or not s.placed or not n.visible or n.modulate.a < .5: continue
		var r: Rect2 = n.get_global_rect()
		if not vr.encloses(r): print("OVERFLOW ", tag, " | 화면 밖: ", _txt_of(n), " ", r)
		for o in on:
			var ir: Rect2 = r.intersection(o.get_global_rect())
			if ir.size.x > 12 and ir.size.y > 12: print("OVERFLOW ", tag, " | 겹침: ", _txt_of(n), " ↔ ", _txt_of(o))
		on.append(n)
		for id in acts:
			var bd := _body(acts[id]); var hd := Rect2(bd.position, Vector2(bd.size.x, bd.size.y * .6))
			var iv: Rect2 = r.intersection(hd)
			if iv.get_area() > hd.get_area() * .3: print("OVERLAP ", tag, " | 말풍선이 얼굴 가림: ", _txt_of(n), " ↔ ", id)
		if acts.has(String(s.over)) and not vr.has_point(_body(acts[s.over]).get_center()): print("OVERLAP ", tag, " | 말하는 사람이 화면 밖: ", _txt_of(n))
	# 그림 팝업과 글이 겹치는지
	for pp in pops.get_children():
		if not (pp is Control) or pp is Label or pp.modulate.a < .5: continue
		var pr: Rect2 = (pp as Control).get_global_rect()
		if not vr.encloses(pr): print("OVERFLOW ", tag, " | 팝업 화면 밖 ", pr)
		for o in on:
			var ir: Rect2 = pr.intersection(o.get_global_rect())
			if ir.size.x > 12 and ir.size.y > 12: print("OVERFLOW ", tag, " | 팝업↔글 겹침: ", _txt_of(o))
	# 인물끼리 겹쳐 서 있는지, 인물이 소품 속에 박혀 있는지(발 위치 기준)
	var ids: Array = acts.keys()
	for i in ids.size():
		var pa: Vector2 = (acts[ids[i]].n as Node2D).position
		for j in range(i + 1, ids.size()):
			var pb: Vector2 = (acts[ids[j]].n as Node2D).position
			if abs(pa.x - pb.x) < T * .45 and abs(pa.y - pb.y) < T * .3: print("OVERLAP ", tag, " | 인물 겹침: ", ids[i], " ↔ ", ids[j])
		for sp in ysort.get_children():
			if not (sp is Sprite2D): continue
			var tex: Texture2D = (sp as Sprite2D).texture
			var sc: float = (sp as Sprite2D).scale.x
			var hw: float = tex.get_width() * sc * .32
			var q: Vector2 = (sp as Sprite2D).position
			if abs(pa.x - q.x) < hw and pa.y < q.y + T * .15 and pa.y > q.y - T * .55: print("OVERLAP ", tag, " | 인물이 소품에 박힘: ", ids[i], " ↔ ", tex.resource_path.get_file())
func _txt_of(n: Node) -> String:
	for l in n.find_children("*", "Label", true, false): return (l as Label).text.substr(0, 20)
	return "?"
