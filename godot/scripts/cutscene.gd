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
#  줄: ["n", 글] 내레이션 · ["t", 글] 속마음(lead 인물 위) · ["x", 글] 효과음 · ["c", 글] 군중(crowd 인물들 위) · ["s", 인물id, 글] 대사
#  fx: shake · thunder · light · white
const NAMES := {shadow = "???", granny = "할머니", envoy = "왕실 사자", serena = "세레나", leonard = "레너드", maid = "로라", captain = "기사단장", father = "아버지", martha = "마사",
	girl = "", lady_a = "귀부인", lady_b = "귀부인", knight = "기사", villager = "마을 사람", noble = "귀족"}
const SHEET := {shadow = "shadow", granny = "granny", envoy = "envoy", g1 = "lady_a", g2 = "noble", g3 = "lady_b", g4 = "noble", g5 = "maid", g6 = "lady_a", v3 = "villager", v4 = "villager_b", serena = "serena", leonard = "leonard", maid = "maid", lady_a = "lady_a", lady_b = "lady_b", noble = "noble", noble2 = "noble",
	father = "father", martha = "martha", captain = "kn_captain", knight = "kn_spear", knight2 = "kn_halberd", knight3 = "kn_torch",
	villager = "villager", villager2 = "villager_b", girl = "px8:hero_girl"}

const T := 96.0            # 타일 한 칸(월드 단위)
const S := 2.0             # 픽셀 인물 한 점 = 월드 2 (화면 720p에서 2배, 1080p에서 3배로 딱 맞음)
const VIEW_H := 520.0      # 화면 세로에 보이는 월드 높이(약 5.4칸) — 인물이 크게, 빈 바닥이 덜 보이게

# 소품 크기(그림 칸 256×512 기준 배율)
const PSC := {sp_c01_0 = .48, sp_c01_1 = .9, sp_c01_2 = .9, sp_c01_3 = .55, sp_c02_0 = 1.0, sp_c02_1 = .87, sp_c02_2 = .62, sp_c02_3 = .62,
	sp_c03_0 = .84, sp_c03_1 = .5, sp_c03_2 = .67, sp_c03_3 = .87, sp_c04_0 = .75, sp_c04_1 = .65, sp_c04_2 = .62, sp_c04_3 = .86,
	sp_c05_0 = 1.35, sp_c05_1 = 1.1, sp_c05_2 = 1.65, sp_c05_3 = .7, sp_c06_0 = .87, sp_c06_1 = 1.45, sp_c06_2 = .75, sp_c06_3 = .68,
	sp_c07_0 = .58, sp_c07_1 = .77, sp_c07_2 = .84, bld_rowen_gate = .78, dec_c02_rug = .45}

