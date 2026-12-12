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
const NAMES := {serena = "세레나", leonard = "레너드", maid = "하녀", captain = "기사단장", father = "아버지", martha = "마사",
	girl = "", lady_a = "귀부인", lady_b = "귀부인", knight = "기사", villager = "마을 사람", noble = "귀족"}
const SHEET := {serena = "serena", leonard = "leonard", maid = "maid", lady_a = "lady_a", lady_b = "lady_b", noble = "noble", noble2 = "noble",
	father = "father", martha = "martha", captain = "kn_captain", knight = "kn_spear", knight2 = "kn_halberd", knight3 = "kn_torch",
	villager = "villager", villager2 = "villager_b", girl = "px8:hero_girl"}

const T := 96.0            # 타일 한 칸(월드 단위)
const S := 2.0             # 픽셀 인물 한 점 = 월드 2 (화면 720p에서 2배, 1080p에서 3배로 딱 맞음)
const VIEW_H := 600.0      # 화면 세로에 보이는 월드 높이(6.25칸)

# 소품 크기(그림 칸 256×512 기준 배율)
const PSC := {sp_c01_0 = .48, sp_c01_1 = .9, sp_c01_2 = .9, sp_c01_3 = .55, sp_c02_0 = 1.0, sp_c02_1 = .87, sp_c02_2 = .62, sp_c02_3 = .62,
	sp_c03_0 = .84, sp_c03_1 = .5, sp_c03_2 = .67, sp_c03_3 = .87, sp_c04_0 = .75, sp_c04_1 = .65, sp_c04_2 = .62, sp_c04_3 = .86,
	sp_c05_0 = 1.35, sp_c05_1 = 1.1, sp_c05_2 = 1.65, sp_c05_3 = .7, sp_c06_0 = .87, sp_c06_1 = 1.45, sp_c06_2 = .75, sp_c06_3 = .68,
	sp_c07_0 = .58, sp_c07_1 = .77, sp_c07_2 = .84, bld_rowen_gate = .78, dec_c02_rug = .45}

