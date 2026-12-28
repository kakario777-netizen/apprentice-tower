# 맵 — 웹 버전 genFloor / goTown / reveal / buildFlow 를 그대로 옮김.
# 좌표는 웹과 같은 픽셀 단위(타일 = 32px). 3D 로 그릴 때만 32 로 나눈다.
class_name MapGen
extends RefCounted

const T := 32.0
var MW := 82
var MH := 62
const DIR4 := [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]
const DIR8 := [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1), Vector2i(1,1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(-1,-1)]

var map := PackedByteArray()      # 1 = 벽, 0 = 바닥
var seen := PackedByteArray()     # 밝혀진 칸
var rooms: Array = []             # {x,y,w,h(타일), cx,cy(px), seen}
var flow := PackedInt32Array()
var floor_no := 0
var town = null                   # 마을이면 {x0,y0,w,h,pathX,pathW,crossY}
var gate = null                   # 마을 → 탑 입구 (px)
var stairs = null                 # {x,y,found}
var start := Vector2()
var torches: Array = []           # {pos:Vector2(px), wall:bool, lamp:bool}
var decor: Array = []             # {kind, p, pos(px), s}
var obst: Array = []              # {x,y,r} px
var boss_room = false
var pillars: Array = []        # 보스방 기둥 자리(스토리: 벽 덩어리 대신 기둥 그림)
var terrace := false            # 야외 테라스 맵
var door = null                 # 테라스로 나가는 문 / 테라스에서 돌아오는 문 {x,y,found}
var alcoves: Array = []         # 벽을 판 자리 {tx, ty0, depth, kind}
var sidedoors: Array = []       # 동·서·남쪽 벽에 뚫은 문 {x,y,side,dx,dy,kind}
var tdir := "s"                 # 테라스가 탑에서 뻗어 나간 쪽
var down = null                 # 내려가는 계단(올라와서 도착한 자리 뒤 벽) {x,y,found}
var nospawn: Array = []          # 몬스터가 생기면 안 되는 자리(감방 안 등) Rect2(px)
var dirty := true                 # 안개·미니맵 다시 그리기

static func hash2(i: int, j: int) -> int:
	var h: int = (i * 374761393 + j * 668265263) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	h = h ^ (h >> 16)
	return h % 100

static func rnd(a: float, b: float) -> float: return a + randf() * (b - a)
static func ri(a: int, b: int) -> int: return int(floor(rnd(a, b + 1)))
static func pick(a: Array): return a[randi() % a.size()]

func at(i: int, j: int) -> int:
	if i < 0 or j < 0 or i >= MW or j >= MH: return 1
	return map[j * MW + i]

func solid_at(x: float, y: float) -> bool:
	return at(int(floor(x / T)), int(floor(y / T))) == 1

func hits(x: float, y: float, r: float) -> bool:
	for o in obst:
		if (x - o.x) * (x - o.x) + (y - o.y) * (y - o.y) < (r + o.r) * (r + o.r): return true
	for i in [-1, 0, 1]:
		for j in [-1, 0, 1]:
			if at(int(floor((x + i * r) / T)), int(floor((y + j * r) / T))) != 0: return true      # 벽(1)·용암(2)
	return false

func move(o: Dictionary, dx: float, dy: float) -> void:
	if not hits(o.x + dx, o.y, o.r): o.x += dx
	if not hits(o.x, o.y + dy, o.r): o.y += dy

func los(ax: float, ay: float, bx: float, by: float) -> bool:
	var d = Vector2(bx - ax, by - ay).length(); var n = int(ceil(d / 12.0))
	for i in range(1, n):
		if solid_at(ax + (bx - ax) * i / n, ay + (by - ay) * i / n): return false
	return true

func is_seen(x: float, y: float) -> bool:
	var i = int(floor(x / T)); var j = int(floor(y / T))
	if i < 0 or j < 0 or i >= MW or j >= MH: return false
	return seen[j * MW + i] == 1

func _reset() -> void:
	map = PackedByteArray(); map.resize(MW * MH); map.fill(1)
	seen = PackedByteArray(); seen.resize(MW * MH); seen.fill(0)
	flow = PackedInt32Array(); flow.resize(MW * MH); flow.fill(-1)
	groves = {}; rooms = []; torches = []; decor = []; obst = []; town = null; gate = null; scene = []; flats = []; scene_at = []; scene_keys = []; extra_solid = 0; stairs = null; boss_room = false; pillars = []
	terrace = false; door = null; alcoves = []; down = null; sidedoors = []; nospawn = []
	dirty = true

func carve(x: int, y: int, w: int, h: int) -> void:
	for j in range(y, y + h):
		for i in range(x, x + w):
			if i > 0 and j > 0 and i < MW - 1 and j < MH - 1: map[j * MW + i] = 0

func _room(x: int, y: int, w: int, h: int, s := false) -> Dictionary:
	return {x = x, y = y, w = w, h = h, cx = (x + w / 2.0) * T, cy = (y + h / 2.0) * T, seen = s}

func corridor(a: Dictionary, b: Dictionary, wd := 2) -> void:
	var x = int(floor(a.cx / T)); var y = int(floor(a.cy / T)); var tx = int(floor(b.cx / T)); var ty = int(floor(b.cy / T))
	if randf() < .5:
		while x != tx:
			carve(x, y, wd, wd); x += signi(tx - x)
		while y != ty:
			carve(x, y, wd, wd); y += signi(ty - y)
	else:
		while y != ty:
			carve(x, y, wd, wd); y += signi(ty - y)
		while x != tx:
			carve(x, y, wd, wd); x += signi(tx - x)
	carve(x, y, wd, wd)

func corridor_adj(a: Dictionary, b: Dictionary, horiz: bool) -> void:
	var wd: int = pick([2, 2, 3, 4, 4, 5])
	if horiz:
		var lo: int = max(a.y, b.y) + 1; var hi: int = min(a.y + a.h, b.y + b.h) - wd - 1
		if hi >= lo:
			var y = ri(lo, hi); var l: Dictionary = a if a.x < b.x else b; var r: Dictionary = b if a.x < b.x else a
			carve(l.x + l.w - 1, y, r.x - (l.x + l.w) + 2, wd); return
	else:
		var lo: int = max(a.x, b.x) + 1; var hi: int = min(a.x + a.w, b.x + b.w) - wd - 1
		if hi >= lo:
			var x = ri(lo, hi); var t: Dictionary = a if a.y < b.y else b; var u: Dictionary = b if a.y < b.y else a
			carve(x, t.y + t.h - 1, wd, u.y - (t.y + t.h) + 2); return
	corridor(a, b, min(wd, 3))

func build_flow(px: float, py: float) -> void:
	flow.fill(-1)
	var sx = int(floor(px / T)); var sy = int(floor(py / T))
	if sx < 0 or sy < 0 or sx >= MW or sy >= MH: return
	var q = PackedInt32Array(); q.resize(MW * MH)
	var h = 0; var t = 0; var s = sy * MW + sx
	flow[s] = 0; q[t] = s; t += 1
	while h < t:
		var c = q[h]; h += 1
		var cx = c % MW; var cy = c / MW; var d = flow[c]
		for dv in DIR4:
			var nx: int = cx + dv.x; var ny: int = cy + dv.y
			if nx < 0 or ny < 0 or nx >= MW or ny >= MH: continue
			var n = ny * MW + nx
			if map[n] != 0 or flow[n] >= 0: continue
			flow[n] = d + 1; q[t] = n; t += 1

func step_toward(ex: float, ey: float, px: float, py: float) -> Vector2:
	var tx = int(floor(ex / T)); var ty = int(floor(ey / T))
	if tx < 0 or ty < 0 or tx >= MW or ty >= MH: return Vector2(px, py)
	var here = flow[ty * MW + tx]
	if here <= 1: return Vector2(px, py)
	var best = here; var bx = tx; var by = ty
	for dv in DIR8:
		var nx: int = tx + dv.x; var ny: int = ty + dv.y
		if nx < 0 or ny < 0 or nx >= MW or ny >= MH: continue
		var v = flow[ny * MW + nx]
		if v < 0 or v >= best: continue
		if dv.x != 0 and dv.y != 0 and (map[ty * MW + nx] != 0 or map[ny * MW + tx] != 0): continue
		best = v; bx = nx; by = ny
	return Vector2((bx + .5) * T, (by + .5) * T)

func reveal(px: float, py: float) -> void:
	var cx = int(floor(px / T)); var cy = int(floor(py / T)); var R = 9; var ch = false
	for j in range(cy - R, cy + R + 1):
		for i in range(cx - R, cx + R + 1):
			if i < 0 or j < 0 or i >= MW or j >= MH: continue
			var k = j * MW + i
			if seen[k] == 1: continue
			if (i - cx) * (i - cx) + (j - cy) * (j - cy) > R * R: continue
			var x = (i + .5) * T; var y = (j + .5) * T
			var d: float = max(1.0, Vector2(x - px, y - py).length())
			if los(px, py, x - (x - px) / d * 14, y - (y - py) / d * 14):
				seen[k] = 1; ch = true
	if ch: dirty = true
	if stairs != null and not stairs.found and is_seen(stairs.x, stairs.y): stairs.found = true

# 안개 값(0~255): 밝혀진 바닥, 그리고 밝혀진 칸 근처 2칸 안의 벽
func fog_bytes() -> PackedByteArray:
	var ws = PackedByteArray(); ws.resize(MW * MH); ws.fill(0)
	for k in MW * MH:
		if seen[k] == 0 or map[k] != 1: continue
		var ci = k % MW; var cj = k / MW
		for b in range(-2, 3):
			for a in range(-2, 3):
				var ii = ci + a; var jj = cj + b
				if ii >= 0 and jj >= 0 and ii < MW and jj < MH: ws[jj * MW + ii] = 1
	var out = PackedByteArray(); out.resize(MW * MH)
	for k in MW * MH:
		out[k] = 255 if (seen[k] == 1 or (map[k] == 1 and ws[k] == 1)) else 0
	return out

# ---------------- 마을 ----------------
func gen_town(mode := "tower") -> void:
	# 하나의 큰 마을(예전의 4배 넓이): 가운데 분수, 위(북)=탑, 오른쪽(동)=들판(RPG), 아래(남)=묘지(본야드).
	# 지금 모드의 출구만 열려 있고(불 켜짐) 나머지는 막혀 있다(돌무더기·불 꺼짐).
	MW = 116; MH = 88
	_reset(); floor_no = 0
	var cx := 58; var cy := 44; var ry := 25.0
	# 마을 터: 필드와 같은 결로 직각 틀 + 둥근 모서리(네모 몇 개를 겹침), 가장자리는 드문드문 한 칸씩 들고 남
	_dig_rect(Vector2(cx - 27, cy - 22), Vector2(cx + 27, cy + 23), 4.0, 3)
	_dig_rect(Vector2(cx - 38, cy - 13), Vector2(cx + 38, cy + 13), 4.0, 3)
	_dig_rect(Vector2(cx + 14, cy - 17), Vector2(cx + 36, cy), 3.0, 3)
	_dig_rect(Vector2(cx - 34, cy), Vector2(cx - 8, cy + 20), 3.0, 3)
	_nibble_edges(3)
	# 세 갈래 출구 길목
	var top := cy - int(ry) - 3
	carve(cx - 3, top, 6, cy - top)
	carve(cx - 8, top + 1, 16, 5)                        # 탑 입구 앞 돌 광장
	carve(cx, cy - 4, MW - 2 - cx, 9)                     # 동쪽 들판 길
	carve(cx - 5, cy, 10, MH - 2 - cy)                     # 남쪽 묘지 길
	var x0 := 2; var y0 := top; var w := MW - 4; var h := MH - 2 - top
	rooms.append(_room(x0, y0, w, h, true))
	seen.fill(1)
	var ex_n := Vector2(cx * T, (top + .5) * T)
	var ex_e := Vector2((MW - 4) * T, cy * T)
	var ex_s := Vector2(cx * T, (MH - 4) * T)
	var dirk := {tower = "n", rpg = "e", grave = "s"}
	var gd: String = dirk.get(mode, "n")
	gate = {n = ex_n, e = ex_e, s = ex_s}[gd]
	var fountain := Vector2(cx * T, (cy + 1) * T)
	var shop := Vector2((cx + 20) * T, (cy - 9) * T)
	var smith := Vector2((cx - 21) * T, (cy - 9) * T)
	var guide := Vector2((cx - 17) * T, (cy + 10) * T)
	var redp := Vector2((cx - 33) * T, (cy + 1) * T)
	start = fountain + Vector2(96, 70)                    # 분수 바로 옆에서 시작
	for jj in range(cy - 14, cy - 2):
		for ii in range(cx - 28, cx - 14):
			if Vector2(ii + .5, jj + .5).distance_to(smith / T) < 4.0: map[jj * MW + ii] = 0
	for jj in range(cy - 4, cy + 6):
		for ii in range(cx - 38, cx - 28):
			if Vector2(ii + .5, jj + .5).distance_to(redp / T) < 2.8: map[jj * MW + ii] = 0
	# 흙길
	var path := PackedByteArray(); path.resize(MW * MH); path.fill(0)
	# 길: 분수 광장을 가운데 둔 십자 큰길 + 직각으로 갈라지는 샛길(꺾이는 모서리만 둥글게)
	paths = []; var pradii: Array = []
	var road := func(pts: Array, wd: float):
		paths.append(_meander(_resample(_fillet(pts, 3.4, .5), .5), .9)); pradii.append(wd)
	var mx := cx + .0; var my := cy + .0
	road.call([Vector2(cx, cy), Vector2(cx, top + 3)], 1.7)
	road.call([Vector2(cx, cy), Vector2(cx, MH - 4)], 1.7)
	road.call([Vector2(cx, cy), Vector2(MW - 4, cy)], 1.7)
	road.call([Vector2(cx, cy), Vector2(cx - 31, cy)], 1.5)
	extra_solid = 0
	road.call([Vector2(cx + 18, my), Vector2(cx + 18, cy - 7.5)], 1.2)                                  # 상점
	road.call([Vector2(cx - 19, my), Vector2(cx - 19, cy - 7.5)], 1.2)                                  # 대장간
	road.call([Vector2(cx - 15.5, my), Vector2(cx - 15.5, cy + 9.5)], 1.2)                              # 루멘 교수
	road.call([Vector2(cx + 26, my), Vector2(cx + 26, cy + 11), Vector2(cx + 26, cy + 18.5)], 1.2)       # 남동쪽 집
	road.call([Vector2(mx, cy + 16), Vector2(cx - 24, cy + 16), Vector2(cx - 24, cy + 20.5)], 1.2)       # 남서쪽 집
	plazas = [[Vector2(cx, cy + 1), Vector2(6.0, 5.2)], [Vector2(cx, top + 3), Vector2(5.6, 3.0)]]
	for q in paths:
		for v in q: path[int(v.y) * MW + int(v.x)] = 1
	for pz in plazas:
		for jj in range(int(pz[0].y - pz[1].y), int(pz[0].y + pz[1].y) + 1):
			for ii in range(int(pz[0].x - pz[1].x), int(pz[0].x + pz[1].x) + 1): path[jj * MW + ii] = 1
	var merchant := shop + Vector2(-70, 40)
	town = {x0 = x0, y0 = y0, w = w, h = h, path = path, cx = cx, cy = cy, guide = guide, shop = merchant, stall = shop, smith = smith, fountain = fountain, redp = redp,
		mode = mode, exits = {n = ex_n, e = ex_e, s = ex_s}, gdir = gd, homes = []}
	obst.append({x = fountain.x, y = fountain.y, r = 46.0})
	obst.append({x = shop.x - 18, y = shop.y + 8, r = 22.0}); obst.append({x = shop.x + 18, y = shop.y + 8, r = 22.0})
	decor.append({kind = "fountain", pos = fountain})
	decor.append({kind = "stall", pos = shop + Vector2(0, 10)})
	decor.append({kind = "circle", pos = smith + Vector2(0, 14)})
	var mdl := func(name: String, pos: Vector2, rot: float, sc: float, r: float):
		decor.append({kind = "model", name = name, pos = pos, rot = rot, s = sc})
		if r > 0: obst.append({x = pos.x, y = pos.y, r = r})
	var bld := func(id: String, bp: Vector2, half: int):
		var bi := int(bp.x / T); var bj := int(bp.y / T)
		for jj in range(bj - 3, bj + 1):
			for ii in range(bi - half, bi + half + 1):
				if ii > 0 and jj > 0 and ii < MW - 1 and jj < MH - 1: map[jj * MW + ii] = 0
		decor.append({kind = "bld", id = id, pos = bp})
		for k in half * 2 - 1: obst.append({x = bp.x - (half - 1) * T + k * T, y = bp.y - 14, r = 22.0})
	mdl.call("Anvil", smith + Vector2(66, 4), -.4, 1.0, 16.0)
	# 건물은 두지 않는다(학원 앞뜰): 주민 자리마다 쉼터 장면 하나
	var rest: Array = ["flowers", "bench", "well", "meadow", "log", "rocks"]; var rest_at: Array = []
	var houses: Array = [[(cx - 30), (cy - 12)], [(cx + 32), (cy - 14)], [(cx - 24), (cy + 20)], [(cx + 26), (cy + 18)], [(cx + 8), (cy - 17)], [(cx - 9), (cy + 21)]]
	for hh in houses:
		var hp := Vector2(hh[0] * T, hh[1] * T)
		if at(hh[0], hh[1]) != 0: continue
		town.homes.append(hp + Vector2(0, 60)); rest_at.append(Vector2(hh[0], hh[1]))
	# 카엘 교수의 야외 작업터: 모루 둘레로 무기 걸이·통·상자
	mdl.call("WeaponStand", smith + Vector2(-92, -30), .5, .62, 16.0)
	for q in [["prop_barrel_a", Vector2(-44, -50), .8, 11.0], ["prop_crate_a", Vector2(58, -52), .85, 13.0], ["nat_stump", Vector2(98, -22), .9, 11.0],
			["prop_armory_shield", Vector2(-146, -22), .55, 12.0], ["prop_crate_c", Vector2(-132, 30), .72, 13.0], ["prop_sack_b", Vector2(104, -62), .7, 11.0], ["prop_prison_bucket", Vector2(34, -72), .8, 7.0],
			["prop_armory_dummy", Vector2(160, -66), .95, 11.0], ["prop_armory_dummy", Vector2(208, -44), .95, 11.0]]:
		decor.append({kind = "bld", id = q[0], pos = smith + q[1], s = q[2]}); obst.append({x = smith.x + q[1].x, y = smith.y + q[1].y - 4, r = q[3]})
	torches.append({pos = smith + Vector2(6, -64), wall = false, lamp = true, fire = true}); obst.append({x = smith.x + 6, y = smith.y - 68, r = 15.0})      # 불 피운 화로
	mdl.call("Bench", guide + Vector2(58, 18), -1.3, .8, 16.0)
	mdl.call("BookStand", guide + Vector2(-44, -14), .6, .8, 10.0)
	mdl.call("Book_Stack_1", guide + Vector2(-30, 22), .3, 1.6, 0.0)
	mdl.call("Barrel_Apples", shop + Vector2(74, 18), 0.0, .85, 13.0)
	mdl.call("Crate_Wooden", shop + Vector2(108, 14), .3, .75, 13.0)
	mdl.call("Bag", merchant + Vector2(-34, -10), .8, .9, 0.0)
	for q in [["Bench", fountain + Vector2(-140, 40), 1.4], ["Bench", fountain + Vector2(140, 40), -1.4], ["Planter", ex_n + Vector2(-165, 46), 0.0], ["Planter", ex_n + Vector2(165, 46), 0.0]]:
		var qp: Vector2 = q[1]
		if not solid_at(qp.x, qp.y): mdl.call(q[0], qp, q[2], .8, 12.0)
	# 우물·수레·표지판
	for q in [["bld_well", Vector2((cx + 12) * T, (cy + 8) * T)], ["bld_cart", Vector2((cx + 34) * T, (cy + 4) * T)], ["bld_sign", ex_e + Vector2(-150, -70)], ["bld_sign", ex_s + Vector2(-90, -120)]]:
		var qp: Vector2 = q[1]
		if not solid_at(qp.x, qp.y): decor.append({kind = "bld", id = q[0], pos = qp}); obst.append({x = qp.x, y = qp.y - 6, r = 18.0})
	# 닫힌 출구: 돌무더기로 막는다
	for d in ["n", "e", "s"]:
		if d == gd: continue
		var ep: Vector2 = town.exits[d]
		var c := ep + ({n = Vector2(0, 70), e = Vector2(-60, 0), s = Vector2(0, -60)}[d] as Vector2)
		for k in 7:
			var rp := c + Vector2(rnd(-70, 70), rnd(-26, 26)) if d != "e" else c + Vector2(rnd(-26, 26), rnd(-70, 70))
			mdl.call(pick(["Rock_Medium_1", "Rock_Medium_2", "Crate_Wooden", "Barrel"]), rp, 0.0, 1.0, 0.0); decor[-1]["block"] = true
		for k in 11:
			if d == "e": obst.append({x = c.x, y = c.y - 160 + k * 32, r = 24.0})
			else: obst.append({x = c.x - 160 + k * 32, y = c.y, r = 24.0})
	# 나무·덤불·꽃
	const TREES := ["oak1", "oak2", "oak3", "oak4", "birch1", "birch3", "pine1", "pine2"]
	var placed := 0; var tries := 0
	while placed < 26 and tries < 2000:
		tries += 1
		var ti := ri(4, MW - 5); var tj := ri(top + 3, MH - 5)
		if at(ti, tj) != 0 or path[tj * MW + ti] or at(ti, tj + 1) != 0: continue
		var near_path := false
		for dj in range(-3, 5):
			for di in range(-3, 4):
				if ti + di >= 0 and tj + dj >= 0 and ti + di < MW and tj + dj < MH and path[(tj + dj) * MW + ti + di]: near_path = true
		if near_path: continue
		var p := Vector2((ti + .5) * T, (tj + .5) * T)
		if p.distance_to(fountain) < 270 or p.distance_to(redp) < 110 or p.distance_to(shop) < 120 or p.distance_to(guide) < 100 or p.distance_to(smith) < 140 or p.distance_to(start) < 100 or p.distance_to(ex_n) < 260: continue
		var far := true
		for o in obst:
			if Vector2(o.x, o.y).distance_to(p) < 80: far = false
		for q in town.homes + [smith, merchant, guide]:      # 사람 앞을 나무가 가리지 않게
			if absf(q.x - p.x) < 130 and p.y > q.y - 70 and p.y < q.y + 210: far = false
		if not far: continue
		decor.append({kind = "prop", p = TREES[hash2(ti, tj) % TREES.size()], pos = p + Vector2(0, 8), s = rnd(.85, 1.2) * .95})
		obst.append({x = p.x, y = p.y + 6, r = 12.0}); placed += 1
	const PL := ["flower1", "flower2", "fern1", "leaf1", "grass1", "grass3", "rock1", "shrub1"]
	for k in 160:
		var ti := ri(4, MW - 5); var tj := ri(top + 2, MH - 4)
		if at(ti, tj) != 0 or path[tj * MW + ti]: continue
		if Vector2((ti + .5) * T, (tj + .5) * T).distance_to(ex_n) < 220: continue
		decor.append({kind = "prop", p = pick(PL), pos = Vector2((ti + rnd(.1, .9)) * T, (tj + rnd(.1, .9)) * T), s = .8})
	for k in 8:
		var a := k * TAU / 8 + .3; var fp := fountain + Vector2(cos(a) * 190, sin(a) * 130)
		if not solid_at(fp.x, fp.y) and not path[int(fp.y / T) * MW + int(fp.x / T)]: decor.append({kind = "prop", p = pick(["flower1", "flower2", "shrub1"]), pos = fp, s = .8})
	# 등불: 길가를 따라(열린 출구 쪽은 더 밝게)
	for q in [fountain + Vector2(-215, -45), fountain + Vector2(215, -45), shop + Vector2(-150, 70), guide + Vector2(60, -40), smith + Vector2(80, 60),
			gate + ({n = Vector2(-115, 90), e = Vector2(-120, -118), s = Vector2(-115, -120)}[gd] as Vector2), gate + ({n = Vector2(115, 90), e = Vector2(-120, 118), s = Vector2(115, -120)}[gd] as Vector2)]:      # 출구 길 양쪽 가장자리(길 위 X)
		if not solid_at(q.x, q.y): torches.append({pos = q, wall = false, lamp = true})
	_paint_paths4(pradii, true)
	dress_road("town", [fountain / T, start / T, shop / T, merchant / T, smith / T, guide / T, redp / T, ex_n / T, ex_e / T, ex_s / T] + town.homes.map(func(h): return h / T))
	for k in rest_at.size(): _put_scene(rest[k % rest.size()], rest_at[k])
	declutter_paths()
	untangle()
	build_flow(start.x, start.y)