# 맵: w·h 칸, floor 바닥 타일, wall(+top) 위쪽 두 줄 벽, road 길 띠, void 벼랑 아래, props [[그림, x, y, 이름?, 벽?, 뒤집기?]]
const MAPS := {
	ballroom = {w = 18, h = 8, floor = "tile_s_c01_floor_a", wall = "tile_s_c01_wall_front", top = "tile_s_c01_wall_top",
		props = [["sp_c01_2", 1.4, 2.3], ["sp_c01_0", 3.6, 2.25], ["sp_c01_2", 6.2, 2.3], ["sp_c01_1", 9.0, 2.75], ["sp_c01_2", 11.8, 2.3],
			["sp_c01_0", 14.4, 2.25], ["sp_c01_2", 16.6, 2.3], ["sp_c01_3", .9, 7.6], ["sp_c01_3", 17.1, 7.6]],
		add = [["prop_banner_a", 5.0, 1.95, 1.5, "w"], ["prop_banner_b", 8.0, 1.95, 1.5, "w"], ["prop_banner_b", 10.0, 1.95, 1.5, "w"],
			["prop_banner_a", 13.0, 1.95, 1.5, "w"], ["prop_candle_stand", 7.4, 2.7, 1.3], ["prop_candle_stand", 10.6, 2.7, 1.3], ["prop_meet_chair", 2.6, 2.75, 1.0],
			["prop_meet_chair", 15.4, 2.75, 1.0, "f"], ["prop_dining_table", 2.6, 6.6, 1.0], ["prop_dining_table", 15.4, 6.6, 1.0], ["prop_candle_stand", 4.4, 7.6, 1.2],
			["prop_candle_stand", 13.6, 7.6, 1.2], ["dec_f02_0", 7.0, 6.4, 1.0, "d"], ["dec_f02_0", 12.0, 7.2, 1.0, "d"], ["dec_f02_0", 4.6, 5.0, .9, "d"]]},
	parlor = {w = 18, h = 8, floor = "tile_s_c01_floor_a", wall = "tile_s_c02_wall_front", top = "tile_s_c02_wall_top",
		props = [["dec_c02_rug", 9.0, 5.6, "", true], ["sp_c02_3", 3.2, 2.2], ["sp_c02_0", 9.0, 2.25], ["sp_c01_3", 14.8, 2.3],
			["sp_c02_1", 6.0, 4.4], ["sp_c02_2", 12.2, 4.3]],
		add = [["prop_dorm_bed", 15.2, 3.7, 1.3], ["prop_dorm_nightstand", 17.1, 3.0, .8], ["prop_lib_bookcase", 5.4, 2.45, 2.0], ["prop_candle_stand", 7.4, 2.6, 1.3],
			["prop_candle_stand", 10.6, 2.6, 1.3], ["prop_dorm_wardrobe", 1.2, 2.45, 2.1], ["prop_meet_chair", 13.4, 4.6, 1.0], ["prop_dorm_trunk", 16.6, 6.8, .8],
			["prop_jar_b", 1.4, 7.0, .8], ["prop_lib_books", 3.6, 6.9, .5], ["prop_banner_b", 12.2, 1.95, 1.4, "w"]]},
	gate = {w = 20, h = 10, floor = "tile_s_c03_ground", sky = 3.2,
		props = [["sp_c03_0", 1.0, 4.0], ["sp_c03_0", 3.0, 4.0], ["sp_c03_0", 5.0, 4.0], ["bld_rowen_gate", 10.0, 4.3], ["sp_c03_0", 15.0, 4.0],
			["sp_c03_0", 17.0, 4.0], ["sp_c03_0", 19.0, 4.0], ["sp_c03_2", 6.4, 4.4, "flag"], ["sp_c03_2", 13.6, 4.4, "flag2"],
			["sp_c03_1", 7.6, 4.9], ["sp_c03_1", 12.4, 4.9], ["sp_c03_3", 2.4, 9.6], ["sp_c03_3", 17.6, 9.6]],
		add = [["nat_bush_a", 4.0, 4.7, .9], ["nat_bush_b", 16.0, 4.7, .9], ["nat_bush_c", 18.6, 4.8, .7], ["bld_cart", 2.8, 7.8, 1.6], ["prop_barrel_a", 1.2, 6.0, .9],
			["prop_barrel_b", 1.9, 6.4, .7], ["prop_crate_b", 18.6, 5.2, 1.2], ["prop_crate_a", 17.8, 5.4, .7], ["nat_grass_a", 5.4, 9.0, .5], ["nat_grass_b", 15.0, 9.2, .5],
			["nat_flower_c", 8.4, 9.6, .45], ["nat_grass_c", 11.6, 9.7, .45], ["dec_f02_7", 11.0, 8.7, 1.0, "d"], ["dec_f10_4", 6.0, 8.6, 1.4, "d"], ["dec_f01_0", 14.2, 5.6, .9, "d"]]},
	corridor = {w = 20, h = 7, floor = "tile_s_c04_floor_a", wall = "tile_s_c04_wall_front", top = "tile_s_c04_wall_top",
		props = [["sp_c04_0", 1.6, 2.05, "door_l"], ["sp_c04_1", 5.4, 2.6], ["sp_c04_2", 9.6, 2.5], ["sp_c04_3", 13.2, 2.45], ["sp_c04_0", 18.4, 2.05, "door_r"],
			["sp_c04_1", 15.8, 6.8]],
		add = [["prop_torch_wall", 4.0, 1.85, 1.0, "w"], ["prop_torch_wall", 11.4, 1.85, 1.0, "w"], ["prop_torch_wall", 16.2, 1.85, 1.0, "w"],
			["prop_barrel_a", 7.2, 2.65, .9], ["prop_barrel_c", 7.9, 2.9, .6], ["prop_crate_b", 11.6, 2.7, 1.1], ["prop_jar_a", 14.6, 2.75, .7],
			["prop_sack_b", 3.4, 6.7, .7], ["prop_crate_a", 6.2, 6.7, .7], ["prop_barrel_b", 12.6, 6.8, .8], ["prop_jar_b", 9.0, 6.8, .7],
			["dec_f06_6", 9.6, 6.0, 1.2, "d"], ["dec_f11_7", 14.6, 5.9, 1.0, "d"]]},
	mud = {w = 32, h = 9, floor = "tile_s_c05_ground", road = ["tile_s_c05_path", 4.2, 8.8],
		props = [["sp_c05_2", 4.0, 3.9], ["sp_c05_1", 7.4, 4.0], ["sp_c05_0", 10.5, 3.6], ["sp_c05_3", 13.0, 4.0], ["sp_c05_1", 16.0, 4.0],
			["sp_c05_2", 20.0, 3.9], ["sp_c05_1", 23.4, 4.0], ["sp_c05_0", 27.0, 3.6], ["sp_c06_0", 2.0, 8.7], ["sp_c06_0", 12.0, 8.7],
			["sp_c05_0", 18.0, 8.9], ["sp_c06_0", 25.0, 8.7], ["sp_c05_2", 30.0, 3.9]],
		add = [["nat_bush_a", 1.2, 3.9, .9], ["nat_bush_c", 14.6, 4.0, .8], ["prop_barrel_a", 6.2, 4.0, .8], ["prop_crate_a", 22.5, 4.1, .7], ["prop_sack_a", 9.2, 4.0, .6],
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
	garden = {w = 20, h = 10, floor = "tile_s_c06_ground", sky = 2.4,
		props = [["sp_c03_0", 1.0, 3.0], ["sp_c03_0", 3.0, 3.0], ["sp_c03_0", 5.0, 3.0], ["bld_rowen_gate", 10.0, 3.3], ["sp_c03_0", 15.0, 3.0], ["sp_c03_0", 17.0, 3.0],
			["sp_c03_0", 19.0, 3.0], ["sp_c03_3", 4.0, 4.6], ["sp_c03_3", 16.0, 4.6], ["sp_c03_3", 3.6, 9.6], ["sp_c03_3", 16.4, 9.6]],
		add = [["bld_fountain", 10.6, 6.2, 2.0], ["nat_oak_a", 1.4, 5.8, 3.0], ["nat_oak_b", 18.6, 5.8, 3.0], ["bld_bench", 6.6, 9.0, .9], ["bld_bench", 14.4, 9.0, .9, "f"],
			["nat_bush_a", 6.0, 4.3, .8], ["nat_bush_b", 14.2, 4.3, .8], ["nat_flower_a", 5.0, 5.6, .45], ["nat_flower_c", 15.4, 5.7, .45], ["nat_flower_b", 12.6, 8.9, .45],
			["nat_flower_a", 2.6, 7.4, .45], ["nat_flower_c", 17.8, 7.6, .45], ["nat_bush_c", 8.6, 9.5, .6], ["dec_f02_0", 9.0, 7.9, 1.0, "d"], ["dec_f02_4", 13.6, 6.0, 1.2, "d"],
			["dec_f02_0", 4.6, 8.2, .9, "d"]],
		grow = ["nat_flower_b", 7.6, 6.3, .5]},
	market = {w = 20, h = 9, floor = "tile_s_c05_ground", road = ["tile_s_c05_path", 4.4, 8.0],
		props = [["sp_c05_2", 2.8, 4.0], ["sp_c05_2", 17.4, 4.0], ["sp_c05_3", 12.0, 4.2]],
		add = [["bld_stall", 7.2, 4.2, 2.3], ["bld_stall", 14.4, 4.2, 2.3, "f"], ["prop_barrel_a", 5.2, 4.3, .8], ["prop_crate_a", 9.6, 4.3, .7], ["prop_sack_a", 10.2, 4.4, .55],
			["bld_well", 15.6, 8.8, 1.2], ["bld_cart", 4.0, 8.9, 1.5], ["nat_grass_a", 1.0, 8.7, .5], ["nat_grass_b", 19.2, 8.6, .5], ["nat_flower_b", 11.0, 8.8, .4],
			["dec_f07_2", 12.0, 6.4, 1.0, "d"], ["dec_f04_5", 6.0, 6.8, 1.4, "d"], ["dec_f08_3", 15.0, 5.6, 1.0, "d"]]},
	study = {w = 18, h = 7, floor = "tile_s_c04_floor_a", wall = "tile_s_c02_wall_front", top = "tile_s_c02_wall_top",
		props = [["sp_c04_0", 1.6, 2.05, "door_l"], ["sp_c07_2", 9.0, 3.45], ["sp_c02_3", 15.6, 2.25]],
		add = [["prop_lib_bookcase", 4.6, 2.45, 2.0], ["prop_lib_bookcase", 6.6, 2.45, 2.0], ["prop_lib_bookcase", 11.6, 2.45, 2.0], ["prop_lib_bookcase", 13.6, 2.45, 2.0],
			["prop_candle_stand", 7.8, 3.2, 1.2], ["prop_candle_stand", 10.4, 3.2, 1.2], ["dec_c02_rug", 9.0, 5.2, 2.6, "d"], ["prop_dorm_trunk", 16.4, 6.4, .8],
			["prop_lib_books", 3.4, 6.5, .5], ["prop_banner_b", 9.0, 1.95, 1.3, "w"]]},
	balcony = {w = 18, h = 7, floor = "tile_s_c01_floor_a", sky = 2.6,
		props = [["sp_c03_0", 1.0, 2.9], ["sp_c03_0", 3.0, 2.9], ["sp_c03_0", 5.0, 2.9], ["sp_c03_0", 7.0, 2.9], ["sp_c03_0", 9.0, 2.9], ["sp_c03_0", 11.0, 2.9],
			["sp_c03_0", 13.0, 2.9], ["sp_c03_0", 15.0, 2.9], ["sp_c03_0", 17.0, 2.9], ["sp_c01_3", 3.4, 3.6], ["sp_c01_3", 14.6, 3.6]],
		add = [["prop_candle_stand", 6.0, 3.4, 1.2], ["prop_candle_stand", 12.0, 3.4, 1.2], ["nat_bush_a", 1.2, 6.6, .8], ["nat_bush_b", 16.8, 6.6, .8], ["dec_f02_0", 9.4, 5.4, .9, "d"]]},
	attic = {w = 18, h = 7, floor = "tile_s_c04_floor_a", wall = "tile_s_c04_wall_front", top = "tile_s_c04_wall_top",
		props = [["sp_c07_1", 9.0, 1.75, "", true], ["sp_c07_0", 3.6, 2.35], ["sp_c07_2", 13.6, 2.7], ["sp_c04_3", 6.4, 2.45],
			["dec_c02_rug", 9.0, 5.0, "", true], ["sp_c04_1", 1.4, 6.8], ["sp_c04_2", 16.4, 6.6]],
		add = [["prop_dorm_bed", 16.2, 3.6, 1.3], ["prop_dorm_trunk", 17.0, 5.8, .8], ["prop_lib_books", 11.2, 6.5, .6], ["prop_candle_stand", 11.6, 2.6, 1.2],
			["prop_jar_a", 2.0, 2.75, .7], ["prop_crate_a", 4.9, 6.7, .7], ["prop_cobweb_l", .7, 2.0, 1.0, "w"], ["prop_cobweb_r", 17.3, 2.0, 1.0, "w"],
			["dec_f09_0", 6.6, 5.6, .8, "d"]]},
}

const PROLOGUE := [
	# ───── 기: 빛나던 날들 ─────
	# 로웬 저택 정원, 봄 아침
	{map = "garden", cam = [10.0, 6.0], put = [["serena", 21.5, 7.4, "west"], ["martha", 22.7, 7.6, "west"]],
		cmds = [[0.2, "move", "serena", 8.0, 7.2, "walk"], [0.6, "move", "martha", 9.3, 7.4, "walk"]],
		lines = [["n", "로웬 백작가의 외동딸, 세레나 로웬."], ["n", "그해 봄까지, 내 세상은 꽃처럼 환했다."]]},
	{line_at = 2.0, cmds = [[0.0, "move", "serena", 7.6, 7.0, "walk"], [0.6, "face", "serena", "north"], [0.7, "anim", "serena", "cast", "hold"], [1.0, "spark", "serena", "#ffd6ef"], [1.2, "grow"], [1.6, "anim", "martha", "gasp", "hold"], [3.0, "anim", "serena", "idle"], [3.0, "face", "serena", "east"]],
		lines = [["t", "…또 피었네."], ["s", "martha", "아, 아가씨! 또…! 누가 보면 어쩌시려고요."], ["s", "serena", "쉿, 마사. 우리 둘만의 비밀이야."]]},
	{put = [["father", 21.0, 7.0, "west"]], line_at = 2.6, cmds = [[0.0, "move", "father", 9.0, 7.0, "walk"], [0.0, "anim", "martha", "idle"], [1.6, "face", "serena", "east"], [3.4, "anim", "father", "give", "hold"], [3.8, "pop", "serena", "p_brooch", 2.4]],
		lines = [["s", "father", "세레나, 생일 축하한다."], ["s", "father", "네 어머니가 꼭 너에게 주라고 했던 브로치란다."], ["s", "serena", "어머니의…. 평생 소중히 할게요, 아버지."]]},
	{put = [["leonard", 21.0, 6.0, "west"]], line_at = 2.8, cmds = [[0.0, "move", "father", 11.4, 8.4, "walk"], [0.3, "move", "leonard", 9.0, 6.4, "walk"], [2.6, "face", "father", "west"],
		[0.0, "anim", "father", "idle"], [1.8, "face", "serena", "east"], [2.6, "anim", "leonard", "kneel", "hold"], [6.0, "emote", "martha", "♪"]],
		lines = [["s", "leonard", "세레나 영애. 이번 황궁 무도회, 제 팔을 잡아 주시겠습니까?"], ["s", "serena", "…기꺼이요, 레너드 경."]]},
	# ───── 승: 금이 가다 ─────
	# 마을 장터, 낮
	{map = "market", cam = [10.0, 5.6], crowd = ["v3", "v4"], put = [["serena", 21.0, 6.2, "west"], ["martha", 22.2, 6.5, "west"], ["granny", -1.0, 6.6, "east"],
		["v3", 5.6, 5.3, "south"], ["v4", 16.0, 5.4, "south"]],
		cmds = [[0.0, "move", "serena", 11.4, 6.2, "walk"], [0.4, "move", "martha", 12.6, 6.5, "walk"], [0.0, "move", "granny", 8.8, 6.6, "walk"], [3.6, "anim", "granny", "fall", "hold"], [4.0, "emote", "serena", "!"]],
		line_at = 4.0, lines = [["s", "granny", "아이고, 내 손…!"]]},
	{crowd = ["v3", "v4"], cmds = [[0.0, "move", "serena", 9.6, 6.6, "run"], [0.5, "face", "serena", "west"], [1.3, "anim", "serena", "cast", "hold"], [1.6, "spark", "serena", "#fff1a8"], [3.0, "anim", "serena", "idle"], [3.2, "emote", "v3", "!"], [3.2, "emote", "v4", "!"]],
		line_at = .6, lines = [["s", "serena", "괜찮으세요? 잠깐만요…"], ["s", "granny", "…어? 하나도 안 아프네?"], ["c", "방금… 손이 빛나지 않았어?"], ["c", "로웬가 아가씨가…?"]]},
	{lead = "serena", put = [["shadow", 4.6, 4.6, "east"]], cmds = [[0.4, "emote", "shadow", "…"], [2.2, "face", "serena", "west"], [2.6, "move", "shadow", -1.5, 4.6, "walk"], [5.0, "rm", "shadow"]],
		line_at = 3.0, lines = [["t", "…방금, 누가 보고 있었던 것 같은데."]]},
	# 아버지 서재, 그날 밤
	{map = "study", dark = true, cam = [8.0, 4.0], put = [["father", 9.0, 2.8, "south"], ["envoy", 9.0, 5.0, "north"], ["serena", 2.4, 3.3, "east"]],
		lines = [["s", "envoy", "백작, 요즘 마녀 사냥이 거셉니다. 따님 소문이… 왕실까지 들어갔소."], ["s", "father", "내 딸은 그런 아이가 아니오!"], ["s", "envoy", "몸조심하시오. 이건… 경고요."]]},
	{lead = "serena", cmds = [[0.2, "emote", "serena", "!"]], lines = [["t", "…마녀 사냥? 나 때문에…?"]]},
	# 같은 밤, 정원 뒤편
	{map = "garden", dark = true, cam = [15.0, 6.6], put = [["maid", 14.0, 7.6, "east"], ["shadow", 21.0, 7.4, "west"]],
		cmds = [[0.0, "move", "shadow", 15.4, 7.4, "walk"], [2.4, "anim", "shadow", "give", "hold"], [2.8, "emote", "maid", "!"], [5.0, "anim", "maid", "tremble", "hold"]],
		line_at = 2.6, lines = [["s", "shadow", "왕녀 전하의 브로치다. 그 방 화장대 서랍에. …알겠지?"], ["s", "maid", "네, 네… 아가씨, 죄송해요…"]]},
	{cmds = [[0.0, "anim", "shadow", "idle"], [0.4, "move", "shadow", 21.5, 7.0, "walk"], [3.0, "rm", "shadow"]], lines = [["x", "짤랑"]]},
	# 황궁 무도회 — 행복의 정점
	{map = "ballroom", cam = [9.0, 4.0],
		put = [["lady_a", 5.0, 4.1, "east"], ["lady_b", 5.9, 5.1, "east"], ["noble", 13.0, 3.6, "south"], ["noble2", 14.1, 3.9, "west"],
			["g1", 2.0, 4.6, "east"], ["g2", 2.9, 4.9, "west"], ["g3", 15.8, 4.6, "west"], ["g4", 16.6, 5.5, "west"], ["g5", 12.6, 2.95, "south"], ["g6", 11.0, 7.3, "north"], ["serena", 19.5, 5.2, "west"], ["leonard", 20.3, 5.0, "west"]],
		cmds = [[0.2, "move", "serena", 9.6, 5.2, "walk"], [0.2, "move", "leonard", 10.6, 5.0, "walk"]],
		lines = [["n", "황궁 무도회. 그날 밤, 나는 세상에서 가장 행복한 아가씨였다."]]},
	{crowd = ["lady_a", "lady_b", "lady_a"], cmds = [[0.0, "face", "lady_a", "south"], [0.0, "face", "lady_b", "north"], [3.0, "face", "lady_a", "east"], [3.2, "face", "lady_b", "east"]],
		lines = [["c", "장터에서 손이 빛났다던데요?"], ["c", "로웬가 근처에선 겨울에도 꽃이 핀대요."], ["c", "요즘 마녀 사냥이 한창인데…"]]},
	{lead = "serena", cmds = [[0.2, "face", "serena", "east"], [2.4, "move", "leonard", 22.0, 4.0, "walk"], [5.6, "rm", "leonard"]],
		lines = [["t", "…괜찮아. 레너드가 곁에 있으니까."], ["s", "leonard", "잠시 바람 좀 쐬고 오겠소."]]},
	# 발코니 — 밀담
	{map = "balcony", dark = true, cam = [9.0, 4.0], put = [["leonard", 7.6, 4.6, "east"], ["shadow", 10.4, 4.4, "west"]],
		lines = [["s", "shadow", "로웬가가 무너지면, 약속대로 영지 절반은 경의 것이오."], ["s", "leonard", "마녀의 약혼자로 끝날 순 없지."], ["s", "shadow", "…그럼, 오늘 밤."]]},
	# ───── 전: 무너지다 ─────
	{map = "ballroom", dark = true, cam = [9.0, 4.0], put = [["lady_a", 5.0, 4.1, "east"], ["lady_b", 5.9, 5.1, "east"], ["noble", 13.0, 3.6, "south"], ["noble2", 14.1, 3.9, "west"],
			["g1", 2.0, 4.6, "east"], ["g2", 2.9, 4.9, "west"], ["g3", 15.8, 4.6, "west"], ["g4", 16.6, 5.5, "west"], ["g5", 12.6, 2.95, "south"], ["g6", 11.0, 7.3, "north"], ["serena", 9.6, 5.2, "east"], ["leonard", 19.5, 5.2, "west"]],
		cmds = [[0.0, "move", "leonard", 11.6, 5.2, "walk"], [2.6, "pop", "leonard", "p_teacup", 1.6], [2.7, "fx", "shake"], [2.8, "emote", "serena", "!"]],
		line_at = 3.0, lines = [["x", "쨍그랑"]]},
	{cmds = [[0.0, "anim", "leonard", "scorn", "hold"], [5.6, "anim", "leonard", "cold", "hold"]],
		lines = [["s", "leonard", "세레나 영애, 이 약혼은 없던 일로 하지."], ["s", "serena", "…레너드? 갑자기 왜…"], ["s", "leonard", "마녀랑 혼인할 생각은 없거든."]]},
	{put = [["maid", -1.0, 6.2, "east"]], cmds = [[0.0, "move", "maid", 7.6, 5.6, "walk"], [1.6, "anim", "maid", "shout", "hold"], [1.6, "face", "serena", "west"]],
		line_at = 1.8, lines = [["s", "maid", "왕녀 전하의 브로치가… 아가씨 화장대 서랍에서 나왔어요!"], ["s", "serena", "로라…? 네가 왜…"]]},
	{crowd = ["lady_a"], cmds = [[0.0, "face", "maid", "south"], [0.1, "anim", "maid", "tremble", "hold"], [0.6, "pop", "serena", "p_brooch", 2.2], [4.4, "face", "lady_a", "east"]],
		lines = [["s", "serena", "이건 어머니가 주신 거예요! 왕녀 전하 것이 아니에요!"], ["c", "어머, 훔친 것도 모자라 거짓말까지."]]},
	{put = [["father", 19.5, 5.6, "west"]], cmds = [[0.0, "move", "father", 8.5, 5.6, "run"], [2.6, "face", "father", "west"], [2.6, "anim", "father", "block", "hold"]],
		line_at = 2.6, lines = [["s", "father", "내 딸에게서 물러서시오!"]]},
	{map = "parlor", dark = true, cam = [9.0, 4.4], lead = "serena", put = [["serena", 9.0, 5.4, "north"]],
		cmds = [[0.2, "move", "serena", 9.0, 3.6, "walk"], [1.4, "anim", "serena", "cry", "hold"]], line_at = 2.0, lines = [["t", "울면 지는 거야. 내일도 웃어야 해."]]},
	# 3장. 잡으러 오다 — 성문
	{map = "gate", dark = true, cam = [10.0, 5.7], put = [["father", 7.4, 6.8, "east"], ["serena", 6.2, 7.3, "east"], ["captain", 23.0, 7.0, "west"], ["knight", 24.0, 6.0, "west"],
		["knight2", 24.4, 8.0, "west"], ["knight3", 25.6, 6.4, "west"]],
		cmds = [[0.0, "fx", "shake"], [0.2, "move", "captain", 12.4, 7.0, "run"], [0.4, "move", "knight", 13.6, 6.0, "run"], [0.5, "move", "knight2", 13.8, 8.0, "run"],
			[0.7, "move", "knight3", 15.0, 6.6, "run"], [1.0, "emote", "serena", "!"], [1.0, "emote", "father", "!"]], lines = [["x", "쾅! 쾅!"]]},
	{lines = [["s", "captain", "왕명이다. 로웬가는 마녀를 품은 죄로 작위와 재산을 몰수한다!"]]},
	{line_at = 3.6, cmds = [[0.0, "move", "knight2", 8.4, 7.4, "walk"], [0.9, "anim", "father", "struggle", "loop"], [1.0, "face", "father", "west"],
		[1.0, "move", "father", 12.0, 8.3, "walk", true], [1.0, "move", "knight2", 13.2, 8.3, "walk"], [1.0, "face", "serena", "east"], [3.3, "anim", "father", "idle"], [3.3, "face", "father", "west"]],
		lines = [["s", "father", "세레나! 그 브로치를 절대 놓지 마라!"]]},
	{cmds = [[0.2, "topple", "flag"]], lines = [["x", "촤악—"]]},
	{put = [["shadow", 21.0, 5.4, "west"]], cmds = [[0.0, "move", "shadow", 16.2, 5.6, "walk"], [2.4, "emote", "shadow", "…"], [4.0, "face", "shadow", "east"], [4.4, "move", "shadow", 21.5, 5.4, "walk"], [6.4, "rm", "shadow"]],
		lines = []},
	# 4장. 뒷문 — 하인 복도
	{map = "corridor", dark = true, cam = [10.0, 4.0], put = [["serena", 9.0, 4.4, "east"], ["martha", 20.5, 4.4, "west"]],
		cmds = [[0.0, "move", "martha", 10.4, 4.4, "run"]], lines = [["s", "martha", "아가씨, 이쪽으로요!"]]},
	{cmds = [[0.2, "pop", "martha", "p_grip", 1.0]],
		lines = [["s", "martha", "이게 로웬가의 전부예요. 언젠가… 누군가는 알아줄 거예요."], ["s", "serena", "뭘…? 마사, 뭘 알아준다는 거야?"]]},
	{cam = "serena", cmds = [[0.2, "move", "martha", 11.6, 4.4, "walk", true], [0.9, "move", "serena", 1.6, 3.0, "run"], [2.9, "rm", "serena"]], lines = [["s", "martha", "가세요! 돌아보지 말고!"]]},
	{cam = "knight", put = [["knight", 20.5, 4.0, "west"], ["knight2", 21.4, 4.9, "west"]],
		cmds = [[0.0, "fx", "shake"], [0.0, "move", "knight", 15.0, 4.0, "run"], [0.2, "move", "knight2", 15.6, 4.9, "run"], [0.6, "face", "martha", "east"], [0.8, "anim", "martha", "block", "hold"]],
		lines = [["x", "쾅!"], ["s", "knight", "저기다! 로웬의 딸이 뒷문으로 빠졌다!"], ["s", "martha", "못 지나가요!"]]},
	# 5장. 진흙 길(비)
	{map = "mud", dark = true, rain = true, cam = ["serena", 2.0], put = [["serena", 30.0, 6.0, "west"]],
		cmds = [[0.0, "move", "serena", 22.0, 6.0, "run"]], lines = [["x", "철벅 철벅"], ["n", "어제까지 비단 구두를 신던 발이었다."]]},
	{lead = "serena", cam = ["serena", 4.0], put = [["captain", 29.5, 5.4, "west"]], cmds = [[0.0, "move", "serena", 13.0, 6.2, "run"],
		[0.0, "troop", ["kn_rider", "kn_spear", "kn_torch", "kn_banner", "kn_spear"], 6.8, 30.5, 18.5], [0.0, "move", "captain", 17.6, 5.4, "run"]],
		lines = [["x", "두두두두—"], ["s", "captain", "놓치지 마라! 마녀를 잡아라!"], ["t", "더… 더 빨리…!"]]},
	{cam = ["serena", 3.0], put = [["knight", 24.0, 5.0, "west"]], cmds = [[0.0, "move", "serena", 8.0, 6.0, "run"], [0.0, "move", "captain", 13.4, 5.4, "run"], [0.2, "move", "knight", 14.6, 4.8, "run"]],
		lines = [["s", "knight", "마을 쪽으로 몰아라!"]]},
	{crowd = ["villager", "villager2", "v3"], cam = ["serena", 0.0], put = [["villager", 2.4, 5.0, "south"], ["villager2", 4.4, 4.4, "south"], ["v3", 1.0, 6.6, "east"], ["v4", 6.8, 4.3, "south"]],
		cmds = [[0.0, "move", "villager", 4.0, 5.6, "walk"], [0.0, "move", "villager2", 5.2, 6.6, "walk"], [0.6, "emote", "serena", "!"], [0.6, "face", "serena", "west"],
			[1.6, "face", "villager", "east"], [1.6, "face", "villager2", "east"]],
		lines = [["c", "마녀다!"], ["c", "로웬의 마녀를 태워라!"]]},
	{cmds = [[0.0, "anim", "villager2", "throw", "hold"], [0.6, "anim", "serena", "hit", "hold"], [0.7, "fx", "shake"]],
		lines = [["s", "serena", "난 마녀가 아니야! 난 아무것도… 아무것도 안 했어!"]]},
	# 6장. 벼랑(비·번개)
	{map = "cliff", dark = true, rain = true, cam = [6.0, 4.4], put = [["serena", 21.0, 4.6, "west"]],
		cmds = [[0.0, "fx", "thunder"], [0.0, "move", "serena", 4.4, 4.6, "run"], [3.4, "face", "serena", "east"]], lines = [["x", "콰르릉!"]]},
	{put = [["captain", 22.0, 4.6, "west"], ["knight", 22.6, 3.4, "west"], ["knight3", 23.0, 5.8, "west"]],
		cmds = [[0.0, "move", "captain", 9.0, 4.6, "run"], [0.2, "move", "knight", 9.8, 3.4, "run"], [0.3, "move", "knight3", 10.0, 5.8, "run"],
			[2.6, "move", "serena", 3.9, 4.6, "walk", true]],
		lines = [["s", "captain", "끝이다, 마녀. 네 약혼자가 직접 증언했다."], ["s", "serena", "레너드가…? 로라도… 그리고…"], ["s", "serena", "누가… 누가 좀…"]]},
	{cmds = [[0.2, "pop", "serena", "p_grip", 2.6]], lines = []},
	{cmds = [[0.2, "pop", "serena", "p_mouth", 2.4]], lines = [["s", "serena", "살려 줘."]]},
	{cmds = [[0.0, "anim", "serena", "burst", "hold"], [0.9, "fx", "light"], [1.0, "pop", "serena", "p_burst", 1.8]], lines = [["x", "번쩍——!"]]},
	{cmds = [[0.0, "anim", "serena", "idle"], [0.0, "face", "serena", "south"], [1.4, "move", "knight", 12.0, 3.4, "walk", true], [1.4, "move", "knight3", 12.4, 5.8, "walk", true],
		[1.6, "move", "captain", 11.0, 4.6, "walk", true]],
		lines = [["s", "serena", "…이게, 뭐야? 내가… 이걸…?"], ["s", "knight", "보, 봐라! 진짜 마녀다!"]]},
	{cmds = [[0.0, "fx", "shake"], [0.2, "anim", "serena", "fall", "hold"], [0.8, "pop", "serena", "p_fall", 2.0], [1.4, "fx", "white"]], lines = [["x", "우르르——"]]},
	# 7장. 눈을 뜨다(색이 돌아옴) — 다락방
	{map = "attic", mood = "now", cam = "girl", put = [["girl", 9.0, 4.6, "south", "lie"]], lines = [["x", "째깍… 째깍…"]]},
	{cmds = [[0.0, "anim", "girl", "die", "rev"], [1.1, "emote", "girl", "!"]], lines = [["s", "girl", "하아…! 살아… 있어?"]]},
	{cmds = [[0.0, "move", "girl", 3.8, 3.3, "walk"], [1.6, "face", "girl", "north"], [1.8, "pop", "girl", "p_mirror", 2.4]], lines = [["s", "girl", "이 얼굴… 누구야?"]]},
	{cmds = [[0.0, "face", "girl", "south"], [0.3, "pop", "girl", "p_brooch", 2.2]], lines = [["s", "girl", "이건… 왜 여기에…"]]},
	{cmds = [[0.0, "move", "girl", 9.0, 3.1, "walk"], [1.6, "face", "girl", "north"], [1.8, "pop", "girl", "p_window", 2.6]], lines = [["s", "girl", "…마법? 저게 전부… 마법이야?"]]},
	{lead = "girl", cmds = [[0.0, "move", "girl", 12.4, 3.6, "walk"], [1.0, "face", "girl", "east"]],
		lines = [["n", "책상 위 학생증 — 「아르카나 마법학원 신입생」"], ["t", "마녀라고 불태우던 세상이… 마법을 가르친다고?"]]},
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
var shake_t := 0.0
var rain: CPUParticles2D
var splash: CPUParticles2D
var rain_dim: ColorRect

# 비: 기울어진 가는 빗줄기(굵기·길이·밝기 제각각) + 땅에 튀는 작은 물방울 고리 + 화면 살짝 어둡게
func _make_rain() -> void:
	var v := vs()
	rain_dim = ColorRect.new(); rain_dim.color = Color(.05, .07, .12, .22); rain_dim.size = v; rain_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; rain_dim.visible = false; add_child(rain_dim)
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
	cuts = list; font = f; done_cb = on_done
	set_anchors_preset(Control.PRESET_FULL_RECT); size = vs(); mouse_filter = Control.MOUSE_FILTER_STOP
	var bgc := ColorRect.new(); bgc.color = Color("#08070c"); bgc.size = vs(); bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bgc)
	view = Control.new(); view.size = vs(); view.clip_contents = true; view.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(view)
	_make_rain()
	fog = ColorRect.new(); fog.size = vs(); fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := ShaderMaterial.new(); fm.shader = _fog_shader(); fog.material = fm; add_child(fog)
	for top in [true, false]:       # 위아래 검은 띠(영화처럼)
		var bar := ColorRect.new(); bar.color = Color("#08070c"); bar.size = Vector2(vs().x, vs().y * .06); bar.position = Vector2(0, 0 if top else vs().y * .94)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bar)
	pops = Control.new(); pops.size = vs(); pops.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(pops)
	txt = Control.new(); txt.size = vs(); txt.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(txt)
	flash = ColorRect.new(); flash.color = Color(1, 1, 1, 0); flash.size = vs(); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(flash)
	hint = Label.new(); hint.text = "누르면 다음 · 길게 누르면 건너뛰기"; hint.add_theme_font_override("font", f); hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, .45)); hint.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(hint)
	skip_bar = ProgressBar.new(); skip_bar.show_percentage = false; skip_bar.max_value = 1.0; skip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fg := StyleBoxFlat.new(); fg.bg_color = Color("#f3e6c8"); var bgs := StyleBoxFlat.new(); bgs.bg_color = Color(1, 1, 1, .12)
	skip_bar.add_theme_stylebox_override("fill", fg); skip_bar.add_theme_stylebox_override("background", bgs); skip_bar.visible = false; add_child(skip_bar)
	_next()