# 맵: w·h 칸, floor 바닥 타일, wall(+top) 위쪽 두 줄 벽, road 길 띠, void 벼랑 아래, props [[그림, x, y, 이름?, 벽?, 뒤집기?]]
const MAPS := {
	ballroom = {w = 18, h = 8, floor = "tile_s_c01_floor_a", wall = "tile_s_c01_wall_front", top = "tile_s_c01_wall_top",
		props = [["sp_c01_2", 1.4, 2.3], ["sp_c01_0", 3.6, 2.25], ["sp_c01_2", 6.2, 2.3], ["sp_c01_1", 9.0, 2.75], ["sp_c01_2", 11.8, 2.3],
			["sp_c01_0", 14.4, 2.25], ["sp_c01_2", 16.6, 2.3], ["sp_c01_3", .9, 7.6], ["sp_c01_3", 17.1, 7.6]]},
	parlor = {w = 18, h = 8, floor = "tile_s_c01_floor_a", wall = "tile_s_c02_wall_front", top = "tile_s_c02_wall_top",
		props = [["dec_c02_rug", 9.0, 5.6, "", true], ["sp_c02_3", 3.2, 2.2], ["sp_c02_0", 9.0, 2.25], ["sp_c01_3", 14.8, 2.3],
			["sp_c02_1", 6.0, 4.4], ["sp_c02_2", 12.2, 4.3]]},
	gate = {w = 20, h = 10, floor = "tile_s_c03_ground", sky = 3.2,
		props = [["sp_c03_0", 1.0, 4.0], ["sp_c03_0", 3.0, 4.0], ["sp_c03_0", 5.0, 4.0], ["bld_rowen_gate", 10.0, 4.3], ["sp_c03_0", 15.0, 4.0],
			["sp_c03_0", 17.0, 4.0], ["sp_c03_0", 19.0, 4.0], ["sp_c03_2", 6.4, 4.4, "flag"], ["sp_c03_2", 13.6, 4.4, "flag2"],
			["sp_c03_1", 7.6, 4.9], ["sp_c03_1", 12.4, 4.9], ["sp_c03_3", 2.4, 9.6], ["sp_c03_3", 17.6, 9.6]]},
	corridor = {w = 20, h = 7, floor = "tile_s_c04_floor_a", wall = "tile_s_c04_wall_front", top = "tile_s_c04_wall_top",
		props = [["sp_c04_0", 1.6, 2.05, "door_l"], ["sp_c04_1", 5.4, 2.6], ["sp_c04_2", 9.6, 2.5], ["sp_c04_3", 13.2, 2.45], ["sp_c04_0", 18.4, 2.05, "door_r"],
			["sp_c04_1", 15.8, 6.8]]},
	mud = {w = 32, h = 8, floor = "tile_s_c05_ground", road = ["tile_s_c05_path", 3.2, 6.8],
		props = [["sp_c05_2", 4.0, 2.9], ["sp_c05_1", 7.4, 3.0], ["sp_c05_0", 10.5, 2.6], ["sp_c05_3", 13.0, 3.0], ["sp_c05_1", 16.0, 3.0],
			["sp_c05_2", 20.0, 2.9], ["sp_c05_1", 23.4, 3.0], ["sp_c05_0", 27.0, 2.6], ["sp_c06_0", 2.0, 7.7], ["sp_c06_0", 12.0, 7.7],
			["sp_c05_0", 18.0, 7.9], ["sp_c06_0", 25.0, 7.7], ["sp_c05_2", 30.0, 2.9]]},
	cliff = {w = 20, h = 8, floor = "tile_s_c06_ground", drop = 3.0,
		props = [["sp_c05_0", 8.0, 2.4], ["sp_c06_1", 15.0, 2.5], ["sp_c06_2", 5.4, 7.3], ["sp_c06_2", 12.0, 7.6], ["sp_c06_3", 17.4, 6.9],
			["sp_c06_0", 18.6, 3.0]]},
	attic = {w = 18, h = 7, floor = "tile_s_c04_floor_a", wall = "tile_s_c04_wall_front", top = "tile_s_c04_wall_top",
		props = [["sp_c07_1", 9.0, 1.75, "", true], ["sp_c07_0", 3.6, 2.35], ["sp_c07_2", 13.6, 2.7], ["sp_c04_1", 16.6, 2.6], ["sp_c04_3", 6.4, 2.45],
			["dec_c02_rug", 9.0, 5.0, "", true], ["sp_c04_1", 1.4, 6.8], ["sp_c04_2", 16.4, 6.6]]},
}

