extends Control
class_name Cutscene
# 조작 없는 웹툰식 컷신.
# 컷이 아래에서 미끄러져 올라오고, 말풍선·내레이션·효과음 글자가 차례로 뜬다.
# 칸마다 저절로 넘어감 · 누르면 다음 컷 · 길게 누르면(0.8초) 전체 건너뛰기.
# 어두운 컷(dark)은 채도 낮춤 + 푸른 회색 + 흐르는 안개 + 가장자리 어둡게(+비)로 덮는다.
# 그림: res://art/cut/<img>.png(또는 .jpg)가 있으면 쓰고, 없으면 임시 그림(색 그라데이션 + 장면 이름).

# 줄 종류: n 내레이션 · s 대사(이름, 글) · t 속마음 · x 효과음 · c 군중(여러 개 겹침)
const PROLOGUE := [
	# 1장. 웃는 얼굴 뒤
	{img = "p01_ballroom", dark = true, ph = "황궁 연회장 · 샹들리에", lines = [["n", "로웬 백작가의 외동딸, 세레나 로웬."]]},
	{img = "p02_serena_fan", dark = true, ph = "부채를 든 세레나 · 완벽한 미소", lines = [["n", "나는 언제나 귀족다웠다."]]},
	{img = "p03_whisper", dark = true, ph = "부채로 입을 가린 귀부인들", lines = [["c", "로웬가 근처에선 겨울에도 꽃이 핀대요."], ["c", "그 집 딸 눈이 가끔 빛난다던데?"], ["c", "요즘 마녀 사냥이 한창인데…"]]},
	{img = "p04_fan_hand", dark = true, ph = "부채를 쥔 하얗게 질린 손가락", lines = [["t", "아니야. 아니라고 말하고 싶었다."]]},
	{img = "p05_half_smile", dark = true, ph = "미소를 지키는 얼굴 반쪽", lines = [["t", "하지만 귀족은 변명하지 않는다."]]},
	# 2장. 겹쳐 오는 억울함
	{img = "p06_teacup", dark = true, fx = "shake", ph = "깨지는 찻잔", lines = [["x", "쨍그랑"], ["s", "레너드", "세레나 영애, 이 약혼은 없던 일로 하지."]]},
	{img = "p07_leonard", dark = true, ph = "비웃는 약혼자 레너드", lines = [["s", "세레나", "이유를 여쭤봐도 될까요."], ["s", "레너드", "마녀랑 혼인할 생각은 없거든."]]},
	{img = "p08_maid_shout", dark = true, ph = "응접실 · 외치는 하녀", lines = [["s", "하녀", "왕녀 전하의 브로치가… 영애 방에서 나왔어요!"]]},
	{img = "p09_brooch", dark = true, ph = "은빛 장미 브로치 · 희미한 빛", lines = [["s", "세레나", "이건… 어머니가 주신 거예요. 왕녀 전하 것이 아니에요."], ["c", "어머, 훔친 것도 모자라 거짓말까지."]]},
	{img = "p10_window_tear", dark = true, ph = "밤 창가 · 눈물 한 방울", lines = [["t", "울면 지는 거야. 내일도 웃어야 해."]]},
	# 3장. 잡으러 오다
	{img = "p11_gate_torch", dark = true, fx = "shake", ph = "성문 앞 횃불 수십 개", lines = [["x", "쾅! 쾅!"]]},
	{img = "p12_decree", dark = true, ph = "왕실 문장 두루마리 · 기사단장", lines = [["s", "기사단장", "왕명이다. 로웬가는 마녀를 품은 죄로 작위와 재산을 몰수한다!"]]},
	{img = "p13_father", dark = true, ph = "끌려가는 아버지", lines = [["s", "아버지", "세레나! 그 브로치를 절대 놓지 마라!"]]},
	{img = "p14_banner", dark = true, ph = "찢겨 떨어지는 가문 깃발", lines = [["x", "촤악—"]]},
	# 4장. 뒷문
	{img = "p15_martha_run", dark = true, ph = "어두운 복도 · 손을 잡아끄는 하녀 마사", lines = [["s", "마사", "아가씨, 이쪽으로요!"]]},
	{img = "p16_martha_brooch", dark = true, ph = "브로치를 가슴에 꽂아 주는 마사", lines = [["s", "마사", "이게 로웬가의 전부예요. 언젠가… 누군가는 알아줄 거예요."], ["s", "세레나", "뭘…? 마사, 뭘 알아준다는 거야?"]]},
	{img = "p17_martha_door", dark = true, ph = "문을 막아선 마사", lines = [["s", "마사", "가세요! 돌아보지 말고!"]]},
	# 5장. 진흙 길
	{img = "p18_mud_run", dark = true, rain = true, ph = "비 · 진흙 · 맨발", lines = [["x", "철벅 철벅"], ["n", "어제까지 비단 구두를 신던 발이었다."]]},
	{img = "p19_crowd", dark = true, rain = true, ph = "돌을 든 군중의 실루엣", lines = [["c", "마녀다!"], ["c", "로웬의 마녀를 태워라!"]]},
	{img = "p20_stone", dark = true, rain = true, fx = "shake", ph = "이마를 스친 돌 · 피 한 줄기", lines = [["s", "세레나", "난 마녀가 아니야! 난 아무것도… 아무것도 안 했어!"]]},
	# 6장. 벼랑
	{img = "p21_cliff", dark = true, rain = true, fx = "thunder", ph = "벼랑 끝 · 뒤엔 횃불 · 번개", lines = [["x", "콰르릉!"]]},
	{img = "p22_spears", dark = true, rain = true, ph = "창을 겨눈 기사들", lines = [["s", "기사단장", "끝이다, 마녀."]]},
	{img = "p23_grip", dark = true, rain = true, ph = "브로치를 움켜쥔 손", lines = [["s", "세레나", "누가… 누가 좀…"]]},
	{img = "p24_mouth", dark = true, rain = true, ph = "입만 보이는 클로즈업", lines = [["s", "세레나", "살려 줘."]]},
	{img = "p25_burst", dark = true, fx = "light", ph = "하얀 빛이 터진다 · 꺼지는 횃불", lines = [["x", "번쩍——!"]]},
	{img = "p26_hands", dark = true, ph = "제 손을 내려다보는 세레나", lines = [["s", "세레나", "…이게, 뭐야? 내가… 이걸…?"]]},
	{img = "p27_knights_fear", dark = true, ph = "겁에 질린 기사들", lines = [["s", "기사", "보, 봐라! 진짜 마녀다!"]]},
	{img = "p28_fall", dark = true, fx = "white", ph = "무너지는 벼랑 · 떨어지는 세레나", lines = [["x", "우르르——"]]},
	# 7장. 눈을 뜨다(색이 돌아옴)
	{img = "p29_attic", ph = "다락방 천장 · 햇살", lines = [["x", "째깍… 째깍…"]]},
	{img = "p30_wake", ph = "벌떡 일어난 소녀", lines = [["s", "나", "하아…! 살아… 있어?"]]},
	{img = "p31_mirror", ph = "거울 속 처음 보는 열네 살 소녀", lines = [["s", "나", "이 얼굴… 누구야?"]]},
	{img = "p32_brooch_now", ph = "가슴의 낡은 은빛 장미 브로치", lines = [["s", "나", "이건… 왜 여기에…"]]},
	{img = "p33_window", ph = "창밖 · 빗자루 배달부 · 떠 있는 가로등", lines = [["s", "나", "…마법? 저게 전부… 마법이야?"]]},
	{img = "p34_student_card", ph = "책상 위 학생증 · 아르카나 마법학원 신입생", lines = [["t", "마녀라고 불태우던 세상이… 마법을 가르친다고?"]]},
]

