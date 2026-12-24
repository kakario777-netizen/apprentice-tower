# 지도 그림(큰 지도·작은 지도 공용): 칸 정보를 작은 그림 한 장에 담고, 셰이더가 잉크 펜으로 그린 지도처럼 또렷한 곡선으로 그린다
class_name MapInk
extends RefCounted

var img: Image
var tex: ImageTexture          # R=바닥, G=가 본 곳, B=길
var mg_ref
var b0 := Vector2i.ZERO         # 가 본 곳 범위
var b1 := Vector2i.ZERO
var field := false

const CODE := "
shader_type canvas_item;
uniform sampler2D dat : filter_linear, repeat_disable;
uniform vec2 msz;            // 지도 칸 수
uniform vec2 org;            // 왼쪽 위 칸
uniform vec2 span;           // 화면에 담는 칸 수
uniform float tpp = .1;      // 화면 1픽셀이 몇 칸인지
uniform float field = 0.;
uniform float mini = 0.;
uniform vec3 gcol = vec3(.80,.80,.55);   // 땅 색(그 지역 바닥 그림에서 뽑음)
uniform vec3 pcol = vec3(.94,.83,.62);   // 길 색
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.-2.*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
vec3 sm(vec2 p, float r){
	vec3 c = vec3(0); float w = 0.;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		float g = exp(-float(x*x+y*y) * .42);
		c += texture(dat, (p + vec2(float(x), float(y)) * r) / msz).rgb * g; w += g; }
	return c / w; }
void fragment(){
	vec2 p = org + UV * span;
	vec2 wob = (vec2(n(p*.9), n(p*.9+31.)) - .5) * (field > .5 ? .5 : .16);
	vec3 d = sm(p + wob, field > .5 ? .62 : .34);
	vec3 far = sm(p, 1.0);
	float aa = min(tpp * (field > .5 ? .5 : .8), .16);
	float fl = smoothstep(.5 - aa, .5 + aa, d.r);
	// 가 본 곳 끝은 붓이 마른 듯 흩어지게
	float kn = smoothstep(.34, .62, far.g + (n(p*1.7) - .5) * .35 + (n(p*5.) - .5) * .12);
	float lw = tpp * mix(1.5, 1.0, mini) * (field > .5 ? .42 : .7); lw = min(lw, .16);
	float ink = 1. - smoothstep(lw, lw + aa, abs(d.r - .5));
	vec3 paper = mix(vec3(.965,.90,.745), gcol, field);
	paper *= .97 + .06 * n(p*.8);
	paper = mix(paper, pcol, field * smoothstep(.35,.6,d.b));
	// 바닥 돌 이음매(건물 안)
	vec2 g = abs(fract(p * .5) - .5); float gl = smoothstep(.5 - tpp*.6, .5, max(g.x, g.y));
	paper = mix(paper, vec3(.74,.60,.42), gl * .35 * (1.-field) * (1.-mini));
	paper *= 1. - .16 * (1. - smoothstep(.5, .85, d.r));
	// 바깥 벽: 비스듬한 펜 빗금
	float band = smoothstep(.06, .22, far.r) * (1. - fl);
	float ht = smoothstep(.62, .8, abs(sin((p.x + p.y) * 4.2 + n(p*2.)*1.2)));
	vec3 wall = mix(vec3(.72,.56,.38), gcol * .66, field);
	vec3 col = mix(wall, paper, fl);
	float a = max(fl, band * (.55 + .35 * ht * (1.-field)));
	col = mix(col, vec3(.40,.27,.17), ht * band * (1.-fl) * .8 * (1.-field));
	col = mix(col, vec3(.24,.15,.10), ink); a = max(a, ink);
	COLOR = vec4(col, a * kn);
}
"
static var _sh: Shader
static func mat() -> ShaderMaterial:
	if _sh == null: _sh = Shader.new(); _sh.code = CODE
	var m := ShaderMaterial.new(); m.shader = _sh; return m