const PROLOGUE := [
	# 1장. 웃는 얼굴 뒤 — 황궁 연회장
	{map = "ballroom", dark = true, cam = [9.0, 4.4],
		put = [["lady_a", 5.0, 4.1, "east"], ["lady_b", 5.9, 5.1, "east"], ["noble", 13.0, 3.6, "south"], ["noble2", 14.1, 3.9, "west"], ["serena", 19.5, 5.2, "west"]],
		cmds = [[0.2, "move", "serena", 9.6, 5.2, "walk"]], lines = [["n", "로웬 백작가의 외동딸, 세레나 로웬."]]},
	{cmds = [[0.0, "face", "serena", "south"]], lines = [["n", "나는 언제나 귀족다웠다."]]},
	{crowd = ["lady_a", "lady_b", "lady_a"], cmds = [[0.0, "face", "lady_a", "south"], [0.0, "face", "lady_b", "north"], [2.6, "face", "lady_a", "east"], [2.8, "face", "lady_b", "east"]],
		lines = [["c", "로웬가 근처에선 겨울에도 꽃이 핀대요."], ["c", "그 집 딸 눈이 가끔 빛난다던데?"], ["c", "요즘 마녀 사냥이 한창인데…"]]},
	{lead = "serena", cmds = [[0.2, "face", "serena", "west"], [1.4, "face", "serena", "south"]],
		lines = [["t", "아니야. 아니라고 말하고 싶었다."], ["t", "하지만 귀족은 변명하지 않는다."]]},
	# 2장. 겹쳐 오는 억울함
	{put = [["leonard", 19.5, 5.2, "west"]], cmds = [[0.0, "face", "serena", "east"], [0.0, "move", "leonard", 11.6, 5.2, "walk"],
		[2.0, "pop", "leonard", "p_teacup", 1.8], [2.1, "fx", "shake"], [2.2, "emote", "serena", "!"]], lines = [["x", "쨍그랑"]]},
	{cmds = [[2.6, "anim", "leonard", "scorn", "hold"]],
		lines = [["s", "leonard", "세레나 영애, 이 약혼은 없던 일로 하지."], ["s", "serena", "…이유를 여쭤봐도 될까요."], ["s", "leonard", "마녀랑 혼인할 생각은 없거든."]]},
	{put = [["maid", -1.0, 6.2, "east"]], cmds = [[0.0, "move", "maid", 7.6, 5.6, "walk"], [1.6, "anim", "maid", "shout", "hold"], [1.6, "face", "serena", "west"]],
		lines = [["s", "maid", "왕녀 전하의 브로치가… 영애 방에서 나왔어요!"]]},
	{crowd = ["lady_a"], cmds = [[0.2, "pop", "serena", "p_brooch", 2.6], [3.2, "face", "lady_a", "east"]],
		lines = [["s", "serena", "이건… 어머니가 주신 거예요. 왕녀 전하 것이 아니에요."], ["c", "어머, 훔친 것도 모자라 거짓말까지."]]},
	{map = "parlor", dark = true, cam = [9.0, 4.4], lead = "serena", put = [["serena", 9.0, 5.4, "north"]],
		cmds = [[0.2, "move", "serena", 9.0, 3.6, "walk"]], lines = [["t", "울면 지는 거야. 내일도 웃어야 해."]]},
	# 3장. 잡으러 오다 — 성문
	{map = "gate", dark = true, cam = [10.0, 5.7], put = [["father", 7.4, 6.8, "east"], ["serena", 6.2, 7.3, "east"], ["captain", 23.0, 7.0, "west"], ["knight", 24.0, 6.0, "west"],
		["knight2", 24.4, 8.0, "west"], ["knight3", 25.6, 6.4, "west"]],
		cmds = [[0.0, "fx", "shake"], [0.2, "move", "captain", 12.4, 7.0, "run"], [0.4, "move", "knight", 13.6, 6.0, "run"], [0.5, "move", "knight2", 13.8, 8.0, "run"],
			[0.7, "move", "knight3", 15.0, 6.6, "run"], [1.0, "emote", "serena", "!"], [1.0, "emote", "father", "!"]], lines = [["x", "쾅! 쾅!"]]},
	{lines = [["s", "captain", "왕명이다. 로웬가는 마녀를 품은 죄로 작위와 재산을 몰수한다!"]]},
	{cmds = [[0.0, "move", "knight2", 8.4, 7.4, "walk"], [1.0, "anim", "father", "struggle", "loop"], [3.0, "move", "father", 12.0, 8.3, "walk", true], [3.0, "move", "knight2", 13.2, 8.3, "walk"],
		[3.0, "face", "father", "west"], [4.2, "topple", "flag"]],
		lines = [["s", "father", "세레나! 그 브로치를 절대 놓지 마라!"], ["x", "촤악—"]]},
	# 4장. 뒷문 — 하인 복도
	{map = "corridor", dark = true, cam = [10.0, 4.0], put = [["serena", 9.0, 4.4, "east"], ["martha", 20.5, 4.4, "west"]],
		cmds = [[0.0, "move", "martha", 10.4, 4.4, "run"]], lines = [["s", "martha", "아가씨, 이쪽으로요!"]]},
	{cmds = [[0.2, "pop", "martha", "p_grip", 1.0]],
		lines = [["s", "martha", "이게 로웬가의 전부예요. 언젠가… 누군가는 알아줄 거예요."], ["s", "serena", "뭘…? 마사, 뭘 알아준다는 거야?"]]},
	{cam = "serena", cmds = [[0.2, "move", "martha", 11.6, 4.4, "walk", true], [0.9, "move", "serena", 1.6, 3.0, "run"], [2.9, "rm", "serena"]], lines = [["s", "martha", "가세요! 돌아보지 말고!"]]},
	{cam = "knight", put = [["knight", 20.5, 4.0, "west"], ["knight2", 21.4, 4.9, "west"]],
		cmds = [[0.0, "fx", "shake"], [0.0, "move", "knight", 15.0, 4.0, "run"], [0.2, "move", "knight2", 15.6, 4.9, "run"], [0.6, "face", "martha", "east"], [2.4, "emote", "martha", "!"]],
		lines = [["x", "쾅!"], ["s", "knight", "저기다! 로웬의 딸이 뒷문으로 빠졌다!"], ["s", "martha", "못 지나가요!"]]},
	# 5장. 진흙 길(비)
	{map = "mud", dark = true, rain = true, cam = ["serena", 2.0], put = [["serena", 30.0, 5.0, "west"]],
		cmds = [[0.0, "move", "serena", 22.0, 5.0, "run"]], lines = [["x", "철벅 철벅"], ["n", "어제까지 비단 구두를 신던 발이었다."]]},
	{lead = "serena", cam = ["serena", 4.0], put = [["captain", 29.5, 4.4, "west"]], cmds = [[0.0, "move", "serena", 13.0, 5.2, "run"],
		[0.0, "troop", ["kn_rider", "kn_spear", "kn_torch", "kn_banner", "kn_spear"], 5.8, 30.5, 18.5], [0.0, "move", "captain", 17.6, 4.4, "run"]],
		lines = [["x", "두두두두—"], ["s", "captain", "놓치지 마라! 마녀를 잡아라!"], ["t", "더… 더 빨리…!"]]},
	{cam = ["serena", 3.0], put = [["knight", 24.0, 4.0, "west"]], cmds = [[0.0, "move", "serena", 8.0, 5.0, "run"], [0.0, "move", "captain", 13.4, 4.4, "run"], [0.2, "move", "knight", 14.6, 3.8, "run"]],
		lines = [["s", "knight", "마을 쪽으로 몰아라!"]]},
	{crowd = ["villager", "villager2"], cam = ["serena", 0.0], put = [["villager", 2.4, 4.0, "south"], ["villager2", 4.4, 3.4, "south"]],
		cmds = [[0.0, "move", "villager", 4.0, 4.6, "walk"], [0.0, "move", "villager2", 5.2, 5.6, "walk"], [0.6, "emote", "serena", "!"], [0.6, "face", "serena", "west"],
			[1.6, "face", "villager", "east"], [1.6, "face", "villager2", "east"]],
		lines = [["c", "마녀다!"], ["c", "로웬의 마녀를 태워라!"]]},
	{cmds = [[0.0, "anim", "villager2", "throw", "hold"], [0.6, "anim", "serena", "fall", "hold"], [0.7, "fx", "shake"]],
		lines = [["s", "serena", "난 마녀가 아니야! 난 아무것도… 아무것도 안 했어!"]]},
	# 6장. 벼랑(비·번개)
	{map = "cliff", dark = true, rain = true, cam = [6.0, 4.4], put = [["serena", 21.0, 4.6, "west"]],
		cmds = [[0.0, "fx", "thunder"], [0.0, "move", "serena", 4.4, 4.6, "run"], [3.4, "face", "serena", "east"]], lines = [["x", "콰르릉!"]]},
	{put = [["captain", 22.0, 4.6, "west"], ["knight", 22.6, 3.4, "west"], ["knight3", 23.0, 5.8, "west"]],
		cmds = [[0.0, "move", "captain", 9.0, 4.6, "run"], [0.2, "move", "knight", 9.8, 3.4, "run"], [0.3, "move", "knight3", 10.0, 5.8, "run"],
			[2.6, "move", "serena", 3.9, 4.6, "walk", true]],
		lines = [["s", "captain", "끝이다, 마녀."], ["s", "serena", "누가… 누가 좀…"]]},
	{cmds = [[0.2, "pop", "serena", "p_grip", 2.6]], lines = []},
	{cmds = [[0.2, "pop", "serena", "p_mouth", 2.4]], lines = [["s", "serena", "살려 줘."]]},
	{cmds = [[0.0, "anim", "serena", "burst", "hold"], [0.9, "fx", "light"], [1.0, "pop", "serena", "p_burst", 1.8]], lines = [["x", "번쩍——!"]]},
	{cmds = [[0.0, "anim", "serena", "idle"], [0.0, "face", "serena", "south"], [1.4, "move", "knight", 12.0, 3.4, "walk", true], [1.4, "move", "knight3", 12.4, 5.8, "walk", true],
		[1.6, "move", "captain", 11.0, 4.6, "walk", true]],
		lines = [["s", "serena", "…이게, 뭐야? 내가… 이걸…?"], ["s", "knight", "보, 봐라! 진짜 마녀다!"]]},
	{cmds = [[0.0, "fx", "shake"], [0.2, "anim", "serena", "fall", "hold"], [0.8, "pop", "serena", "p_fall", 2.0], [1.4, "fx", "white"]], lines = [["x", "우르르——"]]},
	# 7장. 눈을 뜨다(색이 돌아옴) — 다락방
	{map = "attic", cam = "girl", put = [["girl", 9.0, 4.6, "south", "lie"]], lines = [["x", "째깍… 째깍…"]]},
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
static var _grade_sh: Shader
static var _fog_sh: Shader
static var _sheets := {}
var _gmat: ShaderMaterial

func play(list: Array, f: Font, on_done: Callable) -> void:
	cuts = list; font = f; done_cb = on_done
	set_anchors_preset(Control.PRESET_FULL_RECT); size = vs(); mouse_filter = Control.MOUSE_FILTER_STOP
	var bgc := ColorRect.new(); bgc.color = Color("#08070c"); bgc.size = vs(); bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bgc)
	view = Control.new(); view.size = vs(); view.clip_contents = true; view.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(view)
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
	fm.set_shader_parameter("fog", .3 if cur_dark else 0.0)
	fm.set_shader_parameter("rain", 1.0 if c.get("rain", false) else 0.0)
	fm.set_shader_parameter("vig", .55 if cur_dark else .18)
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
	var chars := 0
	for l in c.get("lines", []): chars += String(l[-1]).length()
	var nl: int = c.get("lines", []).size()
	dur = max(clamp(2.0 + chars * .06 + nl * .5, 2.6, 7.0), max(cmd_end + .8, .4 + (nl - 1) * 1.1 + 2.0))
	_fx(String(c.get("fx", "")))
	_lines(c)
	if idx == 0 or c.has("map"): _camera(10.0)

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
	_gmat = _grade_mat() if dark else null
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
		var sky := ColorRect.new(); sky.color = Color("#1a2030"); sky.size = Vector2(map_sz.x, float(M.sky) * T); world.add_child(sky)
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
	world.scale = Vector2.ONE * zoom()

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
	if cam_follow != "" and acts.has(cam_follow): want = (acts[cam_follow].n as Node2D).position + Vector2(cam_lead * T, -T * .5)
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
	var fr := Panel.new(); var fs := StyleBoxFlat.new(); fs.bg_color = Color("#fffaf0"); fs.border_color = Color("#2a1406"); fs.set_border_width_all(4)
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
func _lines(c: Dictionary) -> void:
	for ch in txt.get_children(): ch.queue_free()
	shown = []
	var v := vs()
	var n := 0; var crowd := 0
	var crowd_ids: Array = c.get("crowd", [])
	var lead: String = String(c.get("lead", "serena" if acts.has("serena") else "girl"))
	for l in c.get("lines", []):
		var kind: String = l[0]; var t: String = l[-1]
		var node: Control; var who := ""; var over := ""
		match kind:
			"n":
				node = _box(t, Color(.06, .05, .08, .86), Color("#f3e6c8"), 17, 4, false)
				node.set_meta("fixed", Vector2(18, v.y * .08))
			"t":
				node = _box(t, Color(.12, .1, .18, .55), Color("#ffffff"), 18, 20, false)
				var lb := node.get_child(0) as Label; lb.add_theme_color_override("font_outline_color", Color("#1a1420")); lb.add_theme_constant_override("outline_size", 6)
				over = lead
			"x":
				node = _box(t, Color(0, 0, 0, 0), Color("#fff1c9"), 42, 0, false)
				var lb := node.get_child(0) as Label; lb.add_theme_color_override("font_outline_color", Color("#1a0c06")); lb.add_theme_constant_override("outline_size", 10)
				lb.autowrap_mode = TextServer.AUTOWRAP_OFF; lb.custom_minimum_size = Vector2.ZERO
				node.rotation = deg_to_rad(-6)
				node.set_meta("fixed", Vector2(v.x * .56, v.y * .14))
			"c":
				node = _box(t, Color(1, 1, 1, .9), Color("#2a1406"), 15, 14, true)
				if crowd_ids.size() > 0: over = String(crowd_ids[crowd % crowd_ids.size()]); who = over
				else: node.set_meta("fixed", Vector2([.06, .5, .2][crowd % 3] * v.x, [.12, .2, .3][crowd % 3] * v.y))
				crowd += 1
			_:
				who = l[1]
				var nm := String(NAMES.get(who.rstrip("0123456789"), who))
				node = _box(t, Color("#fffaf0"), Color("#2a1406"), 18, 18, true, nm)
				over = who
		node.modulate.a = 0.0; txt.add_child(node); node.reset_size()
		if over != "" and node.get_child_count() > 0 and kind != "t":
			var tail := Polygon2D.new(); tail.color = Color("#fffaf0") if kind == "s" else Color(1, 1, 1, .9)
			var w: float = node.size.x
			tail.polygon = PackedVector2Array([Vector2(w * .5 - 12, node.size.y - 3), Vector2(w * .5 + 12, node.size.y - 3), Vector2(w * .5, node.size.y + 16)])
			tail.name = "tail"; node.add_child(tail)
		shown.append({node = node, at = .4 + n * 1.1, who = who, over = over, placed = false, off = Vector2.ZERO})
		n += 1

