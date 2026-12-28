# 8방향 캐릭터 그림(웹 버전 meta.json 아틀라스 그대로 사용)
class_name Actor
extends Node3D

static var META := {}
static var ART := {}

# 새 손그림 4방향 시트(godot/art): 칸마다 정면·왼쪽·오른쪽·뒷면, 발은 칸 아래에서 16px 위(절반 크기 기준)
static func art() -> Dictionary:
	if ART.is_empty():
		var f = FileAccess.open("res://art/art.json", FileAccess.READ)
		if f: ART = JSON.parse_string(f.get_as_text())
	return ART

var aid := ""            # 새 그림 이름(없으면 옛 그림)
var sheets := {}         # idle / atk / hit / down → 텍스처
var aps := 0.0           # 새 그림 한 픽셀 크기
var base := ""
var idle_h := 0.0
var casting := false     # 시전 중(주인공): 스태프 내민 그림
var sheet := "idle"
var cell := 0

static func meta() -> Dictionary:
	if META.is_empty():
		var f = FileAccess.open("res://assets/sprites/meta.json", FileAccess.READ)
		if f: META = JSON.parse_string(f.get_as_text())
	return META

var sname := ""
var m: Dictionary
var spr := Sprite3D.new()
var shadow: MeshInstance3D
var anim := "stance"
var at := 0.0          # 현재 동작 시간
var face := PI / 2     # 바라보는 방향(웹과 같음: x 오른쪽, y 아래=남쪽)
var height_px := 46.0  # 웹 버전 drawF 의 H
var pages: Array = []

# ---- 새 픽셀 캐릭터: 가로 5칸 시트(①기본 ②숨 ③마법·공격 ④맞음 ⑤쓰러짐/기쁨), 4칸 시트도 됨, 오른쪽을 봄(왼쪽은 뒤집음)
var px := ""
var px_front := false
var px_cell := 0.0
var px_n := 4
func setup_px(file: String, h_px: float, front := false) -> void:
	px = file; px_front = front; height_px = h_px
	var tex: Texture2D = load("res://art/px/%s.png" % file)
	spr.texture = tex; spr.region_enabled = true; spr.centered = true
	px_cell = tex.get_height(); px_n = int(round(tex.get_width() / px_cell))
	# 실제 그림 키 ≈ 칸의 80% → 웹 키(height_px)에 맞춤
	aps = height_px / (px_cell * .8) / 32.0 * World.STAND
	spr.pixel_size = aps
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spr.shaded = true
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if px_n == 1:                       # 고해상도 SD 한 장(A 방식): 부드럽게 줄이고 동작은 코드로
		aps = height_px / (px_cell * .9) / 32.0 * World.STAND
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(spr)
	var q = QuadMesh.new(); q.size = Vector2(1.1, .55) * (height_px / 46.0)
	var sm = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = World.glow_tex(); sm.albedo_color = Color(0, 0, 0, .55)
	shadow = MeshInstance3D.new(); shadow.mesh = q; shadow.material_override = sm
	shadow.rotation_degrees.x = -90; shadow.position.y = .02
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	_apply()

# ---- 8방향 픽셀 주인공(PixelLab): 줄 = 동작×8방향(동·남동·남·남서·서·북서·북·북동), 칸 = 장면
var px8 := ""
var p8: Dictionary = {}
var tied := false          # 묶인 사람: hit 동작의 앞 두 장(풀린 모습)은 빼고 묶인 장면만 천천히 반복
func setup_px8(file: String, h_px: float) -> void:
	var f = FileAccess.open("res://art/px8/%s.json" % file, FileAccess.READ)
	if f == null: setup_px("hero_apprentice", h_px); return
	p8 = JSON.parse_string(f.get_as_text())
	px8 = file; px = ""; height_px = h_px
	spr.texture = load("res://art/px8/%s.png" % file); spr.region_enabled = true; spr.centered = true
	px_cell = float(p8.cell)
	aps = height_px / float(p8.hgt) / 32.0 * World.STAND
	spr.pixel_size = aps
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spr.shaded = true
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if spr.get_parent() == null: add_child(spr)
	if shadow == null:
		var q = QuadMesh.new(); q.size = Vector2(1.1, .55) * (height_px / 46.0)
		var sm = StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_texture = World.glow_tex(); sm.albedo_color = Color(0, 0, 0, .55)
		shadow = MeshInstance3D.new(); shadow.mesh = q; shadow.material_override = sm
		shadow.rotation_degrees.x = -90; shadow.position.y = .02
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shadow)
	hd_s = Vector2.ONE
	_apply()

func dir8() -> int:
	return posmod(int(round(fposmod(face, TAU) / (PI / 4.0))), 8)