const HOLD_SKIP := .8
var cuts: Array = []
var idx := -1
var t_cut := 0.0          # 이번 컷이 지난 시간
var dur := 3.0            # 이번 컷 길이
var hold := 0.0           # 누르고 있는 시간
var pressing := false
var done_cb: Callable
var font: Font
var stage: Control        # 지금 컷
var old: Control          # 나가는 컷
var skip_bar: ProgressBar
var hint: Label
var flash: ColorRect
static var _dark_sh: Shader

func play(list: Array, f: Font, on_done: Callable) -> void:
	cuts = list; font = f; done_cb = on_done
	set_anchors_preset(Control.PRESET_FULL_RECT); size = vs(); mouse_filter = Control.MOUSE_FILTER_STOP
	var bgc := ColorRect.new(); bgc.color = Color("#08070c"); bgc.set_anchors_preset(Control.PRESET_FULL_RECT); bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bgc)
	flash = ColorRect.new(); flash.color = Color(1, 1, 1, 0); flash.set_anchors_preset(Control.PRESET_FULL_RECT); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; flash.z_index = 5; add_child(flash)
	hint = Label.new(); hint.text = "누르면 다음 · 길게 누르면 건너뛰기"; hint.add_theme_font_override("font", f); hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, .45)); hint.z_index = 6; hint.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(hint)
	skip_bar = ProgressBar.new(); skip_bar.show_percentage = false; skip_bar.max_value = 1.0; skip_bar.z_index = 6; skip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fg := StyleBoxFlat.new(); fg.bg_color = Color("#f3e6c8"); var bgs := StyleBoxFlat.new(); bgs.bg_color = Color(1, 1, 1, .12)
	skip_bar.add_theme_stylebox_override("fill", fg); skip_bar.add_theme_stylebox_override("background", bgs); skip_bar.visible = false; add_child(skip_bar)
	_next()