func vs() -> Vector2: return get_viewport_rect().size
func k() -> float: return clamp(vs().y / 620.0, .85, 1.8)      # 글자 크기 배율(화면 높이 기준)
func zoom() -> float: return vs().y / VIEW_H

func _process(dt: float) -> void:
	var v := vs()
	hint.position = Vector2(v.x - hint.get_minimum_size().x - 18, v.y - 30)
	hint.visible = idx < 2
	skip_bar.size = Vector2(160, 5); skip_bar.position = Vector2(v.x - 178, v.y - 38)
	if pressing:
		hold += dt; skip_bar.visible = hold > .15; skip_bar.value = hold / HOLD_SKIP
		if hold >= HOLD_SKIP: _finish(); return
	t_cut += dt
	while pend.size() > 0 and t_cut >= float(pend[0][0]): _cmd(pend.pop_front(), false)
	for id in acts.keys(): _tick_actor(acts[id], dt)
	_camera(dt)
	_tick_lines()
	if t_cut >= dur: _next()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventScreenTouch:
		if e.pressed: pressing = true; hold = 0.0
		else:
			if pressing and hold < .35: _next()
			pressing = false; hold = 0.0; skip_bar.visible = false
		accept_event()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventKey:
		if e.is_action_pressed("ui_accept"): _next(); get_viewport().set_input_as_handled()
		elif e.is_action_pressed("ui_cancel"): pressing = true; hold = 0.0; get_viewport().set_input_as_handled()
		elif e.is_action_released("ui_cancel"): pressing = false; skip_bar.visible = false

