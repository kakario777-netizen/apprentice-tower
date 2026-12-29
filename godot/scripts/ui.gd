# 메뉴 화면들 — 웹의 .ov 오버레이(타이틀·난이도·첫 마법·레벨업·일시정지·샌드박스·가방·대화·끝)
class_name Ui
extends CanvasLayer

static var body: Font
static var display: Font
static var bold: Font
static var num: Font          # 숫자·수치: 갈무리11(도트)
static var theme: Theme

const INK := Color("#efe4cf")
const MUTED := Color("#a395b3")
const GOLD := Color("#e3b04b")
const PANEL := Color("#161220")
const LINE := Color("#33293f")

static func init_fonts() -> void:
	if body != null: return
	# 글꼴 3종: 제목 메이플스토리 Bold · 본문 넥슨 Lv.2 고딕 Medium(넥슨 무료 글꼴) · 숫자 갈무리11(OFL)
	body = load("res://font_v2/NEXON_Lv2_Gothic_Medium.ttf")
	display = load("res://font_v2/Maplestory_OTF_Bold.otf")
	num = load("res://font_v2/Galmuri11.ttf")
	# 개발용 글꼴 비교: FONTSET="제목|본문|숫자" (res:// 경로)
	var fs_env := OS.get_environment("FONTSET")
	if fs_env != "":
		var ps := fs_env.split("|")
		var fl := func(path: String) -> Font:
			var f: Font = load(path)
			if path.contains("Hahmlet"):
				var fv := FontVariation.new(); fv.base_font = f; fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}; return fv
			return f
		display = fl.call(ps[0]); body = fl.call(ps[1]); num = fl.call(ps[2])
	num = display        # 숫자도 그림풍 제목 글꼴로(도트 글꼴은 손그림 틀과 안 어울림)
	var bv := FontVariation.new(); bv.base_font = body; bv.variation_embolden = .55; bold = bv
	theme = Theme.new()
	theme.default_font = body; theme.default_font_size = 15
	theme.set_color("font_color", "Label", INK)
	# 버튼은 가죽 명판 위 양피지색 글씨
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: theme.set_color(st, "Button", Color("#f6e7c4"))
	theme.set_color("font_disabled_color", "Button", Color(.62, .56, .52, .85))
	theme.set_color("font_outline_color", "Button", Color("#1a0c10")); theme.set_constant("outline_size", "Button", 3)
	theme.set_font("font", "Button", display)
	theme.set_font_size("font_size", "Button", 15)
	theme.set_stylebox("normal", "Button", btn_box(false))
	theme.set_stylebox("hover", "Button", btn_box(false, .06))
	theme.set_stylebox("pressed", "Button", btn_box(false, -.08))
	theme.set_stylebox("disabled", "Button", btn_box(false, -.3))
	theme.set_stylebox("focus", "Button", focus_sb())
	theme.set_stylebox("panel", "PanelContainer", panel_box(Vector4(16, 14, 16, 14)))
	var le_n := inset_box(Vector4(12, 6, 12, 6)); var le_f := inset_box(Vector4(12, 6, 12, 6), Color(1.08, 1.02, .9))
	theme.set_stylebox("normal", "LineEdit", le_n); theme.set_stylebox("focus", "LineEdit", le_f); theme.set_stylebox("read_only", "LineEdit", le_n)
	theme.set_color("font_color", "LineEdit", P_INK); theme.set_color("caret_color", "LineEdit", P_HEAD)
	theme.set_color("selection_color", "LineEdit", Color(.85, .6, .25, .4)); theme.set_color("font_placeholder_color", "LineEdit", P_MUTED)
	var vs = StyleBoxFlat.new(); vs.bg_color = Color(1, 1, 1, .12); vs.set_corner_radius_all(3)
	theme.set_stylebox("grabber", "VScrollBar", vs); theme.set_stylebox("grabber_highlight", "VScrollBar", vs)
	theme.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())

static func sb(bg: Color, rad := 6, border := Color(0, 0, 0, 0), bw := 0, pad := Vector4(0, 0, 0, 0)) -> StyleBoxFlat:
	var s = StyleBoxFlat.new(); s.bg_color = bg; s.set_corner_radius_all(rad)
	if bw > 0:
		s.border_color = border; s.set_border_width_all(bw)
	s.content_margin_left = pad.x; s.content_margin_top = pad.y; s.content_margin_right = pad.z; s.content_margin_bottom = pad.w
	return s

static func btn_sb(ghost: bool, light := 0.0) -> StyleBoxFlat:
	var s: StyleBoxFlat
	if ghost:
		s = sb(Color(.12, .09, .16, .9).lightened(max(light, 0)).darkened(max(-light, 0)), 6, Color("#6a5640"), 1, Vector4(22, 11, 22, 11))
	else:
		s = sb(Color("#e8b552").lightened(max(light, 0)).darkened(max(-light, 0)), 6, Color("#4a2e0c"), 0, Vector4(22, 11, 22, 11))
		s.border_width_bottom = 2; s.border_color = Color("#4a2e0c")
		s.shadow_color = Color(0, 0, 0, .4); s.shadow_size = 4; s.shadow_offset = Vector2(0, 2)
	return s

# 그림 틀(9분할)을 축소해서 그리는 스타일: 고해상도 그림을 선명하게, 테두리는 얇게
class FrameBox extends StyleBox:
	var tex: StyleBoxTexture
	var k := .34
	var minl := 0.0          # 왼쪽 밀랍 봉인 자리만큼은 글자가 안 들어가게
	func setup(t: StyleBoxTexture, k_: float, pad: Vector4, minl_ := 0.0) -> FrameBox:
		tex = t; k = k_; minl = minl_
		content_margin_left = max(pad.x, minl); content_margin_top = pad.y; content_margin_right = pad.z; content_margin_bottom = pad.w
		return self
	func with_pad(pad: Vector4) -> FrameBox:
		var f := FrameBox.new().setup(tex, k, pad, minl)
		if has_meta("paper"): f.set_meta("paper", true)
		return f
	func _draw(ci: RID, rect: Rect2) -> void:
		RenderingServer.canvas_item_add_set_transform(ci, Transform2D(0.0, Vector2(k, k), 0.0, rect.position))
		tex.draw(ci, Rect2(Vector2.ZERO, rect.size / k))
		RenderingServer.canvas_item_add_set_transform(ci, Transform2D())

static var _tex_cache := {}
static func _ninetex(name: String, m: float) -> StyleBoxTexture:
	if _tex_cache.has(name): return _tex_cache[name]
	var t := StyleBoxTexture.new(); t.texture = load("res://art/ui/menu/%s.png" % name)
	t.texture_margin_left = m; t.texture_margin_right = m; t.texture_margin_top = m; t.texture_margin_bottom = m
	_tex_cache[name] = t
	return t
# 새 마법서 그림(art/ui/v2): 변마다 다른 여백, 색 덧칠(밝게·어둡게)
static func _v2tex(name: String, l: float, t_: float, r: float, b: float, mod := Color.WHITE, reg := Rect2()) -> StyleBoxTexture:
	var key := "%s|%s|%s" % [name, mod.to_html(), reg]
	if _tex_cache.has(key): return _tex_cache[key]
	var t := StyleBoxTexture.new(); t.texture = v2tex(name)
	if reg.size.x > 0: t.region_rect = reg
	t.texture_margin_left = l; t.texture_margin_top = t_; t.texture_margin_right = r; t.texture_margin_bottom = b
	t.modulate_color = mod
	_tex_cache[key] = t
	return t
static func v2tex(name: String) -> Texture2D:
	var skin := OS.get_environment("UISKIN")      # 개발용 창 색 비교
	if skin != "" and ResourceLoader.exists("res://art/ui/v2_%s/%s.png" % [skin, name]): return load("res://art/ui/v2_%s/%s.png" % [skin, name])
	for ext in ["png", "jpg"]:
		var p := "res://art/ui/v2/%s.%s" % [name, ext]
		if ResourceLoader.exists(p): return load(p)
	return null
# 창: 가죽(기본) · 양피지(설명·대화)
static func panel_box(pad := Vector4(18, 16, 18, 16)) -> FrameBox:
	var f := FrameBox.new().setup(_v2tex("panel_parchment", 80, 80, 80, 80), .26, pad); f.set_meta("paper", true); return f
# 창 안의 작은 칸: 어두운 가죽 + 가는 금테(9분할 16)
static func inset_box(pad := Vector4(12, 8, 12, 8), tint := Color.WHITE) -> StyleBoxTexture:
	var t: StyleBoxTexture = _v2tex("inset_paper", 16, 16, 16, 16, tint).duplicate(); t.set_meta("paper", true)
	t.content_margin_left = pad.x; t.content_margin_top = pad.y; t.content_margin_right = pad.z; t.content_margin_bottom = pad.w
	return t
static func parch_box(pad := Vector4(22, 18, 22, 18)) -> FrameBox:
	var f := FrameBox.new().setup(_v2tex("panel_parchment", 80, 80, 80, 80), .26, pad); f.set_meta("paper", true); return f
# 버튼: 금빛(기본) · 어두운(ghost) · 밝게(light>0) · 눌림(light<0) · 꺼짐(light<=-.3)
static func btn_box(ghost: bool, light := 0.0, pad := Vector4(22, 10, 22, 12), seal := false) -> FrameBox:
	# 놋쇠 명판 버튼(왼쪽 밀랍 봉인): 보조(ghost)는 조금 어둡게
	var n := "btn_plate"; var mod := Color(.78, .74, .82) if ghost else Color.WHITE
	if light <= -.3: n = "btn_plate_off"; mod = Color.WHITE
	elif light < 0: n = "btn_plate_down"
	elif light > 0: mod = mod.lightened(.12)
	if seal: return FrameBox.new().setup(_v2tex(n, 124, 40, 64, 40, mod), .25, pad + Vector4(8, 0, 4, 0), 46.0)
	var bn := "bk_btn"
	if light <= -.3: bn = "bk_btn_off"
	elif light < 0: bn = "bk_btn_down"
	elif light >= .3: bn = "bk_btn_on"
	return FrameBox.new().setup(_v2tex(bn, 36, 26, 36, 26, mod if light < .3 else Color.WHITE), .34, Vector4(max(pad.x, 16.0), pad.y, max(pad.z, 16.0), pad.y), 14.0)

static func focus_sb() -> StyleBoxFlat:
	# 고른 버튼: 은은한 금빛 테두리 + 바깥 번짐(흰 네모 대신)
	var s = StyleBoxFlat.new(); s.draw_center = false; s.set_border_width_all(2); s.border_color = Color(1.0, .84, .45, .9); s.set_corner_radius_all(10)
	s.shadow_color = Color(1.0, .78, .35, .35); s.shadow_size = 6
	s.expand_margin_left = 2; s.expand_margin_right = 2; s.expand_margin_top = 2; s.expand_margin_bottom = 2
	return s

static func icon_path(spec: Dictionary, plain := false) -> String:
	var p = "_p" if plain else ""
	match spec.t:
		"el": return "res://ui/el_%s%s.png" % [spec.el, p]
		"fusion": return "res://ui/fus_%s_%s%s.png" % [spec.a, spec.b, p]
		"sub": return "res://ui/sub_%s%s.png" % [spec.id, p]
		"sec": return "res://ui/sec_%s%s.png" % [spec.id, p]
		"pass": return "res://ui/pass_%s%s.png" % [spec.id, p]
		"diff": return "res://ui/diff_%s%s.png" % [spec.id, p]
	return ""

static func gear_path(it) -> String: return "res://ui/gear_%s_%s.png" % [it.base, it.rar]
static func iname(it) -> String: return String(it.name) + (" +%d" % int(it.enh) if int(it.get("enh", 0)) > 0 else "")

# ---------------- 카드(누르는 큰 선택지) ----------------
class Card extends PanelContainer:
	signal pressed
	var color = Color("#e3b04b")

	var _down = false
	func _init(opt: Dictionary) -> void:
		color = Color(opt.color)
		focus_mode = Control.FOCUS_ALL; mouse_filter = Control.MOUSE_FILTER_STOP
		var big: bool = opt.get("big", false)
		var bgc: Color = Ui.PANEL.lerp(color, .14)
		if big: bgc.a = .8
		add_theme_stylebox_override("panel", Ui.panel_box(Vector4(22, 18, 22, 18) if big else Vector4(18, 15, 18, 15)))
		var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 12); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(h)
		if opt.has("icon") and opt.icon != null:
			var t = TextureRect.new(); t.texture = load(Ui.icon_path(opt.icon)); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.custom_minimum_size = Vector2(66, 66) if big else Vector2(54, 54); t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(t)
		var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 4); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(v)
		var tg = Ui.label(opt.tag, 13 if big else 11, Ui.MUTED); tg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(tg)
		var tt = Ui.label(opt.title, 22 if big else 18, Ui.INK, Ui.display); tt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(tt)
		var ds = Ui.label(opt.desc, 15 if big else 13, Ui.MUTED.lightened(.15) if big else Ui.MUTED); ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(ds)
		var glow = Panel.new(); glow.set_anchors_preset(Control.PRESET_FULL_RECT); glow.mouse_filter = Control.MOUSE_FILTER_IGNORE; glow.visible = false
		var gs = StyleBoxFlat.new(); gs.draw_center = false; gs.set_border_width_all(2); gs.border_color = Color(1.0, .8, .4, .95); gs.set_corner_radius_all(14)
		gs.shadow_color = Color(1.0, .75, .3, .45); gs.shadow_size = 10; gs.expand_margin_left = 3; gs.expand_margin_right = 3; gs.expand_margin_top = 3; gs.expand_margin_bottom = 3
		glow.add_theme_stylebox_override("panel", gs); add_child(glow)
		focus_entered.connect(func(): glow.visible = true; self_modulate = Color(1.05, 1.03, 1.0))
		focus_exited.connect(func(): glow.visible = false; self_modulate = Color.WHITE)
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed: _down = true
			elif _down:
				_down = false
				if Rect2(Vector2.ZERO, size).has_point(ev.position): pressed.emit()     # 뗀 자리가 카드 안이면 선택
			accept_event()
		elif ev.is_action_pressed("ui_accept"):
			pressed.emit(); accept_event()

# 회색 설명(도움말): 설정의 '개발자 모드 설명'을 켰을 때만 보임
func hl(t: String, size: int, col := INK, f: Font = null) -> Label:
	var l := label(t, size, col, f); l.visible = main.dev_desc; return l
func hlead(t: String, w := 520.0) -> Label:
	var l := lead(t, w); l.visible = main.dev_desc; return l

# 한글 줄바꿈: 낱말 가운데서 끊기지 않게 글자 사이에 단어 이음(U+2060)을 넣는다(띄어쓰기에서만 줄바꿈)
static func kw(t: String) -> String:
	if t.contains("\u2060"): return t
	var out := ""; var prev := false
	for ch in t:
		var c: int = ch.unicode_at(0)
		var hg: bool = (c >= 0xAC00 and c <= 0xD7A3) or (c >= 0x30 and c <= 0x39) or c == 0x25 or c == 0x2B or c == 0x2E or c == 0x29 or c == 0x28 or (c >= 0x41 and c <= 0x7A)
		if hg and prev: out += "\u2060"
		out += ch; prev = hg
	return out
static func _wrap_fix(n: Node) -> void:
	if n is Label and n.autowrap_mode != TextServer.AUTOWRAP_OFF: n.text = kw(n.text)
	elif n is RichTextLabel and n.autowrap_mode != TextServer.AUTOWRAP_OFF and not n.bbcode_enabled: n.text = kw(n.text)
static func label(t: String, size: int, col := INK, f: Font = null) -> Label:
	var l = Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	if f: l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# ================= 화면 관리 =================
var main
var game: Game
var cur := ""             # 지금 열린 화면 id
var root := Control.new()
var bg := ColorRect.new()
var bgtex := TextureRect.new()
var scroll := ScrollContainer.new()
var box := VBoxContainer.new()
var talk_npc = null
var talk_page := 0
var diary_p := 0
var talk_plain := false     # 부탁 말고 평소 이야기
var bag_sel = null        # {from, i|slot}
var bag_new_first := true
var pad_swap := false
var focus_ring: Panel
func _process(_dt: float) -> void:
	if focus_ring == null: return
	var fo: Control = get_viewport().gui_get_focus_owner()
	var on: bool = main.hud.pad_on and fo != null and fo.is_visible_in_tree() and root.visible and root.is_ancestor_of(fo)
	focus_ring.visible = on
	if not on: return
	var r: Rect2 = fo.get_global_rect()
	var sc: float = root.get_global_transform().get_scale().x if root.get_global_transform().get_scale().x > 0 else 1.0
	focus_ring.scale = Vector2.ONE * sc
	focus_ring.global_position = r.position - Vector2(6, 6) * sc
	focus_ring.size = r.size / sc + Vector2(12, 12)
	focus_ring.modulate.a = .75 + .25 * sin(Time.get_ticks_msec() / 180.0)

func _ready() -> void:
	layer = 2
	get_tree().node_added.connect(func(n: Node):
		if n is Label or n is RichTextLabel: (func(): if is_instance_valid(n): Ui._wrap_fix(n)).call_deferred())
	root.theme = theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.color = Color(.035, .027, .055, .88); root.add_child(bg)
	# 창 뒤 바탕: 투명한 검은 막 대신 은은한 가죽 결 + 가장자리 어둡게
	bgtex.set_anchors_preset(Control.PRESET_FULL_RECT); bgtex.texture = v2tex("bg_tile"); bgtex.stretch_mode = TextureRect.STRETCH_TILE
	bgtex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bgtex.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(bgtex)
	var vg := Gradient.new(); vg.set_color(0, Color(0, 0, 0, 0)); vg.set_color(1, Color(0, 0, 0, .55))
	var vt := GradientTexture2D.new(); vt.gradient = vg; vt.fill = GradientTexture2D.FILL_RADIAL; vt.fill_from = Vector2(.5, .5); vt.fill_to = Vector2(1.05, 1.05); vt.width = 128; vt.height = 128
	var vig := TextureRect.new(); vig.texture = vt; vig.set_anchors_preset(Control.PRESET_FULL_RECT); vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE; bgtex.add_child(vig)
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true          # 패드로 고르면 그 버튼이 보이게 저절로 밀림
	root.add_child(scroll)
	var center = MarginContainer.new(); center.size_flags_horizontal = Control.SIZE_EXPAND_FILL; center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.name = "m"; scroll.add_child(center)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER; box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	# 패드로 고를 때 보이는 고리: 어떤 창이든 지금 고른 칸을 밝은 금빛 테두리로 감싼다(바탕과 같은 색이라 안 보이던 문제)
	focus_ring = Panel.new(); focus_ring.name = "focusring"; focus_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE; focus_ring.top_level = true
	var fr := StyleBoxFlat.new(); fr.bg_color = Color(1, .95, .6, .10); fr.border_color = Color("#fff2a8"); fr.set_border_width_all(4); fr.set_corner_radius_all(12)
	fr.shadow_color = Color(1, .8, .25, .75); fr.shadow_size = 10
	focus_ring.add_theme_stylebox_override("panel", fr); focus_ring.visible = false
	add_child(focus_ring)
	hide_all()

func hide_all() -> void:
	_intro_clear()
	cur = ""; root.visible = false

# 종이(양피지·책장) 위 글씨를 먹색으로: 가장 가까운 바탕이 종이인 글씨만 바꿈
const P_INK := Color("#3a2a1c")
const P_MUTED := Color("#6e5a45")
const P_HEAD := Color("#8a3b1e")
static func _paper_of(n: Node) -> int:
	var p := n.get_parent()
	while p != null:
		if p.has_meta("paper"): return 1
		var sbx: StyleBox = null
		if p is PanelContainer: sbx = p.get_theme_stylebox("panel")
		elif p is Button: sbx = p.get_theme_stylebox("normal")
		if sbx != null and not (sbx is StyleBoxEmpty):
			return 1 if sbx.has_meta("paper") else 0
		p = p.get_parent()
	return 0
static func ink_of(c: Color) -> Color:
	if c.get_luminance() < .45: return c
	if c.is_equal_approx(INK) or c.is_equal_approx(Color("#d9cbb0")): return P_INK
	if c.is_equal_approx(MUTED): return P_MUTED
	if c.is_equal_approx(GOLD) or c.is_equal_approx(Color("#ffd76a")): return P_HEAD
	if c.is_equal_approx(Color("#7fe07f")): return Color("#2e7d32")
	var d := c.darkened(.5); d.a = c.a; return d
func _inkify(n: Node) -> void:
	for c in n.get_children():
		if c is Label and c.has_theme_color_override("font_color") and _paper_of(c) == 1:
			c.add_theme_color_override("font_color", ink_of(c.get_theme_color("font_color")))
			c.remove_theme_constant_override("outline_size")
		elif c is Label and not c.has_theme_color_override("font_color") and _paper_of(c) == 1:
			c.add_theme_color_override("font_color", P_INK)
		_inkify(c)

func _begin(id: String, dim := .88, align := BoxContainer.ALIGNMENT_CENTER, left := false) -> void:
	var sid := _scr_id(id)
	re_idx = -1
	var fo = get_viewport().gui_get_focus_owner()
	if fo != null and sid == cur_scr and box.is_ancestor_of(fo):
		var all: Array = []; _collect_focus(box, all, true); re_idx = all.find(fo)      # 같은 창을 다시 그리면 같은 자리 버튼으로
	cur_scr = sid
	cur = id; root.visible = true
	for c in box.get_children():
		box.remove_child(c); c.queue_free()      # 바로 떼어내야 같은 이름의 새 창과 엉키지 않는다
	var bp = root.get_node_or_null("bagpop")
	if bp: root.remove_child(bp); bp.queue_free()
	var bc = root.get_node_or_null("bagclose")
	if bc and id != "bag": bc.queue_free()
	bg.color = Color(.035, .027, .055, dim); bg.material = null
	bgtex.visible = dim > .05; bgtex.modulate = Color(1, 1, 1, clamp(dim * 1.02, 0.0, .96))
	_inkify.call_deferred(box)
	var tg = root.get_node_or_null("tgrad")
	if tg: tg.visible = false      # 서재 배경은 처음 화면들만(_menu_bg)
	box.alignment = align
	var m: MarginContainer = scroll.get_node("m")
	var ins: Dictionary = main.hud.inset()
	var vs = uvs()
	m.add_theme_constant_override("margin_left", int(max(16.0, ins.l) + (vs.x * .06 if left else 0.0)))
	m.add_theme_constant_override("margin_right", int(max(16.0, ins.r)))
	m.add_theme_constant_override("margin_top", int(20 + ins.t)); m.add_theme_constant_override("margin_bottom", int(20 + ins.b))
	scroll.scroll_vertical = 0
	_apply_scale()
	m.custom_minimum_size = uvs()

# 화면 배율: 화면 크기(해상도)마다 한 번 정해 기억하고 모든 창에 똑같이 씀(창을 바꿀 때 흔들리지 않게).
# 세로가 짧은 폰(갤럭시 울트라·폴드 커버 등)은 창 전체를 미리 줄여 두고, 그래도 긴 창은 위아래로 밀어서 봄
const UI_REF_H := 480.0
var ui_k := 1.0
var ui_k_for := Vector2.ZERO
func ui_scale() -> float:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	if vs != ui_k_for:
		ui_k_for = vs
		ui_k = clamp(vs.y / UI_REF_H, .72, 1.0)      # 화면 크기가 바뀔 때(폴드 펼침·접음)만 다시 정함
	return ui_k

# 창 안에서 쓰는 화면 크기(배율을 뺀 크기)
func uvs() -> Vector2: return get_viewport().get_visible_rect().size / ui_scale()

func _apply_scale() -> void:
	var k := ui_scale()
	scale = Vector2(k, k)
	root.set_anchors_preset(Control.PRESET_TOP_LEFT); root.position = Vector2.ZERO; root.size = get_viewport().get_visible_rect().size / k

# 손가락으로 끌어서 위아래 보기(버튼 위에서 시작해도). 끌었으면 손을 뗄 때 버튼이 눌리지 않게
var drag_from := Vector2.ZERO
var drag_on := false
var dragging := false
func _input(ev: InputEvent) -> void:
	if not root.visible: return
	if ev is InputEventScreenTouch:
		if ev.pressed and ev.index == 0:
			var sb_ := scroll.get_v_scroll_bar()
			drag_from = ev.position; drag_on = sb_.max_value > sb_.page + 2; dragging = false      # 넘칠 때만
		elif not ev.pressed and ev.index == 0:
			drag_on = false
			if dragging: get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag and ev.index == 0 and drag_on:
		if not dragging and ev.position.distance_to(drag_from) > 14: dragging = true
		if dragging:
			scroll.scroll_vertical -= int(ev.relative.y / ui_scale())
			get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton and not ev.pressed and dragging:
		get_viewport().set_input_as_handled(); dragging = false

var cur_scr := ""
var re_idx := -1
func _scr_id(id: String) -> String:
	if id == "bag": return "bag:" + tab + (":trade" if trade_bag else "")
	if id == "talk" and talk_npc != null: return "talk:" + String(talk_npc.id)
	return id

func _focus_first() -> void:
	await get_tree().process_frame
	var ri := re_idx; re_idx = -1
	if ri >= 0:
		var all: Array = []; _collect_focus(box, all, true)
		if all.size():
			ri = mini(ri, all.size() - 1)
			for k in all.size():                  # 그 자리 버튼이 꺼져 있으면 가까운 다음(없으면 앞) 버튼
				for j in [ri + k, ri - k]:
					if j >= 0 and j < all.size() and not (all[j] is BaseButton and all[j].disabled):
						all[j].grab_focus(); return
	var cand: Array = []
	_collect_focus(box, cand)
	for c in cand:
		if c.has_meta("def"):
			c.grab_focus(); return
	for c in cand:
		if c is Card:
			c.grab_focus(); return
	if cand.size(): cand[0].grab_focus()

