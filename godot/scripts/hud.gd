# 게임 화면 위 UI — 웹 drawHud + #hudbtns/#belt/#bagbtn/#pausebtn/#talkBtn/#toast
# 화면 크기는 웹의 CSS 픽셀과 같게(가로 832 × 세로 384 기준) 맞춰 수치를 그대로 쓴다.
class_name Hud
extends CanvasLayer

const STICKR := 54.0
# 픽셀 틀(art/hud, 픽셀랩): 한 점 = U. 화면 점의 정수배로 맞춰 도트가 들쭉날쭉하지 않게
static var U := 1.0
static var HX := {}
static func hx(n: String) -> Texture2D:
	if not HX.has(n): HX[n] = load("res://art/hud/%s.png" % n)
	return HX[n]
static func set_u(vp: Viewport) -> void:
	var k: float = float(vp.get_window().size.y) / maxf(1.0, vp.get_visible_rect().size.y)
	U = roundf(k) / k if k >= 2.5 else 1.0
static func hsz(n: String) -> Vector2: return hx(n).get_size() * U

var main            # main.gd
var game: Game
var cam: Camera3D
var draw := HudDraw.new()
var px := HudPx.new()          # 픽셀 틀(또렷하게 그림)
var mini := TextureRect.new()
var mini_pic := ColorRect.new()      # 지도 그림(셰이더)
var mini_top := Control.new()         # 표시 점
var toast_l := Label.new()
var save_l := Label.new()      # 오른쪽 위 "자동 저장 중…"
var save_t := 0.0
var toast_t := 0.0
var fader := ColorRect.new()

# 버튼(터치를 직접 나눠 주므로 그림 역할만)
var pause_b := Control.new()
var bag_b := Control.new()
var bag_dot := ColorRect.new()
var belt := GridContainer.new()
var skills := Control.new()     # 보조 마법: 조준 스틱 둘레에 부채꼴로(직접 배치)
var talk_b := Button.new()
var hot: Array = []      # [Control, Callable]

# 터치 스틱
var move_id := -1
var aim_id := -1
var mo := Vector2(); var mc := Vector2(); var ao := Vector2(); var ac := Vector2()
var mouse_aim = null
var mouse_down := false
var touch_ui := true
var pad_on := false

static var TX := {}
static func tx(n: String) -> Texture2D:
	if not TX.has(n): TX[n] = load("res://art/ui/%s.png" % n)
	return TX[n]

var V2 := {}
# 새 HUD 그림은 그리기(_draw) 전에 미리 불러 둔다(그리는 도중 처음 불러오면 흰 네모로 나옴)
func v2(n: String) -> Texture2D:
	if not V2.has(n): V2[n] = Ui.v2tex(n)
	return V2[n]

func _ready() -> void:
	layer = 1
	for n in ["pt_hero_girl", "pt_hero_boy", "bk_tab_icons"]: v2(n)
	for n in ["panel", "map", "ring", "knob", "btn", "slot", "slot_big", "fill_hp", "fill_mp", "cap_hp", "cap_mp"]: hx(n)
	set_u(get_viewport())
	var root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	px.hud = self; px.set_anchors_preset(Control.PRESET_FULL_RECT); px.mouse_filter = Control.MOUSE_FILTER_IGNORE; px.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; root.add_child(px)
	draw.hud = self; draw.set_anchors_preset(Control.PRESET_FULL_RECT); draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(draw)
	mini.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mini)
	mini_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; mini_top.mouse_filter = Control.MOUSE_FILTER_IGNORE; mini.add_child(mini_pic); mini.add_child(mini_top)
	mini_top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mini_top.draw.connect(func():
		if game.P == null: return
		mini_top.draw_texture_rect(hx("map"), Rect2(-Vector2(7, 7) * U, hsz("map")), false)      # 틀은 지도 그림 위에
		for m in draw.marks:
			var c: Vector2 = m[0] - mini.position
			mini_top.draw_circle(c, 4.2, Color(.1, .04, .06)); mini_top.draw_circle(c, 3.0, m[1])
		var dp: Vector2 = mini_pos(game.P.x, game.P.y) - mini.position
		var dl := Vector2(cos(game.P.face), sin(game.P.face))
		var ar := func(r: float) -> PackedVector2Array: return PackedVector2Array([dp + dl * r * 1.25, dp + dl.rotated(2.5) * r, dp - dl * r * .35, dp + dl.rotated(-2.5) * r])
		mini_top.draw_colored_polygon(ar.call(9.0), Color(.98, .93, .78)); mini_top.draw_colored_polygon(ar.call(6.6), Color("#c8321e")))
	# 일시정지 버튼(두 줄)
	for q in [[pause_b, 4], [bag_b, 1]]:
		var qb: Control = q[0]; qb.custom_minimum_size = hsz("btn"); qb.size = hsz("btn"); qb.mouse_filter = Control.MOUSE_FILTER_IGNORE; qb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		qb.draw.connect(func(): qb.draw_texture_rect(hx("btn"), Rect2(Vector2.ZERO, hsz("btn")), false))
		var bat := AtlasTexture.new(); bat.atlas = v2("bk_tab_icons"); bat.region = Rect2(256 * int(q[1]) + 38, 38, 180, 180)
		var bic := TextureRect.new(); bic.texture = bat; bic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bic.position = hsz("btn") / 2 - Vector2(14, 14); bic.size = Vector2(28, 28); bic.modulate = Color(1.45, 1.4, 1.35) if int(q[1]) == 1 else Color(1.15, 1.15, 1.15); bic.mouse_filter = Control.MOUSE_FILTER_IGNORE; bic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; qb.add_child(bic)
	root.add_child(pause_b)
	root.add_child(bag_b)
	bag_dot.color = Color(0, 0, 0, 0); bag_dot.size = Vector2(13, 13); bag_dot.position = Vector2(29, -1); bag_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot = TextureRect.new(); dot.texture = tx("ui_hud_newdot"); dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; dot.size = Vector2(13, 13); dot.mouse_filter = Control.MOUSE_FILTER_IGNORE; bag_dot.add_child(dot)
	bag_b.add_child(bag_dot)
	belt.columns = 1; belt.add_theme_constant_override("h_separation", 6); belt.add_theme_constant_override("v_separation", 4); belt.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(belt)
	skills.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(skills)
	talk_b.add_theme_stylebox_override("normal", Ui.btn_box(false, 0.0, Vector4(22, 10, 22, 12), true)); talk_b.add_theme_color_override("font_color", Color("#f6e7c4"))
	talk_b.add_theme_color_override("font_outline_color", Color("#1a0c10")); talk_b.add_theme_constant_override("outline_size", 4)
	talk_b.add_theme_font_size_override("font_size", 16); talk_b.add_theme_font_override("font", Ui.display); talk_b.mouse_filter = Control.MOUSE_FILTER_IGNORE; talk_b.visible = false
	root.add_child(talk_b)
	# 패드를 쓰면 일시정지·가방·지도 옆에도 버튼 이름
	_hint(pause_b, "ST"); pause_b.get_node("hint").position = Vector2(20, 24)
	_hint(bag_b, "SEL"); bag_b.get_node("hint").position = Vector2(24, 26)
	_hint(mini, "L3 지도"); mini.get_node("hint").position = Vector2(-4, -6)
	toast_l.add_theme_stylebox_override("normal", _pill(.86, Color(.79, .64, .36, .7), 18, 7, 16))
	toast_l.add_theme_font_size_override("font_size", 14); toast_l.add_theme_font_override("font", Ui.display); toast_l.add_theme_color_override("font_color", Color("#fff0d2")); toast_l.modulate.a = 0; toast_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := CanvasLayer.new(); tl.layer = 95; add_child(tl); tl.add_child(toast_l)      # 가방·상점 책 위에 보이게(전엔 책 뒤에 가려졌음)
	save_l.text = "자동 저장 중 …"; save_l.add_theme_font_size_override("font_size", 13); save_l.add_theme_color_override("font_color", Color(1, .95, .8))
	save_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8)); save_l.add_theme_constant_override("outline_size", 4)
	save_l.modulate.a = 0; save_l.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(save_l)
	fader.color = Color(0, 0, 0, 1); fader.set_anchors_preset(Control.PRESET_FULL_RECT); fader.mouse_filter = Control.MOUSE_FILTER_IGNORE; fader.modulate.a = 0
	root.add_child(fader)
	touch_ui = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")