func _apply_px8() -> void:
	var nm := "idle"; var dur := 1.2; var loop := true
	if anim == "die": nm = "die"; dur = .8; loop = false
	elif anim == "hit": nm = "hit"; dur = .35; loop = false
	elif anim == "attack" or casting: nm = "cast"; dur = atk_dur; loop = casting and anim != "attack"
	elif anim == "run": nm = "walk"; dur = .8
	var A: Dictionary = p8.anims[nm]
	var d := dir8()
	var n: int = int(A.n[d])
	var t: float = at / dur
	var k: int = (int(t * n) % n) if loop else mini(n - 1, int(t * n))
	if tied and nm == "hit" and n > 3: k = 2 + int(at / 1.4 * (n - 2)) % (n - 2)
	var c: float = px_cell
	spr.region_rect = Rect2(k * c, (int(A.row) + d) * c, c, c)
	spr.flip_h = false
	spr.pixel_size = aps
	spr.position = Vector3(0, (float(p8.foot) - c / 2.0) * aps, 0)
	spr.rotation = Vector3.ZERO; spr.scale = Vector3.ONE
	_face_cam()

var atk_dur := .45      # 공격 동작 길이(몬스터마다 준비 시간에 맞춤)
var hd_s := Vector2.ONE
# A 방식: 한 장 그림을 숨쉬기·출렁임·기울기·찌그러짐으로 움직임
func _apply_hd() -> void:
	var h: float = px_cell
	spr.region_rect = Rect2(0, 0, h, h)
	spr.flip_h = (not px_front) and cos(face) < -0.05
	var dir: float = -1.0 if spr.flip_h else 1.0
	var sx := 1.0; var sy := 1.0; var rz := 0.0; var lift := 0.0
	spr.modulate = Color.WHITE
	match anim:
		"run":
			var ph := at * 11.0
			lift = absf(sin(ph)) * .10 * height_px / 46.0
			sy = 1.0 - .05 * absf(cos(ph)); sx = 1.0 + .03 * absf(cos(ph)); rz = -dir * .07 + sin(ph) * .04
		"attack":
			var t: float = clampf(at / .3, 0, 1)
			var k2: float = sin(t * PI)
			rz = -dir * .16 * k2; sx = 1.0 + .08 * k2; sy = 1.0 - .04 * k2
		"hit":
			var t2: float = clampf(at / .25, 0, 1)
			var k3: float = 1.0 - t2
			sx = 1.0 + .14 * k3; sy = 1.0 - .12 * k3; rz = dir * .12 * k3
			spr.modulate = Color(1, 1 - .5 * k3, 1 - .5 * k3)
		"die":
			var t3: float = clampf(at / .5, 0, 1)
			rz = dir * PI / 2.0 * t3; sy = 1.0 - .1 * t3
			spr.modulate = Color(1, 1, 1, 1.0 - .35 * t3)
		_:
			var b2 := sin(at * 3.2)
			sy = 1.0 + .025 * b2; sx = 1.0 - .012 * b2
			if casting: rz = -dir * .1; sx *= 1.04
	hd_s = Vector2(sx, sy)
	var foot: float = h * .95
	spr.pixel_size = aps
	spr.rotation = Vector3(0, 0, rz); spr.scale = Vector3.ONE
	spr.position = Vector3(0, (foot - h / 2.0) * aps * sy + lift, 0)
	if anim == "die": spr.position.y = lerpf(spr.position.y, h * .2 * aps, clampf(at / .5, 0, 1))
	_face_cam()

func _apply_px() -> void:
	if px_n == 1: _apply_hd(); return
	var c := 0
	if anim == "die": c = 4 if px_n >= 5 else 3
	elif anim == "hit": c = 3
	elif anim == "attack" or casting: c = 2
	else: c = 1 if fmod(at, 1.0) > .5 else 0          # 숨쉬기 두 칸
	var h: float = px_cell
	spr.region_rect = Rect2(c * h, 0, h, h)
	spr.flip_h = (not px_front) and cos(face) < -0.05
	spr.pixel_size = aps
	var foot: float = h - h / 16.0                       # 발바닥 = 칸 아래에서 2/32
	spr.position = Vector3(0, (foot - h / 2.0) * aps, 0)
	spr.rotation = Vector3.ZERO; spr.scale = Vector3.ONE
	if anim == "die" and px_n >= 5:
		pass                                             # 쓰러진 그림이 따로 있음
	elif anim == "die":
		spr.rotation.z = (PI / 2.0) * (-1.0 if spr.flip_h else 1.0); spr.position.y = h * .18 * aps
	elif anim == "run":
		var ph := at * 10.0; var hop := absf(sin(ph))
		spr.position.y += hop * .12 * height_px / 46.0
		spr.rotation.z = sin(ph) * .08
	_face_cam()