func _focus_key(key: String) -> void:
	await get_tree().process_frame
	var all: Array = []; _collect_focus(box, all)
	for c in all:
		if c.has_meta("key") and c.get_meta("key") == key:
			c.grab_focus(); return
	_focus_first()

func _collect_focus(n: Node, out: Array, with_off := false) -> void:
	for c in n.get_children():
		if c is Control and c.focus_mode == Control.FOCUS_ALL and c.visible and (with_off or not (c is BaseButton and c.disabled)): out.append(c)
		_collect_focus(c, out, with_off)

# ================= 컨트롤러(패드)로 창 다루기 =================
# 방향(십자키·왼쪽 스틱): 버튼 사이 이동(누르고 있으면 반복) · A 고르기 · B 뒤로 · LB/RB 탭 바꾸기 · 오른쪽 스틱 위아래 밀기
var nav_dir := ""
var nav_t := 0.0
func pad_ui(st: Dictionary, hit: Callable, prev: Dictionary, dt: float) -> void:
	var B: Dictionary = st.b
	var v: Vector2 = st.l + Vector2((1 if B.get("right") else 0) - (1 if B.get("left") else 0), (1 if B.get("down") else 0) - (1 if B.get("up") else 0))
	var d := ""
	if v.length() > .55:
		d = ("right" if v.x > 0 else "left") if absf(v.x) > absf(v.y) else ("down" if v.y > 0 else "up")
	if d != nav_dir:
		nav_dir = d; nav_t = .38
		if d != "": _pad_nav(d)
	elif d != "":
		nav_t -= dt
		if nav_t <= 0:
			nav_t = .11; _pad_nav(d)
	var sa = root.get_node_or_null("sellask")
	if hit.call("b") or (hit.call("start") and cur in ["pause", "bag", "sand"]):
		if cur == "level" and lv_sel != null: _lv_cancel(); return
		back(); return
	if hit.call("select") and cur == "bag" and sa == null:
		close_bag(); return
	if cur == "bag" and not trade_bag and sa == null:
		if hit.call("lb"): _tab_step(-1); return
		if hit.call("rb"): _tab_step(1); return
	if hit.call("a"):
		var fo = _owner()
		if fo == null:
			_focus_first(); return
		if cur == "bag" and sa == null and fo.has_meta("key") and _bag_primary(String(fo.get_meta("key"))): return
		_send("ui_accept", true)
	elif not B.get("a", false) and prev.get("a", false):
		_send("ui_accept", false)
	# 오른쪽 스틱: 긴 창은 위아래로, 가방의 '자세히' 칸은 옆으로
	var r: Vector2 = st.r
	if absf(r.y) > .3: scroll.scroll_vertical += int(r.y * 900 * dt)
	if absf(r.x) > .3 and cur == "bag":
		var dsc = box.find_child("dsc", true, false)
		if dsc: dsc.scroll_horizontal += int(r.x * 900 * dt)

func _owner() -> Control:
	var fo = get_viewport().gui_get_focus_owner()
	if fo == null or not fo.is_visible_in_tree() or not root.is_ancestor_of(fo): return null
	var sa = root.get_node_or_null("sellask")
	if sa != null and not sa.is_ancestor_of(fo): return null
	return fo

func _send(action: String, on: bool) -> void:
	var ev := InputEventAction.new(); ev.action = action; ev.pressed = on
	Input.parse_input_event(ev)

func _pad_nav(d: String) -> void:
	if _owner() == null:
		var sa = root.get_node_or_null("sellask")
		if sa != null and sa.has_meta("yes") and is_instance_valid(sa.get_meta("yes")): sa.get_meta("yes").grab_focus()
		elif cur == "map": pass
		else: _focus_first()
		return
	_send("ui_" + d, true); _send("ui_" + d, false)

func _tab_step(k: int) -> void:
	var ids: Array = TABS.map(func(t): return t[0])
	var i: int = (ids.find(tab) + k + ids.size()) % ids.size()
	if ids[i] == "bag": want_key = "bag:0"
	main.snd.play("book"); open_tab(ids[i])

# 가방에서 A: 가방 물건은 바로 착용(가게에선 판매), 착용 칸은 벗기
func _bag_primary(key: String) -> bool:
	var P = game.P
	if key.begins_with("bag:"):
		var i := int(key.substr(4))
		if i >= P.bag.size(): return true
		bag_sel = {from = "bag", i = i}
		if trade_bag:
			_sell_ask(i); return true
		var bi = P.bag[i]; var slot: String = bi.slot
		if slot == "ring":
			slot = "ring1" if P.eq.ring1 == null else ("ring2" if P.eq.ring2 == null else ("ring1" if Game.sum_score(P.eq.ring1) <= Game.sum_score(P.eq.ring2) else "ring2"))
		main.snd.play("click")
		game.equip(i, slot); bag_sel = null; want_key = key; _render_bag(); return true
	if key.begins_with("eq:"):
		var k := key.substr(3)
		if P.eq.get(k) == null: return true
		main.snd.play("click")
		if trade_bag:
			_unequip_sel(); return true
		if game.unequip(k): bag_sel = null
		want_key = key; _render_bag(); return true
	return false

# 패드로 가방 칸에 올라가면 그 물건을 자세히 보여 줌
func _pad_hover(key: String) -> void:
	if not main.hud.pad_on: return
	var P = game.P; var ns = null
	if key.begins_with("bag:"):
		var i := int(key.substr(4))
		if i < P.bag.size(): ns = {from = "bag", i = i}
	elif key.begins_with("eq:"):
		var k := key.substr(3)
		if P.eq.get(k) != null: ns = {from = "eq", slot = k}
	if str(ns) == str(bag_sel): return
	bag_sel = ns; want_key = key; _render_bag.call_deferred()

func _center(c: Control, maxw := 760.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var vs = uvs()
	c.custom_minimum_size.x = min(maxw, vs.x - 32)
	return c

# 제목: 리본 띠 그림 위에 글자(그림 비율 그대로)
func h2(t: String) -> Control:
	return _plate_title(t)
func _h2_old(t: String) -> Control:
	var w: float = min(560.0, uvs().x - 40); var h: float = w * 85.0 / 750.0
	var tr = TextureRect.new(); tr.texture = load("res://art/ui/ui_hud_banner.png"); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.custom_minimum_size = Vector2(w, h); tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l = label(t, 22, Color("#f6d98a"), display); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color("#1a0f05")); l.add_theme_constant_override("outline_size", 5)
	l.set_anchors_preset(Control.PRESET_FULL_RECT); l.offset_top = -2
	tr.add_child(l)
	return tr

# 놋쇠 명판 제목(plate_header 900×140)
func _plate_title(t: String, mw := 480.0) -> Control:
	var w: float = min(mw, uvs().x - 40); var h: float = w * 140.0 / 900.0
	var tr = TextureRect.new(); tr.texture = v2tex("plate_header"); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE; tr.custom_minimum_size = Vector2(w, h); tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l = label(t, int(clamp(min(w / 20.0, w * .5 / max(1, t.length())), 13, 24)), Color("#fbe7b0"), display); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color("#1a0c06")); l.add_theme_constant_override("outline_size", 5)
	l.set_anchors_preset(Control.PRESET_FULL_RECT); l.offset_top = -2
	tr.add_child(l)
	return tr

func lead(t: String, w := 520.0) -> Label:
	var l = label(t, 15, Color("#eadcb8")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_outline_color", Color("#140a10")); l.add_theme_constant_override("outline_size", 4)
	_center(l, w); return l

func btn(t: String, fn: Callable, ghost := false) -> Button:
	var b = Button.new(); b.text = t; b.focus_mode = Control.FOCUS_ALL
	if ghost:
		b.add_theme_stylebox_override("normal", btn_box(true)); b.add_theme_stylebox_override("hover", btn_box(true, .05)); b.add_theme_stylebox_override("pressed", btn_box(true, -.05))
		b.add_theme_color_override("font_color", Color("#d9cbb0"))
	b.pressed.connect(func(): main.snd.play("click"))
	b.pressed.connect(fn)
	return b

# 큰 주 버튼: 왼쪽 밀랍 봉인이 있는 명판
func _seal(b: Button) -> Button:
	var gh: bool = b.has_theme_color_override("font_color") and b.get_theme_color("font_color") == Color("#d9cbb0")
	b.add_theme_stylebox_override("normal", btn_box(gh, 0.0, Vector4(22, 10, 22, 12), true)); b.add_theme_stylebox_override("hover", btn_box(gh, .06, Vector4(22, 10, 22, 12), true))
	b.add_theme_stylebox_override("pressed", btn_box(gh, -.08, Vector4(22, 10, 22, 12), true)); b.add_theme_stylebox_override("disabled", btn_box(gh, -.3, Vector4(22, 10, 22, 12), true))
	return b

func row(items: Array, center := true) -> HFlowContainer:
	var r = HFlowContainer.new(); r.add_theme_constant_override("h_separation", 10); r.add_theme_constant_override("v_separation", 10)
	r.alignment = FlowContainer.ALIGNMENT_CENTER if center else FlowContainer.ALIGNMENT_BEGIN
	for i in items: r.add_child(i)
	# 패드 ←→ 는 같은 줄 버튼끼리만(위의 큰 버튼으로 튀지 않게)
	var bs: Array = items.filter(func(x): return x is BaseButton)
	for k in bs.size():
		if bs.size() < 2: break
		bs[k].focus_neighbor_left = NodePath("../" + String(bs[maxi(k - 1, 0)].name))
		bs[k].focus_neighbor_right = NodePath("../" + String(bs[mini(k + 1, bs.size() - 1)].name))
	return r

func cards(opts: Array, on_pick: Callable, maxw := 760.0) -> GridContainer:
	var vs = uvs()
	var g = GridContainer.new(); var w: float = min(maxw, vs.x - 32)
	g.columns = clampi(int(w / 220), 1, max(1, opts.size()))
	g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	_center(g, maxw)
	for o in opts:
		var c = Card.new(o); c.custom_minimum_size.x = (w - 10 * (g.columns - 1)) / g.columns
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.set_meta("opt", o)
		c.pressed.connect(func(): on_pick.call(o)); g.add_child(c)
	return g

func stats(pairs: Array) -> GridContainer:
	var g = GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 18); g.add_theme_constant_override("v_separation", 4)
	for p in pairs:
		g.add_child(label(str(p[0]), 15, MUTED)); g.add_child(label(str(p[1]), 15, INK))
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return g

# ================= 타이틀 =================
func open_title() -> void:
	tab_ret = ""; trade_bag = false
	_begin("start", 0.0, BoxContainer.ALIGNMENT_CENTER, false)
	_menu_bg(0.0)
	box.add_child(_title_block())
	_focus_first()

# 처음 화면들 공통 배경: 마법사의 서재 그림(화면을 꽉 채움). dark 만큼 어둡게
func _menu_bg(dark := 0.0) -> void:
	bg.color = Color(0, 0, 0, dark * .5)
	var n = root.get_node_or_null("tgrad")
	if n == null:
		n = TextureRect.new(); n.name = "tgrad"; n.set_anchors_preset(Control.PRESET_FULL_RECT)
		n.texture = v2tex("bg_title"); n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; n.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(n); root.move_child(n, 0)
	n.visible = true
	var c := 1.0 - dark
	n.modulate = Color(c, c * .97, c * .95)

# 타이틀: 게임 이름 + 게임 시작만. 오른쪽 아래에 버전·빌드
func _title_block() -> Control:
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 26); v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ver := "개발판"; var bld := ""
	if FileAccess.file_exists("res://version.txt"): ver = FileAccess.get_file_as_string("res://version.txt").strip_edges().trim_prefix("g")
	if FileAccess.file_exists("res://build.txt"): bld = FileAccess.get_file_as_string("res://build.txt").strip_edges()
	var vl = label("v%s%s" % [ver, (" · 빌드 " + bld) if bld != "" else ""], 11, Color(1, 1, 1, .45))
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; vl.custom_minimum_size.x = 300
	vl.position = uvs() - Vector2(312, 22); vl.name = "ver"
	var oldv = root.get_node_or_null("ver")
	if oldv: oldv.queue_free()
	root.add_child(vl)
	# 왼쪽 위 로고 · 오른쪽 세로 명판 버튼
	var vs := uvs()
	var h = HBoxContainer.new(); h.custom_minimum_size = Vector2(vs.x - 40, vs.y - 60); h.add_theme_constant_override("separation", 20)
	var lv = VBoxContainer.new(); lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(lv)
	var logo = TextureRect.new(); logo.texture = v2tex("logo_title"); logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	var lw: float = min(vs.x * .5, 520.0); logo.custom_minimum_size = Vector2(lw, lw * .4); logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(logo)
	var bv = VBoxContainer.new(); bv.alignment = BoxContainer.ALIGNMENT_CENTER; bv.add_theme_constant_override("separation", 10); h.add_child(bv)
	var has := false
	for i in Game.SLOT_N:
		if Game.read_slot(i) != null: has = true
	var items: Array = []
	if has: items.append(btn("이어하기", func(): slot_mode = ""; open_slots(false)))
	items.append(btn("새 모험", func(): open_modes()))
	if main.dev_desc: items.append(btn("샌드박스", func(): main.sand_start(), true))
	for b in items:
		b.custom_minimum_size = Vector2(250, 58); b.add_theme_font_size_override("font_size", 21); _seal(b); bv.add_child(b)
	v.add_child(h)
	return v

func _no_title_grad() -> void:
	var g = root.get_node_or_null("tgrad")
	if g: g.visible = false
	var vv = root.get_node_or_null("ver")
	if vv: vv.queue_free()

func _slot_line(sv: Dictionary) -> String:
	var dn = ""
	for d in D.DIFFICULTIES:
		if d.id == sv.diff: dn = d.name
	var fl := int(sv.get("floor", 0))
	var wh: String = ("%d층" % fl if fl < D.ROOF else "옥상") if fl > 0 else "마을 (다음 %d층)" % int(sv.resume)
	if String(sv.P.get("mode", "tower")) == "rpg": dn = "스토리 · " + dn
	if String(sv.P.get("mode", "tower")) == "rpg":
		wh = String(D.story_area(fl).get("name", "마을")) if fl > 0 else "마을"
	return "%s · Lv %d\n%s · 금화 %d" % [dn, int(sv.P.lv), wh, int(sv.gold)]

# ================= 단계 고르기(이어하기) =================
func open_tier_pick(si: int, sv: Dictionary) -> void:
	_no_title_grad(); _begin("tier")
	box.add_child(h2("어느 단계로 들어갈까요?"))
	box.add_child(hlead("단계마다 오른 층과 웨이포인트는 따로 기억돼요. 캐릭터·장비·금화는 함께 써요."))
	var tm := int(sv.get("tierMax", 0)); var cur := int(sv.get("tier", 0)); var tiers: Dictionary = sv.get("tiers", {})
	var col = VBoxContainer.new(); col.add_theme_constant_override("separation", 10); _center(col, 560)
	for t in range(0, tm + 1):
		var snap = tiers.get(str(t), {})
		var fl := int(sv.get("floor", 0)) if t == cur else int(snap.get("floor", 0))
		var done := bool(snap.get("done", false))
		var res := int(sv.get("resume", 1)) if t == cur else int(snap.get("resume", 1))
		var where := "마을" if (fl <= 0 or fl == D.COW or done) else ("옥상" if fl == D.ROOF else "%d층" % fl)
		var sub := ("완료 · " if done else "") + ("%s에서 · 다음 %d층" % [where, res] if where == "마을" else "%s에서 이어서" % where)
		var p = PanelContainer.new(); p.add_theme_stylebox_override("panel", inset_box(Vector4(18, 12, 18, 12), Color(D.TIERS[t].color).lerp(Color.WHITE, .55)))
		var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 12); p.add_child(h)
		var v = VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
		v.add_child(label(D.TIERS[t].name, 21, Color(D.TIERS[t].color), display))
		v.add_child(label(sub + ("  · 몬스터 레벨 +%d" % (100 * t) if t > 0 else ""), 13, MUTED))
		var tt: int = t
		h.add_child(_sbtn("들어가기", func(): main.continue_game(si, tt), false, 16))
		col.add_child(p)
	box.add_child(col)
	box.add_child(row([btn("돌아가기", func(): open_title(), true)]))
	_focus_first()

# ================= 세이브 슬롯 =================
var del_ask := -1
func _sbtn(t: String, fn: Callable, ghost: bool, fs := 14) -> Button:
	var b = btn(t, fn, ghost); b.add_theme_font_size_override("font_size", fs)
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, _small(btn_box(ghost)))
	return b

var slot_mode := ""
func open_slots(for_new: bool) -> void:
	_begin("slots", 0.0); _menu_bg(.6)
	var bk := _book(); box.add_child(bk[0])
	var col: VBoxContainer = bk[1]; var rpg_: VBoxContainer = bk[2]
	col.add_child(_sec_title("불러오기" if not for_new else "어느 칸에 새로 시작할까요?"))
	for i in Game.SLOT_N:
		var sv = Game.read_slot(i)
		if not for_new and (sv == null or (slot_mode != "" and String(sv.P.get("mode", "tower")) != slot_mode)): continue
		var p = PanelContainer.new(); p.add_theme_stylebox_override("panel", inset_box(Vector4(12, 8, 10, 8)))
		var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 8); p.add_child(h)
		var bcol = VBoxContainer.new(); bcol.add_theme_constant_override("separation", 6); bcol.size_flags_vertical = Control.SIZE_SHRINK_CENTER     # 버튼은 세로로(책장 폭을 넘지 않게)
		var nv = VBoxContainer.new(); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nv.add_theme_constant_override("separation", 1); h.add_child(nv)
		var si: int = i
		if sv == null:
			nv.add_child(label("%d번 칸 · 비어 있음" % (i + 1), 16, MUTED, display))
			bcol.add_child(_sbtn("새 캐릭터", func(): open_new(si), false))
		else:
			nv.add_child(label("%d번 · %s" % [i + 1, String(sv.P.get("name", "견습생"))], 17, GOLD, display))
			var sl_ = label(_slot_line(sv), 12, MUTED); sl_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nv.add_child(sl_)
			var t := int(sv.get("at", 0))
			if t > 0: nv.add_child(label("마지막 저장 %s" % Time.get_datetime_string_from_unix_time(t + 9 * 3600, true).substr(0, 16), 11, MUTED))
			if for_new:
				var owf = func():
					if del_ask == si:
						del_ask = -1; Game.delete_slot(si); open_new(si)
					else:
						del_ask = si; open_slots(true)
				bcol.add_child(_sbtn("덮어쓰고 새로" if del_ask == i else "이 칸에", owf, true))
			else:
				bcol.add_child(_sbtn("이어하기", func(): main.continue_game(si), false))
				var delf = func():
					if del_ask == si:
						del_ask = -1; Game.delete_slot(si); open_slots(false)
					else:
						del_ask = si; open_slots(false)
				bcol.add_child(_sbtn("정말 지울까요?" if del_ask == i else "지우기", delf, true, 13))
		h.add_child(bcol)
		col.add_child(p)
	var backf = func():
		del_ask = -1
		if slot_mode != "": open_mode_menu(slot_mode)
		else: open_title()
	rpg_.add_child(_sec_title("견습생의 일지"))
	var hint = label("캐릭터마다 따로 저장돼요. 층을 오르거나 포탈을 타면 자동으로 저장됩니다.", 12, MUTED); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rpg_.add_child(hint)
	var bkb = _sbtn("돌아가기", backf, true, 14); bkb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; rpg_.add_child(bkb)
	_doodle(rpg_, "ink_doodle_stars")
	_focus_first()

# 모드 선택: 탑(지금 게임) · RPG(디아블로식, 준비 중) · 묘지(본야드식 뱀서, 준비 중)
const MODES := [
	{id = "rpg", name = "스토리 모드", sub = "에피소드 1 「지각생」", icon = "el_fire"},
	{id = "tower", name = "탑 모드", sub = "층을 올라가는 원작 방식", icon = "el_arcane"},
	{id = "grave", name = "묘지 모드", sub = "끝없는 웨이브에서 살아남기", icon = "el_frost"},
]
func open_modes(_unused = null) -> void:
	_begin("modes", 0.0); _menu_bg(.45)
	box.add_child(_plate_title("모드 선택"))
	var col = HBoxContainer.new(); col.add_theme_constant_override("separation", 18); col.alignment = BoxContainer.ALIGNMENT_CENTER; col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var vs := uvs()
	var ch: float = clamp(vs.y - 190, 220.0, 380.0); var cw: float = min(ch * 600.0 / 900.0, (vs.x - 80) / 3.0); ch = cw * 1.5
	for m in MODES:
		var md: String = m.id
		var b = Button.new(); b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(cw, ch)
		var emp = StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(st, emp)
		b.add_theme_stylebox_override("focus", focus_sb())
		# 그림(액자 안쪽 504×760) → 액자 → 글씨
		var art = TextureRect.new(); art.texture = v2tex("art_mode_" + ("field" if md == "rpg" else md)); art.clip_contents = true; art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.anchor_right = 1; art.anchor_bottom = 1; art.offset_left = cw * .15; art.offset_right = -cw * .15; art.offset_top = ch * .12; art.offset_bottom = -ch * .22
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(art)
		var fr = TextureRect.new(); fr.texture = v2tex("frame_mode_card"); fr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; fr.stretch_mode = TextureRect.STRETCH_SCALE
		fr.set_anchors_preset(Control.PRESET_FULL_RECT); fr.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(fr)
		# 이름은 아래 두루마리 위 먹글씨, 설명은 그림 아래쪽
		var nl = label(m.name, 15 if cw > 180 else 13, Color("#3a1d10"), display); nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nl.anchor_left = .3; nl.anchor_right = .7; nl.anchor_top = .845; nl.anchor_bottom = .955; nl.clip_text = true; b.add_child(nl)
		var sl = label(m.sub, 11, Color("#f3e6c8")); sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.anchor_left = .2; sl.anchor_right = .8; sl.anchor_top = .55; sl.anchor_bottom = .76; sl.offset_bottom = -6
		sl.add_theme_color_override("font_outline_color", Color("#14080c")); sl.add_theme_constant_override("outline_size", 5); b.add_child(sl)
		b.mouse_entered.connect(func(): b.modulate = Color(1.12, 1.08, 1.0))
		b.mouse_exited.connect(func(): b.modulate = Color.WHITE)
		b.pressed.connect(func():
			main.snd.play("click")
			if md == "grave": hide_all(); game.start_grave_town(); main.hud.build_buttons()
			else: open_mode_menu(md))
		col.add_child(b)
	box.add_child(col)
	box.add_child(row([btn("돌아가기", func(): open_title(), true)]))
	_focus_first()

# 모드를 고른 뒤: 새로 하기 · 불러오기
func open_mode_menu(md: String) -> void:
	_begin("modemenu", 0.0); _menu_bg(.55)
	var nm := ""
	for m in MODES:
		if m.id == md: nm = m.name
	box.add_child(_plate_title(nm))
	var has := false
	for i in Game.SLOT_N:
		var sv = Game.read_slot(i)
		if sv != null and String(sv.P.get("mode", "tower")) == md: has = true
	var newf = func():
		game.next_mode = md
		var fs := Game.free_slot()
		if fs >= 0: open_new(fs)
		else: slot_mode = md; open_slots(true)
	# 왼쪽: 받침대 위 주인공 그림 · 오른쪽: 명판 버튼
	var hh = HBoxContainer.new(); hh.add_theme_constant_override("separation", 30); hh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; hh.alignment = BoxContainer.ALIGNMENT_CENTER
	var ph: float = clamp(uvs().y - 170, 200.0, 330.0)
	var stage = Control.new(); stage.custom_minimum_size = Vector2(ph * .9, ph); stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 주인공 초상: 아치형 금테 액자(tools/frame_portrait.py로 만든 그림) + 아래 이름 명판
	var fh: float = ph * .84; var fw: float = fh * 460.0 / 560.0
	var pt = TextureRect.new(); pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.size = Vector2(fw, fh); pt.position = Vector2((ph * .9 - fw) / 2.0, 0); stage.add_child(pt)
	var plate = Panel.new(); plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := StyleBoxFlat.new(); ps.bg_color = Color("#3a1d14"); ps.border_color = Color("#d6aa5c"); ps.set_border_width_all(2); ps.set_corner_radius_all(6)
	ps.shadow_color = Color(0, 0, 0, .45); ps.shadow_size = 4; plate.add_theme_stylebox_override("panel", ps)
	plate.size = Vector2(ph * .62, 34); plate.position = Vector2(ph * .14, fh - 6); stage.add_child(plate)
	var nmL = label("", 18, Color("#f6d98a"), display); nmL.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; nmL.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nmL.size = Vector2(ph * .9, 34); nmL.position = Vector2(0, fh - 6)
	nmL.add_theme_color_override("font_outline_color", Color("#14080c")); nmL.add_theme_constant_override("outline_size", 5); stage.add_child(nmL)
	var setpt = func():
		pt.texture = v2tex("pt_hero_" + game.next_hero + "_frame"); nmL.text = "견습생 · " + ("소녀" if game.next_hero == "girl" else "소년")
	setpt.call()
	hh.add_child(stage)
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 12); v.alignment = BoxContainer.ALIGNMENT_CENTER
	hh.add_child(v)
	if md == "rpg":
		game.next_hero = "girl"; setpt.call()      # 스토리 모드 주인공은 소녀로 고정
	else:
		var hb: Button
		hb = btn("◀ 주인공 바꾸기 ▶", func():
			game.next_hero = "boy" if game.next_hero == "girl" else "girl"
			setpt.call())
		hb.custom_minimum_size = Vector2(260, 50); _seal(hb); v.add_child(hb)
	var nb = btn("새로 하기", newf); nb.custom_minimum_size = Vector2(260, 52); _seal(nb); v.add_child(nb)
	var lb = btn("불러오기", func():
		slot_mode = md; open_slots(false)); lb.custom_minimum_size = Vector2(260, 52); lb.disabled = not has; _seal(lb); v.add_child(lb)
	var bb = _seal(btn("돌아가기", func(): open_modes(), true)); bb.custom_minimum_size = Vector2(260, 46); v.add_child(bb)
	box.add_child(hh)
	_focus_first()