func _tick_lines() -> void:
	var v := vs()
	var area := Rect2(Vector2(6, v.y * .065), Vector2(v.x - 12, v.y * .87))
	for s in shown:
		var node: Control = s.node
		if not is_instance_valid(node): continue
		if not s.placed:
			if t_cut < float(s.at): continue
			s.placed = true
			if String(s.who) != "":     # 같은 인물의 앞 말풍선은 새 말이 뜰 때 지움
				for o in shown:
					if o != s and o.placed and String(o.who) == String(s.who) and is_instance_valid(o.node): (o.node as Control).visible = false
			create_tween().tween_property(node, "modulate:a", 1.0, .2)
		if not node.visible: continue
		var pos: Vector2
		if node.has_meta("fixed"): pos = node.get_meta("fixed")
		elif acts.has(String(s.over)):
			var hd := _head(acts[s.over])
			pos = Vector2(hd.x - node.size.x / 2, hd.y - node.size.y - 18)
		else: pos = Vector2(v.x * .3, v.y * .2)
		pos += s.off
		pos.x = clamp(pos.x, area.position.x, max(area.position.x, area.end.x - node.size.x))
		pos.y = clamp(pos.y, area.position.y, max(area.position.y, area.end.y - node.size.y))
		# 먼저 뜬 글과 겹치면 위로(자리가 없으면 아래로) 비켜서 그 거리를 기억
		for it in 8:
			var me := Rect2(pos, node.size); var hit := false
			var rs: Array = []
			for o in shown:
				if o == s: break
				if not o.placed or not is_instance_valid(o.node) or not (o.node as Control).visible: continue
				rs.append(Rect2((o.node as Control).position, (o.node as Control).size).grow(6))
			for pp in pops.get_children():      # 그림 팝업도 피해 감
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
		node.pivot_offset = node.size / 2
		var tail: Node = node.get_node_or_null("tail")
		if tail and acts.has(String(s.over)):
			var hx: float = _head(acts[s.over]).x - pos.x
			(tail as Polygon2D).position.x = clamp(hx - node.size.x * .5, -node.size.x * .5 + 16, node.size.x * .5 - 16)