func _finish() -> void:
	set_process(false)
	var cb := done_cb; done_cb = Callable()
	queue_free()
	if cb.is_valid(): cb.call()

func _next() -> void:
	# 이전 비트에서 못 끝낸 명령은 결과만 바로 적용(이동은 도착 자리로)
	for c in pend: _cmd(c, true)
	pend = []
	for id in acts.keys(): _snap_actor(acts[id])
	idx += 1
	if idx >= cuts.size(): _finish(); return
	var c: Dictionary = cuts[idx]
	t_cut = 0.0
	if c.has("map") and (String(c.map) != cur_map or bool(c.get("dark", false)) != cur_dark): _build_map(String(c.map), bool(c.get("dark", false)))
	var fm := fog.material as ShaderMaterial
	if c.has("map"): cur_mood = String(c.get("mood", "dark" if cur_dark else "memory"))
	fm.set_shader_parameter("mode", {"memory": 1.0, "dark": 2.0}.get(cur_mood, 0.0))
	fm.set_shader_parameter("fog", .28 if cur_dark else 0.0)
	fm.set_shader_parameter("rain", 0.0)
	var raining: bool = c.get("rain", false)
	rain.emitting = raining; splash.emitting = raining; rain_dim.visible = raining
	fm.set_shader_parameter("vig", .0 if cur_mood != "now" else .15)
	if c.has("cam"):
		cam_lead = 0.0
		if c.cam is String: cam_follow = c.cam
		elif c.cam[0] is String: cam_follow = c.cam[0]; cam_lead = float(c.cam[1])
		else: cam_follow = ""; cam = Vector2(c.cam[0], c.cam[1]) * T
	for id in c.get("rm", []): _remove(String(id))
	for p in c.get("put", []): _put(p)
	pend = c.get("cmds", []).duplicate()
	pend.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var cmd_end := 0.0
	for m in pend: cmd_end = max(cmd_end, float(m[0]) + _cmd_len(m))
	var t_read: float = float(c.get("line_at", .4))
	for l in c.get("lines", []): t_read += _read_time(l)
	dur = max(2.4, max(t_read + .3, cmd_end + .7))
	_fx(String(c.get("fx", "")))
	_lines(c)
	if idx == 0 or c.has("map"): _camera(10.0)