# 묘지 모드 준비 화면(본야드식): 묘지·난이도·캐릭터·퍽(이번 판)·강장제·퍽 칸
var gsel := {map = 0, diff = 0, char = "sirmin", perks = []}
func open_grave_lobby(_back_f = null) -> void:
	_no_title_grad(); _begin("grave", .9, BoxContainer.ALIGNMENT_BEGIN)
	var rec: Dictionary = Game.grave_rec()
	if not gsel.char in rec.chars: gsel.char = "sirmin"
	var cost := 0
	for id in gsel.perks: cost += int(Game.grave_perk(id).price)
	var bk := _book(); box.add_child(bk[0])
	var lcol: VBoxContainer = bk[1]; var rcol: VBoxContainer = bk[2]
	var body: VBoxContainer = lcol
	var sec = func(t: String, tgt: VBoxContainer) -> HFlowContainer:
		tgt.add_child(_sec_title(t))
		var f = HFlowContainer.new(); f.alignment = FlowContainer.ALIGNMENT_CENTER; f.add_theme_constant_override("h_separation", 4); f.add_theme_constant_override("v_separation", 4); tgt.add_child(f)
		return f
	var re = func(): open_grave_lobby(_back_f)
	var fm: HFlowContainer = sec.call("묘지", lcol)
	for i in Game.GRAVE_MAPS.size():
		var open: bool = i < int(rec.open); var mi: int = i
		var bw: int = int(rec.best.get("%d_%d" % [i, gsel.diff], 0))
		var t: String = Game.GRAVE_MAPS[i].name + (" · 최고 %d" % bw if bw > 0 else "") if open else Game.GRAVE_MAPS[i].name + " (잠김)"
		_chip(fm, t, func():
			if open:
				gsel.map = mi; _rerender_g(re)
			else: main.hud.show_toast("앞 묘지에서 웨이브 %d까지 버티면 열려요" % Game.GRAVE_OPEN_WAVE), gsel.map == i, false)
	var fd: HFlowContainer = sec.call("난이도", lcol)
	for i in Game.GRAVE_DIFFS.size():
		var di: int = i; var d: Dictionary = Game.GRAVE_DIFFS[i]
		_chip(fd, "%s · 금화 ×%.1f" % [d.name, d.gold], func():
			gsel.diff = di; _rerender_g(re), gsel.diff == i, false)
	var fc: HFlowContainer = sec.call("캐릭터", lcol)
	for ch in Game.GRAVE_CHARS:
		var have: bool = ch.id in rec.chars; var cid: String = ch.id; var pr: int = ch.price
		var b = _chip(fc, "%s%s" % [ch.name, "" if have else " · %d" % pr], func():
			if have:
				gsel.char = cid; _rerender_g(re)
			elif rec.gold >= pr:
				var cs: Array = rec.chars.duplicate(); cs.append(cid); Game.grave_put("chars", cs); Game.grave_put("gold", rec.gold - pr)
				gsel.char = cid; main.snd.play("book"); _rerender_g(re)
			else: main.hud.show_toast("묘지 금화가 모자라요"), gsel.char == ch.id, false)
		if not have: b.modulate = Color(.75, .75, .75)
		b.tooltip_text = ch.desc
	var gch: Dictionary = Game.grave_char(gsel.char)
	body = rcol
	var gl = label("묘지 금화 %d" % rec.gold, 15, Color("#8a5a10"), display); gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; rcol.add_child(gl)
	var cdl = label("%s %s — %s" % [gch.title, gch.name, gch.desc], 13, INK); cdl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; cdl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; cdl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cdl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var chb := HBoxContainer.new(); chb.add_theme_constant_override("separation", 8); rcol.add_child(chb)
	var cat := AtlasTexture.new(); cat.atlas = load("res://art/px8/hero_g_%s.png" % gsel.char); cat.region = Rect2(12, 188, 64, 66)
	var cpt := TextureRect.new(); cpt.texture = cat; cpt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; cpt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; cpt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; cpt.custom_minimum_size = Vector2(56, 52)
	chb.add_child(cpt); chb.add_child(cdl)
	var fp: HFlowContainer = sec.call("퍽 (이번 판만 · %d/%d칸 · 합계 %d)" % [gsel.perks.size(), rec.slots, cost], rcol)
	for pk in Game.GRAVE_PERKS:
		var pid: String = pk.id; var on: bool = pid in gsel.perks
		var b = _chip(fp, "%s %d" % [pk.name, pk.price], func():
			if gsel.get("tonic", false): gsel.erase("tonic")      # 강장제(반값)는 지난번 퍽 그대로일 때만
			if pid in gsel.perks: gsel.perks.erase(pid)
			elif gsel.perks.size() < int(rec.slots):
				gsel.perks.append(pid); main.hud.show_toast(Game.grave_perk(pid).desc)
			else: main.hud.show_toast("퍽 칸이 가득 찼어요")
			_rerender_g(re), on, false)
		b.tooltip_text = pk.desc
	var extra: Array = []
	if not rec.last.is_empty():
		var lc := 0
		for id in rec.last: lc += int(Game.grave_perk(id).price)
		extra.append(btn("강장제: 지난번 퍽 반값 (%d)" % (lc / 2), func():
			gsel.perks = rec.last.duplicate(); gsel.tonic = true; _rerender_g(re), true))
	if int(rec.slots) < 4:
		var sp: int = 1500 if int(rec.slots) == 2 else 3000
		extra.append(btn("퍽 칸 늘리기 (%d)" % sp, func():
			if rec.gold >= sp:
				Game.grave_put("slots", int(rec.slots) + 1); Game.grave_put("gold", rec.gold - sp); _rerender_g(re)
			else: main.hud.show_toast("묘지 금화가 모자라요"), true))
	for ex in extra:
		var eb: Button = ex; eb.add_theme_font_size_override("font_size", 13)
		for st in ["normal", "hover", "pressed"]: eb.add_theme_stylebox_override(st, _small(btn_box(true)))
		eb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; body.add_child(eb)
	var pay: int = cost / 2 if gsel.get("tonic", false) else cost
	var go = func():
		if pay > rec.gold:
			main.hud.show_toast("묘지 금화가 모자라요 (퍽 %d)" % pay); return
		Game.grave_put("gold", rec.gold - pay); Game.grave_put("last", gsel.perks.duplicate())
		var sel: Dictionary = gsel.duplicate(true); gsel.perks = []; gsel.erase("tonic")
		main.grave_start(sel)
	var brow = HBoxContainer.new(); brow.alignment = BoxContainer.ALIGNMENT_CENTER; brow.add_theme_constant_override("separation", 10); lcol.add_child(brow)      # 왼쪽 장 아래(오른쪽 장은 퍽이 많아 밀려남)
	var gb = _seal(btn("시작%s" % (" (퍽 %d)" % pay if pay > 0 else ""), go)); gb.custom_minimum_size = Vector2(190, 44); brow.add_child(gb)
	var bb_ = _sbtn("돌아가기", func(): (_back_f.call() if _back_f != null else open_modes()), true, 13); bb_.size_flags_vertical = Control.SIZE_SHRINK_CENTER; brow.add_child(bb_)
	_focus_first()

func _rerender_g(f: Callable) -> void:
	var sv: int = scroll.scroll_vertical
	f.call()
	await get_tree().process_frame
	scroll.scroll_vertical = sv

var new_slot := 0
func open_new(slot_i := -1) -> void:
	if slot_i >= 0: new_slot = slot_i
	_no_title_grad(); _begin("new")
	box.add_child(h2("난이도"))
	box.add_child(lead("어느 정도의 시험을 치를까요? (%d번 칸에 저장돼요)" % (new_slot + 1)))
	var opts: Array = []
	for d in D.DIFFICULTIES: opts.append({icon = {t = "diff", id = d.id}, tag = "난이도", title = d.name, desc = d.desc, color = d.color, id = d.id})
	box.add_child(cards(opts, func(o): main.new_game(o.id, new_slot)))
	box.add_child(row([btn("돌아가기", func(): open_title(), true)]))
	_focus_first()

# ================= 스토리 첫 장면: 비명 → 조용한 학교 → 이름 =================
var intro_page := 0
func open_intro() -> void:
	intro_page = 2
	var test_run: bool = OS.get_cmdline_user_args().size() > 0 and OS.get_environment("FLOWONLY") == ""     # 개발용 촬영·테스트는 프롤로그 건너뜀
	if test_run: return
	if not bool(game.P.get("cut_pro", false)):
		open_prologue(); return
	_render_intro()
# 프롤로그 컷신(조작 없음): 끝나면(종이새 편지에 쫓겨 나온 뒤) 이름 장면
func open_prologue() -> void:
	hide_all(); cur = "cut"; root.visible = false
	var cl := CanvasLayer.new(); cl.layer = 5; cl.name = "cutlayer"; add_child(cl)
	var cs := Cutscene.new(); cs.name = "cutscene"; cs.snd = main.snd; cl.add_child(cs)
	cs.tree_exited.connect(func(): if is_instance_valid(cl): cl.queue_free())
	cs.play(Cutscene.PROLOGUE, display, func():
		game.P.cut_pro = true; main.snd.music("town")
		intro_page = 2; _render_intro())
func _intro_clear() -> void:
	var o = root.get_node_or_null("introlay")
	if o: root.remove_child(o); o.queue_free()
# 말풍선: 굵은 테두리 흰 풍선 + 꼬리. side: 1 = 화면 오른쪽 밖에서 들리는 소리(기울고 흔들림), -1 = 내 혼잣말(왼쪽)
func _bubble(lay: Control, t: String, fs: int, side: int, pos: Vector2, shake: bool) -> Control:
	var pc = PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color("#fffaf0"); st.border_color = Color("#2a1406"); st.set_border_width_all(5)
	st.set_corner_radius_all(40); st.content_margin_left = 34; st.content_margin_right = 34; st.content_margin_top = 18; st.content_margin_bottom = 22
	st.shadow_color = Color(0, 0, 0, .45); st.shadow_size = 10
	pc.add_theme_stylebox_override("panel", st)
	var l = label(t, fs, Color("#2a1406"), display); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; pc.add_child(l)
	lay.add_child(pc); pc.reset_size(); pc.position = pos - pc.size / 2
	pc.pivot_offset = pc.size / 2; pc.rotation = deg_to_rad(-6.0 * side)
	# 꼬리(소리가 난 쪽을 가리킴)
	var tail = Polygon2D.new(); var w: float = pc.size.x; var h: float = pc.size.y
	var bx: float = w * (.78 if side > 0 else .22)
	tail.polygon = PackedVector2Array([Vector2(bx - 22, h - 6), Vector2(bx + 22, h - 6), Vector2(bx + 46 * side, h + 46)])
	tail.color = Color("#fffaf0"); pc.add_child(tail); tail.show_behind_parent = false
	var tl = Line2D.new(); tl.points = PackedVector2Array([Vector2(bx - 22, h - 4), Vector2(bx + 46 * side, h + 46), Vector2(bx + 22, h - 4)]); tl.width = 5; tl.default_color = Color("#2a1406"); pc.add_child(tl)
	pc.scale = Vector2(.2, .2); pc.modulate.a = 0.0
	var tw := create_tween(); tw.set_parallel(true)
	tw.tween_property(pc, "scale", Vector2.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pc, "modulate:a", 1.0, .15)
	if shake:
		var base: Vector2 = pc.position
		var sh := create_tween().set_loops(6)
		sh.tween_property(pc, "position", base + Vector2(7, -3), .05); sh.tween_property(pc, "position", base + Vector2(-6, 4), .05); sh.tween_property(pc, "position", base, .05)
	return pc
func _render_intro() -> void:
	_no_title_grad(); _begin("intro", .93 if intro_page < 2 else .62, BoxContainer.ALIGNMENT_END if intro_page < 2 else BoxContainer.ALIGNMENT_BEGIN)     # 이름 칸은 위쪽(휴대폰 글자판에 가리지 않게)
	_intro_clear()
	var vs := uvs()
	var lay = Control.new(); lay.name = "introlay"; lay.set_anchors_preset(Control.PRESET_FULL_RECT); lay.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(lay)
	var narr := func(t: String) -> Control:
		var l = label(t, 18, Color("#f3e6c8"), display); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(min(760.0, vs.x - 80), 0); l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		return l
	var next := func():
		main.snd.play("click"); intro_page += 1; _render_intro()
	match intro_page:
		2:
			# 이름 정하기: 게임 안 한글 글자판(휴대폰 글자판을 쓰지 않음 — 가로 화면에서 화면을 덮거나 검은 화면으로 멈추던 문제)
			var card = PanelContainer.new(); card.add_theme_stylebox_override("panel", panel_box(Vector4(20, 10, 20, 12))); card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var cv = VBoxContainer.new(); cv.add_theme_constant_override("separation", 6); card.add_child(cv)
			var hl_ = label("학생증의 이름 칸이 비어 있다. 이제부터 쓸 이름은…", 15, GOLD, display); hl_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; cv.add_child(hl_)
			var pad := HangulPad.new()
			var kw: float = clamp(min((vs.x - 120.0) / 11.5, (vs.y - 170.0) / 5.2), 30.0, 52.0)
			pad.setup(String(game.P.get("name", "세린")) if String(game.P.get("name", "")) != "견습생" else "세린", display,
				["세린", "카일", "엘라", "로웬", "미르", "하랑", "이브", "테오", "루아", "다온", "벨라", "시온"], kw)
			cv.add_child(pad)
			var done := func(_t = ""):
				if pad.has_meta("done"): return
				var nm: String = pad.text.strip_edges()
				if nm == "": return
				pad.set_meta("done", true)
				game.P.name = nm.left(12)
				for n in get_children():        # 혹시 남은 컷신 막이 있으면 치움
					if n is CanvasLayer and String(n.name).begins_with("cutlayer"): n.queue_free()
				_intro_clear(); hide_all(); game.P.tut = 1; game.set_state("play"); main.hud.build_buttons()
				game.tip(game.tut_move_text(), 99.0); game.P.tutf = {move = 1}; game.save()
				print("FLOW name done state=", game.G.state)
			pad.submitted.connect(done)
			var ok = btn("이 이름으로 할게요", done); ok.custom_minimum_size = Vector2(200, 40); ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			ok.set_meta("def", true)
			cv.add_child(ok)
			box.add_child(card); _focus_first(); return
	var nb = btn("▶ 계속", next); nb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; nb.custom_minimum_size = Vector2(180, 46); box.add_child(nb)
	# 화면 아무 데나 눌러도 다음으로
	var tap = Button.new(); tap.flat = true; tap.set_anchors_preset(Control.PRESET_FULL_RECT); tap.focus_mode = Control.FOCUS_NONE; tap.pressed.connect(next)
	for k in ["normal", "hover", "pressed", "focus"]: tap.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	lay.add_child(tap); lay.mouse_filter = Control.MOUSE_FILTER_PASS
	_focus_first()

# 루멘 교수(튜토리얼): 첫 마법 배우기 — 네 가지 마법 구슬이 떠 있고, 하나를 누르면 교수가 설명 → "이 마법으로 할래요" → 배웠다!
const BOLT_SAY := {
	arcane = "매직 볼트. 기본 중의 기본일세. 가볍고 곧아서, 마나가 가장 적게 들지.",
	fire = "파이어 볼트. 맞은 상대를 태운다네. 학교는 태우지 말게.",
	storm = "라이트닝 볼트. 가장 빠르지만 제멋대로일세. 세게도, 약하게도 맞지.",
	frost = "아이스 볼트. 맞은 상대가 느려진다네. 차분한 아이에게 잘 맞지."}
func open_bolt_pick(sel := "", learned := false) -> void:
	_no_title_grad(); _begin("first", .72, BoxContainer.ALIGNMENT_END)
	var vs := uvs(); var stage := Control.new(); stage.custom_minimum_size = Vector2(min(860.0, vs.x - 40), max(150.0, vs.y - 236)); stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(stage)
	var ids: Array = [sel] if learned else D.PRIM_ORDER
	var gap: float = stage.custom_minimum_size.x / float(ids.size())
	for i in ids.size():
		var id: String = ids[i]; var on := id == sel; var col := Color({arcane = "#a06cff", fire = "#ff7a2a", storm = "#3f8cff", frost = "#6fd6ff"}[id])
		var r: float = min(stage.custom_minimum_size.y * (.78 if learned else (.66 if on else .52)), 190.0 if learned else 150.0)
		var c := Vector2(gap * (i + .5), stage.custom_minimum_size.y * .46)
		var hold := Control.new(); hold.position = c; stage.add_child(hold); hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gl := TextureRect.new(); gl.texture = World.glow_tex(); gl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; gl.size = Vector2.ONE * r * 2.1; gl.position = -gl.size / 2; gl.modulate = Color(col, .85 if on else .4)
		gl.mouse_filter = Control.MOUSE_FILTER_IGNORE; var am := CanvasItemMaterial.new(); am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; gl.material = am; hold.add_child(gl)
		var b := TextureButton.new(); b.texture_normal = load(icon_path({t = "el", el = id})); b.ignore_texture_size = true; b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.size = Vector2.ONE * r; b.position = -b.size / 2; hold.add_child(b)
		if sel != "" and not on: b.modulate = Color(.72, .7, .78)
		var nl := label(D.RPG_BOLT[id].name, 17 if on else 15, GOLD if on else INK, display); nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; nl.size = Vector2(gap, 24)
		nl.position = Vector2(gap * i, min(c.y + r / 2 + 8, stage.custom_minimum_size.y - 26)); stage.add_child(nl)
		var tw := hold.create_tween().set_loops()        # 둥실둥실
		tw.tween_property(hold, "position:y", c.y - 6, 1.1 + i * .13).set_trans(Tween.TRANS_SINE); tw.tween_property(hold, "position:y", c.y + 4, 1.1 + i * .13).set_trans(Tween.TRANS_SINE)
		if learned:
			b.disabled = true; hold.scale = Vector2.ONE * .3
			hold.create_tween().tween_property(hold, "scale", Vector2.ONE, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			b.focus_mode = Control.FOCUS_ALL
			if on or (sel == "" and i == 0): b.set_meta("def", true)
			b.focus_entered.connect(func(): gl.modulate.a = 1.0); b.focus_exited.connect(func(): gl.modulate.a = .85 if on else .4)
			b.pressed.connect(func(): main.snd.play({arcane = "arcane", fire = "fire", storm = "bolt_storm", frost = "bolt_frost"}[id]); open_bolt_pick(id))
	var say := "마음이 가는 걸로 하나 골라 보게. 눌러 보면 어떤 마법인지 말해 주지."
	if sel != "": say = BOLT_SAY[sel]
	if learned: say = "합격일세. 처음인데 손끝이 아주 곧군. 나머지 마법은 차차 스킬 책에서 배우게."
	var TW: float = min(780.0, vs.x - 40)
	var tb := PanelContainer.new(); tb.add_theme_stylebox_override("panel", panel_box(Vector4(20, 14, 20, 14))); tb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; tb.custom_minimum_size = Vector2(TW, 150)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); tb.add_child(h)
	var por := _portrait({id = "guide", name = "루멘 교수"}); por.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(por)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 6); h.add_child(v)
	if learned: v.add_child(label("%s · %s 배웠다!" % [String(game.P.get("name", "견습생")), D.RPG_BOLT[sel].name + "를"], 18, GOLD, display))
	else:
		var np := PanelContainer.new(); np.add_theme_stylebox_override("panel", inset_box(Vector4(12, 3, 12, 3))); np.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; np.add_child(label("루멘 교수", 15, GOLD, display)); v.add_child(np)
	var tx := label(say, 15); tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tx.custom_minimum_size = Vector2(0, 44); tx.size_flags_vertical = Control.SIZE_EXPAND_FILL; tx.vertical_alignment = VERTICAL_ALIGNMENT_TOP; v.add_child(tx)
	var rr := HBoxContainer.new(); rr.alignment = BoxContainer.ALIGNMENT_END; rr.custom_minimum_size.y = 40; v.add_child(rr)
	if learned:
		var ok := btn("다녀올게요", func():
			hide_all(); game.P.tut = 2; game.set_state("play"); main.hud.build_buttons()
			game.tip("%s를 배웠어요! 이제 정문으로 나가 첫 수업에 가요" % D.RPG_BOLT[sel].name, 6.0); game.save())
		ok.set_meta("def", true); rr.add_child(ok)
	elif sel != "":
		rr.add_child(btn("이 마법으로 할래요", func():
			var P = game.P
			P.prim[sel] = 1; P.active = sel; P.rp["prim:" + sel] = 1; game.recalc()
			main.snd.play("levelup"); open_bolt_pick(sel, true)))
	box.add_child(tb); _focus_first()

func open_first() -> void:      # 1) 이름 → 2) 첫 마법(한 화면에 다 넣으면 카드가 잘림)
	_no_title_grad(); _begin("first")
	box.add_child(h2("이름 정하기"))
	box.add_child(hlead("탑에 들어가기 전에 이름을 정해요. 이름은 세이브 칸에 표시돼요."))
	var nr = HBoxContainer.new(); nr.alignment = BoxContainer.ALIGNMENT_CENTER
	var le := HangulPad.new()
	le.setup(String(game.P.get("name", "세린")), display, ["세린", "카일", "엘라", "로웬", "미르", "하랑", "이브", "테오", "루아", "다온", "벨라", "시온"], 34.0)
	nr.add_child(le); box.add_child(nr)
	box.add_child(row([btn("이 이름으로 할게요", func(): _open_first_magic(le.text)), btn("조금 더 둘러볼게요", func(): main.first_back(), true)]))
	_focus_first()

func _open_first_magic(nm: String) -> void:
	_no_title_grad(); _begin("first")
	box.add_child(h2("첫 마법"))
	box.add_child(hlead("시험에 가져갈 첫 마법을 고르세요."))
	var opts: Array = []
	for id in D.PRIM_ORDER:
		var d: Dictionary = D.PRIMARIES[id]; opts.append({icon = {t = "el", el = id}, tag = "첫 마법", title = d.name, desc = d.desc, color = d.color, id = id})
	box.add_child(cards(opts, func(o): hide_all(); game.pick_first(o.id, nm), 980.0))
	box.add_child(row([btn("이름 다시 정하기", func(): open_first(), true)]))
	_focus_first()

# ================= 레벨업 =================
# 뒤 화면 흐리게(레벨업 동안)
static var _blur: ShaderMaterial
static func blur_mat() -> ShaderMaterial:
	if _blur == null:
		var sh := Shader.new(); sh.code = """
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform float amt = 0.0;
uniform float dim = .35;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 3.2 * amt;
	vec3 c = vec3(0.0); float w = 0.0;
	for (int x = -3; x <= 3; x++) for (int y = -3; y <= 3; y++) {
		float k = exp(-float(x * x + y * y) / 8.0);
		c += texture(scr, SCREEN_UV + vec2(float(x), float(y)) * px).rgb * k; w += k;
	}
	COLOR = vec4(mix(c / w, vec3(.03, .02, .05), dim * amt), 1.0);
}
"""
		_blur = ShaderMaterial.new(); _blur.shader = sh
	return _blur

var lv_sel = null
var lv_busy := false
var lv_grid: Control = null
func _tw() -> Tween:
	var t := create_tween(); t.set_ignore_time_scale(true); return t

func open_level() -> void:
	_no_title_grad(); _begin("level", 0.0)
	lv_sel = null; lv_busy = false; re_idx = -1
	var bm := blur_mat(); bg.material = bm; bg.color = Color.WHITE
	bm.set_shader_parameter("amt", 0.0); _tw().tween_method(func(v): bm.set_shader_parameter("amt", v), 0.0, 1.0, .45)
	var G = game.G; var P = game.P
	box.add_child(h2("레벨 업 · Lv %d" % (P.lv - G.pendingLv + 1)))
	box.add_child(lead("남은 선택 %d번. 셋 중 하나를 익히세요." % G.pendingLv if G.pendingLv > 1 else "셋 중 하나를 익히세요."))
	var opts = game.build_options()
	for o in opts: o.big = true
	var grid := cards(opts, func(o): _lv_pick(o), 820.0); grid.name = "lvgrid"; lv_grid = grid
	box.add_child(grid)
	# 원작처럼 아래에서 천천히 떠오르며 나타난다(카드는 하나씩)
	var m: MarginContainer = scroll.get_node("m")
	var top0: int = m.get_theme_constant("margin_top")
	m.add_theme_constant_override("margin_top", top0 + 140); box.modulate.a = 0.0
	var t := _tw().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(func(v): m.add_theme_constant_override("margin_top", int(v)), float(top0 + 140), float(top0), .75)
	t.tween_property(box, "modulate:a", 1.0, .55)
	var i := 0
	for c in grid.get_children():
		c.modulate.a = 0.0
		_tw().tween_property(c, "modulate:a", 1.0, .45).set_delay(.18 + i * .12); i += 1
	_focus_first()

