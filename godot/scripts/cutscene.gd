extends Control
class_name Cutscene
# 조작 없는 컷신 — "무대 + 웹툰 컷" 섞기.
#  무대(stage): 배경 한 장 위에 캐릭터 스탠딩이 등장·이동·표정 변화·흔들림으로 연기하고 말풍선을 주고받는다.
#               같은 배경이 이어지면 무대를 그대로 두고 캐릭터만 바뀐다.
#  컷(panel):   결정적인 순간만 흰 테두리 웹툰 칸 한 장이 크게 미끄러져 들어온다.
# 칸마다 저절로 넘어감 · 누르면 다음 · 길게 누르면(0.8초) 전체 건너뛰기 · 패드 A 다음 / B 길게 건너뛰기.
# 어두운 장면(dark): 그림은 채도 낮춤+푸른 회색, 화면 위에 흐르는 안개·비·가장자리 어둡게 막을 덮는다.
# 그림 파일(없으면 임시 그림):
#   배경   res://art/cut/<bg>.png        (예: bg_ballroom)
#   인물   res://art/cut/ch_<id>_<face>.png → 없으면 ch_<id>.png
#   컷     res://art/cut/<panel>.png     (예: p_teacup)

# 비트 하나 = 화면 하나.
#  무대: {bg, dark, rain, actors = [[id, x(0~1), face, anim], ...], lines, fx}
#        anim: "" 그대로/스르르 · in_l/in_r 옆에서 들어옴 · out_l/out_r 나감 · shake 흔들림 · fall 쓰러짐 · back 움찔 물러남 · hop 깡충
#  컷:   {panel, dark, rain, ph, lines, fx}
# 줄: ["n", 글] 내레이션 · ["t", 글] 속마음 · ["x", 글] 효과음 · ["c", 글] 군중 · ["s", 인물id, 글] 대사
# fx: shake · thunder · light · white
const NAMES := {serena = "세레나", leonard = "레너드", maid = "하녀", captain = "기사단장", father = "아버지", martha = "마사",
	girl = "", lady_a = "귀부인", lady_b = "귀부인", knight = "기사", villager = "마을 사람"}
const PH_COL := {serena = "#c9a0dc", leonard = "#7f9cc8", maid = "#d8c8a8", captain = "#8a8f99", father = "#9a7b5c", martha = "#b8a58c",
	girl = "#f2b8c6", lady_a = "#d49a9a", lady_b = "#a8c49a", knight = "#7b8088", villager = "#6e655c"}