# 건물 그림 뒤(북쪽)에 가려지는 자리인지: 사람·물건을 둘 때 피한다
func behind_bld(p: Vector2) -> bool:
	for d in decor:
		var q: Vector2 = d.get("pos", Vector2(-9999, -9999))
		if d.kind == "bld":
			if absf(p.x - q.x) < 120 and p.y < q.y + 6 and p.y > q.y - 230: return true
		elif d.kind == "prop" and String(d.get("p", "")).substr(0, 3) in ["oak", "bir", "pin"]:      # 큰 나무 뒤도 가려진다
			if absf(p.x - q.x) < 70 and p.y < q.y + 10 and p.y > q.y - 200: return true
	return false

# ---------------- 토끼 동산(디아블로 카우 레벨) ----------------
# 크기는 늘 같고 모양만 매번 다름: 여러 갈래로 뻗은 너른 풀밭 + 군데군데 나무 섬. 둘레는 숲.
var open_cells: Array = []
var wild_ends: Array = []        # 필드 샛길 끝 공터(px)
var groves := {}                 # 필드 안 작은 숲 덩어리 칸(나무를 빽빽이)
# 묘지 꾸미기: 비석을 줄지어 세우고 마른 나무·등불·철문을 드문드문(풀밭 소품은 걷어냄)
func grave_dress() -> void:
	decor = decor.filter(func(d): return not (d.kind == "bld" and String(d.get("id", "")).begins_with("nat_flower")))
	var gy := 5 * T
	while gy < (MH - 5) * T:
		var gx := 5 * T
		while gx < (MW - 5) * T:
			var h := hash2(int(gx), int(gy)) % 100
			var c: int = 1 if h < 34 else (0 if h < 42 else (3 if h < 47 else (2 if h < 50 else -1)))
			var p := Vector2(gx + (h % 7 - 3) * 5.0, gy + (h % 5 - 2) * 5.0)
			gx += 176.0
			if c < 0 or p.distance_to(start) < 130.0 or hits(p.x, p.y, 30.0): continue
			decor.append({kind = "bld", id = "sp_f11_%d" % c, pos = p, s = [1.2, 1.05, 1.1, 1.0][c]})
			obst.append({x = p.x, y = p.y - 4, r = [16.0, 28.0, 20.0, 9.0][c]})
		gy += 150.0

# ================= 묘지(본야드) 전용 맵 =================
# 가운데 등불 광장(천사상) · 북쪽 예배당 · 옛 무덤 줄 · 마른 나무 언덕 · 파헤친 무덤 · 무너진 터 · 남쪽 철문
# 몰려오는 적과 싸우는 곳이므로 걸리는 것은 구역 둘레에만, 무덤 사이는 네 칸 이상 비움
func _gp(id: String, x: float, y: float, sc := 1.0, r := 0.0, fl := false) -> bool:
	if at(int(x), int(y)) != 0 or path_v(Vector2(x, y) * T) > 120: return false
	scene.append([id, Vector2(x, y), sc, fl])
	if r > 0: obst.append({x = x * T, y = y * T - 4, r = r})
	return true
func _gd(id: String, x: float, y: float, size: float, rot := 9.0) -> void:
	flats.append([id, Vector2(x, y), size, rnd(-.35, .35) if rot > 8 else rot])

func gen_grave() -> void:
	_reset(); floor_no = 150
	var B := 4
	_dig_rect(Vector2(7, 9), Vector2(MW - 9, MH - 8), 5.0, B)
	# 가장자리를 네모난 만(灣)으로 들이고 내서 한 장짜리 네모로 안 보이게
	for q in [[24, 7, 7, 3], [58, 8, 6, 3], [6, 24, 2, 6], [MW - 8, 40, 2, 7], [30, MH - 8, 7, 3], [62, MH - 7, 6, 3]]:
		_dig_rect(Vector2(q[0] - q[2], q[1] - q[3]), Vector2(q[0] + q[2], q[1] + q[3]), 2.4, B)
	for q in [[11, 32, 3, 2], [33, 10, 3, 2], [51, 53, 3, 3], [73, 24, 3, 2]]:
		for j in range(q[1] - q[3], q[1] + q[3] + 1):
			for i in range(q[0] - q[2] - 3, q[0] + q[2] + 1):
				if i < 14 or i > MW - 15 or j < 13 or j > MH - 14: map[j * MW + i] = 1
	_nibble_edges(B)
	open_cells = []
	for j in MH:
		for i in MW:
			if map[j * MW + i] == 0: open_cells.append(Vector2i(i, j))
	rooms.append(_room(6, 8, MW - 14, MH - 15, true)); seen.fill(1)
	var fx: bool = randf() < .5                      # 판마다 좌우가 뒤집혀 늘 같은 자리가 아니게
	var X := func(x: float) -> float: return MW - x if fx else x
	var C := Vector2(41, 31)
	start = Vector2(C.x, C.y + 3.2) * T
	var path := PackedByteArray(); path.resize(MW * MH); path.fill(0)
	town = {x0 = 7, y0 = 7, w = MW - 14, h = MH - 14, path = path, cx = int(C.x), cy = int(C.y), meadow = true, grave = true}
	# 길: 광장에서 예배당·철문·동서로, 그리고 각 구역으로 갈라지는 샛길
	var L: Array = [[[7, 34], [22, 34], [22, 31], [41, 31], [59, 31], [59, 27], [75, 27]], [[41, 12], [41, 31], [41, 43], [47, 43], [47, 56]],
		[[22, 34], [22, 18], [15, 18]], [[59, 31], [59, 45], [66, 45]], [[22, 33], [22, 46], [16, 46]], [[59, 27], [59, 16], [65, 16]]]
	paths = []
	for l in L:
		var c: Array = []
		for q in l: c.append(Vector2(X.call(q[0]), q[1]))
		paths.append(_meander(_resample(_fillet(c, 3.2, .8), .5), .8))
	plazas = [[C + Vector2(0, .4), Vector2(6.2, 4.6)], [Vector2(X.call(41.0), 13.2), Vector2(4.6, 1.9)]]
	_paint_paths4([1.7, 1.7, 1.0])
	scene = []; flats = []; scene_at = []
	# 0) 낙엽 쌓인 맨땅: 풀밭이 한 장짜리 카펫으로 안 보이게(구역마다 넓게, 나머지는 드문드문)
	for q in [[15, 20], [66, 16], [70, 20], [16, 47], [22, 49], [67, 45], [71, 49], [41, 16], [31, 24], [52, 38], [30, 40], [50, 22]]:
		var lp := Vector2(X.call(float(q[0])) + rnd(-1, 1), q[1] + rnd(-1, 1))
		for t in 12:
			if path_near(lp * T, 2.6 * T) < 40: break
			lp += Vector2(rnd(-2.5, 2.5), rnd(-2.5, 2.5))
		if path_near(lp * T, 2.0 * T) < 60: _gd("dec_g_leaf%d" % (randi() % 2), lp.x, lp.y, rnd(2.6, 3.6), rnd(0, TAU))
	# 1) 광장: 천사상과 촛불, 네 귀퉁이 등불
	scene.append(["sp_d09_2", C + Vector2(0, -.6), 1.35, false]); obst.append({x = C.x * T, y = (C.y - .6) * T - 6, r = 24.0})
	_gd("dec_d09_0", C.x, C.y + .6, 2.0, 0.0); _gd("dec_f11_1", C.x - 1.5, C.y + .1, 1.0); _gd("dec_f11_1", C.x + 1.5, C.y + .2, .9); _gd("dec_d09_2", C.x + 1.0, C.y + .9, .8); _gd("dec_d09_7", C.x - .8, C.y + 1.0, 1.0)
	for q in [Vector2(-7.4, -4.6), Vector2(7.4, -4.6), Vector2(-7.4, 5.4), Vector2(7.4, 5.4)]: _gl(C + q)
	# 2) 예배당: 북쪽 끝, 양옆에 천사상 대신 마른 나무와 등불
	var cx: float = 41
	scene.append(["ent_crypt", Vector2(cx, 10.6), 1.55, false])
	for k in range(-4, 5): obst.append({x = (cx + k) * T, y = 9.9 * T, r = 20.0})
	for sd in [-1.0, 1.0]:
		_gl(Vector2(cx + sd * 5.4, 13.0)); _gp("nat_deadtree_a", cx + sd * 8.2, 11.6, 1.05, 14.0, sd > 0)
		_gp("spare_prop_t2_tombstone", cx + sd * 6.8, 14.6, 1.25, 11.0); _gp("sp_d09_1", cx + sd * 4.2, 11.6, .9, 9.0)
	# 3) 옛 무덤: 줄 맞춘 비석, 사이마다 마른 꽃과 촛불. 몇은 기울거나 깨짐
	for r in 3:
		for c in 4:
			var gx: float = X.call(9.6 + c * 4.0 + (r % 2) * .7); var gy: float = 14.4 + r * 4.6 + (1.6 if r > 0 else 0.0)
			if path_near(Vector2(gx, gy + 1.2) * T, 1.0 * T) > 60: continue
			var h := randi() % 10
			if h == 0: _gd("dec_f11_5", gx, gy, 1.7); continue
			if _gp("spare_prop_t2_tombstone" if h < 7 else "sp_f11_1", gx, gy, rnd(1.2, 1.4) if h < 7 else 1.1, 12.0, randf() < .5):
				_gd("dec_g_mound%d" % (randi() % 2), gx, gy + 1.25, 2.05, rnd(-.06, .06))
				if h % 3 == 0: _gd("dec_f11_1", gx + .7, gy + .5, .7)
				elif h % 3 == 1: _gd("dec_d09_7", gx - .4, gy + .7, .8)
	_gp("nat_deadtree_b", X.call(8.8), 20.6, 1.3, 11.0); _gp("sp_f11_0", X.call(26.4), 14.0, 1.3, 12.0)
	# 4) 마른 나무 언덕
	for q in [["nat_deadtree_a", 63.0, 12.6, 1.25, 15], ["nat_deadtree_a", 71.6, 14.8, 1.1, 14], ["nat_deadtree_b", 67.8, 11.4, 1.5, 11], ["nat_deadtree_b", 73.0, 20.6, 1.4, 11], ["sp_f11_0", 64.6, 21.4, 1.4, 13],
			["nat_rock_c", 68.8, 13.2, 1.1, 13], ["nat_rock_a", 72.6, 17.6, 1.0, 14], ["nat_log", 67.0, 20.0, 1.0, 14], ["nat_stump", 62.2, 18.4, .9, 9], ["nat_rock_b", 61.6, 13.6, .9, 9]]:
		_gp(q[0], X.call(q[1]), q[2], q[3], float(q[4]), fx)
	_gd("dec_f11_7", X.call(66.0), 14.4, 1.8); _gd("dec_f11_4", X.call(70.0), 18.8, 2.0); _gd("dec_f11_2", X.call(68.4), 16.8, 1.2)
	# 5) 파헤친 무덤: 흙더미, 열린 관, 흩어진 뼈
	for q in [[11.4, 43.6], [16.6, 42.6], [12.6, 49.4], [18.8, 50.0], [24.6, 47.6]]:
		var gx: float = X.call(q[0]); var gy: float = q[1]
		if not _gp("spare_prop_t2_tombstone" if randf() < .6 else "sp_f11_1", gx, gy - 1.3, 1.25, 11.0): continue
		_gd("dec_g_pit" if randf() < .75 else "dec_g_mound0", gx, gy + .5, 2.2, rnd(-.07, .07)); _gd("dec_g_mound1", gx + 1.9, gy + .4, 1.6, rnd(-.3, .3))
		var k := randi() % 3
		if k == 0: _gp("spare_prop_t2_coffin", gx - 1.5, gy + 1.0, .95, 14.0, randf() < .5)
		elif k == 1: _gd("dec_d09_3", gx, gy + .2, 1.9)
		else: _gd("dec_d09_1", gx, gy + .3, 1.6)
	_gp("sp_d09_1", X.call(21.6), 43.6, 1.1, 9.0); _gd("dec_d09_5", X.call(14.4), 46.6, 1.1); _gp("prop_skeleton_lying", X.call(20.8), 47.4, .8)
	# 6) 무너진 터
	for q in [["prop_pillar_broken", 63.4, 41.4, 1.05, 14], ["prop_pillar", 69.0, 41.2, 1.05, 14], ["prop_pillar_broken", 73.2, 45.8, 1.0, 14], ["prop_pillar", 63.2, 50.4, 1.0, 14], ["prop_ruin_wall", 66.4, 40.6, 1.0, 16],
			["prop_rubble", 71.6, 48.8, 1.0, 11], ["prop_rubble", 65.4, 48.6, .8, 9], ["spare_prop_t2_coffin", 69.8, 50.8, 1.0, 15], ["prop_ritual_altar", 68.4, 45.4, .9, 18]]:
		_gp(q[0], X.call(q[1]), q[2], q[3], float(q[4]), fx)
	_gd("dec_d09_2", X.call(66.8), 46.6, 1.0); _gd("dec_f11_5", X.call(71.0), 43.4, 1.6); _gd("dec_d09_4", X.call(64.6), 45.0, 1.6)
	# 7) 남쪽 철문
	var gxx: float = X.call(47.0)
	for sd in [-1.0, 1.0]: scene.append(["sp_f11_2", Vector2(gxx + sd * 2.9, 52.4), 1.25, sd > 0]); obst.append({x = (gxx + sd * 2.9) * T, y = 52.3 * T, r = 14.0}); _gl(Vector2(gxx - 5.0, 51.6)); _gl(Vector2(gxx + 5.0, 51.6))
	# 8) 길가: 등불과 홀로 선 무덤을 번갈아(간격은 고르지 않게)
	for pi in paths.size():
		var pl: PackedVector2Array = paths[pi]; var k := ri(14, 20); var sd := 1.0; var n := pi
		while k < pl.size() - 8:
			var d: Vector2 = (pl[k + 2] - pl[k - 2]).normalized(); var p: Vector2 = pl[k] + Vector2(-d.y, d.x) * sd * rnd(3.0, 3.8)
			if _gfree(p, 3.4):
				if n % 3 == 0: _gl(p)
				elif n % 3 == 1:
					if _gp("spare_prop_t2_tombstone", p.x, p.y, 1.25, 11.0): _gd("dec_g_mound%d" % (randi() % 2), p.x, p.y + 1.25, 1.9, 0.0); _gd("dec_f11_1", p.x + .7, p.y + .3, .75)
				else: _gp(["sp_f11_0", "nat_rock_a", "nat_stump", "sp_f11_3"][randi() % 4], p.x, p.y, 1.05, 10.0)
				n += 1; sd = -sd
			k += ri(12, 19)
	# 9) 마른 풀 무더기: 길섶과 무덤 둘레에만 뭉쳐서
	for k in 46:
		var c: Vector2 = Vector2(open_cells[randi() % open_cells.size()]) + Vector2(.5, .5)
		if c.distance_to(C) < 8.0: continue
		for m in ri(3, 6):
			var p := c + Vector2(rnd(-1.5, 1.5), rnd(-.9, .9))
			if at(int(p.x), int(p.y)) == 0 and path_v(p * T) < 90: scene.append([["nat_grass_c", "nat_grass_c", "nat_grass_b"][randi() % 3], p, rnd(.8, 1.25), randf() < .5])
	build_flow(start.x, start.y)
func _gl(p: Vector2) -> void:
	if at(int(p.x), int(p.y)) == 0: torches.append({pos = p * T, wall = false, lamp = true}); obst.append({x = p.x * T, y = p.y * T, r = 9.0})
func _gfree(p: Vector2, gap: float) -> bool:
	if at(int(p.x), int(p.y)) != 0 or path_v(p * T) > 60 or p.distance_to(start / T) < 8.0: return false
	for o in obst:
		if Vector2(o.x, o.y).distance_to(p * T) < gap * T: return false
	return true

# ================= 지하 납골당 =================
# 벽으로 막힌 실내. 가운데 기둥 홀을 네 갈래 넓은 통로와 둥글게 도는 복도가 감싸고, 네 귀퉁이 방은 저마다 쓰임이 다름
# 막다른 곳이 없어 계속 돌며 싸울 수 있음. 가구는 벽에 붙이고 가운데는 비움
func gen_crypt() -> void:
	_reset(); floor_no = 150
	var H := Rect2i(26, 20, 30, 22)
	carve(H.position.x, H.position.y, H.size.x, H.size.y)
	carve(12, 11, 58, 6); carve(12, 45, 58, 6); carve(12, 11, 6, 40); carve(64, 11, 6, 40)      # 도는 복도
	carve(37, 16, 8, 5); carve(37, 41, 8, 5); carve(17, 27, 10, 8); carve(55, 27, 10, 8)          # 네 통로
	var R: Array = [Rect2i(6, 7, 17, 13), Rect2i(59, 7, 17, 13), Rect2i(6, 42, 17, 13), Rect2i(59, 42, 17, 13)]
	for q in R: carve(q.position.x, q.position.y, q.size.x, q.size.y)
	open_cells = []
	for j in MH:
		for i in MW:
			if map[j * MW + i] == 0: open_cells.append(Vector2i(i, j))
	for q in [H] + R: rooms.append(_room(q.position.x, q.position.y, q.size.x, q.size.y, true))
	seen.fill(1); start = Vector2(41, 34) * T
	# 가운데 홀: 기둥 두 줄, 가운데 천사상, 바닥 봉인
	for px in [30.5, 36.0, 46.0, 51.5]:
		for py in [25.4, 37.0]:
			var pp := Vector2(px, py) * T; pillars.append(pp); obst.append({x = pp.x, y = pp.y - 4, r = 17.0})
	_gd("dec_d09_0", 41, 30.6, 3.4, 0.0)
	_gp("sp_d09_2", 41, 29.6, 1.35, 24.0)
	for q in [[39.2, 30.0], [42.8, 30.1]]: _gd("dec_d09_2", q[0], q[1], 1.0)
	for q in [[33.2, 31.2], [48.8, 31.2]]: _gl(Vector2(q[0], q[1]))
	for q in [[27.4, 21.0], [54.6, 21.0]]: _gp("sp_d09_corner", q[0], q[1], .95, 13.0)
	for q in [[30.6, 20.9], [33.4, 20.9], [48.6, 20.9], [51.4, 20.9]]: _gp("sp_d09_0", q[0], q[1], .62, 14.0)
	for q in [[27.6, 40.6], [54.4, 40.6]]: _gp("prop_candle_stand", q[0], q[1], .9, 9.0)
	# 귀퉁이 방: 네 가지 쓰임을 판마다 섞어 배치
	var kinds := [0, 1, 2, 3]; kinds.shuffle()
	for k in 4:
		var q: Rect2i = R[k]; var x0: float = q.position.x; var y0: float = q.position.y; var cx: float = x0 + q.size.x / 2.0
		match kinds[k]:
			0:      # 관 안치실: 북쪽 벽을 따라 세운 석관
				for n in 5: _gp("sp_d09_0", x0 + 2.1 + n * 3.2, y0 + 1.1, .74, 16.0, n % 2 == 1)
				for n in 4: _gd("dec_d09_7" if n % 2 == 0 else "dec_d09_2", x0 + 3.7 + n * 3.2, y0 + 1.5, 1.0)
				_gd("dec_d09_3", cx + 3.0, y0 + 6.6, 1.8); _gd("dec_d09_0", cx, y0 + 6.0, 2.6, 0.0)
			1:      # 제사장: 제단과 붉은 진, 촛불
				_gd("prop_ritual_circle", cx, y0 + 5.6, 4.6, 0.0); _gp("prop_ritual_altar", cx, y0 + 1.7, 1.05, 24.0)
				for sd in [-1.0, 1.0]:
					_gp("prop_candle_stand", cx + sd * 3.0, y0 + 1.2, 1.0, 9.0); _gp("prop_ritual_candles", cx + sd * 5.0, y0 + 1.3, .7, 9.0); _gp("sp_d09_corner", cx + sd * 7.4, y0 + 1.0, .9, 13.0)
				_gd("dec_d09_5", cx + 1.6, y0 + 7.2, 1.0)
			2:      # 뼈 창고: 벽 밑에 쌓인 해골과 뼈
				for n in 7: _gp(["sp_d09_1", "prop_bones_b", "prop_bones_a"][n % 3], x0 + 1.6 + n * 2.3, y0 + rnd(.9, 1.4), [1.35, 1.1, 1.0][n % 3], 9.0)
				_gp("sp_d09_3", cx, y0 + .35, .72, 0.0)
				for n in 4: _gd("dec_d09_1", x0 + rnd(3, 14), y0 + rnd(4, 9), rnd(1.3, 1.8))
				_gp("prop_skeleton_lying", cx + 3.0, y0 + 5.0, .9)
			3:      # 무너진 방: 갈라진 벽에서 뻗은 뿌리와 돌무더기
				_gp("prop_ruin_wall", x0 + 4.0, y0 + 1.4, 1.0, 16.0); _gp("prop_rubble", x0 + 7.4, y0 + 1.3, 1.1, 12.0); _gp("prop_ruin_roots", x0 + 10.4, y0 + 1.2, 1.1, 9.0)
				_gp("prop_pillar_broken", x0 + 14.6, y0 + 1.6, 1.0, 14.0); _gp("spare_prop_t2_coffin", x0 + 13.0, y0 + 4.6, .95, 15.0)
				_gd("dec_d09_6", x0 + 8.0, y0 + 3.4, 2.0); _gd("dec_d09_4", x0 + 3.6, y0 + 4.2, 2.0); _gd("dec_d09_6", x0 + 13.4, y0 + 6.4, 1.6)
	# 복도 위쪽 벽: 해골 벽감 기둥·석관을 드문드문
	for q in [[27.0, 11.9], [55.0, 11.9], [27.0, 45.9], [55.0, 45.9]]: _gp("sp_d09_corner", q[0], q[1], .9, 13.0)
	for q in [[31.6, 11.9], [50.4, 11.9], [31.6, 45.9], [50.4, 45.9]]:
		if randf() < .75: _gp(["sp_d09_0", "sp_d09_1"][randi() % 2], q[0], q[1], [.62, 1.2][0], 13.0)
	# 벽 횃불: 북쪽 벽마다 고른 간격(소품 사이)
	for q in [[29.0, 20], [35.0, 20], [47.0, 20], [53.0, 20], [29.3, 11], [41.0, 11], [52.7, 11], [29.3, 45], [52.7, 45], [22.0, 27], [60.0, 27]]: torches.append({pos = Vector2(q[0], q[1]) * T, wall = true, lamp = false})
	for q in R:
		for dx in [3.75, 13.4]: torches.append({pos = Vector2(q.position.x + dx, q.position.y) * T, wall = true, lamp = false})
	for q in [[14.6, 31.0], [67.4, 31.0], [41.0, 48.0]]: _gl(Vector2(q[0], q[1]))
	build_flow(start.x, start.y)