func _lv_pick(o: Dictionary) -> void:
	if lv_busy or lv_sel != null: return
	var grid = lv_grid
	if grid == null or not is_instance_valid(grid): return
	lv_sel = o
	main.snd.play("ok")
	var card: Control = null
	for c in grid.get_children():
		if c.get_meta("opt") == o: card = c
		else: _tw().tween_property(c, "modulate", Color(.55, .55, .6, .55), .25)
	if card == null:
		lv_sel = null; return
	# 살짝 울렁이며 커지고, 뒤로 은은한 반짝임
	card.pivot_offset = card.size / 2; card.z_index = 2
	var t := _tw().set_trans(Tween.TRANS_SINE)
	t.tween_property(card, "scale", Vector2(1.09, 1.09), .14).set_ease(Tween.EASE_OUT)
	t.tween_property(card, "scale", Vector2(1.03, 1.03), .12)
	t.tween_property(card, "scale", Vector2(1.06, 1.06), .1)
	t.tween_property(card, "scale", Vector2(1.05, 1.05), .1)
	var ft := _tw(); ft.tween_property(card, "modulate", Color(1.5, 1.42, 1.15), .1); ft.tween_property(card, "modulate", Color.WHITE, .35)
	var fl := ColorRect.new(); fl.set_anchors_preset(Control.PRESET_FULL_RECT); fl.color = Color(1, .9, .6, 0); fl.mouse_filter = Control.MOUSE_FILTER_IGNORE; fl.name = "lvflash"
	root.add_child(fl); root.move_child(fl, 1)
	var t2 := _tw(); t2.tween_property(fl, "color:a", .1, .12); t2.tween_property(fl, "color:a", 0.0, .45); t2.tween_callback(fl.queue_free)
	# 0.5초 뒤 "선택하시겠습니까?"
	await get_tree().create_timer(.5, true, false, true).timeout
	if lv_sel != o or cur != "level": return
	var bar = VBoxContainer.new(); bar.name = "lvconfirm"; bar.add_theme_constant_override("separation", 8); bar.modulate.a = 0.0
	var q = label("「%s」 — 선택하시겠습니까?" % o.title, 18, GOLD, display); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bar.add_child(q)
	var yes = btn("선택", func(): _lv_confirm(o)); var no = btn("다시 고르기", func(): _lv_cancel(), true)
	bar.add_child(row([yes, no])); box.add_child(bar)
	_tw().tween_property(bar, "modulate:a", 1.0, .35)
	await get_tree().process_frame
	if is_instance_valid(yes): yes.grab_focus()

func _lv_cancel() -> void:
	if lv_busy: return
	lv_sel = null
	var grid = lv_grid
	if grid and is_instance_valid(grid):
		for c in grid.get_children():
			_tw().tween_property(c, "modulate", Color.WHITE, .2); _tw().tween_property(c, "scale", Vector2.ONE, .2); c.z_index = 0
	var bar = box.get_node_or_null("lvconfirm")
	if bar: bar.queue_free()
	_focus_first()

func _lv_confirm(o: Dictionary) -> void:
	if lv_busy: return
	lv_busy = true
	main.snd.play("levelup")
	# 창 전체가 자연스럽게 사라지고, 흐림도 걷힌다
	var m: MarginContainer = scroll.get_node("m")
	var top0: int = m.get_theme_constant("margin_top")
	var bm := blur_mat()
	var t := _tw().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(box, "modulate:a", 0.0, .38)
	t.tween_method(func(v): m.add_theme_constant_override("margin_top", int(v)), float(top0), float(top0 - 50), .38)
	t.tween_method(func(v): bm.set_shader_parameter("amt", v), 1.0, 0.0, .38)
	await t.finished
	box.modulate.a = 1.0; bg.material = null; lv_busy = false; lv_sel = null
	hide_all(); main.slow_resume(); game.apply_option(o)

# ================= 일시정지 =================
func open_pause() -> void:
	_no_title_grad(); _begin("pause")
	var G = game.G; var P = game.P
	game.recalc()
	var bk := _book(); box.add_child(bk[0])
	var lp: VBoxContainer = bk[1]; var rp: VBoxContainer = bk[2]
	lp.add_child(_sec_title("지금 상태"))
	var sg = GridContainer.new(); sg.columns = 2; sg.add_theme_constant_override("h_separation", 18); sg.add_theme_constant_override("v_separation", 2); lp.add_child(sg)
	for kv in [["층", "%d / %d" % [G.floor, D.LAST_FLOOR] if G.floor else "마을 (다음 %d층)" % G.resume], ["난이도", game.diff_d().name], ["레벨", str(P.lv)],
		["생명", "%d / %d" % [ceili(P.hp), P.maxhp]], ["마나", "%d / %d" % [floori(P.mp), P.maxmp]], ["처치", str(G.kills)], ["금화", str(G.gold)]]:
		sg.add_child(label(kv[0], 13, MUTED)); sg.add_child(label(kv[1], 14, INK))
	lp.add_child(_sec_title("익힌 마법"))
	var li = GridContainer.new(); li.columns = 2; li.add_theme_constant_override("h_separation", 14); li.add_theme_constant_override("v_separation", 2); lp.add_child(li)
	var bx = func(v): return " (+%s)" % str(v) if v else ""
	var add = func(n: String, l: String):
		li.add_child(label(n, 13, INK)); li.add_child(label(l, 12, MUTED))
	for id in D.PRIM_ORDER:
		if P.prim[id]: add.call(game.bolt_name(id), "%d단계%s" % [P.prim[id], bx.call(P.bonus.prim.get(id, 0))])
	if P.fusion != null: add.call(D.FUSIONS[P.fusion].name, "융합")
	for s_ in D.SUBS:
		if P.es.get(s_.id, 0): add.call(s_.name, "%d단계%s" % [P.subs.get(s_.id, 0), bx.call(P.bonus.sub.get(s_.id, 0))])
	for id in P.secOrder: add.call(D.sec(id).name, "%d단계%s" % [P.sec[id], bx.call(P.bonus.sec.get(id, 0))])
	for s_ in D.PASSIVES:
		if P["pass"].get(s_.id, 0): add.call(s_.name, "%d단계" % P["pass"][s_.id])
	# 오른쪽 장: 큰 계속하기 + 메뉴(세로로 가지런히)
	rp.add_theme_constant_override("separation", 10)
	rp.add_child(_sec_title("잠시 쉬는 중"))
	var cont = _seal(btn("계속하기", func(): main.resume())); cont.custom_minimum_size = Vector2(min(300.0, rp.custom_minimum_size.x - 20), 56)
	cont.add_theme_font_override("font", display); cont.add_theme_font_size_override("font_size", 22)
	cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; rp.add_child(cont)
	var bagf = func():
		open_bag(); tab_ret = "pause"
	var setf = func():
		trade_bag = false; open_tab("settings"); tab_ret = "pause"
	var mapf = func():
		hide_all(); game.set_state("play"); open_map()
	var its: Array = [["가방", bagf], ["설정", setf]]
	if G.floor > 0: its.append(["지도", mapf])
	its.append(["처음 화면으로", func(): main.to_title()])
	for it in its:
		var b = _sbtn(it[0], it[1], false, 15); b.custom_minimum_size = Vector2(min(240.0, rp.custom_minimum_size.x - 60), 40); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rp.add_child(b)
	if main.hud.pad_on: box.add_child(hlead("START 계속하기 · SELECT 가방 · L3 지도 · B 닫기"))
	_focus_first()

# ================= 탑 문(웨이포인트) =================
func open_gate() -> void:
	_no_title_grad(); _begin("gate", .7)
	var G = game.G
	box.add_child(h2(("어디로 갈까요?" if game.story() else "어디서부터 오를까요?") if int(G.tier) == 0 else "%s · 어디서부터 오를까요?" % game.tier_name()))
	box.add_child(hlead("열어 둔 웨이포인트 층으로 바로 갈 수 있어요."))
	var items: Array = []
	var go = func(f):
		hide_all(); game.set_state("play"); game.enter_tower(f)
	var st: bool = game.story()
	var fn = func(f: int) -> String:
		if st and not D.story_area(f).is_empty(): return "%s %s" % [D.STORY_E1[D.story_area(f).ch].id, D.story_area(f).name]
		return "%d층" % f
	items.append(btn("이어서 · %s" % fn.call(G.resume), go.bind(G.resume)))
	var ws: Array = G.waypoints.duplicate(); ws.sort()
	for f in ws:
		if f == G.resume: continue
		items.append(btn("%s 웨이포인트" % fn.call(f), go.bind(f), true))
	box.add_child(row(items))
	if int(G.cowQ) == 1 and int(G.cowF) > 0:
		# 괴생물이 나타난 층: 혼자 붉게 빛난다
		var cb = btn("%d층 · 정체 모를 기운" % int(G.cowF), go.bind(int(G.cowF)))
		var cs = btn_sb(false); cs.bg_color = Color(.55, .12, .1); cs.border_color = Color(1, .55, .4); cs.set_border_width_all(2); cs.shadow_color = Color(1, .3, .2, .7); cs.shadow_size = 14
		for k in ["normal", "hover", "pressed"]: cb.add_theme_stylebox_override(k, cs)
		cb.add_theme_color_override("font_color", Color(1, .92, .85))
		var hb = row([cb]); box.add_child(hb)
		var tw := cb.create_tween().set_loops()
		tw.tween_property(cb, "modulate", Color(1.35, 1.1, 1.0), .7); tw.tween_property(cb, "modulate", Color(1, 1, 1), .7)
	var backf = func():
		hide_all(); game.set_state("play")
	box.add_child(row([btn("돌아가기", backf, true)]))
	_focus_first()

# ================= 끝 =================
func open_end() -> void:
	_no_title_grad(); _begin("end")
	var G = game.G; var P = game.P; var win: bool = game.end_win
	if G.get("grave") != null:
		var gv: Dictionary = G.grave; game.grave_finish()
		box.add_child(h2("웨이브 %d에서 쓰러졌습니다" % gv.wave))
		box.add_child(stats([["묘지", "%s · %s" % [Game.GRAVE_MAPS[gv.map].name, Game.GRAVE_DIFFS[gv.diff].name]], ["캐릭터", Game.grave_char(gv.char).name], ["레벨", P.lv], ["처치", G.kills], ["얻은 묘지 금화", gv.get("earned", 0)]]))
		box.add_child(row([btn("묘지로 돌아가기", func(): hide_all(); game.start_grave_town(); main.hud.build_buttons()), btn("처음 화면으로", func(): main.to_title(false), true)]))
		_focus_first(); return
	var here: String = String(D.story_area(G.floor).get("name", "%d층" % G.floor)) if P.get("mode", "tower") == "rpg" else "%d층" % G.floor
	box.add_child(h2(("%s 정복!" % game.tier_name()) if win else "쓰러졌어요…"))
	if win and int(G.tier) < 2 and int(G.tierMax) > int(G.tier):
		var nt = label("%s 단계가 열렸어요 · 몬스터 레벨이 %d층부터 다시 시작돼요" % [game.tier_name(int(G.tier) + 1), 101 + 100 * int(G.tier)], 17, Color(D.TIERS[int(G.tier) + 1].color), display)
		nt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(nt)
	box.add_child(lead("흑마법사 벨로르를 물리치고 탑을 되찾았어요." if win else "%s에서 정신을 잃었어요. 교수님들이 마을로 데려와 줘요. %s" % [here, "이번에는 금화를 잃지 않았어요(1장)." if game.death_loss() == 0 and G.gold > 0 else ("들고 있던 금화 %d은 잃어버려요." % game.death_loss() if G.gold > 0 else "")]))
	box.add_child(stats([["쓰러진 곳" if not win else "도달한 층", here], ["레벨", P.lv], ["처치", G.kills], ["금화", G.gold]]))
	var items: Array = []
	if not win and G.sb == null: items.append(btn("마을에서 다시 일어나기", func():
		hide_all(); game.revive()))
	if win:
		var nxt: int = int(G.tier) + 1
		if nxt <= 2 and int(G.tierMax) >= nxt:
			var gonext = func():
				hide_all(); game.switch_tier(nxt); main.hud.build_buttons()
			items.append(btn("%s 시작" % game.tier_name(nxt), gonext))
		var gotown = func():
			hide_all(); game.go_town(false); main.hud.build_buttons()
		items.append(btn("마을로 돌아가기", gotown, true))
	else: items.append(btn("처음 화면으로", func(): main.to_title(false), true))
	box.add_child(row(items))
	_focus_first()

# ================= 대화·상점 =================
# 긴 대사는 문장 단위로 잘라 여러 장으로(창 크기는 그대로)
func audit_overflow(tag: String) -> void:
	var bad: Array = []
	_audit(root, bad)
	for b in bad: print("OVERFLOW ", tag, " | ", b)
func _audit(n: Node, bad: Array) -> void:
	for c in n.get_children():
		if c is CanvasItem and not c.is_visible_in_tree(): continue
		if c is Label or c is Button:
			var r: Rect2 = c.get_global_rect()
			var txt: String = c.text
			if txt != "":
				# 글자가 칸보다 넓은지
				var f: Font = c.get_theme_font("font"); var fs: int = c.get_theme_font_size("font_size")
				var tw: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				var inner: float = r.size.x
				if c is Button:
					var sb_: StyleBox = c.get_theme_stylebox("normal"); inner -= sb_.get_margin(SIDE_LEFT) + sb_.get_margin(SIDE_RIGHT)
				if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF: tw = 0
				if tw > inner + 2: bad.append("'%s' 글자 %d > 칸 %d" % [txt, int(tw), int(inner)])
				# 가장 가까운 책장·스크롤 칸 밖으로 나가는지
				var p := c.get_parent()
				while p != null and not (p is ScrollContainer) and p != root: p = p.get_parent()
				if p is ScrollContainer:
					var pr: Rect2 = p.get_global_rect().grow(2)
					if not pr.encloses(r): bad.append("'%s' 칸 밖으로 나감 (%d,%d %dx%d)" % [txt, int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)])
				var vr := Rect2(root.get_global_rect().position, uvs())
				if not vr.grow(1).encloses(r): bad.append("'%s' 화면 밖 (%d,%d %dx%d)" % [txt, int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)])
		_audit(c, bad)

func _paginate(lines: Array, maxc: int) -> Array:
	var out: Array = []
	for ln in lines:
		var s := String(ln)
		if s.length() <= maxc: out.append(s); continue
		var cur := ""
		var parts := s.replace(". ", ".|").replace("? ", "?|").replace("! ", "!|").split("|")
		for p in parts:
			if cur != "" and (cur + " " + p).length() > maxc:
				out.append(cur); cur = p
			else: cur = p if cur == "" else cur + " " + p
		if cur != "": out.append(cur)
	return out

func open_talk(n) -> void:
	_no_title_grad(); talk_npc = n; talk_page = 0; talk_plain = false; game.set_state("talk"); _render_talk()

func _render_talk() -> void:
	_begin("talk", .45, BoxContainer.ALIGNMENT_CENTER)
	var n = talk_npc
	var ckey: String = game.cow_talk_key() if n.id == "guide" else ""
	var lines: Array = n.lines if n.has("lines") else (D.TALK[ckey] if ckey != "" else D.TALK[n.id])
	if n.id == "guide" and game.P.mode == "grave":
		lines = ["묘지에 가려고? 그 몸으로는 금방 쓰러질 거야. 내 마법을 빌려 줄 테니, 누구의 힘을 빌릴지 골라 보렴."]
	var tutl: bool = n.id == "guide" and game.story() and int(game.P.get("tut", 99)) == 1
	if tutl:
		lines = ["왔군. 얼굴빛이 한결 낫구먼. {이름}… 좋은 이름일세.",
			"나는 루멘 교수. 이 학교에 제일 오래 있었지. 고양이인 건 신경 쓰지 말게. 변신술 시범을 보이다 안 풀렸어. 흔한 일이지.",
			"어디서 왔는지는 묻지 않겠네. 말하고 싶을 때 하게. …자네를 보니, 옛 제자가 떠오르는구먼. 아닐세. 늙은이 혼잣말이야.",
			"곧 정문 밖 공터에서 첫 수업이 있네. 몸이 괜찮으면 가 보게.",
			"다만 가는 길이 위험할 수도 있으니, 그 전에 마법 하나만 가르쳐 주지."]
	elif n.id == "guide" and ckey == "" and game.story():
		var sl = Story.at(Story.LUMEN, game.story_stage()) if game.lesson() >= 2 else Story.MORNING_LUMEN
		if sl != null: lines = sl
	var qq: Dictionary = {} if tutl or talk_plain else game.q_of(n.get("name", ""))
	if not qq.is_empty():
		var qs: int = game.q_state(qq.id)
		if game.q_ready(qq): lines = qq.end
		elif qs == 0: lines = qq.ask
		else: lines = ["%s  (%s %d/%d)" % [qq.mid, qq.goal, game.q_count(qq), int(qq.n)]]
	if game.story(): lines = lines.map(func(l): return String(l).replace("{이름}", String(game.P.get("name", "견습생"))))
	if n.id != "shop" and n.id != "smith": box.alignment = BoxContainer.ALIGNMENT_END
	var vs := uvs(); var TW: float = min(780.0, vs.x - 40); var TH := 150.0
	lines = _paginate(lines, int((TW - 200.0) / 15.5 * 3 * .85))
	var tb = PanelContainer.new(); var st = panel_box(Vector4(20, 14, 20, 14))
	tb.add_theme_stylebox_override("panel", st); tb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tb.custom_minimum_size = Vector2(TW, TH)
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 16); tb.add_child(h)
	var por = _portrait(n); por.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(por)
	var v = VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 6); h.add_child(v)
	var np = PanelContainer.new(); np.add_theme_stylebox_override("panel", inset_box(Vector4(12, 3, 12, 3))); np.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	np.add_child(label(n.name, 15, GOLD, display)); v.add_child(np)
	# 글 칸은 높이 고정(글 양과 상관없이 창 크기 같음)
	var tx = label(lines[min(talk_page, lines.size() - 1)], 15); tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size = Vector2(0, 62); tx.size_flags_vertical = Control.SIZE_EXPAND_FILL; tx.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tx.max_lines_visible = 3; tx.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(tx)
	var btns: Array = []
	if n.id == "shop":
		_render_trade(); return
	if n.id == "smith":
		_render_enhance(); return
	if n.id == "guide" and game.P.mode == "grave":
		v.add_child(row([btn("마법 빌리기 (묘지 준비)", func(): open_grave_lobby(func(): hide_all(); game.set_state("play"))), btn("그만 들을게요", close_talk, true)]))
		_focus_first(); return
	if false:
		tx.text = "%s (가진 금화 %d)" % [lines[0], game.G.gold]
		var g = GridContainer.new(); g.columns = 2 if uvs().x > 1000 else 1
		g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8)
		for it in D.SHOP:
			var p = PanelContainer.new(); p.add_theme_stylebox_override("panel", inset_box(Vector4(12, 9, 12, 9))); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var r = HBoxContainer.new(); r.add_theme_constant_override("separation", 10); p.add_child(r)
			var ic = TextureRect.new(); ic.texture = load("res://ui/item_%s.png" % it.id); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.custom_minimum_size = Vector2(34, 34); r.add_child(ic)
			var nv = VBoxContainer.new(); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nv.add_theme_constant_override("separation", 0); r.add_child(nv)
			nv.add_child(label(it.name, 14)); nv.add_child(label("%s · %d/%d개" % [it.desc, game.P.pot.get(it.id, 0), game.pot_max(it.id)], 12, MUTED))
			var b = btn("금화 %d" % game.shop_price(it.id), func():
				game.buy(it.id); _render_talk())
			b.add_theme_font_size_override("font_size", 13); b.add_theme_stylebox_override("normal", _small(btn_box(false)))
			b.disabled = game.G.gold < game.shop_price(it.id) or game.P.pot.get(it.id, 0) >= game.pot_max(it.id)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			r.add_child(b); g.add_child(p)
		v.add_child(g)
		btns.append(btn("그만 볼게요", close_talk))
	else:
		if talk_page < lines.size() - 1:
			if not tutl: btns.append(btn("그만 들을게요", close_talk, true))
			var nb = btn("다음", func():
				talk_page += 1; _render_talk())
			nb.set_meta("def", true); btns.append(nb)
		else:
			game.G.talkSeen[n.id] = 1
			if game.story() and qq.is_empty() and not tutl: game.G.talkSeen[game.talk_key(n)] = 1
			if not qq.is_empty():
				if game.q_ready(qq):
					btns.append(btn("받을게", func(): game.q_finish(qq); talk_plain = true; close_talk()))
				elif game.q_state(qq.id) == 0:
					btns.append(btn("다른 얘기", func(): talk_plain = true; talk_page = 0; _render_talk(), true))
					var ab = btn("맡을게", func(): game.q_accept(qq); close_talk()); ab.set_meta("def", true); btns.append(ab)
				else:
					btns.append(btn("다른 얘기", func(): talk_plain = true; talk_page = 0; _render_talk(), true))
					btns.append(btn("응, 다녀올게", close_talk))
			elif tutl:
				btns.append(btn("배울래요", func(): talk_npc = null; open_bolt_pick()))
			elif ckey == "cow_q" or ckey == "cow_open":
				btns.append(btn("알겠습니다", func():
					game.cow_talk_done(ckey); close_talk()))
			else: btns.append(btn("알겠습니다", close_talk))
	var rr = HBoxContainer.new(); rr.alignment = BoxContainer.ALIGNMENT_END; rr.add_theme_constant_override("separation", 10)
	for b in btns: rr.add_child(b)
	v.add_child(rr)
	box.add_child(tb)
	_focus_first()

# ---------------- 거래창(상인 미라) ----------------
# 칸 제목: 금빛 글씨 + 잉크 구분선
func _sec_title(t: String) -> Control:
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 0)
	var l = label(t, 15, GOLD, display); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	var dv = TextureRect.new(); dv.texture = v2tex("divider_ink"); dv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; dv.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dv.custom_minimum_size = Vector2(0, 12); dv.modulate = Color(1, 1, 1, .8); v.add_child(dv)
	return v
# 값 버튼: 폭을 맞춰 오른쪽 줄이 가지런하게
func _price_btn(t: String, fn: Callable, off: bool) -> Button:
	var b = btn(t, fn); b.add_theme_font_size_override("font_size", 13); b.add_theme_font_override("font", num if num else display)
	for st in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(st, _small(btn_box(false, -.3 if st == "disabled" else 0.0)))
	b.disabled = off; b.custom_minimum_size = Vector2(104, 34); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b
# 물건 한 줄: 소켓 안 그림 · 이름/설명 · 값 버튼 (어두운 칸 안)
func _shop_row(tex: Texture2D, title: String, tcol: Color, desc: String, b: Button) -> Control:
	var p = PanelContainer.new(); p.add_theme_stylebox_override("panel", inset_box(Vector4(8, 4, 8, 4)))
	var r = HBoxContainer.new(); r.add_theme_constant_override("separation", 10); p.add_child(r)
	var sk = Panel.new(); var ss := StyleBoxTexture.new(); ss.texture = v2tex("bk_slot"); sk.add_theme_stylebox_override("panel", ss)
	sk.custom_minimum_size = Vector2(40, 40); sk.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic = TextureRect.new(); ic.texture = tex; ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(7, 7); ic.size = Vector2(26, 26); ic.mouse_filter = Control.MOUSE_FILTER_IGNORE; sk.add_child(ic); r.add_child(sk)
	var nv = VBoxContainer.new(); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nv.alignment = BoxContainer.ALIGNMENT_CENTER; nv.add_theme_constant_override("separation", 1); r.add_child(nv)
	var tl = label(title, 14, tcol); tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nv.add_child(tl)
	if desc != "":
		var dl = label(desc, 11, MUTED); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nv.add_child(dl)
	r.add_child(b)
	return p