# 한 줄을 읽는 데 걸리는 시간(말 속도 기준). 효과음은 짧게, 대사는 글자 수만큼
func _read_time(l: Array) -> float:
	var n: int = String(l[-1]).length()
	match String(l[0]):
		"x": return .9
		"c": return 1.0 + n * .06
		"n": return 1.3 + n * .08
	return 1.1 + n * .085

func _cmd_len(m: Array) -> float:
	match String(m[1]):
		"move":
			var a: Dictionary = acts.get(String(m[2]), {})
			var from: Vector2 = a.n.position if a.has("n") else Vector2.ZERO
			for p in cuts[idx].get("put", []):
				if String(p[0]) == String(m[2]): from = Vector2(p[1], p[2]) * T
			return from.distance_to(Vector2(m[3], m[4]) * T) / _speed(String(m[5]))
		"pop": return float(m[4])
		"anim": return 1.1
	return 0.0

func _speed(how: String) -> float: return T * (4.6 if how == "run" else 2.2)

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
	if M.has("wall"):
		_tile(world, String(M.top), Rect2(0, 0, map_sz.x, T), T / 512.0)
		_tile(world, String(M.wall), Rect2(0, T, map_sz.x, T), 2.0 * T / 512.0)
		y0 = 2.0 * T
	_tile(world, String(M.floor), Rect2(0, y0, map_sz.x, map_sz.y - y0), T * 2.0 / 512.0)
	if M.has("sky"):
		var sky := ColorRect.new(); sky.color = Color("#1a2030") if dark else Color("#a9cdea"); sky.size = Vector2(map_sz.x, float(M.sky) * T); world.add_child(sky)
		if dark: sky.material = _gmat
	if M.has("road"):
		var r: Array = M.road
		var rs := _tile(world, String(r[0]), Rect2(0, 0, float(r[2] - r[1]) * T, map_sz.x), T * 2.0 / 512.0)
		rs.rotation = -PI / 2; rs.position = Vector2(0, float(r[2]) * T)        # 세로 바퀴 자국 → 가로 길
	if M.has("drop"):
		var vw: float = float(M.drop) * T
		var dk := ColorRect.new(); dk.color = Color("#05060a"); dk.size = Vector2(vw, map_sz.y); world.add_child(dk)
		var ed := _tile(world, "tile_s_c06_edge", Rect2(0, 0, map_sz.y, T * 1.2), T * 1.2 / 256.0)
		ed.rotation = PI / 2; ed.position = Vector2(vw + T * .5, 0)        # 바위 면이 풀밭 쪽, 어둠이 바깥쪽
	var deco := Node2D.new(); world.add_child(deco)
	ysort = Node2D.new(); ysort.y_sort_enabled = true; world.add_child(ysort)
	for p in M.get("props", []):
		var tex := _tex(String(p[0]))
		if tex == null: continue
		var sp := Sprite2D.new(); sp.texture = tex; sp.centered = false
		var sc: float = PSC.get(String(p[0]), .6)
		var base: float = 494.0 if tex.get_height() == 512 and tex.get_width() == 256 else 494.0
		if String(p[0]) == "dec_c02_rug": base = 256.0
		sp.offset = Vector2(-tex.get_width() / 2.0, -base); sp.scale = Vector2(sc, sc)
		sp.position = Vector2(p[1], p[2]) * T
		if p.size() > 5 and p[5]: sp.flip_h = true
		if dark: sp.material = _gmat
		if p.size() > 4 and p[4]: deco.add_child(sp)
		else: ysort.add_child(sp)
		if p.size() > 3 and String(p[3]) != "": props[String(p[3])] = sp
	# 꾸밈 소품: [그림, x, y, 크기(칸), 표시] — 크기는 세운 물건이면 높이, 바닥 장식(d)이면 너비.
	#  표시 d = 바닥에 깔기(가운데 기준), w = 벽에 걸기(아래 기준, 인물 뒤), f = 좌우 뒤집기
	for p in M.get("add", []):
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
		shake_t -= dt; off = Vector2(randf_range(-9, 9), randf_range(-6, 6))
	world.position = vs() / 2 - cur * z + off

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
		acts[id] = a
		n.modulate.a = 0.0; create_tween().tween_property(n, "modulate:a", 1.0, .3)
	(a.n as Node2D).position = Vector2(p[1], p[2]) * T
	a.dest = (a.n as Node2D).position
	if p.size() > 3: a.dir = String(p[3])
	a.anim = "idle"; a.mode = "loop"; a.t = 0.0
	if p.size() > 4 and String(p[4]) == "lie":         # 누워 있음 = 쓰러지기 마지막 장면에 멈춤
		a.anim = "die"; a.mode = "hold"; a.t = 99.0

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
	var sh: Dictionary = a.sh
	var anims: Dictionary = sh.anims
	var nm: String = a.anim if anims.has(a.anim) else ("walk" if a.anim == "run" and anims.has("walk") else "idle")
	var A: Dictionary = anims[nm]
	var dirs: Array = sh.dirs
	var d: int = max(0, dirs.find(a.dir))
	var n: int = int(A.n[d])
	var fps: float = 12.0 if nm == "run" else (9.0 if nm == "walk" else (6.0 if nm == "idle" else 8.0))
	var f: int = int(float(a.t) * fps)
	var kf: int
	match String(a.mode):
		"hold": kf = mini(n - 1, f)
		"rev": kf = maxi(0, n - 1 - f)
		_: kf = f % n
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
			if String(a.anim) != "struggle": _set_anim(a, String(m[5]), "loop")
			var tw := create_tween(); tw.tween_property(n, "position", to, n.position.distance_to(to) / _speed(String(m[5])))
			tw.tween_callback(func():
				if String(a.anim) in ["walk", "run"]: _set_anim(a, "idle", "loop"))
			a.tw = tw
		"face":
			if not a.is_empty(): a.dir = String(m[3])
		"anim":
			if a.is_empty() or instant: return
			_set_anim(a, String(m[3]), String(m[4]) if m.size() > 4 else "loop")
		"rm": _remove(id)
		"pop":
			if not instant and not a.is_empty(): _popup(a, String(m[3]), float(m[4]))
		"emote":
			if not instant and not a.is_empty(): _emote(a, String(m[3]))
		"fx":
			if not instant: _fx(String(m[2]))
		"topple":
			var sp: Sprite2D = props.get(id)
			if sp == null: return
			if instant: sp.rotation = deg_to_rad(-80); sp.modulate.a = .5; return
			var tw := create_tween(); tw.tween_property(sp, "rotation", deg_to_rad(-80), .7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(sp, "modulate:a", .5, .4)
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
				var spd: float = _speed("run") * (1.25 if String(sid) in ["kn_rider", "kn_captain"] else 1.0)
				var tw := create_tween(); tw.tween_interval(i * .15)
				tw.tween_property(t2.n, "position", to, (t2.n as Node2D).position.distance_to(to) / spd)
				tw.tween_callback(func(): _set_anim(t2, "idle", "loop"))
				t2.tw = tw
				i += 1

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
	var fr := Panel.new(); var fs := StyleBoxFlat.new(); fs.bg_color = Color("#fff8ea"); fs.border_color = Color("#3d2414"); fs.set_border_width_all(5)
	fs.set_corner_radius_all(18); fs.shadow_color = Color(0, 0, 0, .5); fs.shadow_size = 12
	fr.add_theme_stylebox_override("panel", fs); fr.size = box.size + Vector2(16, 16); fr.position = Vector2(-8, -8); fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fr)
	var tail := Polygon2D.new(); tail.color = Color("#fffaf0")
	box.add_child(tail)
	var clip := Control.new(); clip.clip_contents = true; clip.size = box.size; clip.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(clip)
	var im := TextureRect.new(); im.texture = tex; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	im.size = box.size; im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cur_dark: im.material = _grade_mat_soft()
	clip.add_child(im)
	var gold := Panel.new(); gold.mouse_filter = Control.MOUSE_FILTER_IGNORE; gold.size = box.size - Vector2(10, 10); gold.position = Vector2(5, 5)
	var gs := StyleBoxFlat.new(); gs.draw_center = false; gs.border_color = Color("#d9b56a"); gs.set_border_width_all(2); gs.set_corner_radius_all(10)
	gold.add_theme_stylebox_override("panel", gs); box.add_child(gold)
	var hd := _head(a) + Vector2(0, float(a.sh.hgt) * S * zoom() * .35)
	# 자리 후보: 머리 오른쪽 위 → 왼쪽 위 → 오른쪽 아래 → 왼쪽 아래. 떠 있는 말풍선과 안 겹치는 첫 자리
	var texts: Array = []
	for t in shown:
		if t.placed and is_instance_valid(t.node) and (t.node as Control).visible: texts.append(Rect2((t.node as Control).position, (t.node as Control).size).grow(8))
	var first_right: bool = hd.x < v.x * .5
	var pos := Vector2.ZERO; var right := first_right
	for cand in [[first_right, -.8], [not first_right, -.8], [first_right, -.25], [not first_right, -.25], [first_right, -1.3]]:
		right = cand[0]
		pos = Vector2(hd.x + 46 if right else hd.x - 46 - w, hd.y + h * float(cand[1]))
		pos.x = clamp(pos.x, 16, v.x - w - 16); pos.y = clamp(pos.y, v.y * .07, v.y - h - 20)
		var me := Rect2(pos, Vector2(w, h)).grow(8); var ok := true
		for r in texts:
			if me.intersects(r): ok = false; break
		if ok: break
	box.position = pos
	var near: float = 18.0 if right else w - 18.0
	var tip := hd - pos
	tail.polygon = PackedVector2Array([Vector2(near, h * .62), Vector2(near, h * .86), tip.lerp(Vector2(near, h * .74), .25)])
	box.pivot_offset = Vector2(near, h * .74)
	box.scale = Vector2(.2, .2); box.modulate.a = 0.0
	pops.add_child(box)
	var tw := create_tween(); tw.set_parallel(true)
	tw.tween_property(box, "scale", Vector2.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "modulate:a", 1.0, .15)
	tw.chain().tween_interval(life)
	tw.chain().tween_property(box, "modulate:a", 0.0, .3)
	tw.chain().tween_callback(box.queue_free)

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
func _fx(kd: String) -> void:
	match kd:
		"shake": shake_t = .35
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