# ================= 지옥 골짜기 =================
# 절벽으로 둘러싸인 긴 골짜기. 용암 강 두 줄기가 땅을 가르고, 식어서 굳은 자리(다리목)로만 건넘
# 용암 칸 = 2: 걸을 수 없지만 마법은 넘어감. 가운데 땅에는 불타는 봉인진
func gen_hell() -> void:
	_reset(); floor_no = 150
	var B := 4
	_dig_rect(Vector2(6, 12), Vector2(MW - 8, MH - 12), 2.5, B)
	for q in [[18, 11, 11, 4], [62, 11, 11, 4], [40, 9, 6, 3], [20, MH - 11, 12, 5], [60, MH - 11, 12, 5]]:
		_dig_rect(Vector2(q[0] - q[2], q[1] - q[3]), Vector2(q[0] + q[2], q[1] + q[3]), 1.8, B)
	rooms.append(_room(6, 8, MW - 14, MH - 15, true)); seen.fill(1)
	var fx: bool = randf() < .5
	var X := func(x: float) -> float: return MW - x if fx else x
	start = Vector2(41, 34) * T
	var pth := PackedByteArray(); pth.resize(MW * MH); pth.fill(0)
	town = {x0 = 7, y0 = 7, w = MW - 14, h = MH - 14, path = pth, cx = 41, cy = 31, meadow = true, grave = true, hell = true}
	# 용암 강: 북→남으로 굽이쳐 흐르는 두 줄기와 작은 웅덩이. 다리목(폭 6칸)에서 끊김
	var L: Array = [[[25, 1], [25, 13], [21, 20], [21, 31], [27, 41], [27, 61]], [[56, 1], [56, 14], [61, 22], [61, 33], [55, 42], [55, 61]]]
	var gaps: Array = [[21.0, 17.5], [21.0, 30.0], [27.0, 44.5], [61.0, 19.0], [61.0, 31.0], [55.0, 45.5]]
	paths = []; plazas = []
	for l in L:
		var c: Array = []
		for q in l: c.append(Vector2(X.call(q[0]), q[1]))
		var run := PackedVector2Array()      # 다리목에서 줄기를 끊음(끝이 둥글게 식음)
		for p in _meander(_resample(_fillet(c, 4.0, .8), .5), 1.3):
			var cut := false
			for g in gaps:
				if absf(p.y - g[1]) < 4.6 and absf(p.x - X.call(g[0])) < 9.0: cut = true
			if not cut: run.append(p)
			elif run.size() > 3: paths.append(run); run = PackedVector2Array()
			else: run = PackedVector2Array()
		if run.size() > 3: paths.append(run)
	for q in [[12, 36], [70, 40], [41, 13], [41, 50]]:
		var c := Vector2(X.call(q[0]) + rnd(-1, 1), q[1] + rnd(-.6, .6)); paths.append(PackedVector2Array([c - Vector2(1.4, 0), c - Vector2(.5, .2), c + Vector2(.5, .1), c + Vector2(1.3, 0)]))
	_paint_paths4([1.75], true)
	town.path.fill(0)
	for j in MH:
		for i in MW:
			if at(i, j) != 0: continue
			var c := Vector2(i + .5, j + .5) * T
			if path_v(c) > 118: map[j * MW + i] = 2
	open_cells = []
	for j in MH:
		for i in MW:
			if map[j * MW + i] == 0: open_cells.append(Vector2i(i, j))
	# 절벽 밑·골짜기 양옆: 굴러떨어진 바위로 반듯한 선을 가림
	for c in open_cells:
		var sd := 0
		if at(c.x - 1, c.y) == 1: sd = -1
		elif at(c.x + 1, c.y) == 1: sd = 1
		var so: bool = at(c.x, c.y + 1) == 1
		if (sd == 0 and not so) or randf() > (.62 if sd != 0 else .34): continue
		scene.append([["nat_rock_c", "nat_rock_c", "nat_rock_b"][randi() % 3], Vector2(c.x + .5 + sd * rnd(-.1, .18), c.y + rnd(.5, .95) + (.25 if so and sd == 0 else 0.0)), rnd(.75, 1.35), randf() < .5])
	# 1) 가운데 땅: 불타는 봉인진과 네 불그릇
	_gd("dec_g2_ring", 41, 31, 6.0, 0.0)
	for q in [Vector2(-6.4, -4.4), Vector2(6.4, -4.4), Vector2(-6.4, 5.2), Vector2(6.4, 5.2)]: _gf(Vector2(41, 31) + q)
	# 2) 북쪽: 지옥문(아치)과 사슬 감긴 돌기둥
	for sd in [-1.0, 1.0]: _gp("sp_g2_0", 41 + sd * 7.6, 17.4, 1.15, 17.0, sd > 0)
	# 3) 서·동 끝: 뼈밭과 붉은 수정밭(좌우 뒤집힘)
	for n in 9: _gp(["prop_bones_b", "sp_d09_1", "prop_bones_a"][n % 3], X.call(12.0 + rnd(-3.6, 3.6)), 20.0 + n * 1.1 + rnd(-.4, .4), rnd(1.0, 1.4), 9.0, randf() < .5)
	for q in [[70.4, 18.4, 1.15], [73.0, 22.6, .85], [67.6, 24.0, .8], [71.4, 28.4, 1.0], [66.8, 14.6, .7]]:
		_gp("sp_g2_crystal", X.call(q[0]), q[1], q[2] * 1.1, 13.0, randf() < .5); _gd("dec_g2_ember", X.call(q[0]) + 1.4, q[1] + .5, 1.2)
	# 4) 남쪽: 처형터(우리·사슬·무너진 기둥)와 옛 성소 폐허
	for q in [["prop_prison_cage", 14.4, 45.4, 1.15, 11], ["prop_prison_cage", 19.4, 49.2, 1.15, 11], ["prop_pillar_broken", 10.8, 48.8, 1.0, 14], ["sp_g2_0", 16.6, 53.0, .95, 15],
			["prop_ruin_wall", 66.0, 46.0, 1.05, 16], ["prop_pillar", 70.8, 46.8, 1.0, 14], ["prop_pillar_broken", 63.2, 50.4, 1.0, 14], ["prop_ritual_altar", 67.4, 50.6, .9, 18], ["prop_rubble", 71.6, 51.4, 1.0, 11]]:
		_gp(q[0], X.call(q[1]), q[2], q[3], float(q[4]), fx)
	# 5) 다리목마다 불그릇 한 쌍 — 멀리서도 건널 곳이 보이게
	for g in gaps:
		for sd in [-1.0, 1.0]: _gf(Vector2(X.call(g[0]) + sd * 3.6, g[1] - 3.3))
	# 6) 흩어진 것: 불탄 나무·바위·수정·갈라진 틈
	for k in 90:
		var c: Vector2 = Vector2(open_cells[randi() % open_cells.size()]) + Vector2(.5, .5)
		if c.distance_to(Vector2(41, 31)) < 9.0 or not _gfree(c, 3.6): continue
		var h := randi() % 10
		_gp("nat_deadtree_a" if h < 3 else ("nat_deadtree_b" if h < 4 else ("nat_rock_b" if h < 6 else ("nat_rock_c" if h < 8 else ("sp_g2_crystal" if h < 9 else "sp_d09_1")))), c.x, c.y, rnd(.8, 1.15) if h < 9 else 1.2, 12.0, randf() < .5)
	for k in 46:
		var c: Vector2 = Vector2(open_cells[randi() % open_cells.size()]) + Vector2(.5, .5)
		if path_v(c * T) < 40 and c.distance_to(Vector2(41, 31)) > 5.0: _gd(["dec_g2_crack", "dec_g2_crack", "dec_d09_1", "dec_g2_ember", "dec_d09_6"][randi() % 5], c.x, c.y, rnd(1.2, 2.2), rnd(0, TAU))
	build_flow(start.x, start.y)
func _gf(p: Vector2) -> void:      # 불그릇
	if at(int(p.x), int(p.y)) == 0 and path_v(p * T) < 110: torches.append({pos = p * T, wall = false, lamp = true, bowl = true}); obst.append({x = p.x * T, y = p.y * T - 4, r = 11.0})

func gen_meadow() -> void:
	_reset(); floor_no = 150
	var B := 4
	# 무작위로 걷는 일꾼 여럿이 둥글게 파 나간다(서로 이어지게 같은 자리에서 출발)
	var c0 := Vector2i(ri(B + 8, MW - B - 9), ri(B + 8, MH - B - 9))
	var pts: Array = [c0]
	var target := int((MW - 2 * B) * (MH - 2 * B) * .5)
	var dug := 0; var guard := 0
	while dug < target and guard < 4000:
		guard += 1
		var p: Vector2i = pts[randi() % pts.size()]
		var a := randf() * TAU; var L := ri(4, 9)
		var q := Vector2i(clampi(p.x + int(cos(a) * L), B + 3, MW - B - 4), clampi(p.y + int(sin(a) * L), B + 3, MH - B - 4))
		var r := rnd(2.2, 4.6)
		for jj in range(int(q.y - r) - 1, int(q.y + r) + 2):
			for ii in range(int(q.x - r) - 1, int(q.x + r) + 2):
				if ii <= B or jj <= B or ii >= MW - B - 1 or jj >= MH - B - 1: continue
				if Vector2(ii - q.x, jj - q.y).length() < r and map[jj * MW + ii] == 1:
					map[jj * MW + ii] = 0; dug += 1
		pts.append(q)
	# 둘레를 부드럽게(세포 자동자 두 번)
	for it in 2:
		var nm := map.duplicate()
		for j in range(1, MH - 1):
			for i in range(1, MW - 1):
				var n := 0
				for dv in DIR8:
					if at(i + dv.x, j + dv.y) == 1: n += 1
				if map[j * MW + i] == 1 and n <= 3: nm[j * MW + i] = 0
				elif map[j * MW + i] == 0 and n >= 6: nm[j * MW + i] = 1
		map = nm
	# 나무 섬(몇 칸짜리 숲 덩어리) — 넓은 곳에만
	for k in ri(8, 13):
		var ci := ri(B + 4, MW - B - 5); var cj := ri(B + 4, MH - B - 5)
		var ok := true
		for dj in range(-3, 4):
			for di in range(-3, 4):
				if at(ci + di, cj + dj) != 0: ok = false
		if not ok or Vector2(ci - c0.x, cj - c0.y).length() < 6: continue
		for dj in range(0, ri(1, 3)):
			for di in range(0, ri(1, 3)): map[(cj + dj) * MW + ci + di] = 1
	# 출발점에서 닿는 곳만 남기기
	var st := c0
	if map[st.y * MW + st.x] == 1:
		for j in MH:
			for i in MW:
				if map[j * MW + i] == 0: st = Vector2i(i, j)
	var reach := PackedByteArray(); reach.resize(MW * MH); reach.fill(0)
	var q2: Array = [st]; reach[st.y * MW + st.x] = 1
	while q2.size():
		var c: Vector2i = q2.pop_back()
		for dv in DIR4:
			var n2: Vector2i = c + dv
			if at(n2.x, n2.y) == 0 and reach[n2.y * MW + n2.x] == 0:
				reach[n2.y * MW + n2.x] = 1; q2.append(n2)
	open_cells = []
	var mnx := MW; var mny := MH; var mxx := 0; var mxy := 0
	for j in MH:
		for i in MW:
			if map[j * MW + i] == 0 and reach[j * MW + i] == 0: map[j * MW + i] = 1
			elif map[j * MW + i] == 0:
				open_cells.append(Vector2i(i, j)); mnx = min(mnx, i); mny = min(mny, j); mxx = max(mxx, i); mxy = max(mxy, j)
	rooms.append(_room(mnx, mny, mxx - mnx + 1, mxy - mny + 1, true))
	seen.fill(1)
	start = Vector2((st.x + .5) * T, (st.y + .5) * T)
	var path := PackedByteArray(); path.resize(MW * MH); path.fill(0)
	town = {x0 = 7, y0 = 7, w = MW - 14, h = MH - 14, path = path, cx = st.x, cy = st.y, meadow = true}
	# 꽃·풀·바위
	const PL := ["flower1", "flower2", "fern1", "leaf1", "grass1", "grass3", "rock1", "shrub1", "flower1", "grass1"]
	for k in 90:
		var c: Vector2i = open_cells[randi() % open_cells.size()]
		var p := Vector2((c.x + rnd(.1, .9)) * T, (c.y + rnd(.1, .9)) * T)
		if p.distance_to(start) < 90: continue
		decor.append({kind = "prop", p = pick(PL), pos = p, s = .8})
	# 화톳불 몇 개(달빛 아래 붉게)
	for k in 7:
		var c: Vector2i = open_cells[randi() % open_cells.size()]
		var p := Vector2((c.x + .5) * T, (c.y + .5) * T)
		if not hits(p.x, p.y, 20): torches.append({pos = p, wall = false, lamp = true}); obst.append({x = p.x, y = p.y, r = 12.0})
	build_flow(start.x, start.y)