func _render_trade() -> void:
	_begin("talk", .72, BoxContainer.ALIGNMENT_CENTER)
	var G = game.G; var P = game.P
	var vs = uvs()
	var W: float = min(880.0, vs.x - 24)
	# 머리: 미라 초상 · 가게 이름 명판 + 한마디 · 가진 금화
	var head = HBoxContainer.new(); head.add_theme_constant_override("separation", 14); _center(head, W)
	var por = _portrait({id = "shop"}); por.custom_minimum_size = Vector2(68, 68); por.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(por)
	var hv = HBoxContainer.new(); hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hv.alignment = BoxContainer.ALIGNMENT_BEGIN; hv.add_theme_constant_override("separation", 10); head.add_child(hv)
	var pt = _plate_title("상인 미라의 가게", 280.0); pt.size_flags_vertical = Control.SIZE_SHRINK_CENTER; hv.add_child(pt)
	var say = PanelContainer.new(); say.add_theme_stylebox_override("panel", parch_box(Vector4(16, 6, 16, 6))); say.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; say.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	say.add_child(label(["어서 와요! 오늘 들어온 물건 좀 볼래요?", "탑 올라가기 전에 물약은 넉넉히 챙겨요.", "좋은 물건은 금방 나가요. 고민은 짧게!"][int(G.time / 7.0) % 3], 13, Color("#3a2414")))
	if vs.x >= 1100: hv.add_child(say)
	else: say.queue_free()
	var gp = PanelContainer.new(); gp.add_theme_stylebox_override("panel", inset_box(Vector4(14, 8, 14, 8))); gp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gv = VBoxContainer.new(); gv.add_theme_constant_override("separation", 0); gp.add_child(gv)
	var gt = label("가진 금화", 11, MUTED); gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gv.add_child(gt)
	var gl = label("%d" % G.gold, 17, Color("#ffd76a"), num if num else bold); gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gv.add_child(gl)
	gp.custom_minimum_size.x = 96; head.add_child(gp)
	# 판매·닫기도 머리 줄 오른쪽에(창이 한 화면에 들어오게)
	var obf = func():
		talk_npc = null; open_bag(true)
	var sell_b = _sbtn("물건 판매", obf, false, 14); sell_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; head.add_child(sell_b)
	var cl_b = _sbtn("닫기", close_talk, true, 14); cl_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; head.add_child(cl_b)
	box.add_child(head)
	var cols = HBoxContainer.new(); cols.add_theme_constant_override("separation", 12); _center(cols, W)
	# 왼쪽: 물약·주문서 · 가방·주머니 늘리기
	var left = PanelContainer.new(); left.add_theme_stylebox_override("panel", panel_box(Vector4(18, 16, 18, 16)))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL; left.size_flags_stretch_ratio = 1.0
	var lv = VBoxContainer.new(); lv.add_theme_constant_override("separation", 6); left.add_child(lv)
	lv.add_child(_sec_title("물약 · 주문서"))
	for it in D.SHOP:
		var bf = func():
			game.buy(it.id); _render_trade()
		var b := _price_btn("금화 %d" % game.shop_price(it.id), bf, G.gold < game.shop_price(it.id) or P.pot.get(it.id, 0) >= game.pot_max(it.id))
		lv.add_child(_shop_row(load("res://ui/item_%s.png" % it.id), it.name, INK, "%s · %d/%d개" % [it.desc, P.pot.get(it.id, 0), game.pot_max(it.id)], b))
	var sep = TextureRect.new(); sep.texture = v2tex("divider_ink"); sep.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sep.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sep.custom_minimum_size = Vector2(0, 10); sep.modulate = Color(1, 1, 1, .6); lv.add_child(sep)
	var bagf = func():
		game.buy_bag(); _render_trade()
	var bb := _price_btn("금화 %d" % D.bag_price(P.bagMax) if P.bagMax < D.BAG_LIMIT else "최대", bagf, P.bagMax >= D.BAG_LIMIT or G.gold < D.bag_price(P.bagMax))
	lv.add_child(_shop_row(load("res://ui/bag.png"), "가방 칸 늘리기 (+%d칸)" % D.BAG_STEP, INK, "지금 %d칸 · 최대 %d칸" % [P.bagMax, D.BAG_LIMIT], bb))
	var pmx: int = int(P.get("potMax", 5))
	var pouchf = func():
		game.buy_pouch(); _render_trade()
	var pb := _price_btn("금화 %d" % game.pouch_price() if pmx < 10 else "최대", pouchf, pmx >= 10 or G.gold < game.pouch_price())
	lv.add_child(_shop_row(load("res://ui/item_pothp.png"), "물약 주머니 늘리기 (+1개)", INK, "생명·마나 물약 각각 지금 %d개 · 최대 10개" % pmx, pb))
	cols.add_child(left)
	# 오른쪽: 오늘의 장비(마을에 올 때마다 바뀜)
	var right = PanelContainer.new(); right.add_theme_stylebox_override("panel", panel_box(Vector4(18, 16, 18, 16)))
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL; right.size_flags_stretch_ratio = 1.15
	var rv = VBoxContainer.new(); rv.add_theme_constant_override("separation", 6); right.add_child(rv)
	rv.add_child(_sec_title("오늘의 장비 (마을에 올 때마다 바뀜)"))
	if G.shop.is_empty(): rv.add_child(label("오늘 물건은 다 팔렸어요.", 13, MUTED))
	for i in G.shop.size():
		var it = G.shop[i]
		var ms: Array = []
		for m in it.mods: ms.append(D.mod_text(m))
		var bif = func():
			game.buy_item(i); _render_trade()
		var b := _price_btn("금화 %d" % it.price, bif, G.gold < it.price)
		rv.add_child(_shop_row(load(gear_path(it)), "%s · %s %s" % [it.name, D.RAR[it.rar].name, D.slot_name(it.slot)], Color(D.RAR[it.rar].color), " · ".join(ms), b))
	cols.add_child(right)
	box.add_child(cols)

	_focus_first()

# ---------------- 강화(카엘 교수 · 마법진) ----------------
var enh_sel = null      # {from, i|slot}
var enh_msg := ""
func _enh_items() -> Array:
	var P = game.P; var out: Array = []
	for k in D.SLOTS:
		if D.can_enhance(P.eq[k]): out.append({from = "eq", slot = k, i = -1, it = P.eq[k]})
	for i in P.bag.size():
		if D.can_enhance(P.bag[i]): out.append({from = "bag", slot = "", i = i, it = P.bag[i]})
	return out

func _render_enhance() -> void:
	_begin("talk", .72, BoxContainer.ALIGNMENT_CENTER)
	var P = game.P
	var vs = uvs()
	var W: float = min(880.0, vs.x - 24)
	var head = HBoxContainer.new(); head.add_theme_constant_override("separation", 14); _center(head, W)
	var por = _portrait({id = "smith"}); por.custom_minimum_size = Vector2(68, 68); por.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(por)
	var hv = HBoxContainer.new(); hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(hv)
	var pt = _plate_title("카엘 교수의 강화 마법진", 430.0); pt.size_flags_vertical = Control.SIZE_SHRINK_CENTER; hv.add_child(pt)
	var gp = PanelContainer.new(); gp.add_theme_stylebox_override("panel", inset_box(Vector4(14, 8, 14, 8))); gp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gv = VBoxContainer.new(); gv.add_theme_constant_override("separation", 0); gp.add_child(gv)
	var gt = label("강화석", 11, MUTED); gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gv.add_child(gt)
	var gl = label("%d" % int(P.get("stones", 0)), 17, Color("#5a8fc8"), num if num else bold); gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gv.add_child(gl)
	gp.custom_minimum_size.x = 96; head.add_child(gp)
	var closef = func():
		enh_sel = null; enh_msg = ""; close_talk()
	var cl_b = _sbtn("닫기", closef, true, 14); cl_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; head.add_child(cl_b)
	box.add_child(head)
	var cols = HBoxContainer.new(); cols.add_theme_constant_override("separation", 12); _center(cols, W)
	var left = PanelContainer.new(); left.add_theme_stylebox_override("panel", panel_box(Vector4(18, 16, 18, 16))); left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lv = VBoxContainer.new(); lv.add_theme_constant_override("separation", 6); left.add_child(lv)
	lv.add_child(_sec_title("강화할 수 있는 장비"))
	var list := _enh_items()
	if list.is_empty(): lv.add_child(label("아직 유니크나 세트 장비가 없어요.", 13, MUTED))
	var sel_it = null
	for e in list:
		var issel: bool = enh_sel != null and enh_sel.from == e.from and enh_sel.slot == e.slot and enh_sel.i == e.i
		if issel: sel_it = e.it
		var r = HBoxContainer.new(); r.add_theme_constant_override("separation", 8)
		var ee = e
		var pickf = func():
			enh_sel = ee; enh_msg = ""; _render_enhance()
		r.add_child(_slot(e.it, "", issel, 44, pickf))
		var nv = VBoxContainer.new(); nv.add_theme_constant_override("separation", 0); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nv.add_child(label(iname(e.it), 14, Color(D.RAR[e.it.rar].color), bold))
		nv.add_child(label("%s · %s" % ["착용 중" if e.from == "eq" else "가방", D.slot_name(e.it.slot)], 11, MUTED))
		r.add_child(nv); lv.add_child(r)
	cols.add_child(left)
	var right = PanelContainer.new(); right.add_theme_stylebox_override("panel", panel_box(Vector4(18, 16, 18, 16))); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rv = VBoxContainer.new(); rv.add_theme_constant_override("separation", 6); right.add_child(rv)
	rv.add_child(_sec_title("강화 마법진"))
	if sel_it == null:
		var pk = label("왼쪽에서 장비를 고르세요.", 14, MUTED); pk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rv.add_child(pk)
		var tb = "성공률: " + " · ".join(D.ENH_RATE.map(func(x): return "%d%%" % x))
		var tl = label(tb, 12, MUTED); tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; rv.add_child(tl)
		var t2 = hl("한 번 성공할 때마다 옵션 +20%, 스킬 +1. 실패하면 강화석만 사라져요.", 12, MUTED); t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; rv.add_child(t2)
	else:
		var e: int = int(sel_it.get("enh", 0))
		rv.add_child(label(iname(sel_it), 17, Color(D.RAR[sel_it.rar].color), display))
		rv.add_child(label("지금 +%d  →  +%d" % [e, e + 1] if e < D.ENH_MAX else "최대 강화(+%d)" % D.ENH_MAX, 15, INK, bold))
		var now: Array = D.eff_mods(sel_it)
		var nxt_it = sel_it.duplicate(true); nxt_it.enh = e + 1
		var nxt: Array = D.eff_mods(nxt_it)
		for i in now.size():
			var hh = HBoxContainer.new(); hh.add_theme_constant_override("separation", 8)
			hh.add_child(label("• " + D.mod_text(now[i]), 13))
			if e < D.ENH_MAX and str(nxt[i].v) != str(now[i].v): hh.add_child(label("→ " + D.mod_text(nxt[i]), 13, GREEN))
			rv.add_child(hh)
		if e < D.ENH_MAX:
			rv.add_child(label("성공률 %d%% · 강화석 1개" % D.enh_rate(e), 15, Color("#bfe6ff"), bold))
			var go = func():
				var r: String = game.enhance(sel_it)
				match r:
					"ok":
						enh_msg = "성공! +%d가 되었다" % int(sel_it.enh); main.hud.show_toast("강화 성공 · %s" % iname(sel_it))
						game.ring(game.P.x, game.P.y, 6, 80, .6, "#9fc8ff"); game.burst(game.P.x, game.P.y, "#bfe6ff", 40, 200, .7, 3); game.rumble.emit(160, .6)
					"fail":
						enh_msg = "실패… 강화석이 부서졌다"; main.hud.show_toast("강화 실패"); game.rumble.emit(90, .4)
					"nostone": enh_msg = "강화석이 없어요"
				_render_enhance()
			var gb = btn("강화하기", go); gb.disabled = int(P.get("stones", 0)) <= 0
			rv.add_child(row([gb], false))
		if enh_msg != "": rv.add_child(label(enh_msg, 15, GREEN if enh_msg.begins_with("성공") else Color("#ff9a8a"), display))
	cols.add_child(right)
	box.add_child(cols)
	var tip = hl("강화석은 보스와 이름 붙은 유니크 몬스터가 낮은 확률로 떨어뜨려요.", 12, MUTED); tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(tip)
	_focus_first()

func _small(s: StyleBox) -> StyleBox:
	if s is FrameBox and s.tex.texture != null and s.tex.texture.resource_path.contains("bk_btn"):
		return s.with_pad(Vector4(16, 7, 16, 7))
	if s is FrameBox and s.tex.texture != null and s.tex.texture.resource_path.contains("btn_plate"):
		var nm: String = s.tex.texture.resource_path.get_file().get_basename()
		if not nm.ends_with("_s"): nm += "_s"
		var t: StyleBoxTexture = _v2tex(nm, 64, 40, 64, 40, s.tex.modulate_color)
		return FrameBox.new().setup(t, .25, Vector4(20, 8, 20, 8), 20.0)
	if s is FrameBox: return s.with_pad(Vector4(20, 8, 20, 8))
	var x = s.duplicate(); x.content_margin_left = 12; x.content_margin_right = 12; x.content_margin_top = 7; x.content_margin_bottom = 7; return x

func _portrait(n) -> Control:
	var c = Control.new(); c.custom_minimum_size = Vector2(84, 84); c.clip_contents = true
	var sf: String = n.get("face", "") if n.get("face", "") != "" else String({guide = "lumen", shop = "mira", smith = "kael"}.get(n.id, Story.FACE.get(n.get("name", ""), "")))
	if sf != "":      # 마을 사람: 둥근 얼굴
		c.custom_minimum_size = Vector2(110, 110); c.clip_contents = false
		var rt := TextureRect.new(); rt.texture = load("res://art/say_%s.png" % sf); rt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; rt.set_anchors_preset(Control.PRESET_FULL_RECT); rt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; c.add_child(rt); return c
	var bgp = ColorRect.new(); bgp.color = Color("#0e0b14"); bgp.size = Vector2(84, 84); c.add_child(bgp)
	var sp: String = n.get("spr", n.id)
	var face := ""
	if face != "" and Actor.art().has(face):
		# 새 손그림 초상(얼굴이 가운데 원 안에 그려져 있음)
		var ft = TextureRect.new(); ft.texture = load("res://art/%s.png" % face); ft.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ft.size = Vector2(84, 84); c.add_child(ft); return c
	var m: Dictionary = Actor.meta().get(sp, {})
	if m.has("fr"):
		var row_: int = int(m.anims.stance.row) + 6
		var f = m.fr[row_ * int(m.nf)]
		if f != null:
			var at = AtlasTexture.new(); at.atlas = load("res://assets/sprites/%s.png" % sp); at.region = Rect2(f[1], f[2], f[3], f[4])
			var hh: float = m.hgt * .6; var sc = 84.0 / hh
			var t = TextureRect.new(); t.texture = at; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			# 머리 부분이 보이게(웹 drawPortrait 와 같은 자리)
			var sx: float = m.anchor[0] - hh * .5; var sy: float = m.anchor[1] - m.hgt * 1.03
			t.position = Vector2((f[5] - sx) * sc, (f[6] - sy) * sc); t.size = Vector2(f[3] * sc, f[4] * sc)
			if n.has("tint"): t.modulate = Color(n.tint).lerp(Color.WHITE, .45)
			c.add_child(t)
	return c

func close_talk() -> void:
	talk_npc = null; hide_all(); game.set_state("play"); game.save()

# ================= 가방 =================
var trade_bag := false     # 상인 미라와 거래 중에 연 가방이면 팔기 가능
func open_bag(trading := false) -> void:
	if game.G == null: return
	trade_bag = trading; tab_ret = ""
	if main.hud.pad_on: want_key = "bag:0"
	bag_sel = null; open_tab("bag")

func _sel_item():
	if bag_sel == null: return null
	return game.P.bag[bag_sel.i] if bag_sel.from == "bag" else game.P.eq[bag_sel.slot]

func _slot(it, lb: String, sel: bool, sz: float, fn: Callable) -> Button:
	var b = Button.new(); b.custom_minimum_size = Vector2(sz, sz); b.focus_mode = Control.FOCUS_ALL
	var s := StyleBoxTexture.new(); s.texture = v2tex("bk_slot_on" if sel else "bk_slot")
	b.add_theme_stylebox_override("normal", s); b.add_theme_stylebox_override("hover", s); b.add_theme_stylebox_override("pressed", s)
	if it != null and String(it.rar) != "normal":
		# 등급 색은 안쪽 은은한 테두리로
		var rr = Panel.new(); var rs = sb(Color(0, 0, 0, 0), 6, Color(D.RAR[it.rar].color), 2); rs.border_color.a = .75
		rr.add_theme_stylebox_override("panel", rs); rr.position = Vector2(sz * .1, sz * .1); rr.size = Vector2(sz * .8, sz * .8); rr.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(rr)
	if it != null:
		var t = TextureRect.new(); t.texture = load(gear_path(it)); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = Vector2(sz * .08, sz * .06); t.size = Vector2(sz * .84, sz * .84); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(t)
	if lb != "" and it == null:
		var l = label(lb, 11, Color(.78, .7, .6, .7)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 0); l.size = Vector2(sz, sz); b.add_child(l)
	b.pressed.connect(func(): main.snd.play("click"))
	b.pressed.connect(fn)
	if sel: bag_sel_node = b
	return b

# 가방 자세히: 디아블로처럼 누른 칸 옆에 작고 반투명한 설명창(바깥을 누르면 닫힘, × 없음)
var bag_sel_node: Control = null
func _bag_popup(content: Control, hint_only: bool) -> void:
	var vs := uvs()
	var ov = Control.new(); ov.name = "bagpop"; ov.set_anchors_preset(Control.PRESET_FULL_RECT); ov.size = vs; ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hint_only:
		var pp = PanelContainer.new(); pp.add_theme_stylebox_override("panel", tip_box()); pp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pp.add_child(label("팔 물건을 가방에서 눌러 고르세요.", 13, INK)); ov.add_child(pp)
		content.queue_free(); root.add_child(ov)
		pp.reset_size(); pp.position = Vector2((vs.x - pp.size.x) / 2, vs.y - pp.size.y - 14 - main.hud.inset().b)
		return
	# 바깥 누르면 닫기(화면은 어둡게 하지 않음)
	var catcher = Control.new(); catcher.set_anchors_preset(Control.PRESET_FULL_RECT); catcher.size = vs; catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			bag_sel = null; _render_bag())
	ov.add_child(catcher)
	var pn = PanelContainer.new(); pn.add_theme_stylebox_override("panel", tip_box())
	content.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var W := 250.0
	for c in content.get_children():
		for l in (c.get_children() if c is VBoxContainer else [c]):
			if l is Label:
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = W - 24; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			elif l is HFlowContainer: l.alignment = FlowContainer.ALIGNMENT_CENTER
	content.custom_minimum_size = Vector2(W - 24, 0)
	pn.add_child(content); ov.add_child(pn)
	pn.modulate.a = 0.0
	root.add_child(ov)
	await get_tree().process_frame
	if not is_instance_valid(pn): return
	pn.reset_size()
	var ps: Vector2 = pn.size; var at := Vector2(vs.x / 2, vs.y / 2); var sz := Vector2.ZERO
	if is_instance_valid(bag_sel_node):
		var k := ui_scale()
		at = bag_sel_node.get_global_rect().position / k; sz = bag_sel_node.size
	# 칸 오른쪽에, 자리가 없으면 왼쪽에. 위아래는 화면 안으로
	var x: float = at.x + sz.x + 6
	if x + ps.x > vs.x - 8: x = at.x - ps.x - 6
	var y: float = clamp(at.y - 8, 8.0, vs.y - ps.y - 8)
	pn.position = Vector2(max(8.0, x), y)
	pn.modulate.a = 1.0

func _plainbtn(t: String, fn: Callable) -> Button:
	var b = Button.new(); b.text = t; b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", chip_box(false)); b.add_theme_stylebox_override("hover", chip_box(false, true)); b.add_theme_stylebox_override("pressed", chip_box(true))
	b.add_theme_font_override("font", body); b.add_theme_font_size_override("font_size", 13); b.add_theme_constant_override("outline_size", 0)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, P_INK)
	b.pressed.connect(func(): main.snd.play("click")); b.pressed.connect(fn)
	return b
static func chip_box(on: bool, hover := false) -> StyleBoxFlat:
	var t = StyleBoxFlat.new(); t.set_corner_radius_all(5)
	t.bg_color = Color(.85, .62, .25, .28) if on else Color(.45, .3, .15, .1 if hover else 0.0)
	t.set_border_width_all(1); t.border_color = Color(.55, .36, .16, .75) if on else Color(.45, .3, .15, .35 if hover else .22)
	t.content_margin_left = 10; t.content_margin_right = 10; t.content_margin_top = 4; t.content_margin_bottom = 5
	return t
static func tip_box() -> StyleBoxFlat:
	var t = StyleBoxFlat.new(); t.bg_color = Color(.02, .015, .03, .86); t.set_corner_radius_all(3)
	t.set_border_width_all(1); t.border_color = Color(.62, .5, .32, .75)
	t.content_margin_left = 12; t.content_margin_right = 12; t.content_margin_top = 9; t.content_margin_bottom = 10
	return t

func _render_bag() -> void:
	var keep_focus = ""
	var fo = get_viewport().gui_get_focus_owner()
	if fo and fo.has_meta("key"): keep_focus = fo.get_meta("key")
	if want_key != "":
		keep_focus = want_key; want_key = ""
	_begin("bag", .9, BoxContainer.ALIGNMENT_BEGIN)
	bag_sel_node = null
	game.recalc()
	var P = game.P; var G = game.G
	if trade_bag: box.add_child(_tradebar())
	# 화면 크기에 맞춰: 장비창 | 가방창 을 나란히, 자세히 보기는 밑(세로 여유가 있으면) 또는 옆
	var vs = uvs(); var ins: Dictionary = main.hud.inset()
	var bk := _book("" if trade_bag else "bag"); var lp: Control = bk[1]; var rp: Control = bk[2]
	var EW: float = lp.custom_minimum_size.x; var EH: float = lp.get_parent().size.y - 4
	var SL: float = clamp(EH / 6.2, 36.0, 52.0)          # 가방 칸 크기
	var cols: int = clampi(int((rp.custom_minimum_size.x + 5) / (SL + 5)), 4, 8)
	var IW: float = rp.custom_minimum_size.x
	var wrap = HBoxContainer.new(); wrap.add_theme_constant_override("separation", 10); wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# 왼쪽: 큰 장비창 — 뒤에 마법사 윤곽을 아주 옅게, 그 위에 7칸
	var ep = PanelContainer.new(); ep.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	ep.custom_minimum_size = Vector2(EW, EH)
	var lay = Control.new(); lay.custom_minimum_size = Vector2(EW, EH); ep.add_child(lay)
	lay.add_child(_silhouette(EW, EH))
	var tl = label("장비", 17, GOLD, display); tl.position = Vector2(12, 8); lay.add_child(tl)
	var POS := {amulet = Vector2(.5, .15), weapon = Vector2(.17, .38), cloak = Vector2(.83, .38), ring1 = Vector2(.17, .62), ring2 = Vector2(.83, .62), belt = Vector2(.5, .62), gloves = Vector2(.17, .86), boots = Vector2(.83, .86)}
	for k in D.SLOTS:
		var sz: float = clamp(EH / 5.6, 46.0, 58.0)
		var b = _slot(P.eq[k], "", bag_sel != null and bag_sel.from == "eq" and bag_sel.slot == k, sz, func():
			if _dbl("eq:" + k) and P.eq[k] != null:
				if game.unequip(k): bag_sel = null      # 두 번 누르면 벗기
				_render_bag(); return
			bag_sel = {from = "eq", slot = k}; _render_bag())
		if P.eq[k] == null:
			var ph = TextureRect.new(); ph.texture = load("res://ui/slot_%s.png" % ("ring" if k.begins_with("ring") else k)); ph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ph.position = Vector2(sz * .12, sz * .06); ph.size = Vector2(sz * .76, sz * .76); ph.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(ph)
		b.position = Vector2(POS[k].x * EW - sz / 2, POS[k].y * EH - sz / 2); b.set_meta("key", "eq:" + k); lay.add_child(b)
		b.focus_entered.connect(_pad_hover.bind("eq:" + k))
	wrap.add_child(ep)
	# 오른쪽: 가방창(칸은 상점에서 금화로 늘릴 수 있음)
	var ip = PanelContainer.new(); ip.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	ip.custom_minimum_size = Vector2(IW, EH)
	var c2 = VBoxContainer.new(); c2.add_theme_constant_override("separation", 6); ip.add_child(c2)
	var hh = HBoxContainer.new(); c2.add_child(hh)
	var bt = label("가방 %d/%d" % [P.bag.size(), P.bagMax], 17, GOLD, display); bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hh.add_child(bt)
	var ph_ = HBoxContainer.new(); ph_.add_theme_constant_override("separation", 8); c2.add_child(ph_)
	ph_.add_child(label("금화 %d · 강화석 %d" % [G.gold, int(P.get("stones", 0))], 13, Color("#ffd76a")))
	ph_.add_child(label("·", 13, MUTED))
	for pid in ["pothp", "potmp", "scroll"]:
		var ic_ = TextureRect.new(); ic_.texture = load("res://ui/item_%s.png" % pid); ic_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic_.custom_minimum_size = Vector2(22, 22); ph_.add_child(ic_)
		ph_.add_child(label("%d/%d" % [P.pot.get(pid, 0), game.pot_max(pid)], 13, INK))
	var gsc = ScrollContainer.new(); gsc.follow_focus = true; gsc.custom_minimum_size = Vector2(IW - 4, EH - 70); gsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bg_ = GridContainer.new(); bg_.columns = cols; bg_.add_theme_constant_override("h_separation", 5); bg_.add_theme_constant_override("v_separation", 5)
	for i in P.bagMax:
		var it = P.bag[i] if i < P.bag.size() else null
		var b = _slot(it, "", bag_sel != null and bag_sel.from == "bag" and bag_sel.i == i, SL, func():
			if i >= P.bag.size(): return
			if not trade_bag and _dbl("bag:%d" % i):
				# 두 번 누르면 바로 착용(반지는 빈 칸 또는 약한 쪽)
				var bi = P.bag[i]; var slot: String = bi.slot
				if slot == "ring":
					slot = "ring1" if P.eq.ring1 == null else ("ring2" if P.eq.ring2 == null else ("ring1" if Game.sum_score(P.eq.ring1) <= Game.sum_score(P.eq.ring2) else "ring2"))
				bag_sel = {from = "bag", i = i}; _equip(slot, true); return
			bag_sel = {from = "bag", i = i}; _render_bag())
		b.set_meta("key", "bag:%d" % i); bg_.add_child(b)
		b.focus_entered.connect(_pad_hover.bind("bag:%d" % i))
	gsc.add_child(bg_); c2.add_child(gsc)
	wrap.add_child(ip)
	# 자세히
	var dt = PanelContainer.new(); dt.custom_minimum_size = Vector2(230, 90); dt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; dt.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var dv = VBoxContainer.new(); dv.add_theme_constant_override("separation", 6); dt.add_child(dv)
	var it = _sel_item()
	if it == null and trade_bag:
		dv.add_child(label("물건 판매", 16, GOLD, display))
		dv.add_child(label("가방에서 팔 물건을 눌러 고르세요.", 14, INK))
		dv.add_child(hl("고른 뒤 [판매]를 누르면 값을 알려 드려요.", 13, MUTED))
	elif it == null:
		dv.add_child(label("착용 효과", 14, GOLD, display))
		var tot = {}
		for k in D.SLOTS:
			var e = P.eq[k]
			if e != null:
				for m in e.mods: tot[m.k] = tot.get(m.k, 0) + m.v
		var es = HFlowContainer.new(); es.add_theme_constant_override("h_separation", 12)
		if tot.is_empty(): es.add_child(label("착용한 장비가 없어요.", 12, MUTED))
		for k in tot.keys(): es.add_child(label(D.mod_text({k = k, v = snappedf(tot[k], .01)}), 13, INK))
		dv.add_child(es)
		var p = hl("아이템에 올리면 자세히 · A 로 바로 착용·벗기" if main.hud.pad_on else "아이템을 누르면 자세히, 두 번 누르면 바로 착용·벗기", 12, MUTED); dv.add_child(p)
		if not trade_bag: dv.add_child(hl("장비 판매는 마을의 상인 미라와 거래할 때만 돼요.", 12, MUTED))
	else:
		dv.add_child(label(iname(it), 16, Color(D.RAR[it.rar].color), display))
		var bname: String = String(it.get("bname", D.base(it.base).names[D.tier(int(it.lvl))]))
		dv.add_child(label("%s · %s · %s · %d층에서 발견" % [D.RAR[it.rar].name, bname, D.slot_name(it.slot), int(it.lvl)], 12, MUTED))
		var mcol: Color = Color("#ffe6b0") if it.rar == "unique" else (Color("#a8f0a8") if it.rar == "set" else INK)
		for m in D.eff_mods(it): dv.add_child(label(D.mod_text(m), 14, mcol))
		if int(it.get("enh", 0)) > 0: dv.add_child(label("강화 +%d (옵션 +%d%%, 스킬 +%d)" % [int(it.enh), int(it.enh) * 20, int(it.enh)], 12, GREEN))
		elif D.can_enhance(it): dv.add_child(hl("마을의 카엘 교수가 강화석으로 강화해 줘요.", 12, MUTED))
		if it.get("set", "") != "":
			var S: Dictionary = D.SETS[it.set]; var cnt: int = game.set_count(it.set)
			dv.add_child(label("%s (%d/%d 착용)" % [S.name, cnt, S.pieces.size()], 13, Color(D.RAR.set.color), bold))
			for pc in S.pieces:
				var have := false
				for k in D.SLOTS:
					if P.eq[k] != null and P.eq[k].name == pc.name: have = true
				dv.add_child(label("  %s" % pc.name, 12, Color(D.RAR.set.color) if have else MUTED))
			var bks: Array = S.bonus.keys(); bks.sort()
			for n in bks:
				var parts: Array = []
				for b in S.bonus[n]: parts.append(D.mod_text({k = b[0], v = b[1]}))
				dv.add_child(label("  %d개: %s" % [n, ", ".join(parts)], 12, GREEN if cnt >= int(n) else MUTED))
		var rr = HFlowContainer.new(); rr.add_theme_constant_override("h_separation", 10); rr.add_theme_constant_override("v_separation", 8)
		var sbtn = func(t: String, fn: Callable, ghost: bool):
			var b = btn(t, fn, ghost); b.add_theme_font_size_override("font_size", 14)
			for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, _small(btn_box(ghost)))
			rr.add_child(b)
		if trade_bag:
			# 판매 모드: 착용 버튼 대신 판매만
			if bag_sel.from == "bag":
				var ask = func(): _sell_ask(bag_sel.i)
				sbtn.call("판매", ask, false)
			else:
				dv.add_child(label("착용 중인 장비는 팔 수 없어요. 벗은 뒤 팔아 주세요.", 12, MUTED))
				var unf2 = func(): _unequip_sel()
				sbtn.call("벗기", unf2, true)
		elif bag_sel.from == "bag":
			var targets: Array = ["ring1", "ring2"] if it.slot == "ring" else [it.slot]
			var curs: Array = targets.map(func(k): return P.eq[k]).filter(func(x): return x != null)
			if curs.size():
				var basei = curs[0]
				if it.slot == "ring" and curs.size() > 1: basei = curs[0] if Game.sum_score(curs[0]) < Game.sum_score(curs[1]) else curs[1]
				var a = Game.sum_mods(it); var b2 = Game.sum_mods(basei)
				var ks = {}
				for k in a.keys() + b2.keys(): ks[k] = true
				dv.add_child(label("착용 중인 장비와 비교 · %s" % basei.name, 12, MUTED))
				# 좋아지는 점은 초록 ▲, 나빠지는 점(잃는 옵션 포함)은 빨강 ▼
				var ups: Array = []; var downs: Array = []
				for k in ks.keys():
					var dd = snappedf(a.get(k, 0) - b2.get(k, 0), .01)
					if dd == 0: continue
					(ups if dd > 0 else downs).append([k, dd])
				for u in ups: dv.add_child(label("▲ " + D.mod_text({k = u[0], v = absf(u[1])}), 13, Color("#7fe07f")))
				for d_ in downs: dv.add_child(label("▼ " + D.mod_text({k = d_[0], v = absf(d_[1])}).replace("+", "-"), 13, Color("#ff6a5a")))
				if ups.is_empty() and downs.is_empty(): dv.add_child(label("옵션이 똑같아요", 12, MUTED))
			if it.slot == "ring":
				var e1 = func(): _equip("ring1")
				var e2 = func(): _equip("ring2")
				sbtn.call("반지 1에 착용", e1, false)
				sbtn.call("반지 2에 착용", e2, false)
			else:
				var e0 = func(): _equip(it.slot)
				sbtn.call("착용", e0, false)
			var dropf = func():
				game.discard(bag_sel.i); bag_sel = null; _render_bag()
			sbtn.call("버리기", dropf, true)
		else:
			var unf = func():
				if game.unequip(bag_sel.slot):
					bag_sel = null
				_render_bag()
			sbtn.call("벗기", unf, false)
		dv.add_child(rr)   # 착용·팔기 버튼은 설명창 맨 아래(디아블로식)
	wrap.remove_child(ep); wrap.remove_child(ip); wrap.queue_free()
	lp.add_child(ep); rp.add_child(ip)
	box.add_child(bk[0])
	# 자세히 보기: 칸을 누르면 팝업으로(장비·가방 두 칸만 화면에)
	if it != null or trade_bag: _bag_popup(dt, it == null)
	else: dt.queue_free()
	main.hud.build_buttons()
	if keep_focus != "":
		re_idx = -1
		await get_tree().process_frame
		var all: Array = []; _collect_focus(box, all)
		for c in all:
			if c.has_meta("key") and c.get_meta("key") == keep_focus:
				c.grab_focus(); return
	_focus_first()