func inset() -> Dictionary:
	var vs = get_viewport().get_visible_rect().size
	var sa = DisplayServer.get_display_safe_area(); var ss = DisplayServer.screen_get_size()
	if ss.x <= 0 or OS.get_name() != "Android": return {t = 0.0, r = 0.0, b = 0.0, l = 0.0}
	var k = vs.x / ss.x
	# 카메라 구멍(펀치홀) 때문에 한쪽 여백이 크게 잡히는 폰(갤럭시 울트라 등): 구멍은 작으니 여백은 조금만
	var cap := 12.0
	return {t = min(cap, sa.position.y * k), l = min(cap, sa.position.x * k), r = min(cap, (ss.x - sa.end.x) * k), b = min(cap, (ss.y - sa.end.y) * k)}

func show_saving() -> void:
	if game.no_save: return
	save_t = 1.6

# ---------------- 게임 중 알림: 내용에 따라 자리를 나눈다(화면 가운데는 비움) ----------------
#  ① 획득·구입·부족 같은 짧은 알림 → 작은 지도 아래에 작게 쌓임(최대 3줄)   ② 루멘 교수·신입생의 말, 도움말 → 양쪽 스틱 사이 맨 아래 한 줄 띠
#  ③ 새 목표 → 맨 위 목표 글이 잠깐 빛남(같은 글을 두 번 띄우지 않음)       ④ 창(가방·상점)이 열려 있을 때 → 위쪽 가운데 작은 알약
var feed: Array = []      # [{node, t}]
var say_p: PanelContainer = null
var say_l: Label = null
var say_f: TextureRect = null
var say_n: Label = null
var say_t := 0.0
var say_q: Array = []     # 밀린 말: [이름, 글, 초]
var say_tip := ""
var goal_glow := 0.0
func _pill(bg_a := .72, edge := Color(.79, .64, .36, .55), px := 12, py := 4, r := 13) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = Color(.07, .045, .06, bg_a); b.border_color = edge; b.set_border_width_all(1); b.set_corner_radius_all(r)
	b.content_margin_left = px; b.content_margin_right = px; b.content_margin_top = py; b.content_margin_bottom = py; return b
func show_toast(msg: String) -> void:
	if not playing():
		toast_l.text = msg; toast_t = 1.6; return
	if msg.begins_with("목표: "): goal_glow = 2.6; return
	var c := msg.find(" · 루멘 교수: ")
	if c > 0: _feed(msg.left(c), Color("#ffe08a")); _say("루멘 교수", msg.substr(c + 10)); return
	c = msg.find(": ")
	if c > 0 and c <= 8 and not msg.begins_with("먼저 목표"): _say(msg.left(c), msg.substr(c + 2)); return
	if msg.length() > 26: _say("", msg); return
	var bad: bool = msg.contains("모자라") or msg.contains("부족") or msg.contains("가득") or msg.contains("없어요") or msg.begins_with("먼저")
	_feed(msg, Color("#ffb9a0") if bad else Color("#fff0d2"))
func _feed(msg: String, col: Color) -> void:
	for f in feed:
		if f.node.text == msg: f.t = 2.4; return      # 같은 말은 쌓지 않고 시간만 늘림
	var l := Label.new(); l.text = msg; l.add_theme_stylebox_override("normal", _pill(.62, Color(.79, .64, .36, .35), 10, 3, 11)); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", Ui.display); l.add_theme_font_size_override("font_size", 12); l.add_theme_color_override("font_color", col); l.modulate.a = 0.0
	draw.get_parent().add_child(l); feed.append({node = l, t = 2.4})
	while feed.size() > 3: feed.pop_front().node.queue_free()
func _say(who: String, msg: String) -> void:
	var d: float = clampf(1.3 + msg.length() * .075, 2.2, 6.0)
	for q in say_q:
		if q[1] == msg: return
	for q in say_q:
		if q.size() > 3: say_q.push_front([who, msg, d]); return      # 이야기 중이면 짧은 안내를 먼저 끼워 줌
	say_q.append([who, msg, d])
	if say_q.size() > 3: say_q.pop_front()
# 이야기 대사 한 묶음: 차례로 흐름. 새 묶음이 오면 지난 구역에서 못 다 한 말은 접음(keep 은 남김)
func story_lines(lines: Array, keep: bool) -> void:
	say_q = say_q.filter(func(q): return q.size() < 4 or q[3])
	var me: String = String(game.P.get("name", "견습생"))
	for l in lines:
		var t: String = String(l[1]).replace("{이름}", me)
		say_q.append([l[0], t, clampf(1.5 + t.length() * .085, 2.4, 6.0), keep])
func _notice_update(dt: float, vs: Vector2, ins: Dictionary) -> void:
	var G = game.G; var on := playing()
	goal_glow = maxf(0.0, goal_glow - dt)
	# ① 오른쪽 위 작은 줄
	var fy: float = mini.position.y + mini.size.y + 24.0; var fr: float = vs.x - ins.r - 12.0
	for f in feed.duplicate():
		f.t -= dt; var n: Label = f.node
		if f.t <= 0.0 or G == null: n.queue_free(); feed.erase(f); continue
		n.visible = on; n.modulate.a = minf(minf(1.0, n.modulate.a + dt * 6.0), f.t * 3.0)
		n.reset_size(); var ty := Vector2(fr - n.size.x, fy); n.position = ty if n.modulate.a < .2 else n.position.lerp(ty, minf(1.0, dt * 12.0)); n.position.x = ty.x; fy += n.size.y + 4.0
	# ② 아래 한마디 띠
	if say_p == null:
		say_p = PanelContainer.new(); say_p.add_theme_stylebox_override("panel", _pill(.78, Color(.79, .64, .36, .6), 14, 5, 16)); say_p.mouse_filter = Control.MOUSE_FILTER_IGNORE; say_p.modulate.a = 0.0
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 9); row.mouse_filter = Control.MOUSE_FILTER_IGNORE; say_p.add_child(row)
		say_f = TextureRect.new(); say_f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; say_f.custom_minimum_size = Vector2(38, 38); say_f.size_flags_vertical = Control.SIZE_SHRINK_CENTER; say_f.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(say_f)
		var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 1); col.alignment = BoxContainer.ALIGNMENT_CENTER; col.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(col)
		say_n = Label.new(); say_n.add_theme_font_override("font", Ui.display); say_n.add_theme_font_size_override("font_size", 11); say_n.add_theme_color_override("font_color", Color("#ffd98a")); col.add_child(say_n)
		say_l = Label.new(); say_l.add_theme_font_override("font", Ui.display); say_l.add_theme_font_size_override("font_size", 13); say_l.add_theme_color_override("font_color", Color("#fff3dc")); say_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; col.add_child(say_l)
		draw.get_parent().add_child(say_p)
	if not on: say_p.modulate.a = move_toward(say_p.modulate.a, 0.0, dt * 5.0); say_p.visible = say_p.modulate.a > .01; return
	# 도움말(튜토리얼)도 같은 띠로. 대사가 있으면 대사가 먼저
	var tip: bool = G.get("tip") != null and G.tip.t > 0
	if say_t <= 0.0 and say_q.size() > 0 and say_p.modulate.a <= .02:
		var q: Array = say_q.pop_front(); _say_set(q[0], q[1], vs, ins); say_t = q[2]; say_tip = ""
	elif say_t <= 0.0 and say_q.is_empty() and tip:
		if say_tip != G.tip.text:
			if say_p.modulate.a <= .02: _say_set("", G.tip.text, vs, ins); say_tip = G.tip.text
	else: say_t -= dt
	if tip and say_tip == G.tip.text: G.tip.t -= dt
	var show: bool = say_t > 0.0 or (tip and say_tip == G.tip.text and say_q.is_empty())
	say_p.modulate.a = move_toward(say_p.modulate.a, 1.0 if show else 0.0, dt * 5.0); say_p.visible = say_p.modulate.a > .01
	say_p.reset_size()
	var by: float = vs.y - ins.b - 10.0
	if talk_b.visible: by = talk_b.position.y - 6.0      # 말 걸기 버튼이 있으면 그 위
	say_p.position = Vector2((vs.x - say_p.size.x) / 2.0, by - say_p.size.y)