const PROLOGUE := [
	# 1장. 웃는 얼굴 뒤 — 연회장
	{bg = "bg_ballroom", dark = true, actors = [["serena", .5, "smile", "in_r"]], lines = [["n", "로웬 백작가의 외동딸, 세레나 로웬."]]},
	{bg = "bg_ballroom", dark = true, actors = [["serena", .5, "smile", ""]], lines = [["n", "나는 언제나 귀족다웠다."]]},
	{bg = "bg_ballroom", dark = true, actors = [["lady_a", .14, "fan", "in_l"], ["serena", .5, "smile", ""], ["lady_b", .86, "fan", "in_r"]],
		lines = [["c", "로웬가 근처에선 겨울에도 꽃이 핀대요."], ["c", "그 집 딸 눈이 가끔 빛난다던데?"], ["c", "요즘 마녀 사냥이 한창인데…"]]},
	{bg = "bg_ballroom", dark = true, actors = [["lady_a", .14, "fan", ""], ["serena", .5, "endure", ""], ["lady_b", .86, "fan", ""]],
		lines = [["t", "아니야. 아니라고 말하고 싶었다."], ["t", "하지만 귀족은 변명하지 않는다."]]},
	# 2장. 겹쳐 오는 억울함
	{panel = "p_teacup", dark = true, fx = "shake", ph = "깨지는 찻잔", lines = [["x", "쨍그랑"]]},
	{bg = "bg_ballroom", dark = true, actors = [["serena", .3, "shock", ""], ["leonard", .72, "cold", "in_r"]],
		lines = [["s", "leonard", "세레나 영애, 이 약혼은 없던 일로 하지."], ["s", "serena", "…이유를 여쭤봐도 될까요."], ["s", "leonard", "마녀랑 혼인할 생각은 없거든."]]},
	{bg = "bg_parlor", dark = true, actors = [["serena", .3, "endure", ""], ["maid", .74, "shout", "hop"]],
		lines = [["s", "maid", "왕녀 전하의 브로치가… 영애 방에서 나왔어요!"]]},
	{panel = "p_brooch", dark = true, ph = "세레나 손 위의 은빛 장미 브로치 · 희미한 빛",
		lines = [["s", "serena", "이건… 어머니가 주신 거예요. 왕녀 전하 것이 아니에요."], ["c", "어머, 훔친 것도 모자라 거짓말까지."]]},
	{bg = "bg_parlor", dark = true, actors = [["serena", .5, "sad", ""]], lines = [["t", "울면 지는 거야. 내일도 웃어야 해."]]},
	# 3장. 잡으러 오다 — 성문
	{bg = "bg_gate", dark = true, fx = "shake", actors = [["knight", .7, "", "in_r"], ["captain", .85, "", "in_r"]], lines = [["x", "쾅! 쾅!"]]},
	{bg = "bg_gate", dark = true, actors = [["serena", .2, "shock", "in_l"], ["knight", .7, "", ""], ["captain", .85, "", ""]],
		lines = [["s", "captain", "왕명이다. 로웬가는 마녀를 품은 죄로 작위와 재산을 몰수한다!"]]},
	{bg = "bg_gate", dark = true, actors = [["serena", .2, "shock", ""], ["father", .5, "", "out_r"], ["knight", .7, "", ""], ["captain", .85, "", ""]],
		lines = [["s", "father", "세레나! 그 브로치를 절대 놓지 마라!"], ["x", "촤악—"]]},
	# 4장. 뒷문 — 복도
	{bg = "bg_corridor", dark = true, actors = [["serena", .35, "shock", ""], ["martha", .62, "", "in_r"]], lines = [["s", "martha", "아가씨, 이쪽으로요!"]]},
	{bg = "bg_corridor", dark = true, actors = [["serena", .4, "sad", ""], ["martha", .58, "", ""]],
		lines = [["s", "martha", "이게 로웬가의 전부예요. 언젠가… 누군가는 알아줄 거예요."], ["s", "serena", "뭘…? 마사, 뭘 알아준다는 거야?"]]},
	{bg = "bg_corridor", dark = true, actors = [["serena", .1, "sad", "out_l"], ["martha", .7, "", "back"]], lines = [["s", "martha", "가세요! 돌아보지 말고!"]]},
	{bg = "bg_corridor", dark = true, fx = "shake", actors = [["martha", .55, "", "back"], ["knight", .8, "", "in_r"], ["knight2", .94, "", "in_r"]],
		lines = [["x", "쾅!"], ["s", "knight", "저기다! 로웬의 딸이 뒷문으로 빠졌다!"], ["s", "martha", "못 지나가요!"]]},
	# 5장. 진흙 길
	{bg = "bg_mud", dark = true, rain = true, actors = [["serena", .45, "run", "in_r"]], lines = [["x", "철벅 철벅"], ["n", "어제까지 비단 구두를 신던 발이었다."]]},
	{bg = "bg_mud", dark = true, rain = true, actors = [["serena", .22, "run", ""], ["knight", .72, "", "in_r"], ["captain", .88, "", "in_r"]],
		troop = ["rider", "spear", "torch", "banner", "rider", "spear"],
		lines = [["x", "두두두두—"], ["s", "captain", "놓치지 마라! 마녀를 잡아라!"], ["t", "더… 더 빨리…!"]]},
	{bg = "bg_mud", dark = true, rain = true, actors = [["serena", .08, "run", "out_l"], ["knight", .5, "", ""], ["knight2", .66, "", "in_r"], ["captain", .8, "", ""]],
		troop = ["captain", "halberd", "archer", "torch", "spear", "rider", "torch"],
		lines = [["s", "knight", "마을 쪽으로 몰아라!"]]},
	{bg = "bg_mud", dark = true, rain = true, actors = [["serena", .3, "shock", "in_r"], ["villager", .6, "", "in_r"], ["villager2", .74, "", "in_r"], ["knight", .9, "", "in_r"]],
		lines = [["c", "마녀다!"], ["c", "로웬의 마녀를 태워라!"]]},
	{bg = "bg_mud", dark = true, rain = true, fx = "shake", actors = [["serena", .3, "hurt", "fall"], ["villager", .6, "", ""], ["villager2", .74, "", ""], ["knight", .9, "", ""]],
		lines = [["s", "serena", "난 마녀가 아니야! 난 아무것도… 아무것도 안 했어!"]]},
	# 6장. 벼랑
	{bg = "bg_cliff", dark = true, rain = true, fx = "thunder", actors = [["serena", .18, "hurt", "in_r"]], lines = [["x", "콰르릉!"]]},
	{bg = "bg_cliff", dark = true, rain = true, actors = [["serena", .18, "hurt", ""], ["knight", .68, "", "in_r"], ["captain", .84, "", "in_r"]],
		lines = [["s", "captain", "끝이다, 마녀."], ["s", "serena", "누가… 누가 좀…"]]},
	{panel = "p_grip", dark = true, rain = true, ph = "브로치를 움켜쥔 손", lines = []},
	{panel = "p_mouth", dark = true, rain = true, ph = "입만 보이는 클로즈업", lines = [["s", "serena", "살려 줘."]]},
	{panel = "p_burst", dark = true, fx = "light", ph = "하얀 빛이 터진다 · 한꺼번에 꺼지는 횃불", lines = [["x", "번쩍——!"]]},
	{bg = "bg_cliff", dark = true, actors = [["serena", .18, "shock", ""], ["knight", .74, "", "back"], ["captain", .9, "", "back"]],
		lines = [["s", "serena", "…이게, 뭐야? 내가… 이걸…?"], ["s", "knight", "보, 봐라! 진짜 마녀다!"]]},
	{panel = "p_fall", dark = true, fx = "white", ph = "무너지는 벼랑 · 떨어지는 세레나 · 빛나는 브로치", lines = [["x", "우르르——"]]},
	# 7장. 눈을 뜨다(색이 돌아옴) — 다락방
	{bg = "bg_attic", actors = [], lines = [["x", "째깍… 째깍…"]]},
	{bg = "bg_attic", actors = [["girl", .5, "gasp", "hop"]], lines = [["s", "girl", "하아…! 살아… 있어?"]]},
	{panel = "p_mirror", ph = "거울 속 처음 보는 열네 살 소녀", lines = [["s", "girl", "이 얼굴… 누구야?"]]},
	{bg = "bg_attic", actors = [["girl", .4, "brooch", ""]], lines = [["s", "girl", "이건… 왜 여기에…"]]},
	{panel = "p_window", ph = "창밖 · 빗자루 배달부 · 공중에 뜬 가로등 · 마법 분수", lines = [["s", "girl", "…마법? 저게 전부… 마법이야?"]]},
	{bg = "bg_attic", actors = [["girl", .62, "card", ""]], lines = [["n", "책상 위 학생증 — 「아르카나 마법학원 신입생」"], ["t", "마녀라고 불태우던 세상이… 마법을 가르친다고?"]]},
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
var stage: Control            # 무대(배경 + 인물)
var stage_bg := ""
var bg_img: TextureRect
var fog: ColorRect            # 무대 위 안개·비 막
var actors := {}              # id → Control
var panel: Control            # 지금 떠 있는 웹툰 컷
var txt: Control              # 이번 비트의 글
var skip_bar: ProgressBar
var hint: Label
var flash: ColorRect
static var _grade_sh: Shader
static var _fog_sh: Shader

func play(list: Array, f: Font, on_done: Callable) -> void:
	cuts = list; font = f; done_cb = on_done
	set_anchors_preset(Control.PRESET_FULL_RECT); size = vs(); mouse_filter = Control.MOUSE_FILTER_STOP
	var bgc := ColorRect.new(); bgc.color = Color("#08070c"); bgc.size = vs(); bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bgc)
	flash = ColorRect.new(); flash.color = Color(1, 1, 1, 0); flash.size = vs(); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; flash.z_index = 5; add_child(flash)
	hint = Label.new(); hint.text = "누르면 다음 · 길게 누르면 건너뛰기"; hint.add_theme_font_override("font", f); hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, .45)); hint.z_index = 6; hint.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(hint)
	skip_bar = ProgressBar.new(); skip_bar.show_percentage = false; skip_bar.max_value = 1.0; skip_bar.z_index = 6; skip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fg := StyleBoxFlat.new(); fg.bg_color = Color("#f3e6c8"); var bgs := StyleBoxFlat.new(); bgs.bg_color = Color(1, 1, 1, .12)
	skip_bar.add_theme_stylebox_override("fill", fg); skip_bar.add_theme_stylebox_override("background", bgs); skip_bar.visible = false; add_child(skip_bar)
	_next()