# 판매 창 위쪽 띠: 무엇을 하는 화면인지 + 판매 버튼(물건을 고르면 켜짐)
func _tradebar() -> Control:
	var bar = HBoxContainer.new(); bar.add_theme_constant_override("separation", 12); _center(bar, 1040)
	var t = label("상인 미라 · 물건 판매", 19, GOLD, display); t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; bar.add_child(t)
	var can: bool = bag_sel != null and bag_sel.from == "bag" and bag_sel.i < game.P.bag.size()
	var h = label("물건을 누른 뒤 판매를 누르세요" if not can else "「%s」 판매할까요?" % iname(game.P.bag[bag_sel.i]), 14, INK if can else MUTED)
	h.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.clip_text = true; h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.add_child(h)
	var sb_ = btn("판매", func(): _sell_sel())
	sb_.custom_minimum_size = Vector2(110, 40); sb_.disabled = not can
	if not can: sb_.modulate = Color(1, 1, 1, .4)
	sb_.set_meta("key", "trade:sell"); bar.add_child(sb_)
	bar.add_child(btn("가게로 돌아가기", func(): close_bag(), true))
	if main.hud.pad_on:
		var ph = label("A 판매 · B 가게로", 12, MUTED); ph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; bar.add_child(ph)
	return bar

func _sell_sel() -> void:
	if bag_sel != null and bag_sel.from == "bag":
		_sell_ask(bag_sel.i)

func _unequip_sel() -> void:
	if bag_sel != null and bag_sel.from == "eq" and game.unequip(bag_sel.slot):
		bag_sel = null
	_render_bag()

# "판매하시겠습니까?" — 판매 값은 이때(상점에서 팔기 직전)만 보여 준다
func _sell_ask(i: int) -> void:
	if i < 0 or i >= game.P.bag.size() or root.get_node_or_null("sellask"): return
	var it = game.P.bag[i]
	var dim = ColorRect.new(); dim.name = "sellask"; dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.color = Color(0, 0, 0, .55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP; root.add_child(dim)
	var cc = CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); dim.add_child(cc)
	var pn = PanelContainer.new(); pn.add_theme_stylebox_override("panel", inset_box(Vector4(26, 18, 26, 18), Color(D.RAR[it.rar].color).lerp(Color.WHITE, .5)))
	cc.add_child(pn)
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 10); pn.add_child(v)
	var top = HBoxContainer.new(); top.add_theme_constant_override("separation", 12); top.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(top)
	var ic = TextureRect.new(); ic.texture = load(gear_path(it)); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.custom_minimum_size = Vector2(52, 52); top.add_child(ic)
	var nm = VBoxContainer.new(); top.add_child(nm)
	nm.add_child(label(iname(it), 17, Color(D.RAR[it.rar].color), display))
	nm.add_child(label("%s · %s" % [D.RAR[it.rar].name, D.slot_name(it.slot)], 12, MUTED))
	var q = label("판매하시겠습니까?", 20, INK, display); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(q)
	var pr = HBoxContainer.new(); pr.alignment = BoxContainer.ALIGNMENT_CENTER; pr.add_theme_constant_override("separation", 8); v.add_child(pr)
	pr.add_child(label("판매 가격", 15, MUTED)); pr.add_child(label("금화 %d" % int(it.value), 20, Color("#ffd76a"), display))
	var close = func():
		dim.queue_free(); _focus_key("bag:%d" % i)
	var yes = btn("판매", func():
		var val: int = int(game.P.bag[i].value) if i < game.P.bag.size() else 0
		game.sell(i); bag_sel = null; dim.queue_free(); main.hud.show_toast("금화 +%d" % val); want_key = "bag:%d" % mini(i, maxi(0, game.P.bag.size() - 1)); _render_bag())
	var no = btn("취소", close, true)
	v.add_child(row([yes, no]))
	dim.set_meta("yes", yes)
	for pr2 in [[yes, no], [no, yes]]:          # 확인창 안에서만 오가게(뒤 가방 칸으로 빠지지 않게)
		var a: Button = pr2[0]; var o: Button = pr2[1]
		a.focus_neighbor_left = a.get_path_to(o); a.focus_neighbor_right = a.get_path_to(o)
		a.focus_neighbor_top = a.get_path_to(a); a.focus_neighbor_bottom = a.get_path_to(a)
		a.focus_next = a.get_path_to(o); a.focus_previous = a.get_path_to(o)
	pn.pivot_offset = pn.size / 2; pn.scale = Vector2(.92, .92); dim.modulate.a = 0.0
	_tw().tween_property(dim, "modulate:a", 1.0, .15); _tw().tween_property(pn, "scale", Vector2.ONE, .18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().process_frame
	if is_instance_valid(yes): yes.grab_focus()

# 장비창 뒤: 책장에 잉크로 그린 주인공 윤곽(ink_hero_silhouette 500×800)
func _silhouette(w: float, h: float) -> Control:
	var t = TextureRect.new(); t.texture = v2tex("ink_hero_silhouette"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(w, h); t.modulate = Color(1, 1, 1, .45); t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

var want_key := ""         # 다시 그린 뒤 이 칸에 초점
var tab_ret := ""          # 일시정지에서 연 탭 창이면 닫을 때 일시정지로
var tap_key := ""
var tap_t := 0
func _dbl(key: String) -> bool:
	var now := Time.get_ticks_msec()
	var yes: bool = key == tap_key and now - tap_t < 420
	tap_key = "" if yes else key; tap_t = now
	return yes

func _equip(slot: String, quick := false) -> void:
	game.equip(bag_sel.i, slot); bag_sel = {from = "eq", slot = slot}
	if quick:
		# 두 번 눌러 착용: 선택·테두리를 비워서, 그 칸으로 밀려온 다른 물건이 선택된 것처럼 보이지 않게
		bag_sel = null; tap_key = ""
		var fo = get_viewport().gui_get_focus_owner()
		if fo: fo.release_focus()
	_render_bag()

# ================= 탭 창(디아블로식): 능력치 · 가방 · 마법 · 기록 · 설정 =================
const TABS := [["stats", "능력치"], ["bag", "가방"], ["magic", "마법"], ["record", "기록"], ["settings", "설정"]]
var tab := "bag"

# 펼친 마법서(book_spread3 2400×1080, 오른쪽 x 2250~ 은 책갈피 자리): 화면 가득.
# 글 자리 왼쪽 장 x 180~1060, 오른쪽 장 1190~2085, 위아래 y 115~915
const TAB_ICON := {stats = 0, bag = 1, magic = 2, record = 3, settings = 4, close = 5}
func _book(active := "", tabspace := false) -> Array:
	var vs := uvs(); var ins: Dictionary = main.hud.inset()
	var avh: float = vs.y - 16 - ins.t - ins.b
	# 책(2250) + 튀어나온 책갈피(선택 탭 끝까지 ≈ 2560) 이 화면에 들어가게
	var foot: float = 2400.0 if (active != "" or tabspace) else 2260.0
	var k: float = min((vs.x - 12 - ins.l - ins.r) / foot, avh / 1080.0)
	var W: float = 2400.0 * k; var H: float = 1080.0 * k
	var root_ = Control.new(); root_.custom_minimum_size = Vector2(foot * k, H); root_.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bt = TextureRect.new(); bt.texture = v2tex("book_spread3"); bt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bt.stretch_mode = TextureRect.STRETCH_SCALE
	bt.size = Vector2(W, H); bt.mouse_filter = Control.MOUSE_FILTER_IGNORE; root_.add_child(bt)
	var pages: Array = []
	for r in [Rect2(215, 150, 830, 760), Rect2(1235, 150, 830, 760)]:     # 종이 가장자리·장식에서 띄운 안쪽
		var sc = ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.set_meta("paper", true)
		sc.position = r.position * k; sc.size = r.size * k; root_.add_child(sc)
		var pv = VBoxContainer.new(); pv.custom_minimum_size.x = r.size.x * k - 8; pv.add_theme_constant_override("separation", 8); pv.set_meta("paper", true); sc.add_child(pv)
		pages.append(pv)
	root_.set_meta("k", k)
	if active != "":
		_book_tabs(root_, active, k, H)
	return [root_, pages[0], pages[1]]
# 책갈피 닫기 아이콘: 새 그림(ui_close_x) 있으면 그것, 없으면 코드로 그린 X
func _x_icon(s: float) -> Control:
	var t: Texture2D = v2tex("ui_close_x")
	if t == null: return _x_mark(s)
	var at := AtlasTexture.new(); at.atlas = t; at.region = Rect2(38, 38, 180, 180)
	var ic = TextureRect.new(); ic.texture = at; ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var isz: float = 84.0 * s; ic.size = Vector2(isz, isz); ic.position = Vector2(75.0 * s - isz / 2, 72.0 * s - isz / 2); ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic
# 책갈피 닫기 버튼 위의 X 표시(금빛 두 획 + 어두운 테두리)
func _x_mark(s: float) -> Control:
	var c = Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var isz: float = 80.0 * s; c.size = Vector2(isz, isz); c.position = Vector2(75.0 * s - isz / 2, 72.0 * s - isz / 2)
	c.draw.connect(func():
		var m: float = isz * .2; var e: float = isz - m
		for pass_ in [[Color("#2a140c"), isz * .2], [Color("#f2d38a"), isz * .12]]:
			c.draw_line(Vector2(m, m), Vector2(e, e), pass_[0], pass_[1], true)
			c.draw_line(Vector2(e, m), Vector2(m, e), pass_[0], pass_[1], true))
	return c
# 탭 없는 책(샌드박스 등): 오른쪽 띠 맨 아래에 닫기 책갈피 하나만
func _book_close_tab(root_: Control, fn: Callable) -> void:
	var k: float = float(root_.get_meta("k")); var H: float = 1080.0 * k
	var s: float = k * .92; var bw: float = 150.0 * s; var bh: float = 180.0 * s
	var b = Button.new(); b.focus_mode = Control.FOCUS_ALL
	var st := StyleBoxTexture.new(); st.texture = v2tex("bk_tabbtn")
	var sh: StyleBoxTexture = st.duplicate(); sh.modulate_color = Color(1.12, 1.08, 1.05)
	b.add_theme_stylebox_override("normal", st); b.add_theme_stylebox_override("hover", sh); b.add_theme_stylebox_override("pressed", st); b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.size = Vector2(bw, bh); b.position = Vector2(2322.0 * k - bw / 2, H * .99 - bh)
	b.add_child(_x_icon(s))
	b.pressed.connect(func(): main.snd.play("click"); fn.call())
	b.set_meta("key", "tab:close"); root_.add_child(b)
# 책 오른쪽 위 모서리의 큰 X(닫기) — 지금은 안 씀: 창이 화면을 꽉 채워도 나가는 곳이 바로 보이게
func _book_x(root_: Control, k: float, fn: Callable) -> void:
	var sz: float = max(44.0, 118.0 * k)
	var b = Button.new(); b.focus_mode = Control.FOCUS_NONE; b.text = "✕"
	var st := StyleBoxFlat.new(); st.bg_color = Color("#5a2a22"); st.border_color = Color("#e0b060"); st.set_border_width_all(max(2, int(sz * .06)))
	st.set_corner_radius_all(int(sz / 2)); st.shadow_color = Color(0, 0, 0, .45); st.shadow_size = int(sz * .08)
	var sh: StyleBoxFlat = st.duplicate(); sh.bg_color = Color("#7a382c")
	b.add_theme_stylebox_override("normal", st); b.add_theme_stylebox_override("hover", sh); b.add_theme_stylebox_override("pressed", sh); b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", int(sz * .5))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(c, Color("#fff0c8"))
	b.size = Vector2(sz, sz); b.position = Vector2(2185.0 * k - sz / 2, 62.0 * k - sz / 2)
	b.pressed.connect(func(): main.snd.play("click"); fn.call())
	b.set_meta("key", "xclose")
	root_.add_child(b)
# 오른쪽 표지 띠 위 세로 버튼(가죽 버튼 + 리본 꼬리, 150×180) — 탭 5개 + 맨 아래 닫기
func _book_tabs(root_: Control, active: String, k: float, H: float) -> void:
	var ids: Array = TABS.map(func(t): return t[0]) + ["close"]
	var s: float = k * .92                      # 책 오른쪽 바깥 띠(x 2250~2400)에 맞춤
	var bw: float = 150.0 * s; var bh: float = 180.0 * s
	var gap: float = (H * .98 - bh * ids.size()) / (ids.size() - 1)
	var y0: float = (H - (bh * ids.size() + gap * (ids.size() - 1))) / 2
	var icons: Texture2D = v2tex("bk_tab_icons")
	for i in ids.size():
		var id: String = ids[i]; var on: bool = id == active
		var b = Button.new(); b.focus_mode = Control.FOCUS_ALL
		var st := StyleBoxTexture.new(); st.texture = v2tex("bk_tabbtn_on" if on else "bk_tabbtn")
		var sh: StyleBoxTexture = st.duplicate(); sh.modulate_color = Color(1.12, 1.08, 1.05)
		b.add_theme_stylebox_override("normal", st); b.add_theme_stylebox_override("hover", sh); b.add_theme_stylebox_override("pressed", st)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.size = Vector2(bw, bh); b.position = Vector2(2322.0 * k - bw / 2, y0 + i * (bh + gap))
		if id == "close": b.add_child(_x_icon(s))
		else:
			var at := AtlasTexture.new(); at.atlas = icons; at.region = Rect2(256 * TAB_ICON[id] + 38, 38, 180, 180)
			var ic = TextureRect.new(); ic.texture = at; ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var isz: float = 84.0 * s; ic.size = Vector2(isz, isz); ic.position = Vector2(75.0 * s - isz / 2, 72.0 * s - isz / 2)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE; ic.modulate = Color.WHITE if on else Color(.85, .82, .8)
			b.add_child(ic)
		if id == "close":
			b.pressed.connect(func(): main.snd.play("click"); close_bag())
		else:
			b.pressed.connect(func():
				main.snd.play("book")
				if id == "bag": want_key = "bag:0"
				open_tab(id))
		b.set_meta("key", "tab:" + id)
		if not on and id != "close": b.self_modulate = Color(.7, .66, .66)   # 고른 버튼만 밝게(닫기는 늘 밝게)
		root_.add_child(b)

# 비어 있는 책장에 잉크 낙서(별·탑) 장식
func _doodle(page: Control, nm := "ink_doodle_stars") -> void:
	var d = TextureRect.new(); d.texture = v2tex(nm); d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; d.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d.custom_minimum_size = Vector2(0, page.get_parent().size.y * .8); d.modulate = Color(1, 1, 1, .55); d.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(d)

func _pnl(pad := Vector4(14, 12, 14, 12)) -> StyleBox:
	return panel_box(pad + Vector4(4, 4, 4, 4))

func _tabbar(active: String) -> Control:
	var vs = uvs()
	var bar = HBoxContainer.new(); bar.add_theme_constant_override("separation", 4); _center(bar, 1040)
	for t in TABS:
		var on: bool = t[0] == active
		var tw: float = min(104.0, (vs.x - 140) / 5.0)
		var b = Button.new(); b.text = t[1]; b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(tw, tw * (190.0 if on else 150.0) / 260.0)
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var rs := StyleBoxTexture.new(); rs.texture = v2tex("tab_ribbon_on" if on else "tab_ribbon")
		rs.content_margin_bottom = tw * .12; rs.content_margin_top = 2
		var rh: StyleBoxTexture = rs.duplicate(); rh.modulate_color = Color(1.15, 1.1, 1.0)
		b.add_theme_stylebox_override("normal", rs); b.add_theme_stylebox_override("hover", rh); b.add_theme_stylebox_override("pressed", rs)
		b.add_theme_font_override("font", display); b.add_theme_font_size_override("font_size", 16 if on else 15)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, Color("#fff0c8") if on else Color("#d8c8a8"))
		var id: String = t[0]
		b.pressed.connect(func():
			main.snd.play("book"); open_tab(id))
		b.set_meta("key", "tab:" + id)
		bar.add_child(b)
	var sp = Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.add_child(sp)
	if main.hud.pad_on:
		var ph = label("LB·RB 탭  ·  B 닫기", 12, MUTED); ph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; bar.add_child(ph)
	var cb = btn("닫기", func(): close_bag()); cb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; bar.add_child(cb)
	return bar

func open_tab(id: String) -> void:
	if game.G == null: return
	_no_title_grad()
	game.set_state("bag"); tab = id
	if id == "bag":
		game.G.bagNew = false; _render_bag(); return
	_begin("bag", .9, BoxContainer.ALIGNMENT_BEGIN)
	var bk := _book(id)
	box.add_child(bk[0])
	var body: Control = bk[1]
	body.set_meta("R", bk[2])
	match id:
		"stats": _tab_stats(body)
		"magic":
			if game.P.get("mode", "tower") == "rpg": _tab_skills(body)
			else: _tab_magic(body)
		"record": _tab_record(body)
		"settings": _tab_settings(body)
	if re_idx >= 0:
		_focus_first(); return            # 설정을 바꿔 다시 그린 것 → 누르던 버튼 그대로
	await get_tree().process_frame
	var all: Array = []; _collect_focus(box, all)
	for c in all:
		if c.has_meta("key") and c.get_meta("key") == "tab:" + id:
			c.grab_focus(); return

const GREEN := Color("#7fe07f")

# 이름 | 값 (+장비 보너스는 초록)
func _statrow(g: GridContainer, name: String, val: String, bonus := "") -> void:
	g.add_child(label(name, 14, MUTED))
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 8)
	h.add_child(label(val, 15, INK, bold))
	if bonus != "": h.add_child(label(bonus, 14, GREEN))
	g.add_child(h)

