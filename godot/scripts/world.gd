# 3D 세계 만들기: 바닥·벽(덩어리로 나눠 묶음), 소품, 횃불 빛.
class_name World
extends Node3D

const CHUNK := 8
const WALLZ := 50.0 / 32.0       # 벽 높이(타일 단위)
const CLIFFZ := 2.4      # 지옥 골짜기 절벽 높이
const LOWZ := WALLZ * .3         # 방 아래쪽 테두리 벽(캐릭터를 가리지 않게 낮게)
const PF := .35                  # 소품 그림 배율(웹 버전과 같음)
const STAND := 1.305             # 세워 놓은 그림이 비스듬한 카메라에서 납작해 보이는 만큼 보정(1/cos40°)

static var TEX := {}
static var PROPM := {}

static func tex(path: String) -> Texture2D:
	if not TEX.has(path): TEX[path] = load(path)
	return TEX[path]

static func props_meta() -> Dictionary:
	if PROPM.is_empty():
		var f = FileAccess.open("res://assets/props/props.json", FileAccess.READ)
		if f: PROPM = JSON.parse_string(f.get_as_text())
	return PROPM

static var FOG_SHADER: Shader
static var fog_tex: ImageTexture
static var TINT := Color.WHITE        # 20층마다 바뀌는 분위기 색
static var TORCH := Color(1, .6, .3)
static var FLOOR_TEX := "floor2"
static func mat(t: Texture2D, _vcol := true) -> ShaderMaterial:
	if FOG_SHADER == null:
		FOG_SHADER = Shader.new()
		FOG_SHADER.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D fog : filter_linear;
global uniform vec2 map_size;
uniform vec3 tint = vec3(1.0);
uniform float bump = 1.6;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 c = texture(tex, UV);
	float f = texture(fog, wp.xz / map_size).r;
	// 질감의 밝기를 높이로 보고 요철을 만든다(돌 틈·이음매가 빛을 받아 도드라짐)
	float h = dot(c.rgb, vec3(.3, .59, .11));
	vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * bump);
	vec3 col = c.rgb * COLOR.rgb * tint;
	col = mix(vec3(dot(col, vec3(.3, .59, .11))), col, 1.12);   // 색을 조금 더 진하게
	ALBEDO = col * f;
	ROUGHNESS = mix(.42, .9, h);           // 밝은 돌은 살짝 반들반들 → 횃불에 은은한 광택
	SPECULAR = .28 * f;
}
"""
	var m = ShaderMaterial.new()
	m.shader = FOG_SHADER
	m.set_shader_parameter("tex", t)
	m.set_shader_parameter("fog", fog_tex)
	m.set_shader_parameter("tint", Vector3(TINT.r, TINT.g, TINT.b))
	return m

# 사진 질감(Poly Haven): 색·요철(노멀)·거칠기. 타일과 상관없이 월드 좌표로 이어 붙인다.
static var PBR_SHADER: Shader
static var PBR := {}
static func pbr(name: String, scale := .4) -> ShaderMaterial:
	var key := "%s|%s|%s" % [name, scale, TINT.to_html()]
	if PBR.has(key): return PBR[key]
	if PBR_SHADER == null:
		PBR_SHADER = Shader.new()
		PBR_SHADER.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_t : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_t : filter_linear_mipmap, repeat_enable;
uniform sampler2D fog : filter_linear;
global uniform vec2 map_size;
uniform vec3 tint = vec3(1.0);
uniform float scale = .4;
uniform float nstr = 1.3;
uniform float bright = 1.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 uv = abs(wn.y) > .5 ? wp.xz : (abs(wn.x) > .5 ? vec2(wp.z, -wp.y) : vec2(wp.x, -wp.y));
	uv *= scale;
	vec3 c = texture(albedo_t, uv).rgb;
	float f = texture(fog, wp.xz / map_size).r;
	// 노멀맵: 화면 미분으로 접선 공간을 만들어 적용
	vec3 tn = texture(normal_t, uv).rgb * 2.0 - 1.0; tn.xy *= nstr;
	vec3 N = NORMAL;
	vec3 dp1 = dFdx(VERTEX); vec3 dp2 = dFdy(VERTEX); vec2 du1 = dFdx(uv); vec2 du2 = dFdy(uv);
	vec3 dp2p = cross(dp2, N); vec3 dp1p = cross(N, dp1);
	vec3 T = dp2p * du1.x + dp1p * du2.x; vec3 B = dp2p * du1.y + dp1p * du2.y;
	float im = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	NORMAL = normalize(mat3(T * im, -B * im, N) * normalize(tn));
	c = mix(vec3(dot(c, vec3(.3, .59, .11))), c, .85) * .82 * bright;   // 사진 질감은 살짝 차분하게
	ALBEDO = c * COLOR.rgb * tint * f;
	ROUGHNESS = clamp(texture(rough_t, uv).r * 1.05, .3, 1.0);
	SPECULAR = .4 * f;
}
"""
	var m := ShaderMaterial.new(); m.shader = PBR_SHADER
	m.set_shader_parameter("albedo_t", tex("res://tex/%s_d.jpg" % name))
	m.set_shader_parameter("normal_t", tex("res://tex/%s_n.jpg" % name))
	m.set_shader_parameter("rough_t", tex("res://tex/%s_r.jpg" % name))
	m.set_shader_parameter("fog", fog_tex); m.set_shader_parameter("scale", scale)
	m.set_shader_parameter("bright", {mossy_cobblestone = .55, embedded_rock_floor = .9, stone_tiles_02 = .8, forrest_ground_01 = .85}.get(name, 1.0))
	m.set_shader_parameter("tint", Vector3(TINT.r, TINT.g, TINT.b))
	PBR[key] = m
	return m

# ---------------- 새 손그림 타일(godot/art) ----------------
# 월드 좌표로 이어 붙임: 바닥·벽 윗면은 위에서, 벽 앞면은 벽 밑동에서부터 그림 한 장이 벽 높이에 맞게
static var ART_SHADER: Shader
static var ARTM := {}
static var ART_TIER := 1      # 1~5: 20층마다
static func amat(name: String, scale := .25, hrep := 0.0, urep := 1.0) -> ShaderMaterial:
	var key := "%s|%s|%s|%s|%s" % [name, scale, hrep, urep, TINT.to_html()]
	if ARTM.has(key): return ARTM[key]
	if ART_SHADER == null:
		ART_SHADER = Shader.new()
		ART_SHADER.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fog : filter_linear;