func _lines(c: Dictionary) -> void:
	for ch in txt.get_children(): ch.queue_free()
	shown = []
	var v := vs()
	var n := 0; var crowd := 0
	var crowd_ids: Array = c.get("crowd", [])
	var lead: String = String(c.get("lead", "serena" if acts.has("serena") else "girl"))
	var at: float = float(c.get("line_at", .4))
	for l in c.get("lines", []):
		var kind: String = l[0]; var t: String = l[-1]
		var who := ""; var over := ""; var nm := ""
		match kind:
			"t": over = lead
			"c":
				if crowd_ids.size() > 0: over = String(crowd_ids[crowd % crowd_ids.size()]); who = over
				crowd += 1
			"s":
				who = l[1]; over = who
				nm = String(NAMES.get(who.rstrip("0123456789"), who))
		var node := _bubble(kind, t, nm, who)
		node.modulate.a = 0.0; txt.add_child(node); _fit(node)
		match kind:
			"n": node.set_meta("fixed", Vector2((v.x - node.size.x) / 2.0, v.y * .075))
			"x": node.set_meta("fixed", Vector2(v.x * .56, v.y * .14)); node.rotation = deg_to_rad(-6)
			"c":
				node.rotation = deg_to_rad([-2.5, 2.0, -1.5][crowd % 3])
				if over == "": node.set_meta("fixed", Vector2([.06, .5, .2][crowd % 3] * v.x, [.12, .2, .3][crowd % 3] * v.y))
		if over == "": for nn in ["tail", "dots"]:
			if node.has_node(nn): node.get_node(nn).visible = false
		shown.append({node = node, at = at, who = who, over = over, placed = false, off = Vector2.ZERO, i = n})
		at += _read_time(l)
		n += 1