func _tab_stats(body: Control) -> void:
	var P = game.P; var G = game.G; game.recalc()
	var st: Dictionary = P.st; var pv: Dictionary = P["pass"]
	var cols: Control = body; var right_: Control = body.get_meta("R") if body.has_meta("R") else body
	var mk = func(title: String) -> GridContainer:
		var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 6); (right_ if title != "기본" else cols).add_child(v)
		v.add_child(_sec_title(title))
		var g = GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 5); v.add_child(g)
		return g
	var pct = func(v: float) -> String: return "+%d%%" % int(round(v * 100)) if v > 0.0001 else ""
	if P.get("mode", "tower") == "rpg":
		var v0 = VBoxContainer.new(); v0.add_theme_constant_override("separation", 6); cols.add_child(v0)
		v0.add_child(_sec_title("능력치 (남은 %d)" % P.stp))
		for sr in [["int", "지능", "마법 피해 +2%"], ["vit", "체력", "생명 +5"], ["ene", "정신", "마나 +4 · 회복 +4%"], ["dex", "민첩", "시전 +1% · 이동 +0.4%"]]:
			var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v0.add_child(h)
			var nl = label(sr[1], 15, INK, bold); nl.custom_minimum_size.x = 44; h.add_child(nl)
			var vl = label(str(P.stat[sr[0]]), 15, GOLD, bold); vl.custom_minimum_size.x = 34; h.add_child(vl)
			var ds = label(sr[2], 13, MUTED); ds.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(ds)
			var sk: String = sr[0]
			if P.stp > 0:
				var pb = _sbtn("+", func():
					game.rpg_stat(sk); _rerender("stats"), false, 16)
				pb.custom_minimum_size = Vector2(40, 28); pb.set_meta("key", "st:" + sk); h.add_child(pb)
	var g1: GridContainer = mk.call("기본")
	_statrow(g1, "레벨", str(P.lv))
	_statrow(g1, "경험치", "%d / %d" % [P.xp, P.next])
	_statrow(g1, "생명", "%d / %d" % [ceili(P.hp), P.maxhp], "+%d" % int(st.hp) if st.hp > 0 else "")
	_statrow(g1, "마나", "%d / %d" % [floori(P.mp), P.maxmp], "+%d" % int(st.mp) if st.mp > 0 else "")
	var regen: float = 8 * (1 + .25 * pv.get("calm", 0) + st.regen) + .3 * P.lv
	_statrow(g1, "마나 회복", "%.1f / 초" % regen, "(%s)" % pct.call(st.regen) if st.regen > 0 else "")
	_statrow(g1, "생명 회복", "0.4 / 초")
	_statrow(g1, "이동 속도", "%d" % int(P.speed), "(%s)" % pct.call(st.spd) if st.spd > 0 else "")
	var g2: GridContainer = mk.call("전투")
	var might: float = (1 + .12 * pv.get("might", 0)) * (1 + st.dmg)
	_statrow(g2, "레벨 보너스", "기본 피해 +%d" % int(game.lv_bonus()))
	_statrow(g2, "마법 피해", "×%.2f" % might, "(%s)" % pct.call(st.dmg) if st.dmg > 0 else "")
	_statrow(g2, "시전 속도", "×%.2f" % ((1 + .12 * pv.get("quick", 0)) * (1 + st.cast)), "(%s)" % pct.call(st.cast) if st.cast > 0 else "")
	_statrow(g2, "보조 마법 대기", "%d%%" % -int(round((1 - (1 - .12 * pv.get("focus", 0)) * (1 - st.cdr)) * 100)), "(-%d%%)" % int(round(st.cdr * 100)) if st.cdr > 0 else "")
	_statrow(g2, "받는 피해", "%d%%" % -int(round(min(.5, st.res) * 100)), "(장비)" if st.res > 0 else "")
	_statrow(g2, "금화 획득", "+%d%%" % int(round(st.gold * 100)), "(장비)" if st.gold > 0 else "")
	if st.get("crit", 0.0) > 0: _statrow(g2, "치명타", "%d%% · ×%.1f" % [int(round(st.crit * 100)), 1.8 + st.get("critd", 0.0)])
	if st.get("leech", 0.0) > 0: _statrow(g2, "생명 흡수", "%.1f%%" % (st.leech * 100))
	if st.get("mf", 0.0) > 0: _statrow(g2, "좋은 아이템", "+%d%%" % int(round(st.mf * 100)))
	if st.get("xp", 0.0) > 0: _statrow(g2, "경험치", "+%d%%" % int(round(st.xp * 100)))
	if P.active != null:
		var a: Dictionary = game.attack_of(P.active)
		if a.kind == "shot": _statrow(g2, a.name, "피해 %d~%d · 마나 %.1f" % [int(a.dmg[0]), int(a.dmg[1]), a.mana])
		else: _statrow(g2, a.name, "초당 %d · 마나 %.1f/초" % [int(a.dps), a.manaps])
	var g3: GridContainer = mk.call("마법 단계 (장비 포함)")
	g3.columns = 2; g3.add_theme_constant_override("h_separation", 18)        # 두 줄씩 나란히(세로로 덜 길게)
	for id in D.PRIM_ORDER:
		if P.ep.get(id, 0) > 0:
			var b: int = int(P.bonus.prim.get(id, 0))
			_statrow(g3, game.bolt_name(id), "%d단계" % P.ep[id], "+%d" % b if b > 0 else "")
	for sd in D.SUBS:
		if P.es.get(sd.id, 0):
			var b: int = int(P.bonus.sub.get(sd.id, 0))
			_statrow(g3, sd.name, "%d단계" % P.es[sd.id], "+%d" % b if b > 0 else "")
	for id in P.secOrder:
		var b: int = int(P.bonus.sec.get(id, 0))
		_statrow(g3, D.sec(id).name, "%d단계" % P.esec.get(id, P.sec[id]), "+%d" % b if b > 0 else "")
	var note = hl("초록색 숫자는 장비로 늘어난 만큼이에요.", 12, GREEN); body.add_child(note)

func _tab_magic(body: Control) -> void:
	var P = game.P
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 6); body.add_child(v)
	var row_ = func(icon: Dictionary, name: String, lv: String, desc: String):
		var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
		var t = TextureRect.new(); t.texture = load(icon_path(icon)); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.custom_minimum_size = Vector2(40, 40); h.add_child(t)
		var nv = VBoxContainer.new(); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nv.add_theme_constant_override("separation", 0); h.add_child(nv)
		var top = HBoxContainer.new(); nv.add_child(top)
		var nl = label(name, 15, INK, bold); nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(nl); top.add_child(label(lv, 14, GOLD))
		var dl = hl(desc, 12, MUTED); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nv.add_child(dl)
		v.add_child(h)
	var any := false
	for id in D.PRIM_ORDER:
		if P.prim[id]:
			any = true; row_.call({t = "el", el = id}, game.bolt_name(id), "%d단계" % P.prim[id], D.PRIMARIES[id].desc)
	if P.fusion != null:
		var ks: PackedStringArray = String(P.fusion).split("+")
		row_.call({t = "fusion", a = ks[0], b = ks[1]}, D.FUSIONS[P.fusion].name, "융합", D.FUSIONS[P.fusion].desc)
	for sd in D.SUBS:
		if P.subs.get(sd.id, 0): row_.call({t = "sub", el = sd.of, id = sd.id}, sd.name, "%d단계" % P.subs[sd.id], sd.desc)
	for id in P.secOrder: row_.call({t = "sec", id = id}, D.sec(id).name, "%d단계" % P.sec[id], D.sec(id).desc)
	for sd in D.PASSIVES:
		if P["pass"].get(sd.id, 0): row_.call({t = "pass", id = sd.id}, sd.name, "%d단계" % P["pass"][sd.id], sd.desc)
	if not any: v.add_child(label("아직 익힌 마법이 없어요.", 14, MUTED))
	if body.has_meta("R"): _doodle(body.get_meta("R"), "ink_doodle_stars")

# RPG 모드 스킬 트리(디아블로식): 계열 탭 → 선으로 이어진 트리 → 오른쪽에 고른 스킬 정보·배우기
var sk_tab := "fire"
var sk_sel := ""
const SK_CW := 118.0
const SK_CH := 92.0
func _tab_skills(body: Control) -> void:
	var P = game.P
	var R: Control = body.get_meta("R")
	var tabs: Array = Array(D.PRIM_ORDER) + ["common", "fusion"]
	if not tabs.has(sk_tab): sk_tab = "fire"
	var PW: float = body.custom_minimum_size.x
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 10); v.mouse_filter = Control.MOUSE_FILTER_PASS; body.add_child(v)
	# ---- 계열 탭 띠(예전 모양 그대로): 좌우 작은 화살표로 한 칸씩, 띠는 손가락·마우스로 밀어서 넘김
	var top = HBoxContainer.new(); top.add_theme_constant_override("separation", 4); v.add_child(top)
	var arrow := func(t: String, d: int) -> Button:
		var b = Button.new(); b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(30, 36)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var atx: Texture2D = v2tex("ui_arrow_l" if d < 0 else "ui_arrow")
		if atx != null:
			b.icon = atx; b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.add_theme_constant_override("icon_max_width", 30)
		else: b.text = t
		for st_ in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st_, StyleBoxEmpty.new())
		b.add_theme_font_override("font", display); b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", P_MUTED); b.add_theme_color_override("font_hover_color", P_INK); b.add_theme_color_override("font_pressed_color", P_INK); b.add_theme_color_override("font_focus_color", P_INK)
		b.pressed.connect(func(): main.snd.play("book"); _sk_step(d))
		b.set_meta("key", "skarrow%d" % d); return b
	# 여섯 계열이 한 줄에 다 보이므로 화살표는 안 씀
	var strip = ScrollContainer.new(); strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.custom_minimum_size.y = 42; top.add_child(strip)
	var chips = HBoxContainer.new(); chips.add_theme_constant_override("separation", 4); strip.add_child(chips)
	var sel_chip: Control = null
	for t in tabs:
		var tt: String = t
		var nm: String = String(SK_TAB[t]) + ("" if t == "fusion" or game.rpg_spent(t) == 0 else " %d" % game.rpg_spent(t))
		var cb := _chip(chips, nm, func():
			if sk_drag.moved: return
			sk_tab = tt; sk_sel = ""; _rerender("magic"), sk_tab == t, false)
		cb.mouse_filter = Control.MOUSE_FILTER_PASS
		var ctx: Texture2D = v2tex("ui_tab_chip_on" if t == sk_tab else "ui_tab_chip")
		if ctx != null:
			# 양피지 띠지 그림(모서리만 장식, 가운데만 늘어남)
			var sbt := StyleBoxTexture.new(); sbt.texture = ctx
			sbt.texture_margin_left = 14; sbt.texture_margin_right = 14; sbt.texture_margin_top = 12; sbt.texture_margin_bottom = 12
			sbt.content_margin_left = 9; sbt.content_margin_right = 9; sbt.content_margin_top = 6; sbt.content_margin_bottom = 8
			if t != sk_tab: sbt.modulate_color = Color(.82, .78, .72)
			var sbh: StyleBoxTexture = sbt.duplicate(); sbh.modulate_color = Color(1, .97, .9)
			for k in ["normal", "focus"]: cb.add_theme_stylebox_override(k, sbt)
			cb.add_theme_stylebox_override("hover", sbh); cb.add_theme_stylebox_override("pressed", sbh)
			cb.custom_minimum_size.y = 38
			for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: cb.add_theme_color_override(k, P_INK if t == sk_tab else P_MUTED)
		if t == sk_tab: sel_chip = cb
	# 띠 밀기: 손가락·마우스로 끌면 옆으로 움직이고, 끈 뒤에 손을 떼면 누른 것으로 치지 않음
	strip.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventScreenTouch) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT):
			if ev.pressed: sk_drag.on = true; sk_drag.moved = false; sk_drag.acc = 0.0
			else:
				sk_drag.on = false
				if sk_drag.moved: (func(): sk_drag.moved = false).call_deferred()
		elif sk_drag.on and ((ev is InputEventScreenDrag) or (ev is InputEventMouseMotion)):
			sk_drag.acc += absf(ev.relative.x)
			if sk_drag.acc > 8.0: sk_drag.moved = true
			strip.scroll_horizontal = int(strip.scroll_horizontal - ev.relative.x); sk_strip_x = strip.scroll_horizontal)
	get_tree().process_frame.connect(func():
		if not is_instance_valid(strip): return
		strip.scroll_horizontal = sk_strip_x
		if sel_chip != null:
			var x0: float = sel_chip.position.x; var x1: float = x0 + sel_chip.size.x
			if x0 < strip.scroll_horizontal: strip.scroll_horizontal = int(x0)
			elif x1 > strip.scroll_horizontal + strip.size.x: strip.scroll_horizontal = int(x1 - strip.size.x)
			sk_strip_x = strip.scroll_horizontal, CONNECT_ONE_SHOT)
	# ---- 오른쪽 장: 스킬 포인트 + 고른 것 설명
	var rv = VBoxContainer.new(); rv.add_theme_constant_override("separation", 10); R.add_child(rv)
	var pl = label("남은 스킬 포인트  %d" % P.sp, 18, GOLD if P.sp > 0 else P_MUTED, display); pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rv.add_child(pl)
	if sk_tab == "fusion":
		_skill_fusion(v, rv); return
	var nodes: Array = Game.RPG_TREE[sk_tab]
	if sk_sel == "" or not nodes.any(func(n): return "%s:%s" % [n.k, n.id] == sk_sel): sk_sel = "%s:%s" % [nodes[0].k, nodes[0].id]
	var cw: float = minf(SK_CW, (PW - 6) / 3.0)
	var rows: int = 0
	for n in nodes: rows = maxi(rows, int(n.r) + 1)
	var PH: float = body.get_parent().size.y
	var chh: float = clampf((PH - 70.0) / float(max(1, rows)), 72.0, SK_CH)     # 책장 높이에 맞춰 줄 간격을 줄인다(그래도 모자라면 장 안에서 스크롤)
	# ---- 트리(선 + 노드): 책장 폭에 맞춰 세 칸, 길면 아래로(책장 안에서 스크롤)
	var tree = Control.new(); tree.custom_minimum_size = Vector2(cw * 3, (rows - 1) * chh + 72); tree.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tree.mouse_filter = Control.MOUSE_FILTER_PASS; v.add_child(tree)
	var ctr = func(n: Dictionary) -> Vector2: return Vector2((n.c + .5) * cw, n.r * chh + 26)
	tree.draw.connect(func():
		for n in nodes:
			if not n.has("req"): continue
			var pk: PackedStringArray = String(n.req[0]).split(":")
			var pn: Dictionary = game.rpg_node(pk[0], pk[1])
			var ok: bool = game.rpg_lv(pk[0], pk[1]) >= int(n.req[1])
			var a: Vector2 = ctr.call(pn); var b: Vector2 = ctr.call(n)
			var col := Color("#b07a2a") if ok else Color(.45, .38, .34, .6)
			var y0: float = a.y + 43; var y1: float = b.y - 27; var ym: float = (y0 + y1) * .5; var w := 3.0 if ok else 2.0
			tree.draw_line(Vector2(a.x, y0), Vector2(a.x, ym), col, w)
			tree.draw_line(Vector2(a.x, ym), Vector2(b.x, ym), col, w)
			tree.draw_line(Vector2(b.x, ym), Vector2(b.x, y1), col, w))
	for n in nodes:
		var kind: String = n.k; var id: String = n.id; var key := "%s:%s" % [kind, id]
		var inf: Dictionary = game.rpg_info(kind, id); var l: int = game.rpg_lv(kind, id); var why: String = game.rpg_block(kind, id)
		var b = Button.new(); b.focus_mode = Control.FOCUS_ALL; b.size = Vector2(52, 52); b.position = ctr.call(n) - Vector2(26, 26)
		var can: bool = why == ""; var sel: bool = sk_sel == key
		var bc := Color("#fff0c0") if sel else (Color("#e3b04b") if can else (Color("#8a6a3a") if l > 0 else Color(.3, .26, .36)))
		var st = sb(Color(.08, .06, .11), 26, bc, 3 if sel else 2)
		if can and not sel:
			st.shadow_color = Color(.89, .69, .29, .45); st.shadow_size = 6
		for k in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(k, st)
		var t = TextureRect.new(); t.texture = load(icon_path(inf.icon)); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.set_anchors_preset(Control.PRESET_FULL_RECT); t.offset_left = 2; t.offset_top = 2; t.offset_right = -2; t.offset_bottom = -2; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if l == 0: t.modulate = Color(.62, .62, .68) if not can else Color(.75, .75, .75)
		b.add_child(t)
		var lk: bool = n.has("lv") and l == 0 and game.P.lv < int(n.lv)
		var bd = label("Lv%d" % int(n.lv) if lk else str(l), 12, Color("#1b1206") if l > 0 else INK, bold); bd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bd.add_theme_stylebox_override("normal", sb(Color("#e3b04b") if l > 0 else Color(.2, .17, .25), 8, Color("#2a1606"), 1, Vector4(4, 0, 4, 0)))
		bd.position = Vector2(26 if lk else 34, 38); bd.custom_minimum_size = Vector2(22, 16); b.add_child(bd)
		b.set_meta("key", "sk:" + key)
		b.pressed.connect(func():
			main.snd.play("click")
			if sk_sel == key and game.rpg_learn(kind, id): pass      # 고른 스킬을 한 번 더 누르면 배움
			sk_sel = key; _rerender("magic"))
		tree.add_child(b)
		var ntx: String = inf.name
		var nl = label(ntx, 11, P_INK if l > 0 or can else P_MUTED); nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.position = ctr.call(n) + Vector2(-cw * .5, 27); nl.custom_minimum_size = Vector2(cw, 14); nl.size = Vector2(cw, 14); nl.clip_text = true; tree.add_child(nl)
	# ---- 오른쪽 장: 고른 스킬 정보
	var sp: PackedStringArray = sk_sel.split(":")
	var sinf: Dictionary = game.rpg_info(sp[0], sp[1]); var sl: int = game.rpg_lv(sp[0], sp[1]); var swhy: String = game.rpg_block(sp[0], sp[1])
	var hd = HBoxContainer.new(); hd.add_theme_constant_override("separation", 12); rv.add_child(hd)
	var big = TextureRect.new(); big.texture = load(icon_path(sinf.icon)); big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; big.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; big.custom_minimum_size = Vector2(72, 72); hd.add_child(big)
	var hv = VBoxContainer.new(); hv.add_theme_constant_override("separation", 2); hv.size_flags_vertical = Control.SIZE_SHRINK_CENTER; hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hd.add_child(hv)
	hv.add_child(label(sinf.name, 22, P_INK, display))
	hv.add_child(label("%d / %d 단계" % [sl, game.RPG_MAX], 15, P_MUTED, bold))
	var dl = label(sinf.desc, 15, P_INK); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dl.custom_minimum_size.x = R.custom_minimum_size.x - 10; rv.add_child(dl)
	var snd: Dictionary = game.rpg_node(sp[0], sp[1])
	var rq := "필요 레벨 %d" % game.rpg_need_lv(sp[0], sp[1])
	if snd.has("req"):
		var pk2: PackedStringArray = String(snd.req[0]).split(":")
		rq += " · %s %d단계" % [game.rpg_info(pk2[0], pk2[1]).name, int(snd.req[1])]
	if sl < game.RPG_MAX:
		var rl = label(rq, 14, Color("#7a5a18") if swhy == "" else Color("#a0382a")); rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; rv.add_child(rl)
	var lb = btn("배우기  +1" if swhy == "" else swhy, func():
		if game.rpg_learn(sp[0], sp[1]): main.snd.play("levelup")
		_rerender("magic"))
	lb.disabled = swhy != ""; lb.custom_minimum_size.y = 48; lb.set_meta("key", "sklearn"); rv.add_child(lb)
	var hint = label("아이콘을 한 번 더 눌러도 배워요", 12, P_MUTED); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rv.add_child(hint)

const SK_TAB := {arcane = "매직", fire = "파이어", storm = "라이트닝", frost = "아이스", common = "보조", fusion = "융합"}      # 위쪽 띠 = 계열 이름(마법 하나의 이름이 아님)
var sk_drag := {on = false, moved = false, acc = 0.0}
var sk_strip_x := 0
func _sk_step(d: int) -> void:
	var tabs: Array = Array(D.PRIM_ORDER) + ["common", "fusion"]
	sk_tab = tabs[posmod(tabs.find(sk_tab) + d, tabs.size())]; sk_sel = ""
	open_tab("magic")

# 융합 탭: 왼쪽 장에 여섯 가지를 한 줄씩(길면 책장 안에서 아래로), 오른쪽 장에 고른 것 자세히
var sk_fsel := ""
func _skill_fusion(v: VBoxContainer, rv: VBoxContainer) -> void:
	var P = game.P
	var keys: Array = D.FUSIONS.keys()
	if P.fusion != null: sk_fsel = P.fusion
	if not keys.has(sk_fsel): sk_fsel = keys[0]
	var hd = label("두 주 마법을 하나로 (하나만 고를 수 있어요)" if P.fusion == null else "융합 완료", 14, P_MUTED, bold)
	hd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(hd)
	for key in keys:
		var kk: String = key; var f: Dictionary = D.FUSIONS[kk]; var st: Dictionary = game.rpg_fuse_state(kk)
		var mine: bool = P.fusion == kk; var sel: bool = sk_fsel == kk
		var b = Button.new(); b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(0, 56); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal", chip_box(sel)); b.add_theme_stylebox_override("hover", chip_box(sel, true)); b.add_theme_stylebox_override("pressed", chip_box(true)); b.add_theme_stylebox_override("focus", chip_box(true))
		if P.fusion != null and not mine: b.modulate = Color(1, 1, 1, .55)
		var hh = HBoxContainer.new(); hh.add_theme_constant_override("separation", 10); hh.set_anchors_preset(Control.PRESET_FULL_RECT); hh.offset_left = 8; hh.offset_right = -8; hh.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(hh)
		var ic = TextureRect.new(); ic.texture = load(icon_path({t = "fusion", a = st.a, b = st.b})); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; ic.custom_minimum_size = Vector2(44, 44); ic.mouse_filter = Control.MOUSE_FILTER_IGNORE; hh.add_child(ic)
		var nl = label(f.name, 16, P_INK, display); nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nl.mouse_filter = Control.MOUSE_FILTER_IGNORE; hh.add_child(nl)
		var tag = label("사용 중" if mine else ("가능" if st.ok else ""), 13, Color("#7a5a18"), bold); tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER; tag.mouse_filter = Control.MOUSE_FILTER_IGNORE; hh.add_child(tag)
		b.set_meta("key", "fu:" + kk)
		b.pressed.connect(func(): main.snd.play("click"); sk_fsel = kk; _rerender("magic"))
		v.add_child(b)
	# 오른쪽 장: 고른 융합
	var f2: Dictionary = D.FUSIONS[sk_fsel]; var st2: Dictionary = game.rpg_fuse_state(sk_fsel)
	var h2b = HBoxContainer.new(); h2b.add_theme_constant_override("separation", 12); rv.add_child(h2b)
	var big = TextureRect.new(); big.texture = load(icon_path({t = "fusion", a = st2.a, b = st2.b})); big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; big.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; big.custom_minimum_size = Vector2(72, 72); h2b.add_child(big)
	var nm = label(f2.name, 22, P_INK, display); nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h2b.add_child(nm)
	if f2.has("desc"):
		var dl = label(f2.desc, 15, P_INK); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dl.custom_minimum_size.x = rv.get_parent().custom_minimum_size.x - 10; rv.add_child(dl)
	for rq in [[game.bolt_name(st2.a), st2.la], [game.bolt_name(st2.b), st2.lb]]:
		var okq: bool = int(rq[1]) >= Game.RPG_FUSE_PRIM
		rv.add_child(label("%s %s %d/%d단계" % ["✔" if okq else "·", rq[0], mini(int(rq[1]), Game.RPG_FUSE_PRIM), Game.RPG_FUSE_PRIM], 15, Color("#3f7a2a") if okq else P_MUTED))
	var okl: bool = P.lv >= Game.RPG_FUSE_LV
	rv.add_child(label("%s 레벨 %d/%d" % ["✔" if okl else "·", mini(P.lv, Game.RPG_FUSE_LV), Game.RPG_FUSE_LV], 15, Color("#3f7a2a") if okl else P_MUTED))
	if P.fusion == sk_fsel: rv.add_child(label("지금 쓰는 융합이에요", 15, Color("#7a5a18"), bold))
	elif P.fusion == null:
		var fb = btn("융합하기" if st2.ok else "조건 부족", func():
			game.rpg_fuse(sk_fsel); _rerender("magic"))
		fb.disabled = not st2.ok; fb.custom_minimum_size.y = 48; rv.add_child(fb)

# 다시 그려도 보던 자리(스크롤) 유지
func _rerender(id: String) -> void:
	var sv: int = scroll.scroll_vertical
	open_tab(id)
	await get_tree().process_frame
	scroll.scroll_vertical = sv

# 스토리: 왼쪽 = 할 일과 부탁, 오른쪽 = 견습생의 일기
func _tab_journal(body: Control) -> void:
	var G = game.G; var sg: int = game.story_stage()
	var R: Control = body.get_meta("R"); var wl: float = maxf(200.0, body.custom_minimum_size.x - 14.0)
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 6); body.add_child(v)
	var para := func(t: String, fs: int, col: Color, w: float) -> Label:
		var l = label(kw(t), fs, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = w; return l
	v.add_child(_sec_title("지금 할 일"))
	var ch: Dictionary = D.STORY_E1[mini(sg, D.STORY_E1.size() - 1)]
	v.add_child(para.call("%s  %s" % [ch.id, ch.name], 16, P_INK, wl)); v.add_child(para.call(ch.goal if sg < 10 else "숲으로 사라진 신입생들을 찾자", 14, P_MUTED, wl))
	v.add_child(_sec_title("마을 사람의 부탁"))
	var act := 0; var fin: Array = []
	for q in Story.QUEST:
		var st: int = game.q_state(q.id)
		if st == 3: fin.append(q.name)
		if st != 1 and st != 2: continue
		act += 1; var rd: bool = game.q_ready(q)
		v.add_child(para.call(q.name, 15, P_INK, wl))
		v.add_child(para.call(("%s에게 돌아가자" % q.who) if rd else ("%s · %s %d/%d" % [q.who, q.goal, game.q_count(q), int(q.n)]), 13, Color("#3f7a2a") if rd else P_MUTED, wl))
	if act == 0: v.add_child(para.call("맡은 부탁이 없어요. 마을에서 노란 ! 표시를 찾아보세요.", 13, P_MUTED, wl))
	if fin.size(): v.add_child(para.call("끝낸 부탁 %d · %s" % [fin.size(), ", ".join(fin)], 12, P_MUTED, wl))
	var g0 = GridContainer.new(); g0.columns = 2; g0.add_theme_constant_override("h_separation", 16); v.add_child(_sec_title("기록")); v.add_child(g0)
	_statrow(g0, "총 처치", "%d마리" % G.kills); _statrow(g0, "가진 금화", "%d" % G.gold)
	if R == null: return
	var wr: float = maxf(200.0, R.custom_minimum_size.x - 14.0)
	var rv = VBoxContainer.new(); rv.add_theme_constant_override("separation", 6); R.add_child(rv)
	rv.add_child(_sec_title("견습생의 일기"))
	if sg == 0: rv.add_child(para.call("아직 아무것도 적지 않았다.", 13, P_MUTED, wr))
	var nd: int = mini(sg, Story.DIARY.size()); var pages: int = maxi(1, ceili(nd / 3.0)); diary_p = clampi(diary_p, 0, pages - 1)
	for i in range(nd - 1 - diary_p * 3, maxi(-1, nd - 4 - diary_p * 3), -1):
		rv.add_child(para.call("%d. %s" % [i + 1, Story.DIARY[i][0]], 15, P_INK, wr)); rv.add_child(para.call(Story.DIARY[i][1], 13, P_MUTED, wr))
	if pages > 1:
		var nr = HBoxContainer.new(); nr.add_theme_constant_override("separation", 10); nr.alignment = BoxContainer.ALIGNMENT_CENTER; nr.custom_minimum_size.x = wr; rv.add_child(nr)
		for q in [["요즘", -1], ["예전", 1]]:
			var pb = btn(q[0], func(): diary_p += q[1]; open_tab("record"), true); pb.disabled = (diary_p == 0) if q[1] < 0 else (diary_p == pages - 1); nr.add_child(pb)
func _tab_record(body: Control) -> void:
	if game.story(): _tab_journal(body); return
	var G = game.G; var P = game.P
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 8); body.add_child(v)
	var g0 = GridContainer.new(); g0.columns = 2; g0.add_theme_constant_override("h_separation", 16); v.add_child(g0)
	_statrow(g0, "최고 도달", "%d층" % max(G.resume, G.floor))
	_statrow(g0, "총 처치", "%d마리" % G.kills)
	_statrow(g0, "가진 금화", "%d" % G.gold)
	_statrow(g0, "웨이포인트", ", ".join(G.waypoints.map(func(w): return "%d층" % w)))
	v.add_child(_sec_title("몬스터별 처치 수"))
	var ks: Array = G.killsBy.keys()
	ks.sort_custom(func(a, b): return G.killsBy[a] > G.killsBy[b])
	var g = GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 18); g.add_theme_constant_override("v_separation", 4); v.add_child(g)
	if ks.is_empty(): v.add_child(label("아직 쓰러뜨린 몬스터가 없어요.", 13, MUTED))
	for k in ks:
		var nm: String = D.MONSTERS[k].name if D.MONSTERS.has(k) else String(k)
		g.add_child(label(nm, 14, Color("#ffd0c0") if not D.MONSTERS.has(k) else INK)); g.add_child(label("%d" % G.killsBy[k], 14, GOLD, bold))
	if body.has_meta("R"): _doodle(body.get_meta("R"), "ink_doodle_tower")