func _say_set(who: String, msg: String, vs: Vector2, ins: Dictionary) -> void:
	var face: String = Story.FACE.get(who, "")
	var think: bool = msg.begins_with("~")      # 속마음
	if think: msg = msg.substr(1)
	if who == "나" and String(game.P.get("hero", "girl")) == "boy": face = "hero_boy"
	if who == "나": who = String(game.P.get("name", "견습생"))
	say_l.add_theme_color_override("font_color", Color("#d9ccff") if think else Color("#fff3dc"))
	say_f.visible = face != ""; say_n.visible = who != ""; say_n.text = who
	if face != "": say_f.texture = load("res://art/say_%s.png" % face)
	say_l.text = Ui.kw(msg)
	# 양쪽 스틱 사이에 들어가는 폭까지만(넘치면 두 줄)
	var maxw: float = maxf(260.0, vs.x - ins.l - ins.r - 2.0 * (STICKR * 3.0 + 24.0) - (75.0 if face != "" else 28.0))
	var fw: float = Ui.display.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 6.0
	if fw > maxw or fw > 430.0: fw = minf(maxw, fw * .5 + 44.0)      # 길면 두 줄을 비슷한 길이로(끝 단어만 아래로 떨어지지 않게)
	say_l.custom_minimum_size = Vector2(fw, 0)

func playing() -> bool: return game.G != null and game.G.state == "play"

func _process(dt: float) -> void:
	var vs = get_viewport().get_visible_rect().size; var ins = inset()
	_notice_update(dt, vs, ins)
	toast_t -= dt
	save_t -= dt
	save_l.modulate.a = clamp(save_t * 2.0, 0, 1) * (.55 + .15 * sin(Time.get_ticks_msec() / 160.0))
	save_l.reset_size()
	var mx: float = mini.position.x if mini.visible else vs.x - ins.r
	save_l.position = Vector2(mx - save_l.size.x - 14, ins.t + 10)
	if game.G != null and game.G.get("pull") != null:
		var du: float = game.G.pull.get("dur", 1.0)
		fader.modulate.a = clamp((game.G.pull.t - du * .45) / (du * .5), 0, 1)
	else: fader.modulate.a = move_toward(fader.modulate.a, 0.0, dt * 2.4)
	toast_l.modulate.a = clamp(toast_t * 4, 0, 1) if toast_t < .25 else min(1.0, toast_l.modulate.a + dt * 4)
	toast_l.reset_size(); toast_l.position = Vector2((vs.x - toast_l.size.x) / 2, ins.t + 10); toast_l.visible = toast_l.modulate.a > .01 and not playing()
	var on = playing()
	for c in [pause_b, bag_b, belt, skills]: c.visible = on
	if not on: talk_b.visible = false
	# 물약: 왼쪽 스틱 위에 한 줄로 쌓되, 위쪽 생명·마나 틀에 닿으면 두 줄로
	set_u(get_viewport())
	var top_lim: float = ins.t + 6 + hsz("panel").y + 8
	if pad_on:
		# 컨트롤러: 스틱 그림이 없으니 물약은 왼쪽 아래 한 줄(버튼 이름표 붙음)
		belt.columns = maxi(1, belt.get_child_count()); belt.reset_size()
		belt.position = Vector2(ins.l + 18, vs.y - ins.b - 18 - belt.size.y)
		belt.modulate.a = .72      # 아래로 내려가면 살짝 반투명(화면 가림 줄이기)
	else:
		belt.modulate.a = 1.0
		belt.columns = 1; belt.reset_size()
		if pad_pos(0).y - hsz("ring").y / 2 - 8 - belt.size.y < top_lim: belt.columns = 2; belt.reset_size()
		belt.position = Vector2(ins.l + 14, pad_pos(0).y - hsz("ring").y / 2 - 8 - belt.size.y)
	_arc_skills()
	if on:
		bag_dot.visible = game.G.bagNew
		var n = game.near_npc() if game.G.floor == 0 else null
		talk_b.visible = n != null
		if n != null:
			talk_b.text = "%s%s · %s" % ["A  " if pad_on else "", "거래하기" if n.id == "shop" else ("강화하기" if n.id == "smith" else "말 걸기"), n.name]
			talk_b.custom_minimum_size = Vector2(150, 56); talk_b.reset_size()
			talk_b.position = Vector2((vs.x - talk_b.size.x) / 2, vs.y - ins.b - 28 - talk_b.size.y)   # 아래 가운데(마법 버튼·조이스틱과 안 겹치게)
		_upd_cooldowns()
	# 지도: 평소 크기 그대로, 화면이 좁거나 낮아서 틀이 잘릴 만한 해상도에서만 줄인다
	mini.visible = on or (game.G != null and game.G.state in ["pause", "levelup"])
	mini.custom_minimum_size = Vector2.ZERO; mini.size = Vector2(84, 65) * U      # 틀(98×79) 안쪽
	mini.position = Vector2(vs.x - ins.r - 8 - 91 * U, ins.t + 6 + 7 * U)
	# 설정·가방: 지도 바로 왼쪽에 세로로
	var bx: float = mini.position.x - 7 * U - 4 - hsz("btn").x
	pause_b.position = Vector2(bx, ins.t + 6)
	bag_b.position = Vector2(bx, ins.t + 6 + hsz("map").y - hsz("btn").y)
	save_l.position = Vector2((vs.x - save_l.size.x) / 2.0, vs.y - ins.b - 26)      # 목표 글과 겹치지 않게 아래 가운데
	if game.G != null:
		if game.mg.dirty or ink.mg_ref != game.mg: _upd_minimap()
		_paint_mini()
	draw.queue_redraw(); px.queue_redraw()

func _upd_minimap() -> void:
	var mg = game.mg
	World.set_fog(mg.fog_bytes(), mg.MW, mg.MH)
	main.world.update_fog()
	mg.dirty = false
	ink.update(mg)

# 작은 지도: 내 둘레(가로 MINI_W칸)만, 큰 지도와 같은 펜 그림으로. 걸을 때 부드럽게 따라 움직임
const MINI_W := 40.0
var ink := MapInk.new()
var ink_mat: ShaderMaterial
func _paint_mini() -> void:
	if game.P == null or ink.tex == null: return
	if ink_mat == null: ink_mat = MapInk.mat(); mini_pic.material = ink_mat
	mini_pic.position = Vector2.ZERO; mini_pic.size = mini.size      # 틀 안쪽을 빈틈없이 채움
	var sp: Vector2 = mini_pic.size * MINI_W / max(1.0, mini.size.x)
	ink.apply(ink_mat, Vector2(game.P.x, game.P.y) / 32.0 - sp / 2.0, sp, MINI_W / max(1.0, mini.size.x), true)
func mini_pos(x: float, y: float) -> Vector2:      # 세상 좌표 → 작은 지도 위 화면 좌표(틀 밖은 가장자리에 붙임)
	var k: float = mini.size.x / (MINI_W * 32.0)
	var q := mini.size / 2.0 + (Vector2(x, y) - Vector2(game.P.x, game.P.y)) * k
	return mini.position + q.clamp(Vector2(6, 6), mini.size - Vector2(6, 6))

# ---------------- 버튼 만들기 ----------------
func build_buttons() -> void:
	for c in skills.get_children(): c.queue_free()
	hot = hot.filter(func(h): return h[0].get_parent() != skills)
	if game.P == null: return
	var P = game.P
	if game.active_list().size() > 1:
		var b = Label.new(); b.text = game.act_name()
		b.add_theme_font_size_override("font_size", 13); b.add_theme_color_override("font_color", Color("#f6e7c4")); b.add_theme_font_override("font", Ui.display)
		b.add_theme_color_override("font_outline_color", Color("#1a0c10")); b.add_theme_constant_override("outline_size", 4)
		var asb := Ui.sb(Color(.11, .06, .1, .86), 14, Color("#c89a48").lerp(Color(game.act_color()), .45), 2, Vector4(12, 5, 12, 6)); asb.border_width_bottom = 3
		b.add_theme_stylebox_override("normal", asb)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		skills.add_child(b); hot.append([b, func(): game.swap_active()])
		_hint(b, "LT")
	for si in P.secOrder.size():
		var id: String = P.secOrder[si]
		var b = _slot("slot_big")
		var bc: Vector2 = b.custom_minimum_size / 2
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.set_meta("sec", id)
		var ic = TextureRect.new(); ic.texture = load("res://ui/sec_%s_p.png" % id); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.position = bc - Vector2(18, 18); ic.size = Vector2(36, 36); ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; ic.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(ic)
		var cd = Control.new(); cd.set_anchors_preset(Control.PRESET_FULL_RECT); cd.mouse_filter = Control.MOUSE_FILTER_IGNORE; cd.name = "cd"
		cd.draw.connect(func():
			var f: float = cd.get_meta("f", 0.0)
			if f > 0: cd.draw_arc(bc, 10, -PI / 2, -PI / 2 + TAU * f, 32, Color(.016, .008, .03, .8), 20))
		b.add_child(cd)
		skills.add_child(b); hot.append([b, func(): game.cast_sec(id)])
		_hint(b, ["X", "Y", "B"][si])
	build_belt()