uniform float fogmin = 0.0;      // 들판: 안 가 본 곳도 까만 구멍이 아니라 어둑한 풀밭으로
global uniform vec2 map_size;
uniform vec3 tint = vec3(1.0);
uniform float scale = .25;
uniform float hrep = 0.0;
uniform float urep = 1.0;
uniform float bump = .35;
uniform sampler2D tex2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pmask : filter_linear;
uniform float use2 = 0.0;      // 1 = 마을 길(예전), 2 = 필드 흙길, 3 = 필드 돌길(또렷한 가장자리 + 테두리 돌)
uniform sampler2D pnoise : filter_linear, repeat_enable;
uniform sampler2D ids : filter_nearest, repeat_enable;
uniform float s2 = .25;      // 길 그림 크기(큰 네모 판석은 잘게 줄여 가장자리가 계단처럼 안 보이게)
uniform float isl = 1.0;     // 길 안에 풀이 다시 덮는 정도
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 uv;
	if (hrep <= 0.0) uv = wp.xz * scale;
	else uv = vec2((abs(wn.z) > .5 ? wp.x : wp.z) / urep, clamp(1.0 - wp.y / hrep, .002, .998));
	vec4 c = texture(tex, uv);
	if (use2 > 1.5) c.rgb *= .84 + .32 * texture(pnoise, wp.xz * .045 + vec2(.2, .6)).r;      // 넓은 풀밭이 한 색으로만 보이지 않게 밝고 어두운 자리
	if (use2 > 2.5 && use2 < 3.5) {
		// 돌 하나하나 단위로 있다/없다를 정한다: 길 가장자리는 돌 모양대로 끊기고, 군데군데 돌이 빠져 풀이 올라옴
		vec2 uv2 = (wp.xz + (vec2(texture(pnoise, wp.xz * .4).r, texture(pnoise, wp.xz * .4 + .5).r) - .5) * .22) * s2;      // 반듯한 줄도 살짝 비뚤게
		vec4 pth = texture(tex2, uv2); vec3 id = texture(ids, uv2).rgb;
		vec2 ctr = floor((uv2 / s2 + (id.rg * 255.0 - 128.0) / 64.0 * (.25 / s2)) * 8.0 + .5) / 8.0;
		float sd = (texture(pmask, ctr / map_size).r - .5) * 1.6;
		float n1 = texture(pnoise, ctr * .11).r; float r2 = fract(id.b * 7.31 + .17);
		float e = sd + (id.b - .5) * .6 + (n1 - .5) * .9;
		float keep = step(0.0, e) * (1.0 - step(r2, .03 + .14 * smoothstep(.58, .74, n1)) );
		float here = (texture(pmask, wp.xz / map_size).r - .5) * 1.6; float n3 = texture(pnoise, wp.xz * 1.6).r;
		keep *= smoothstep(-.34, -.24, here + (n3 - .5) * .55);      // 길 밖으로 튀어나온 귀퉁이는 깨진 돌처럼 떨어져 나감
		float lum = dot(pth.rgb, vec3(.33)); float gap = 1.0 - smoothstep(.10, .24, lum);             // 돌 사이 틈
		float wild = clamp(.95 - e * .9 + (n1 - .5) * .8, .12, 1.0);                                       // 가장자리로 갈수록 틈에 풀
		vec3 st = mix(pth.rgb * (.93 + .15 * r2), c.rgb * .8, gap * wild);
		st = mix(st, c.rgb * .9, smoothstep(.62, .76, n3 + wild * .14) * wild * .4);                        // 이끼
		vec3 soil = mix(c.rgb, mix(c.rgb, vec3(.30, .23, .15), .55), smoothstep(-.35, .35, here + (n3 - .5) * .7) * .75);      // 돌이 빠진 자리는 밟힌 흙
		c.rgb = mix(soil, st, keep);
	} else if (use2 > 3.5) {
		// 용암: 도트 크기로 끊은 물결이 천천히 흐르고, 가장자리는 식어 굳은 검은 껍질과 붉은 달아오름
		vec2 q = floor(wp.xz * 42.0) / 42.0;
		float n1 = texture(pnoise, q * .5).r; float n3 = texture(pnoise, q * 1.7).r;
		float sd = (texture(pmask, q / map_size).r - .5) * 1.6 + (n1 - .5) * .75 + (n3 - .5) * .34;
		vec2 fl = vec2(sin(q.y * .7) * .06, -TIME * .012);
		float a = texture(pnoise, q * .07 + fl * .6).r; float b = texture(pnoise, q * .15 + vec2(a * .22, 0.0) - vec2(TIME * .006, TIME * .019)).r;
		float v = 1.0 - abs(a + b - 1.0) * 4.2;                                   // 굳은 껍질 사이로 드러난 밝은 결
		v = clamp(v, 0.0, 1.0); v = floor(v * 7.0 + .5) / 7.0;
		vec3 lava = mix(vec3(.30, .035, .01), vec3(.92, .22, .02), smoothstep(.1, .6, v)); lava = mix(lava, vec3(1.0, .72, .20), smoothstep(.72, 1.0, v));
		float w = step(0.0, sd); float crust = 1.0 - smoothstep(0.0, .16, sd);
		lava = mix(lava, vec3(.10, .035, .03), crust * .85);
		vec3 bank = c.rgb * mix(1.0, .42, smoothstep(-.34, -.02, sd)) + vec3(.55, .13, .02) * smoothstep(-.8, -.05, sd) * .28;
		c.rgb = mix(bank, lava, w); EMISSION = lava * w * (.75 - .6 * crust) + vec3(.30, .06, .01) * smoothstep(-.8, 0.0, sd) * (1.0 - w) * .35;
	} else if (use2 > 1.5) {
		float sd = (texture(pmask, wp.xz / map_size).r - .5) * 1.6;
		float n1 = texture(pnoise, wp.xz * .16).r; float n2 = texture(pnoise, wp.xz * .5 + vec2(.37, .71)).r; float n3 = texture(pnoise, wp.xz * 1.9 + vec2(.13, .57)).r;
		vec4 pth = texture(tex2, uv);
		float e = sd + (n1 - .5) * .6 + (n2 - .5) * .4 + (n3 - .5) * .35;
		e -= smoothstep(.62, .74, n2 * .6 + n1 * .4) * .9 * isl;                 // 길 안에도 풀이 다시 덮은 자리
		float w = smoothstep(-.1, .1, e);
		vec3 worn = mix(c.rgb, pth.rgb, .55) * .86;                        // 밟혀서 풀이 성긴 자리
		vec3 g2 = mix(c.rgb, worn, smoothstep(-.42, -.05, e) * .7);
		c.rgb = mix(g2, pth.rgb * (1.0 - .16 * smoothstep(.3, 0.0, e)), w);
	} else if (use2 > 0.5) {
		// 길과 풀 경계: 큰 물결(풀이 길로 파고든 자리) + 잔 얼룩(돌 틈 풀)으로 자연스럽게 섞기, 테두리·그림자 없음
		float m = texture(pmask, wp.xz / map_size).r;
		float n1 = texture(pnoise, wp.xz * .085).r; float n2 = texture(pnoise, wp.xz * .31 + vec2(.37, .71)).r;
		float mm = m * 1.25 - .12 + (n1 - .5) * .75 + (n2 - .5) * .35;
		// 높이 섞기: 길 돌의 밝은 윗면이 먼저 드러나고, 돌 틈부터 풀이 덮인다(선 없이 묻혀 들어가는 경계)
		vec4 pth = texture(tex2, uv);
		float w2 = clamp(mm, 0.0, 1.0); float w1 = 1.0 - w2;
		float hp = dot(pth.rgb, vec3(.3, .55, .15)) * .9;                       // 돌 윗면 = 밝은 곳
		float hg = dot(c.rgb, vec3(.3, .55, .15)) * .6 + texture(pnoise, wp.xz * 1.45 + vec2(.13, .57)).r * .45;   // 풀 잎 덩이
		float dp = .22;
		float ma = max(hg + w1, hp + w2) - dp;
		float b1 = max(hg + w1 - ma, 0.0); float b2 = max(hp + w2 - ma, 0.0);
		// 경계 가운데쯤은 살짝 닳은 흙빛(풀이 밟혀 성긴 자리)
		float band = 1.0 - smoothstep(0.0, .3, abs(mm - .5));
		vec3 dirt = mix(c.rgb, pth.rgb, .5) * vec3(1.03, .95, .83) * .9;
		vec3 g2 = mix(c.rgb, dirt, band * .45);
		c.rgb = (g2 * b1 + pth.rgb * b2) / (b1 + b2);
	}
	float f = max(texture(fog, wp.xz / map_size).r, fogmin);
	float h = dot(c.rgb, vec3(.3, .59, .11));
	vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * bump);
	ALBEDO = c.rgb * COLOR.rgb * tint * f * 1.08;
	ROUGHNESS = mix(.55, .92, h);
	SPECULAR = .2 * f;
}
"""
	var m := ShaderMaterial.new(); m.shader = ART_SHADER
	m.set_shader_parameter("tex", tex("res://art/%s.png" % name))
	m.set_shader_parameter("fog", fog_tex)
	m.set_shader_parameter("scale", scale); m.set_shader_parameter("hrep", hrep); m.set_shader_parameter("urep", urep)
	var t := Color.WHITE.lerp(TINT, .25)
	m.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
	ARTM[key] = m
	return m

static var GROUND_OVR := ""
static var STORY_SET := ""   # 스토리 구역 배경 묶음(f01~f11 필드, d01~d10 건물). 없으면 탑 단계 타일
static func art_tile(kind: String) -> String:
	if STORY_SET.begins_with("d"): return "tile_s_%s_%s" % [STORY_SET, kind]
	return "tile_t%d_%s" % [ART_TIER, kind]

static var FLOOR_PBR := ""   # 층 분위기마다 바닥·벽 사진 질감
static var WALL_PBR := ""

static func set_fog(bytes: PackedByteArray, w := 82, h := 62) -> void:
	if bytes.size() != w * h:
		bytes = PackedByteArray(); bytes.resize(w * h); bytes.fill(0)
	var img = Image.create_from_data(w, h, false, Image.FORMAT_L8, bytes)
	if fog_tex == null: fog_tex = ImageTexture.create_from_image(img)
	elif fog_tex.get_width() != w or fog_tex.get_height() != h: fog_tex.set_image(img)
	else: fog_tex.update(img)
	RenderingServer.global_shader_parameter_set("map_size", Vector2(w, h))

var mg: MapGen
var lights: Array = []   # {light, base, ph}
var fog_nodes: Array = [] # [node, x(px), y(px)] — 아직 못 본 곳이면 숨김
var fade_trees: Array = [] # [Sprite3D, x, y] — 주인공 앞(카메라 쪽)을 가리면 반투명
var time := 0.0

func build(m: MapGen) -> void:
	mg = m
	for c in get_children(): c.queue_free()
	lights.clear(); fog_nodes.clear(); fade_trees.clear(); sh_blob.clear(); sh_cast.clear(); building = true
	_build_ground()
	var hell: bool = mg.town != null and mg.town.get("hell", false)
	if mg.town == null or hell: _build_walls()
	else: _build_forest()
	if mg.scene.size() or mg.flats.size(): _build_scene()
	_build_props()
	if STORY_SET != "": _build_story_dress()
	_build_torches()
	_build_alcoves()
	_flush_shades(); building = false
	for sd in mg.sidedoors:
		# 동·서·남쪽 문: 문 너머에서 새어 나오는 빛
		var col := Color(1, .8, .5) if sd.kind == "back" else Color(.55, .72, 1)
		var px: float = sd.x / 32.0 + sd.dx * 1.0; var pz: float = sd.y / 32.0 + sd.dy * 1.0
		_entrance_sparkle(px, pz + .3, col, .9)
		var L = add_light(Vector3(px, 1.0, pz), col, 4.5, 1.4)
		if mg.town == null and not mg.terrace: fog_nodes.append([L, sd.x, sd.y])

func update_fog() -> void:
	for f in fog_nodes:
		if is_instance_valid(f[0]): f[0].visible = mg.is_seen(f[1], f[2])

func _process(dt: float) -> void:
	time += dt
	for L in lights:
		var fl: float = .85 + .15 * sin(time * 11 + L.ph) + .08 * sin(time * 23 + L.ph * 2)
		L.light.light_energy = L.base * fl

# ---------------- 바닥 ----------------
func _uv(n: int, total: int, inset := 2.0, tw := 128.0) -> Rect2:
	var W = total * tw
	return Rect2((n * tw + inset) / W, inset / tw, (tw - inset * 2) / W, (tw - inset * 2) / tw)

func _quad_floor(st: SurfaceTool, x: float, y: float, uv: Rect2, ao: Array) -> void:
	# ao: 네 모서리 밝기 [북서, 북동, 남동, 남서]
	var p = [Vector3(x, 0, y), Vector3(x + 1, 0, y), Vector3(x + 1, 0, y + 1), Vector3(x, 0, y + 1)]
	var t = [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	for k in [0, 1, 2, 0, 2, 3]:
		var a: float = ao[k]
		st.set_color(Color(a, a, a)); st.set_uv(t[k]); st.set_normal(Vector3.UP); st.add_vertex(p[k])

# 스토리 필드: 칸마다 어둡게 하면 계단 모양이 생겨서, 꼭짓점마다 주변 4×4칸의 트인 정도로 부드럽게
var _vopen := PackedFloat32Array()
func _soft_ao(i: int, j: int) -> Array:
	if _vopen.size() != (mg.MW + 1) * (mg.MH + 1):
		_vopen.resize((mg.MW + 1) * (mg.MH + 1))
		for vj in mg.MH + 1:
			for vi in mg.MW + 1:
				var o := 0
				for dj in range(-2, 2):
					for di in range(-2, 2):
						if mg.at(vi + di, vj + dj) == 0: o += 1
				var f: float = o / 16.0
				_vopen[vj * (mg.MW + 1) + vi] = lerpf(.74, 1.0, f * f * (3.0 - 2.0 * f))
	var W := mg.MW + 1
	return [_vopen[j * W + i], _vopen[j * W + i + 1], _vopen[(j + 1) * W + i + 1], _vopen[(j + 1) * W + i]]
func _ao(i: int, j: int) -> Array:
	if mg.town != null: return _soft_ao(i, j)
	# 벽과 닿은 모서리를 어둡게(벽 밑 그늘)
	var c = func(dx: int, dy: int) -> float:
		var n = 0
		for v in [Vector2i(dx, 0), Vector2i(0, dy), Vector2i(dx, dy)]:
			if mg.at(i + v.x, j + v.y) == 1: n += 1
		return 1.0 - .22 * n
	return [c.call(-1, -1), c.call(1, -1), c.call(1, 1), c.call(-1, 1)]

func _build_ground() -> void:
	var town = mg.town
	var tf: Texture2D; var tp: Texture2D = null
	if town != null:
		tf = tex("res://assets/tiles/grass3.png"); tp = tex("res://assets/tiles/path3.png")
	elif mg.terrace:
		tf = tex("res://assets/tiles/plaza3.png")
	else:
		tf = tex("res://assets/tiles/%s.png" % FLOOR_TEX)
	var mf = mat(tf)
	var mp: ShaderMaterial = null
	if tp != null: mp = mat(tp)
	# 사진 질감으로
	if town != null:
		mf = pbr("forrest_ground_01", .35); mp = pbr("cobblestone_floor_001", .5)
	elif mg.terrace: mf = pbr("stone_tiles", .4)
	elif FLOOR_PBR != "": mf = pbr(FLOOR_PBR, .26 if FLOOR_PBR == "mossy_cobblestone" else .4)
	# 새 손그림 타일(1024 그림 한 장 = 4×4칸)
	var meadow: bool = town != null and town.get("meadow", false)
	var mforest: Material = amat("tile_town_forest")
	if town != null and STORY_SET.begins_with("f"):
		mf = amat("tile_s_%s_ground" % STORY_SET); mp = amat("tile_s_%s_path" % STORY_SET)
		if GROUND_OVR != "": mf = amat(GROUND_OVR); mp = mf
		mforest = mf
		if mg.pmask.size() == mg.MW * mg.MH * 16:
			# 곡선 길: 바닥 한 장에 길 그림을 마스크로 섞어서(칸 계단 없이)
			var bm: ShaderMaterial = (mf as ShaderMaterial).duplicate()
			bm.set_shader_parameter("fogmin", .5)
			bm.set_shader_parameter("tex2", tex("res://art/tile_s_%s_path.png" % STORY_SET))
			bm.set_shader_parameter("pmask", ImageTexture.create_from_image(Image.create_from_data(mg.MW * 4, mg.MH * 4, false, Image.FORMAT_L8, mg.pmask)))
			if STORY_SET in MapGen.PAVED: bm.set_shader_parameter("ids", tex("res://art/tile_s_%s_path_ids.png" % STORY_SET))
			bm.set_shader_parameter("s2", {f09 = .34}.get(STORY_SET, .25)); bm.set_shader_parameter("isl", 0.0 if STORY_SET in ["f08", "f10"] else 1.0)
			bm.set_shader_parameter("use2", 4.0 if town.get("hell", false) else (3.0 if STORY_SET in MapGen.PAVED else 2.0))
			var nt := NoiseTexture2D.new(); nt.seamless = true; nt.width = 256; nt.height = 256
			var fn := FastNoiseLite.new(); fn.frequency = .02; fn.fractal_octaves = 3; fn.seed = mg.MW * 31 + mg.MH; nt.noise = fn
			bm.set_shader_parameter("pnoise", nt)
			mf = bm; mp = bm; mforest = bm
	elif town != null:
		mf = amat("tile_meadow_grass" if meadow else "tile_town_grass"); mp = amat("tile_town_path")
		if mg.pmask.size() == mg.MW * mg.MH * 16 and not meadow:
			# 마을 길도 필드처럼: 풀밭 한 장에 돌길 그림을 마스크로 섞는다(칸 모양 계단 없이)
			var bm2: ShaderMaterial = (mf as ShaderMaterial).duplicate()
			bm2.set_shader_parameter("tex2", tex("res://art/tile_town_path.png"))
			bm2.set_shader_parameter("pmask", ImageTexture.create_from_image(Image.create_from_data(mg.MW * 4, mg.MH * 4, false, Image.FORMAT_L8, mg.pmask)))
			bm2.set_shader_parameter("ids", tex("res://art/tile_town_path_ids.png")); bm2.set_shader_parameter("use2", 3.0)
			var nt2 := NoiseTexture2D.new(); nt2.seamless = true; nt2.width = 256; nt2.height = 256
			var fn2 := FastNoiseLite.new(); fn2.frequency = .02; fn2.fractal_octaves = 3; fn2.seed = 977; nt2.noise = fn2
			bm2.set_shader_parameter("pnoise", nt2)
			mf = bm2; mp = bm2; mforest = bm2      # 숲 바닥도 같은 풀밭이 서서히 어두워지게(까만 직선 경계 없음)
	elif mg.terrace: mf = amat("tile_roof_floor" if mg.floor_no > 99 else "tile_terrace_floor")
	else: mf = amat(art_tile("floor_a"))
	var wood := {}     # 숙소 방: 나무 바닥
	for r in mg.rooms:
		if r.get("wood", false):
			for j in range(r.y, r.y + r.h):
				for i in range(r.x, r.x + r.w): wood[j * mg.MW + i] = true
	if town != null and not meadow:      # 맵 바깥 여백: 끝으로 걸어가도 땅이 잘린 것처럼 까맣게 보이지 않게
		var so := SurfaceTool.new(); so.begin(Mesh.PRIMITIVE_TRIANGLES); var W2 := mg.MW; var H2 := mg.MH; const PAD := 14
		for j in range(-PAD, H2 + PAD):
			for i in range(-PAD, W2 + PAD):
				if i >= 0 and j >= 0 and i < W2 and j < H2: continue
				_quad_floor(so, i, j, Rect2(0, 0, 1, 1), [.74, .74, .74, .74])
		_add_mesh(so, mforest)
	for cy in range(0, mg.MH, CHUNK):
		for cx in range(0, mg.MW, CHUNK):
			var sf = SurfaceTool.new(); sf.begin(Mesh.PRIMITIVE_TRIANGLES)
			var sp = SurfaceTool.new(); sp.begin(Mesh.PRIMITIVE_TRIANGLES)
			var sp2 = SurfaceTool.new(); sp2.begin(Mesh.PRIMITIVE_TRIANGLES)
			var nf = 0; var np = 0; var nf2 = 0
			var sw2 = SurfaceTool.new(); sw2.begin(Mesh.PRIMITIVE_TRIANGLES); var nw = 0
			for j in range(cy, min(cy + CHUNK, mg.MH)):
				for i in range(cx, min(cx + CHUNK, mg.MW)):
					var h = MapGen.hash2(i, j)
					if mg.at(i, j) == 0:
						if town != null:
							var on_path: bool = town.path[j * mg.MW + i] == 1
							if on_path:
								_quad_floor(sp, i, j, _uv(h % 10, 16), _ao(i, j)); np += 1
							else:
								_quad_floor(sf, i, j, _uv(h % 16, 16), _ao(i, j)); nf += 1
						elif _stair_tile(i, j): continue
						elif wood.has(j * mg.MW + i):
							_quad_floor(sw2, i, j, _uv(h % 8, 16), _ao(i, j)); nw += 1
						elif mg.terrace:
							_quad_floor(sf, i, j, _uv(h % 10, 10), _ao(i, j)); nf += 1
						elif FLOOR_TEX == "floor":
							var n2: int = MapGen.hash2(i >> 1, j >> 1) % 14
							var W2 := 14 * 128.0
							var uvq := Rect2((n2 * 128 + (i & 1) * 64 + 1) / W2, ((j & 1) * 64 + 1) / 128.0, 62 / W2, 62 / 128.0)
							_quad_floor(sf, i, j, uvq, _ao(i, j)); nf += 1
						else:
							_quad_floor(sf, i, j, _uv(((i + j) & 1) * 8 + h % 8, 16), _ao(i, j)); nf += 1
					elif town == null and STORY_SET.begins_with("d") and _lone_wall(i, j):
						_quad_floor(sf, i, j, _uv(h % 16, 16), [1.0, 1.0, 1.0, 1.0]); nf += 1     # 둥근 기둥 밑 바닥
					elif town != null and mg.groves.has(j * mg.MW + i):
						_quad_floor(sf, i, j, _uv(h % 16, 16), _ao(i, j)); nf += 1
					elif town != null:
						# 마을 바깥 숲 바닥(조금 어둡게)
						_quad_floor(sp2, i, j, _uv(h % 16, 16), _soft_ao(i, j) if STORY_SET.begins_with("f") or not meadow else [.62, .62, .62, .62]); nf2 += 1
			if nf: _add_mesh(sf, mf)
			if np: _add_mesh(sp, mp)
			if nf2: _add_mesh(sp2, mforest)
			if nw: _add_mesh(sw2, amat("tile_dorm_floor"))

func _add_mesh(st: SurfaceTool, m: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit(); mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi

# ---------------- 벽 ----------------
func _face(st: SurfaceTool, a: Vector3, b: Vector3, h: float, uv: Rect2, n: Vector3, shade: float) -> void:
	# a→b 가 바닥 선, 위로 h 만큼. 낮은 벽은 그림 아래쪽만 사용
	var v0: float = uv.end.y - (uv.size.y * h / WALLZ)
	var p = [a + Vector3(0, h, 0), b + Vector3(0, h, 0), b, a]
	var t = [Vector2(uv.position.x, v0), Vector2(uv.end.x, v0), uv.end, Vector2(uv.position.x, uv.end.y)]
	var cl = [Color(shade, shade, shade), Color(shade, shade, shade), Color(shade * .62, shade * .62, shade * .62), Color(shade * .62, shade * .62, shade * .62)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_color(cl[k]); st.set_uv(t[k]); st.set_normal(n); st.add_vertex(p[k])

func _top(st: SurfaceTool, i: int, j: int, h: float, uv: Rect2) -> void:
	var p = [Vector3(i, h, j), Vector3(i + 1, h, j), Vector3(i + 1, h, j + 1), Vector3(i, h, j + 1)]
	var t = [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_color(Color.WHITE); st.set_uv(t[k]); st.set_normal(Vector3.UP); st.add_vertex(p[k])

func _build_walls() -> void:
	var mw = mat(tex("res://assets/tiles/wall2.png")); var mt = mat(tex("res://assets/tiles/top2.png"))
	var wn: String = "stone_wall_04" if mg.terrace else WALL_PBR
	if wn != "":
		mw = pbr(wn, .55); mt = pbr(wn, .55)
	# 새 손그림: 높은 벽(512×256 → 벽 높이에 한 장), 낮은 벽(512×128), 윗면(2칸에 한 장)
	var mlow: Material
	if mg.terrace:
		mw = amat("tile_terrace_wall_low", .25, LOWZ * 1.35, LOWZ * 1.35 * 4.0); mlow = mw
		mt = amat("tile_t1_wall_top", .5)
	else:
		mw = amat(art_tile("wall_front"), .25, WALLZ, WALLZ * 2.0)
		mlow = amat(art_tile("wall_low"), .25, LOWZ, LOWZ * 4.0)
		mt = amat(art_tile("wall_top"), .5)
	var hell: bool = mg.town != null and mg.town.get("hell", false)
	if hell:
		mw = amat("tile_s_g2_wall_front", .25, CLIFFZ, CLIFFZ * 2.0); mlow = mw; mt = amat("tile_s_g2_wall_top", .25)
	for cy in range(0, mg.MH, CHUNK):
		for cx in range(0, mg.MW, CHUNK):
			var sw = SurfaceTool.new(); sw.begin(Mesh.PRIMITIVE_TRIANGLES)
			var swl = SurfaceTool.new(); swl.begin(Mesh.PRIMITIVE_TRIANGLES)
			var stt = SurfaceTool.new(); stt.begin(Mesh.PRIMITIVE_TRIANGLES)
			var n = 0; var nl = 0
			for j in range(cy, min(cy + CHUNK, mg.MH)):
				for i in range(cx, min(cx + CHUNK, mg.MW)):
					var w = mg.wall_bits(i, j)
					if hell:      # 절벽: 용암과 맞닿은 면도 세우고, 윗면은 화면 밖까지 이어 붙임
						if mg.at(i, j) != 1: continue
						w = (1 if mg.at(i, j - 1) != 1 else 0) | (2 if mg.at(i + 1, j) != 1 else 0) | (4 if mg.at(i, j + 1) != 1 else 0) | (8 if mg.at(i - 1, j) != 1 else 0)
					if w < 0: continue
					if STORY_SET.begins_with("d") and _lone_wall(i, j): continue      # 둥근 기둥 그림으로 대신
					n += 1
					var h: float = LOWZ * 1.35 if mg.terrace else (LOWZ if (w & 1) else WALLZ)
					if hell:
						h = CLIFFZ
						for q in range(1, 9):
							if mg.at(i, j - q) != 1: h = LOWZ      # 남쪽 절벽은 낮게(화면을 가리지 않게)
					var v = MapGen.hash2(i, j) % 6
					var uvw = Rect2((v * 128 + 2) / 768.0, 0, 124 / 768.0, 1)
					var sx: SurfaceTool = sw if h >= WALLZ else swl
					if h < WALLZ: nl += 1
					if w & 4: _face(sx, Vector3(i, 0, j + 1), Vector3(i + 1, 0, j + 1), h, uvw, Vector3.BACK, 1.0)
					if w & 8: _face(sx, Vector3(i, 0, j), Vector3(i, 0, j + 1), h, uvw, Vector3.LEFT, .78)
					if w & 2: _face(sx, Vector3(i + 1, 0, j + 1), Vector3(i + 1, 0, j), h, uvw, Vector3.RIGHT, .78)
					if w & 1: _face(sx, Vector3(i + 1, 0, j), Vector3(i, 0, j), h, uvw, Vector3.FORWARD, .7)
					_top(stt, i, j, h, _uv(w & 15, 16))
			if n:
				if n > nl: _add_mesh(sw, mw)
				if nl: _add_mesh(swl, mlow)
				_add_mesh(stt, mt)

# 마을: 벽 자리에 나무와 덤불
func _build_forest() -> void:
	const FOREST := ["fpine", "fpine", "foak", "fpine", "foak"]
	const PL := ["shrub1", "shrub2", "shrub3", "grass1", "grass2", "grass3"]
	const GPL := ["rock2", "grass3", "gstump", "rock2", "grass3", "grass3"]; const GTREE := ["gdead", "gdead", "fpine", "gdead", "gdead2"]
	var t = mg.town; var gv: bool = t.get("grave", false)
	for j in range(t.y0 - 7, t.y0 + t.h + 4):
		for i in range(t.x0 - 7, t.x0 + t.w + 7):
			if mg.at(i, j) != 1: continue
			var gn = mg.town.exits.n if mg.town != null and mg.town.has("exits") else mg.gate
			if gn != null and (i + .5) * 32 - gn.x > -290 and (i + .5) * 32 - gn.x < 215 and j * 32 - gn.y > -110 and j * 32 - gn.y < 140: continue
			var h = MapGen.hash2(i, j); var edge = mg.wall_bits(i, j) >= 0
			# 둘레 숲: 일정한 간격으로 줄 세우면 공원처럼 보이므로, 덩어리(노이즈)에 따라 빽빽한 곳·성긴 곳을 나눈다
			var dn: float = _vnoise(i, j, 4.0)
			var inner := false
			if not edge:
				for dv in MapGen.DIR8:
					if mg.at(i + dv.x * 2, j + dv.y * 2) == 0: inner = true
			if mg.groves.has(j * mg.MW + i):
				pass                                           # 필드 안 숲 덩어리: 칸마다 나무
			elif edge:
				var keep: float = (.9 if dn > .4 else .62) if STORY_SET.begins_with("f") or not t.get("meadow", false) else (.85 if dn > .55 else (.45 if dn > .35 else .18)) * (.7 if t.get("meadow", false) else 1.0)
				if float(h % 100) / 100.0 > keep:
					if h % 5 < 3: _gdim(gv, add_prop(GPL[(h >> 2) % GPL.size()] if gv else PL[(h >> 2) % PL.size()], Vector2((i + .5) * 32 + (h % 13 - 6) * 2, (j + .8) * 32), .8 + (h % 4) * .1))
					continue
			elif inner:
				if dn < .5 or h % 3 != 0: continue                # 둘째 줄: 숲이 짙은 곳만 한 그루 더
			elif not (i % 3 == 0 and j % 2 == 0 and h % 2 == 0): continue
			var p = Vector2((i + .5) * 32 + ((h >> 3) % 13 - 6) * 3, (j + .85) * 32 + ((h >> 6) % 7 - 3) * 2)
			var south := false   # 마을보다 아래(카메라 쪽)면 키 큰 나무가 캐릭터를 가리므로 덤불만
			for k in range(1, 8):
				if mg.at(i, j - k) == 0: south = true
			if south:
				if (edge and h % 3 != 0) or (not edge and h % 7 == 0): _gdim(gv, add_prop(GPL[h % GPL.size()] if gv else PL[h % PL.size()], p, 1.0 if edge else .9))
			else:
				Props3D.cast = false     # 둘레 숲 나무는 그림자 없이(가볍게)
				var tr = add_prop(GTREE[h % GTREE.size()] if gv else FOREST[h % FOREST.size()], p, .7 + (h % 7) * .07)
				if gv and tr is Sprite3D: tr.modulate = Color(.50, .58, .62)      # 묘지 둘레: 어둡고 메마른 숲
				Props3D.cast = true

static func _gdim(gv: bool, o) -> void:
	if gv and o is Sprite3D: o.modulate = Color(.50, .55, .60)

# 칸 좌표 값 노이즈(0~1): 숲 덩어리 모양
static func _vnoise(i: int, j: int, sc: float) -> float:
	var x: float = i / sc; var y: float = j / sc
	var x0: int = int(floor(x)); var y0: int = int(floor(y)); var fx: float = x - x0; var fy: float = y - y0
	fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
	var v := func(a: int, b: int) -> float: return float(MapGen.hash2(a * 7 + 13, b * 11 + 5) % 1000) / 1000.0
	return lerpf(lerpf(v.call(x0, y0), v.call(x0 + 1, y0), fx), lerpf(v.call(x0, y0 + 1), v.call(x0 + 1, y0 + 1), fx), fy)

# ---------------- 새 손그림 소품 ----------------
# 그림 크기 기준: 사람 키 380px(원본) = 웹 46px. godot/art 는 절반 크기
const ART_PS := 2.0 * 46.0 / 380.0 / 32.0 * STAND
const ART_PROP := {
	bones1 = "prop_bones_a", bones2 = "prop_bones_a", bones3 = "prop_bones_b", bones4 = "prop_bones_a", bones5 = "prop_bones_b",
	skulls = "prop_bones_b", skeleton1 = "prop_skeleton_lying", skeleton2 = "prop_skeleton_lying",
	barrel1 = "prop_barrel_a", barrel2 = "prop_barrel_b", dcrate1 = "prop_crate_a", dcrate2 = "prop_crate_b",
	lectern1 = "prop_lib_stand", chain1 = "prop_chain", brazier = "prop_brazier",
	gdead = ["nat_deadtree_a", "nat_deadtree_b"], gdead2 = ["sp_f11_0", "nat_deadtree_a"], gstump = "nat_stump", glog = "nat_log",
	oak1 = "nat_oak_a", oak2 = "nat_oak_b", oak3 = "nat_oak_c", oak4 = "nat_oak_a", birch1 = "nat_oak_c", birch3 = "nat_oak_b",
	pine1 = "nat_pine_a", pine2 = "nat_pine_a", fpine = ["nat_pine_a"], foak = ["nat_oak_a", "nat_oak_b", "nat_oak_c"],
	flower1 = "nat_flower_a", flower2 = "nat_flower_b", fern1 = "nat_bush_c", leaf1 = "nat_grass_b", grass1 = "nat_grass_a",
	grass2 = "nat_grass_b", grass3 = "nat_grass_c", rock1 = "nat_rock_a", rock2 = "nat_rock_b",
	shrub1 = "nat_bush_a", shrub2 = "nat_bush_b", shrub3 = "nat_bush_c", fountain = "bld_fountain", stall = "bld_stall"}
const ART_MODEL := {
	Barrel = "prop_barrel_a", Barrel_Apples = "prop_barrel_b", Crate_Wooden = "prop_crate_a", Crate_Metal = "prop_crate_c",
	FarmCrate_Apple = "prop_crate_b", Bucket_Wooden_1 = "prop_prison_bucket", Chain_Coil = "prop_prison_straw", Cage_Small = "prop_prison_cage",
	Cauldron = "prop_lab_cauldron", BookStand = "prop_lib_stand", CandleStick_Stand = "prop_candle_stand",
	Bed_Twin1 = "prop_dorm_bed", Bed_Twin2 = "prop_dorm_bed_messy", Nightstand_Shelf = "prop_dorm_nightstand", Stool = "prop_dorm_trunk",
	Bookcase_2 = "prop_lib_bookcase", Shelf_Arch = "prop_lib_bookcase", BookGroup_Medium_1 = "prop_lib_books", BookGroup_Medium_2 = "prop_lib_books",
	Book_Stack_1 = "prop_lib_books", Pot_1 = "prop_jar_a", Vase_2 = "prop_jar_b", Planter = "bld_flowerpot", Rope_1 = "prop_sack_a", Bag = "prop_sack_b",
	Barrel_Holder = "prop_store_shelf", WeaponStand = "prop_armory_rack", Shield_Wooden = "prop_armory_shield", Dummy = "prop_armory_dummy",
	Anvil = "bld_anvil", Vase_Rubble_Medium = "prop_jar_broken", Rock_Medium_1 = "prop_rubble", Rock_Medium_2 = "prop_rubble",
	Bench = "bld_bench", Workbench = "prop_lab_table", Chair_1 = "prop_meet_chair"}

static func art_model(d: Dictionary) -> String:
	var n: String = d.name; var th: String = d.get("th", "")
	var tilted: bool = d.get("tilt", Vector2.ZERO) != Vector2.ZERO
	if float(d.get("h", 0.0)) > .05 and n != "Shelf_Arch": return ""          # 탁자·선반 위 작은 물건: 탁자 그림에 이미 그려져 있음
	if n.begins_with("prop_") or n.begins_with("sp_"): return n                 # 그림 이름을 바로 적은 가구
	match n:
		"Table_Large":
			match th:
				"lab": return "prop_lab_table"
				"library": return "prop_lib_desk"
				"dining": return "prop_dining_table"
				_: return "prop_meet_table_broken" if tilted else "prop_meet_table"
		"Chair_1": return "prop_meet_chair_broken" if tilted else ("prop_dining_bench" if th == "dining" else "prop_meet_chair")
		"Cabinet": return "prop_lab_shelf" if th == "lab" else "prop_dorm_wardrobe"
		"Bookcase_2": return "prop_lib_bookcase_b" if tilted or th == "ruin" else "prop_lib_bookcase"
		"Book_5", "Scroll_2": return "" if th == "meeting" else "prop_lib_books"
	return ART_MODEL.get(n, "")

func art_sprite(id: String, p: Vector2, sc := 1.0, flip := false, z_off := 0.0) -> Sprite3D:
	var A: Dictionary = Actor.art()
	if not A.has(id): return null
	var m: Dictionary = A[id]
	var s := Sprite3D.new()
	s.texture = tex("res://art/%s.png" % id)
	s.pixel_size = ART_PS * sc
	s.centered = true; s.flip_h = flip
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.shaded = not (mg != null and mg.town != null)      # 밝은 마을: 그림 그대로(조명 음영 끔) · 필드·던전: 어둠이 조명으로 표현되니 켬
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var foot: float = float(m.b[0][3])         # 그림이 바닥에 닿는 줄
	s.position = Vector3(p.x / 32.0, (foot - m.h / 2.0) * s.pixel_size, p.y / 32.0 + z_off)
	if mg != null and mg.town == null: fog_nodes.append([s, p.x, p.y])
	elif mg != null: s.modulate = Color(.90, .95, 1.0)      # 마을·필드: 땅이 받는 달빛 색을 조금 입힘
	add_child(s)
	if building: _shade(id, m, p, sc, flip)
	return s

# ---------------- 물건마다 다른 그림자 ----------------
#  그림들의 빛이 왼쪽 위·앞에서 오므로 그림자는 모두 오른쪽 뒤로. 모양은 물건 생김새를 따름
#   slim 가늘고 긴 것(가로등·기둥·석상·표지판): 윤곽이 길게 눕는다        round 둥근 받침(분수·우물·통·바위): 밑을 감싸는 초승달
#   legs 다리 달린 것(벤치·좌판·수레): 상판 밑이 어둡고 다리 사이로 빛   box 덩어리(집·상자·책장): 옆으로 넓게 진다
#   tree 활엽수: 잎 사이로 빛이 새는 넓은 그늘   pine 침엽수: 뾰족한 윤곽   tiny 풀·꽃: 옅은 얼룩   none 벽걸이·바닥 그림
var building := false
var sh_blob := {}      # 결 이름 → [[위치, 크기, 진하기, 색]]
var sh_cast := {}      # 그림 이름 → [[눕힌 네 꼭짓점, uv, 진하기]]
const SH_KIND := {
	bld_lamp = "slim", bld_sign = "slim", prop_pillar = "slim", sp_f01_0 = "slim", sp_f01_1 = "slim", sp_f01_3 = "slim", sp_f02_0 = "slim", sp_f02_1 = "slim", sp_f03_0 = "slim", sp_f05_0 = "slim", sp_f05_1 = "slim",
	sp_f06_1 = "slim", sp_f06_2 = "slim", sp_f08_0 = "slim", sp_f08_1 = "slim", sp_f08_2 = "slim", sp_f09_0 = "slim", sp_f10_1 = "slim", prop_candle_stand = "slim", prop_lib_stand = "slim", bld_red_portal_arch = "slim", nat_deadtree_a = "slim", nat_deadtree_b = "slim", sp_f11_0 = "slim", sp_f11_3 = "slim",
	bld_bench = "legs", bld_stall = "legs", bld_cart = "legs", sp_f02_2 = "legs", sp_f09_2 = "legs", sp_f10_0 = "legs", sp_f04_3 = "legs", sp_f03_2 = "legs", prop_desk = "legs", prop_lib_desk = "legs", prop_meet_table = "legs", prop_dining_table = "legs", prop_dining_bench = "legs", prop_lab_table = "legs", prop_meet_chair = "legs", prop_armory_rack = "legs", sp_f05_2 = "legs",
	bld_house_a = "box", bld_house_b = "box", bld_shop = "box", bld_forge = "box", bld_academy = "box", bld_tower_gate = "box", bld_rowen_gate = "box", prop_crate_a = "box", prop_crate_b = "box", prop_crate_c = "box", sp_f04_1 = "box", sp_f01_2 = "box", sp_f09_3 = "box", bld_flowerpot = "box", prop_ruin_wall = "box",
	sp_f04_2 = "tree", sp_f03_1 = "tree", sp_f07_0 = "tree",
	prop_torch_wall = "none", prop_banner_a = "none", prop_banner_b = "none", nat_ivy_wall = "none", prop_chain = "none", prop_ritual_circle = "none", prop_waypoint = "none", prop_stairs_down = "none", prop_stairs_up = "none"}
func _sh_kind(id: String, w: float, h: float) -> String:
	if SH_KIND.has(id): return SH_KIND[id]
	if id.begins_with("nat_oak"): return "tree"
	if id.begins_with("nat_pine"): return "pine"
	if id.begins_with("nat_flower") or id.begins_with("nat_grass") or id.begins_with("nat_mush") or id.begins_with("nat_bush") or id.begins_with("prop_bones") or id == "prop_skeleton_lying": return "tiny"
	if id.ends_with("_arch") or id.ends_with("_corner") or id.begins_with("dec_") or id.contains("cobweb") or id.contains("door_"): return "none"
	if id.ends_with("_pillar"): return "slim"
	if id.contains("shelf") or id.contains("bookcase") or id.contains("wardrobe") or id.contains("bed") or id.contains("trunk") or id.contains("nightstand"): return "box"
	return "slim" if h > w * 1.7 else "round"
func _blob(tx: String, x: float, z: float, sx: float, sz: float, a: float, col := Color(.015, .03, .06)) -> void:
	if not sh_blob.has(tx): sh_blob[tx] = []
	sh_blob[tx].append([Vector3(x, 0, z), Vector2(sx, sz), Color(col.r, col.g, col.b, a)])
func _shade(id: String, m: Dictionary, p: Vector2, sc: float, flip: bool) -> void:
	var b: Array = m.b[0]; var px: float = ART_PS * sc; var w: float = (b[2] - b[0]) * px; var h: float = (b[3] - b[1]) * px
	var x: float = p.x / 32.0 + ((b[0] + b[2]) / 2.0 - m.w / 2.0) * px * (-1.0 if flip else 1.0); var z: float = p.y / 32.0
	var k := _sh_kind(id, w, h); if k == "none": return
	var inn: bool = mg.town == null      # 건물 안: 머리 위 빛이라 짧고 옅게
	var ln := 0.0; var dk: float = .7 if inn else 1.0
	match k:
		"slim":
			_blob("soft", x + w * .04, z - .02, minf(w, .9) * 1.05 + .12, minf(w, .9) * .5 + .08, .58); ln = .62
		"legs":
			_blob("box", x + w * .05, z - w * .11, w * .96, maxf(.34, w * .30), .50); _blob("soft", x + w * .12, z - w * .08, w * 1.2, w * .45, .22); ln = .30
		"box":
			_blob("box", x + w * .03, z - .03, w * 1.03, clampf(w * .16, .22, .6), .60)
			_blob("soft", x + w * .20, z - w * .10, w * 1.15, clampf(w * .5, .3, 2.2), .34); ln = .34
		"round":
			_blob("soft", x + w * .03, z - w * .12, w * 1.18, w * .54, .72 * dk); _blob("soft", x + w * .24, z - w * .17, w * 1.2, w * .56, .46 * dk)
		"tree":
			_blob("leaf", x + w * .16, z - w * .10, w * 1.2, w * .66, .56); _blob("soft", x + w * .02, z - .02, w * .42, w * .18, .55)
		"pine":
			_blob("leaf", x + w * .10, z - w * .10, w * 1.05, w * .60, .38); _blob("soft", x, z - .02, w * .5, w * .24, .55); ln = .42
		"tiny":
			_blob("soft", x + w * .04, z - w * .05, w * .95, w * .34, .34)
	if ln > 0.0 and not inn:
		var L: float = minf(h, 4.2) * ln; var tp := Vector3(L * .88, 0, -L * .40)
		var u0: float = b[0] / float(m.w); var u1: float = b[2] / float(m.w)
		if flip: var tt := u0; u0 = u1; u1 = tt
		if not sh_cast.has(id): sh_cast[id] = []
		sh_cast[id].append([Vector3(x - w / 2, 0, z - .05), Vector3(x + w / 2, 0, z - .05), tp, u0, u1, b[1] / float(m.h), b[3] / float(m.h), {slim = .58, legs = .46, box = .46, pine = .44}[k]])
	if id == "bld_lamp" or id == "prop_brazier" or id == "prop_candle_stand" or id == "sp_f09_0" or id == "sp_f01_1" or id == "sp_g2_3":      # 불빛이 땅에 고인 자리
		var side: float = (-1.0 if flip else 1.0) * (-.55 if id == "bld_lamp" else 0.0)
		_blob("glow", x + side, z + .1, 3.6, 2.6, .30, Color(1, .66, .30))
	# 밑동 앞에 풀: 풀밭에 놓인 물건은 풀이 밑을 살짝 덮는다
	if not inn and not mg.town.get("hell", false) and k in ["slim", "round", "box", "tree", "pine", "legs"] and (STORY_SET in ["", "f01", "f02", "f03", "f04", "f05", "f07", "f11"]) and mg.path_v(p) < 40 and w > .4:
		var hh := MapGen.hash2(int(p.x) + 7, int(p.y)); var n: int = clampi(int(w * 1.6), 2, 5); var fw: float = w if k != "tree" and k != "pine" else w * .42
		for i in n:
			var f: float = (i + .5) / n - .5 + ((hh / (i + 1)) % 10 - 4.5) * .02
			if k == "legs" and absf(f) < .3: continue
			var gx: float = (x + f * fw) * 32.0; var gz: float = p.y + 2.0 + (hh / (i + 3)) % 3
			building = false; art_sprite(["nat_grass_b", "nat_grass_a", "nat_grass_b"][(hh + i) % 3], Vector2(gx, gz), .55 + ((hh / (i + 2)) % 5) * .06, (hh + i) % 2 == 0); building = true
func _flush_shades() -> void:
	for tx in sh_blob:
		var L: Array = sh_blob[tx]; var glow: bool = tx == "glow"
		var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = tex("res://art/fx_shade_%s.png" % ("soft" if glow else tx)); mat.vertex_color_use_as_albedo = true
		if glow: mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.render_priority = -2 if not glow else -1
		var pm := PlaneMesh.new(); pm.size = Vector2.ONE; pm.material = mat
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = pm; mm.instance_count = L.size()
		for i in L.size():
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(L[i][1].x, 1, L[i][1].y)), L[i][0] + Vector3(0, .022 + (i % 7) * .0006, 0))); mm.set_instance_color(i, L[i][2])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	if SH_CAST == null:
		SH_CAST = Shader.new()
		SH_CAST.code = "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled; uniform sampler2D t : source_color, filter_linear_mipmap, repeat_disable; void fragment(){ float a = 0.; float far = 1. - COLOR.r; for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) a += textureLod(t, UV + vec2(float(i), float(j)) * mix(.004, .022, far), mix(1.5, 3.6, far)).a / 9.; ALBEDO = vec3(.015, .03, .06); ALPHA = a * COLOR.a * mix(.35, 1., COLOR.r); }"      # 물건에서 멀수록 흐리고 옅게
	for id in sh_cast:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for c in sh_cast[id]:
			var P := [c[0], c[1], c[1] + c[2], c[0] + c[2]]; var U := [Vector2(c[3], c[6]), Vector2(c[4], c[6]), Vector2(c[4], c[5]), Vector2(c[3], c[5])]
			for q in [0, 1, 2, 0, 2, 3]: st.set_color(Color(1.0 if q < 2 else 0.0, 0, 0, c[7])); st.set_uv(U[q]); st.add_vertex(P[q] + Vector3(0, .028, 0))
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := ShaderMaterial.new(); sm.shader = SH_CAST; sm.render_priority = -1; sm.set_shader_parameter("t", tex("res://art/%s.png" % id)); mi.material_override = sm; add_child(mi)
static var SH_CAST: Shader = null

# ---------------- 소품 ----------------
func add_prop(n: String, p: Vector2, sc := 1.0) -> Node3D:
	if ART_PROP.has(n):
		var id = ART_PROP[n]
		var h := MapGen.hash2(int(p.x), int(p.y))
		if id is Array: id = id[h % id.size()]
		if mg != null and mg.town != null and mg.town.get("meadow", false) and String(id).begins_with("nat_flower"): id = "nat_flower_c"
		var k: float = clampf(sc / (.8 if not n in ["fpine", "foak", "fountain", "stall", "brazier"] else 1.0), .7, 1.3)
		if n == "brazier": k = 1.0
		var o := art_sprite(id, p, k, h % 2 == 0 and not n in ["fountain", "stall"])
		if o != null:
			if String(id).begins_with("nat_oak") or String(id).begins_with("nat_pine") or String(id).begins_with("nat_birch") or String(id).begins_with("nat_tree"):
				o.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED; fade_trees.append([o, p.x, p.y])
			return o
	if Props3D.supports(n):
		# 입체 소품
		var o := Props3D.make(n, sc, MapGen.hash2(int(p.x), int(p.y)) * 131 + int(p.x))
		o.position = Vector3(p.x / 32.0, 0, p.y / 32.0)
		if mg.town == null: fog_nodes.append([o, p.x, p.y])
		add_child(o); return o
	var M = props_meta()
	if not M.has(n): return null
	var m: Dictionary = M[n]
	var s = Sprite3D.new()
	s.texture = tex("res://assets/props/%s.png" % n)
	s.pixel_size = PF * sc / 32.0 * STAND
	s.centered = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.shaded = not (mg != null and mg.town != null)      # 밝은 마을: 그림 그대로(조명 음영 끔) · 필드·던전: 어둠이 조명으로 표현되니 켬
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if mg.town == null: fog_nodes.append([s, p.x, p.y])
	s.position = Vector3(p.x / 32.0 + (m.w / 2.0 - m.ax) * s.pixel_size, (m.ay - m.h / 2.0) * s.pixel_size, p.y / 32.0)
	add_child(s); return s

func _near_pillar(pos: Vector2, r: float) -> bool:
	if not STORY_SET.begins_with("d"): return false
	var c := Vector2i(int(pos.x / 32.0), int(pos.y / 32.0)); var ri := int(ceil(r))
	for dj in range(-ri, ri + 1):
		for di in range(-ri, ri + 1):
			if _lone_wall(c.x + di, c.y + dj) and Vector2(c.x + di + .5, c.y + dj + .5).distance_to(pos / 32.0) < r: return true
	return false
func _build_props() -> void:
	for d in mg.decor:
		if d.has("pos") and _near_pillar(d.pos, 2.6 if d.kind == "circle" else 1.0): continue      # 둥근 기둥과 겹치는 물건은 빼기
		if d.kind == "prop": add_prop(d.p, d.pos, d.get("s", 1.0))
		elif d.kind == "fountain":
			add_prop("fountain", d.pos, 1.0)
		elif d.kind == "stall":
			add_prop("stall", d.pos, 1.0)
		elif d.kind == "model" and art_model(d) != "":
			var k: float = clampf(float(d.s) / .74, .7, 1.3) if mg.town == null else 1.0
			if mg.town == null and d.name in ["Barrel", "Barrel_Apples", "Crate_Wooden", "Crate_Metal", "FarmCrate_Apple", "Bucket_Wooden_1", "Pot_1", "Vase_2", "Rope_1", "Bag", "Book_Stack_1", "BookGroup_Medium_1", "BookGroup_Medium_2", "Vase_Rubble_Medium", "Rock_Medium_1", "Rock_Medium_2", "Stool", "Shield_Wooden"]: k *= 1.35      # 작은 물건은 캐릭터 키에 맞게 조금 크게
			# 그림은 왼쪽 아래를 보고 있다 → 오른쪽을 봐야 하는 물건(의자·벤치)은 뒤집고, 정면(회전 0)은 자리마다 섞는다
			var fr: float = sin(float(d.get("rot", 0.0)))
			var fl: bool = fr > .15 if abs(fr) > .15 else (MapGen.hash2(int(d.pos.x), int(d.pos.y)) % 2 == 0)
			art_sprite(art_model(d), d.pos, k, fl)
		elif d.kind == "model" and mg.town == null and d.name in ["Bottle_1", "Potion_1", "Potion_2", "Potion_4", "Book_5", "Scroll_2", "Candle_1", "SmallBottles_1", "Shelf_Small_Bottles", "Table_Plate", "Mug", "Chalice", "Table_Spoon"]:
			pass
		elif d.kind == "model":
			var md := Props3D.model(d.name, "prop", d.s); md.position = Vector3(d.pos.x / 32.0, d.get("h", 0.0), d.pos.y / 32.0)
			var tl: Vector2 = d.get("tilt", Vector2.ZERO)
			md.rotation = Vector3(tl.x, d.rot, tl.y); add_child(md)
			if mg.town == null: fog_nodes.append([md, d.pos.x, d.pos.y])
		elif d.kind == "bld": art_sprite(d.id, d.pos, float(d.get("s", 1.0)))
		elif d.kind == "circle": _magic_circle(d.pos, d.get("red", false))
		elif d.kind == "glowpt":
			var g = glow_quad(Color(d.col, .6), 1.2); g.position = Vector3(d.pos.x / 32.0, d.h, d.pos.y / 32.0 + .05); add_child(g)
			var L = add_light(Vector3(d.pos.x / 32.0, d.h + .6, d.pos.y / 32.0 + .3), d.col, 3.5, 1.2)
			fog_nodes.append([g, d.pos.x, d.pos.y]); fog_nodes.append([L, d.pos.x, d.pos.y])
		elif d.kind == "bars": _bars(d.a, d.b)
		elif d.kind == "doorframe": _doorframe(d)

# 강화 교수가 서 있는 바닥 마법진(천천히 도는 푸른 룬 고리)
static var _circle_tex: ImageTexture
static func circle_tex() -> ImageTexture:
	if _circle_tex != null: return _circle_tex
	var N := 256; var img := Image.create(N, N, false, Image.FORMAT_RGBA8); img.fill(Color(0, 0, 0, 0))
	var c := Vector2(N / 2.0, N / 2.0)
	var dot := func(p: Vector2, a: float):
		var x := int(p.x); var y := int(p.y)
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				if x + ox < 0 or y + oy < 0 or x + ox >= N or y + oy >= N: continue
				var cur: Color = img.get_pixel(x + ox, y + oy)
				var k: float = a * (1.0 if ox == 0 and oy == 0 else .35)
				img.set_pixel(x + ox, y + oy, Color(1, 1, 1, min(1.0, cur.a + k)))
	for r in [122.0, 114.0, 72.0, 64.0]:
		for i in int(r * 7):
			var t: float = i / (r * 7.0) * TAU; dot.call(c + Vector2(cos(t), sin(t)) * r, .9)
	# 육망성
	for tri in 2:
		var pts: Array = []
		for k in 3: pts.append(c + Vector2.from_angle(tri * PI / 3 + k * TAU / 3 - PI / 2) * 112)
		for k in 3:
			var a: Vector2 = pts[k]; var b: Vector2 = pts[(k + 1) % 3]
			for i in 160: dot.call(a.lerp(b, i / 159.0), .8)
	# 룬 눈금
	for i in 24:
		var t := i / 24.0 * TAU
		for d in range(80, 106, 2):
			if i % 2 == 0 or d < 94: dot.call(c + Vector2(cos(t), sin(t)) * d, .5)
	_circle_tex = ImageTexture.create_from_image(img)
	return _circle_tex

static var _iron: StandardMaterial3D
static func iron_mat() -> StandardMaterial3D:
	if _iron == null:
		_iron = StandardMaterial3D.new(); _iron.albedo_color = Color(.22, .21, .23); _iron.metallic = .8; _iron.roughness = .45
	return _iron

# 쇠창살(감옥): a→b 를 따라 세로 막대 + 위아래 가로대
func _bars(a: Vector2, b: Vector2) -> void:
	var A := Vector3(a.x / 32.0, 0, a.y / 32.0); var B := Vector3(b.x / 32.0, 0, b.y / 32.0)
	var L := A.distance_to(B); var n: int = max(1, int(L / .22))
	var root := Node3D.new(); add_child(root)
	var cm := CylinderMesh.new(); cm.top_radius = .028; cm.bottom_radius = .028; cm.height = 1.25; cm.radial_segments = 6
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = cm; mm.instance_count = n + 1
	for i in n + 1:
		mm.set_instance_transform(i, Transform3D(Basis(), A.lerp(B, float(i) / n) + Vector3(0, .625, 0)))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = iron_mat(); root.add_child(mi)
	for y in [.12, 1.18]:
		var bm := BoxMesh.new(); bm.size = Vector3(L + .06, .05, .05)
		var rail := MeshInstance3D.new(); rail.mesh = bm; rail.material_override = iron_mat()
		rail.position = (A + B) / 2.0 + Vector3(0, y, 0); rail.rotation.y = -atan2(B.z - A.z, B.x - A.x); root.add_child(rail)
	fog_nodes.append([root, (a.x + b.x) / 2.0, (a.y + b.y) / 2.0])

# 방 입구: 벽 높이에 맞춘 나무 문틀 + 상인방, 양쪽 문짝은 방 안쪽 벽에 착 붙도록 활짝 열림(통로를 막지 않음)
func _doorframe(d: Dictionary) -> void:
	var root := Node3D.new(); add_child(root)
	var wm = pbr("old_planks_02", .5)
	var W: float = d.wd / 32.0; var H := WALLZ * .92
	root.position = Vector3(d.pos.x / 32.0, 0, d.pos.y / 32.0)
	# 북쪽 문: 벽은 x 방향으로 놓이고 방은 +z 쪽. 동쪽 문: 방은 -x 쪽, 서쪽 문: 방은 +x 쪽
	if d.side == "e": root.rotation.y = -PI / 2
	elif d.side == "w": root.rotation.y = PI / 2
	var into := .1          # 방 쪽으로 살짝(벽 안쪽 면)
	for sx in [-1, 1]:
		var post := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.14, H, .22); post.mesh = bm; post.material_override = wm
		post.position = Vector3(sx * (W / 2.0 + .03), H / 2.0, into); root.add_child(post)
	var lin := MeshInstance3D.new(); var lb := BoxMesh.new(); lb.size = Vector3(W + .32, .2, .26); lin.mesh = lb; lin.material_override = wm
	lin.position = Vector3(0, H, into); root.add_child(lin)
	var sill := MeshInstance3D.new(); var sb := BoxMesh.new(); sb.size = Vector3(W, .04, .3); sill.mesh = sb; sill.material_override = wm
	sill.position = Vector3(0, .02, into); root.add_child(sill)
	if d.get("leaf", false):
		for sx in [-1, 1]:
			if randf() < .25: continue          # 한 짝은 떨어져 나가고 없기도
			var leaf := MeshInstance3D.new(); var lfb := BoxMesh.new(); lfb.size = Vector3(W * .5, H * .9, .05); leaf.mesh = lfb; leaf.material_override = wm
			leaf.position = Vector3(sx * (W / 2.0 + .1 + W * .25), H * .45, into + .1)     # 문틀 바깥쪽 벽면에 붙어 열린 문짝
			root.add_child(leaf)
	fog_nodes.append([root, d.pos.x, d.pos.y])

func _magic_circle(p: Vector2, red := false) -> void:
	var q = QuadMesh.new(); q.size = Vector2(3.4, 3.4); q.orientation = PlaneMesh.FACE_Y
	var m = StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = circle_tex(); m.albedo_color = Color(1.6, .25, .2, .9) if red else Color(.45, .75, 1.6, .95)
	var mi = MeshInstance3D.new(); mi.mesh = q; mi.material_override = m; mi.position = Vector3(p.x / 32.0, .03, p.y / 32.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var tw = mi.create_tween().set_loops(); tw.tween_property(mi, "rotation:y", TAU, 24.0).from(0.0)
	var g = glow_quad(Color(1, .3, .25, .3) if red else Color(.4, .7, 1, .35), 3.6); g.position = Vector3(p.x / 32.0, .5, p.y / 32.0); add_child(g)
	var L = add_light(Vector3(p.x / 32.0, 1.2, p.y / 32.0), Color(1, .35, .3) if red else Color(.5, .75, 1), 5.0, 1.6)
	if mg.town == null:
		for nd in [mi, g, L]: fog_nodes.append([nd, p.x, p.y])

# ---------------- 빛 ----------------
static var _glow_tex: Texture2D
static func glow_tex() -> Texture2D:
	if _glow_tex == null:
		var g = Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(.35, Color(1, 1, 1, .6))
		var t = GradientTexture2D.new()
		t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1, .5); t.width = 128; t.height = 128
		_glow_tex = t
	return _glow_tex

static var _shaft_tex: ImageTexture
static func shaft_tex() -> ImageTexture:
	if _shaft_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for j in 64:
			for i in 64:
				var u := (i + .5) / 64.0; var v := (j + .5) / 64.0
				var a: float = pow(sin(PI * u), 1.6) * smoothstep(0.0, .35, v) * (1.0 - smoothstep(.6, 1.0, v))
				img.set_pixel(i, j, Color(1, 1, 1, a))
		_shaft_tex = ImageTexture.create_from_image(img)
	return _shaft_tex

func glow_quad(col: Color, size: float) -> MeshInstance3D:
	var q = QuadMesh.new(); q.size = Vector2(size, size)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = glow_tex(); m.albedo_color = col
	m.no_depth_test = false
	var mi = MeshInstance3D.new(); mi.mesh = q; mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func add_light(pos: Vector3, col: Color, rng: float, energy: float) -> OmniLight3D:
	var L = OmniLight3D.new()
	L.position = pos; L.light_color = col; L.omni_range = rng; L.light_energy = energy
	L.omni_attenuation = 1.2
	add_child(L)
	lights.append({light = L, base = energy, ph = randf() * TAU})
	return L

func _stair_tile(i: int, j: int) -> bool:
	for a in mg.alcoves:
		if (a.kind == "stairs" or a.kind == "down") and i >= a.tx and i < a.tx + 2 and j >= a.ty0 and j < a.ty0 + a.depth: return true
	return false

# 벽을 판 자리: 계단(위로 올라가는 돌계단) / 테라스 문(바깥 빛)
func _build_alcoves() -> void:
	for a in mg.alcoves:
		var x0: float = a.tx; var zf: float = a.ty0 + a.depth; var zb: float = a.ty0
		if a.kind == "stairs" or a.kind == "down":
			# 돌계단: 올라가는 계단은 벽 속으로 오르고, 내려가는 계단은 바닥 밑 어둠으로 내려간다
			var up: bool = a.kind == "stairs"
			var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var sr = SurfaceTool.new(); sr.begin(Mesh.PRIMITIVE_TRIANGLES)
			var n := 8; var d: float = (zf - zb) / n; var hs: float = WALLZ * .95 / n
			for k in n:
				var z1: float = zf - k * d; var z0: float = z1 - d
				var y: float = (k + 1) * hs if up else -(k + 1) * hs
				var sh: float = (1.0 - .09 * k) if up else (.85 - .1 * k)
				var p := [Vector3(x0, y, z0), Vector3(x0 + 2, y, z0), Vector3(x0 + 2, y, z1), Vector3(x0, y, z1)]
				for q in [0, 1, 2, 0, 2, 3]:
					st.set_color(Color(sh, sh, sh)); st.set_uv(Vector2(p[q].x, p[q].z)); st.set_normal(Vector3.UP); st.add_vertex(p[q])
				var ytop: float = y if up else y + hs
				var rp := [Vector3(x0, ytop, z1), Vector3(x0 + 2, ytop, z1), Vector3(x0 + 2, ytop - hs, z1), Vector3(x0, ytop - hs, z1)]
				for q in [0, 1, 2, 0, 2, 3]:
					sr.set_color(Color(sh * .65, sh * .65, sh * .65)); sr.set_uv(Vector2(rp[q].x, rp[q].y)); sr.set_normal(Vector3.BACK); sr.add_vertex(rp[q])
			if not up:
				# 내려가는 구덩이의 양옆·안쪽 벽
				var D2: float = -WALLZ * 1.1
				for wq in [[Vector3(x0, 0, zf), Vector3(x0, 0, zb), Vector3.RIGHT], [Vector3(x0 + 2, 0, zb), Vector3(x0 + 2, 0, zf), Vector3.LEFT], [Vector3(x0, 0, zb), Vector3(x0 + 2, 0, zb), Vector3.BACK]]:
					var A: Vector3 = wq[0]; var B: Vector3 = wq[1]
					var qp := [A, B, B + Vector3(0, D2, 0), A + Vector3(0, D2, 0)]
					for q in [0, 1, 2, 0, 2, 3]:
						sr.set_color(Color(.35, .35, .4) if q < 2 else Color(.05, .05, .07)); sr.set_uv(Vector2(qp[q].x + qp[q].z, qp[q].y)); sr.set_normal(wq[2]); sr.add_vertex(qp[q])
			var fm: Material = amat(art_tile("floor_a"))
			var wm: Material = amat(art_tile("wall_front"), .25, WALLZ, WALLZ * 2.0)
			_add_mesh(st, fm); _add_mesh(sr, wm)
			_entrance_glow(x0, zb, zf, Color(1, .82, .5) if up else Color(.55, .75, 1), up)
		else:
			var col := Color(.55, .72, 1) if a.kind == "door" else Color(1, .8, .5)
			_entrance_glow(x0, zb, zf, col, true, .75)

# 디아블로3 던전 입구처럼: 입구에서 빛이 새어 나오고(빛줄기·번짐) 작은 빛 알갱이가 떠오른다
func _entrance_glow(x0: float, zb: float, zf: float, col: Color, up: bool, k := 1.0) -> void:
	var cx: float = x0 + 1
	var nodes: Array = []
	# 테라스는 벽이 낮아서 빛도 낮고 작게(그대로 두면 벽 위로 네모난 빛판이 드러남)
	var hz: float = (LOWZ * 1.35 / WALLZ) if mg.terrace else 1.0
	if mg.terrace: k *= .55
	if mg.terrace:
		# 테라스(야외)는 빛판을 쓰지 않음 — 폰에서 벽에 걸려 네모나게 하얗게 뜨는 문제. 빛 알갱이와 은은한 조명만
		_entrance_sparkle(cx, zf, col, k); return
	var g = glow_quad(Color(col, .55 * k), 2.6 * (.7 if mg.terrace else 1.0)); g.position = Vector3(cx, (WALLZ * .9 * hz if up else .2), zb + .3); add_child(g); nodes.append(g)
	var g2 = glow_quad(Color(col, .35 * k), 4.2 * (.7 if mg.terrace else 1.0)); g2.position = Vector3(cx, .6 * hz, zf + .2); add_child(g2); nodes.append(g2)
	# 빛줄기(입구에서 바닥으로 쏟아지는 세로 판 두 장) — 가장자리가 사방으로 부드럽게 사라지게
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; sm.albedo_texture = shaft_tex(); sm.albedo_color = Color(col, .32 * k); sm.cull_mode = BaseMaterial3D.CULL_DISABLED; sm.no_depth_test = false
	for side in [-.35, .35]:
		var q := QuadMesh.new(); q.size = Vector2(2.6, 1.9 * hz)
		var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = sm
		mi.position = Vector3(cx + side, .95 * hz, zf + .9); mi.rotation = Vector3(-.5, side * .6, 0); add_child(mi); nodes.append(mi)
	# 떠오르는 빛 알갱이
	var pt := CPUParticles3D.new(); var pq := QuadMesh.new(); pq.size = Vector2(.06, .06)
	var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; pm.albedo_texture = glow_tex(); pm.albedo_color = Color(col, .9); pm.vertex_color_use_as_albedo = true
	pq.material = pm; pt.mesh = pq; pt.amount = 24; pt.lifetime = 2.2; pt.preprocess = 2.0
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; pt.emission_box_extents = Vector3(.9, .1, .5)
	pt.direction = Vector3(0, 1, .3); pt.spread = 25.0; pt.initial_velocity_min = .2; pt.initial_velocity_max = .5; pt.gravity = Vector3.ZERO
	var cg := Gradient.new(); cg.set_color(0, Color(1, 1, 1, 0)); cg.add_point(.3, Color(1, 1, 1, 1)); cg.set_color(cg.get_point_count() - 1, Color(1, 1, 1, 0)); pt.color_ramp = cg
	pt.position = Vector3(cx, .15, zf - .3); add_child(pt); nodes.append(pt)
	var L = add_light(Vector3(cx, 1.3, zf + .4), col, 5.5, 1.6 * k); nodes.append(L)
	if mg.town == null and not mg.terrace:
		for nd in nodes: fog_nodes.append([nd, cx * 32, zf * 32])

func _entrance_sparkle(cx: float, zf: float, col: Color, k: float) -> void:
	var pt := CPUParticles3D.new(); var pq := QuadMesh.new(); pq.size = Vector2(.06, .06)
	var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; pm.albedo_texture = glow_tex(); pm.albedo_color = Color(col, .8); pm.vertex_color_use_as_albedo = true
	pq.material = pm; pt.mesh = pq; pt.amount = 16; pt.lifetime = 2.0; pt.preprocess = 2.0
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; pt.emission_box_extents = Vector3(.8, .1, .4)
	pt.direction = Vector3(0, 1, .2); pt.spread = 25.0; pt.initial_velocity_min = .2; pt.initial_velocity_max = .4; pt.gravity = Vector3.ZERO
	var cg := Gradient.new(); cg.set_color(0, Color(1, 1, 1, 0)); cg.add_point(.3, Color(1, 1, 1, 1)); cg.set_color(cg.get_point_count() - 1, Color(1, 1, 1, 0)); pt.color_ramp = cg
	pt.position = Vector3(cx, .15, zf - .3); add_child(pt)
	add_light(Vector3(cx, .9, zf + .3), col, 4.0, .9 * k)

func _build_torches() -> void:
	for t in mg.torches:
		var p: Vector2 = t.pos / 32.0
		if t.get("fire", false):
			art_sprite("prop_brazier", t.pos, .95)
			var fl := Sprite3D.new(); fl.texture = tex("res://art/fx_brazier_flame.png"); fl.hframes = 6; fl.pixel_size = ART_PS * 1.5; fl.shaded = false
			fl.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED; fl.position = Vector3(p.x, 1.32, p.y + .05); add_child(fl)
			var ft := fl.create_tween().set_loops()
			for k in 6: ft.tween_callback(func(): fl.frame = k); ft.tween_interval(.11)
			var fg = glow_quad(Color(1, .6, .25, .8), 1.5); fg.position = Vector3(p.x, 1.2, p.y + .08); add_child(fg)
			add_light(Vector3(p.x, 1.5, p.y + .5), Color(1, .62, .32), 7.0 if mg.wreck else 5.0, 3.0 if mg.wreck else 1.3)
		elif t.get("bowl", false):
			art_sprite("sp_g2_3", t.pos, .95)
			var bg = glow_quad(Color(1, .5, .15, .8), 1.4); bg.position = Vector3(p.x, 1.05, p.y + .06); add_child(bg)
			add_light(Vector3(p.x, 1.4, p.y + .4), Color(1, .5, .22), 5.0, 1.3)
		elif t.lamp and mg.town != null and Actor.art().has("bld_lamp"):
			# 마을 길가: 땅바닥 화로 대신 가로등(불빛은 등 머리 높이)
			var lp := art_sprite("bld_lamp", t.pos + Vector2(0, 2), .9)
			var A: Dictionary = Actor.art()["bld_lamp"]; var top: float = (float(A.b[0][3]) - float(A.b[0][1])) * ART_PS * .9
			var g = glow_quad(Color(1, .78, .45, .9), .7); g.position = Vector3(p.x - .30, top * .74, p.y + .06); add_child(g)
			add_light(Vector3(p.x - .3, top, p.y + .3), Color(1, .72, .45), 6.0, 1.2)
		elif t.lamp:
			add_prop("brazier", t.pos + Vector2(0, 2), .55)
			var g = glow_quad(Color(1, .6, .25, .9), .9); g.position = Vector3(p.x, 1.12, p.y + .06); add_child(g)
			add_light(Vector3(p.x, 1.5, p.y + .3), Color(1, .66, .38), 6.0, 1.4)
		else:
			# 벽 횃불: 벽 남쪽 면에 붙임
			var stick = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = Vector3(.08, .3, .08)
			stick.mesh = bm; var sm = StandardMaterial3D.new(); sm.albedo_color = Color(.25, .18, .14); stick.material_override = sm
			stick.position = Vector3(p.x, WALLZ * .55, p.y + .06); add_child(stick)
			if t.get("out", false):      # 꺼진 횃불: 자루만 기울어 남음
				stick.rotation.z = .5; fog_nodes.append([stick, t.pos.x, t.pos.y + 14]); continue
			var g = glow_quad(Color(TORCH.r, TORCH.g * .92, TORCH.b * .7, 1), .7); g.position = Vector3(p.x, WALLZ * .7, p.y + .12); add_child(g)
			var g2 = glow_quad(Color(1, .9, .6, 1), .22); g2.position = Vector3(p.x, WALLZ * .68, p.y + .14); add_child(g2)
			var L = add_light(Vector3(p.x, WALLZ * .7, p.y + (1.1 if mg.wreck else .6)), TORCH, 5.5, 3.4 if mg.wreck else 1.5)
			if mg.wreck: L.omni_attenuation = 1.9
			if mg.town == null:
				for n in [stick, g, g2, L]: fog_nodes.append([n, t.pos.x, t.pos.y + 14])



# ---------------- 스토리 구역 꾸미기(곡선 길 가장자리·경계 띠·바닥 장식·기둥·모서리·벽 밑동·아치) ----------------
static var ART_ASHADER: Shader
static func amat_a(name: String) -> ShaderMaterial:
	var key := "A|%s|%s" % [name, TINT.to_html()]
	if ARTM.has(key): return ARTM[key]
	if ART_ASHADER == null:
		ART_ASHADER = Shader.new()
		ART_ASHADER.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fog : filter_linear;
global uniform vec2 map_size;
uniform vec3 tint = vec3(1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 c = texture(tex, UV);
	float f = texture(fog, wp.xz / map_size).r;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);   // 앞·뒷면 상관없이 바닥처럼 위에서 빛을 받게(뒷면이 시커멓게 되던 문제)
	ALBEDO = c.rgb * tint * f * 1.06;
	ALPHA = c.a * COLOR.a;
	ROUGHNESS = .9; SPECULAR = .1;
}
"""
	var m := ShaderMaterial.new(); m.shader = ART_ASHADER
	m.set_shader_parameter("tex", tex("res://art/%s.png" % name)); m.set_shader_parameter("fog", fog_tex)
	var t := Color.WHITE.lerp(TINT, .25); m.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
	ARTM[key] = m; return m