func _sb(bg: Color, bc: Color, bw: int, rad: int, ml: int, mt: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new(); st.bg_color = bg; st.set_corner_radius_all(rad); st.corner_detail = 10
	if bw > 0: st.border_color = bc; st.set_border_width_all(bw)
	st.content_margin_left = ml; st.content_margin_right = ml; st.content_margin_top = mt; st.content_margin_bottom = mt + 2
	return st

func _lbl(t: String, fs: int, col: Color, wrap: bool) -> Label:
	var l := Label.new(); l.text = t; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", int(fs * k())); l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(min(340.0 * k(), max(70.0, t.length() * fs * k() * .62)), 0)
	return l

func _bubble(kind: String, t: String, nm: String, who: String) -> Control:
	var h := Control.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bub := PanelContainer.new(); bub.name = "bub"; bub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label
	match kind:
		"n":
			var st := _sb(Color(.04, .03, .06, .74), Color("#c9a45c"), 0, 3, 28, 10)
			st.border_color = Color("#c9a45c"); st.border_width_top = 2; st.border_width_bottom = 2
			bub.add_theme_stylebox_override("panel", st)
			l = _lbl(t, 18, Color("#f3e6c8"), true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		"t":
			var st := _sb(Color(.985, .965, 1.0, .92), Color("#7a6aa0"), 2, 40, 22, 10)
			st.shadow_color = Color(0, 0, 0, .25); st.shadow_size = 4; st.shadow_offset = Vector2(1, 3)
			bub.add_theme_stylebox_override("panel", st)
			l = _lbl(t, 18, Color("#4a3a70"), true)
			var dots := Node2D.new(); dots.name = "dots"
			for d in [[0.0, 2.0, 7.0], [-5.0, 15.0, 5.0], [-9.0, 25.0, 3.5]]:
				var c := Panel.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var cs := _sb(Color(.985, .965, 1.0, .95), Color("#7a6aa0"), 2, 20, 0, 0)
				c.add_theme_stylebox_override("panel", cs); c.size = Vector2(d[2], d[2]) * 2 * k() / 1.2; c.position = Vector2(d[0], d[1]) * k() - c.size / 2
				dots.add_child(c)
			h.add_child(dots)
		"x":
			bub.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			l = _lbl(t, 44, Color("#fff1c9"), false)
			l.add_theme_color_override("font_outline_color", Color("#1a0c06")); l.add_theme_constant_override("outline_size", 12)
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .5)); l.add_theme_constant_override("shadow_offset_y", 4)
		"c":
			var st := _sb(Color("#f3eee4"), Color("#6e6050"), 2, 14, 14, 7)
			st.shadow_color = Color(0, 0, 0, .25); st.shadow_size = 3; st.shadow_offset = Vector2(1, 2)
			bub.add_theme_stylebox_override("panel", st)
			l = _lbl(t, 15, Color("#3a2a1a"), true)
			h.add_child(_tail(Color("#f3eee4"), Color("#6e6050"), .75))
		_:
			var st := _sb(PAPER, INK, 3, 18, 18, 10)
			st.shadow_color = Color(0, 0, 0, .35); st.shadow_size = 5; st.shadow_offset = Vector2(2, 4)
			bub.add_theme_stylebox_override("panel", st)
			l = _lbl(t, 19, Color("#3a2210"), true)
			h.add_child(_tail(PAPER, INK, 1.0))
	bub.add_child(l)
	h.add_child(bub)
	if nm != "":
		var tab := PanelContainer.new(); tab.name = "tab"; tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ts := _sb(Color(String(NAME_COL.get(who.rstrip("0123456789"), "#6b4a2a"))), INK, 2, 9, 10, 1)
		tab.add_theme_stylebox_override("panel", ts)
		var tl := _lbl(nm, 15, Color("#fff8ea"), false)
		tl.add_theme_color_override("font_outline_color", Color(0, 0, 0, .35)); tl.add_theme_constant_override("outline_size", 3)
		tab.add_child(tl); h.add_child(tab)
	# 꼬리·점은 풍선 아래에 오지만 이어지는 부분을 덮도록 풍선 뒤에 다시 그림
	for nn in ["tail", "dots"]:
		if h.has_node(nn): h.move_child(h.get_node(nn), h.get_child_count() - 1)
	return h