# 원근 없이: 멀고 가까워도 화면 크기 고정, 위에서 내려다봐 납작해지는 것도 보정(뒤틀림 방지)
# 판은 땅에 수직으로 세워 둠(뒤로 눕히면 의자·벽에 머리가 파묻힘)
func _face_cam() -> void:
	if not is_inside_tree(): return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var B: Basis = cam.global_basis.orthonormalized()
	var gp: Vector3 = global_position
	var fwd: Vector3 = -B.z
	var depth: float = (gp - cam.global_position).dot(fwd)
	var k: float = 1.0 if cam.projection == Camera3D.PROJECTION_ORTHOGONAL else clampf(depth / 16.25, .3, 3.0)
	var ce: float = clampf(sqrt(fwd.x * fwd.x + fwd.z * fwd.z), .5, 1.0)   # 내려다보는 각의 cos
	var rz: float = spr.rotation.z
	var up: float = spr.position.y
	spr.global_basis = Basis.from_scale(Vector3(k, k / ce, k)) * Basis(Vector3(0, 0, 1), rz) * Basis.from_scale(Vector3(hd_s.x, hd_s.y, 1))
	spr.global_position = gp + Vector3(0, up * k / ce, 0)

func setup(name: String, h_px: float, art_name := "") -> void:
	sname = name; height_px = h_px
	if art_name != "" and (art().has(art_name) or art().has(art_name + "_down")):
		_setup_art(art_name); return
	m = meta().get(name, {})
	var n: int = int(m.get("pages", 1))
	for i in n:
		pages.append(load("res://assets/sprites/%s%s.png" % [name, ("_%d" % i) if i > 0 else ""]))
	spr.texture = pages[0]
	spr.region_enabled = true
	spr.centered = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # 발밑 그림자를 따로 그림
	spr.shaded = true
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var k: float = height_px / float(m.get("hgt", m.ch))
	spr.pixel_size = k / 32.0 * World.STAND
	add_child(spr)
	# 발밑 그림자
	var q = QuadMesh.new(); q.size = Vector2(1.1, .55) * (height_px / 46.0)
	var sm = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = World.glow_tex(); sm.albedo_color = Color(0, 0, 0, .55)
	shadow = MeshInstance3D.new(); shadow.mesh = q; shadow.material_override = sm
	shadow.rotation_degrees.x = -90; shadow.position.y = .02
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	_apply()

func _setup_art(a: String) -> void:
	aid = a
	var A := art()
	base = a.trim_suffix("_idle").trim_suffix("_full")
	for k in [["idle", a], ["atk", base + "_atk"], ["atk", base + "_atk1"], ["cast", base + "_cast"], ["hit", base + "_hit"], ["down", base + "_down"]]:
		if A.has(k[1]) and not sheets.has(k[0]): sheets[k[0]] = load("res://art/%s.png" % k[1])
	# 키: 정면 칸의 실제 그림 높이(무기·모자 포함)를 웹 키(height_px)에 맞춤
	var ref: String = a if A.has(a) else base + "_down"
	var b: Array = A[ref].b[0]
	var hh: float = float(b[3] - b[1]) if A.has(a) else float(b[3] - b[1]) * 2.2
	idle_h = hh if A.has(a) else 0.0
	aps = height_px / max(1.0, hh) / 32.0 * World.STAND
	spr.pixel_size = aps
	spr.centered = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spr.shaded = true
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	spr.region_enabled = true
	add_child(spr)
	var q = QuadMesh.new(); q.size = Vector2(1.1, .55) * (height_px / 46.0)
	var sm = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = World.glow_tex(); sm.albedo_color = Color(0, 0, 0, .55)
	shadow = MeshInstance3D.new(); shadow.mesh = q; shadow.material_override = sm
	shadow.rotation_degrees.x = -90; shadow.position.y = .02
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	_apply()

static func dir4(a: float) -> int:
	# 0 정면(카메라 쪽=남) · 1 왼쪽 · 2 오른쪽 · 3 뒷면
	var c := cos(a); var s := sin(a)
	if absf(c) > absf(s) * .85: return 2 if c > 0 else 1
	return 0 if s > 0 else 3