func _lone_wall(i: int, j: int) -> bool:
	return mg.at(i, j) == 1 and mg.at(i - 1, j) == 0 and mg.at(i + 1, j) == 0 and mg.at(i, j - 1) == 0 and mg.at(i, j + 1) == 0

func _tex_h(name: String) -> float:
	var t: Texture2D = tex("res://art/%s.png" % name)
	return float(t.get_height()) if t else 64.0

# 바닥에 납작하게 깔리는 띠(곡선): pts 를 따라 안쪽(v=0)·바깥쪽(v=1)
func _flat_ribbon(pts: PackedVector2Array, off: float, bw: float, side: float, mat: Material, rep := 4.0, y := .015, offs := PackedFloat32Array()) -> void:
	if pts.size() < 2: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 0.0; var prev: Array = []
	for k in pts.size():
		var a: Vector2 = pts[maxi(0, k - 1)]; var b: Vector2 = pts[mini(pts.size() - 1, k + 1)]
		var d: Vector2 = (b - a).normalized(); var n := Vector2(-d.y, d.x) * side
		if k > 0: u += pts[k].distance_to(pts[k - 1]) / rep
		var o: float = offs[k] if offs.size() == pts.size() else off
		var pin: Vector2 = pts[k] + n * (o - bw * .5); var pout: Vector2 = pts[k] + n * (o + bw * .5)
		var cur := [Vector3(pin.x, y, pin.y), Vector3(pout.x, y, pout.y), u]
		if k > 0:
			var q := [prev[0], prev[1], cur[1], prev[0], cur[1], cur[0]]
			var uv := [Vector2(prev[2], 0), Vector2(prev[2], 1), Vector2(u, 1), Vector2(prev[2], 0), Vector2(u, 1), Vector2(u, 0)]
			for t in 6:
				st.set_color(Color.WHITE); st.set_normal(Vector3.UP); st.set_uv(uv[t]); st.add_vertex(q[t])
		prev = cur
	var mi := _add_mesh(st, mat); mi.sorting_offset = .1