func vs() -> Vector2: return get_viewport_rect().size
func k() -> float: return clamp(vs().y / 620.0, .85, 1.8)      # 글자 크기 배율(화면 높이 기준)

func _process(dt: float) -> void:
	var v := vs()
	hint.position = Vector2(v.x - hint.get_minimum_size().x - 18, v.y - 30)
	skip_bar.size = Vector2(160, 5); skip_bar.position = Vector2(v.x - 178, v.y - 38)
	if pressing:
		hold += dt; skip_bar.visible = hold > .15; skip_bar.value = hold / HOLD_SKIP
		if hold >= HOLD_SKIP: _finish(); return
	t_cut += dt
	if stage and stage.has_meta("img"):      # 천천히 다가가기
		var im: Control = stage.get_meta("img")
		var k: float = 1.0 + .06 * clamp(t_cut / max(dur, .1), 0.0, 1.0)
		im.scale = Vector2(k, k)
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
	idx += 1
	if idx >= cuts.size(): _finish(); return
	var c: Dictionary = cuts[idx]
	t_cut = 0.0
	var chars := 0
	for l in c.lines: chars += String(l[-1]).length()
	dur = clamp(2.2 + chars * .06, 2.6, 5.0)
	if old: old.queue_free()
	old = stage
	if old:
		var to := create_tween(); to.set_parallel(true)
		to.tween_property(old, "position:y", old.position.y - vs().y * .9, .45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		to.tween_property(old, "modulate:a", 0.0, .45)
	stage = _make_cut(c)
	add_child(stage); move_child(stage, 1)
	var v := vs()
	var target: Vector2 = stage.position
	stage.position = target + Vector2(0, v.y * .7); stage.modulate.a = 0.0
	var ti := create_tween(); ti.set_parallel(true)
	ti.tween_property(stage, "position", target, .5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ti.tween_property(stage, "modulate:a", 1.0, .35)
	_fx(String(c.get("fx", "")), c)
	_lines(c)

# 컷 하나: 흰 테두리 칸 + 그림(임시 그림) + 어두운 처리
func _make_cut(c: Dictionary) -> Control:
	var v := vs()
	var w: float = min(v.x * .78, v.y * 1.55); var h: float = min(v.y * .74, w * .62)
	var holder := Control.new(); holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size = Vector2(w, h); holder.position = Vector2((v.x - w) / 2, (v.y - h) / 2 - v.y * .02)
	holder.pivot_offset = holder.size / 2; holder.rotation = deg_to_rad(randf_range(-1.2, 1.2))
	var frame := Panel.new(); var fs := StyleBoxFlat.new(); fs.bg_color = Color("#f6f1e6"); fs.border_color = Color("#111"); fs.set_border_width_all(3)
	fs.shadow_color = Color(0, 0, 0, .6); fs.shadow_size = 14
	frame.add_theme_stylebox_override("panel", fs); frame.size = holder.size + Vector2(14, 14); frame.position = Vector2(-7, -7); frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(frame)
	var clip := Control.new(); clip.clip_contents = true; clip.size = holder.size; clip.mouse_filter = Control.MOUSE_FILTER_IGNORE; holder.add_child(clip)
	var tex: Texture2D = _art(String(c.img))
	var im := TextureRect.new(); im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	im.size = holder.size; im.pivot_offset = holder.size / 2
	if tex: im.texture = tex
	else:
		im.texture = _placeholder(c)
		var pl := Label.new(); pl.text = "[임시 그림] " + String(c.get("ph", c.img)); pl.add_theme_font_override("font", font); pl.add_theme_font_size_override("font_size", 15)
		pl.add_theme_color_override("font_color", Color(1, 1, 1, .55)); pl.position = Vector2(14, holder.size.y - 30); pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(pl)
	clip.add_child(im); clip.move_child(im, 0)
	holder.set_meta("img", im)
	if c.get("dark", false):
		var m := ShaderMaterial.new(); m.shader = _dark_shader()
		m.set_shader_parameter("rain", 1.0 if c.get("rain", false) else 0.0)
		m.set_shader_parameter("fog", .55)
		im.material = m
	return holder

func _art(id: String) -> Texture2D:
	for ext in [".png", ".jpg", ".webp"]:
		var p := "res://art/cut/%s%s" % [id, ext]
		if ResourceLoader.exists(p): return load(p)
	return null

# 임시 그림: 장면마다 다른 색 그라데이션(어두운 장면은 처리기가 덮으니 원래 색으로)
func _placeholder(c: Dictionary) -> Texture2D:
	var hsh: int = abs(String(c.img).hash())
	var hue: float = float(hsh % 360) / 360.0
	var g := Gradient.new()
	if c.get("dark", false):
		g.set_color(0, Color.from_hsv(hue, .55, .55)); g.set_color(1, Color.from_hsv(fmod(hue + .08, 1.0), .7, .18))
	else:
		g.set_color(0, Color("#fff4d6")); g.set_color(1, Color("#9fc8e8"))
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 256; t.height = 160
	t.fill_from = Vector2(.2, 0); t.fill_to = Vector2(.8, 1)
	return t

static func _dark_shader() -> Shader:
	if _dark_sh: return _dark_sh
	_dark_sh = Shader.new()
	_dark_sh.code = """
shader_type canvas_item;
uniform float sat = 0.25;     // 채도(0 흑백 ~ 1 원래)
uniform vec3 tint = vec3(0.62, 0.70, 0.82);
uniform float fog = 0.55;     // 안개 짙기
uniform float rain = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float v = 0.0; float a = .5; for(int i=0;i<4;i++){ v += a*n(p); p *= 2.0; a *= .5; } return v; }
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(.299, .587, .114));
	vec3 col = mix(vec3(l), c.rgb, sat) * tint;
	// 흐르는 안개: 아래·가장자리에서 짙고, 가운데는 조금 걷힘
	float t = TIME * .04;
	float f = fbm(UV * vec2(3.0, 2.0) + vec2(t, t * .3)) * .7 + fbm(UV * 6.0 - vec2(t * 1.7, 0.0)) * .3;
	float edge = smoothstep(.15, .75, length((UV - vec2(.5, .45)) * vec2(1.0, 1.25)));
	float bottom = smoothstep(.45, 1.0, UV.y);
	float fa = clamp(f * fog * (.45 + edge * .8 + bottom * .6), 0.0, .85);
	col = mix(col, vec3(.72, .76, .82), fa);
	// 비
	if (rain > 0.5) {
		vec2 ru = vec2(UV.x * 90.0 + UV.y * 18.0, UV.y * 6.0 + TIME * 9.0);
		float r = step(.965, h(floor(ru))) * smoothstep(.0, .6, fract(ru.y));
		col += vec3(r * .35);
	}
	// 가장자리 어둡게
	col *= 1.0 - .55 * smoothstep(.35, .95, length(UV - .5) * 1.3);
	COLOR = vec4(col, c.a);
}
"""
	return _dark_sh

func _fx(k: String, _c: Dictionary) -> void:
	match k:
		"shake":
			var base: Vector2 = stage.position
			var sh := create_tween().set_loops(5)
			sh.tween_property(stage, "position", base + Vector2(9, -4), .045); sh.tween_property(stage, "position", base + Vector2(-8, 5), .045); sh.tween_property(stage, "position", base, .045)
		"thunder":
			flash.color = Color(.85, .9, 1, .8); create_tween().tween_property(flash, "color:a", 0.0, .5)
		"light":
			flash.color = Color(1, 1, 1, 1); var tw := create_tween(); tw.tween_interval(.15); tw.tween_property(flash, "color:a", 0.0, 1.2)
		"white":
			var tw := create_tween(); tw.tween_interval(1.4); tw.tween_property(flash, "color:a", 1.0, 1.2); tw.tween_interval(.4); tw.tween_property(flash, "color:a", 0.0, .8)

# 글: 컷 위에 차례로 뜬다
func _lines(c: Dictionary) -> void:
	var w: float = stage.size.x; var hh: float = stage.size.y
	var n := 0; var crowd := 0; var says := 0
	for l in c.lines:
		var kind: String = l[0]; var txt: String = l[-1]
		var node: Control
		var pos := Vector2.ZERO
		match kind:
			"n":
				node = _box(txt, Color(.06, .05, .08, .86), Color("#f3e6c8"), 17, 4, false); pos = Vector2(18, 16)
			"t":
				node = _box(txt, Color(1, 1, 1, .0), Color("#ffffff"), 18, 0, false); pos = Vector2(w * .5 - 10, hh * .7)
				(node.get_child(0) as Label).add_theme_color_override("font_outline_color", Color("#1a1420")); (node.get_child(0) as Label).add_theme_constant_override("outline_size", 6)
			"x":
				node = _box(txt, Color(0, 0, 0, 0), Color("#fff1c9"), 40, 0, false); pos = Vector2(w * .62, hh * .12)
				var lb := node.get_child(0) as Label; lb.add_theme_color_override("font_outline_color", Color("#1a0c06")); lb.add_theme_constant_override("outline_size", 10)
				node.rotation = deg_to_rad(-8)
			"c":
				node = _box(txt, Color(1, 1, 1, .9), Color("#2a1406"), 14, 14, true)
				pos = Vector2([.05, .5, .22, .58][crowd % 4] * w, [.18, .32, .55, .72][crowd % 4] * hh); crowd += 1
				node.rotation = deg_to_rad([-4.0, 3.0, -2.0, 5.0][crowd % 4])
			_:
				var who: String = l[1]
				node = _box(txt, Color("#fffaf0"), Color("#2a1406"), 18, 22, true, who)
				pos = Vector2(w * (.06 if says % 2 == 0 else .44), hh * (.58 if says % 2 == 0 else .2)); says += 1
		node.modulate.a = 0.0; stage.add_child(node)
		node.reset_size()
		pos.x = clamp(pos.x, 6.0, max(6.0, w - node.size.x - 6)); pos.y = clamp(pos.y, 6.0, max(6.0, hh - node.size.y - 6))
		node.position = pos; node.pivot_offset = node.size / 2
		var tw := create_tween(); tw.tween_interval(.35 + n * .7)
		tw.tween_property(node, "modulate:a", 1.0, .2)
		n += 1

func _box(t: String, bgc: Color, fc: Color, fs: int, rad: int, border: bool, who := "") -> Control:
	var pc := PanelContainer.new(); pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new(); st.bg_color = bgc; st.set_corner_radius_all(rad)
	st.content_margin_left = 16; st.content_margin_right = 16; st.content_margin_top = 8; st.content_margin_bottom = 10
	if border: st.border_color = Color("#2a1406"); st.set_border_width_all(3)
	pc.add_theme_stylebox_override("panel", st)
	var l := Label.new(); l.text = (who + "\n" if who != "" and who != "나" else "") + t
	l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", int(fs * k())); l.add_theme_color_override("font_color", fc)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(min(380.0 * k(), max(120.0, t.length() * fs * k() * .62)), 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(l)
	return pc
