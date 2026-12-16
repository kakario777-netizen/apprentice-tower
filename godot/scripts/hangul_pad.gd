extends VBoxContainer
class_name HangulPad
# 게임 안 한글 글자판(두벌식). 휴대폰 시스템 글자판을 쓰지 않아서
# 가로 화면에서 글자판이 화면을 덮거나, 글자판을 연 뒤 검은 화면으로 멈추는 문제가 없다.
# 누른 자모를 차례로 모아 두고, 그때마다 처음부터 글자로 조합한다(지우기 = 마지막 자모 빼기).

signal changed(text: String)
signal submitted(text: String)

const CHO := ["ㄱ", "ㄲ", "ㄴ", "ㄷ", "ㄸ", "ㄹ", "ㅁ", "ㅂ", "ㅃ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅉ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]
const JUNG := ["ㅏ", "ㅐ", "ㅑ", "ㅒ", "ㅓ", "ㅔ", "ㅕ", "ㅖ", "ㅗ", "ㅘ", "ㅙ", "ㅚ", "ㅛ", "ㅜ", "ㅝ", "ㅞ", "ㅟ", "ㅠ", "ㅡ", "ㅢ", "ㅣ"]
const JONG := ["", "ㄱ", "ㄲ", "ㄳ", "ㄴ", "ㄵ", "ㄶ", "ㄷ", "ㄹ", "ㄺ", "ㄻ", "ㄼ", "ㄽ", "ㄾ", "ㄿ", "ㅀ", "ㅁ", "ㅂ", "ㅄ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]
const V2 := {"ㅗㅏ": "ㅘ", "ㅗㅐ": "ㅙ", "ㅗㅣ": "ㅚ", "ㅜㅓ": "ㅝ", "ㅜㅔ": "ㅞ", "ㅜㅣ": "ㅟ", "ㅡㅣ": "ㅢ"}
const F2 := {"ㄱㅅ": "ㄳ", "ㄴㅈ": "ㄵ", "ㄴㅎ": "ㄶ", "ㄹㄱ": "ㄺ", "ㄹㅁ": "ㄻ", "ㄹㅂ": "ㄼ", "ㄹㅅ": "ㄽ", "ㄹㅌ": "ㄾ", "ㄹㅍ": "ㄿ", "ㄹㅎ": "ㅀ", "ㅂㅅ": "ㅄ"}
const ROWS := [["ㅂ", "ㅈ", "ㄷ", "ㄱ", "ㅅ", "ㅛ", "ㅕ", "ㅑ", "ㅐ", "ㅔ"], ["ㅁ", "ㄴ", "ㅇ", "ㄹ", "ㅎ", "ㅗ", "ㅓ", "ㅏ", "ㅣ"], ["ㅋ", "ㅌ", "ㅊ", "ㅍ", "ㅠ", "ㅜ", "ㅡ"]]
const SHIFT := {"ㅂ": "ㅃ", "ㅈ": "ㅉ", "ㄷ": "ㄸ", "ㄱ": "ㄲ", "ㅅ": "ㅆ", "ㅐ": "ㅒ", "ㅔ": "ㅖ"}
const MAX_LEN := 6

var keys: Array = []          # 누른 자모 순서
var text := ""
var shift := false
var font: Font
var show: Label
var key_btns: Array = []
var names: Array = []

func setup(initial: String, f: Font, random_names: Array, key_w := 40.0) -> void:
	font = f; names = random_names; key_h = key_w * .9
	add_theme_constant_override("separation", 6)
	# 입력된 이름 표시 칸(깜빡이는 커서)
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color("#fff8ea"); st.border_color = Color("#3d2414"); st.set_border_width_all(2); st.set_corner_radius_all(8)
	st.content_margin_left = 14; st.content_margin_right = 14; st.content_margin_top = 4; st.content_margin_bottom = 4
	box.add_theme_stylebox_override("panel", st); box.custom_minimum_size = Vector2(key_w * 6, 0); box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	show = Label.new(); show.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	show.add_theme_font_override("font", f); show.add_theme_font_size_override("font_size", 22); show.add_theme_color_override("font_color", Color("#3a2210"))
	box.add_child(show); add_child(box)
	for r in ROWS:
		var hb := HBoxContainer.new(); hb.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_theme_constant_override("separation", 4)
		for j in r:
			var b := _key(j, key_w); b.pressed.connect(_press.bind(j)); b.set_meta("jamo", j); key_btns.append(b); hb.add_child(b)
		if r == ROWS[2]:
			var bs := _key("⌫", key_w * 1.5); bs.pressed.connect(_back); hb.add_child(bs)
		add_child(hb)
	var hb2 := HBoxContainer.new(); hb2.alignment = BoxContainer.ALIGNMENT_CENTER; hb2.add_theme_constant_override("separation", 6)
	var sb := _key("쌍자음", key_w * 2.0); sb.pressed.connect(_toggle_shift); hb2.add_child(sb)
	var rb := _key("무작위", key_w * 2.0); rb.pressed.connect(_random); hb2.add_child(rb)
	var cb := _key("모두 지우기", key_w * 2.6); cb.pressed.connect(func(): keys = []; _update()); hb2.add_child(cb)
	add_child(hb2)
	set_text(initial)
	set_process(true)

var key_h := 36.0
func _key(t: String, w: float) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(w, key_h)      # 넓은 키도 높이는 같게
	b.add_theme_font_override("font", font); b.add_theme_font_size_override("font_size", 20 if t.length() == 1 else 15)
	return b

# 처음 값(무작위 이름 등)은 글자를 자모로 풀어서 담아 둠 — 이어서 지우거나 덧붙일 수 있게
func set_text(t: String) -> void:
	keys = []
	for ch in t:
		var c: int = ch.unicode_at(0)
		if c >= 0xAC00 and c <= 0xD7A3:
			var s: int = c - 0xAC00
			var cho: String = CHO[s / 588]; var jung: String = JUNG[(s % 588) / 28]; var jong: String = JONG[s % 28]
			keys.append(cho)
			for k in V2.keys():
				if V2[k] == jung: keys.append(k.substr(0, 1)); jung = k.substr(1, 1)
			keys.append(jung)
			if jong != "":
				var split := false
				for k in F2.keys():
					if F2[k] == jong: keys.append(k.substr(0, 1)); keys.append(k.substr(1, 1)); split = true
				if not split: keys.append(jong)
		else: keys.append(ch)
	_update()

func _press(j: String) -> void:
	if shift and SHIFT.has(j): j = SHIFT[j]
	keys.append(j)
	if _compose(keys).length() > MAX_LEN: keys.pop_back()
	if shift: _toggle_shift()
	_update()

func _back() -> void:
	if keys.size() > 0: keys.pop_back()
	_update()

func _toggle_shift() -> void:
	shift = not shift
	for b in key_btns:
		var j: String = b.get_meta("jamo")
		b.text = SHIFT[j] if shift and SHIFT.has(j) else j

func _random() -> void:
	if names.size() > 0: set_text(names[randi() % names.size()])

func _update() -> void:
	text = _compose(keys)
	changed.emit(text)

var _blink := 0.0
func _process(dt: float) -> void:
	_blink += dt
	if show: show.text = text + ("|" if fmod(_blink, 1.0) < .55 else " ")

# PC에서는 실제 키보드로도 입력(영문·숫자 그대로, 한글 IME 글자도 받음)
func _unhandled_key_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not (e is InputEventKey) or not e.pressed: return
	var k := e as InputEventKey
	if k.keycode == KEY_BACKSPACE: _back(); get_viewport().set_input_as_handled(); return
	if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER: submitted.emit(text); get_viewport().set_input_as_handled(); return
	if k.unicode > 32:
		keys.append(char(k.unicode))
		if _compose(keys).length() > MAX_LEN: keys.pop_back()
		_update(); get_viewport().set_input_as_handled()

static func _is_v(j: String) -> bool: return JUNG.has(j)
static func _is_c(j: String) -> bool: return CHO.has(j) or JONG.has(j) and j != ""

static func _syl(cho: String, jung: String, jong: String) -> String:
	if cho != "" and jung != "": return char(0xAC00 + (CHO.find(cho) * 21 + JUNG.find(jung)) * 28 + JONG.find(jong))
	return cho + jung + jong

static func _compose(seq: Array) -> String:
	var out := ""; var cho := ""; var jung := ""; var jong := ""
	for j in seq:
		if _is_c(j):
			if cho == "" and jung == "": cho = j
			elif jung == "": out += _syl(cho, jung, jong); cho = j; jung = ""; jong = ""
			elif cho == "": out += _syl(cho, jung, jong); cho = j; jung = ""; jong = ""
			elif jong == "":
				if JONG.has(j): jong = j
				else: out += _syl(cho, jung, jong); cho = j; jung = ""; jong = ""
			elif F2.has(jong + j): jong = F2[jong + j]
			else: out += _syl(cho, jung, jong); cho = j; jung = ""; jong = ""
		elif _is_v(j):
			if jung == "":
				jung = j
			elif jong == "":
				if V2.has(jung + j): jung = V2[jung + j]
				else: out += _syl(cho, jung, jong); cho = ""; jung = j; jong = ""
			else:
				# 받침이 다음 글자의 첫소리로 넘어감(겹받침이면 뒤쪽만)
				var nxt := jong; var keep := ""
				for k in F2.keys():
					if F2[k] == jong: keep = k.substr(0, 1); nxt = k.substr(1, 1)
				jong = keep
				out += _syl(cho, jung, jong); cho = nxt; jung = j; jong = ""
		else:
			out += _syl(cho, jung, jong); cho = ""; jung = ""; jong = ""; out += j
	out += _syl(cho, jung, jong)
	return out