# 설정: 다른 게임들처럼 "항목 이름(왼쪽 고정폭) | 고르는 버튼(오른쪽)" 줄을 칸별 상자에 담아 두 단으로
func _set_row(name: String, ctrls: Array) -> Control:
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
	var nl = label(name, 13, INK); nl.custom_minimum_size = Vector2(66, 28); nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(nl)
	var cr = HBoxContainer.new(); cr.add_theme_constant_override("separation", 4); cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(cr)
	for c in ctrls:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if c is Button: c.custom_minimum_size = Vector2(max(c.custom_minimum_size.x, 40.0), 26)
		cr.add_child(c)
	return h
func _set_sec(title: String, rows: Array) -> Control:
	# 책장 위에 바로 적기(칸 상자 없이 제목 + 줄)
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 2)
	v.add_child(_sec_title(title))
	for r in rows: v.add_child(r)
	return v
func _toggle(on: bool, fn: Callable) -> Array:
	var a = _chip(HBoxContainer.new(), "켜기", fn.bind(true), on, false); a.get_parent().remove_child(a)
	var b = _chip(HBoxContainer.new(), "끄기", fn.bind(false), not on, false); b.get_parent().remove_child(b)
	return [a, b]
func _choices(opts: Array, cur, fn: Callable) -> Array:
	var out: Array = []
	for o in opts:
		var on: bool = (absf(float(cur) - float(o[0])) < .05) if (typeof(cur) == TYPE_FLOAT or typeof(cur) == TYPE_INT) else cur == o[0]
		var b = _chip(HBoxContainer.new(), o[1], fn.bind(o[0]), on, false); b.get_parent().remove_child(b); out.append(b)
	return out

func _tab_settings(body: Control) -> void:
	var refresh = func(): main.save_settings(); open_tab("settings")
	var lc: Control = body; var rc: Control = body.get_meta("R") if body.has_meta("R") else body
	var outer: Control = rc
	# 왼쪽: 화면 · 소리
	var qf = func(q): main.set_quality(q); open_tab("settings")
	var fpsf = func(on): main.show_fps = on; refresh.call()
	lc.add_child(_set_sec("화면", [
		_set_row("화질", _choices([[1.0, "선명하게"], [.85, "보통"], [.7, "가볍게"]], main.quality, qf)),
		_set_row("FPS 표시", _toggle(main.show_fps, fpsf))]))
	var vols := [[0.0, "끔"], [.35, "작게"], [.7, "보통"], [1.0, "크게"]]
	var mf = func(vv): main.snd.set_music_vol(vv); refresh.call()
	var sf = func(vv): main.snd.sfx_vol = vv; refresh.call()
	lc.add_child(_set_sec("소리", [
		_set_row("배경음", _choices(vols, main.snd.music_vol, mf)),
		_set_row("효과음", _choices(vols, main.snd.sfx_vol, sf))]))
	# 오른쪽: 조작 · 저장 · 게임
	var swf = func(v_): main.pad_swap = v_; refresh.call()
	var ctl_rows: Array = [_set_row("버튼 배치", _choices([[false, "엑스박스식"], [true, "닌텐도식"]], main.pad_swap, swf))]
	if main.pad_connected(): ctl_rows.append(_set_row("컨트롤러", [label(main.pad_name(), 12, MUTED)]))
	rc.add_child(_set_sec("조작", ctl_rows))
	var af = func(mn): main.autosave_min = mn; main.autosave_t = 0.0; refresh.call()
	var savef = func(): game.save(); main.hud.show_toast("저장했어요")
	var sb_ = _plainbtn("지금 저장", savef)
	rc.add_child(_set_sec("저장", [
		_set_row("자동 저장", _choices([[5, "5분"], [10, "10분"], [15, "15분"], [30, "30분"]], main.autosave_min, af)),
		_set_row("직접 저장", [sb_, label("%d번 칸" % (Game.slot + 1), 12, MUTED)])]))
	var devf = func(on): main.dev_desc = on; refresh.call()
	var gm_rows: Array = [_set_row("개발자 설명", _toggle(main.dev_desc, devf)),
		_set_row("나가기", [_plainbtn("처음 화면으로", func(): main.to_title()), _plainbtn("샌드박스", func(): open_sand())])]
	rc.add_child(_set_sec("게임", gm_rows))
	var ver := "개발판"
	if FileAccess.file_exists("res://version.txt"): ver = FileAccess.get_file_as_string("res://version.txt").strip_edges()
	var crd = label("버전 %s  ·  그림 일부: Flare (Clint Bellanger 외, CC-BY-SA 3.0) 가공  ·  고도 엔진" % ver, 11, MUTED); crd.modulate.a = .7
	crd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; crd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crd.queue_free()

# ================= 전체 지도(미니맵을 누르면) =================
class MapView extends Control:
	var ui
	var pic := ColorRect.new()
	var top := Control.new()
	var ink := MapInk.new()
	var o := Vector2.ZERO        # 0,0 칸의 화면 자리
	var k := 10.0                # 한 칸의 화면 크기
	var fr := Rect2()
	func _ready() -> void:
		pic.material = MapInk.mat(); pic.mouse_filter = MOUSE_FILTER_IGNORE; top.mouse_filter = MOUSE_FILTER_IGNORE
		top.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(pic); add_child(top); top.draw.connect(_draw_top)
		resized.connect(_fit); _fit()
	func _fit() -> void:
		var mg: MapGen = ui.game.mg
		ink.update(mg)
		fr = Rect2(Vector2(16, 12), size - Vector2(32, 24))
		var inner := Rect2(fr.position + Vector2(40, 78), fr.size - Vector2(80, 134))
		var bw: float = ink.b1.x - ink.b0.x + 5.0; var bh: float = ink.b1.y - ink.b0.y + 5.0
		k = clampf(min(inner.size.x / bw, inner.size.y / bh), 3.0, 17.0)
		o = inner.position + inner.size / 2 - (Vector2(ink.b0 + ink.b1) / 2.0 + Vector2(.5, .5)) * k
		pic.position = fr.position + Vector2(22, 22); pic.size = fr.size - Vector2(44, 44)
		ink.apply(pic.material, (pic.position - o) / k, pic.size / k, 1.0 / k)
		queue_redraw(); top.queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2(), size), Color(.02, .015, .04, .75))
		draw_style_box(Ui.parch_box(), fr)
	func at(x: float, y: float) -> Vector2: return o + Vector2(x, y) / 32.0 * k
	# 실제 게임 그림을 작게 줄여 도장처럼(발끝이 자리에 오게)
	func stamp(n: String, p: Vector2, h: float, col := Color.WHITE, src := Rect2()) -> void:
		var t := Ui.map_art(n)
		if t == null: return
		if src.size.x <= 0: src = Rect2(Vector2(), t.get_size())
		var w: float = h * src.size.x / src.size.y
		top.draw_texture_rect_region(t, Rect2(p - Vector2(w / 2, h * .92), Vector2(w, h)), src, col)
	# 글자 이름표(종이 색 테두리)
	func tag(p: Vector2, t: String, col := Color("#4a2a1a")) -> void:
		var w: float = Ui.body.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		p.x = clampf(p.x, fr.position.x + 40 + w / 2, fr.end.x - 40 - w / 2)
		var q := p - Vector2(w / 2, 0)
		top.draw_string_outline(Ui.body, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, Color(.98, .92, .76)); top.draw_string(Ui.body, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
	func exit_mark(p: Vector2, name: String, col: Color) -> void:
		var r: float = 9.0
		top.draw_circle(p, r + 2.0, Color("#3a2418")); top.draw_circle(p, r, col)
		# 계단 모양
		for i in 3: top.draw_rect(Rect2(p + Vector2(-5 + i * 3.4, 2.6 - i * 3.0), Vector2(3.6, 2.4 + i * 3.0)), Color("#3a2418"))
		if name != "": tag(p + (Vector2(0, r + 20) if at(ui.game.P.x, ui.game.P.y).distance_to(p) < 60 else Vector2(0, -r - 8)), name)
	func _draw_top() -> void:
		var game: Game = ui.game; var mg := game.mg; var G = game.G; var P = game.P
		var rpg: bool = P.get("mode", "tower") == "rpg"
		# 바깥 숲: 가 본 곳 둘레에 나무 도장(들판·마을)
		if ink.field:
			var th: float = clampf(k * 3.4, 26.0, 46.0); var stp: int = maxi(2, int(ceil(th * .55 / k)))
			for j in range(0, mg.MH, stp):
				for i in range(0, mg.MW, stp):
					var hh := MapGen.hash2(i, j)
					var x: int = i + hh % stp; var y: int = j + (hh / 7) % stp
					var near := false      # 숲은 땅 둘레 몇 칸만(판 전체를 나무로 메우지 않게)
					for dv in MapGen.DIR8:
						for q in [2, 4, 6]:
							if mg.at(x + dv.x * q, y + dv.y * q) == 0: near = true
					if not near: continue
					if mg.at(x, y) == 0 or mg.at(x, y - 1) == 0 or not (ink.known(x, y) or ink.known(x, y + 2) or ink.known(x + 2, y) or ink.known(x - 2, y) or ink.known(x, y - 2)): continue
					var tp := o + Vector2(x + .5, y + .9) * k
					if not fr.grow(-24).has_point(tp - Vector2(0, th * .5)): continue
					stamp(["nat_oak_a", "nat_pine_a", "nat_oak_b", "nat_pine_b"][hh % 4], tp, th * (.8 + (hh % 5) * .07), Color(1.0, .93, .78, .95))
		if mg.town != null and G.floor == 0:
			for d in mg.decor:
				if d.kind == "bld" and String(d.get("id", "")).begins_with("bld_house") and mg.is_seen(d.pos.x, d.pos.y): stamp(d.id, at(d.pos.x, d.pos.y), clampf(k * 8.0, 44.0, 70.0))
			for n in G.npcs:
				if mg.is_seen(n.x, n.y) and not String(n.id).begins_with("v"):
					top.draw_circle(at(n.x, n.y), 7.0, Color("#3a2418")); top.draw_circle(at(n.x, n.y), 5.2, Color("#7fbf5a")); tag(at(n.x, n.y) + Vector2(0, -9), String(n.name))
		var ih: float = clampf(k * 2.2, 18.0, 30.0)
		for c in G.chests:
			if not c.open and mg.is_seen(c.x, c.y): stamp("prop_chest_closed", at(c.x, c.y), ih)
		if G.portal != null:
			var pt := Ui.map_art("fx_portal_blue")
			if pt != null: stamp("fx_portal_blue", at(G.portal.x, G.portal.y), ih * 1.5, Color.WHITE, Rect2(0, 0, pt.get_width() / 8.0, pt.get_height()))
			tag(at(G.portal.x, G.portal.y) + Vector2(0, -ih * 1.5 - 3), "포탈")
		if G.floor > 0:
			var nm := func(f: int) -> String:
				if f == 0: return "마을"
				return String(D.story_area(f).get("name", "다음 지역")) if rpg else "%d층" % f
			if mg.get("down") != null and mg.is_seen(mg.down.x, mg.down.y + 8): exit_mark(at(mg.down.x, mg.down.y), nm.call(G.floor - 1), Color("#cdb893"))
			if mg.stairs != null and mg.stairs.found: exit_mark(at(mg.stairs.x, mg.stairs.y), nm.call(G.floor + 1), Color("#f2c14a"))
			if mg.door != null and mg.is_seen(mg.door.x, mg.door.y): exit_mark(at(mg.door.x, mg.door.y), "안으로" if mg.terrace else "테라스", Color("#8fb6dc"))
		for e in G.enemies:
			if e.isBoss and not e.dead and mg.is_seen(e.x, e.y): stamp("fx_e_skull", at(e.x, e.y) + Vector2(0, 12), 30.0, Color.WHITE, Rect2(0, 0, Ui.map_art("fx_e_skull").get_height(), Ui.map_art("fx_e_skull").get_height()))
		# 나: 얼굴 액자 핀
		var pp := at(P.x, P.y); var c0 := pp + Vector2(0, -25)
		top.draw_set_transform(pp, 0, Vector2(1, .45)); top.draw_circle(Vector2.ZERO, 8, Color(.15, .08, .05, .35)); top.draw_set_transform(Vector2.ZERO)
		top.draw_colored_polygon(PackedVector2Array([pp, c0 + Vector2(-10, 11), c0 + Vector2(10, 11)]), Color("#a8321e"))
		top.draw_circle(c0, 17.5, Color("#a8321e")); top.draw_circle(c0, 15.0, Color("#fbeecb"))
		var ft := Ui.v2tex("pt_hero_" + String(P.get("hero", "girl")))
		if ft != null:      # 동그랗게 오려 넣은 얼굴
			var pts := PackedVector2Array(); var uvs := PackedVector2Array()
			for i in 28:
				var v := Vector2.RIGHT.rotated(TAU * i / 28.0); pts.append(c0 + v * 15.0); uvs.append(Vector2(.5, .42) + v * .4)
			top.draw_colored_polygon(pts, Color.WHITE, uvs, ft)
		var t: String = ("옥상" if G.floor == D.ROOF else "%d층" % G.floor) if G.floor else "마을"
		if rpg and G.floor > 0: t = String(D.story_area(G.floor).get("name", t))
		if G.get("grave") != null: t = String(Game.GRAVE_MAPS[G.grave.map].name)
		var tw: float = Ui.display.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var cx: float = fr.get_center().x
		top.draw_string_outline(Ui.display, Vector2(cx - tw / 2, fr.position.y + 44), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(.95, .84, .62)); top.draw_string(Ui.display, Vector2(cx - tw / 2, fr.position.y + 44), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#8a3b1e"))
		tag(Vector2(cx, fr.end.y - 26), "화면을 누르면 돌아가요", Color("#6e5a45"))
	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or ev.is_action_pressed("ui_accept") or ev.is_action_pressed("ui_cancel"):
			accept_event(); ui.close_map()

static var _mart := {}
static func map_art(n: String) -> Texture2D:
	if not _mart.has(n): _mart[n] = load("res://art/%s.png" % n) if ResourceLoader.exists("res://art/%s.png" % n) else null
	return _mart[n]

func open_map() -> void:
	if game.G == null or game.G.state != "play": return
	_no_title_grad(); _begin("map", 0.0)
	game.set_state("map")
	var mv = MapView.new(); mv.ui = self; mv.set_anchors_preset(Control.PRESET_FULL_RECT); mv.name = "mapview"; mv.focus_mode = Control.FOCUS_ALL
	var old = root.get_node_or_null("mapview")
	if old: old.queue_free()
	root.add_child(mv); mv.grab_focus()

func close_map() -> void:
	var old = root.get_node_or_null("mapview")
	if old: old.queue_free()
	hide_all(); game.set_state("play")

func close_bag() -> void:
	var sa = root.get_node_or_null("sellask")
	if sa:
		sa.queue_free()                  # 판매 확인창이 떠 있으면 그것만 닫기
		if bag_sel != null and bag_sel.from == "bag": _focus_key("bag:%d" % bag_sel.i)
		return
	var c = root.get_node_or_null("bagclose")
	if c: c.queue_free()
	if tab_ret == "pause" and not trade_bag:
		tab_ret = ""; game.set_state("pause"); open_pause(); return
	if trade_bag:
		# 거래 중 연 가방이면 다시 가게로
		trade_bag = false
		for n in game.G.npcs:
			if n.id == "shop":
				open_talk(n); return
	hide_all(); game.set_state("play"); game.save()

# ================= 샌드박스 =================
func open_sand() -> void:
	_no_title_grad()
	if game.G.sb == null: game.G.sb = {god = false, mana = false, nocd = false, still = false}
	game.set_state("sandbox"); _render_sand()

func _chip(box_: Control, t: String, fn: Callable, pressed = null, sand := true) -> Button:
	var b = Button.new(); b.text = t; b.focus_mode = Control.FOCUS_ALL
	var on: bool = pressed == true
	# 책장에 적힌 선택지: 안 고른 것은 글씨만, 고른 것은 옅은 금빛 칸 + 가는 테두리(장식 없이)
	b.add_theme_stylebox_override("normal", chip_box(on)); b.add_theme_stylebox_override("hover", chip_box(on, true)); b.add_theme_stylebox_override("pressed", chip_box(true))
	b.add_theme_font_override("font", body); b.add_theme_font_size_override("font_size", 13)
	b.add_theme_constant_override("outline_size", 0)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, P_INK if on else P_MUTED)
	if sand:
		b.pressed.connect(func():
			main.snd.play("click"); fn.call(); _render_sand())
	else:
		b.pressed.connect(func():
			main.snd.play("click"); fn.call())          # 설정 화면 칩: 샌드박스로 넘어가지 않게
	box_.add_child(b); return b

func _grp(parent: Control, t: String) -> VBoxContainer:
	var g = VBoxContainer.new(); g.add_theme_constant_override("separation", 6)
	g.add_child(label(t, 11, MUTED)); parent.add_child(g); return g

func _chips(g: Control) -> HFlowContainer:
	var c = HFlowContainer.new(); c.add_theme_constant_override("h_separation", 6); c.add_theme_constant_override("v_separation", 6); g.add_child(c); return c

func _lvrow(g: Control, name: String, val: int, mx: int, set_: Callable) -> void:
	var r = HBoxContainer.new(); r.add_theme_constant_override("separation", 8)
	var n = label(name, 13); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(n)
	_chip(r, "−", func(): set_.call(max(0, val - 1)))
	var v = label(str(val), 13, GOLD); v.custom_minimum_size.x = 30; v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(v)
	_chip(r, "+", func(): set_.call(min(mx, val + 1)))
	_chip(r, "최대", func(): set_.call(mx))
	g.add_child(r)

func _render_sand() -> void:
	var sv = scroll.scroll_vertical
	_begin("sand", .88, BoxContainer.ALIGNMENT_BEGIN)
	var G = game.G; var P = game.P
	# 다른 창처럼 책 한 권: 왼쪽 장(치트·이동·레벨·마법), 오른쪽 장(강화·보조·장비·소환). 길면 장 안에서 아래로
	var bk := _book("", true); box.add_child(bk[0])
	_book_close_tab(bk[0], func(): main.resume())
	var body_: VBoxContainer = bk[1]; var rbody: VBoxContainer = bk[2]
	body_.add_theme_constant_override("separation", 14); rbody.add_theme_constant_override("separation", 14)
	body_.add_child(_sec_title("샌드박스"))
	var hp = hl("테스트 전용 설정이에요. 오른쪽 아래 X를 누르면 게임으로 돌아갑니다.", 12, MUTED); hp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; body_.add_child(hp)
	var c = _chips(_grp(body_, "치트"))
	for kv in [["무적", "god"], ["무한 마나", "mana"], ["보조 마법 쿨타임 없음", "nocd"], ["적 멈춤", "still"]]:
		var key: String = kv[1]
		var tog = func(): G.sb[key] = not G.sb[key]
		_chip(c, kv[0], tog, G.sb[key])
	_chip(c, "체력·마나 회복", func():
		P.hp = P.maxhp; P.mp = P.maxmp)
	c = _chips(_grp(body_, "층 이동 (지금 %d층)" % G.floor))
	for f in range(1, D.ROOF + 1):
		if f > 20 and f % 5 != 0 and f % 10 != 1 and f != D.LAST_FLOOR: continue
		var gf = func(): game.sand_goto(f)
		_chip(c, "옥상" if f == D.ROOF else ("%d★" % f if D.boss_kind(f) != "" else str(f)), gf, f == G.floor)
	c = _chips(_grp(body_, "레벨 (지금 Lv %d)" % P.lv))
	_chip(c, "+1 (스킬 선택)", func(): game.gain_xp((P.next - P.xp) / game.diff_d().reward + .5))
	_chip(c, "+5 즉시", func():
		P.lv += 5; P.next = Game.xp_need(P.lv); game.recalc(); P.hp = P.maxhp; P.mp = P.maxmp)
	var g = _grp(body_, "주 마법 단계")
	for id in D.PRIM_ORDER:
		_lvrow(g, D.PRIMARIES[id].name, P.prim[id], D.PRIMARY_MAX, func(v):
			P.prim[id] = v
			if not game.active_list().has(P.active): P.active = game.active_list()[0] if game.active_list().size() else id
			if v == 0 and P.fusion != null and id in String(P.fusion): P.fusion = null
			if game.active_list().is_empty():
				P.prim[id] = 1; P.active = id)
	c = _chips(_grp(body_, "융합 마법 (두 계열을 1단계 이상으로 맞춰줘요)"))
	var nof = func():
		P.fusion = null
		if not game.active_list().has(P.active) and game.active_list().size(): P.active = game.active_list()[0]
	_chip(c, "없음", nof, P.fusion == null)
	for key in D.FUSIONS.keys():
		var fz = func():
			for k in String(key).split("+"):
				if not P.prim[k]: P.prim[k] = 1
			P.fusion = key; P.active = key
		_chip(c, D.FUSIONS[key].name, fz, P.fusion == key)
	body_ = rbody
	g = _grp(body_, "계열 강화")
	for s in D.SUBS: _lvrow(g, "%s · %s" % [s.name, D.PRIMARIES[s.of].name], P.subs.get(s.id, 0), s.max, func(v): P.subs[s.id] = v)
	g = _grp(body_, "보조 마법 (칸 제한 무시)")
	for s in D.SECONDARIES:
		_lvrow(g, s.name, P.sec.get(s.id, 0), s.max, func(v):
			P.sec[s.id] = v
			if v and not P.secOrder.has(s.id): P.secOrder.append(s.id)
			if not v:
				P.sec.erase(s.id); P.secOrder.erase(s.id))
	g = _grp(body_, "수련")
	for s in D.PASSIVES:
		_lvrow(g, s.name, P["pass"].get(s.id, 0), s.max, func(v):
			P["pass"][s.id] = v; game.recalc())
	c = _chips(_grp(body_, "장비 받기 (가방으로)"))
	for r in D.RAR_ORDER:
		_chip(c, "%s 장비" % D.RAR[r].name, func():
			if P.bag.size() < P.bagMax:
				P.bag.append(game.make_item(r, max(1, G.floor))); G.bagNew = true)
	_chip(c, "강화석 +5", func(): P.stones = int(P.get("stones", 0)) + 5)
	c = _chips(_grp(body_, "몬스터 소환 (주변에 3마리)"))
	for id in D.MONSTERS.keys(): _chip(c, D.MONSTERS[id].name, func(): game.sand_spawn(id))
	c = _chips(_grp(body_, "보스 소환"))
	for f in D.BOSSES.keys(): _chip(c, D.BOSSES[f].name, func(): game.sand_boss(f))
	_chip(c, "적 모두 제거", func():
		G.enemies = []; G.eshots = []; G.bossMax = 0.0)
	main.hud.build_buttons()
	_focus_first()
	var scs: Array = [bk[1].get_parent(), bk[2].get_parent()]
	await get_tree().process_frame
	scroll.scroll_vertical = sv
	for i in 2:
		if is_instance_valid(scs[i]): scs[i].scroll_vertical = sand_sv[i]
		scs[i].scroll_ended.connect(func(): sand_sv[i] = scs[i].scroll_vertical)
		scs[i].get_v_scroll_bar().value_changed.connect(func(v): sand_sv[i] = int(v))
var sand_sv := [0, 0]

# 뒤로(안드로이드 뒤로 버튼·패드 B)
func back() -> bool:
	match cur:
		"new": open_title(); return true
		"slots":
			del_ask = -1; open_title(); return true
		"start": return false
		"intro", "cut": return true
		"first":
			if game.story() and int(game.P.get("tut", 99)) == 1: return true      # 튜토리얼 볼트 고르기는 꼭 하나 골라야
			main.first_back(); return true
		"talk": close_talk(); return true
		"bag": close_bag(); return true
		"sand", "pause": main.resume(); return true
		"gate":
			hide_all(); game.set_state("play"); return true
		"map":
			close_map(); return true
		"level", "end": return true
	return false