func vs() -> Vector2: return get_viewport_rect().size
func k() -> float: return clamp(vs().y / 620.0, .85, 1.8)      # 글자·인물 크기 배율(화면 높이 기준)

func _process(dt: float) -> void:
	var v := vs()
	hint.position = Vector2(v.x - hint.get_minimum_size().x - 18, v.y - 30)
	skip_bar.size = Vector2(160, 5); skip_bar.position = Vector2(v.x - 178, v.y - 38)
	if pressing:
		hold += dt; skip_bar.visible = hold > .15; skip_bar.value = hold / HOLD_SKIP
		if hold >= HOLD_SKIP: _finish(); return
	t_cut += dt
	var p: float = clamp(t_cut / max(dur, .1), 0.0, 1.0)
	if panel and panel.has_meta("img"): (panel.get_meta("img") as Control).scale = Vector2.ONE * (1.0 + .06 * p)     # 천천히 다가가기
	if bg_img: bg_img.scale = Vector2.ONE * (1.04 + .02 * sin(t_cut * .3))
	for tp in troops.duplicate():
		if not is_instance_valid(tp.n): troops.erase(tp); continue
		tp.t += dt
		(tp.at as AtlasTexture).region.position.x = float(int(tp.t * 10.0) % 6) * tp.fw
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
	dur = clamp(2.0 + chars * .06 + c.lines.size() * .5, 2.6, 6.0)
	if txt: txt.queue_free(); txt = null
	if c.has("panel"): _show_panel(c)
	else:
		_close_panel()
		_show_stage(c)
	_fx(String(c.get("fx", "")))
	_lines(c)