func _box(t: String, bgc: Color, fc: Color, fs: int, rad: int, border: bool, who := "") -> Control:
	var pc := PanelContainer.new(); pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new(); st.bg_color = bgc; st.set_corner_radius_all(rad)
	st.content_margin_left = 16; st.content_margin_right = 16; st.content_margin_top = 8; st.content_margin_bottom = 10
	if border: st.border_color = Color("#2a1406"); st.set_border_width_all(3)
	pc.add_theme_stylebox_override("panel", st)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 2); vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if who != "":
		var nl := Label.new(); nl.text = who; nl.add_theme_font_override("font", font); nl.add_theme_font_size_override("font_size", int(13 * k()))
		nl.add_theme_color_override("font_color", Color("#9a4a1c")); nl.mouse_filter = Control.MOUSE_FILTER_IGNORE; vb.add_child(nl)
	var l := Label.new(); l.text = t
	l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", int(fs * k())); l.add_theme_color_override("font_color", fc)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(min(360.0 * k(), max(80.0, t.length() * fs * k() * .62)), 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if who == "": pc.add_child(l); vb.queue_free()
	else: vb.add_child(l); pc.add_child(vb)
	return pc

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
uniform float fog = 0.5;
uniform float rain = 0.0;
uniform float vig = 0.55;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float v = 0.0; float a = .5; for(int i=0;i<4;i++){ v += a*n(p); p *= 2.0; a *= .5; } return v; }
void fragment(){
	float t = TIME * .04;
	float f = fbm(UV * vec2(3.0, 2.0) + vec2(t, t * .3)) * .7 + fbm(UV * 6.0 - vec2(t * 1.7, 0.0)) * .3;
	float edge = smoothstep(.15, .75, length((UV - vec2(.5, .45)) * vec2(1.0, 1.25)));
	float bottom = smoothstep(.45, 1.0, UV.y);
	float fa = clamp(f * fog * (.35 + edge * .8 + bottom * .4), 0.0, .7);
	vec4 col = vec4(.72, .76, .82, fa);
	if (rain > 0.5) {
		vec2 ru = vec2(UV.x * 220.0 + UV.y * 30.0, UV.y * 14.0 + TIME * 14.0);
		float r = step(.975, h(floor(ru))) * smoothstep(.0, .7, fract(ru.y));
		col = mix(col, vec4(.85, .9, 1.0, .4), r);
	}
	float vg = vig * smoothstep(.35, .95, length(UV - .5) * 1.3);
	col.rgb = mix(col.rgb, vec3(0.0), vg / max(col.a + vg, .001) * vg);
	col.a = max(col.a, vg);
	COLOR = col;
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