# 세워 놓은 띠(경계 생울타리 등): 아래 가장자리가 pts, 높이 h
func _wall_ribbon(pts: PackedVector2Array, h: float, vbase: float, mat: Material, rep: float) -> void:
	if pts.size() < 2: return
	if building and pts[0].y == pts[-1].y: _blob("box", (pts[0].x + pts[-1].x) / 2.0 + .1, pts[0].y - .02, pts[-1].x - pts[0].x + .3, .55, .5)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 0.0
	for k in range(1, pts.size()):
		var a: Vector2 = pts[k - 1]; var b: Vector2 = pts[k]; var u2: float = u + a.distance_to(b) / rep
		var q := [Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(b.x, 0, b.y), Vector3(a.x, h, a.y), Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y)]
		var uv := [Vector2(u, 0), Vector2(u2, 0), Vector2(u2, vbase), Vector2(u, 0), Vector2(u2, vbase), Vector2(u, vbase)]
		for t in 6:
			st.set_color(Color.WHITE); st.set_normal(Vector3.BACK); st.set_uv(uv[t]); st.add_vertex(q[t])
		u = u2
	var mi := _add_mesh(st, mat); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _decal(id: String, p: Vector2, size_t: float, rot: float) -> void:
	var s := Sprite3D.new(); s.texture = tex("res://art/%s.png" % id)
	if s.texture == null: return
	s.axis = Vector3.AXIS_Y; s.pixel_size = size_t / 256.0; s.shaded = true; s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	s.position = Vector3(p.x, .01, p.y); s.rotation.y = rot; s.sorting_offset = -1.0
	if mg.town == null: fog_nodes.append([s, p.x * 32.0, p.y * 32.0])
	add_child(s)