# 보조 마법 버튼을 오른쪽 조준 스틱 둘레(9시→12시)에 부채꼴로. 스틱 기준이라 해상도가 바뀌어도 안 겹침
# 둥근 칸(보조 마법·물약)
func _slot(n: String) -> Control:
	var c := Control.new(); c.custom_minimum_size = hsz(n); c.size = hsz(n); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw.connect(func(): c.draw_texture_rect(hx(n), Rect2(Vector2.ZERO, hsz(n)), false, Color(1, 1, 1, .92)))
	return c
func _arc_skills() -> void:
	skills.position = Vector2.ZERO
	var c: Vector2 = pad_pos(1)
	var btns: Array = []; var act: Control = null
	for ch in skills.get_children():
		if ch.has_meta("sec"): btns.append(ch)
		else: act = ch
	var n: int = btns.size()
	if pad_on:
		# 컨트롤러: 보조 마법은 오른쪽 아래 한 줄(버튼 이름표 붙음)
		var vs2: Vector2 = get_viewport().get_visible_rect().size; var ins2 = inset()
		var x: float = vs2.x - ins2.r - 18
		for i in range(n - 1, -1, -1):
			var b2: Control = btns[i]; b2.size = b2.custom_minimum_size
			x -= b2.size.x; b2.position = Vector2(x, vs2.y - ins2.b - 18 - b2.size.y); x -= 12
		skills.modulate.a = .72
		if act != null:
			# 컨트롤러: 주 마법 이름(LT로 바꾸기)을 보조 마법 줄 맨 앞에
			act.visible = true; act.reset_size()
			x -= act.size.x; act.position = Vector2(x, vs2.y - ins2.b - 18 - 27 - act.size.y / 2)
			var hh = act.get_node_or_null("hint")
			if hh: hh.position = Vector2(act.size.x - 16, -10)
		return
	skills.modulate.a = 1.0
	var R: float = hsz("ring").x / 2 + hsz("slot_big").x / 2 + 6.0
	var a0: float = deg_to_rad(188.0); var a1: float = deg_to_rad(262.0)
	if n == 1: a0 = deg_to_rad(225.0); a1 = a0
	elif n == 2: a0 = deg_to_rad(200.0); a1 = deg_to_rad(250.0)
	if n > 4: R += 6.0
	for i in n:
		var b: Control = btns[i]; b.size = b.custom_minimum_size
		var a: float = lerpf(a0, a1, float(i) / max(1, n - 1)) if n > 1 else a0
		b.position = c + Vector2(cos(a), sin(a)) * R - b.size / 2
	if act != null: act.visible = false     # 주 마법 이름은 맨 위 줄에 이미 있음(떠 있는 글자 없앰)
	if false:
		act.reset_size()
		# 주 마법 이름: 부채꼴 맨 왼쪽 버튼의 왼쪽(위쪽 설정·가방과 안 겹치게)
		act.position = Vector2(c.x - R - 27 - 8 - act.size.x, c.y + 6 - act.size.y / 2) if n > 0 else Vector2(c.x - STICKR * 1.15 - 8 - act.size.x, c.y - act.size.y / 2)

func _hint(c: Control, t: String) -> void:
	var h = Label.new(); h.text = t; h.name = "hint"
	h.add_theme_font_size_override("font_size", 11); h.add_theme_font_override("font", Ui.display); h.add_theme_color_override("font_color", Color("#ffe6a8"))
	h.add_theme_color_override("font_outline_color", Color("#1a0c10")); h.add_theme_constant_override("outline_size", 3)
	h.add_theme_stylebox_override("normal", Ui.sb(Color(.08, .04, .08, .88), 8, Color("#c89a48"), 1, Vector4(5, 1, 5, 2)))
	h.position = Vector2(c.custom_minimum_size.x - 14, -4); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.visible = pad_on
	c.add_child(h)

func set_pad(on: bool) -> void:
	pad_on = on
	_arc_skills()
	for c in skills.get_children() + belt.get_children() + [pause_b, bag_b, mini]:
		var h = c.get_node_or_null("hint")
		if h: h.visible = on

func _upd_cooldowns() -> void:
	var P = game.P
	for b in skills.get_children():
		if not b.has_meta("sec"): continue
		var id: String = b.get_meta("sec"); var cdv: float = P.secCd.get(id, 0.0); var mx = game.sec_cd_max(id)
		var f: float = cdv / mx if cdv > 0 else 0.0
		var cd: Control = b.get_node("cd"); cd.set_meta("f", f); cd.queue_redraw()
		b.modulate = Color(.7, .7, .75) if f > 0 else Color.WHITE

func _knob_at(o: Vector2, c: Vector2) -> Vector2:
	var d := c - o; var l := d.length()
	return o + d * (STICKR * .7 / l if l > STICKR * .7 else 1.0)
func stick_items() -> Array:
	if pad_on or not touch_ui or game.G.state != "play": return []
	var l0: Vector2 = mo if move_id >= 0 else pad_pos(0); var r0: Vector2 = ao if aim_id >= 0 else pad_pos(1)
	return [["ring", l0, .85], ["ring", r0, .85], ["knob", _knob_at(l0, mc if move_id >= 0 else l0), .9]]

func build_belt() -> void:
	for c in belt.get_children(): c.queue_free()
	hot = hot.filter(func(h): return h[0].get_parent() != belt)
	if game.P == null: return
	for id in ["pothp", "potmp", "scroll"]:
		var n: int = game.P.pot.get(id, 0)
		if id == "scroll" and (n == 0 or game.G.floor == 0): continue
		var b = _slot("slot"); var bh: Vector2 = b.custom_minimum_size / 2
		var t = TextureRect.new(); t.texture = load("res://ui/item_%s.png" % id); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = bh - Vector2(17, 17); t.size = Vector2(34, 34); t.modulate = Color(1.3, 1.3, 1.3); t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(t)
		var l = Label.new(); l.text = str(n); l.add_theme_font_size_override("font_size", 13); l.add_theme_font_override("font", Ui.display)
		l.add_theme_color_override("font_color", Color("#fff3d0")); l.add_theme_color_override("font_outline_color", Color("#1a0c10")); l.add_theme_constant_override("outline_size", 4)
		l.position = bh + Vector2(6, 2); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(l)
		if n == 0: b.modulate.a = .4
		belt.add_child(b); hot.append([b, func(): game.use_pot(id)])
		_hint(b, {pothp = "LB", potmp = "RB", scroll = "R3"}[id])

# ---------------- 터치 ----------------
func pad_pos(side: int) -> Vector2:
	var vs = get_viewport().get_visible_rect().size; var ins = inset(); var m = hsz("ring").x / 2 + 12
	return Vector2(vs.x - ins.r - m, vs.y - ins.b - m) if side else Vector2(ins.l + m, vs.y - ins.b - m)

func _hit_button(p: Vector2) -> bool:
	if not playing(): return false
	var fixed = [[pause_b, func(): main.open_pause()], [bag_b, func(): main.ui.open_bag()], [mini, func(): main.ui.open_map()]]
	if talk_b.visible: fixed.append([talk_b, func(): main.try_talk()])
	for h in fixed + hot:
		var c: Control = h[0]
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().grow(5).has_point(p):
			h[1].call(); return true
	return false

func handle_input(ev: InputEvent) -> void:
	var vs = get_viewport().get_visible_rect().size
	if ev is InputEventScreenTouch:
		var p: Vector2 = ev.position
		if ev.pressed:
			if pad_on:
				pad_on = false; main.pad_mode(false)
			if not playing(): return
			if _hit_button(p): return
			if ev.index == move_id or ev.index == aim_id: return      # 같은 손가락이 두 번 들어온 것(흉내 이벤트) → 무시
			# 왼쪽 절반은 이동만, 오른쪽 절반만 공격(왼쪽에 닿은 다른 손가락이 공격으로 잡히던 유령 터치 방지)
			if p.x < vs.x / 2:
				if move_id < 0:
					move_id = ev.index; mo = p; mc = p
			elif aim_id < 0:
				aim_id = ev.index; ao = p; ac = p      # 왼쪽과 똑같이: 누른 자리로 스틱이 옴
		else:
			if ev.index == move_id: move_id = -1
			if ev.index == aim_id: aim_id = -1
	elif ev is InputEventScreenDrag:
		if ev.index == move_id: mc = ev.position
		elif ev.index == aim_id: ac = ev.position