func update(mg: MapGen) -> void:
	mg_ref = mg
	var W: int = mg.MW; var H: int = mg.MH
	field = mg.town != null or mg.terrace
	var path: PackedByteArray = mg.town.path if mg.town != null and mg.town.get("path") is PackedByteArray and mg.town.path.size() == W * H else PackedByteArray()
	var buf := PackedByteArray(); buf.resize(W * H * 3); buf.fill(0)
	var kn := PackedByteArray(mg.seen)
	if not field:       # 건물 안: 들어가 본 방은 방 모양 그대로 다 그림(눈에 보인 부채꼴 모양으로 찢어지지 않게)
		for r in mg.rooms:
			if r.get("seen", false):
				for j in range(max(0, r.y), min(H, r.y + r.h)):
					for i in range(max(0, r.x), min(W, r.x + r.w)): kn[j * W + i] = 1
	b0 = Vector2i(W, H); b1 = Vector2i(-1, -1)
	for j in H:
		for i in W:
			var k: int = j * W + i
			if mg.map[k] == 0: buf[k * 3] = 255
			if path.size() and path[k]: buf[k * 3 + 2] = 255
			if kn[k]:
				if mg.map[k] == 0: b0.x = mini(b0.x, i); b0.y = mini(b0.y, j); b1.x = maxi(b1.x, i); b1.y = maxi(b1.y, j)
				for dj in range(maxi(0, j - 1), mini(H, j + 2)):
					for di in range(maxi(0, i - 1), mini(W, i + 2)): buf[(dj * W + di) * 3 + 1] = 255
	if b1.x < 0: b0 = Vector2i.ZERO; b1 = Vector2i(W - 1, H - 1)
	img = Image.create_from_data(W, H, false, Image.FORMAT_RGB8, buf)
	if tex == null or Vector2i(tex.get_size()) != Vector2i(W, H): tex = ImageTexture.create_from_image(img)
	else: tex.update(img)

func known(i: int, j: int) -> bool:
	if i < 0 or j < 0 or i >= img.get_width() or j >= img.get_height(): return false
	return img.get_pixel(i, j).g > .5

# 바닥 그림의 평균 색을 종이에 물감 먹인 듯 옅게
static var _tc := {}
static func tint(n: String, def: Color) -> Color:
	if not _tc.has(n):
		var c := def; var p := "res://art/tile_%s.png" % n
		if ResourceLoader.exists(p):
			var im: Image = (load(p) as Texture2D).get_image()
			if im.is_compressed(): im.decompress()
			im.resize(1, 1, Image.INTERPOLATE_LANCZOS if im.get_width() < 64 else Image.INTERPOLATE_TRILINEAR); c = im.get_pixel(0, 0)
			c = Color.from_hsv(c.h, min(.42, c.s * .62), clampf(c.v * .5 + .56, .66, .88))
			c = Color(.95, .88, .70).lerp(c, .62)
		_tc[n] = c
	return _tc[n]

func apply(m: ShaderMaterial, org: Vector2, span: Vector2, tpp: float, small := false) -> void:
	m.set_shader_parameter("dat", tex); m.set_shader_parameter("msz", Vector2(tex.get_size()))
	m.set_shader_parameter("org", org); m.set_shader_parameter("span", span); m.set_shader_parameter("tpp", tpp)
	if field:
		var ss: String = World.STORY_SET
		var g := tint("s_%s_ground" % ss if ss.begins_with("f") else "town_grass", Color(.80, .80, .55))
		if World.GROUND_OVR != "": g = tint(World.GROUND_OVR.trim_prefix("tile_"), g)
		var q := tint("s_%s_path" % ss if ss.begins_with("f") else "-", Color(.94, .83, .62))
		if Vector3(g.r - q.r, g.g - q.g, g.b - q.b).length() < .12: q = q.lightened(.35)
		m.set_shader_parameter("gcol", Vector3(g.r, g.g, g.b)); m.set_shader_parameter("pcol", Vector3(q.r, q.g, q.b))
	m.set_shader_parameter("field", 1.0 if field else 0.0); m.set_shader_parameter("mini", 1.0 if small else 0.0)