# 세운 그림(기둥·모서리·아치): 높이 ht(월드 단위)에 맞춰 크기
func _stand(id: String, p: Vector2, ht: float, z_off := 0.0) -> void:
	var A: Dictionary = Actor.art()
	if not A.has(id): return
	var b: Array = A[id].b[0]
	var sc: float = ht / (float(b[3] - b[1]) * ART_PS)
	art_sprite(id, p * 32.0, sc, false, z_off)

# 길가 장면·길섶 풀꽃(mapgen.scene / flats): 순서대로 세우고 깐다
func _build_scene() -> void:
	for d in mg.flats: _decal(d[0], d[1], d[2], d[3])
	for d in mg.scene:
		var sp := art_sprite(d[0], d[1] * 32.0, d[2], d[3])
		if sp != null and String(d[0]) == "ent_crypt" and mg.town != null: sp.modulate = Color(.70, .74, .84)      # 달빛 받은 옛 예배당
		if sp != null and String(d[0]) in ["nat_log", "nat_rock_a", "nat_stump"] and mg.town != null and mg.town.get("grave", false): sp.modulate = Color(.66, .72, .78)
		if sp != null and mg.town != null and mg.town.get("grave", false) and String(d[0]).begins_with("nat_grass"): sp.modulate = Color(.92, .76, .62)      # 마른 풀
		if sp != null and mg.town != null and mg.town.get("hell", false) and not String(d[0]).begins_with("sp_g2"): sp.modulate = Color(.74, .58, .54) if String(d[0]).begins_with("nat_rock") else Color(.42, .30, .30) if String(d[0]).begins_with("nat_") else Color(.86, .66, .60)      # 그을린 나무·바위
		if sp != null and String(d[0]).begins_with("nat_flower"): sp.modulate = Color(1.2, 1.2, 1.22)      # 꽃은 눈에 띄게
		if sp != null and (String(d[0]).begins_with("nat_oak") or String(d[0]).begins_with("nat_pine")):
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED; fade_trees.append([sp, d[1].x * 32.0, d[1].y * 32.0])