func clear_input() -> void:
	move_id = -1; aim_id = -1

func read_touch(P, PSX: Vector2) -> Dictionary:
	var r = {mx = 0.0, my = 0.0, aim = false, ang = 0.0, auto = false}
	if move_id >= 0:
		var d = mc - mo; var l = d.length()
		if l > 6:
			var k: float = min(1.0, l / 48) / l; r.mx = d.x * k; r.my = d.y * k
	if aim_id >= 0:
		r.aim = true; var d = ac - ao
		if d.length() > 12: r.ang = atan2(d.y, d.x)
		else: r.auto = true
	return r

# ---------------- 그리기 ----------------
# 도트 틀 전용(가장 가까운 점으로 그려 또렷함). HudDraw 아래에 깔림
class HudPx extends Control:
	var hud
	# 유리관 속 물약: 채움 그림을 길이만큼 자르고 끝에 물약 끝모양을 붙임
	func _liquid(p: Vector2, f: float, n: String, mod := Color.WHITE) -> void:
		if f <= 0: return
		var u: float = Hud.U; var t: Texture2D = Hud.hx("fill_" + n); var c: Texture2D = Hud.hx("cap_" + n); var h: float = t.get_height(); var cw: float = c.get_width()
		var w: float = maxf(cw, roundf(104.0 * clampf(f, 0, 1)))
		draw_texture_rect_region(t, Rect2(p, Vector2(w - cw, h) * u), Rect2(0, 0, w - cw, h), mod)
		draw_texture_rect(c, Rect2(p + Vector2(w - cw, 0) * u, Vector2(cw, h) * u), false, mod)
	func _draw() -> void:
		var game = hud.game
		var its: Array = hud.stick_items()
		if game.G == null or game.P == null or not (game.G.state in ["play", "pause", "levelup", "talk", "first"]): return
		var P = game.P; var u: float = Hud.U; var ins: Dictionary = hud.inset(); var o := Vector2(ins.l + 8, ins.t + 6)
		draw_texture_rect(Hud.hx("panel"), Rect2(o, Hud.hsz("panel")), false)
		var fn := "face_" + String(P.get("hero", "girl"))
		if not ResourceLoader.exists("res://art/hud/%s.png" % fn): fn = "face_girl"
		draw_texture_rect(Hud.hx(fn), Rect2(o + Vector2(7, 6) * u, Hud.hsz(fn)), false)
		draw_rect(Rect2(o + Vector2(4, 32) * u, Vector2(36, 13) * u), Color("#170d0a")); draw_rect(Rect2(o + Vector2(5, 33) * u, Vector2(34, 11) * u), Color("#3e2116"))      # 레벨 명판
		_liquid(o + Vector2(51, 7) * u, P.hp / maxf(1.0, float(P.maxhp)), "hp", Color(.62, 1.5, .5) if P.poisonT > 0 else Color.WHITE)
		if P.ward > 0: draw_rect(Rect2(o + Vector2(51, 7) * u, Vector2(roundf(104.0 * minf(1.0, P.ward / P.maxhp)), 2) * u), Color("#bfe2ff"))
		_liquid(o + Vector2(51, 27) * u, P.mp / maxf(1.0, float(P.maxmp)), "mp")
		draw_rect(Rect2(o + Vector2(46, 41) * u, Vector2(116, 4) * u), Color("#170d0a"))               # 경험치
		draw_rect(Rect2(o + Vector2(47, 42) * u, Vector2(roundf(114.0 * clampf(float(P.xp) / P.next, 0, 1)), 2) * u), Color("#ffd05a"))
		for it in its: var z: Vector2 = Hud.hsz(it[0]); draw_texture_rect(Hud.hx(it[0]), Rect2((it[1] - z / 2).round(), z), false, Color(1, 1, 1, it[2]))