# 길 가운데 선(paths, 칸 좌표)을 흔들고 폭을 울퉁불퉁하게 한 뒤, 바닥 그림을 섞는 마스크(pmask, 칸당 4×4)에 칠한다
# radii: 길마다 기본 반지름(칸). 모자라면 마지막 값. 마스크 가운데가 진한 칸은 town.path 로도 표시
# 돌·벽돌로 깐 길(가장자리가 또렷하고 테두리 돌이 있음). 나머지는 흙길(풀이 살짝 섞임)
static func sp_id(ss: String, c: int) -> String: return "bld_bench" if ss == "f02" and c == 2 else "sp_%s_%d" % [ss, c]      # 벤치는 한 가지 그림으로 통일
const PAVED := ["f01", "f02", "f03", "f04", "f05", "f06", "f07", "f09"]
var plazas: Array = []       # 길이 넓어지는 작은 광장 [가운데, 반너비]
var extra_solid := 0
var scene: Array = []        # 세우는 그림 [이름, 칸 좌표, 크기, 뒤집기]
var scene_at: Array = []; var scene_keys: Array = []
var flats: Array = []        # 바닥에 까는 그림 [이름, 칸 좌표, 크기, 각도]
# 몇 걸음마다 새 값으로 천천히 옮겨 가는 수열(물결처럼 되풀이되지 않게: 머물다 → 옮기고 → 머묾)
static func _steps(n: int, lo: int, hi: int, a: float, b: float, ease_n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array(); var cur := rnd(a, b); var nxt := cur; var hold := ri(lo, hi); var t := 0
	for k in n:
		if t >= hold + ease_n: cur = nxt; hold = ri(lo, hi); t = 0
		if t == hold:
			for z in 6:
				nxt = rnd(a, b)
				if absf(nxt - cur) > (b - a) * .3: break
		out.append(cur if t < hold else lerpf(cur, nxt, smoothstep(0.0, 1.0, float(t - hold) / ease_n))); t += 1
	return out
# 직각 틀은 두고, 길 가운데 선만 사람이 걸어 다닌 것처럼 이쪽저쪽으로 비켜 가게
func _meander(pl: PackedVector2Array, amp: float) -> PackedVector2Array:
	var n := pl.size()
	if n < 16: return pl
	var off := _steps(n, 6, 15, -amp, amp, 9); var out := PackedVector2Array()
	for k in n:
		var d: Vector2 = (pl[mini(n - 1, k + 6)] - pl[maxi(0, k - 6)]).normalized()
		out.append(pl[k] + Vector2(-d.y, d.x) * off[k] * smoothstep(0.0, 9.0, float(mini(k, n - 1 - k))))
	return out

# ---------------- 길가 장면 ----------------
# [그림, dx, dy(칸, 아래가 앞), 크기, 막힘 반지름(0=지나감)] · 이름이 dec_ 로 시작하면 바닥에 깖(크기=칸)
const SC := {
	bench = [["bld_bench", 0, 0, .8, 14], ["bld_lamp", 2.1, -.3, .9, 8], ["nat_flower_a", -1.9, .1, .8, 0], ["nat_flower_b", -1.4, .7, .7, 0], ["nat_grass_b", 1.5, .7, .7, 0], ["dec_f02_0", .2, 1.1, 1.3]],
	flowers = [["nat_flower_a", -1.6, -.5, .95, 0], ["nat_flower_b", -.6, -.8, 1.0, 0], ["nat_flower_a", .5, -.6, .9, 0], ["nat_flower_c", 1.4, -.4, .9, 0], ["nat_flower_b", -1.1, .2, .85, 0], ["nat_flower_c", -.1, .1, .95, 0], ["nat_flower_a", .9, .3, .85, 0], ["nat_flower_b", 1.9, .3, .75, 0], ["nat_grass_a", -2.1, .4, .8, 0], ["nat_bush_b", 2.3, -.7, .8, 0], ["dec_f07_5", -.4, .9, 1.2]],
	meadow = [["nat_flower_a", -2.6, -.7, .8, 0], ["nat_flower_a", -1.9, -.9, .9, 0], ["nat_flower_b", -1.2, -.7, .9, 0], ["nat_flower_a", -.5, -1.0, .8, 0], ["nat_flower_b", .2, -.8, .95, 0], ["nat_flower_b", .9, -1.0, .8, 0], ["nat_flower_c", 1.7, -.7, .85, 0], ["nat_flower_c", 2.4, -.9, .8, 0], ["nat_flower_a", -2.2, 0, .85, 0], ["nat_flower_b", -1.5, .2, .9, 0], ["nat_flower_a", -.8, 0, .9, 0], ["nat_flower_c", -.1, .2, .85, 0], ["nat_flower_b", .6, 0, .9, 0], ["nat_flower_c", 1.3, .2, .9, 0], ["nat_flower_a", 2.0, 0, .85, 0], ["nat_flower_b", -.4, .9, .7, 0], ["nat_flower_a", 1.0, .9, .7, 0], ["nat_bush_a", 2.9, .2, .85, 10], ["nat_stump", -3.0, .4, .8, 9]],
	log = [["nat_log", 0, 0, 1.0, 16], ["nat_mushroom_a", -1.5, .3, .8, 0], ["nat_mushroom_a", 1.2, .5, .6, 0], ["nat_stump", 1.9, -.4, .85, 10], ["nat_grass_b", -.6, .6, .8, 0], ["nat_bush_c", -2.1, -.4, .75, 0], ["dec_f01_0", .4, 1.2, 1.4]],
	cart = [["bld_cart", 0, 0, 1.0, 18], ["prop_crate_a", 1.8, -.2, .8, 13], ["prop_barrel_a", 2.5, .3, .8, 11], ["prop_sack_a", 1.4, .7, .75, 0], ["prop_sack_b", -1.7, .4, .75, 0], ["nat_grass_c", -2.2, -.2, .8, 0], ["dec_f04_3", .3, 1.2, 1.2]],
	well = [["bld_well", 0, 0, 1.0, 20], ["bld_flowerpot", -1.7, .1, .8, 9], ["prop_jar_a", 1.5, .2, .75, 9], ["prop_prison_bucket", 1.0, .8, .7, 0], ["nat_flower_c", -2.3, .5, .75, 0], ["dec_f04_4", -.4, 1.2, 1.5]],
	rocks = [["nat_rock_c", -.5, -.4, 1.0, 14], ["nat_rock_a", .9, 0, 1.0, 15], ["nat_rock_b", -1.6, .3, .9, 12], ["nat_flower_c", .1, .6, .85, 0], ["nat_grass_a", 1.8, .4, .9, 0], ["nat_grass_c", -.8, .8, .8, 0], ["nat_mushroom_b", -2.2, .7, .6, 0]],
	pond = [["dec_pond", 0, .1, 3.0], ["nat_grass_a", -1.5, -.4, 1.0, 0], ["nat_grass_a", 1.4, -.5, .9, 0], ["nat_grass_b", -.4, -.9, .9, 0], ["nat_flower_b", 1.8, .4, .7, 0], ["nat_rock_b", -1.9, .5, .7, 9], ["nat_mushroom_b", .8, -1.0, .6, 0]],
	camp = [["nat_log", -1.7, .1, .8, 13], ["nat_stump", 1.6, .3, .85, 10], ["dec_f06_0", 0, .4, 1.5], ["prop_brazier", 0, .2, .7, 10], ["prop_sack_b", 2.3, -.4, .75, 0], ["prop_crate_b", 1.3, -.9, .75, 12], ["prop_jar_b", -.9, -.8, .65, 0]],
	ruin = [["prop_pillar_broken", -1.5, -.2, .9, 13], ["prop_pillar", 1.5, -.3, .9, 13], ["prop_rubble", .2, .1, .8, 10], ["nat_bush_c", -.6, .6, .8, 0], ["nat_flower_a", 2.2, .5, .7, 0], ["dec_f05_3", -.1, 1.1, 1.3]],
	sign = [["bld_sign", 0, 0, 1.0, 8], ["nat_flower_a", -.9, .2, .8, 0], ["nat_flower_c", .8, .3, .75, 0], ["nat_rock_b", 1.5, -.1, .7, 9]],
	f01a = [["sp_f01_0", -1.8, 0, .8, 11], ["sp_f01_3", 0, 0, .8, 9], ["sp_f01_0", 1.8, 0, .8, 11], ["nat_flower_a", -.9, .3, .8, 0], ["nat_flower_a", .9, .3, .8, 0], ["dec_f01_6", .3, 1.2, .9]],
	f01b = [["sp_f01_2", -.9, 0, .8, 16], ["sp_f01_2", 1.0, 0, .8, 16], ["sp_f01_1", 2.4, .1, .8, 8], ["nat_flower_b", -1.4, .5, .8, 0], ["nat_flower_a", -.4, .6, .75, 0], ["nat_flower_b", .7, .6, .8, 0], ["dec_f01_2", 1.8, 1.0, 1.2]],
	f02a = [["sp_f02_3", 0, -.2, 1.1, 24], ["bld_bench", -2.7, .1, .85, 16], ["bld_bench", 2.7, .1, .85, 16], ["nat_flower_a", -1.4, .5, .85, 0], ["nat_flower_b", 1.4, .5, .85, 0], ["dec_f02_0", 0, 1.3, 1.6], ["dec_f02_0", -1.8, 1.1, 1.0]],
	f02b = [["sp_f02_1", 0, 0, .95, 0], ["sp_f02_0", -1.9, 0, .8, 11], ["sp_f02_0", 1.9, 0, .8, 11], ["nat_flower_b", -1.1, .4, .8, 0], ["nat_flower_a", 1.1, .4, .8, 0], ["dec_f02_0", 0, .8, 1.4]],
	f03a = [["sp_f03_0", -1.3, 0, .9, 0], ["sp_f03_0", 1.4, -.3, .9, 0], ["prop_sack_a", .1, .4, .7, 0], ["dec_f03_0", -.8, .9, 1.0], ["nat_flower_c", 2.6, .4, .7, 0]],
	f03b = [["dec_f03_4", 0, .3, 2.3], ["dec_f03_1", 1.5, .8, .8], ["sp_f03_2", -2.0, -.3, .85, 12], ["sp_f03_1", 1.8, -.6, .85, 12], ["nat_flower_a", 2.4, .1, .75, 0], ["dec_f03_2", -1.4, 1.0, 1.2]],
	f04a = [["sp_f04_2", -.4, 0, 1.0, 12], ["sp_f04_0", 1.8, .1, .85, 18], ["dec_f04_6", -.5, .7, 1.8], ["dec_f04_6", .5, 1.1, 1.1], ["bld_bench", -2.3, .3, .75, 13]],
	f04b = [["sp_f04_1", 0, 0, .9, 18], ["sp_f04_3", 2.1, .2, .9, 14], ["prop_barrel_b", -1.6, 0, .8, 11], ["prop_sack_b", -1.0, .6, .7, 0], ["dec_f04_3", .6, 1.1, 1.2], ["dec_f04_0", 1.5, 1.2, .8]],
	f05a = [["sp_f05_0", 0, 0, .95, 18], ["sp_f05_1", -2.1, 0, .8, 11], ["sp_f05_1", 2.1, 0, .8, 11], ["dec_f05_0", -.9, 1.0, 1.1], ["dec_f05_5", .8, 1.0, .9], ["nat_flower_b", -1.1, .4, .75, 0], ["nat_flower_b", 1.1, .4, .75, 0]],
	f05b = [["bld_bench", -.6, 0, .8, 14], ["sp_f05_2", 1.5, 0, .9, 13], ["sp_f05_3", -2.2, .1, .9, 9], ["dec_f05_6", .3, 1.0, 1.0], ["dec_f05_5", -1.1, .9, .8], ["nat_bush_c", 2.5, -.3, .8, 0]],
	f06a = [["sp_f06_2", -1.6, 0, .9, 13], ["sp_f06_0", .3, .1, .95, 12], ["sp_f06_1", 2.0, 0, .85, 9], ["dec_f06_1", -.5, .9, 1.3], ["dec_f06_3", 1.1, .9, 1.0], ["dec_f06_2", -1.9, 1.1, 1.0]],
	f06b = [["prop_lab_cauldron", 0, 0, .9, 15], ["sp_f06_3", 1.9, 0, .9, 12], ["prop_jar_broken", -1.4, .4, .75, 0], ["dec_f06_0", 0, .6, 1.8], ["dec_f06_1", -.9, 1.0, 1.1], ["prop_crate_b", -2.2, -.2, .8, 12]],
	f07a = [["sp_f07_0", 0, 0, 1.0, 14], ["nat_mushroom_b", -1.3, .3, .8, 0], ["nat_mushroom_a", 1.2, .4, .75, 0], ["sp_f07_2", 1.9, -.1, .9, 0], ["dec_f07_0", -1.6, .8, 1.5], ["nat_flower_a", -.5, .7, .75, 0]],
	f07b = [["sp_f07_1", 0, 0, .95, 16], ["sp_f07_3", 1.8, .1, .9, 11], ["bld_flowerpot", -1.7, .1, .8, 9], ["dec_f07_4", .5, 1.0, 1.1], ["dec_f07_7", -.9, .9, .9], ["nat_bush_a", 2.6, -.4, .8, 0]],
	f08a = [["sp_f08_0", 0, 0, .95, 10], ["sp_f08_1", -1.7, -.2, .85, 10], ["sp_f08_1", 1.7, -.2, .85, 10], ["sp_f08_1", -2.6, .3, .8, 10], ["dec_f08_2", -.8, .8, 1.3], ["dec_f08_2", .9, .8, 1.3], ["dec_f08_0", 2.3, .7, 1.1]],
	f08b = [["sp_f08_2", 0, 0, .95, 14], ["sp_f08_3", 1.6, .3, .85, 0], ["dec_f08_7", -1.2, .7, 1.1], ["dec_f08_4", .8, 1.0, .9], ["bld_cart", -2.3, -.2, .85, 15], ["nat_flower_b", 2.4, .1, .75, 0]],
	f09a = [["dec_f09_ring", 0, .5, 1.5], ["sp_f09_1", 0, -.4, 1.0, 17], ["sp_f09_3", -1.9, .1, .9, 12], ["sp_f09_3", 1.9, .1, .9, 12], ["dec_f09_2", .8, 1.2, .8]],
	f09b = [["sp_f09_2", -.5, 0, .9, 14], ["sp_f09_0", 1.6, -.1, .85, 8], ["sp_f09_3", -2.4, .1, .9, 12], ["dec_f09_7", .4, 1.0, .9], ["dec_f09_0", -1.2, 1.1, .8]],
	f10a = [["sp_f10_0", -1.2, 0, .95, 18], ["sp_f10_0", 1.6, 0, .95, 18], ["dec_f10_1", 0, 1.0, .7], ["bld_lamp", 3.0, .1, .85, 8], ["dec_f10_7", -2.2, 1.0, 1.0]],
	f10b = [["sp_f10_1", 0, 0, .9, 8], ["sp_f10_2", 1.4, .3, .9, 10], ["dec_f10_2", -1.0, .7, .7], ["dec_f10_3", .2, 1.2, 1.6], ["bld_bench", -2.3, -.1, .75, 13]],
}
const SC_COMMON := {town = ["bench", "flowers", "rocks", "log", "meadow", "pond"], f01 = ["meadow", "bench", "rocks", "flowers"], f02 = ["flowers", "bench", "pond", "meadow"], f03 = ["meadow", "bench", "well", "log"], f04 = ["cart", "well", "bench", "ruin"],
	f05 = ["meadow", "ruin", "bench", "rocks"], f06 = ["rocks", "camp", "log", "cart"], f07 = ["pond", "log", "meadow", "rocks"], f08 = ["cart", "well", "meadow", "log"], f09 = ["bench", "cart", "ruin", "well"], f10 = ["bench", "rocks", "camp", "cart"], f11 = ["ruin", "log", "rocks", "camp"]}

# 원본 그림에서 작게 그려진 소품은 사람 키에 맞게 키움
const UP := {sp_f02_3 = 2.0, sp_f02_2 = 1.5, sp_f03_1 = 1.5, sp_f03_2 = 1.35, sp_f04_0 = 1.3, sp_f04_3 = 1.35, sp_f05_2 = 1.5, sp_f05_3 = 1.4, sp_f06_0 = 1.5, sp_f06_3 = 1.5, sp_f07_1 = 1.5, sp_f07_2 = 1.6, sp_f07_3 = 1.6,
	sp_f08_3 = 1.5, sp_f09_2 = 1.5, sp_f09_3 = 1.5, sp_f10_0 = 1.2, sp_f10_2 = 1.5, nat_flower_a = 2.1, nat_flower_b = 2.1, nat_flower_c = 2.2, nat_grass_a = 1.4, nat_grass_b = 1.4, nat_grass_c = 1.5, nat_mushroom_a = 1.5, nat_mushroom_b = 1.5, prop_lab_cauldron = 1.4}
func _scene_fits(c: Vector2, big := false) -> bool:
	for j in range(-2 if not big else -3, 3):
		for i in range(-3, 4):
			var q := c + Vector2(i, j)
			if at(int(floor(q.x)), int(floor(q.y))) != 0: return false
			if j > -2 and path_v(q * T) > 60: return false
	return true
func _put_scene(key: String, c: Vector2) -> void:
	scene_at.append(c); scene_keys.append(key)
	# 자리 비우기: 먼저 흩뿌린 풀·바위·등불이 장면에 끼어들지 않게
	var box := Rect2((c - Vector2(3.4, 2.2)) * T, Vector2(6.8, 4.2) * T)
	decor = decor.filter(func(d): return not (d.kind in ["prop", "bld"] and box.has_point(d.pos)))
	torches = torches.filter(func(d): return not box.has_point(d.pos))
	obst = obst.filter(func(o): return not box.has_point(Vector2(o.x, o.y)))
	# 장면 바로 앞(화면 아래쪽)의 큰 나무는 잎이 장면을 덮으므로 뺌
	var gone: Array = []
	for d in decor:
		if d.kind == "prop" and String(d.p).left(4) in ["oak1", "oak2", "oak3", "oak4", "birc", "pine"] and absf(d.pos.x - c.x * T) < 3.0 * T and d.pos.y > c.y * T and d.pos.y < (c.y + 6.0) * T: gone.append(d)
	for d in gone:
		decor.erase(d); obst = obst.filter(func(o): return Vector2(o.x, o.y).distance_to(d.pos) > 6.0)
	var fl := -1.0 if randf() < .5 else 1.0
	for it in SC[key]:
		var p := c + Vector2(it[1] * fl, it[2])
		if String(it[0]).begins_with("dec_"): flats.append([it[0], p, float(it[3]), rnd(-.3, .3)]); continue
		if path_v(p * T) > 110: continue
		scene.append([it[0], p, float(it[3]) * UP.get(it[0], 1.0), fl < 0])
		if it[4] > 0: obst.append({x = p.x * T, y = p.y * T - 4, r = float(it[4])})
func dress_road(sname: String, keep: Array) -> void:
	scene = []; flats = []; scene_at = []
	var own: Array = []
	for k in ["a", "b"]:
		if SC.has(sname + k): own.append(sname + k)
	var com: Array = SC_COMMON.get(sname, ["flowers", "rocks"]).duplicate()
	var used: Array = []; var ok := func(c: Vector2, gap: float) -> bool:
		for q in used:
			if c.distance_to(q) < gap: return false
		for q in keep:
			if c.distance_to(q) < 5.5: return false
		return true
	# 1) 샛길 끝: 그 지역만의 큰 장면(가 볼 이유)
	for pi in range(1, paths.size() - extra_solid):
		var pl: PackedVector2Array = paths[pi]
		if pl.size() < 8 or own.is_empty(): continue
		var e: Vector2 = pl[-1]
		for o in [Vector2(0, -2.6), Vector2(2.6, -2.2), Vector2(-2.6, -2.2), Vector2(3.6, 0), Vector2(-3.6, 0)]:
			if _scene_fits(e + o) and ok.call(e + o, 7.0): used.append(e + o); _put_scene(own[pi % own.size()], e + o); break
	# 2) 길을 따라 몇 걸음마다, 좌우 번갈아
	var n := 0; var bag: Array = []
	for pi in paths.size() - extra_solid:
		var pl: PackedVector2Array = paths[pi]; var k := ri(10, 16); var side := 1.0 if randf() < .5 else -1.0
		while k < pl.size() - 8:
			var d: Vector2 = (pl[mini(pl.size() - 1, k + 4)] - pl[maxi(0, k - 4)]).normalized(); var nn := Vector2(-d.y, d.x)
			var done := false
			for sd in [side, -side]:
				for off in [3.7, 4.4, 5.2]:
					var c: Vector2 = pl[k] + nn * sd * (off + absf(nn.x) * 1.1)
					if not _scene_fits(c) or not ok.call(c, 7.5): continue
					if bag.is_empty(): bag = com + com + own; bag.shuffle()
					_put_scene(bag.pop_back(), c); used.append(c); done = true; side = -sd; n += 1; break
				if done: break
			k += ri(15, 22) if done else 4
	# 3) 길섶: 길 가장자리를 따라 풀·들꽃이 덩어리로 길 쪽으로 넘어옴
	var tuft: Array = {f06 = ["nat_grass_b", "nat_grass_c", "nat_grass_c", "nat_rock_b"], f09 = ["nat_grass_b", "nat_grass_b", "nat_flower_c"], f10 = ["nat_grass_c", "nat_grass_b", "nat_rock_b"], f11 = ["nat_grass_c", "nat_mushroom_b", "nat_rock_b"]}.get(sname, ["nat_grass_a", "nat_grass_b", "nat_grass_b", "nat_flower_a", "nat_flower_b", "nat_flower_c", "nat_grass_c"])
	for pi in paths.size() - extra_solid:
		var pl: PackedVector2Array = paths[pi]; var rv: PackedFloat32Array = path_r[pi]
		for sd in [-1.0, 1.0]:
			var den := _steps(pl.size(), 4, 14, -.35, .75, 3); var kind := 0
			for k in range(2, pl.size() - 2, 2):
				if k % 14 == 2: kind = randi() % tuft.size()
				if randf() > den[k]: continue
				var d: Vector2 = (pl[k + 2] - pl[k - 2]).normalized()
				var p: Vector2 = pl[k] + Vector2(-d.y, d.x) * sd * (rv[k] + rnd(.05, .75)) + Vector2(rnd(-.3, .3), rnd(-.2, .2))
				if at(int(p.x), int(p.y)) != 0 or path_v(p * T) > 175: continue
				var far := true
				for q in keep:
					if p.distance_to(q) < 2.2: far = false
				if far:
					var tn: String = tuft[kind] if randf() < .7 else tuft[randi() % tuft.size()]
					scene.append([tn, p, rnd(.7, 1.1) * (1.45 if tn.begins_with("nat_flower") else 1.0), randf() < .5])

func _paint_paths4(radii: Array, stone := false) -> void:
	path_r = []; var pv: bool = stone or sset in PAVED
	pmask = PackedByteArray(); pmask.resize(MW * MH * 16); pmask.fill(0)
	var W4 := MW * 4
	for pi in paths.size():
		var pl: PackedVector2Array = paths[pi]; var rad := PackedFloat32Array(); var r0: float = radii[mini(pi, radii.size() - 1)]
		var wv := _steps(pl.size(), 9, 19, .72, 1.38, 7)      # 넓어졌다 좁아졌다(몇 걸음마다 다른 폭)
		for k in pl.size():
			var tail: float = 1.0 if stone or pi == 0 else lerpf(1.0, .62, smoothstep(.45, 1.0, float(k) / pl.size()))      # 샛길은 끝으로 갈수록 흐려짐
			rad.append(r0 * wv[k] * tail)
		path_r.append(rad)
		for k in pl.size():
			var q: Vector2 = pl[k]; var rr: float = rad[k]
			for py in range(maxi(0, int((q.y - rr - 1) * 4)), mini(MH * 4, int((q.y + rr + 1) * 4) + 1)):
				for px in range(maxi(0, int((q.x - rr - 1) * 4)), mini(W4, int((q.x + rr + 1) * 4) + 1)):
					var d: float = Vector2((px + .5) / 4.0, (py + .5) / 4.0).distance_to(q)
					var v: int = int(clampf(.5 + (rr - d) / 1.6, 0.0, 1.0) * 255)      # .5 = 길 가장자리, 1.6칸에 걸쳐 0~1(셰이더가 거리로 씀)
					if v > pmask[py * W4 + px]: pmask[py * W4 + px] = v
	for pz in plazas:
		var c: Vector2 = pz[0]; var h: Vector2 = pz[1]
		for py in range(maxi(0, int((c.y - h.y - 1) * 4)), mini(MH * 4, int((c.y + h.y + 1) * 4) + 1)):
			for px in range(maxi(0, int((c.x - h.x - 1) * 4)), mini(W4, int((c.x + h.x + 1) * 4) + 1)):
				var q2 := (Vector2((px + .5) / 4.0, (py + .5) / 4.0) - c).abs() - h + Vector2(1.6, 1.6)
				var sd: float = q2.max(Vector2.ZERO).length() + minf(maxf(q2.x, q2.y), 0.0) - 1.6
				var v2: int = int(clampf(.5 - sd / 1.6, 0.0, 1.0) * 255)
				if v2 > pmask[py * W4 + px]: pmask[py * W4 + px] = v2
	for j in MH:
		for i in MW:
			if pmask[(j * 4 + 2) * W4 + i * 4 + 2] > 127 and at(i, j) == 0: town.path[j * MW + i] = 1

func _paint_paths(radii: Array) -> void:
	# 자로 그은 듯한 직선 대신: 길 가운데 선을 옆으로 살짝 흔들고, 폭도 울퉁불퉁하게
	path_r = []
	for pi in paths.size():
		var pl0w: PackedVector2Array = paths[pi]
		var ph1 := rnd(0, TAU); var ph2 := rnd(0, TAU); var ph3 := rnd(0, TAU)
		var wob := PackedVector2Array(); var rad := PackedFloat32Array()
		var base_r: float = float(radii[mini(pi, radii.size() - 1)]) if radii.size() else 1.0
		for k in pl0w.size():
			var a: Vector2 = pl0w[maxi(0, k - 2)]; var b: Vector2 = pl0w[mini(pl0w.size() - 1, k + 2)]
			var d: Vector2 = (b - a).normalized(); var n := Vector2(-d.y, d.x)
			var sx: float = k * .5
			var amp: float = minf(1.0, minf(k, pl0w.size() - 1 - k) / 6.0)       # 끝부분은 흔들지 않음
			wob.append(pl0w[k] + n * amp * (.38 * sin(sx * .29 + ph1) + .2 * sin(sx * .71 + ph2)))
			rad.append(base_r * (1.0 + .16 * sin(sx * .37 + ph3) + .09 * sin(sx * 1.13 + ph1) + .06 * sin(sx * 2.3 + ph2)))
		paths[pi] = wob; path_r.append(rad)
	pmask = PackedByteArray(); pmask.resize(MW * MH * 16); pmask.fill(0)
	for pi in paths.size():
		var pl: PackedVector2Array = paths[pi]
		var radv: PackedFloat32Array = path_r[pi]
		for k in pl.size():
			var q: Vector2 = pl[k]
			var rr: float = radv[k]
			var x0: int = int((q.x - rr - 1) * 4); var x1: int = int((q.x + rr + 1) * 4); var y0: int = int((q.y - rr - 1) * 4); var y1: int = int((q.y + rr + 1) * 4)
			for py in range(maxi(0, y0), mini(MH * 4, y1)):
				for px in range(maxi(0, x0), mini(MW * 4, x1)):
					var d: float = Vector2((px + .5) / 4.0, (py + .5) / 4.0).distance_to(q)
					# 가장자리 울퉁불퉁: 굵은 물결 + 잔 알갱이
					var nz: float = .22 * sin(px * .41 + py * .17) * sin(py * .33 - px * .12) + float(hash2(px, py) % 100) / 100.0 * .22 - .08
					var v: int = int(clampf((rr + nz - d) / .9, 0.0, 1.0) * 255)
					if v > pmask[py * MW * 4 + px]: pmask[py * MW * 4 + px] = v
	for j in MH:
		for i in MW:
			if pmask[(j * 4 + 2) * MW * 4 + i * 4 + 2] > 127 and at(i, j) == 0: town.path[j * MW + i] = 1

# 길 위 진열 정리(상식): 길 마스크 위에 놓인 화로·등불·의자·통·바위 같은 물건은 길 바로 옆(풀밭 가장자리)으로 옮기고,
# 옮길 자리가 없으면 뺀다. 작은 풀·꽃은 길 위에서 그냥 뺀다. 분수·가판대·마법진처럼 길 위가 제자리인 것은 그대로
func path_v(p: Vector2) -> int:
	if pmask.size() != MW * MH * 16: return 0
	var px := int(p.x / T * 4.0); var py := int(p.y / T * 4.0)
	if px < 0 or py < 0 or px >= MW * 4 or py >= MH * 4: return 0
	return pmask[py * MW * 4 + px]
# 물건 발치 둘레까지 길에 걸치는지(가운데 한 점만 보면 가장자리가 길을 덮음)
func path_near(p: Vector2, r: float) -> int:
	var m := path_v(p)
	for o in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r * .6), Vector2(0, -r * .6)]: m = max(m, path_v(p + o))
	return m
func _off_path(p: Vector2, r: float) -> Vector2:
	for d in range(16, 130, 8):
		for k in 16:
			var a: float = k * TAU / 16.0
			var q: Vector2 = p + Vector2(cos(a), sin(a) * .8) * d
			if path_v(q) < 30 and path_v(q + Vector2(r, 0)) < 30 and path_v(q - Vector2(r, 0)) < 30 and path_v(q + Vector2(0, r)) < 30 and not solid_at(q.x, q.y):
				return q
	return Vector2(-1, -1)
func _move_obst(o: Vector2, n: Vector2) -> void:
	for ob in obst:
		if absf(ob.x - o.x) < 3.0 and absf(ob.y - o.y) < 10.0: ob.x += n.x - o.x; ob.y += n.y - o.y
func _drop_obst(o: Vector2) -> void:
	for i in range(obst.size() - 1, -1, -1):
		if absf(obst[i].x - o.x) < 3.0 and absf(obst[i].y - o.y) < 10.0: obst.remove_at(i)
# ---- 물건끼리 겹침 정리: 화로가 벤치 위에, 상자가 의자 위에 올라가는 일을 없앤다 ----
const _SOFT := ["flower1", "flower2", "fern1", "leaf1", "grass1", "grass2", "grass3", "shrub1", "shrub2", "shrub3", "rock1", "rock2"]
func _lay_items() -> Array:
	# [decor 사전, 반지름] — 풀·꽃·덤불·나무(숲은 원래 겹침)는 빼고, 놓인 물건만
	var out: Array = []
	for d in decor:
		var k: String = d.get("kind", "")
		if not d.has("pos") or not k in ["model", "prop", "bld"]: continue
		var n: String = String(d.get("p", d.get("name", d.get("id", ""))))
		if k == "prop" and (n in _SOFT or n.begins_with("oak") or n.begins_with("pine") or n.begins_with("birch") or n.begins_with("foak") or n.begins_with("fpine")): continue
		var r := 22.0
		if k == "bld": r = 60.0 if n.begins_with("bld_house") or n.begins_with("bld_stall") or n.begins_with("bld_shop") else 30.0
		if n in ["fountain", "stall"]: r = 70.0
		out.append([d, r])
	return out
func _free_spot(p: Vector2, r: float, items: Array, skip) -> Vector2:
	for dist in range(24, 200, 12):
		for k in 16:
			var a: float = k * TAU / 16.0 + dist * .37
			var q: Vector2 = p + Vector2(cos(a), sin(a) * .8) * dist
			if solid_at(q.x, q.y) or path_near(q, r * .8) >= 40: continue
			var ok := true
			for it in items:
				if it[0] == skip: continue
				if (it[0].pos as Vector2).distance_to(q) < r + float(it[1]): ok = false; break
			if ok:
				for t in torches:
					if t == skip or t.get("wall", false): continue
					if (t.pos as Vector2).distance_to(q) < r + 20.0: ok = false; break
			if ok: return q
	return Vector2(-1, -1)
func untangle() -> void:
	var items := _lay_items()
	# 1) 바닥 등불·화로: 다른 물건과 겹치면 빈자리로
	for t in torches:
		if t.get("wall", false): continue
		var hit := false
		for it in items:
			if (it[0].pos as Vector2).distance_to(t.pos) < 20.0 + float(it[1]): hit = true; break
		if not hit: continue
		var q := _free_spot(t.pos, 20.0, items, t)
		if q.x >= 0: _move_obst(t.pos, q); t.pos = q
		else: t.pos = Vector2(-9999, -9999)
	# 길 위에 선 등불도 길가로
	if pmask.size() == MW * MH * 16:
		for t in torches:
			if t.get("wall", false) or path_near(t.pos, 16.0) < 60: continue
			var q := _free_spot(t.pos, 20.0, items, t)
			if q.x >= 0: _move_obst(t.pos, q); t.pos = q
			else: t.pos = Vector2(-9999, -9999)
	torches = torches.filter(func(t): return t.pos.x > -9000)
	# 1.5) 길 위에 남은 물건(나중에 놓인 것 포함) — 일부러 막은 돌무더기는 그대로
	if pmask.size() == MW * MH * 16:
		for it in items:
			var d: Dictionary = it[0]
			if d.get("block", false) or float(d.get("h", 0.0)) > .05 or (d.kind == "bld" and float(it[1]) >= 60.0): continue
			if path_near(d.pos, 18.0) >= 90:
				var q := _free_spot(d.pos, float(it[1]), items, d)
				if q.x >= 0: _move_obst(d.pos, q); d.pos = q
	# 2) 물건끼리: 뒤에 놓인 쪽을 비킨다(집·가게는 그대로)
	for j in items.size():
		var dj: Dictionary = items[j][0]; var rj: float = items[j][1]
		if dj.kind == "bld" and rj >= 60.0: continue
		for i in j:
			var di: Dictionary = items[i][0]
			if (di.pos as Vector2).distance_to(dj.pos) < (rj + float(items[i][1])) * .85:
				var q := _free_spot(dj.pos, rj, items, dj)
				if q.x >= 0: _move_obst(dj.pos, q); dj.pos = q
				break
const _CLUTTER := ["bones1", "bones2", "bones3", "bones4", "bones5", "skulls", "skeleton1", "skeleton2", "Book_5", "Scroll_2", "Rope_1", "Bag", "Pot_1", "Vase_2", "chain1", "Chain_Coil", "Bucket_Wooden_1", "Vase_Rubble_Medium", "Rock_Medium_1", "Rock_Medium_2", "Shield_Wooden", "CandleStick_Stand", "Crate_Wooden", "Crate_Metal", "dcrate1", "dcrate2", "Barrel"]
func untangle_rooms() -> void:
	for pass_i in 3: _untangle_rooms_once()
func _untangle_rooms_once() -> void:
	var items := _lay_items(); var drop := {}
	for j in items.size():
		var dj: Dictionary = items[j][0]
		if float(dj.get("h", 0.0)) > .05: continue
		for i in j:
			var di: Dictionary = items[i][0]
			if drop.has(di) or float(di.get("h", 0.0)) > .05: continue
			var dd: float = di.pos.distance_to(dj.pos); var lim: float = (float(items[i][1]) + float(items[j][1])) * .5
			if dd >= lim: continue
			var nj := String(dj.get("p", dj.get("name", ""))); var ni := String(di.get("p", di.get("name", "")))
			if nj == "Chair_1" and ni.begins_with("Table"):
				# 탁자에 박힌 의자: 탁자에서 바깥쪽으로 밀어냄
				var dv: Vector2 = (dj.pos - di.pos); if dv.length() < 1: dv = Vector2(0, 1)
				var q: Vector2 = di.pos + dv.normalized() * 40.0
				if not solid_at(q.x, q.y): _move_obst(dj.pos, q); dj.pos = q
				else: drop[dj] = true
			elif nj in _CLUTTER: drop[dj] = true
			elif ni in _CLUTTER: drop[di] = true
			else: drop[dj] = true
			break
	for d in drop.keys(): _drop_obst(d.pos)
	decor = decor.filter(func(d): return not drop.has(d))