# ================= 무대 =================
func _show_stage(c: Dictionary) -> void:
	var v := vs()
	var bgid: String = c.bg
	if stage == null or bgid != stage_bg or bool(c.get("dark", false)) != bool(stage.get_meta("dark", false)):
		var old := stage
		stage = Control.new(); stage.size = v; stage.mouse_filter = Control.MOUSE_FILTER_IGNORE; stage.clip_contents = true
		stage.set_meta("dark", bool(c.get("dark", false)))
		add_child(stage); move_child(stage, 1)
		bg_img = TextureRect.new(); bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_img.size = v; bg_img.pivot_offset = v / 2
		var tex := _art(bgid)
		bg_img.texture = tex if tex else _ph_bg(bgid, bool(c.get("dark", false)))
		if c.get("dark", false): bg_img.material = _grade_mat()
		stage.add_child(bg_img)
		if tex == null: stage.add_child(_ph_label("[임시 배경] " + bgid, Vector2(16, 12)))
		fog = ColorRect.new(); fog.size = v; fog.mouse_filter = Control.MOUSE_FILTER_IGNORE; fog.z_index = 2
		var fm := ShaderMaterial.new(); fm.shader = _fog_shader(); fog.material = fm; stage.add_child(fog)
		# 위아래 검은 띠(영화처럼)
		for top in [true, false]:
			var bar := ColorRect.new(); bar.color = Color("#08070c"); bar.size = Vector2(v.x, v.y * .07); bar.position = Vector2(0, 0 if top else v.y * .93)
			bar.z_index = 3; bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; stage.add_child(bar)
		actors = {}
		stage.modulate.a = 0.0; create_tween().tween_property(stage, "modulate:a", 1.0, .45)
		if old:
			var to := create_tween(); to.tween_property(old, "modulate:a", 0.0, .35); to.tween_callback(old.queue_free)
		stage_bg = bgid
	var dark := bool(c.get("dark", false))
	(fog.material as ShaderMaterial).set_shader_parameter("fog", .5 if dark else 0.0)
	(fog.material as ShaderMaterial).set_shader_parameter("rain", 1.0 if c.get("rain", false) else 0.0)
	(fog.material as ShaderMaterial).set_shader_parameter("vig", .55 if dark else .18)
	# 인물: 목록에 있는 인물만 남기고, 새로 온 인물은 등장, 빠진 인물은 퇴장
	var want := {}
	for a in c.get("actors", []): want[String(a[0])] = a
	for id in actors.keys():
		if not want.has(id):
			var gone: Control = actors[id]; actors.erase(id)
			var tw := create_tween(); tw.tween_property(gone, "modulate:a", 0.0, .3); tw.tween_callback(gone.queue_free)
	for a in c.get("actors", []): _actor(a, dark)
	if c.has("troop"): _troop(c.troop, dark)

# 추격대: 픽셀 병사들이 오른쪽에서 왼쪽으로 무리 지어 달려 지나감(인물 뒤쪽 줄)
var troops: Array = []     # [{n, frames, fw, t}]
func _troop(list: Array, dark: bool) -> void:
	var v := vs()
	var px: float = v.y * .5 / 84.0           # 도트 한 칸 크기를 모두 같게(병사 키 ≈ 화면 1/4)
	var i := 0
	for id in list:
		var tex: Texture2D = _art("troop_" + String(id))
		if tex == null: continue
		var fw: float = tex.get_width() / 6.0; var fh: float = tex.get_height()
		var at := AtlasTexture.new(); at.atlas = tex; at.region = Rect2(0, 0, fw, fh)
		var tr := TextureRect.new(); tr.texture = at; tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.size = Vector2(fw, fh) * px; tr.z_index = 0
		if dark: tr.material = _grade_mat()
		var lane: float = [.0, .04, .02, .06][i % 4] - .04
		var y: float = v.y * (.9 - lane) - tr.size.y
		var x0: float = v.x + 40 + i * v.x * .15 + randf_range(0, 40)
		tr.position = Vector2(x0, y)
		stage.add_child(tr); stage.move_child(tr, 1)          # 배경 바로 위, 인물 뒤
		var sp: float = v.x * (.42 if String(id) in ["rider", "captain"] else .3)     # 초당 이동 거리
		var go: float = (x0 + tr.size.x + 40) / sp
		var tw := create_tween(); tw.tween_property(tr, "position:x", -tr.size.x - 40, go)
		tw.tween_callback(tr.queue_free)
		troops.append({n = tr, at = at, fw = fw, t = randf() * .5})
		i += 1