# 꼬리: 테두리 색 큰 삼각형 위에 종이 색 작은 삼각형(풍선 테두리 아랫줄을 덮어 이어 보이게)
func _tail(fill: Color, line: Color, sc: float) -> Node2D:
	var n := Node2D.new(); n.name = "tail"
	var o := Polygon2D.new(); o.color = line
	o.polygon = PackedVector2Array([Vector2(-13, -3), Vector2(13, -3), Vector2(3, 19)])
	var f := Polygon2D.new(); f.color = fill
	f.polygon = PackedVector2Array([Vector2(-9.5, -6), Vector2(9.5, -6), Vector2(2.6, 13.5)])
	n.add_child(o); n.add_child(f); n.scale = Vector2.ONE * sc * k() / 1.2
	return n

# 풍선 크기 맞추기: 이름표는 왼쪽 위 테두리에 걸치게
func _fit(h: Control) -> void:
	var bub: Control = h.get_node("bub"); bub.reset_size()
	var off := 0.0
	if h.has_node("tab"):
		var tab: Control = h.get_node("tab"); tab.reset_size()
		off = tab.size.y * .55
		tab.position = Vector2(14, 0)
	bub.position = Vector2(0, off)
	h.size = Vector2(max(bub.size.x, (h.get_node("tab").size.x + 28) if h.has_node("tab") else 0.0), bub.size.y + off)
	if h.has_node("tab") and h.get_node("tab").size.x + 28 > bub.size.x:
		bub.custom_minimum_size.x = h.get_node("tab").size.x + 28; bub.reset_size(); h.size.x = bub.size.x
	for nn in ["tail", "dots"]:
		if h.has_node(nn): (h.get_node(nn) as Node2D).position = Vector2(h.size.x * .5, h.size.y - 1)

func _tick_lines() -> void:
	var v := vs()
	var area := Rect2(Vector2(6, v.y * .065), Vector2(v.x - 12, v.y * .87))
	for s in shown:
		var node: Control = s.node
		if not is_instance_valid(node) or s.placed or t_cut < float(s.at): continue
		s.placed = true
		for o in shown:        # 같은 인물의 앞 말, 두 줄 이상 지난 말은 치움(화면에 많아야 두 개)
			if o == s or not o.placed or not is_instance_valid(o.node): continue
			if (String(s.who) != "" and String(o.who) == String(s.who)) or int(s.i) - int(o.i) >= 2:
				var on: Control = o.node
				if on.visible: var tw0 := create_tween(); tw0.tween_property(on, "modulate:a", 0.0, .15); tw0.tween_callback(func(): on.visible = false)
		var pos: Vector2
		if node.has_meta("fixed"): pos = node.get_meta("fixed")
		elif acts.has(String(s.over)):
			var hd := _head(acts[s.over])
			pos = Vector2(hd.x - node.size.x / 2, hd.y - node.size.y - 26 * k())
		else: pos = Vector2(v.x * .3, v.y * .2)
		pos.x = clamp(pos.x, area.position.x, max(area.position.x, area.end.x - node.size.x))
		pos.y = clamp(pos.y, area.position.y, max(area.position.y, area.end.y - node.size.y))
		# 떠 있는 글·그림 팝업과 겹치면 위로(자리가 없으면 아래로) 비킴
		for it in 8:
			var me := Rect2(pos, node.size); var hit := false
			var rs: Array = []
			for o in shown:
				if o == s: break
				if not o.placed or not is_instance_valid(o.node) or not (o.node as Control).visible or int(s.i) - int(o.i) >= 2: continue
				if String(s.who) != "" and String(o.who) == String(s.who): continue
				rs.append(Rect2((o.node as Control).position, (o.node as Control).size).grow(8))
			for pp in pops.get_children():
				if pp is Control and not (pp is Label) and pp.modulate.a > .05: rs.append(Rect2(pp.position, pp.size).grow(10))
			for r in rs:
				if me.intersects(r):
					hit = true
					if r.position.y - node.size.y - 2 >= area.position.y: pos.y = r.position.y - node.size.y - 2
					elif r.end.y + node.size.y + 2 <= area.end.y: pos.y = r.end.y + 2
					else: pos.x = clamp(r.end.x + 2, area.position.x, max(area.position.x, area.end.x - node.size.x))
					break
			if not hit: break
		node.position = pos
		node.pivot_offset = Vector2(node.size.x / 2, node.size.y)
		if acts.has(String(s.over)):
			var hx: float = _head(acts[s.over]).x - pos.x
			for nn in ["tail", "dots"]:
				if node.has_node(nn): (node.get_node(nn) as Node2D).position.x = clamp(hx, 26.0, node.size.x - 26.0)
		var tw := create_tween(); tw.set_parallel(true)
		tw.tween_property(node, "modulate:a", 1.0, .18)
		node.scale = Vector2(1.4, 1.4) if node.get_node("bub").get_theme_stylebox("panel") is StyleBoxEmpty else Vector2(.9, .9)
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