# 개발용: 남은 겹침·길 위 물건 개수
func layout_issues() -> Dictionary:
	var items := _lay_items(); var ov := 0; var onp := 0; var tov := 0
	var det: Array = []
	for j in items.size():
		var dj: Dictionary = items[j][0]
		if float(dj.get("h", 0.0)) > .05: continue          # 탁자 위 소품(그림에 포함)
		if not dj.get("block", false) and not (dj.kind == "bld" and float(items[j][1]) >= 60.0) and pmask.size() == MW * MH * 16 and path_near(dj.pos, 18.0) >= 90:
			onp += 1; det.append("길:%s@%d,%d" % [dj.get("p", dj.get("name", dj.get("id", "?"))), int(dj.pos.x), int(dj.pos.y)])
		for i in j:
			var di: Dictionary = items[i][0]
			if float(di.get("h", 0.0)) > .05: continue
			# 진짜로 포개진 것만(가구 무리처럼 붙여 놓은 건 제외): 반지름 합의 절반보다 가까움
			if di.pos.distance_to(dj.pos) < (float(items[i][1]) + float(items[j][1])) * .5 and not (float(items[i][1]) >= 60.0 and float(items[j][1]) >= 60.0):
				ov += 1
				if det.size() < 6: det.append("겹침:%s+%s" % [di.get("p", di.get("name", di.get("id", "?"))), dj.get("p", dj.get("name", dj.get("id", "?")))])
	for t in torches:
		if t.get("wall", false): continue
		if pmask.size() == MW * MH * 16 and path_near(t.pos, 16.0) >= 60: onp += 1; det.append("등불:%d,%d" % [int(t.pos.x), int(t.pos.y)])
		for it in items:
			if (it[0].pos as Vector2).distance_to(t.pos) < 20.0 + float(it[1]): tov += 1
	return {overlap = ov, on_path = onp, torch_overlap = tov, det = det}

func declutter_paths() -> void:
	if pmask.size() != MW * MH * 16: return
	const SMALL := ["flower1", "flower2", "fern1", "leaf1", "grass1", "grass3"]
	var keep: Array = []
	for d in decor:
		var k: String = d.get("kind", "")
		if not k in ["model", "prop", "bld"] or not d.has("pos"): keep.append(d); continue
		if k == "bld" and String(d.get("id", "")).begins_with("bld_") and not String(d.id) in ["bld_well", "bld_cart", "bld_sign"]: keep.append(d); continue   # 집·가게는 그대로
		var p: Vector2 = d.pos
		if path_near(p, 22.0) < 90: keep.append(d); continue
		if k == "prop" and String(d.get("p", "")) in SMALL: continue          # 길 위 풀·꽃은 뺀다
		var q := _off_path(p, 14.0)
		if q.x < 0: _drop_obst(p); continue
		_move_obst(p, q); d.pos = q; keep.append(d)
	decor = keep
	for t in torches:
		if t.get("wall", false): continue
		var p: Vector2 = t.pos
		if path_near(p, 18.0) < 60: continue
		var q := _off_path(p, 18.0)
		if q.x >= 0: _move_obst(p, q); t.pos = q
		else: t.pos = Vector2(-9999, -9999)
	torches = torches.filter(func(t): return t.pos.x > -9000)

# ---------------- 스토리 필드: 디아블로식 넓은 야외 ----------------
# 가로로 길게 구불구불 이어지는 큰 길 + 옆으로 뻗은 샛길과 공터. 둘레는 들쭉날쭉(정사각형 아님)
var road_end := Vector2i(-1, -1)   # 필드: 큰 길이 오른쪽 끝으로 빠져나가는 칸(옆길 출구)
var ent_pos := Vector2i(-1, -1)    # 필드: 길 끝에서 북쪽 숲 가장자리에 붙은 건물·지하 입구 자리
func gen_wild(w := 190, h := 120, edge_exit := false, ent_exit := false) -> void:
	MW = w; MH = h
	_reset(); floor_no = 150
	var B := 4
	var dig = func(cx: float, cy: float, r: float) -> void:
		for jj in range(int(cy - r) - 1, int(cy + r) + 2):
			for ii in range(int(cx - r) - 1, int(cx + r) + 2):
				if ii <= B or jj <= B or ii >= MW - B - 1 or jj >= MH - B - 1: continue
				if Vector2(ii - cx, jj - cy).length() < r: map[jj * MW + ii] = 0
	# 큰 길: 왼쪽에서 오른쪽으로 가며 위아래로 크게 뱀처럼 굽이친다(맵 전체를 쓰게)
	var pts: Array = []
	var gentle := sset.begins_with("f")      # 스토리 필드: 지그재그 대신 완만하게 흐르는 길(킹덤러시 같은 자연스러운 굽이)
	var cols := ri(4, 5) if gentle else ri(5, 7)
	var ph := rnd(0, TAU); var amp: float = MH * rnd(.13, .19)
	if gentle:
		pts = _road4(Vector2(B + 11, rnd(MH * .4, MH * .62)), B, ent_exit); cols = pts.size() - 1
	else:
		for k in cols + 1:
			var x: float = lerp(B + 9.0, MW - B - 10.0, float(k) / cols) + rnd(-4, 4)
			var top: bool = k % 2 == 0
			var y: float = rnd(B + 9, MH * .38) if top else rnd(MH * .62, MH - B - 10)
			if k == 0 or k == cols: y = rnd(MH * .3, MH * .7)
			pts.append(Vector2(clampf(x, B + 9, MW - B - 10), y))
	var line: Array = []
	if gentle:
		for p in _fillet(pts, 4.5, .8): line.append(p)
		# 땅: 길 토막마다 네모 구역(모서리만 둥글게). 토막마다 폭이 조금씩 달라 한 줄로 쭉 뻗지 않음
		for k in cols:
			var a: Vector2 = pts[k]; var b: Vector2 = pts[k + 1]
			var m0 := Vector2(ri(6, 8), ri(5, 7)); var m1 := Vector2(ri(6, 8), ri(5, 7))
			_dig_rect(Vector2(minf(a.x, b.x), minf(a.y, b.y)) - m0, Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + m1, 2.6, B)
	for k in (0 if gentle else cols):
		var a: Vector2 = pts[k]; var b: Vector2 = pts[k + 1]
		var n := int(a.distance_to(b) * 1.2)
		var mid: Vector2 = (a + b) / 2 + Vector2(rnd(-12, 12), rnd(-8, 8))
		var p0: Vector2 = pts[maxi(0, k - 1)]; var p3: Vector2 = pts[mini(cols, k + 2)]
		for t in n:
			var f := float(t) / n
			var p: Vector2
			if gentle:
				# 캣멀롬: 점과 점 사이를 꺾임 없이 이어 부드럽게
				var f2 := f * f; var f3 := f2 * f
				p = .5 * ((2.0 * a) + (-p0 + b) * f + (2.0 * p0 - 5.0 * a + 4.0 * b - p3) * f2 + (-p0 + 3.0 * a - 3.0 * b + p3) * f3)
			else: p = a.lerp(mid, f).lerp(mid.lerp(b, f), f)      # 부드러운 곡선
			line.append(p)
			var r := 3.0 + 2.6 * (.5 + .5 * sin(p.x * .13 + p.y * .09)) + rnd(0, .8)
			dig.call(p.x, p.y, r)
	road_line = PackedVector2Array()
	for p in line: road_line.append(p + Vector2(.5, .5))
	branch_lines = []
	# 큰 길 양 끝을 맵 가장자리까지 뚫는다(들어온 길 · 다음 장으로 이어지는 옆길)
	road_end = Vector2i(-1, -1); ent_pos = Vector2i(-1, -1)
	if ent_exit:
		# 길 끝에서 위(북쪽)로 짧은 길을 내고, 숲 가장자리 앞 공터에 입구를 세운다
		var e: Vector2 = pts[cols]
		var top: int = B + 9
		for jj in range(top, int(e.y) + 1):
			for ii in range(int(e.x) - 2, int(e.x) + 3): map[jj * MW + ii] = 0
		if gentle: _dig_rect(Vector2(e.x - ri(8, 10), top - 3), Vector2(e.x + ri(8, 10), top + 9), 2.6, B)
		else: dig.call(e.x, top + 3.0, 7.0)
		ent_pos = Vector2i(int(e.x), top + 2)
	if edge_exit:
		for side in [0, 1]:
			var e: Vector2 = pts[0] if side == 0 else pts[cols]
			var x0: int = 1 if side == 0 else int(e.x); var x1: int = int(e.x) if side == 0 else MW - 2
			for ii in range(x0, x1 + 1):
				var yy: float = e.y + (0.0 if gentle else sin(ii * .21) * 1.5)
				for jj in range(int(yy) - 3, int(yy) + 4):
					if jj > 1 and jj < MH - 2: map[jj * MW + ii] = 0
			if side == 1: road_end = Vector2i(MW - 2, int(e.y + (0.0 if gentle else sin((MW - 2) * .21) * 1.5)))
	# 길가 넓은 공터
	plazas = []
	if gentle:
		# 꺾이는 곳 가운데 몇 군데를 네모 공터로 넓히고, 그중 두어 곳은 길도 작은 광장이 됨
		var ks: Array = range(1, cols); ks.shuffle()
		for n in mini(ks.size(), ri(4, 5)):
			var c: Vector2 = pts[ks[n]]; var hs := Vector2(ri(9, 13), ri(7, 10)); var of := Vector2(ri(-3, 3), ri(-2, 2))
			_dig_rect(c + of - hs, c + of + hs, 3.2, B)
			if n < 2: plazas.append([c + Vector2(.5, .5), Vector2(3.6, 3.0)])
	for k in (0 if gentle else ri(6, 9)):
		var p: Vector2 = line[randi() % line.size()]
		dig.call(p.x + rnd(-5, 5), p.y + rnd(-5, 5), rnd(6, 10))
	# 샛길: 길에서 옆으로 뻗어 막다른 공터(보물·이벤트 자리)
	var ends: Array = []
	for k in ri(5, 8):
		var p: Vector2 = line[ri(int(line.size() * .1), int(line.size() * .9))]
		var dir := Vector2(rnd(-.5, .5), pick([-1.0, 1.0])).normalized()
		var L := rnd(16, 34); var q := p
		var bl := PackedVector2Array(); bl.append(p + Vector2(.5, .5))
		if gentle:
			# 샛길: 큰길에서 직각으로 갈라져 나와(필요하면 한 번 직각으로 꺾여) 네모 공터로. 아직 안 판 땅으로만
			var c1 := p; var c2 := p; var found := false
			for t in 60:
				var sg := ri(0, cols - 1)
				if pts[sg].distance_to(pts[sg + 1]) < 12: continue
				var horiz: bool = absf(pts[sg].y - pts[sg + 1].y) < 1
				p = pts[sg].lerp(pts[sg + 1], rnd(.35, .65)).round()
				var d1: Vector2 = Vector2(0, pick([-1, 1])) if horiz else Vector2(pick([-1, 1]), 0)
				var d2: Vector2 = Vector2(pick([-1, 1]), 0) if horiz else Vector2(0, pick([-1, 1]))
				c1 = p + d1 * ri(15, 21); c2 = c1 + d2 * (ri(10, 15) if randf() < .55 else 0)
				if minf(c1.x, c2.x) < B + 9 or minf(c1.y, c2.y) < B + 8 or maxf(c1.x, c2.x) > MW - B - 10 or maxf(c1.y, c2.y) > MH - B - 9: continue
				var clear := true
				for j in range(int(minf(c1.y, c2.y)) - 5, int(maxf(c1.y, c2.y)) + 6):
					for i in range(int(minf(c1.x, c2.x)) - 6, int(maxf(c1.x, c2.x)) + 7):
						if at(i, j) == 0: clear = false
				if clear: found = true; break
			if not found: continue
			bl = PackedVector2Array(); bl.append(p + Vector2(.5, .5))
			for sgm in [[p, c1], [c1, c2]]:
				_dig_rect(sgm[0].min(sgm[1]) - Vector2(3, 3), sgm[0].max(sgm[1]) + Vector2(3, 3), 1.6, B)
			for fp in _fillet([p, c1, c2] if c1 != c2 else [p, c1], 2.4, .8): bl.append(fp + Vector2(.5, .5))
			_dig_rect(c2 - Vector2(ri(6, 9), ri(5, 7)), c2 + Vector2(ri(6, 9), ri(5, 7)), 2.6, B)
			q = c2; L = 0
		for t in int(L):
			q += dir; dir = dir.rotated(rnd(-.25, .25))
			if t % 2 == 1: bl.append(q + Vector2(.5, .5))
			q.x = clampf(q.x, B + 8, MW - B - 9); q.y = clampf(q.y, B + 8, MH - B - 9)
			dig.call(q.x, q.y, rnd(2.6, 4.2))
		if not gentle: dig.call(q.x, q.y, rnd(6, 9))
		ends.append(q); branch_lines.append(bl)
	if gentle: _nibble_edges(B)
	# 둘레 다듬기
	for it in 1:
		var nm := map.duplicate()
		for j in range(1, MH - 1):
			for i in range(1, MW - 1):
				var n := 0
				for dv in DIR8:
					if at(i + dv.x, j + dv.y) == 1: n += 1
				if map[j * MW + i] == 1 and n <= 3: nm[j * MW + i] = 0
				elif map[j * MW + i] == 0 and n >= 6: nm[j * MW + i] = 1
		map = nm
	# 넓은 곳 안의 작은 숲·바위 덩어리(장애물) — 둘레가 다 트인 곳에만
	groves = {}
	for k in ri(30, 45):
		var p: Vector2 = line[randi() % line.size()] + Vector2(rnd(-7, 7), rnd(-7, 7))
		var ci := int(p.x); var cj := int(p.y); var gw := ri(2, 3); var gh := ri(2, 3)
		var ok := true
		for dj in range(-2, gh + 2):
			for di in range(-2, gw + 2):
				if at(ci + di, cj + dj) != 0: ok = false
		if not ok or Vector2(ci - pts[0].x, cj - pts[0].y).length() < 8: continue
		if gentle:
			# 큰길 위에는 덩어리를 두지 않는다(길이 막히지 않게)
			var cc := Vector2(ci + gw * .5, cj + gh * .5); var onr := false
			for k2 in range(0, line.size(), 2):
				if cc.distance_to(line[k2]) < 9.0: onr = true; break
			if onr: continue
		for dj in gh:
			for di in gw:
				map[(cj + dj) * MW + ci + di] = 1; groves[(cj + dj) * MW + ci + di] = true
	var st := Vector2i(int(pts[0].x), int(pts[0].y))
	if map[st.y * MW + st.x] == 1:
		for j in MH:
			for i in MW:
				if map[j * MW + i] == 0 and absi(i - st.x) + absi(j - st.y) < 12: st = Vector2i(i, j)
	var reach := PackedByteArray(); reach.resize(MW * MH); reach.fill(0)
	var q2: Array = [st]; reach[st.y * MW + st.x] = 1
	while q2.size():
		var c: Vector2i = q2.pop_back()
		for dv in DIR4:
			var n2: Vector2i = c + dv
			if at(n2.x, n2.y) == 0 and reach[n2.y * MW + n2.x] == 0:
				reach[n2.y * MW + n2.x] = 1; q2.append(n2)
	open_cells = []
	var mnx := MW; var mny := MH; var mxx := 0; var mxy := 0
	for j in MH:
		for i in MW:
			if map[j * MW + i] == 0 and reach[j * MW + i] == 0: map[j * MW + i] = 1
			elif map[j * MW + i] == 0:
				open_cells.append(Vector2i(i, j)); mnx = min(mnx, i); mny = min(mny, j); mxx = max(mxx, i); mxy = max(mxy, j)
	rooms.append(_room(mnx, mny, mxx - mnx + 1, mxy - mny + 1, true))
	start = Vector2((st.x + .5) * T, (st.y + .5) * T)
	var path := PackedByteArray(); path.resize(MW * MH); path.fill(0)
	town = {x0 = 7, y0 = 7, w = MW - 14, h = MH - 14, path = path, cx = st.x, cy = st.y, meadow = true}
	wild_ends = []
	for e in ends:
		if at(int(e.x), int(e.y)) == 0: wild_ends.append(Vector2((e.x + .5) * T, (e.y + .5) * T))
	const PL := ["flower1", "flower2", "fern1", "leaf1", "grass1", "grass3", "rock1", "shrub1", "flower1", "grass1"]
	for k in int(open_cells.size() / 28):
		var c: Vector2i = open_cells[randi() % open_cells.size()]
		var p := Vector2((c.x + rnd(.1, .9)) * T, (c.y + rnd(.1, .9)) * T)
		if p.distance_to(start) < 90: continue
		decor.append({kind = "prop", p = pick(PL), pos = p, s = .8})
	# 바위·덤불 무리(3~5개를 한데 모아): 빈터가 풀밭 한 장으로만 보이지 않게
	for k in int(open_cells.size() / 160):
		var c: Vector2i = open_cells[randi() % open_cells.size()]
		var cp := Vector2((c.x + .5) * T, (c.y + .5) * T)
		if cp.distance_to(start) < 140: continue
		for m in ri(3, 5):
			var p := cp + Vector2(rnd(-30, 30), rnd(-20, 20))
			if solid_at(p.x, p.y): continue
			decor.append({kind = "prop", p = pick(["rock1", "rock2", "shrub1", "shrub2", "fern1", "flower2"]), pos = p, s = rnd(.7, 1.0)})
	for k in int(open_cells.size() / 500):
		var c: Vector2i = open_cells[randi() % open_cells.size()]
		var p := Vector2((c.x + .5) * T, (c.y + .5) * T)
		if gentle and _near_line(road_line, p / T, 5.0): continue
		if not hits(p.x, p.y, 20): torches.append({pos = p, wall = false, lamp = true}); obst.append({x = p.x, y = p.y, r = 12.0})
	build_flow(start.x, start.y)

func _near_line(pl: PackedVector2Array, q: Vector2, d: float) -> bool:
	for k in range(0, pl.size(), 2):
		if q.distance_to(pl[k]) < d: return true
	return false

# from 에서 걸어서 닿는 칸 중 p 에 가장 가까운 빈 자리(미션 물건·사람이 벽 속에 박히지 않게)
func reach_snap(from: Vector2, p: Vector2) -> Vector2:
	build_flow(from.x, from.y)
	var best := p; var bd := 1e12
	for k in MW * MH:
		if flow[k] < 0: continue
		var q := Vector2((k % MW + .5) * T, (k / MW + .5) * T)
		var d := q.distance_squared_to(p)
		if d < bd and not hits(q.x, q.y, 28): bd = d; best = q
	return best

func far_cell(from: Vector2, min_d: float) -> Vector2:
	for k in 200:
		var c: Vector2i = open_cells[randi() % open_cells.size()]
		var p := Vector2((c.x + .5) * T, (c.y + .5) * T)
		if p.distance_to(from) >= min_d and not hits(p.x, p.y, 24): return p
	var c2: Vector2i = open_cells[randi() % open_cells.size()]
	return Vector2((c2.x + .5) * T, (c2.y + .5) * T)

# ---------------- 탑의 층(몬스터·상자는 game.gd 에서) ----------------
func gen_floor(fl: int, boss: bool, want_door := false, big := false) -> void:
	if big and not boss:
		MW = 124; MH = 86
	_reset(); floor_no = fl
	if boss:
		boss_room = true
		var w = 26; var h = 20; var x = MW / 2 - w / 2; var y = MH / 2 - h / 2
		carve(x, y, w, h); rooms.append(_room(x, y, w, h, true))
		for p in [[x+5,y+5],[x+w-7,y+5],[x+5,y+h-7],[x+w-7,y+h-7]]:
			for j in 2:
				for i in 2: map[(p[1] + j) * MW + p[0] + i] = 1
		for j in range(y - 1, y + h + 1):
			for i in range(x - 1, x + w + 1): seen[j * MW + i] = 1
		start = Vector2((x + w / 2.0) * T, (y + h - 3) * T)
		down = carve_alcove(rooms[0], 2, "down")
		if down != null:
			down.found = true; start = Vector2(down.x, down.y + 52)
	else:
		var cols = 6 if big else 4; var rows = 4 if big else 3; var cw = (MW - 2) / cols; var ch = (MH - 2) / rows
		var cells: Array = []
		for gy in rows:
			for gx in cols:
				var w = ri(11, min(17, cw - 3)); var h = ri(8, min(14, ch - 3))
				var x = 1 + gx * cw + ri(1, cw - w - 1); var y = 1 + gy * ch + ri(1, ch - h - 1)
				cells.append({id = cells.size(), gx = gx, gy = gy, on = true, room = _room(x, y, w, h)})
		var at_c = func(gx, gy):
			for c in cells:
				if c.gx == gx and c.gy == gy and c.on: return c
			return null
		var nb = func(c) -> Array:
			var out: Array = []
			for dv in DIR4:
				var n = at_c.call(c.gx + dv.x, c.gy + dv.y)
				if n != null: out.append(n)
			return out
		var connected = func() -> bool:
			var onl: Array = cells.filter(func(cc): return cc.on)
			var sn = {onl[0].id: true}; var q: Array = [onl[0]]
			while q.size():
				for n in nb.call(q.pop_back()):
					if not sn.has(n.id):
						sn[n.id] = true
						q.append(n)
			return sn.size() == onl.size()
		for k in (ri(6, 9) if big else 2):     # 큰 던전은 칸을 많이 비워 모양을 들쭉날쭉하게
			var c = pick(cells.filter(func(cc): return cc.on))
			c.on = false
			if not connected.call(): c.on = true
		var on: Array = cells.filter(func(cc): return cc.on)
		var start_c = pick(on)
		var vis = {start_c.id: true}; var stack: Array = [start_c]; var edges: Array = []
		while stack.size():
			var c = stack[-1]
			var opts: Array = nb.call(c).filter(func(n): return not vis.has(n.id))
			if opts.is_empty():
				stack.pop_back()
				continue
			var n = pick(opts); vis[n.id] = true; edges.append([c, n]); stack.append(n)
		for c in on:
			for n in nb.call(c):
				if n.gx < c.gx or n.gy < c.gy: continue
				var dup = false
				for e in edges:
					if (e[0].id == c.id and e[1].id == n.id) or (e[0].id == n.id and e[1].id == c.id):
						dup = true
						break
				if not dup and randf() < .6: edges.append([c, n])
		for e in edges.duplicate():
			if randf() < .25: edges.append(e)
		rooms = [start_c.room]
		for c in on:
			if c.id != start_c.id: rooms.append(c.room)
		for r in rooms: carve(r.x, r.y, r.w, r.h)
		# 방마다 쓰임새(연구실·숙소·감옥·서고·창고·의식실)와 모양(기둥·모서리 깎기) — 통로는 그 뒤에 뚫어서 늘 이어짐
		theme_used = {}
		for i in rooms.size():
			var r: Dictionary = rooms[i]
			r.theme = _pick_theme(r) if i > 0 else "plain"
			if r.theme in ["plain", "storage"] and r.w >= 12 and r.h >= 9 and randf() < .35: _shape_pillars(r)
			else:
				var q := randf()
				if q < .28: _shape_octagon(r, ri(2, 3))
				elif q < .52 and r.w >= 11 and r.h >= 9: _shape_l(r)
				elif q < .74: _shape_notch(r)
				elif q < .9 and r.w >= 11 and r.h >= 9: _shape_round(r)
		# 네모 방이 안 되게: 동·서·남쪽 벽을 들쭉날쭉하게, 가끔 옆으로 붙은 작은 곁방
		for r in rooms:
			pass      # 들쭉날쭉 벽(계단 블록)은 마인크래프트처럼 보여서 끔
			if randf() < .45: _shape_annex(r)
		for e in edges: corridor_adj(e[0].room, e[1].room, e[0].gy == e[1].gy)
		join_rooms()
		# 올라온 계단: 벽을 팔 수 있는 방을 시작 방으로 삼고, 그 북쪽 벽 계단 앞에서 시작 — 다시 내려갈 수 있다
		for idx in rooms.size():
			down = carve_alcove(rooms[idx], 2, "down")
			if down != null:
				if idx != 0:
					var tmp = rooms[0]; rooms[0] = rooms[idx]; rooms[idx] = tmp
				break
		var s: Dictionary = rooms[0]
		start = Vector2(s.cx, s.cy); s.seen = true
		if down != null:
			down.found = true; start = Vector2(down.x, down.y + 52)
		build_flow(start.x, start.y)
		var far: Dictionary = rooms[1]; var fd = -1
		for r in rooms:
			var d = flow[int(floor(r.cy / T)) * MW + int(floor(r.cx / T))]
			if d > fd:
				fd = d
				far = r
		# 계단: 가장 먼 방의 북쪽 벽을 파서 만든다(안 되면 다음으로 먼 방)
		var order: Array = rooms.duplicate()
		order.sort_custom(func(a, b): return flow[int(a.cy / T) * MW + int(a.cx / T)] > flow[int(b.cy / T) * MW + int(b.cx / T)])
		for r in order:
			if r == rooms[0]: continue
			stairs = carve_alcove(r, 2, "stairs")
			if stairs != null: break
		if stairs == null: stairs = {x = far.cx, y = far.cy, found = false, alcove = false}
		if want_door:
			# 테라스로 나가는 문: 탑의 동·서·남·북 맨 끝 방의 바깥 벽에만
			var dirs := ["n", "e", "w", "s"]; dirs.shuffle()
			for dname in dirs:
				var cand: Array = rooms.slice(1)
				match dname:
					"n": cand.sort_custom(func(a, b): return a.y < b.y)
					"s": cand.sort_custom(func(a, b): return a.y + a.h > b.y + b.h)
					"e": cand.sort_custom(func(a, b): return a.x + a.w > b.x + b.w)
					"w": cand.sort_custom(func(a, b): return a.x < b.x)
				for r in cand.slice(0, 2):
					if stairs.get("alcove", false) and absf(r.cx - stairs.x) < r.w * T and absf(r.cy - stairs.y) < r.h * T and dname == "n": continue
					door = carve_side_door(r, dname, "door")
					if door != null:
						door.dir = dname; break
				if door != null: break
	_decorate()