func _apply_art() -> void:
	var key := "idle"
	if anim == "die" and sheets.has("down"): key = "down"
	elif anim == "attack" and sheets.has("atk"): key = "atk"
	elif casting and anim != "hit" and sheets.has("cast"): key = "cast"
	elif anim == "hit" and sheets.has("hit"): key = "hit"
	if not sheets.has(key): key = "idle" if sheets.has("idle") else "down"
	var name: String = aid
	match key:
		"atk": name = base + "_atk" if art().has(base + "_atk") else base + "_atk1"
		"cast": name = base + "_cast"
		"hit": name = base + "_hit"
		"down": name = base + "_down"
	var M: Dictionary = art()[name]
	var n: int = int(M.n); var cw: float = float(M.w) / n; var h: float = float(M.h)
	var c: int = dir4(face) if n == 4 else 0
	sheet = key; cell = c
	spr.texture = sheets[key]
	spr.region_rect = Rect2(c * cw, 0, cw, h)
	var foot: float = h - (20.0 if key == "down" else 16.0)
	var ps := aps
	if key == "down" and idle_h > 0:
		# 쓰러진 그림은 원본이 크게 그려져 있어서, 누운 길이를 선 키의 1.15배로 맞춤
		var db: Array = M.b[0]
		ps = aps * minf(1.0, idle_h * 1.15 / max(1.0, float(db[2] - db[0])))
	spr.pixel_size = ps
	spr.position = Vector3(0, (foot - h / 2.0) * ps, 0)
	spr.flip_h = false
	spr.rotation = Vector3.ZERO
	spr.scale = Vector3.ONE
	# 걷기·맞기·공격은 그림을 흔들어 표현
	if key == "idle" or key == "cast":
		if anim == "run":
			# 걸음: 통통 튀고 좌우로 기우뚱 + 착지할 때 살짝 눌림
			var ph := at * 10.0
			var hop := absf(sin(ph))
			spr.position.y += hop * .14 * height_px / 46.0
			spr.rotation.z = sin(ph) * .13
			spr.scale = Vector3(1.0 + (1.0 - hop) * .05, 1.0 - (1.0 - hop) * .06, 1.0)
		elif anim == "hit": spr.rotation.z = .12 if c != 1 else -.12
		elif anim == "attack": spr.position.y += sin(clampf(at * 6.0, 0.0, PI)) * .08
		else: spr.position.y += sin(at * 2.4) * .012 * height_px / 46.0      # 숨쉬기

func set_anim(a: String) -> void:
	if a != anim:
		anim = a
		at = 0.0

func anim_done() -> bool:
	if aid != "" or px != "" or px8 != "": return at > .4
	var A: Dictionary = m.anims.get(anim, m.anims.get("stance", m.anims.values()[0]))
	return A.type == "play_once" and at * 1000.0 >= A.dur

static func fdir(a: float) -> int:
	var d = fposmod(rad_to_deg(a), 360.0)
	return posmod(int(round((d - 180.0) / 45.0)), 8)

func _frame(A: Dictionary) -> int:
	var n: int = int(A.frames)
	if n <= 1: return 0
	var p: float = at * 1000.0 / max(1.0, float(A.dur))
	if A.type == "play_once": return min(n - 1, int(p * n))
	if A.type == "back_forth":
		var mm = 2 * n - 2; var q = int(p * mm) % mm
		return q if q < n else mm - q
	return int(p * n) % n

func cur_frame() -> Array:
	var A: Dictionary = m.anims.get(anim, m.anims.get("stance", m.anims.values()[0]))
	return [anim, fdir(face) if int(m.dirs) == 8 else 0, _frame(A)]

func tick(dt: float) -> void:
	at += dt
	_apply()

func _apply() -> void:
	if px8 != "": _apply_px8(); return
	if px != "": _apply_px(); return
	if aid != "": _apply_art(); return
	if m.is_empty(): return
	var A: Dictionary = m.anims.get(anim, m.anims.get("stance", m.anims.values()[0]))
	var dir = fdir(face) if int(m.dirs) == 8 else 0
	var fr = _frame(A)
	var ps = spr.pixel_size
	if m.has("fr"):
		var f = m.fr[(int(A.row) + dir) * int(m.nf) + fr]
		if f == null: return
		spr.texture = pages[int(f[0])]
		spr.region_rect = Rect2(f[1], f[2], f[3], f[4])
		var cx: float = f[5] + f[3] / 2.0 - m.anchor[0]
		var cy: float = f[6] + f[4] / 2.0 - m.anchor[1]
		spr.position = Vector3(cx * ps, -cy * ps, 0)
	else:
		spr.region_rect = Rect2(fr * m.cw, (int(A.row) + dir) * m.ch, m.cw, m.ch)
		spr.position = Vector3((m.cw / 2.0 - m.anchor[0]) * ps, -(m.ch / 2.0 - m.anchor[1]) * ps, 0)