class HudDraw extends Control:
	var hud
	var runes: Array = []
	func _ready() -> void:
		for i in 26:
			var a: Array = []
			for k in 3:
				a.append([(MapGen.hash2(i, k * 3) % 7 - 3) / 3.0, (MapGen.hash2(i, k * 3 + 1) % 7 - 3) / 3.0, (MapGen.hash2(i, k * 3 + 2) % 7 - 3) / 3.0, (MapGen.hash2(i, k * 3 + 3) % 7 - 3) / 3.0])
			runes.append(a)

	func font() -> Font: return Ui.body
	func dfont() -> Font: return Ui.display

	# 막대 채움: 어두운 바탕 + 위아래 명암 띠 + 윗쪽 광택. right=true 면 오른쪽(가운데 쪽)부터 참
	func _bar(r: Rect2, f: float, right: bool, col: Color, bgc: Color) -> void:
		draw_rect(r, Color(bgc, .85))
		if f <= 0: return
		var w: float = r.size.x * f
		var x0: float = r.end.x - w if right else r.position.x
		var h: float = r.size.y
		draw_rect(Rect2(x0, r.position.y, w, h), col.darkened(.25))
		draw_rect(Rect2(x0, r.position.y, w, h * .6), col)
		draw_rect(Rect2(x0, r.position.y + h * .12, w, h * .22), col.lightened(.35))
		draw_rect(Rect2(x0, r.end.y - h * .2, w, h * .2), col.darkened(.5))

	# 화면 위 글자 받침: 어두운 반투명 명판 + 얇은 금테 + 제목 글꼴
	var info_bottom := 40.0
	# 폭 maxw 안에 맞춰 그리기: 넘치면 " · " 자리에서 두 줄로, 그래도 넘치면 글자 조금 작게. 명판 아래 끝 y 를 돌려줌
	func _plate_fit(c: Vector2, t: String, sz: int, maxw: float) -> float:
		var f: Font = dfont()
		var lines: Array = [t]
		if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 28 > maxw:
			var parts: PackedStringArray = t.split(" · ")
			if parts.size() >= 2:
				var best := 1; var bd := 1e9
				for k in range(1, parts.size()):
					var a: String = " · ".join(parts.slice(0, k)); var b: String = " · ".join(parts.slice(k))
					var d: float = absf(f.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x - f.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x)
					if d < bd: bd = d; best = k
				lines = [" · ".join(parts.slice(0, best)), " · ".join(parts.slice(best))]
		var w := 0.0
		while sz > 10:
			w = 0.0
			for l in lines: w = maxf(w, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x)
			if w + 28 <= maxw: break
			sz -= 1
		var lh: float = sz + 5
		var r := Rect2(c.x - w / 2 - 14, c.y - sz - 3, w + 28, lh * lines.size() + 6)
		var b := StyleBoxFlat.new(); b.bg_color = Color(.07, .04, .08, .72); b.set_corner_radius_all(int(minf(r.size.y, 26.0) / 2)); b.border_color = Color(.79, .6, .28, .55); b.set_border_width_all(1)
		var gg: float = minf(1.0, hud.goal_glow) * (.65 + .35 * sin(Time.get_ticks_msec() / 130.0)) if hud.goal_glow > 0 else 0.0      # 새 목표: 목표 글이 잠깐 빛남
		if gg > 0: b.border_color = b.border_color.lerp(Color("#ffe08a"), gg); b.set_border_width_all(2); b.shadow_color = Color(1, .8, .35, .55 * gg); b.shadow_size = 9
		draw_style_box(b, r)
		for k in lines.size(): text(Vector2(c.x, c.y + k * lh), lines[k], sz, Color("#f3e6c8").lerp(Color("#ffe9a0"), gg), HORIZONTAL_ALIGNMENT_CENTER, f, 3, Color("#1a0c10"))
		return r.end.y
	func _plate(c: Vector2, t: String, sz: int) -> void:
		var f: Font = dfont(); var w: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var r := Rect2(c.x - w / 2 - 14, c.y - sz - 3, w + 28, sz + 11)
		var b := StyleBoxFlat.new(); b.bg_color = Color(.07, .04, .08, .72); b.set_corner_radius_all(int(r.size.y / 2)); b.border_color = Color(.79, .6, .28, .55); b.set_border_width_all(1)
		draw_style_box(b, r)
		text(c, t, sz, Color("#f3e6c8"), HORIZONTAL_ALIGNMENT_CENTER, f, 3, Color("#1a0c10"))
	# 세상 안 이름표(계단·문·포탈·떨어진 물건): HUD 맨 윗줄과 겹치지 않게 아래로 밀고 명판을 깐다
	func _wlabel(p: Vector2, t: String, col: Color, edge := Color(.79, .6, .28, .55)) -> void:
		if p.x < -1000: return
		var sz := 12; var f: Font = dfont(); var w: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var top: float = info_bottom + 6.0
		p.y = maxf(p.y, top + sz + 4)
		var r := Rect2(p.x - w / 2 - 9, p.y - sz - 3, w + 18, sz + 9)
		if r.intersects(Rect2(0, 0, 176, 66)) or r.end.x > hud.pause_b.position.x - 4 and r.position.y < hud.mini.position.y + hud.mini.size.y + 16: return      # 얼굴판·작은 지도 뒤에 반쯤 가려진 이름표는 안 그림
		var b := StyleBoxFlat.new(); b.bg_color = Color(.05, .03, .07, .7); b.set_corner_radius_all(4); b.border_color = edge; b.set_border_width_all(1)
		draw_style_box(b, r)
		text(p, t, sz, col, HORIZONTAL_ALIGNMENT_CENTER, f, 3, Color("#120810"))
	func text(p: Vector2, t: String, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, f: Font = null, ol := 3, olc := Color(0, 0, 0, .85)) -> void:
		var fo = f if f else font()
		var w = fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var x = p.x - (w / 2 if align == HORIZONTAL_ALIGNMENT_CENTER else (w if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
		if ol > 0: draw_string_outline(fo, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ol, olc)
		draw_string(fo, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

	# 물약병 채움: 원 안 수면 아래만 액체 그림(150×150, 수면≈y72)
	func _orb(c: Vector2, r: float, f: float, tex: Texture2D, mod: Color) -> void:
		if f <= .005 or tex == null: return
		var ly: float = c.y + r - 2.0 * r * f
		ly += sin(Time.get_ticks_msec() / 420.0) * r * .03 * (1.0 if f < .98 else 0.0)
		var pts := PackedVector2Array(); var uvs := PackedVector2Array()
		var a0: float = asin(clamp((ly - c.y) / r, -1.0, 1.0))
		var n := 28
		for i in n + 1:
			var a: float = lerp(a0, PI - a0, float(i) / n)
			var p := c + Vector2(cos(a), sin(a)) * r
			pts.append(p)
			uvs.append(Vector2((p.x - (c.x - r)) / (2 * r), .47 + (p.y - ly) / max(1.0, c.y + r - ly) * .53))
		# 수면이 원보다 위면(가득) 원 전체
		if f >= .999:
			pts.clear(); uvs.clear()
			for i in n * 2:
				var a2: float = TAU * i / (n * 2); var p2 := c + Vector2(cos(a2), sin(a2)) * r
				pts.append(p2); uvs.append(Vector2((p2.x - (c.x - r)) / (2 * r), .47 + (p2.y - (c.y - r)) / (2 * r) * .53))
		var cols := PackedColorArray(); cols.resize(pts.size()); cols.fill(mod)
		draw_polygon(pts, cols, uvs, tex)

	func _disc_tex(c: Vector2, r: float, tex: Texture2D, reg: Rect2) -> void:
		if tex == null: return
		var pts := PackedVector2Array(); var uvs := PackedVector2Array()
		for i in 40:
			var a: float = TAU * i / 40.0; var d := Vector2(cos(a), sin(a))
			pts.append(c + d * r); uvs.append(reg.position + (d * .5 + Vector2(.5, .5)) * reg.size)
		var cols := PackedColorArray(); cols.resize(40); cols.fill(Color.WHITE)
		draw_polygon(pts, cols, uvs, tex)

	func pill(x: float, y: float, w: float, h: float, v: float, mx: float, c1: Color, c2: Color, right: bool) -> void:
		var bg = StyleBoxFlat.new(); bg.bg_color = Color(0, 0, 0, .65); bg.set_corner_radius_all(int((h + 4) / 2)); bg.border_color = Color(.82, .78, .9, .55); bg.set_border_width_all(1)
		draw_style_box(bg, Rect2(x - 2, y - 2, w + 4, h + 4))
		var f: float = clamp(v / max(mx, 1.0), 0, 1); var fw = w * f
		if fw <= .5: return
		var fx = x if right else x + w - fw
		var sb = StyleBoxFlat.new(); sb.bg_color = c1.lerp(c2, .45); sb.set_corner_radius_all(int(h / 2))
		draw_style_box(sb, Rect2(fx, y, fw, h))
		var hi = StyleBoxFlat.new(); hi.bg_color = Color(1, 1, 1, .28); hi.set_corner_radius_all(int(h * .2))
		draw_style_box(hi, Rect2(fx + 1, y, max(fw - 2, 0), h * .4))

	func wp(x: float, y: float, up := 0.0) -> Vector2:
		var c: Camera3D = hud.cam
		var v = Vector3(x / 32.0, up * World.STAND / 32.0, y / 32.0)
		if c.is_position_behind(v): return Vector2(-9999, -9999)
		return c.unproject_position(v)

	func _draw() -> void:
		var game: Game = hud.game
		if game.G == null or game.P == null: return
		var G = game.G; var P = game.P
		var vs = get_viewport_rect().size; var ins: Dictionary = hud.inset()
		var showing: bool = G.state in ["play", "pause", "levelup", "talk", "first"]
		if not showing: return
		_world_labels(game, G, P)
		var Tp: float = 8 + ins.t; var cx = vs.x / 2; var bw: float = min(272.0, vs.x * .33)
		var poison: bool = P.poisonT > 0
		# 왼쪽 위: 얼굴·레벨 칸 + 생명(위)·마나(아래) 막대. 틀과 채움은 HudPx, 글자는 여기
		var u: float = Hud.U; var fx0: float = ins.l + 8; var fy: float = Tp - 2; var FW: float = Hud.hsz("panel").x
		var nf: Font = Ui.num if Ui.num else dfont()
		text(Vector2(fx0 + 103 * u, fy + 12.5 * u + 4.5), "%d / %d" % [ceili(P.hp), ceili(P.maxhp)], 11, Color("#fff3e0"), HORIZONTAL_ALIGNMENT_CENTER, nf, 4, Color("#2a0608"))
		text(Vector2(fx0 + 103 * u, fy + 32 * u + 4.5), "%d / %d" % [floori(P.mp), floori(P.maxmp)], 11, Color("#eef6ff"), HORIZONTAL_ALIGNMENT_CENTER, nf, 4, Color("#06122a"))
		text(Vector2(fx0 + 22 * u, fy + 42.5 * u), "Lv %d" % P.lv, 11, Color("#ffe6a8"), HORIZONTAL_ALIGNMENT_CENTER, dfont(), 4, Color("#1a0c10"))
		if G.goldPulse > 0: G.goldPulse -= 1.0 / 60
		var gp: float = max(0.0, G.goldPulse)
		var wh: String = ("토끼 동산" if G.floor == D.COW else ("옥상" if G.floor == D.ROOF else "%d층" % G.floor)) if G.floor else "마을"
		if int(G.get("tier", 0)) > 0: wh = "%s %s" % [game.tier_name(), wh]
		if game.P.get("mode", "tower") == "rpg" and G.floor > 0:
			var ch: Dictionary = D.story_ch(G.floor)
			wh = "%s · %s · %s" % [ch.id, D.story_area(G.floor).get("name", "%d층" % G.floor), game.lesson_text() if game.lesson_on() else "붙잡힌 토비를 구하자" if G.floor == 1 and game._lesson_marker() != null else (game.mis_text() if game.mis_text() != "" else ch.goal)]
		if G.get("grave") != null:
			var gv: Dictionary = G.grave
			wh = "%s · 웨이브 %d · 처치 %d · 금화 %d" % [game.GRAVE_MAPS[gv.map].name, gv.wave, G.kills, G.gold]
		if G.floor == 0 and game.tut_goal() != "": wh = "1-1 늦잠 · " + game.tut_goal()
		var info = "%s%s" % [wh, " · 샌드박스" if G.sb != null else ""]      # 주 마법·금화는 빼서 짧게
		if G.get("grave") != null: info = wh
		if hud.main.show_fps: text(Vector2(ins.l + 100, Tp + 12), "%d FPS" % Engine.get_frames_per_second(), 11, Color(1, 1, 1, .7), HORIZONTAL_ALIGNMENT_LEFT)
		var hasb: bool = G.enemies.any(func(e): return e.isBoss and not e.dead and (e.aggro or not (e.has("herd") or e.get("cowq", false))))
		# 왼쪽 생명·마나 틀과 오른쪽 설정 버튼 사이에 맞추고, 넘치면 두 줄
		var il: float = fx0 + FW + 10; var ir: float = hud.pause_b.position.x - 10 if hud.pause_b.visible else vs.x - ins.r - 10
		info_bottom = _plate_fit(Vector2((il + ir) / 2.0, Tp + 12), info, 13, ir - il)
		if false: text(Vector2(cx, Tp + 12), info, 11 + int(round(gp * 5)), Color("#fff3c4") if gp > 0 else Color("#e8dcc6"))
		# 미니맵 표시
		var mm: TextureRect = hud.mini
		if mm.visible:
			draw_rect(Rect2(mm.position, mm.size), Color(.62, .50, .35, .96))
			var st = game.mg.stairs; marks = []
			if st != null and st.found: marks.append([hud.mini_pos(st.x, st.y), Color("#ffd76a")])
			if G.portal != null: marks.append([hud.mini_pos(G.portal.x, G.portal.y), Color("#7fb2ff")])
			hud.mini_top.queue_redraw()
		# 보스 체력
		var bosses: Array = G.enemies.filter(func(e): return e.isBoss and (e.aggro or not (e.has("herd") or e.get("cowq", false))))
		if bosses.size():
			var tot = 0.0; var sh = 0.0; var shm = 0.0
			for e in bosses:
				tot += max(0.0, e.hp); sh += e.shield; shm += e.shieldMax
			# 내 생명·마나 막대 바로 아래 길게(양쪽 막대 끝에서 끝까지), 퍼센트 표시
			var bL: float = cx - 170.0; var bR: float = cx + 170.0
			var br := Rect2(bL, info_bottom + 22, bR - bL, 12)     # 맨 윗줄(한 줄이든 두 줄이든) 바로 아래
			var f: float = clamp(tot / max(1.0, G.bossMax), 0, 1)
			draw_rect(br.grow(1.5), Color("#c9a24a"))
			draw_rect(br.grow(.5), Color("#1a0a0c"))
			_bar(br, f, false, Color("#c0283a"), Color("#2a0a10"))
			if shm > 0: draw_rect(Rect2(br.position.x, br.end.y - 2, br.size.x * sh / shm, 2), Color("#c9a3ff"))
			text(Vector2(br.position.x + br.size.x / 2, br.position.y - 4), bosses[0].name, 13, Color("#ffe0c8"), HORIZONTAL_ALIGNMENT_CENTER, dfont(), 4, Color("#1a0608"))
			text(Vector2(br.end.x - 6, br.position.y + 10), ("100%" if f >= 1.0 else "%.1f%%" % (ceil(f * 1000) / 10.0)), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, dfont(), 3, Color(0, 0, 0, 1))
		# 계단 방향
		var st2 = game.mg.stairs
		if st2 != null and st2.found and G.floor > 0:
			var s = wp(st2.x, st2.y)
			if s.x < 0 or s.y < 0 or s.x > vs.x or s.y > vs.y:
				var a = atan2(s.y - vs.y / 2, s.x - vs.x / 2); var m = 40.0
				var px: float = clamp(vs.x / 2 + cos(a) * vs.x, m + ins.l, vs.x - m - ins.r); var py: float = clamp(vs.y / 2 + sin(a) * vs.y, m + ins.t + 40, vs.y - m - ins.b)
				draw_set_transform(Vector2(px, py), a)
				draw_circle(Vector2(), 14, Color(.89, .69, .29, .25))
				draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(-6, -8), Vector2(-2, 0), Vector2(-6, 8)]), Color("#ffd76a"))
				draw_set_transform(Vector2(), 0)
		# 튜토리얼: 가야 할 곳 위에 통통 튀는 금빛 화살표
		var mk = game.tut_marker()
		if mk != null and G.state == "play":
			var sp: Vector2 = wp(mk.x, mk.y, 96 if G.floor == 0 else 58)
			if sp.x > -1000:
				var bob: float = sin(G.time * 5.0) * 6.0
				var tp := sp + Vector2(0, bob - 8)
				draw_colored_polygon(PackedVector2Array([tp + Vector2(-17, -22), tp + Vector2(17, -22), tp + Vector2(0, 2)]), Color("#2a1406"))
				draw_colored_polygon(PackedVector2Array([tp + Vector2(-12, -19), tp + Vector2(12, -19), tp + Vector2(0, -3)]), Color("#ffd76a"))
		# 배너
		if G.banner.t > 0:
			var a: float = min(1.0, G.banner.t); var by: float = max(vs.y * .24, info_bottom + 78.0) if hasb else vs.y * .24
			var tw: float = dfont().get_string_size(G.banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			draw_texture_rect(Hud.tx("ui_hud_banner"), Rect2(vs.x / 2 - 250, by - 38, 500, 57), false, Color(1, 1, 1, a))
			var bfs: int = clampi(int(28.0 * 296.0 / maxf(tw, 1.0)), 15, 28)      # 띠 안쪽 폭에 맞춰 글자를 줄임
			text(Vector2(vs.x / 2, by - (28 - bfs) * .36), G.banner.text, bfs, Color(1, .87, .6, a), HORIZONTAL_ALIGNMENT_CENTER, dfont(), 4, Color(.12, .06, .016, .9 * a))
		# 스틱
		if not hud.pad_on and hud.touch_ui and G.state == "play":
			var L0: Vector2 = hud.pad_pos(0); var R0: Vector2 = hud.pad_pos(1)
			# 손가락을 대면 마법진이 손가락 자리로 와서 반투명 조이스틱이 되고, 떼면 제자리로
			if hud.move_id >= 0:
				stick(hud.mo, "ui_hud_stick_base", PA); tknob(hud.mo, hud.mc, "ui_hud_stick_knob")
			else: stick(L0, "ui_hud_stick_base", PA); tknob(L0, L0, "ui_hud_stick_knob", PA)
			if hud.aim_id >= 0:
				stick(hud.ao, "ui_hud_aim_base", PA); aim_icon(hud.ao, hud.ac, P)
			else:
				stick(R0, "ui_hud_aim_base", PA); aim_icon(R0, R0, P)
			if false:
				var ip := ("res://ui/fus_%s.png" % str(P.active).replace("+", "_") if str(P.active).contains("+") else "res://ui/el_%s.png" % P.active)      # 가만히 있을 때: 지금 쏘는 마법 그림
				if ip != aim_path: aim_path = ip; aim_tex = load(ip) if ResourceLoader.exists(ip) else null      # 붙잡아 두지 않으면 흰 네모로 나옴
				if aim_tex != null: draw_texture_rect(aim_tex, Rect2(R0 - Vector2(25, 25), Vector2(50, 50)), false, Color(1, 1, 1, .92))
				else: tknob(R0, R0, "ui_hud_aim_knob", .55)

	var marks: Array = []
	var aim_path := ""
	var aim_tex: Texture2D
	const PA := .62      # 양쪽 스틱 투명도(가만히 있을 때나 움직일 때나 똑같이)
	# 오른쪽 스틱 손잡이 = 지금 쏘는 마법(동그란 그림). 왼쪽 손잡이와 같은 방식으로 움직임
	func aim_icon(o: Vector2, c: Vector2, P) -> void:
		var ip := ("res://ui/fus_%s.png" % str(P.active).replace("+", "_") if str(P.active).contains("+") else "res://ui/el_%s.png" % P.active)
		if ip != aim_path: aim_path = ip; aim_tex = load(ip) if ResourceLoader.exists(ip) else null      # 붙잡아 두지 않으면 흰 네모로 나옴
		if aim_tex == null: tknob(o, c, "ui_hud_aim_knob", PA); return
		var d := c - o; var l := d.length(); var kk: float = Hud.STICKR * .7 / l if l > Hud.STICKR * .7 else 1.0
		var r: float = 23.0
		draw_texture_rect(aim_tex, Rect2(o + d * kk - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, .92))
	func stick(c: Vector2, n: String, a: float) -> void:
		pass      # 도트 틀은 HudPx 가 그림

	func tknob(o: Vector2, c: Vector2, n: String, al := .9) -> void:
		var d = c - o; var l = d.length(); var kk: float = Hud.STICKR * .7 / l if l > Hud.STICKR * .7 else 1.0
		pass

	func knob(o: Vector2, c: Vector2, col: Color) -> void:
		var d = c - o; var l = d.length(); var k: float = Hud.STICKR * .7 / l if l > Hud.STICKR * .7 else 1.0
		var p = o + d * k
		draw_circle(p, 30, Color(col, .12)); draw_circle(p, 22, Color(col, .15)); draw_circle(p, 15, Color(.78, .88, 1, .35))

	func rune_ring(c: Vector2, r: float, kind: int, active: bool, t: float, mul := 1.0) -> void:
		var a = (.95 if active else .6) * mul; var col = Color(.59, .78, 1, a)
		draw_circle(c, r * 1.3, Color(.29, .48, .8, (.1 if active else .05) * mul))
		draw_circle(c, r, Color(.03, .05, .1, .35 * mul))
		draw_arc(c, r, 0, TAU, 64, col, 1.6, true); draw_arc(c, r * .74, 0, TAU, 64, col, 1.0, true)
		var n = runes.size()
		for i in n:
			var ang = float(i) / n * TAU + t * .05 * (-1 if kind else 1); var rr = r * .87; var s = r * .075
			var tf = Transform2D(ang + PI / 2, c + Vector2(cos(ang), sin(ang)) * rr)
			for seg in runes[i]:
				draw_line(tf * Vector2(seg[0] * s, seg[1] * s * 1.4), tf * Vector2(seg[2] * s, seg[3] * s * 1.4), col, 1.3, true)
		var lc = Color(.75, .84, 1, a * .8)
		if active: return
		if kind == 0:
			var q = r * .42
			draw_polyline(PackedVector2Array([c + Vector2(0, -q), c + Vector2(q * .87, q * .5), c + Vector2(-q * .87, q * .5), c + Vector2(0, -q)]), lc, 2, true)
		else:
			var q = r * .4
			draw_line(c + Vector2(-q, -q), c + Vector2(q, q), lc, 2, true); draw_line(c + Vector2(q, -q), c + Vector2(-q, q), lc, 2, true)
			draw_arc(c, q * .35, 0, TAU, 20, lc, 2, true)

	func _world_labels(game: Game, G, P) -> void:
		var mg = game.mg
		for n in G.npcs:
			var near: bool = Game.hyp(P.x - n.x, P.y - n.y) < 54
			text(wp(n.x, n.y + 13, 49), n.name, 12, Color("#ffd76a") if near else Color("#f3e8d0"), HORIZONTAL_ALIGNMENT_CENTER, dfont(), 4, Color("#1a0c10"))
			if G.floor > 0 or (game.story() and game.lesson() < 2 and int(P.get("tut", 99)) >= 2): continue      # 수업 중·습격 전 아침에는 표시 없음
			if game.story() and int(P.get("tut", 99)) >= 2:      # 스토리: 금빛 ! 새 부탁 · 초록 ? 보고할 부탁 · 작은 점은 새 이야기
				var q: Dictionary = game.q_of(n.name)
				var qp = wp(n.x, n.y + 13, 63 + sin(G.time * 4) * 2) + Vector2(0, -4)
				if not q.is_empty() and game.q_ready(q):
					draw_circle(qp, 9.5, Color("#2c5a1c")); draw_circle(qp, 8.0, Color("#a8e07a")); text(qp + Vector2(0, 5), "?", 13, Color("#16300c"), HORIZONTAL_ALIGNMENT_CENTER, null, 0)
				elif not q.is_empty() and game.q_state(q.id) == 0:
					draw_circle(qp, 9.5, Color("#6a4410")); draw_circle(qp, 8.0, Color("#ffd76a")); text(qp + Vector2(0, 5), "!", 13, Color("#1b1206"), HORIZONTAL_ALIGNMENT_CENTER, null, 0)
				elif not n.get("sleep", false) and not n.id in ["shop", "smith"] and not G.talkSeen.has(game.talk_key(n)):
					for i in 3: draw_circle(qp + Vector2(-5 + i * 5, 0), 1.9, Color("#fff3d8"))
			elif not G.talkSeen.has(n.id):
				var p = wp(n.x, n.y + 13, 63 + sin(G.time * 4) * 2)
				draw_circle(p + Vector2(0, -4), 7.5, Color("#ffd76a")); text(p, "!", 11, Color("#1b1206"), HORIZONTAL_ALIGNMENT_CENTER, null, 0)
		if mg.gate != null:
			var gtx := "탑 입구 · %d층부터" % G.resume
			if P.mode == "rpg": gtx = "동쪽 들판으로"
			elif P.mode == "grave": gtx = "묘지로 · 루멘 교수에게 마법을 빌리자"
			_wlabel(wp(mg.gate.x, mg.gate.y, 132 if mg.town.get("gdir", "n") == "n" else 60), gtx, Color("#ffd98a"))
		if G.portal != null: _wlabel(wp(G.portal.x, G.portal.y + 22, 52), ("포탈 · %d층으로 돌아가기" % G.portal.resume) if G.portal.get("back", false) else ("포탈 · 마을로" if G.portal.get("way", false) else ("포탈 · 마을로" if G.portal.get("tp", false) else "마을로")), Color("#cfe6ff"))
		if mg.door != null and G.floor > 0 and mg.is_seen(mg.door.x, mg.door.y + 8):
			_wlabel(wp(mg.door.x, mg.door.y, 70), "탑 안으로" if mg.terrace else "바깥 테라스", Color("#cfe6ff") if not mg.terrace else Color("#ffe0b0"))
		if mg.stairs != null and G.floor > 0 and String(mg.stairs.get("to", "")) != "" and mg.is_seen(mg.stairs.x, mg.stairs.y):
			var ttx: String = ("%s →" if mg.stairs.get("road", false) else "%s 입구") % String(mg.stairs.to)
			_wlabel(wp(mg.stairs.x, mg.stairs.y, 110 if mg.stairs.has("ent") else 70), ttx, Color("#ffe0a0"))
		if mg.get("down") != null and G.floor > 0 and mg.is_seen(mg.down.x, mg.down.y + 8) and not G.enemies.any(func(e): return e.isBoss and not e.dead):
			_wlabel(wp(mg.down.x, mg.down.y, 64), ("← %s" % ("마을" if G.floor == 1 else String(D.story_area(G.floor - 1).get("name", "이전 지역")))) if P.mode == "rpg" else ("마을로 내려가기" if G.floor == 1 else "%d층으로 내려가기" % (G.floor - 1)), Color("#cfe0ff"))
		if G.nearItem != null:
			var d = G.nearItem
			var p = wp(d.x, d.y, 30)
			var t: String = Ui.iname(d.it)
			_wlabel(p, t, Color(D.RAR[d.it.rar].color), Color(D.RAR[d.it.rar].color, .7))
		for e in G.enemies:
			if e.dead or not mg.is_seen(e.x, e.y): continue
			var top = Game.enemy_h(e) * 1.05
			if e.fearT > 0: text(wp(e.x, e.y, top + 4), "!", 12, Color("#fff2c2"))
			var alpha = 1.0
			if e.d.has("hidden"):
				var dp = Game.hyp(P.x - e.x, P.y - e.y); alpha = 1.0 if dp < 110 else (.35 if dp < 170 else .06)
			if e.get("elite", false) and alpha > .5:
				text(wp(e.x, e.y, top + 18), e.name, 12, Color("#ffd76a"), HORIZONTAL_ALIGNMENT_CENTER, dfont(), 3, Color(.04, .016, .03, .9))
			if not e.isBoss and (e.hp < e.max or e.get("elite", false)) and alpha > .5:
				var p = wp(e.x, e.y, top + 6); var w: float = e.r * 2
				draw_rect(Rect2(p.x - w / 2, p.y, w, 3), Color(0, 0, 0, .65)); draw_rect(Rect2(p.x - w / 2, p.y, w * max(0.0, e.hp / e.max), 3), Color("#e0444f"))
		for t in G.texts:
			var age: float = .7 - t.life; var sc = 1 + (.12 - age) * 4 if age < .12 else 1.0
			var a: float = min(1.0, t.life * 2.5)
			text(wp(t.x, t.y), t.t, int(round(13 * sc)), Color(Color(t.color), a), HORIZONTAL_ALIGNMENT_CENTER, Ui.bold, 3, Color(.04, .016, .03, .9 * a))