# 방 북쪽 벽을 2칸 너비로 판다(계단은 2칸 깊이, 문은 1칸)
func carve_alcove(r: Dictionary, depth: int, kind: String):
	var xs: Array = range(r.x + 2, r.x + r.w - 3)
	xs.shuffle()
	for x in xs:
		var ok := true
		for j in range(r.y - depth - 1, r.y):
			for i in range(x - 1, x + 3):
				if at(i, j) != 1: ok = false
		if not ok or at(x, r.y) != 0 or at(x + 1, r.y) != 0: continue
		if r.y - depth - 1 < 1: continue
		for j in range(r.y - depth, r.y):
			for i in range(x, x + 2): map[j * MW + i] = 0
		alcoves.append({tx = x, ty0 = r.y - depth, depth = depth, kind = kind})
		return {x = (x + 1) * T, y = r.y * T, found = false, alcove = true, kind = kind}
	return null

# 동·서·남쪽 벽에 2칸 너비 문(바깥으로 2칸 짜리 통로)을 뚫는다
const SIDE_D := {n = Vector2i(0, -1), e = Vector2i(1, 0), w = Vector2i(-1, 0), s = Vector2i(0, 1)}
func carve_side_door(r: Dictionary, side: String, kind: String):
	if side == "n": return carve_alcove(r, 1, kind)
	var d: Vector2i = SIDE_D[side]
	var cands: Array = []
	if side == "e" or side == "w":
		for j in range(r.y + 2, r.y + r.h - 3): cands.append(j)
	else:
		for i in range(r.x + 2, r.x + r.w - 3): cands.append(i)
	cands.shuffle()
	for c in cands:
		var cells: Array = []
		var inside: Array = []
		if side == "e":
			for k in [0, 1]:
				for q in [0, 1]: cells.append(Vector2i(r.x + r.w + q, c + k))
				inside.append(Vector2i(r.x + r.w - 1, c + k))
		elif side == "w":
			for k in [0, 1]:
				for q in [1, 2]: cells.append(Vector2i(r.x - q, c + k))
				inside.append(Vector2i(r.x, c + k))
		else:
			for k in [0, 1]:
				for q in [0, 1]: cells.append(Vector2i(c + k, r.y + r.h + q))
				inside.append(Vector2i(c + k, r.y + r.h - 1))
		var ok := true
		for cc in cells:
			if cc.x < 2 or cc.y < 2 or cc.x > MW - 3 or cc.y > MH - 3 or at(cc.x, cc.y) != 1: ok = false
			# 바로 옆이 다른 바닥이면(다른 방·통로와 붙음) 안 됨
			for dv in DIR4:
				var nb: Vector2i = cc + dv
				if at(nb.x, nb.y) == 0 and not (nb in inside): ok = false
		for ii in inside:
			if at(ii.x, ii.y) != 0: ok = false
		if not ok: continue
		for cc in cells: map[cc.y * MW + cc.x] = 0
		var pos: Vector2
		if side == "e": pos = Vector2((r.x + r.w) * T, (c + 1) * T)
		elif side == "w": pos = Vector2(r.x * T, (c + 1) * T)
		else: pos = Vector2((c + 1) * T, (r.y + r.h) * T)
		var dd := {x = pos.x, y = pos.y, found = false, alcove = false, side = side, dx = float(d.x), dy = float(d.y), kind = kind}
		sidedoors.append(dd)
		return dd
	return null

# 보스를 쓰러뜨리면 보스 방 북쪽 벽에 계단이 열린다
func open_boss_stairs() -> void:
	var r: Dictionary = rooms[0]
	stairs = carve_alcove(r, 2, "stairs")
	if stairs == null: stairs = {x = r.cx + 70, y = r.cy, found = true, alcove = false}
	stairs.found = true
	dirty = true

# ---------------- 야외 테라스 ----------------
const OPP := {n = "s", s = "n", e = "w", w = "e"}
func gen_terrace(fl: int, roof := false, dir := "s") -> void:
	_reset(); floor_no = fl; terrace = true; tdir = dir
	var w: int; var h: int
	if roof:
		w = 30; h = 22
	elif dir == "e" or dir == "w":
		w = ri(14, 22); h = ri(20, 30)             # 동·서: 세로로 긴 테라스
	else:
		w = ri(26, 42); h = ri(12, 19)             # 남·북: 가로로 긴 테라스
	var x := MW / 2 - w / 2; var y := MH / 2 - h / 2
	carve(x, y, w, h); var R := _room(x, y, w, h, true); rooms.append(R)
	var shape: String = "rect" if roof else pick(["rect", "round", "L", "cross", "garden", "pillars"])
	R.shape = shape
	var back: String = OPP[dir]
	match shape:
		"round":
			for j in range(y, y + h):
				for i in range(x, x + w):
					var dx := (i + .5 - (x + w / 2.0)) / (w / 2.0); var dy := (j + .5 - (y + h / 2.0)) / (h / 2.0)
					if dx * dx + dy * dy > 1.08: map[j * MW + i] = 1
		"L":
			# 탑 쪽(문 쪽)이 아닌 모서리 하나를 막는다
			var qx := x if randf() < .5 else x + w / 2; var qy := y if back == "s" else y + h / 2
			if back == "n": qy = y + h / 2
			for j in range(qy, qy + h / 2):
				for i in range(qx, qx + w / 2): map[j * MW + i] = 1
		"cross":
			var cw := w / 3; var ch := h / 3
			for q in [[x, y], [x + w - cw, y], [x, y + h - ch], [x + w - cw, y + h - ch]]:
				for j in range(q[1], q[1] + ch):
					for i in range(q[0], q[0] + cw): map[j * MW + i] = 1
		"garden":
			# 망가진 화단: 돌 블록 대신 덤불과 깨진 화분 무리
			for py in range(y + 4, y + h - 3, 6):
				for px in range(x + 4 + (py % 2) * 3, x + w - 3, 8):
					if randf() < .2: continue
					var gp := Vector2(px + rnd(-1.0, 1.0), py + rnd(-.8, .8)) * T; var gi: String = ["sp_d06_0", "bld_flowerpot", "prop_jar_broken", "sp_d06_0"].pick_random()
					decor.append({kind = "bld", id = gi, pos = gp, s = .9}); obst.append({x = gp.x, y = gp.y - 4, r = 12.0})
					if randf() < .6: decor.append({kind = "bld", id = "nat_bush_c", pos = gp + Vector2([-30, 30].pick_random(), rnd(-6, 10)), s = rnd(.7, .95)})
		"pillars":
			for py in range(y + 3, y + h - 2, 5):
				for px in range(x + 4, x + w - 3, 6):
					var pp := Vector2(px + .5, py + .7) * T; decor.append({kind = "bld", id = "prop_pillar_broken" if randf() < .5 else "prop_pillar", pos = pp, s = 1.0}); obst.append({x = pp.x, y = pp.y - 5, r = 14.0})
	seen.fill(1)
	if roof:
		start = Vector2(R.cx, (y + h - 3) * T)
	else:
		door = carve_side_door(R, back, "back")
		if door == null and back != "n": door = carve_alcove(R, 1, "back")
		if door == null: door = {x = R.cx, y = (y + 1) * T, found = true, alcove = false, kind = "back"}
		var dv: Vector2 = Vector2(door.get("dx", 0.0), door.get("dy", -1.0))
		start = Vector2(door.x, door.y) - dv * 46
		if solid_at(start.x, start.y): start = Vector2(R.cx, R.cy)
	# 화로: 네 귀퉁이와 긴 변 가운데(탁 트인 밤, 불 둘레만 밝다)
	for c in [[x + 1.6, y + 1.8], [x + w - 1.6, y + 1.8], [x + 1.6, y + h - 1.6], [x + w - 1.6, y + h - 1.6], [x + w * .5 + 3.5, y + 1.8], [x + w * .5 - 4.0, y + h - 1.6]]:
		var q := Vector2(c[0], c[1]) * T
		if hits(q.x, q.y, 12.0) or q.distance_to(start) < 70: continue
		torches.append({pos = q, wall = false, lamp = true, fire = true}); obst.append({x = q.x, y = q.y - 4, r = 14.0})
	# 가장자리에만: 무너진 난간 돌, 부서진 물건, 틈새에 자란 풀. 가운데는 싸울 자리
	const EDGE := [["prop_rubble", .9, 11], ["prop_rubble", .8, 11], ["prop_pillar_broken", .95, 14], ["prop_meet_chair_broken", .8, 12], ["prop_jar_broken", .9, 0], ["nat_bush_c", .9, 12], ["nat_bush_c", .8, 12], ["prop_ruin_roots", 1.0, 9], ["prop_bones_a", .85, 0], ["prop_skeleton_lying", .85, 0]]
	var got: Array = []
	for tries in 260:
		if got.size() >= (w + h) / 3: break
		var i := ri(x, x + w - 1); var j := ri(y, y + h - 1)
		if at(i, j) != 0 or (at(i - 1, j) == 0 and at(i + 1, j) == 0 and at(i, j - 1) == 0 and at(i, j + 1) == 0): continue
		var p := Vector2(i + .5, j + .7) * T; var it: Array = EDGE.pick_random()
		if hits(p.x, p.y, 12.0) or p.distance_to(start) < 90 or (door != null and p.distance_to(Vector2(door.x, door.y)) < 90) or got.any(func(o): return o.distance_to(p) < 80): continue
		decor.append({kind = "bld", id = it[0], pos = p, s = it[1]}); got.append(p)
		if it[2] > 0: obst.append({x = p.x, y = p.y - 4, r = float(it[2])})
	for k in 6:
		var p2 := Vector2(x + rnd(2, w - 2), y + rnd(2, h - 2))
		if at(int(p2.x), int(p2.y)) == 0: _gd("dec_d05_4", p2.x, p2.y, rnd(1.6, 2.6))
	if roof:      # 마지막 보스: 큰 마법진과 둘러선 기둥
		_gd("prop_ritual_circle", R.cx / T, R.cy / T - 1.0, 5.4, 0.0)
		for k in 6:
			var ca := k * TAU / 6.0; var cp := Vector2(R.cx + cos(ca) * 9.5 * T, R.cy + sin(ca) * 6.6 * T)
			if hits(cp.x, cp.y, 14.0) or cp.distance_to(start) < 80: continue
			decor.append({kind = "bld", id = "prop_pillar_broken" if k % 3 == 1 else "prop_pillar", pos = cp, s = 1.1}); obst.append({x = cp.x, y = cp.y - 5, r = 14.0})
	build_flow(start.x, start.y)

func near_alcove(p: Vector2, r := 80.0) -> bool:
	for a in alcoves:
		var m := Vector2((a.tx + 1) * T, (a.ty0 + a.depth) * T)
		if absf(p.x - m.x) < r and p.y > m.y - 10 and p.y - m.y < r * 1.4: return true
		if absf(p.x - m.x) < 48 and p.y <= m.y and p.y > a.ty0 * T - 4: return true
	return false

# 방 가장자리 근처에 통로(방 밖의 바닥)가 이어지면 true — 통로 입구는 비워 둔다
func near_opening(r: Dictionary, p: Vector2, rad := 2) -> bool:
	var ti := int(p.x / T); var tj := int(p.y / T)
	for dj in range(-rad, rad + 1):
		for di in range(-rad, rad + 1):
			var i := ti + di; var j := tj + dj
			if at(i, j) != 0: continue
			if i < r.x or i >= r.x + r.w or j < r.y or j >= r.y + r.h: return true
	return false

const THEME_W := {plain = 24, lab = 10, dorm = 5, prison = 7, library = 10, storage = 9, ritual = 6, meeting = 11, armory = 8, dining = 8, ruin = 7}
var theme_used := {}
# 한 층에 같은 쓰임새 방은 한 번만(빈 방·창고는 여러 번 가능)
var sset := ""
var paths: Array = []
var path_r: Array = []                    # 길마다 점별 반지름(폭 울퉁불퉁)
var road_line := PackedVector2Array()     # 필드 큰길 가운데 선(생성할 때 판 곡선)
var branch_lines: Array = []                 # 스토리 필드 곡선 길(칸 좌표 PackedVector2Array 여러 개)
var pmask := PackedByteArray()        # 길 마스크(칸당 4×4)
# 8방향 큰길: 동·북동·남동 위주, 가끔 북·남으로 꺾이는 직선 토막들(꺾이는 점 목록)
# 스토리 필드 큰길: 동·남·북 직각으로만 꺾이는 점들. ent: 끝이 위쪽 건물 입구면 계단처럼 꺾으며 올라감
func _road4(st: Vector2, B: int, ent: bool) -> Array:
	var out: Array = [st.round()]; var cur: Vector2 = out[0]
	var xe: float = MW - B - (46 if ent else 14); var up: float = pick([-1.0, 1.0]); var same := 0
	while true:
		cur = Vector2(minf(cur.x + ri(17, 30), xe), cur.y); out.append(cur)
		if cur.x >= xe - 6: break
		var L := ri(12, 22)
		if cur.y + up * L < B + 14 or cur.y + up * L > MH - B - 15 or (same >= 1 and randf() < .65): up = -up; same = 0
		else: same += 1
		var ny: float = clampf(cur.y + up * L, B + 14, MH - B - 15)
		if absf(ny - cur.y) >= 9: cur = Vector2(cur.x, ny); out.append(cur)
	if ent:
		var top: float = B + 9
		while cur.y > top + 34:
			cur = Vector2(cur.x, cur.y - ri(13, 19)); out.append(cur)
			var dx := ri(11, 17) * (1 if cur.x + 17 < MW - B - 13 and (randf() < .75 or cur.x - 17 < xe - 10) else -1)
			cur = Vector2(clampf(cur.x + dx, 20, MW - B - 13), cur.y); out.append(cur)
		if cur.y > top + 16: cur = Vector2(cur.x, top + 14); out.append(cur)
	# 같은 방향으로 이어진 점은 하나로
	var r: Array = [out[0]]
	for k in range(1, out.size()):
		if out[k].distance_to(r[-1]) < 1: continue
		if r.size() >= 2 and (r[-1] - r[-2]).normalized().dot((out[k] - r[-1]).normalized()) > .99: r[-1] = out[k]
		else: r.append(out[k])
	return r

# 모서리만 둥근 네모로 땅 파기
func _dig_rect(a: Vector2, b: Vector2, rad: float, B: int) -> void:
	var c := (a + b) / 2.0; var h := (b - a) / 2.0
	for j in range(maxi(B + 1, int(a.y)), mini(MH - B - 1, int(ceil(b.y)) + 1)):
		for i in range(maxi(B + 1, int(a.x)), mini(MW - B - 1, int(ceil(b.x)) + 1)):
			var q := (Vector2(i, j) - c).abs() - h + Vector2(rad, rad)
			if q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) <= rad + .05: map[j * MW + i] = 0

# 자로 그은 듯한 가장자리를 드문드문 한두 칸 들이고 내서 자연스럽게(직각 틀은 그대로)
func _nibble_edges(B: int) -> void:
	var src := map.duplicate()
	for ax in 2:
		var N: int = MW if ax == 0 else MH; var M: int = MH if ax == 0 else MW
		for v in range(B + 3, M - B - 3):
			for sd in [-1, 1]:
				var run := 0
				for u in range(B + 2, N - B - 1):
					var c: Vector2i = Vector2i(u, v) if ax == 0 else Vector2i(v, u)
					var o: Vector2i = Vector2i(0, sd) if ax == 0 else Vector2i(sd, 0)
					var edge: bool = src[c.y * MW + c.x] == 0 and src[(c.y + o.y) * MW + c.x + o.x] == 1
					run = run + 1 if edge else 0
					if run >= 13 and randf() < .16:
						# 방금 지나온 곧은 가장자리 가운데 토막을 밖으로 1칸 넓히거나(반반) 안으로 1칸 좁힘
						var L := ri(4, 8); var out: bool = randf() < .6
						for t in L:
							var d: Vector2i = c - (Vector2i(t + 3, 0) if ax == 0 else Vector2i(0, t + 3))
							if out:
								var e: Vector2i = d + o
								if e.x > B and e.y > B and e.x < MW - B - 1 and e.y < MH - B - 1: map[e.y * MW + e.x] = 0
							else: map[d.y * MW + d.x] = 1
						run = 0

func _road8(st: Vector2, B: int) -> Array:
	var out: Array = [st]; var cur := st; var prev := Vector2(1, 0); var lasty := 0.0
	var guard := 0
	while cur.x < MW - B - 14 and guard < 40:
		guard += 1
		var opts: Array = [[Vector2(1, 0), .4], [Vector2(1, -1), .2], [Vector2(1, 1), .2], [Vector2(0, -1), .1], [Vector2(0, 1), .1]]
		var tw := 0.0
		for o in opts:
			if o[0] == prev: o[1] *= .35          # 같은 방향 연속은 덜(꺾임이 생기게)
			if prev.y != 0 and o[0].y == -prev.y: o[1] = 0.0     # 위↔아래로 바로 되돌기 금지(C자 방지)
			if prev.x == 0 and o[0].x == 0: o[1] = 0.0          # 세로 두 번 연속 금지
			if lasty != 0 and o[0].y == -lasty: o[1] *= .15       # 방금 올라갔다 곧장 내려오는 턱(ㄷ자)도 거의 안 나오게
			tw += o[1]
		var r := randf() * tw; var d := Vector2(1, 0)
		for o in opts:
			r -= o[1]
			if r <= 0: d = o[0]; break
		var L: float = rnd(12, 24) if d == Vector2(1, 0) else (rnd(7, 13) if d.x == 0 else rnd(9, 16))
		var nx: Vector2 = cur + d.normalized() * L
		if nx.y < B + 11 or nx.y > MH - B - 12: d = Vector2(1, 0); nx = cur + d * rnd(10, 18)
		nx.x = minf(nx.x, MW - B - 10)
		out.append(nx); cur = nx; prev = d
		if d.y != 0: lasty = signf(d.y)
	return out