func _actor_size() -> Vector2:
	var h: float = vs().y * .74
	return Vector2(h * .42, h)

func _actor(a: Array, dark: bool) -> void:
	var v := vs()
	var id: String = a[0]; var x: float = a[1]; var face: String = a[2]; var anim: String = a[3] if a.size() > 3 else ""
	var sz := _actor_size()
	var target := Vector2(v.x * x - sz.x / 2, v.y * .95 - sz.y)
	var n: Control = actors.get(id)
	var fresh := n == null
	if fresh:
		n = Control.new(); n.size = sz; n.mouse_filter = Control.MOUSE_FILTER_IGNORE; n.pivot_offset = Vector2(sz.x / 2, sz.y)
		n.z_index = 1; stage.add_child(n); actors[id] = n
		n.position = target
	_set_face(n, id, face, dark)
	n.set_meta("tx", target.x + sz.x / 2); n.set_meta("ty", target.y)
	match anim:
		"in_l", "in_r":
			n.position = target + Vector2((-1 if anim == "in_l" else 1) * v.x * .45, 0); n.modulate.a = 0.0
			var tw := create_tween().set_parallel(true)
			tw.tween_property(n, "position", target, .55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "modulate:a", 1.0, .3)
			if face == "run":
				var bob := create_tween().set_loops(4); bob.tween_property(n, "position:y", target.y - 10, .12); bob.tween_property(n, "position:y", target.y, .12)
		"out_l", "out_r":
			# 할 말을 다 하고 나서 나간다
			var tw := create_tween(); tw.tween_interval(max(1.0, cuts[idx].lines.size() * 1.0 + .6))
			tw.tween_property(n, "position", target + Vector2((-1 if anim == "out_l" else 1) * v.x * .5, 0), .6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(n, "modulate:a", 0.0, .6)
			tw.tween_callback(func():
				if actors.get(id) == n: actors.erase(id)
				n.queue_free())
		"shake":
			_shake(n, target)
		"fall":
			var tw := create_tween(); tw.tween_property(n, "position", target, .2)
			tw.tween_property(n, "rotation", deg_to_rad(-10), .25).set_trans(Tween.TRANS_BACK)
			tw.parallel().tween_property(n, "position:y", target.y + sz.y * .12, .25)
		"back":
			var tw := create_tween(); tw.tween_property(n, "position", target + Vector2((40 if x > .5 else -40) * k(), 0), .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"hop":
			var tw := create_tween(); tw.tween_property(n, "position", target - Vector2(0, 26 * k()), .12); tw.tween_property(n, "position", target, .18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_:
			n.rotation = 0.0
			if fresh: n.modulate.a = 0.0; create_tween().tween_property(n, "modulate:a", 1.0, .35)
			else: create_tween().tween_property(n, "position", target, .45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _set_face(n: Control, id: String, face: String, dark: bool) -> void:
	var key := id + "|" + face
	if n.get_meta("key", "") == key: return
	n.set_meta("key", key)
	for ch in n.get_children(): ch.queue_free()
	var base := id.rstrip("0123456789")
	var tex: Texture2D = _art("ch_%s_%s" % [base, face]) if face != "" else null
	if tex == null: tex = _art("ch_" + base)
	if tex:
		# 그림 비율 그대로(늘리지 않음), 발은 바닥선에, 가운데 맞춤
		var im := TextureRect.new(); im.texture = tex; im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_SCALE
		var asp: float = float(tex.get_width()) / max(1.0, float(tex.get_height()))
		im.size = Vector2(n.size.y * asp, n.size.y); im.position = Vector2((n.size.x - im.size.x) / 2, 0)
		if dark: im.material = _grade_mat()
		n.add_child(im)
	else:
		n.add_child(_ph_actor(base, face, n.size, dark))

# 임시 인물: 머리 + 몸통 실루엣 + 이름·표정 글씨
func _ph_actor(id: String, face: String, sz: Vector2, dark: bool) -> Control:
	var root := Control.new(); root.size = sz; root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := Color(PH_COL.get(id, "#999999"))
	if dark: col = col.lerp(Color(col.get_luminance(), col.get_luminance(), col.get_luminance()), .7) * Color(.75, .8, .9)
	var body := Panel.new(); var bs := StyleBoxFlat.new(); bs.bg_color = col; bs.set_corner_radius_all(int(sz.x * .3)); bs.corner_radius_bottom_left = 6; bs.corner_radius_bottom_right = 6
	bs.border_color = Color(0, 0, 0, .55); bs.set_border_width_all(3)
	body.add_theme_stylebox_override("panel", bs); body.size = Vector2(sz.x * .9, sz.y * .7); body.position = Vector2(sz.x * .05, sz.y * .3); body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(body)
	var head := Panel.new(); var hs := StyleBoxFlat.new(); hs.bg_color = col.lightened(.18); hs.set_corner_radius_all(int(sz.x * .3)); hs.border_color = Color(0, 0, 0, .55); hs.set_border_width_all(3)
	head.add_theme_stylebox_override("panel", hs); head.size = Vector2(sz.x * .56, sz.x * .6); head.position = Vector2(sz.x * .22, sz.y * .3 - sz.x * .56); head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)
	var nm := String(NAMES.get(id, id)); if nm == "": nm = "나(소녀)"
	var l := _ph_label(nm + ("\n" + face if face != "" else ""), Vector2(0, sz.y * .45)); l.size = Vector2(sz.x, 40); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(l)
	return root

# ================= 웹툰 컷 =================
func _show_panel(c: Dictionary) -> void:
	var v := vs()
	var old := panel
	if old:
		var to := create_tween(); to.set_parallel(true)
		to.tween_property(old, "position:y", old.position.y - v.y * .9, .45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		to.tween_property(old, "modulate:a", 0.0, .45); to.chain().tween_callback(old.queue_free)
	var w: float = min(v.x * .72, v.y * 1.45); var h: float = min(v.y * .7, w * .6)
	var holder := Control.new(); holder.mouse_filter = Control.MOUSE_FILTER_IGNORE; holder.z_index = 4
	holder.size = Vector2(w, h); holder.position = Vector2((v.x - w) / 2, (v.y - h) / 2 - v.y * .02)
	holder.pivot_offset = holder.size / 2; holder.rotation = deg_to_rad(randf_range(-1.5, 1.5))
	# 뒤 무대를 어둡게 눌러 컷에 눈이 가게
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, .55); dim.size = v * 2; dim.position = -holder.position - v / 2; dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(dim)
	var frame := Panel.new(); var fs := StyleBoxFlat.new(); fs.bg_color = Color("#f6f1e6"); fs.border_color = Color("#111"); fs.set_border_width_all(3)
	fs.shadow_color = Color(0, 0, 0, .6); fs.shadow_size = 14
	frame.add_theme_stylebox_override("panel", fs); frame.size = holder.size + Vector2(14, 14); frame.position = Vector2(-7, -7); frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(frame)
	var clip := Control.new(); clip.clip_contents = true; clip.size = holder.size; clip.mouse_filter = Control.MOUSE_FILTER_IGNORE; holder.add_child(clip)
	var tex: Texture2D = _art(String(c.panel))
	var im := TextureRect.new(); im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	im.size = holder.size; im.pivot_offset = holder.size / 2
	im.texture = tex if tex else _ph_bg(String(c.panel), bool(c.get("dark", false)))
	if c.get("dark", false): im.material = _grade_mat()
	clip.add_child(im)
	if c.get("dark", false):
		var pf := ColorRect.new(); pf.size = holder.size; pf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fm := ShaderMaterial.new(); fm.shader = _fog_shader(); fm.set_shader_parameter("fog", .5); fm.set_shader_parameter("vig", .55)
		fm.set_shader_parameter("rain", 1.0 if c.get("rain", false) else 0.0); pf.material = fm; clip.add_child(pf)
	if tex == null: clip.add_child(_ph_label("[임시 컷] " + String(c.get("ph", c.panel)), Vector2(14, holder.size.y - 30)))
	holder.set_meta("img", im)
	add_child(holder)
	var target := holder.position
	holder.set_meta("target", target)
	holder.position = target + Vector2(0, v.y * .7); holder.modulate.a = 0.0
	var ti := create_tween(); ti.set_parallel(true)
	ti.tween_property(holder, "position", target, .5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ti.tween_property(holder, "modulate:a", 1.0, .35)
	panel = holder

func _close_panel() -> void:
	if panel == null: return
	var old := panel; panel = null
	var to := create_tween(); to.tween_property(old, "modulate:a", 0.0, .3); to.tween_callback(old.queue_free)

# ================= 연출 =================
func _shake(n: Control, base: Vector2) -> void:
	var sh := create_tween().set_loops(5)
	sh.tween_property(n, "position", base + Vector2(9, -4), .045); sh.tween_property(n, "position", base + Vector2(-8, 5), .045); sh.tween_property(n, "position", base, .045)

func _fx(kd: String) -> void:
	match kd:
		"shake":
			# 컷은 미끄러져 들어온 뒤 제자리(목표 위치) 기준으로 흔든다
			var t: Control = panel if panel else stage
			if t:
				var base: Vector2 = t.get_meta("target", t.position)
				var tw := create_tween(); tw.tween_interval(.5 if t == panel else 0.0)
				tw.tween_callback(func(): if is_instance_valid(t): _shake(t, base))
		"thunder":
			flash.color = Color(.85, .9, 1, .8); create_tween().tween_property(flash, "color:a", 0.0, .5)
		"light":
			flash.color = Color(1, 1, 1, 1); var tw := create_tween(); tw.tween_interval(.15); tw.tween_property(flash, "color:a", 0.0, 1.2)
		"white":
			var tw := create_tween(); tw.tween_interval(1.4); tw.tween_property(flash, "color:a", 1.0, 1.2); tw.tween_interval(.4); tw.tween_property(flash, "color:a", 0.0, .8)

# ================= 글 =================
func _lines(c: Dictionary) -> void:
	var v := vs()
	txt = Control.new(); txt.size = v; txt.mouse_filter = Control.MOUSE_FILTER_IGNORE; txt.z_index = 4; add_child(txt)
	# 컷이면 컷 안쪽 영역, 무대면 화면 전체(띠 안쪽)
	var area := Rect2(Vector2(0, v.y * .08), Vector2(v.x, v.y * .84))
	if panel: area = Rect2(Vector2((v.x - panel.size.x) / 2, (v.y - panel.size.y) / 2 - v.y * .02), panel.size)
	var n := 0; var crowd := 0; var free_say := 0
	for l in c.lines:
		var kind: String = l[0]; var t: String = l[-1]
		var node: Control; var pos := Vector2.ZERO
		match kind:
			"n":
				node = _box(t, Color(.06, .05, .08, .86), Color("#f3e6c8"), 17, 4, false); pos = area.position + Vector2(18, 14)
			"t":
				node = _box(t, Color(0, 0, 0, 0), Color("#ffffff"), 19, 0, false)
				var lb := node.get_child(0) as Label; lb.add_theme_color_override("font_outline_color", Color("#1a1420")); lb.add_theme_constant_override("outline_size", 7)
				pos = area.position + Vector2(area.size.x * (.62 if panel == null else .5), area.size.y * (.2 + n * .14))     # 무대에선 가운데 인물 옆으로
			"x":
				node = _box(t, Color(0, 0, 0, 0), Color("#fff1c9"), 42, 0, false); pos = area.position + Vector2(area.size.x * .6, area.size.y * .3)
				var lb := node.get_child(0) as Label; lb.add_theme_color_override("font_outline_color", Color("#1a0c06")); lb.add_theme_constant_override("outline_size", 10)
				lb.autowrap_mode = TextServer.AUTOWRAP_OFF; lb.custom_minimum_size = Vector2.ZERO
				node.rotation = deg_to_rad(-8)
			"c":
				node = _box(t, Color(1, 1, 1, .9), Color("#2a1406"), 14, 14, true)
				pos = area.position + Vector2([.04, .55, .2, .62][crowd % 4] * area.size.x, [.06, .16, .3, .42][crowd % 4] * area.size.y)
				node.rotation = deg_to_rad([-4.0, 3.0, -2.0, 5.0][crowd % 4]); crowd += 1
			_:
				var who: String = l[1]
				var nm := String(NAMES.get(who.rstrip("0123456789"), who))
				node = _box(t, Color("#fffaf0"), Color("#2a1406"), 18, 22, true, nm)
				if panel == null and actors.has(who):
					var a: Control = actors[who]
					node.set_meta("over", a)
				else:
					pos = area.position + Vector2(area.size.x * (.06 if free_say % 2 == 0 else .44), area.size.y * (.6 if free_say % 2 == 0 else .2)); free_say += 1
				node.set_meta("who", who)
		node.modulate.a = 0.0; txt.add_child(node); node.reset_size()
		if node.has_meta("over"):
			var a: Control = node.get_meta("over")
			var ax: float = a.get_meta("tx", a.position.x + a.size.x / 2)
			var ay: float = a.get_meta("ty", a.position.y)
			pos = Vector2(ax - node.size.x / 2, ay + a.size.y * .04 - node.size.y)
		pos.x = clamp(pos.x, area.position.x + 6, max(area.position.x + 6, area.end.x - node.size.x - 6))
		pos.y = clamp(pos.y, area.position.y + 6, max(area.position.y + 6, area.end.y - node.size.y - 6))
		# 이미 놓인 글(같은 인물의 앞 말풍선은 지워지니 제외)과 겹치면 아래로, 공간이 없으면 위로 비킨다
		var placed: Array = []
		for o in txt.get_children():
			if o == node: continue
			if node.has_meta("who") and o.has_meta("who") and o.get_meta("who") == node.get_meta("who"): continue
			placed.append(Rect2(o.position, o.size).grow(6))
		for it in 10:
			var me := Rect2(pos, node.size); var hit := false
			for r in placed:
				if me.intersects(r):
					hit = true
					if r.end.y + node.size.y + 2 <= area.end.y - 6: pos.y = r.end.y + 2
					elif r.position.y - node.size.y - 2 >= area.position.y + 6: pos.y = r.position.y - node.size.y - 2
					else: pos.x = clamp(r.end.x + 2, area.position.x + 6, max(area.position.x + 6, area.end.x - node.size.x - 6))
					break
			if not hit: break
		node.position = pos; node.pivot_offset = node.size / 2
		var tw := create_tween(); tw.tween_interval(.4 + n * 1.0)
		if node.has_meta("who"):
			var who2: String = node.get_meta("who")
			tw.tween_callback(func(): _focus(who2))
		if node.has_meta("who"):       # 같은 인물의 앞 말풍선은 새 말이 뜰 때 지움(겹침 방지)
			for prev in txt.get_children():
				if prev != node and prev.has_meta("who") and prev.get_meta("who") == node.get_meta("who"):
					tw.tween_callback(func(): if is_instance_valid(prev): prev.modulate.a = .0)
		tw.tween_property(node, "modulate:a", 1.0, .2)
		n += 1

# 말하는 인물만 밝게, 나머지는 살짝 어둡게
func _focus(who: String) -> void:
	for id in actors:
		var a: Control = actors[id]
		if not is_instance_valid(a): continue
		create_tween().tween_property(a, "self_modulate", Color(1, 1, 1) if id == who else Color(.62, .62, .66), .2)
		for ch in a.get_children(): create_tween().tween_property(ch, "modulate", Color(1, 1, 1) if id == who else Color(.62, .62, .66), .2)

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
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(min(380.0 * k(), max(90.0, t.length() * fs * k() * .62)), 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if who == "": pc.add_child(l); vb.queue_free()
	else: vb.add_child(l); pc.add_child(vb)
	return pc

# ================= 그림·임시 그림 =================
func _art(id: String) -> Texture2D:
	for ext in [".png", ".jpg", ".webp"]:
		var p := "res://art/cut/%s%s" % [id, ext]
		if ResourceLoader.exists(p): return load(p)
	return null

func _ph_bg(id: String, dark: bool) -> Texture2D:
	var hue: float = float(abs(id.hash()) % 360) / 360.0
	var g := Gradient.new()
	if dark: g.set_color(0, Color.from_hsv(hue, .55, .55)); g.set_color(1, Color.from_hsv(fmod(hue + .08, 1.0), .7, .18))
	else: g.set_color(0, Color("#fff4d6")); g.set_color(1, Color("#9fc8e8"))
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 256; t.height = 160; t.fill_from = Vector2(.2, 0); t.fill_to = Vector2(.8, 1)
	return t

func _ph_label(t: String, pos: Vector2) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(1, 1, 1, .6)); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .6)); l.add_theme_constant_override("outline_size", 4)
	l.position = pos; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.z_index = 3
	return l

# 그림 자체: 채도 낮춤 + 푸른 회색
func _grade_mat() -> ShaderMaterial:
	if _grade_sh == null:
		_grade_sh = Shader.new()
		_grade_sh.code = """
shader_type canvas_item;
uniform float sat = 0.25;
uniform vec3 tint = vec3(0.66, 0.73, 0.84);
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(.299, .587, .114));
	COLOR = vec4(mix(vec3(l), c.rgb, sat) * tint, c.a) * COLOR.a;
	COLOR.a = c.a * COLOR.a;
}
"""
	var m := ShaderMaterial.new(); m.shader = _grade_sh
	return m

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
	float fa = clamp(f * fog * (.45 + edge * .8 + bottom * .6), 0.0, .8);
	vec4 col = vec4(.72, .76, .82, fa);
	if (rain > 0.5) {
		vec2 ru = vec2(UV.x * 90.0 + UV.y * 18.0, UV.y * 6.0 + TIME * 9.0);
		float r = step(.965, h(floor(ru))) * smoothstep(.0, .6, fract(ru.y));
		col = mix(col, vec4(.9, .93, 1.0, .55), r);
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
	if txt == null: return
	var vr := Rect2(Vector2.ZERO, vs()).grow(1)
	var shown: Array = []
	for n in txt.get_children():
		if not (n is Control) or n.modulate.a < .5: continue
		var r: Rect2 = n.get_global_rect()
		if not vr.encloses(r): print("OVERFLOW ", tag, " | 화면 밖: ", _txt_of(n), " ", r)
		for o in shown:
			var ir: Rect2 = r.intersection(o.get_global_rect())
			if ir.size.x > 12 and ir.size.y > 12: print("OVERFLOW ", tag, " | 겹침: ", _txt_of(n), " ↔ ", _txt_of(o))
		shown.append(n)
func _txt_of(n: Node) -> String:
	for l in n.find_children("*", "Label", true, false): return (l as Label).text.substr(0, 20)
	return "?"