func _build_story_dress() -> void:
	var ss := STORY_SET; var rng := RandomNumberGenerator.new(); rng.seed = hash(ss) + mg.MW * 7 + mg.MH
	if mg.town != null and mg.town.get("hell", false): return
	if ss.begins_with("f") and mg.town != null:
		# 길 가장자리 띠: 곡선 양옆
		var en := "tile_pe_%s" % ss
		var bw: float = _tex_h(en) / 128.0
		for pi in mg.paths.size():
			var pl: PackedVector2Array = mg.paths[pi]
			var r0: float = 1.45 if pi == 0 else 1.0
			var rv: PackedFloat32Array = mg.path_r[pi] if pi < mg.path_r.size() else PackedFloat32Array()
			if false: _flat_ribbon(pl, r0, bw, 1.0, amat_a(en), 4.0, .015, rv)     # 가장자리 띠는 안 씀(경계는 바닥 섞기로)
		if ss == "f09":
			for pz in mg.plazas: _decal("dec_f09_ring", pz[0], 1.6, 0.0)      # 광장 가운데 둥근 무늬 하나
		# 북쪽 경계 띠: 열린 땅의 위쪽 가장자리를 이어 부드럽게 다듬은 선 위에 세운다
		var chains: Array = []; var last := {}
		var keep_off: Array = [Vector2(mg.start.x, mg.start.y) / 32.0]
		if mg.stairs != null: keep_off.append(Vector2(mg.stairs.x, mg.stairs.y) / 32.0)
		for i in range(1, mg.MW - 1):
			var nl := {}
			for j in range(1, mg.MH - 1):
				if mg.at(i, j) != 0 or mg.at(i, j - 1) != 1: continue
				# 진짜 바깥 숲 가장자리만(땅 안의 작은 숲·바위 덩어리 앞에는 세우지 않음)
				if mg.groves.has((j - 1) * mg.MW + i) or mg.at(i, j - 2) != 1 or mg.at(i, j - 3) != 1 or mg.at(i, j - 4) != 1: continue
				var bad := false
				for q in keep_off:
					if Vector2(i + .5, j).distance_to(q) < 5.0: bad = true
				if bad: continue
				var best = null; var bd := 3
				for pj in last.keys():
					if absi(pj - j) < bd: bd = absi(pj - j); best = pj
				var ch: Array
				if best != null: ch = last[best]; last.erase(best)
				else: ch = []; chains.append(ch)
				ch.append(Vector2(i + .5, j + .12)); nl[j] = ch
			last = nl
		var bn := "tile_bd_%s" % ss
		for ch in chains:
			if ch.size() < 5: continue
			# 울타리는 가로로 반듯하게: 가장자리가 한 칸 들고 나면 거기서 끊고 새 토막을 세운다(비스듬히 휘지 않게)
			var run := PackedVector2Array()
			for k in ch.size() + 1:
				if k < ch.size() and (run.is_empty() or absf(run[-1].y - ch[k].y) < .01):
					if run.is_empty(): run.append(ch[k] - Vector2(.5, 0))
					run.append(ch[k] + Vector2(.5, 0)); continue
				if run.size() >= 5: _wall_ribbon(run, WALLZ, 470.0 / 512.0, amat_a(bn), 4.0 * WALLZ / (2.0 * 470.0 / 512.0))
				run = PackedVector2Array()
				if k < ch.size(): run.append(ch[k] - Vector2(.5, 0)); run.append(ch[k] + Vector2(.5, 0))
		# 바닥 장식
		var cells: Array = mg.open_cells
		for k in int(cells.size() / 85):
			var c: Vector2i = cells[rng.randi() % cells.size()]
			var p := Vector2(c.x + rng.randf(), c.y + rng.randf())
			if p.distance_to(Vector2(mg.start.x, mg.start.y) / 32.0) < 3.0: continue
			_decal("dec_%s_%d" % [ss, rng.randi() % 8] if not mg.town.get("grave", false) else ["dec_f11_4", "dec_f11_7", "dec_f11_0", "dec_f11_2", "dec_f11_4", "dec_d09_4"][rng.randi() % 6], p, rng.randf_range(1.3, 2.0), rng.randf() * TAU)
	elif ss.begins_with("d") and mg.town == null:
		# 벽 밑동 띠: 북·서·동쪽 벽이 바닥과 닿는 줄
		var wb := "tile_wb_%s" % ss; var bw: float = _tex_h(wb) / 128.0
		for j in range(1, mg.MH - 1):
			var run := PackedVector2Array()
			for i in range(0, mg.MW + 1):
				var ok: bool = i < mg.MW and mg.at(i, j) == 0 and mg.at(i, j - 1) == 1 and not _lone_wall(i, j - 1)
				if ok:
					if run.is_empty(): run.append(Vector2(i, j))
					run.append(Vector2(i + 1, j))
				elif run.size() >= 2:
					var pts := PackedVector2Array()
					var L: float = run[-1].x - run[0].x
					for t in int(L * 2) + 1: pts.append(Vector2(run[0].x + t * .5, j))
					_flat_ribbon(pts, bw * .5, bw, 1.0, amat_a(wb), 4.0, .012)
					run = PackedVector2Array()
				else: run = PackedVector2Array()
		for i in range(1, mg.MW - 1):
			for sd in [-1, 1]:
				var run2 := PackedVector2Array()
				for j in range(0, mg.MH + 1):
					var ok2: bool = j < mg.MH and mg.at(i, j) == 0 and mg.at(i + sd, j) == 1 and not _lone_wall(i + sd, j)
					var xw: float = i + (1.0 if sd == 1 else 0.0)
					if ok2:
						if run2.is_empty(): run2.append(Vector2(xw, j))
						run2.append(Vector2(xw, j + 1))
					elif run2.size() >= 2:
						var pts2 := PackedVector2Array()
						var L2: float = run2[-1].y - run2[0].y
						for t in int(L2 * 2) + 1: pts2.append(Vector2(xw, run2[0].y + t * .5))
						# 띠 안쪽(v=0)이 벽 쪽: 동쪽 벽이면 -x 쪽으로, 서쪽 벽이면 +x 쪽으로 펼친다
						_flat_ribbon(pts2, bw * .5, bw, 1.0 if sd == 1 else -1.0, amat_a(wb), 4.0, .012)
						run2 = PackedVector2Array()
					else: run2 = PackedVector2Array()
		# 홀로 선 벽 칸 = 벽 그림을 감은 굵은 원기둥(네모 블록 대신)
		var cm := StandardMaterial3D.new(); cm.albedo_texture = tex("res://art/tile_col_%s.png" % ss)      # 구역 기둥 그림의 몸통 무늬
		cm.uv1_scale = Vector3(2.0, 1.0, 1.0); cm.roughness = .9; cm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var tm := StandardMaterial3D.new(); tm.albedo_texture = tex("res://art/tile_s_%s_wall_top.png" % ss); tm.roughness = .9
		for j in range(1, mg.MH - 1):
			for i in range(1, mg.MW - 1):
				if not _lone_wall(i, j): continue
				var col := MeshInstance3D.new(); var cy := CylinderMesh.new()
				cy.top_radius = .47; cy.bottom_radius = .5; cy.height = WALLZ; cy.radial_segments = 20; cy.cap_top = false
				col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				col.mesh = cy; col.material_override = cm; col.position = Vector3(i + .5, WALLZ / 2.0, j + .5); add_child(col)
				var cap := MeshInstance3D.new(); var cq := CylinderMesh.new(); cq.top_radius = .5; cq.bottom_radius = .5; cq.height = .08; cq.radial_segments = 20
				cap.mesh = cq; cap.material_override = tm; cap.position = Vector3(i + .5, WALLZ + .04, j + .5); add_child(cap)
				fog_nodes.append([col, (i + .5) * 32.0, (j + .5) * 32.0]); fog_nodes.append([cap, (i + .5) * 32.0, (j + .5) * 32.0])
		for pp in mg.pillars:
			var ps := art_sprite("sp_%s_pillar" % ss, pp, (2.3 if mg.wreck and not mg.boss_room else 3.4) / (480.0 * ART_PS))
			if ps != null: _decal("fx_shadow_soft", pp / 32.0, 1.6, 0.0) if ResourceLoader.exists("res://art/fx_shadow_soft.png") else null
		# 계단 굴 입구 아치
		var A: Dictionary = Actor.art()
		if A.has("sp_%s_arch" % ss):
			for a in mg.alcoves:
				if a.kind != "stairs" and a.kind != "down": continue
				var sc: float = 2.0 / (300.0 * ART_PS)      # 안쪽 구멍(300px)이 계단 굴 폭(2칸)에 맞게
				art_sprite("sp_%s_arch" % ss, Vector2((a.tx + 1) * 32.0, (a.ty0 + a.depth) * 32.0 + 2.0), sc, false, .02)
		# 방마다 바닥 장식 2~4개(가운데 쪽, 통로 앞은 피해서)
		for r in mg.rooms:
			for k in rng.randi_range(2, 4):
				var p := Vector2(r.x + rng.randf_range(1.5, r.w - 1.5), r.y + rng.randf_range(1.8, r.h - 1.2))
				if mg.at(int(p.x), int(p.y)) != 0 or mg.near_alcove(p * 32.0, 60) or _near_pillar(p * 32.0, 1.6): continue
				var idx: int = rng.randi() % 8
				_decal("dec_%s_%d" % [ss, idx], p, rng.randf_range(1.4, 2.0) if idx < 2 else rng.randf_range(1.0, 1.6), rng.randf() * TAU if idx >= 2 else rng.randf_range(-.2, .2))