# 꺾이는 점들을 직선으로 잇되 꺾이는 곳만 둥글게(반지름 rad), step 간격 점들
func _fillet(c: Array, rad: float, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if c.size() < 2: return out
	var seg: Array = []      # [시작, 끝] 직선과 [a, 꼭짓점, b] 곡선을 차례로
	var from: Vector2 = c[0]
	for k in range(1, c.size() - 1):
		var din: Vector2 = (c[k] - c[k - 1]).normalized(); var dout: Vector2 = (c[k + 1] - c[k]).normalized()
		var r: float = minf(rad, minf(c[k].distance_to(c[k - 1]), c[k].distance_to(c[k + 1])) * .45)
		var a: Vector2 = c[k] - din * r; var b: Vector2 = c[k] + dout * r
		seg.append([from, a]); seg.append([a, c[k], b]); from = b
	seg.append([from, c[-1]])
	for sg in seg:
		if sg.size() == 2:
			var L: float = sg[0].distance_to(sg[1]); var n: int = maxi(1, int(L / step))
			for t in n: out.append(sg[0].lerp(sg[1], float(t) / n))
		else:
			var L2: float = sg[0].distance_to(sg[1]) + sg[1].distance_to(sg[2]); var n2: int = maxi(2, int(L2 / step))
			for t in n2:
				var f: float = float(t) / n2
				out.append(sg[0].lerp(sg[1], f).lerp(sg[1].lerp(sg[2], f), f))
	out.append(c[-1])
	return out

func _chaikin(pts: PackedVector2Array, it: int) -> PackedVector2Array:
	for n in it:
		if pts.size() < 3: break
		var q := PackedVector2Array(); q.append(pts[0])
		for k in pts.size() - 1:
			q.append(pts[k].lerp(pts[k + 1], .25)); q.append(pts[k].lerp(pts[k + 1], .75))
		q.append(pts[-1]); pts = q
	return pts
func _resample(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 2: return pts
	out.append(pts[0]); var carry := 0.0
	for k in range(1, pts.size()):
		var a: Vector2 = pts[k - 1]; var b: Vector2 = pts[k]; var L: float = a.distance_to(b)
		if L <= 0.0001: continue
		var t: float = step - carry
		while t <= L:
			out.append(a.lerp(b, t / L)); t += step
		carry = L - (t - step)
	return out
# 칸 경로 → 부드러운 곡선(3칸마다 점을 뽑아 차이킨 다듬기 3번, 0.5칸 간격으로 다시 찍기)
func _smooth_route(route: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(0, route.size(), 3): pts.append(Vector2(route[k]) + Vector2(.5, .5))
	if route.size() > 0 and (route.size() - 1) % 3 != 0: pts.append(Vector2(route[-1]) + Vector2(.5, .5))
	for it in 3:
		if pts.size() < 3: break
		var q := PackedVector2Array(); q.append(pts[0])
		for k in pts.size() - 1:
			q.append(pts[k].lerp(pts[k + 1], .25)); q.append(pts[k].lerp(pts[k + 1], .75))
		q.append(pts[-1]); pts = q
	var out := PackedVector2Array()
	if pts.size() < 2: return pts
	out.append(pts[0]); var acc := 0.0
	for k in range(1, pts.size()):
		var a: Vector2 = pts[k - 1]; var b: Vector2 = pts[k]; var L: float = a.distance_to(b)
		var t := .5 - acc
		while t <= L:
			out.append(a.lerp(b, t / L)); t += .5
		acc = L - (t - .5)
	return out     # 스토리 구역 배경 묶음(d01~d10): 방 쓰임새를 건물에 맞춤
const STORY_THEMES := {d01 = ["meeting", "plain", "storage"], d02 = ["dorm", "dorm", "dining", "plain"], d03 = ["storage", "storage", "plain"],
	d04 = ["library", "library", "meeting"], d05 = ["lab", "lab", "storage"], d06 = ["plain", "storage"], d07 = ["storage", "armory", "plain"],
	d08 = ["plain", "ruin", "storage"], d09 = ["prison", "ritual", "ruin", "plain"], d10 = ["ritual", "ruin", "plain"]}
func _pick_theme(r: Dictionary) -> String:
	if STORY_THEMES.has(sset):
		var k: String = pick(STORY_THEMES[sset])
		if k in ["dorm", "prison", "library", "lab", "meeting", "dining"] and (r.w < 10 or r.h < 8): return "plain"
		return k
	var tot := 0
	for k in THEME_W: tot += THEME_W[k]
	for tries in 6:
		var x := randi() % tot
		for k in THEME_W:
			x -= THEME_W[k]
			if x < 0:
				if k in ["dorm", "prison", "library", "lab", "meeting", "dining"] and (r.w < 10 or r.h < 8): break
				if theme_used.has(k) and not k in ["plain", "storage"]: break
				theme_used[k] = true
				return k
	return "plain"

func _shape_pillars(r: Dictionary) -> void:
	r.shape = "pillars"
	for py in range(r.y + 3, r.y + r.h - 2, 4):
		for px in range(r.x + 3, r.x + r.w - 2, 4):
			map[py * MW + px] = 1

# ㄴ자: 남쪽 한 모서리를 크게 막는다(북쪽 벽은 계단·책장 자리라 그대로)
func _shape_l(r: Dictionary) -> void:
	r.shape = "l"
	var cw: int = ri(int(r.w * .3), int(r.w * .45)); var ch: int = ri(int(r.h * .3), int(r.h * .45))
	var x0: int = r.x if randf() < .5 else r.x + r.w - cw
	for j in range(r.y + r.h - ch, r.y + r.h):
		for i in range(x0, x0 + cw): map[j * MW + i] = 1

# 벽 홈: 동·서·남쪽 벽에서 2~3칸짜리 덩어리를 몇 군데 들여 쌓는다
func _shape_notch(r: Dictionary) -> void:
	r.shape = "notch"
	for k in ri(2, 4):
		var side := randi() % 3
		var a: int = ri(1, 2); var b: int = ri(2, 4)
		var x0: int; var y0: int; var w: int; var h: int
		match side:
			0:      # 서쪽
				w = a; h = b; x0 = r.x; y0 = ri(r.y + 3, max(r.y + 3, r.y + r.h - h - 1))
			1:      # 동쪽
				w = a; h = b; x0 = r.x + r.w - a; y0 = ri(r.y + 3, max(r.y + 3, r.y + r.h - h - 1))
			_:      # 남쪽
				w = b; h = a; x0 = ri(r.x + 1, max(r.x + 1, r.x + r.w - w - 1)); y0 = r.y + r.h - a
		for j in range(y0, y0 + h):
			for i in range(x0, x0 + w): map[j * MW + i] = 1

# 둥근 아래쪽: 남쪽 절반을 타원으로 깎는다
func _shape_round(r: Dictionary) -> void:
	r.shape = "round"
	var cx: float = r.x + r.w / 2.0; var cy: float = r.y + r.h * .42
	var rx: float = r.w / 2.0 + .3; var ry: float = r.h * .58 + .3
	for j in range(int(cy), r.y + r.h):
		for i in range(r.x, r.x + r.w):
			var dx: float = (i + .5 - cx) / rx; var dy: float = (j + .5 - cy) / ry
			if dx * dx + dy * dy > 1.0: map[j * MW + i] = 1

# 들쭉날쭉한 벽: 동·서·남쪽 벽을 3~6칸씩 끊어 0~2칸 들여 쌓기
func _shape_ragged(r: Dictionary) -> void:
	for side in 3:
		var n: int = r.h if side < 2 else r.w
		var k := 2 if side < 2 else 1
		while k < n - 1:
			var run: int = ri(3, 6); var dep: int = [0, 0, 1, 1, 2][randi() % 5]
			for t in range(k, mini(k + run, n - 1)):
				for d in dep:
					var i: int; var j: int
					match side:
						0: i = r.x + d; j = r.y + t
						1: i = r.x + r.w - 1 - d; j = r.y + t
						_: i = r.x + t; j = r.y + r.h - 1 - d
					map[j * MW + i] = 1
			k += run

# 곁방: 동·서쪽 벽 바깥이 비어 있으면 2~3칸 깊이로 툭 튀어나온 공간
func _shape_annex(r: Dictionary) -> void:
	var east := randf() < .5
	var w: int = ri(2, 3); var h: int = ri(3, mini(6, r.h - 3))
	var y0: int = ri(r.y + 2, r.y + r.h - h - 1)
	var x0: int = r.x + r.w if east else r.x - w
	for j in range(y0 - 2, y0 + h + 2):
		for i in range(x0 - 2, x0 + w + 2):
			if i >= r.x and i < r.x + r.w: continue
			if i < 1 or j < 1 or i >= MW - 1 or j >= MH - 1 or map[j * MW + i] == 0: return
	for j in range(y0, y0 + h):
		for i in range(r.x, x0 + w) if east else range(x0, r.x + 3):
			if (east and i >= r.x + r.w - 3) or (not east and i <= r.x + 2): map[j * MW + i] = 0

func _shape_octagon(r: Dictionary, c: int) -> void:
	r.shape = "octagon"
	for j in c:
		for i in c - j:
			for q in [[r.x + i, r.y + j], [r.x + r.w - 1 - i, r.y + j], [r.x + i, r.y + r.h - 1 - j], [r.x + r.w - 1 - i, r.y + r.h - 1 - j]]:
				map[q[1] * MW + q[0]] = 1

# ---------- 방 꾸미기(3D 소품) ----------
const FS := .74     # 가구 크기(사람 키에 맞춤)
var cur_theme := ""
func _mdl(name: String, p: Vector2, rot := 0.0, sc := FS, r_obst := 0.0, h := 0.0, tilt := Vector2.ZERO) -> void:
	decor.append({kind = "model", name = name, pos = p, rot = rot, s = sc, h = h, tilt = tilt, th = cur_theme})
	if r_obst > 0: obst.append({x = p.x, y = p.y, r = r_obst})

func _free(r: Dictionary, p: Vector2, rad: float) -> bool:
	if solid_at(p.x, p.y) or near_alcove(p, 60) or near_opening(r, p, 2): return false
	for o in obst:
		if p.distance_to(Vector2(o.x, o.y)) < rad + o.r: return false
	return true

# 사각형(타일) 둘레 근처에 방 밖 바닥(통로·문)이 닿아 있으면 true
func _opening_near(r: Dictionary, i0: int, j0: int, i1: int, j1: int) -> bool:
	for j in range(j0 - 1, j1 + 1):
		for i in range(i0 - 1, i1 + 1):
			if at(i, j) != 0: continue
			if i < r.x or i >= r.x + r.w or j < r.y or j >= r.y + r.h: return true
	for a in alcoves:
		if a.tx + 1 >= i0 and a.tx <= i1 and a.ty0 + a.depth == r.y: return true
	for d in sidedoors:
		var ti := int(d.x / T); var tj := int(d.y / T)
		if ti >= i0 - 1 and ti <= i1 + 1 and tj >= j0 - 1 and tj <= j1 + 1: return true
	return false

# 모서리를 깎은 방은 통로가 벽 한두 칸 앞에서 끊길 수 있음 → 못 닿는 방은 가장 가까운 길까지 벽을 뚫어 잇는다
func _floor_near(c: Vector2i) -> int:
	for r in 5:
		for y in range(c.y - r, c.y + r + 1):
			for x in range(c.x - r, c.x + r + 1):
				if x > 0 and y > 0 and x < MW - 1 and y < MH - 1 and map[y * MW + x] == 0: return y * MW + x
	return -1
func join_rooms() -> void:
	for r in rooms:
		var a := _floor_near(Vector2i(int(rooms[0].cx / T), int(rooms[0].cy / T))); var b := _floor_near(Vector2i(int(r.cx / T), int(r.cy / T)))
		if a < 0 or b < 0: continue
		var on := {a: true}; var q: Array = [a]
		while not q.is_empty():
			var c: int = q.pop_back()
			for d in [1, -1, MW, -MW]:
				if map[c + d] != 1 and not on.has(c + d): on[c + d] = true; q.append(c + d)
		if on.has(b): continue
		# 바닥은 공짜, 벽은 1: 벽을 가장 적게 뚫는 길
		var from := {b: b}; var now: Array = [b]; var later: Array = []; var hit := -1
		while hit < 0 and not (now.is_empty() and later.is_empty()):
			if now.is_empty(): now = later; later = []
			var c: int = now.pop_back()
			if on.has(c): hit = c; break
			for d in [1, -1, MW, -MW]:
				var e: int = c + d; var ex: int = e % MW; var ey: int = e / MW
				if ex < 2 or ey < 2 or ex >= MW - 3 or ey >= MH - 3 or from.has(e): continue
				from[e] = c
				if map[e] != 1: now.append(e)
				else: later.append(e)
		while hit >= 0 and from[hit] != hit:
			for k in [0, 1, MW, MW + 1]: map[hit + k] = 0
			hit = from[hit]

# ---- 길 확보: 가구가 방이나 통로를 막으면 그 길 위의 가구를 치움 ----
const RC := 16.0
var reach := PackedByteArray()          # 16px 칸: 0 = 못 감, 1 = 걸어서 닿음(비어 있으면 검사 안 한 맵)
func _walk_grid(with_obst: bool) -> PackedByteArray:
	var W: int = MW * 2; var H: int = MH * 2; var g := PackedByteArray(); g.resize(W * H)
	for j in MH:
		for i in MW:
			if map[j * MW + i] == 0:
				for k in 4: g[(j * 2 + k / 2) * W + i * 2 + k % 2] = 1
	if with_obst:
		for o in obst:
			var rr: float = float(o.r) + 10.0
			for y in range(max(0, int((o.y - rr) / RC)), min(H, int((o.y + rr) / RC) + 1)):
				for x in range(max(0, int((o.x - rr) / RC)), min(W, int((o.x + rr) / RC) + 1)):
					var ddx: float = (x + .5) * RC - o.x; var ddy: float = (y + .5) * RC - o.y
					if ddx * ddx + ddy * ddy < rr * rr: g[y * W + x] = 0
	return g
# 시작 자리에서 퍼져 나가기. 돌려줌: 칸마다 어디서 왔는지(-1 = 못 감)
func _flood(g: PackedByteArray) -> PackedInt32Array:
	var W: int = MW * 2; var fr := PackedInt32Array(); fr.resize(g.size()); fr.fill(-1)
	var s0: int = int(start.y / RC) * W + int(start.x / RC); fr[s0] = s0
	var q := PackedInt32Array([s0]); var qi := 0
	while qi < q.size():
		var c: int = q[qi]; qi += 1
		for d in [1, -1, W, -W]:
			var e: int = c + d
			if e >= 0 and e < g.size() and g[e] == 1 and fr[e] < 0: fr[e] = c; q.append(e)
	return fr
func _cell_near(fr: PackedInt32Array, p: Vector2, rad: int) -> int:
	var W: int = MW * 2; var x0 := int(p.x / RC); var y0 := int(p.y / RC)
	for r in rad + 1:
		for y in range(max(0, y0 - r), min(MH * 2, y0 + r + 1)):
			for x in range(max(0, x0 - r), min(W, x0 + r + 1)):
				if fr[y * W + x] >= 0: return y * W + x
	return -1
func clear_ways() -> void:
	var W: int = MW * 2; var open := _flood(_walk_grid(false)); var fr := _flood(_walk_grid(true))
	var goals: Array = []
	for r in rooms: goals.append(Vector2(r.cx, r.cy)); goals.append(Vector2(r.cx, (r.y + r.h - 1.5) * T))
	if stairs != null: goals.append(Vector2(stairs.x, stairs.y))
	for g in goals:
		if _cell_near(fr, g, 3) >= 0: continue
		var c := _cell_near(open, g, 3)
		if c < 0: continue
		var way: Array = []
		while open[c] != c: way.append(Vector2((c % W + .5) * RC, (c / W + .5) * RC)); c = open[c]
		var hit := func(p: Vector2, r: float) -> bool:
			for w in way:
				if (w as Vector2).distance_squared_to(p) < r * r: return true
			return false
		var gone: Array = []
		obst = obst.filter(func(o):
			if hit.call(Vector2(o.x, o.y), float(o.r) + 12.0): gone.append(Vector2(o.x, o.y)); return false
			return true)
		decor = decor.filter(func(d):
			if d.kind != "model" and d.kind != "prop": return true
			for q in gone:
				if absf(q.x - d.pos.x) < 46.0 and absf(q.y - d.pos.y) < 26.0: return false
			return true)
		# 그림이 치워진 자리에 남은 보이지 않는 벽도 지움
		obst = obst.filter(func(o):
			for q in gone:
				if absf(q.x - o.x) < 40.0 and absf(q.y - o.y) < 14.0: return false
			return true)
		fr = _flood(_walk_grid(true))
	reach.resize(fr.size())
	for i in fr.size(): reach[i] = 1 if fr[i] >= 0 else 0

func no_spawn(x: float, y: float) -> bool:
	if not reach.is_empty():
		var ok := false; var cx := int(x / RC); var cy := int(y / RC)
		for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var i: int = (cy + d.y) * MW * 2 + cx + d.x
			if i >= 0 and i < reach.size() and reach[i] == 1: ok = true; break
		if not ok: return true          # 가구에 갇힌 자리에는 몬스터·상자를 두지 않음
	for q in nospawn:
		if q.has_point(Vector2(x, y)): return true
	return false

func _has_alcove(r: Dictionary) -> bool:
	for a in alcoves:
		if a.tx >= r.x - 1 and a.tx <= r.x + r.w and a.ty0 + a.depth == r.y: return true
	return false

# 북쪽 벽을 따라 늘어놓기(문·계단 자리는 비움)
func _along_north(r: Dictionary, names: Array, step: float, rad: float, sc := FS) -> Array:
	var out: Array = []
	var x: float = r.x + 1.0
	while x < r.x + r.w - 1:
		var p := Vector2((x + step / 2.0) * T, (r.y + .45) * T)
		if _free(r, p, rad):
			_mdl(names[out.size() % names.size()], p, 0.0, sc, rad); out.append(p)
		x += step
	return out

func _on_table(p: Vector2, hw: float, hd: float, h: float, items: Array, n: int) -> void:
	for k in n:
		_mdl(pick(items), p + Vector2(rnd(-hw, hw), rnd(-hd, hd)), rnd(0, TAU), FS * rnd(.9, 1.15), 0.0, h)

# 큰 가구 하나: 가운데뿐 아니라 가로 너비 전체가 막히게(wd = 가로 픽셀)
func _wide_free(r: Dictionary, p: Vector2, wd: float) -> bool:
	for dx in [-wd / 2.0 + 8, 0.0, wd / 2.0 - 8]:
		if not _free(r, p + Vector2(dx, 0), 9): return false
	return true
func _furn(name: String, p: Vector2, wd: float) -> void:
	_mdl(name, p)
	var n: int = max(1, int(round(wd / 20.0)))
	for i in n: obst.append({x = p.x - wd / 2.0 + (i + .5) * wd / n, y = p.y - 5, r = 11.0})

# ===== 던전 가구 규칙 =====
# 던전은 싸우는 곳: 방 가운데는 늘 비우고, 방의 쓰임새는 벽에 붙은 큰 가구 한두 개로만 알려 준다.
# items = [[이름, 가로 픽셀], …]에서 n개를 골라 북쪽 벽의 아무 자리에(나란히 붙은 한 무리로) 세움
func _wall_set(r: Dictionary, items: Array, n: int, dy := 15.0) -> void:
	var pool := items.duplicate(); var done := 0; var last := Vector2.ZERO; var lw := 0.0
	for tries in 30:
		if done >= n or pool.is_empty(): return
		var it: Array = pick(pool); var wd: float = it[1]
		var x: float = rnd(r.x * T + 12.0 + wd / 2.0, (r.x + r.w) * T - 12.0 - wd / 2.0)
		if done > 0 and tries % 3 != 2: x = last.x + (lw + wd) / 2.0 * (1.0 if randf() < .5 else -1.0) + rnd(3, 8)
		if x < r.x * T + 12.0 + wd / 2.0 or x > (r.x + r.w) * T - 12.0 - wd / 2.0: continue
		var p := Vector2(x, r.y * T + dy)
		if not solid_at(p.x - wd * .4, r.y * T - 10) or not solid_at(p.x + wd * .4, r.y * T - 10): continue     # 등 뒤가 벽일 때만
		if not _wide_free(r, p, wd): continue
		_furn(it[0], p, wd); pool.erase(it); last = p; lw = wd; done += 1

func _decorate_theme(r: Dictionary) -> void:
	var c := Vector2(r.cx, r.cy)
	if r.theme == "prison" and _has_alcove(r): r.theme = "storage"      # 계단·문이 있는 벽엔 감방을 만들지 않음
	cur_theme = r.theme
	match r.theme:
		"lab":
			# 연구실: 벽에 약병 선반·실습대 한두 개, 가끔 구석에 끓는 솥
			_wall_set(r, [["prop_lab_shelf", 86.0], ["prop_lab_table", 86.0], ["prop_lib_bookcase_b", 66.0]], ri(1, 2))
			if randf() < .6:
				var cp := Vector2((r.x + (1.3 if randf() < .5 else r.w - 1.3)) * T, (r.y + r.h - 1.3) * T)
				if _free(r, cp, 18):
					_mdl("Cauldron", cp, 0.0, FS * 1.1, 18.0); decor.append({kind = "glowpt", pos = cp, col = Color(.45, 1, .4), h = .55})
		"dorm":
			# 버려진 숙소: 나무 바닥, 벽에 흐트러진 침대 한두 개
			r.wood = true
			var beds := ri(1, 2)
			for tries in 24:
				if beds <= 0: break
				var p := Vector2(rnd(r.x * T + 40.0, (r.x + r.w) * T - 40.0), r.y * T + 62.0)
				if not solid_at(p.x, r.y * T - 10) or not _wide_free(r, p, 54.0) or not _wide_free(r, p + Vector2(0, -34), 54.0): continue
				_furn("Bed_Twin2" if randf() < .7 else "Bed_Twin1", p, 54.0); beds -= 1
				for oy in [-26, -46]: obst.append({x = p.x - 14, y = p.y + oy, r = 14.0}); obst.append({x = p.x + 14, y = p.y + oy, r = 14.0})
			_wall_set(r, [["prop_dorm_wardrobe", 62.0], ["Nightstand_Shelf", 34.0]], ri(0, 1))
		"prison":
			# 감옥: 북쪽 벽에 쇠창살 감방. 통로·문이 닿는 칸에는 감방을 만들지 않고(입구를 막지 않게),
			# 감방 안은 몬스터가 생기지 않는 자리로 표시. 한 칸만 문이 열려 있다
			var depth := 3; var cw := 3
			var y1: float = (r.y + depth) * T
			var ncell: int = (r.w - 1) / cw
			var ok: Array = []
			for ci in ncell:
				var i0: int = r.x + ci * cw
				ok.append(not _opening_near(r, i0 - 1, r.y - 1, i0 + cw + 1, r.y + depth + 1))
			var valid: Array = []
			for ci in ncell:
				if ok[ci]: valid.append(ci)
			if valid.size() < 2:
				r.theme = "storage"; _decorate_theme(r); return
			var open_i: int = pick(valid)
			for ci in valid:
				var x0: float = (r.x + .5 + ci * cw) * T; var x1: float = x0 + cw * T
				if ci == open_i:
					decor.append({kind = "bars", a = Vector2(x0, y1), b = Vector2(x0 + cw * T * .35, y1)}); _bar_obst(Vector2(x0, y1), Vector2(x0 + cw * T * .35, y1))
					decor.append({kind = "bars", a = Vector2(x1 - cw * T * .3, y1), b = Vector2(x1, y1)}); _bar_obst(Vector2(x1 - cw * T * .3, y1), Vector2(x1, y1))
				else:
					decor.append({kind = "bars", a = Vector2(x0, y1), b = Vector2(x1, y1)}); _bar_obst(Vector2(x0, y1), Vector2(x1, y1))
				if ci == 0 or not ok[ci - 1]:
					decor.append({kind = "bars", a = Vector2(x0, r.y * T), b = Vector2(x0, y1)}); _bar_obst(Vector2(x0, r.y * T), Vector2(x0, y1))
				decor.append({kind = "bars", a = Vector2(x1, r.y * T), b = Vector2(x1, y1)}); _bar_obst(Vector2(x1, r.y * T), Vector2(x1, y1))
				nospawn.append(Rect2(x0 - 6, r.y * T - 6, cw * T + 12, depth * T + 12))
				var inn := Vector2((x0 + x1) / 2.0, (r.y + 1.3) * T)
				_mdl("Chain_Coil", inn + Vector2(rnd(-12, 12), -8), rnd(0, TAU), FS, 0.0)
				if randf() < .6: _mdl("Bucket_Wooden_1", inn + Vector2(rnd(-16, 16), 10), rnd(0, TAU), FS, 0.0)
				if randf() < .7: decor.append({kind = "prop", p = pick(["bones1", "bones3", "skulls", "skeleton1"]), pos = inn + Vector2(rnd(-14, 14), rnd(0, 14)), s = .7})
			for i in ri(1, 2):
				var p := Vector2((r.x + (1.0 if randf() < .5 else r.w - 1.0)) * T, (r.y + rnd(depth + 1.5, r.h - 1)) * T)
				if _free(r, p, 14): _mdl(pick(["Cage_Small", "Crate_Metal", "Barrel"]), p, rnd(0, TAU), FS, 12.0)
		"library":
			# 서고: 벽에 책장 두셋이 붙어 섬(반은 부서짐)
			_wall_set(r, [["prop_lib_bookcase", 66.0], ["prop_lib_bookcase_b", 66.0], ["prop_lib_bookcase", 66.0], ["prop_lib_stand", 40.0]], ri(2, 3))
		"storage":
			# 창고: 벽에 물건 선반 하나(상자·통은 구석 무리에서)
			_wall_set(r, [["prop_store_shelf", 80.0], ["prop_crate_b", 36.0]], ri(1, 2))
		"meeting":
			# 버려진 회의실: 벽으로 밀려난 부서진 탁자, 넘어진 의자
			_wall_set(r, [["prop_meet_table_broken", 90.0], ["prop_lib_bookcase_b", 66.0], ["prop_meet_chair_broken", 44.0]], ri(1, 2), 18.0)
		"armory":
			# 무기고: 벽에 무기 거치대와 방패
			_wall_set(r, [["prop_armory_rack", 66.0], ["prop_armory_shield", 54.0], ["prop_armory_rack", 66.0]], ri(1, 2))
		"dining":
			# 버려진 식당: 벽에 붙은 식탁이나 음식 선반
			_wall_set(r, [["prop_dining_table", 84.0], ["prop_store_shelf", 80.0], ["prop_barrel_c", 36.0]], ri(1, 2), 18.0)
		"ruin":
			# 무너진 방: 벽 가까이에 돌무더기, 부서진 책장 하나
			for k in ri(2, 4):
				var sd: float = rnd(.8, 1.9)
				var p := Vector2((r.x + (sd if randf() < .5 else r.w - sd)) * T, (r.y + rnd(1.2, r.h - 1.2)) * T)
				if _free(r, p, 12): _mdl(pick(["Vase_Rubble_Medium", "Rock_Medium_1", "Rock_Medium_2"]), p, rnd(0, TAU), FS * rnd(.7, 1.0), 10.0)
			_wall_set(r, [["prop_lib_bookcase_b", 66.0]], ri(0, 1))
		"ritual":
			# 의식실: 가운데는 바닥 마법진뿐(밟고 싸울 수 있음), 북쪽 벽에 제단과 양옆 촛대
			decor.append({kind = "circle", pos = c, red = true})
			var ap := Vector2(r.cx, r.y * T + 20)
			if solid_at(ap.x, r.y * T - 10) and _wide_free(r, ap, 76.0):
				_furn("prop_ritual_altar", ap, 76.0)
				for sx in [-58, 58]:
					if _free(r, ap + Vector2(sx, 0), 9): _mdl("CandleStick_Stand", ap + Vector2(sx, 0), 0.0, FS, 8.0)

# 동·서쪽 벽을 따라, 남쪽 모서리에 키 낮은 물건 무리(2~3개씩 모아서). 북쪽 벽은 테마 가구 자리
func _wall_clutter(r: Dictionary) -> void:
	cur_theme = r.get("theme", "plain")
	var pool: Array = ["Barrel", "Crate_Wooden", "Crate_Wooden", "Crate_Metal", "Pot_1", "Vase_2", "Rope_1", "Bag"]
	match cur_theme:
		"library": pool = ["Book_Stack_1", "BookGroup_Medium_2", "Crate_Wooden", "Pot_1"]
		"lab": pool = ["Pot_1", "Vase_2", "Crate_Wooden", "Barrel", "Bag"]
		"dining": pool = ["Barrel_Apples", "Barrel", "FarmCrate_Apple", "Bag"]
		"armory": pool = ["Crate_Metal", "Barrel", "Barrel", "Crate_Wooden"]
		"ruin": pool = ["Vase_Rubble_Medium", "Rock_Medium_1", "Rock_Medium_2", "Crate_Wooden"]
	# 네 구석과 옆벽 가운데 한두 곳만
	var spots: Array = [Vector2(r.x + .8, r.y + r.h - .9), Vector2(r.x + r.w - .8, r.y + r.h - .9), Vector2(r.x + .8, r.y + .9), Vector2(r.x + r.w - .8, r.y + .9),
		Vector2(r.x + .75, r.y + rnd(2.5, r.h - 2.0)), Vector2(r.x + r.w - .75, r.y + rnd(2.5, r.h - 2.0))]
	spots.shuffle(); spots = spots.slice(0, ri(1, 2))
	for s in spots:
		# 두세 개를 옆으로 나란히(서로 겹쳐 쌓이지 않게)
		var sgn: float = 1.0 if s.x < r.x + r.w / 2.0 else -1.0
		for k in ri(1, 2):
			var p := Vector2(s.x * T + sgn * k * 33.0 * (.5 if k == 0 else 1.0), s.y * T + (k % 2) * 5.0)
			if _free(r, p, 16) and _free(r, p + Vector2(0, -22), 16) and _free(r, p + Vector2(0, 26), 12): _mdl(pick(pool), p, 0.0, FS, 14.0)

func _bar_obst(a: Vector2, b: Vector2) -> void:
	var n: int = max(1, int(a.distance_to(b) / 12))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n); obst.append({x = p.x, y = p.y, r = 7.0})

# 방과 통로가 만나는 곳(북·동·서쪽)에 나무 문틀(가끔 열린 문짝)
func _doorframes() -> void:
	for r in rooms:
		for side in ["n", "e", "w"]:
			var run: Array = []
			var cells: Array = []
			if side == "n":
				for i in range(r.x, r.x + r.w): cells.append(Vector2i(i, r.y - 1))
			else:
				var xx: int = r.x + r.w if side == "e" else r.x - 1
				for j in range(r.y, r.y + r.h): cells.append(Vector2i(xx, j))
			cells.append(Vector2i(-99, -99))
			for cc in cells:
				var open: bool = cc.x >= 0 and at(cc.x, cc.y) == 0
				if open:
					for a in alcoves:
						if cc.x >= a.tx and cc.x < a.tx + 2 and cc.y >= a.ty0 and cc.y < a.ty0 + a.depth: open = false
				if open: run.append(cc)
				else:
					if run.size() >= 2 and run.size() <= 3 and randf() < .65:
						var m: Vector2 = (Vector2(run[0]) + Vector2(run[-1])) / 2.0 + Vector2(.5, .5)
						var pos := Vector2(m.x * T, (r.y) * T) if side == "n" else Vector2((r.x + r.w if side == "e" else r.x) * T, m.y * T)
						decor.append({kind = "doorframe", pos = pos, side = side, wd = run.size() * T, leaf = randf() < .7})
					run = []

func _decorate() -> void:
	const PROPS := ["barrel1", "barrel2", "dcrate1", "dcrate2", "barrel1", "lectern1", "statue1", "statue2", "chain1", "dcrate2"]
	const BONES := ["bones1", "bones2", "bones3", "bones4", "bones5", "skulls", "skeleton1", "skeleton2"]
	for r in rooms:
		var n: int = max(2, r.w / 5)
		for k in n:
			var tx: int = r.x + int(round((k + .5) * r.w / n)); var ty: int = r.y - 1
			if at(tx, ty) == 1 and at(tx, ty + 1) == 0 and not near_alcove(Vector2((tx + .5) * T, r.y * T + 4), 40):
				torches.append({pos = Vector2((tx + .5) * T, r.y * T), wall = true, lamp = false})
		if not boss_room and r.get("theme", "plain") != "plain":
			_decorate_theme(r)
		elif not boss_room:
			for k in ri(0, 1):
				var p = Vector2((r.x + rnd(1.2, r.w - 1.2)) * T, (r.y + .75) * T)
				var pn: String = pick(PROPS)
				var close = false
				for d in decor:
					if d.kind == "prop" and absf(d.pos.x - p.x) < 40 and absf(d.pos.y - p.y) < 40: close = true
				if close or near_alcove(p) or near_opening(r, p): continue
				decor.append({kind = "prop", p = pn, pos = p, s = .85 if pn.begins_with("statue") else .8})
				if not pn.begins_with("chain"): obst.append({x = p.x, y = p.y, r = 14.0})
		if not boss_room: _wall_clutter(r)
		if r.get("theme", "plain") in ["lab", "library", "dorm"]: continue
		for k in ri(2, 6):
			if randf() < .55:
				var p = Vector2((r.x + rnd(1, r.w - 1)) * T, (r.y + rnd(1, r.h - 1)) * T)
				if near_alcove(p) or near_opening(r, p): continue
				decor.append({kind = "prop", p = BONES[hash2(int(p.x), int(p.y)) % BONES.size()], pos = p, s = .75})
	if not boss_room and not terrace: _doorframes()

# 벽 칸의 테두리 비트: 1=북쪽이 바닥, 2=동, 4=남, 8=서. 바닥과 닿지 않은 벽은 -1
func wall_bits(i: int, j: int) -> int:
	if at(i, j) != 1: return -1
	var near = false
	for dv in DIR8:
		if at(i + dv.x, j + dv.y) == 0:
			near = true
			break
	if not near: return -1
	return (1 if at(i, j-1) == 0 else 0) | (2 if at(i+1, j) == 0 else 0) | (4 if at(i, j+1) == 0 else 0) | (8 if at(i-1, j) == 0 else 0)

# ---------- 스토리 구역 꾸미기: 구역 그림 소품(sp_<set>_0~3) + 필드 큰길 ----------
# 필드: 출발점 → 출구까지 걸어가는 길을 구역 길 타일로 칠하고, 길가·빈터에 소품
# 건물: 위쪽 벽에 붙여 소품(벽 앞에 세워 둔 가구처럼)
var wreck := false      # 탑 모드: 몬스터가 휩쓸고 간 상태
# 난장판: 부서진 가구·돌무더기·뼈는 벽 가까이에, 납작한 것(찢긴 책장·그을음·금)은 바닥에. 가운데는 싸울 자리로 비움
const WRECK := {
	d01 = [["prop_meet_chair_broken", .8, 12], ["prop_pillar_broken", .95, 14], ["prop_meet_table_broken", .7, 20]],
	d02 = [["prop_meet_chair_broken", .8, 12], ["prop_lib_books", .6, 0], ["prop_jar_broken", .8, 0]],
	d03 = [["prop_jar_broken", .9, 0], ["sp_d08_1", .9, 14], ["prop_rubble", .8, 11]],
	d04 = [["prop_lib_books", .7, 0], ["prop_lib_books", .6, 0], ["prop_meet_chair_broken", .8, 12], ["prop_meet_table_broken", .7, 20]],
	d05 = [["prop_jar_broken", .9, 0], ["sp_d05_3", .9, 0], ["prop_meet_table_broken", .7, 20], ["prop_rubble", .9, 11]],
	d06 = [["prop_jar_broken", .9, 0], ["prop_ruin_roots", 1.0, 9], ["prop_rubble", .8, 11]],
	d07 = [["prop_rubble", .9, 11], ["sp_d07_3", .8, 14], ["prop_pillar_broken", .95, 14]],
	d08 = [["prop_rubble", .9, 11], ["sp_d08_3", .9, 10], ["prop_ruin_roots", 1.0, 9]],
	d09 = [["sp_d09_1", .9, 9], ["prop_pillar_broken", .95, 14], ["prop_rubble", .9, 11]],
	d10 = [["prop_pillar_broken", .95, 14], ["prop_rubble", .9, 11], ["sp_d10_2", .9, 13]]}
func wreck_dress() -> void:
	# 홀로 선 벽 칸 → 제대로 된 기둥 그림. 셋에 하나는 부러져 있다
	for j in range(1, MH - 1):
		for i in range(1, MW - 1):
			if at(i, j) != 1 or at(i - 1, j) != 0 or at(i + 1, j) != 0 or at(i, j - 1) != 0 or at(i, j + 1) != 0: continue
			map[j * MW + i] = 0
			var pq := Vector2((i + .5) * T, (j + .75) * T); obst.append({x = pq.x, y = pq.y - 6, r = 14.0})
			if randf() < .34: decor.append({kind = "bld", id = "prop_pillar_broken", pos = pq, s = 1.0})
			else: pillars.append(pq)
	for r in rooms:
		# 불: 몇은 꺼졌고 몇만 남아 있다(방마다 하나는 꼭 남김)
		var mine: Array = torches.filter(func(t): return t.wall and t.pos.x >= r.x * T and t.pos.x <= (r.x + r.w) * T and absf(t.pos.y - r.y * T) < 4)
		mine.shuffle()
		if not boss_room:
			for k in range(maxi(1, int(ceil(mine.size() * .6))), mine.size()): mine[k].out = true
		var pool: Array = WRECK[sset].duplicate(); pool.append(["prop_rubble", .85, 11]); pool.append([["prop_bones_a", "prop_bones_b", "prop_skeleton_lying"].pick_random(), .85, 0])
		var goal := ri(3, 5) + (2 if boss_room else 0); var put_at: Array = []; var used := {}
		for tries in 60:
			if put_at.size() >= goal: break
			var it: Array = pool.pick_random(); var side := randi() % 4; var d := rnd(.8, 1.9)
			var q := Vector2(r.x + d, r.y + rnd(1.5, r.h - 1.0))
			if side == 1: q.x = r.x + r.w - d
			elif side >= 2: q = Vector2(r.x + rnd(1.2, r.w - 1.2), (r.y + r.h - .6 - d * .4) if side == 3 else r.y + d * .6 + .5)
			q *= T
			if not _free(r, q, 20.0) or q.distance_to(start) < 80 or put_at.any(func(o): return o.distance_to(q) < 70) or (it[2] > 11 and used.has(it[0])): continue
			if it[2] > 14 and not _wide_free(r, q, 70.0): continue
			used[it[0]] = true; decor.append({kind = "bld", id = it[0], pos = q, s = it[1]}); put_at.append(q)
			if it[2] > 0: obst.append({x = q.x, y = q.y - 4, r = float(it[2])})
		# 바닥: 그을음
		for k in ri(2, 3):
			var q2 := Vector2(r.x + rnd(1.5, r.w - 1.5), r.y + rnd(1.5, r.h - 1.5)) * T
			if solid_at(q2.x, q2.y) or near_alcove(q2, 60): continue
			_gd("dec_d05_4", q2.x / T, q2.y / T, rnd(1.6, 2.6))
	if boss_room and rooms.size():
		# 보스방: 가운데 큰 마법진, 네 귀퉁이에 화로
		var b: Dictionary = rooms[0]
		_gd("prop_ritual_circle", b.cx / T, b.cy / T - .5, 4.4, 0.0)
		for c in [[2.0, 2.4], [b.w - 2.0, 2.4], [2.0, b.h - 2.0], [b.w - 2.0, b.h - 2.0]]:
			var q3 := Vector2((b.x + c[0]) * T, (b.y + c[1]) * T)
			if not solid_at(q3.x, q3.y): torches.append({pos = q3, wall = false, lamp = true, fire = true}); obst.append({x = q3.x, y = q3.y - 4, r = 14.0})

func story_dress(sset: String, goal: Vector2) -> void:
	if sset == "": return
	if boss_room and rooms.size():
		var br: Dictionary = rooms[0]
		for p in [[br.x+5,br.y+5],[br.x+br.w-7,br.y+5],[br.x+5,br.y+br.h-7],[br.x+br.w-7,br.y+br.h-7]]:
			for j in 2:
				for i in 2: map[(p[1] + j) * MW + p[0] + i] = 0
			var pp := Vector2((p[0] + 1) * T, (p[1] + 1) * T + 8); pillars.append(pp); obst.append({x = pp.x, y = pp.y - 4, r = 17.0})
	var keep_off: Array = [start]
	if goal.x > 0: keep_off.append(goal)
	if stairs != null: keep_off.append(Vector2(stairs.x, stairs.y))
	if door != null: keep_off.append(Vector2(door.x, door.y))
	for sd in sidedoors: keep_off.append(Vector2(sd.x, sd.y))
	var far_ok := func(p: Vector2, r: float) -> bool:
		for q in keep_off:
			if p.distance_to(q) < r: return false
		return true
	var placed: Array = []
	var put := func(c: int, p: Vector2, r: float) -> bool:
		if hits(p.x, p.y, r) or near_alcove(p, 50) or not far_ok.call(p, 110.0): return false
		for q in placed:
			if p.distance_to(q) < 130: return false
		decor.append({kind = "bld", id = sp_id(sset, c), pos = p, s = .85 if sp_id(sset, c) == "bld_bench" else .8 * UP.get("sp_%s_%d" % [sset, c], 1.0)}); obst.append({x = p.x, y = p.y - 4, r = r})
		placed.append(p); return true
	# 필드 소품: 장소에 맞는 것만(길가용·빈터용). 담장 토막·맨홀처럼 혼자 있으면 뜬금없는 건 안 씀
	const FROAD := {f01 = [1, 3], f02 = [2, 1], f03 = [2], f04 = [1, 3], f05 = [2, 3], f06 = [1, 3], f07 = [3], f08 = [3], f09 = [0, 2, 3], f10 = [2], f11 = [3]}
	const FOPEN := {f01 = [], f02 = [], f03 = [3], f04 = [2], f05 = [], f06 = [2], f07 = [2], f08 = [1], f09 = [], f10 = [], f11 = [0, 1]}      # 볼거리는 길가 장면으로. 여기선 흔한 것만
	if sset.begins_with("f") and town != null:
		# 큰길: 출구에서 거리 지도를 거꾸로 따라 출발점까지, 폭 3칸
		var cur := Vector2i(int(goal.x / T), int(goal.y / T))
		var route: Array = []
		var guard := 0
		while guard < MW * MH and cur.x >= 0 and flow[cur.y * MW + cur.x] > 0:
			guard += 1; route.append(cur)
			var bestn := cur; var bv: int = flow[cur.y * MW + cur.x]
			for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n2: Vector2i = cur + dv
				if at(n2.x, n2.y) != 0: continue
				var fv: int = flow[n2.y * MW + n2.x]
				if fv >= 0 and fv < bv: bv = fv; bestn = n2
			if bestn == cur: break
			cur = bestn
		# 칸 계단 대신 부드러운 곡선 길: 큰길 + 샛길 두어 개를 곡선으로 다듬어 칠한다(바닥 그림이 섞이는 마스크)
		if road_line.size() > 10:
			# 생성할 때 판 곡선을 그대로 길로: 칸 최단경로(모서리 깎기) 대신 넓고 자연스러운 굽이
			var rl := road_line.duplicate()
			# 큰길 양 끝을 실제 들어온 곳·나가는 곳까지 부드럽게 잇는다
			if road_end.x >= 0:
				var e0: Vector2 = rl[-1]
				for t in range(1, 9): rl.append(e0.lerp(Vector2(road_end.x + .5, road_end.y + .5), t / 8.0))
			if ent_pos.x >= 0:
				var e1: Vector2 = rl[-1]; var tgt := Vector2(ent_pos.x + .5, ent_pos.y + 2.5); var ctl := Vector2(e1.x, lerpf(e1.y, tgt.y, .6))
				for t in range(1, 13):
					var f: float = t / 12.0; rl.append(e1.lerp(ctl, f).lerp(ctl.lerp(tgt, f), f))
			if start.x > 0:
				var s0: Vector2 = rl[0]; var sp := start / T
				if s0.distance_to(sp) > 1.5:
					var pre := PackedVector2Array()
					for t in range(0, 8): pre.append(sp.lerp(s0, t / 8.0))
					pre.append_array(rl); rl = pre
			var main := _meander(_resample(rl, .5), 1.7)
			paths = [main]
			var bls: Array = branch_lines.duplicate(); bls.shuffle()
			for bl in bls: paths.append(_meander(_resample(bl, .5), .9))
		else:
			paths = [_smooth_route(route)]
		var ends2: Array = wild_ends.duplicate(); ends2.shuffle()
		var onroute := {}
		for c in route: onroute[c] = true
		for e in ends2.slice(0, 2):
			var cur2 := Vector2i(int(e.x / T), int(e.y / T)); var br: Array = []
			var g2 := 0
			while g2 < 4000 and cur2.x >= 0 and flow[cur2.y * MW + cur2.x] > 0 and not onroute.has(cur2):
				g2 += 1; br.append(cur2)
				var bn := cur2; var bv2: int = flow[cur2.y * MW + cur2.x]
				for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n3: Vector2i = cur2 + dv
					if at(n3.x, n3.y) != 0: continue
					var fv3: int = flow[n3.y * MW + n3.x]
					if fv3 >= 0 and fv3 < bv2: bv2 = fv3; bn = n3
				if bn == cur2: break
				cur2 = bn
			if br.size() > 10 and road_line.size() <= 10: br.append(cur2); paths.append(_smooth_route(br))
		_paint_paths4([1.75, 1.15])
		if OS.get_environment("PMASK") != "":
			var im := Image.create_from_data(MW * 4, MH * 4, false, Image.FORMAT_L8, pmask)
			var dbg := Image.create(MW, MH, false, Image.FORMAT_RGB8)
			for j in MH:
				for i in MW: dbg.set_pixel(i, j, Color(.2, .2, .2) if at(i, j) == 1 else Color(.6, .8, .5))
			dbg.resize(MW * 4, MH * 4, Image.INTERPOLATE_NEAREST)
			for y in MH * 4:
				for x in MW * 4:
					var v: float = im.get_pixel(x, y).r
					if v > .05: dbg.set_pixel(x, y, dbg.get_pixel(x, y).lerp(Color(.9, .3, .2), v))
			dbg.save_png(OS.get_environment("PMASK") + "/pmask_%s.png" % sset)
		var kp: Array = []
		for q in keep_off: kp.append(q / T)
		dress_road(sset, kp)
		if stairs != null: obst = obst.filter(func(o): return Vector2(o.x, o.y).distance_to(Vector2(stairs.x, stairs.y)) > 78.0 + float(o.r))      # 나가는 곳 바로 앞은 걸리는 것 없이
		for q in scene_at: placed.append(q * T)
		# 길가 소품(가로등·담장 등): 일정 간격으로 좌우 번갈아
		var pl0: PackedVector2Array = paths[0]
		for k in range(12, pl0.size() - 12, 34):
			var dir: Vector2 = (pl0[k + 1] - pl0[k - 1]).normalized(); var nrm := Vector2(-dir.y, dir.x)
			var side: float = 1.0 if (k / 22) % 2 == 0 else -1.0
			for off in [3.5, 4.3]:
				var p: Vector2 = (pl0[k] + nrm * side * off) * T
				var rl: Array = FROAD.get(sset, [1])
				if put.call(rl[(k / 22) % rl.size()], p, 14.0): break
		# 빈터: 나머지 소품을 드문드문
		for k in int(open_cells.size() / 260):
			var c: Vector2i = open_cells[randi() % open_cells.size()]
			if town.path[c.y * MW + c.x] == 1: continue
			var ol: Array = FOPEN.get(sset, [0])
			if ol.is_empty(): break                 # 정문 길: 화분에 심은 막대 나무는 빈터에 안 둔다(풀밭 한가운데 어색)
			put.call(ol[randi() % ol.size()], Vector2((c.x + .5) * T, (c.y + .7) * T), 16.0)
		declutter_paths()
		untangle()
	elif sset.begins_with("d"):
		# 방마다 가구 무리: 큰 가구는 북쪽 모서리에 벽에서 조금 떨어뜨려 놓고 옆에 작은 물건,
		# 남쪽(카메라 쪽)은 비운다. 가운데는 싸울 자리로 남김
		var A: Dictionary = Actor.art()
		var tall: Array = []; var mid: Array = []; var small: Array = []
		for c in 4:
			var b = A.get("sp_%s_%d" % [sset, c], {}).get("b", [[0, 0, 0, 256]])[0]
			var hh: int = int(b[3]) - int(b[1])
			if hh > 330: tall.append(c)
			elif hh < 190: small.append(c)
			else: mid.append(c)
		var any_of := func(lst: Array, alt: Array) -> int:
			if lst.size(): return lst[randi() % lst.size()]
			return alt[randi() % alt.size()]
		var all4 := [0, 1, 2, 3]
		var kof := func(c: int) -> float: return .72 if c in tall else (.8 if c in mid else .9)
		for r in rooms:
			if boss_room or r.w < 7 or r.h < 6: continue
			var L: float = r.x; var R: float = r.x + r.w; var Tp: float = r.y
			var spots: Array = []
			var c1: int = any_of.call(tall, mid + all4); var c2: int = any_of.call(small, all4)
			spots.append([c1, Vector2(L + 1.4, Tp + .75), 16.0]); spots.append([c2, Vector2(L + 3.1, Tp + 1.2), 10.0])
			if randf() < .8:
				var c3: int = any_of.call(mid + tall, all4); var c4: int = any_of.call(small, all4)
				spots.append([c3, Vector2(R - 1.4, Tp + .75), 16.0]); spots.append([c4, Vector2(R - 3.1, Tp + 1.2), 10.0])
			# 옆벽에는 두지 않음(앞모습 그림이라 옆벽에 붙이면 벽을 보는 것처럼 어색)
			# 가운데 섬은 두지 않음: 싸울 자리는 비워 둔다. 두 모서리 중 한쪽에만(가끔 양쪽)
			if spots.size() > 2 and randf() < .7: spots = spots.slice(0, 2) if randf() < .5 else spots.slice(2, 4)
			for sp in spots:
				var p: Vector2 = sp[1] * T
				var bb: Array = A.get("sp_%s_%d" % [sset, sp[0]], {}).get("b", [[0, 0, 100, 100]])[0]
				var hw: float = max(0.0, (float(bb[2]) - float(bb[0])) * .24 * kof.call(sp[0]) / 2.0 - 12.0)       # 그림 너비만큼 막힘
				if hits(p.x - hw, p.y, 12.0) or hits(p.x + hw, p.y, 12.0) or hits(p.x, p.y, sp[2]) or near_alcove(p, 50) or near_opening(r, p, 1) or not far_ok.call(p, 90.0): continue
				var close := false
				for q in placed:
					if p.distance_to(q) < 34: close = true
				if close: continue
				decor.append({kind = "bld", id = sp_id(sset, sp[0]), pos = p, s = .85 if sp_id(sset, sp[0]) == "bld_bench" else kof.call(sp[0])}); obst.append({x = p.x, y = p.y - 4, r = sp[2]})
				for dx in [-hw, hw]: obst.append({x = p.x + dx, y = p.y - 4, r = 12.0})
				placed.append(p)
