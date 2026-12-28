# 움직이는 것들 그리기: 캐릭터·적·시체·상자·떨어진 물건·계단·귀환문·탑 문·탄·효과
# 게임 상태(game.gd, 픽셀 좌표)를 매 프레임 읽어 3D 로 옮긴다.
class_name View
extends Node3D

const S := 1.0 / 32.0
const UP := World.STAND / 32.0     # 세운 그림에서 웹 px 높이 → 3D 높이

var game: Game
var world: World
var player: Actor
var ghost: Sprite3D
var npcs := {}          # id → Actor
var enemies := {}       # id → Actor
var corpses := {}       # id → Actor
var chests := {}        # id → Sprite3D
var sevs := {}          # 스토리 이벤트(성소·갇힌 신입생) id → Node3D
var drops := {}         # id → Node3D
var stairs_node: Node3D
var stairs_key := ""
var portal_node: Node3D
var red_node: Node3D
var gate_node: Node3D
var vm_keep: StandardMaterial3D
var ward_q: MeshInstance3D
var harden_q: MeshInstance3D

# 효과 묶음
var mm_add_glow: MultiMeshInstance3D
var mm_add_dot: MultiMeshInstance3D
var mm_mix_dot: MultiMeshInstance3D
var lines_add := ImmediateMesh.new()
var lines_mix := ImmediateMesh.new()
var batches := {}       # fx 그림 이름 → MultiMeshInstance3D
var shot_lights: Array = []
var tips := {}
var tip_glow: MeshInstance3D
var tip_core: MeshInstance3D
var tip_light: OmniLight3D
var tip_a := 0.0
var tip3 := Vector3()
var shot_h := 1.3          # 내 탄이 나는 높이 = 스태프 끝 높이
var cam_fwd := Vector3(0, -.8, -.6)
var cone_node: MeshInstance3D
var cone_inner: MeshInstance3D
var cone_half := -1.0
var cone_a := 0.0

static var _dot_tex: Texture2D
static func dot_tex() -> Texture2D:
	if _dot_tex == null:
		var g = Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(.8, Color(1, 1, 1, 1))
		var t = GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1, .5); t.width = 64; t.height = 64
		_dot_tex = t
	return _dot_tex

static func w3(x: float, y: float, h := 0.0) -> Vector3: return Vector3(x * S, h, y * S)

func _ready() -> void:
	player = Actor.new(); add_child(player); player.setup_px8("hero_girl", 40); player.spr.layers = 2
	# 가려졌을 때 보이는 실루엣: 나무·집·벽 뒤로 들어가면 가린 부분에만 푸른 윤곽을 그린다(디아블로식)
	ghost = Sprite3D.new(); ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gm := ShaderMaterial.new(); gm.shader = Shader.new()
	gm.shader.code = """shader_type spatial;
render_mode unshaded, depth_test_inverted, depth_draw_never, cull_disabled, blend_mix;
uniform sampler2D tex : source_color, filter_nearest;
void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < .5) discard;
	ALBEDO = mix(vec3(.45, .7, 1.0), c.rgb, .25);
	ALPHA = .55;
}"""
	ghost.material_override = gm; add_child(ghost)
	mm_add_glow = _mm(World.glow_tex(), true)
	mm_add_dot = _mm(dot_tex(), true)
	mm_mix_dot = _mm(dot_tex(), false)
	for im in [[lines_add, true], [lines_mix, false]]:
		var mi = MeshInstance3D.new(); mi.mesh = im[0]
		var m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if im[1] else BaseMaterial3D.BLEND_MODE_MIX
		m.no_depth_test = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.render_priority = 2 if im[1] else 1
		mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-10, -10, -10), Vector3(200, 50, 200))
		add_child(mi)
	ward_q = _anim_quad("fx_shield"); harden_q = _anim_quad("")
	var f = FileAccess.open("res://ui/staff_tips.json", FileAccess.READ)
	if f: tips = JSON.parse_string(f.get_as_text())
	tip_glow = world.glow_quad(Color(1, 1, 1, 0), .9); add_child(tip_glow)
	tip_core = world.glow_quad(Color(1, 1, 1, 0), .28); add_child(tip_core)
	for q in [tip_glow, tip_core]:
		var mm: StandardMaterial3D = q.material_override; mm.no_depth_test = true; mm.render_priority = 4
	tip_light = OmniLight3D.new(); tip_light.omni_range = 3.0; tip_light.light_energy = 0.0; tip_light.light_cull_mask = 0xFFFFD; add_child(tip_light)
	for i in 6:
		var L = OmniLight3D.new(); L.omni_range = 4.0; L.light_energy = 0.0; L.visible = false; L.light_cull_mask = 0xFFFFD      # 주인공(2번 층)은 빼서 쏠 때 얼굴이 하얗게 날아가지 않게
		add_child(L); shot_lights.append(L)

func _mm(tex: Texture2D, add: bool) -> MultiMeshInstance3D:
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q = QuadMesh.new(); q.size = Vector2(1, 1); q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	var mi = MultiMeshInstance3D.new(); mi.multimesh = mm
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = tex; m.no_depth_test = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 3 if add else 1
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-10, -10, -10), Vector3(200, 50, 200))
	add_child(mi)
	return mi

# 그림 프레임을 도는 평면 효과(불덩이·폭발 등)
static var FX_SHADER: Shader
static var FX_MIX: Shader
func _batch(name: String) -> MultiMeshInstance3D:
	if batches.has(name): return batches[name]
	if FX_SHADER == null:
		FX_SHADER = Shader.new()
		FX_SHADER.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying float alpha;
void vertex() { UV.x = (UV.x + INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.y; alpha = INSTANCE_CUSTOM.z; }
void fragment() { vec4 c = texture(tex, UV); ALBEDO = c.rgb; ALPHA = c.a * alpha; }
"""
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	var q = QuadMesh.new(); q.size = Vector2(1, 1); q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	var mi = MultiMeshInstance3D.new(); mi.multimesh = mm
	var m = ShaderMaterial.new(); m.shader = FX_SHADER
	if name.trim_prefix("@") in ["fx_death_smoke", "fx_dust_step", "fx_spawn_smoke", "fx_z_scorch"]:      # 연기·먼지는 빛이 아님(더하기로 그리면 새하얀 구름이 됨)
		if FX_MIX == null: FX_MIX = Shader.new(); FX_MIX.code = FX_SHADER.code.replace("blend_add", "blend_mix")
		m.shader = FX_MIX
	m.set_shader_parameter("tex", load(("res://art/%s.png" % name.substr(1)) if name.begins_with("@") else ("res://assets/sprites/%s.png" % name)))
	m.render_priority = 2
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-10, -10, -10), Vector3(200, 50, 200))
	add_child(mi); batches[name] = mi
	return mi

# 세워 두는 반투명 덧셈 그림(보호막 등): 재질 하나를 프레임마다 고친다
func _anim_quad(name: String) -> MeshInstance3D:
	var q = QuadMesh.new(); q.size = Vector2(1, 1)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = load("res://assets/sprites/%s.png" % name) if name != "" else World.glow_tex()
	var mi = MeshInstance3D.new(); mi.mesh = q; mi.material_override = m; mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi

# ---------------- 맵이 바뀌었을 때 ----------------
func rebuild() -> void:
	for d in [npcs, enemies, corpses, chests, drops, sevs]:
		for k in d.keys(): d[k].queue_free()
		d.clear()
	if stairs_node: stairs_node.queue_free()
	stairs_node = null; stairs_key = ""
	if portal_node: portal_node.queue_free()
	portal_node = null
	if red_node: red_node.queue_free()
	red_node = null
	if gate_node: gate_node.queue_free()
	gate_node = null
	if game.mg.gate != null:
		var tw = game.mg.town
		if tw != null and tw.has("exits"):
			if Actor.art().has("bld_tower_open"): _build_tower(tw.exits.n, tw.gdir == "n")
			else: _build_gate(tw.exits.n)
			if tw.gdir != "n" and vm_keep != null: _gate_off()          # 다른 모드: 탑 문은 불 꺼지고 돌무더기로 막힘
		else: _build_gate(game.mg.gate)

func _sprite(tex: Texture2D) -> Sprite3D:
	var s = Sprite3D.new(); s.texture = tex; s.centered = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS; s.shaded = game.mg.town == null
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return s

# 웹 drawProp 과 같은 크기·기준점으로 소품을 세운다(부모 노드 기준 위치)
func _prop(parent: Node3D, n: String, sc: float, off := Vector2()) -> Sprite3D:
	var M = World.props_meta()
	if not M.has(n): return null
	var m: Dictionary = M[n]
	var s = _sprite(World.tex("res://assets/props/%s.png" % n))
	s.pixel_size = World.PF * sc * UP
	s.position = Vector3(off.x * S + (m.w / 2.0 - m.ax) * s.pixel_size, (m.ay - m.h / 2.0) * s.pixel_size, off.y * S)
	parent.add_child(s); return s

func _glow(parent: Node3D, col: Color, size: float, pos: Vector3) -> MeshInstance3D:
	var g = world.glow_quad(col, size); g.position = pos; parent.add_child(g); return g

func _light(parent: Node3D, pos: Vector3, col: Color, rng: float, en: float) -> OmniLight3D:
	var L = OmniLight3D.new(); L.position = pos; L.light_color = col; L.omni_range = rng; L.light_energy = en; L.omni_attenuation = 1.2
	parent.add_child(L); return L

# 디아블로식 포탈: 세워진 타원 속 푸른 소용돌이 + 가장자리 빛 + 빛 알갱이
static var PORTAL_SH: Shader
func _make_portal(red := false) -> Node3D:
	var n := Node3D.new()
	if PORTAL_SH == null:
		PORTAL_SH = Shader.new(); PORTAL_SH.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform vec3 c1 : source_color = vec3(.25, .55, 1.0);
uniform vec3 c2 : source_color = vec3(.75, .95, 1.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - .5) * vec2(2.0, 2.0);
	float r = length(p);      // 사각 그림 안에 꼭 맞는 타원(위아래가 잘리지 않게)
	if (r > 1.0) discard;
	float a = atan(p.y, p.x);
	float sw = a + r * 5.0 - TIME * 2.6;
	float n = noise(vec2(sw * 1.6, r * 6.0 - TIME * 1.5)) * .6 + noise(vec2(sw * 3.5, r * 12.0)) * .4;
	float rim = smoothstep(.72, .97, r) * (1.0 - smoothstep(.97, 1.0, r));
	float core = 1.0 - smoothstep(.0, .6, r);
	vec3 col = mix(c1, c2, n) * (.45 + n * .9) + c2 * rim * 1.6 + vec3(.9, .97, 1.0) * core * .35;
	ALBEDO = min(col * .8, vec3(.95));      // 하얗게 타서 소용돌이가 안 보이던 것을 낮춤
	ALPHA = clamp(.35 + .55 * n + rim + core * .3, 0.0, 1.0) * (1.0 - smoothstep(.96, 1.0, r));
}
"""
	var q := QuadMesh.new(); q.size = Vector2(1.5, 2.3)
	var sm := ShaderMaterial.new(); sm.shader = PORTAL_SH
	if red:
		# 토끼 동산으로 가는 붉은 포탈(디아블로 카우 포탈처럼)
		sm.set_shader_parameter("c1", Color(.85, .1, .08)); sm.set_shader_parameter("c2", Color(1, .55, .4))
	var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = sm; mi.position = Vector3(0, 1.2, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi)
	var gc := Color(1, .3, .2) if red else Color(.4, .65, 1)
	_glow(n, Color(gc, .55), 3.2, Vector3(0, 1.2, .1))
	_glow(n, Color(gc.lightened(.1), .35), 2.2, Vector3(0, .1, .3))
	_light(n, Vector3(0, 1.3, .7), Color(1, .4, .3) if red else Color(.5, .7, 1), 6.0, 1.8)
	return n

func _gate_off() -> void:
	for c in gate_node.get_children():
		if c is Light3D or c is CPUParticles3D: c.visible = false
		elif c is MeshInstance3D and (c as MeshInstance3D).mesh is QuadMesh: c.visible = false
		elif c is Sprite3D: (c as Sprite3D).modulate = Color(.55, .55, .65)
	if vm_keep: vm_keep.albedo_color = Color(.08, .06, .1); vm_keep.emission_energy_multiplier = 0.0

# 거대한 탑 밑동(픽셀랩 그림, 한 점 = 주인공 한 점): 꼭대기는 화면 밖으로 솟아 안 보인다. 타워 모드면 문이 열려 있고, 다른 모드면 봉인된 닫힌 문
func _build_tower(g: Vector2, open: bool) -> void:
	vm_keep = null
	gate_node = Node3D.new(); gate_node.position = w3(g.x, g.y); add_child(gate_node)
	var gs := world.art_sprite("bld_tower_open" if open else "bld_tower_closed", Vector2.ZERO, 1.2)
	gs.get_parent().remove_child(gs); gate_node.add_child(gs)
	gs.modulate = Color.WHITE; gs.position.x = -(312.0 - 256.0) * 2.0 * gs.pixel_size; gs.position.z = -.2      # 문이 길 한가운데 오게
	var sd := Sprite3D.new(); sd.texture = load("res://art/fx_shade_box.png"); sd.axis = Vector3.AXIS_Y; sd.pixel_size = 1.0 / 128.0; sd.scale = Vector3(13.2, 1, 2.6); sd.shaded = false
	sd.modulate = Color(.01, .02, .05, .5); sd.position = Vector3(-1.0, .02, -.2); sd.sorting_offset = -1.0; gate_node.add_child(sd)
	if open:
		var ig = world.glow_quad(Color(.7, .4, 1.0, .5), 4.2); ig.position = Vector3(0, 1.9, .1); gate_node.add_child(ig)
		var fg := world.glow_quad(Color(.7, .4, 1.0, .35), 5.0); fg.rotation.x = -PI / 2; fg.position = Vector3(0, .05, 1.2); gate_node.add_child(fg)
		_light(gate_node, Vector3(0, 1.2, 1.4), Color(.7, .45, 1.0), 7.0, 1.2)
	else:
		var ig2 = world.glow_quad(Color(.35, .75, 1.0, .35), 1.8); ig2.position = Vector3(0, 2.7, .1); gate_node.add_child(ig2)      # 봉인 문장

func _build_gate(g: Vector2) -> void:
	# 마을 북쪽 탑 입구(디아블로1 대성당 입구처럼): 돌 계단 → 큰 고딕 아치 → 반쯤 열린 나무 문 → 어둠 속 으스스한 빛
	gate_node = Node3D.new(); gate_node.position = w3(g.x, g.y); add_child(gate_node)
	vm_keep = StandardMaterial3D.new()
	var stone: Material = World.pbr("large_sandstone_blocks", .5)
	var dark_stone: Material = World.pbr("stone_brick_wall_001", .5)
	var step_m: Material = World.pbr("stone_tiles_02", .6)
	var art_gate: bool = Actor.art().has("bld_tower_gate")
	if art_gate:
		# 손그림 탑 입구 한 장(돌벽·아치·계단·횃대가 다 그려져 있음)
		var gs := world.art_sprite("bld_tower_gate", Vector2.ZERO, 1.3)
		gs.get_parent().remove_child(gs); gate_node.add_child(gs)
		gs.position.x = 0; gs.position.z = -.35
	var box := func(size: Vector3, pos: Vector3, m: Material, rot := Vector3()) -> MeshInstance3D:
		var mi = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = size; mi.mesh = bm; mi.material_override = m
		mi.position = pos; mi.rotation = rot
		if art_gate and m != vm_keep: mi.visible = false
		gate_node.add_child(mi); return mi
	# 정면 벽(두껍게) + 위쪽 톱니 + 양옆 부벽
	# 정면 벽은 문 자리를 비우고 세 덩어리로(왼쪽·오른쪽·문 위) — 문 안이 뚫려 보인다
	box.call(Vector3(4.3, 4.4, 1.6), Vector3(-3.35, 2.2, -1.25), stone)
	box.call(Vector3(4.3, 4.4, 1.6), Vector3(3.35, 2.2, -1.25), stone)
	box.call(Vector3(2.4, 1.4, 1.6), Vector3(0, 3.7, -1.25), stone)
	for k in 13: box.call(Vector3(.52, .5, 1.6), Vector3(-5.5 + .26 + k * .895, 4.65, -1.25), stone)
	for sx in [-1, 1]:
		box.call(Vector3(1.1, 5.2, 2.2), Vector3(sx * 2.25, 2.6, -1.0), dark_stone)       # 문 양옆 큰 기둥
		box.call(Vector3(1.3, .35, 2.4), Vector3(sx * 2.25, 5.3, -1.0), stone)
		box.call(Vector3(.9, 3.4, 1.8), Vector3(sx * 4.9, 1.7, -.95), dark_stone)         # 끝 부벽
	# 아치: 문틀 위로 돌을 겹겹이(뾰족 아치 느낌)
	for i in 7:
		var t: float = i / 6.0
		var ang: float = lerp(-1.15, 1.15, t)
		box.call(Vector3(.62, .5, 1.9), Vector3(sin(ang) * 1.45, 2.9 + cos(ang) * 1.05, -.95), stone, Vector3(0, 0, -ang))
	box.call(Vector3(.55, .7, 2.0), Vector3(0, 4.05, -.9), dark_stone)                    # 쐐기돌
	# 활짝 열린 아치: 안쪽은 막힌 벽이 아니라 보랏빛이 쏟아져 나오는 통로
	var pg := Gradient.new(); pg.set_color(0, Color(.95, .7, 1.0)); pg.add_point(.45, Color(.55, .25, .95)); pg.set_color(pg.get_point_count() - 1, Color(.12, .04, .22))
	var pt2 := GradientTexture2D.new(); pt2.gradient = pg; pt2.fill = GradientTexture2D.FILL_RADIAL; pt2.fill_from = Vector2(.5, .75); pt2.fill_to = Vector2(1.0, .2); pt2.width = 128; pt2.height = 128
	var vm := vm_keep; vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; vm.albedo_texture = pt2
	vm.emission_enabled = true; vm.emission_texture = pt2; vm.emission = Color.WHITE; vm.emission_energy_multiplier = 1.6
	box.call(Vector3(2.45, 3.05, .08), Vector3(0, 1.52, -2.05), vm)                 # 빛나는 안쪽
	var side_m: Material = World.pbr("stone_brick_wall_001", .5)
	for sx in [-1, 1]: box.call(Vector3(.1, 3.1, 1.7), Vector3(sx * 1.25, 1.55, -1.25), side_m)
	for gq in ([[3.0, .5, .6]] if art_gate else [[3.6, .75, -1.6], [5.2, .45, -.4], [3.0, .5, .6]]):
		var ig = world.glow_quad(Color(.7, .4, 1.0, gq[1]), gq[0]); ig.position = Vector3(0, 1.3, gq[2]); gate_node.add_child(ig)
	var gk: float = .3 if art_gate else 1.0       # 손그림은 빛이 이미 그려져 있어서 조명을 약하게
	_light(gate_node, Vector3(0, 1.4, -.6 if not art_gate else .4), Color(.7, .45, 1.0), 9.0 * (.5 if art_gate else 1.0), 2.6 * gk)
	_light(gate_node, Vector3(0, .6, 1.6), Color(.6, .4, 1.0), 6.0, 1.2 * gk)
	# 반쯤 열린 무거운 나무 문 두 짝
	var wood: Material = Props3D.m("wood", Color(.42, .3, .22), .8)
	var iron: Material = Props3D.metal(Color(.25, .24, .26), .45)
	for sx in ([] if art_gate else [-1, 1]):
		var dn := Node3D.new(); dn.position = Vector3(sx * 1.2, 0, -.45); dn.rotation.y = sx * -1.5; gate_node.add_child(dn)   # 안쪽 벽에 붙도록 활짝
		var dmi = MeshInstance3D.new(); var db = BoxMesh.new(); db.size = Vector3(1.2, 3.0, .12); dmi.mesh = db; dmi.material_override = wood
		dmi.position = Vector3(-sx * .6, 1.5, 0); dn.add_child(dmi)
		for y in [.6, 1.6, 2.5]:
			var bi = MeshInstance3D.new(); var bb = BoxMesh.new(); bb.size = Vector3(1.22, .1, .14); bi.mesh = bb; bi.material_override = iron
			bi.position = Vector3(-sx * .6, y, 0); dn.add_child(bi)
	# 문 앞 돌계단 세 단
	for k in 3:
		box.call(Vector3(3.6 - k * .3, .16, .55), Vector3(0, .08 + k * .16, .05 - k * .45), step_m)
	# 양옆 화로(기둥 위 불)
	for sx in [-1, 1]:
		var br := Props3D.make("brazier", .8, 7 + sx); br.position = Vector3(sx * 3.4, 0, .6); gate_node.add_child(br)
		if art_gate: br.visible = false
		var fg = world.glow_quad(Color(1, .55, .2, .95), 1.0); fg.position = Vector3(sx * 3.4, 1.15, .66); gate_node.add_child(fg)
		_light(gate_node, Vector3(sx * 3.4, 1.6, .9), Color(1, .6, .3), 6.5, 1.6 * gk)
	# 입구에서 새어 나오는 빛 알갱이·안개
	var pt := CPUParticles3D.new(); var pq := QuadMesh.new(); pq.size = Vector2(.08, .08)
	var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; pm.albedo_texture = World.glow_tex(); pm.albedo_color = Color(.8, .55, 1, .9); pm.vertex_color_use_as_albedo = true
	pq.material = pm; pt.mesh = pq; pt.amount = 46; pt.lifetime = 2.8; pt.preprocess = 2.0
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; pt.emission_box_extents = Vector3(1.0, .6, .2)
	pt.direction = Vector3(0, .6, 1); pt.spread = 30.0; pt.initial_velocity_min = .2; pt.initial_velocity_max = .5; pt.gravity = Vector3.ZERO
	var cg := Gradient.new(); cg.set_color(0, Color(1, 1, 1, 0)); cg.add_point(.3, Color(1, 1, 1, 1)); cg.set_color(cg.get_point_count() - 1, Color(1, 1, 1, 0)); pt.color_ramp = cg
	pt.position = Vector3(0, .8, -1.4 if not art_gate else -.1); gate_node.add_child(pt)

# ---------------- 매 프레임 ----------------
func sync(dt: float) -> void:
	var G = game.G; var P = game.P; var mg = game.mg
	# 주인공 앞(카메라 쪽)에서 가리는 나무는 반투명
	for ft in world.fade_trees:
		var s: Sprite3D = ft[0]
		if not is_instance_valid(s): continue
		var dy: float = ft[2] - P.y; var dx: float = absf(ft[1] - P.x)
		var want: float = .35 if dy > 0 and dy < 150 and dx < 80 else 1.0
		s.modulate.a = lerpf(s.modulate.a, want, min(1.0, dt * 8.0))
	# 플레이어
	player.position = w3(P.x, P.y + 2)
	# 계단을 오르내리는 동안: 발이 계단 높이를 따라가고, 벽에 가려 잘리지 않게 맨 앞에 그린다
	var climbing: bool = G.pull != null and G.pull.what in ["stairs", "down", "gate", "portal"] and not G.pull.has("face")
	if climbing:
		var fr: float = clamp((G.pull.ty + 58 - P.y) / 58.0, 0.0, 1.0)
		if G.pull.what in ["stairs", "down"]: player.position.y = fr * World.WALLZ * .95 * (1.0 if G.pull.what == "stairs" else -1.0)
	player.spr.no_depth_test = climbing
	var hid: String = "hero_" + String(P.get("hero", "girl"))
	if player.px8 != hid: player.setup_px8(hid, 40)
	player.face = P.face
	player.set_anim(P.anim); player.at = P.at
	player.casting = P.firing and P.active != null and G.floor > 0 and G.state == "play"
	player.tick(0)
	var ps: Sprite3D = player.spr
	ghost.texture = ps.texture; ghost.region_enabled = ps.region_enabled; ghost.region_rect = ps.region_rect; ghost.centered = ps.centered
	ghost.pixel_size = ps.pixel_size; ghost.flip_h = ps.flip_h; ghost.offset = ps.offset
	ghost.global_transform = ps.global_transform; ghost.global_position += Vector3(0, 0, .04)     # 제 몸에는 안 겹치게 살짝 앞
	# 푸른 윤곽은 높은 벽 뒤로 완전히 들어갔을 때만. 통·상자 같은 낮은 물건 뒤에서는 그냥 가려진다(앞에 튀어나와 보이던 문제)
	var gi := int(P.x / 32.0); var gj := int(P.y / 32.0)
	ghost.visible = player.visible and ps.visible and not climbing and mg.town == null and (mg.at(gi, gj + 1) == 1 or mg.at(gi, gj + 2) == 1)
	(ghost.material_override as ShaderMaterial).set_shader_parameter("tex", ps.texture)
	var blink: bool = P.inv > 0 and int(G.time * 30) % 2 == 1
	player.spr.modulate = Color(2.2, 2.2, 2.2) if blink else Color.WHITE
	P.tip = {x = P.x + cos(P.face) * 16, y = P.y - 30 + sin(P.face) * 6}
	_ward(P, G)
	_staff_tip(P, G, dt)
	# 마을 사람
	for n in G.npcs:
		if not npcs.has(n.id):
			var a = Actor.new(); add_child(a); npcs[n.id] = a
			var p8n: String = n.get("px8", NPC_PX8.get(n.id, ""))
			if n.get("wander", false) and not ResourceLoader.exists("res://art/px8/%s.png" % p8n):
				p8n = "hero_boy" if int(n.id.substr(1)) % 2 == 0 else "hero_girl"; n.tint8 = ["#c8e0ff", "#ffd8c8", "#d8ffd0", "#f0d0ff"][int(n.id.substr(1)) % 4]   # 주민 그림이 오기 전 임시
			if p8n != "" and ResourceLoader.exists("res://art/px8/%s.png" % p8n):
				a.setup_px8(p8n, n.get("h", 38.0))
				if n.has("tint8"): a.spr.modulate = Color(n.tint8)
			elif NPC_PX.has(n.id): a.setup_px(NPC_PX[n.id][0], NPC_PX[n.id][1])
			else: a.setup(n.get("spr", n.id), NPC_ART.get(n.id, ["", 46])[1], NPC_ART.get(n.id, [""])[0])
			if n.has("tint") and a.aid == "" and a.px == "": a.spr.modulate = Color(n.tint).lerp(Color.WHITE, .45)
		var a: Actor = npcs[n.id]
		a.position = w3(n.x, n.y + (0 if a.px8 != "" else 13))
		var mv: bool = n.get("mv", false)
		a.face = atan2(n.vy, n.vx) if mv else atan2(P.y - n.y, P.x - n.x)
		if a.px8 != "": a.set_anim("run" if mv else "stance")
		a.at = G.time + n.x; a.tick(0)
	# 적
	var live = {}
	for e in G.enemies:
		live[e.id] = true
		if not enemies.has(e.id):
			var a = Actor.new(); add_child(a); enemies[e.id] = a
			var pxi: Array = Game.px_of(e)
			if pxi.size() > 3: a.setup_px8(pxi[0], pxi[1])
			elif pxi.size():
				a.setup_px(pxi[0], pxi[1], pxi[2])
				if e.d.get("tint", "") != "": a.spr.modulate = Color(e.d.tint).lerp(Color.WHITE, .4)   # 변종은 같은 그림에 색만
			else: a.setup(Game.spr_name(e), Game.enemy_h(e), Game.art_id(e))
			if e.get("elite", false) or e.get("cowq", false) or e.type == "rabbit_king":
				# 유니크 몬스터·괴생물·토끼왕: 몸 주위로 제 색 빛
				var ec := Color(e.get("tint", "#ffd76a"))
				_glow(a, Color(ec, .5), 2.8, Vector3(0, .9, -.2)); _light(a, Vector3(0, 1.2, .6), ec, 4.0, 2.2)
		var a: Actor = enemies[e.id]
		var vis = mg.is_seen(e.x, e.y)
		a.visible = vis
		if not vis: continue
		a.position = w3(e.x, e.y)
		a.face = atan2(e.y - P.y, e.x - P.x) if e.fearT > 0 else atan2(P.y - e.y, P.x - e.x)
		if e.has("herd") and not e.aggro and Game.hyp(e.vx, e.vy) > 6: a.face = atan2(e.vy, e.vx)   # 무리 지어 어슬렁일 땐 가는 쪽을 봄
		a.set_anim(e.anim); a.atk_dur = float(e.get("atkDur", .45)); a.at = e.at; a.tick(0)
		var alpha = 1.0
		if e.d.has("hidden"):
			var dp = Game.hyp(P.x - e.x, P.y - e.y)
			alpha = 1.0 if dp < 110 else (.35 if dp < 170 else .06)
		var c = Color(e.tint).lerp(Color.WHITE, .25) * 1.15 if e.get("elite", false) else (Color(e.d.tint) if e.d.has("tint") and a.aid == "" and not (a.px8 in Game.PX8_OWN) else Color.WHITE)
		if e.flash > 0: c = Color(2.4, 2.4, 2.4)
		elif e.frozenT > 0: c = Color(.62, .86, 1.35)
		elif e.shield > 0: c = Color(.85, .9, 1.2)
		if e.boss == "flesh" and e.split: c *= Color(1.12, .9, .9)
		c.a = alpha
		a.spr.modulate = c
		a.shadow.visible = alpha > .5
	for k in enemies.keys():
		if not live.has(k):
			enemies[k].queue_free(); enemies.erase(k)
	# 시체
	live = {}
	for c in G.corpses:
		live[c.id] = true
		if not corpses.has(c.id):
			var a = Actor.new(); add_child(a)
			if c.get("px", []).size() > 3: a.setup_px8(c.px[0], c.px[1])
			elif c.get("px", []).size(): a.setup_px(c.px[0], c.px[1], c.px[2])
			else: a.setup(c.name, c.H, c.get("art", ""))
			a.face = c.ang; a.set_anim("die"); corpses[c.id] = a
			a.position = w3(c.x, c.y)
		var a: Actor = corpses[c.id]
		a.visible = mg.is_seen(c.x, c.y)
		a.at = c.t; a.tick(0)
		var al: float = max(0.0, 1 - (c.t - 6) / 3) if c.t > 6 else 1.0
		var tc: Color = Color(c.tint).lerp(Color.WHITE, .4) if c.get("tint", "") != "" and (a.px != "" or a.px8 != "") and not (a.px8 in Game.PX8_OWN) else Color.WHITE
		a.spr.modulate = Color(tc, al); a.shadow.visible = c.t < 1.0
	for k in corpses.keys():
		if not live.has(k):
			corpses[k].queue_free(); corpses.erase(k)
	# 상자: 닿으면 0.5초 뒤 끼이익 열리는 애니메이션(모델에 든 열림 동작)
	for c in G.chests:
		if not chests.has(c.id):
			var n = Node3D.new(); n.position = w3(c.x, c.y + 4); add_child(n); chests[c.id] = n
			var ck: String = c.get("kind", "")
			var cb: String = ("prop_chest_" + ck) if ck in ["coin", "boss"] else "prop_chest"          # 보통 상자: prop_chest_closed / prop_chest_open
			if true:
				# 정면 상자 그림(닫힘/열림 두 장)
				var aid: String = cb + ("_open" if c.open else ("" if ck in ["coin", "boss"] else "_closed"))
				var am: Dictionary = Actor.art()[aid]
				var sp3 := Sprite3D.new(); sp3.texture = World.tex("res://art/%s.png" % aid); sp3.pixel_size = World.ART_PS * 1.0
				sp3.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS; sp3.shaded = true; sp3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sp3.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				sp3.position = Vector3(0, (float(am.b[0][3]) - am.h / 2.0) * sp3.pixel_size, 0); n.add_child(sp3)
				n.set_meta("spr", sp3); n.set_meta("cb", cb); n.set_meta("anim", null)
			n.set_meta("state", 2 if c.open else 0)
			if not c.open:
				var g := _glow(n, Color(1, .8, .35, .55), 1.6, Vector3(0, .55, .15)); g.name = "aura"
				var L := _light(n, Vector3(0, 1.0, .5), Color(1, .8, .4), 3.0, .9); L.name = "auraL"
		var n: Node3D = chests[c.id]
		n.visible = mg.is_seen(c.x, c.y)
		var stt: int = 2 if c.open else (1 if c.get("opening", -1.0) >= 0 else 0)
		if stt > int(n.get_meta("state")):
			if int(n.get_meta("state")) == 0:
				var ap = n.get_meta("anim")
				if ap and ap.has_animation("Chest_Open"): ap.play("Chest_Open")
				if n.has_meta("spr"): (n.get_meta("spr") as Sprite3D).texture = World.tex("res://art/%s_open.png" % n.get_meta("cb")); _chest_foot(n)
				for nm in ["aura", "auraL"]:
					var x = n.get_node_or_null(nm)
					if x: x.queue_free()
			n.set_meta("state", stt)
		var au = n.get_node_or_null("aura")
		if au and stt == 0:
			var pul: float = .5 + .5 * sin(G.time * 3.0 + c.x)
			(au.material_override as StandardMaterial3D).albedo_color = Color(1, .8, .35, .3 + .35 * pul)
			if randf() < .05 and n.visible: G.fx.append({x = c.x + Game.rnd(-14, 14), y = c.y + Game.rnd(-6, 6), vx = 0.0, vy = -25.0, life = .7, max = .7, color = "#ffe08a", size = 1.6, h = .5})
	# 스토리 이벤트: 성소(석상 + 빛), 갇힌 신입생(보라 사슬 빛)
	for e in G.get("sev", []):
		if e.k == "ambush": continue
		if not sevs.has(e.id):
			var n := Node3D.new(); n.position = w3(e.x, e.y); add_child(n); sevs[e.id] = n
			var col: Color = Color(.55, 1, .75) if e.k == "heal" else (Color(.6, .8, 1) if e.k == "wis" else (Color(1, .82, .35) if e.k == "qitem" else Color(.85, .5, 1)))
			if e.k == "rescue" or e.k == "qnpc":
				var a := Actor.new(); n.add_child(a)
				var epx: String = e.get("px", "hero_apprentice")
				if epx in ["hero_apprentice", ""] and ResourceLoader.exists("res://art/px8/npc_freshman.png"): a.setup_px8("npc_freshman", 36)   # 새 픽셀 신입생(묶임 → 환호)
				elif epx == "npc_student_boy": a.setup_px8("npc_student_boy", 36)
				elif epx == "npc_shop_aunt" and ResourceLoader.exists("res://art/px8/npc_shopaunt.png"): a.setup_px8("npc_shopaunt", 40)   # 새 픽셀 매점 아주머니(묶임 → 환호)
				else:
					a.setup_px(epx, 36 if epx != "npc_shop_aunt" else 40)
					if epx == "hero_apprentice": a.spr.modulate = Color(.8, .85, 1)
				a.position = Vector3(0, 0, .3)
				n.set_meta("act", a)
			elif e.k == "qitem":
				pass
			else:
				n.add_child(Props3D.make("statue", 1.0, e.id))
			var g := _glow(n, Color(col, .55), 2.2, Vector3(0, .6, .2)); g.name = "aura"
			var L := _light(n, Vector3(0, 1.3, .5), col, 4.0, 1.2); L.name = "auraL"
			n.set_meta("col", col)
		var n2: Node3D = sevs[e.id]
		n2.visible = mg.is_seen(e.x, e.y) and not (e.k == "qitem" and e.done)
		if e.k == "qnpc": n2.position = w3(e.x, e.y)
		var act = n2.get_meta("act") if n2.has_meta("act") else null
		if act:
			act.face = atan2(P.y - e.y, P.x - e.x); act.at = G.time
			if act.px8 != "":
				act.face = PI / 2                     # 묶인 모습·환호는 정면(남쪽)
				var freed: bool = e.done or e.get("follow", false)
				act.tied = not freed
				if not freed: act.set_anim("hit"); act.at = G.time   # 묶여서 버둥(묶인 장면만 반복)
				elif e.k == "rescue": act.set_anim("attack"); act.at = fmod(G.time - float(e.get("doneT", G.time)), .45)   # 환호(반복)
			act.tick(0)
		for nm in ["aura", "auraL"]:
			var x = n2.get_node_or_null(nm)
			if x and e.done: x.queue_free()
		var au = n2.get_node_or_null("aura")
		if au and not e.done:
			var pul: float = .5 + .5 * sin(G.time * 2.5 + e.x)
			(au.material_override as StandardMaterial3D).albedo_color = Color(n2.get_meta("col"), .3 + .4 * pul)
		if e.done and e.k == "rescue" and act:
			if not e.has("doneT"): e.doneT = G.time
			act.visible = G.time - float(e.doneT) < 1.8      # 잠깐 환호하고 사라짐
		if e.k == "qnpc" and act and e.follow: act.face = atan2(P.y - e.y, P.x - e.x); act.set_anim("run" if G.time - float(e.get("mv", -9.0)) < .2 else "idle")
	# 떨어진 물건
	_sync_drops(G, P)
	# 계단
	var sk = ""
	if mg.stairs != null and G.floor > 0 and not mg.stairs.get("alcove", false): sk = "%d,%d" % [int(mg.stairs.x), int(mg.stairs.y)]
	if sk != stairs_key:
		if stairs_node: stairs_node.queue_free()
		stairs_node = null; stairs_key = sk
		if sk != "":
			stairs_node = Node3D.new(); stairs_node.position = w3(mg.stairs.x, mg.stairs.y); add_child(stairs_node)
			if mg.stairs.get("road", false):
				# 옆길: 길가 이정표 + 은은한 빛(길은 맵 끝으로 이어짐)
				var sg := world.art_sprite("bld_sign", Vector2.ZERO, .9)
				if sg: sg.get_parent().remove_child(sg); stairs_node.add_child(sg); sg.position.x = -1.6; sg.position.z = -1.4
				_light(stairs_node, Vector3(1.0, 1.0, 0), Color(1, .86, .6), 4.0, .6)
			elif mg.stairs.has("ent"):
				# 건물·지하 입구: 전용 그림(ent_*)이 있으면 그것, 없으면 임시로 석조 아치
				var en: String = "ent_" + String(mg.stairs.ent)
				var es := world.art_sprite(en if Actor.art().has(en) else "bld_tower_gate", Vector2.ZERO, .85 if Actor.art().has(en) else .62)
				if es: es.get_parent().remove_child(es); stairs_node.add_child(es); es.position.x = 0; es.position.z = -.5
				_glow(stairs_node, Color(1, .8, .45, .35), 2.0, Vector3(0, .4, .3))
				_light(stairs_node, Vector3(0, 1.2, .6), Color(1, .82, .5), 5.0, .9)
			else:
				_prop(stairs_node, "stairs_down", .5, Vector2(0, 18))
				_glow(stairs_node, Color(1, .8, .35, .5), 2.4, Vector3(0, .5, .5))
				_light(stairs_node, Vector3(0, 1.2, .5), Color(1, .82, .45), 5.0, 1.0)
	if stairs_node and mg.stairs != null: stairs_node.visible = mg.is_seen(mg.stairs.x, mg.stairs.y)
	# 귀환문
	if G.get("redPortal") != null and red_node == null:
		red_node = _make_portal(true); add_child(red_node)
	elif G.get("redPortal") == null and red_node != null:
		red_node.queue_free(); red_node = null
	if red_node:
		red_node.position = w3(G.redPortal.x, G.redPortal.y)
		var ka: float = ease(clamp((G.time - G.redPortal.get("born", -9.0)) / .6, 0.0, 1.0), .4)
		red_node.scale = Vector3.ONE * max(ka, .001)
		if randf() < .4: G.fx.append({x = G.redPortal.x + Game.rnd(-16, 16), y = G.redPortal.y + Game.rnd(-4, 6), vx = 0.0, vy = -20.0, life = .7, max = .7, color = "#ff8a70", size = 1.8, h = Game.rnd(.3, 1.8)})
	if G.portal != null and portal_node == null:
		portal_node = _make_portal(G.portal.get("red", false)); add_child(portal_node)
	elif G.portal == null and portal_node != null:
		portal_node.queue_free(); portal_node = null
	if portal_node:
		portal_node.position = w3(G.portal.x, G.portal.y)
		# 생길 때 작은 점에서 커지고, 닫힐 때 작아지며 사라진다
		var age: float = G.time - G.portal.get("born", -9.0)
		var k: float = ease(clamp(age / .5, 0.0, 1.0), .4)
		if G.portal.has("close_at"): k *= 1.0 - clamp((G.time - G.portal.close_at) / .5, 0.0, 1.0)
		portal_node.scale = Vector3.ONE * max(k, .001) * (1.2 if G.floor > 0 else 1.0)
		if randf() < .4 * k: G.fx.append({x = G.portal.x + Game.rnd(-16, 16), y = G.portal.y + Game.rnd(-4, 6), vx = 0.0, vy = -20.0, life = .7, max = .7, color = "#a8d8ff", size = 1.8, h = Game.rnd(.3, 1.8)})
	_sync_fx(G, P)

# 스태프 끝: 시전하는 동안 스킬 색으로 반짝임
const NPC_ART := {guide = ["npc_lumen_full", 48.0], shop = ["npc_mira_full", 45.0], smith = ["npc_kael_full", 51.0]}
# 새 8방향 픽셀 NPC(있으면 우선)
const NPC_PX8 := {guide = "npc_lumen", shop = "npc_mira", smith = "npc_kael"}
const NPC_PX := {guide = ["npc_lumen_cat", 26.0], shop = ["npc_shop_aunt", 40.0]}
# 새 주인공 그림의 스태프 끝(칸 가운데 기준 x, 위에서 y — 절반 크기 px)
const TIP_ART := {idle = [[-41, 96], [-32, 97], [31, 97], [36, 96]], cast = [[-49, 121], [-91, 117], [98, 120], [86, 120]]}

func _staff_tip(P, G, dt: float) -> void:
	var casting: bool = P.firing and P.active != null and G.floor > 0 and G.state == "play"
	tip_a = move_toward(tip_a, 1.0 if casting else 0.0, dt * (10.0 if casting else 5.0))
	tip3 = player.position + Vector3(0, .9, 0)
	var vis := tip_a > .01 and tips.size() > 0
	tip_glow.visible = vis; tip_core.visible = vis; tip_light.visible = vis
	var pos: Vector3
	if player.px8 != "":
		# 8방향 주인공: 지팡이 끝 ≈ 바라보는 쪽 옆, 머리 높이
		var fx: float = cos(P.face); var fy: float = sin(P.face)
		# 지팡이는 왼손: 바라보는 방향의 왼쪽 옆, 보석 높이는 키의 약 70%
		pos = player.position + Vector3(fx * .2 + fy * .34, (float(player.p8.hgt) * .7) * player.aps, fy * .2 - fx * .34)
		_tip_fx(P, G, pos, vis); return
	if player.px != "":
		# 새 픽셀 주인공: 지팡이 보석 = 32칸 기준 (25, 5)
		var ap2: float = player.aps; var u: float = player.px_cell / 32.0
		var sx: float = (25.0 - 16.0) * u * (-1.0 if player.spr.flip_h else 1.0)
		pos = player.position + player.spr.position + Vector3(sx * ap2, (16.0 - 5.0) * u * ap2, .08)
		_tip_fx(P, G, pos, vis); return
	if player.aid != "":
		var tt: Array = TIP_ART.get(player.sheet, TIP_ART.idle)[player.cell]
		var ap: float = player.aps
		pos = player.position + player.spr.position + Vector3(tt[0] * ap, (128.0 - tt[1]) * ap, .08)
		_tip_fx(P, G, pos, vis); return
	if tips.is_empty(): return
	var cf: Array = player.cur_frame()
	var an: String = "run" if cf[0] == "run" else "stance"
	var row: Array = tips[an][cf[1]]
	var t = row[min(cf[2], row.size() - 1)]
	if t == null: t = row[0]
	if t == null: return
	var ps: float = player.spr.pixel_size
	pos = player.position + Vector3(t[0] * ps, -t[1] * ps, .08)
	_tip_fx(P, G, pos, vis)

func _tip_fx(P, G, pos: Vector3, vis: bool) -> void:
	tip3 = pos
	shot_h = clamp(pos.y + .1, 1.3, 1.9); game.shot_h = shot_h
	if not vis: return
	var col := Color(game.act_color())
	var pulse := .8 + .2 * sin(G.time * 18.0) + .1 * sin(G.time * 31.0)
	var gm: StandardMaterial3D = tip_glow.material_override; gm.albedo_color = Color(col, .42 * tip_a * pulse)
	var cm: StandardMaterial3D = tip_core.material_override; cm.albedo_color = Color(1, 1, 1, .5 * tip_a)
	(tip_glow.mesh as QuadMesh).size = Vector2.ONE * (.75 + .2 * pulse)
	tip_glow.position = pos; tip_core.position = pos + Vector3(0, 0, .01)
	tip_light.position = pos + Vector3(0, 0, .3); tip_light.light_color = col; tip_light.light_energy = 1.4 * tip_a * pulse

# 마법 보호막: 몸 전체를 덮는 아주 투명한 돔(가장자리만 은은히 빛나고, 맞으면 번쩍)
const DOME_SH := """
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;
uniform vec4 col : source_color = vec4(.5, .75, 1.0, 1.0);
uniform float amt = 1.0;
uniform float hit = 0.0;
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(f, 2.6);
	vec2 g = UV * vec2(28.0, 14.0);
	float lines = smoothstep(.94, 1.0, abs(sin(g.x * 3.1416 + TIME * .5))) + smoothstep(.94, 1.0, abs(sin(g.y * 3.1416 - TIME * .8)));
	float a = (.025 + rim * .5 + lines * rim * .25) * amt + hit * (.08 + rim * .45);
	ALBEDO = col.rgb + vec3(hit * .6);
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
var dome: MeshInstance3D
var dome_a := 0.0
var dome_hit := 0.0
var dome_last := 0.0
func _ward(P, G) -> void:
	ward_q.visible = false
	if dome == null:
		var sm := SphereMesh.new(); sm.radius = .78; sm.height = 2.3; sm.radial_segments = 32; sm.rings = 16
		var m := ShaderMaterial.new(); var sh := Shader.new(); sh.code = DOME_SH; m.shader = sh; m.render_priority = 3
		dome = MeshInstance3D.new(); dome.mesh = sm; dome.material_override = m; dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dome)
	var dt: float = get_process_delta_time()
	dome_a = move_toward(dome_a, 1.0 if P.ward > 0 else 0.0, dt * (6.0 if P.ward > 0 else 3.0))
	if P.ward < dome_last - .01: dome_hit = 1.0          # 막이 공격을 받아냄
	dome_last = P.ward; dome_hit = max(0.0, dome_hit - dt * 4.0)
	dome.visible = dome_a > .01
	if not dome.visible: return
	dome.position = player.position + Vector3(0, .95, 0)
	var pul: float = 1.0 + .03 * sin(G.time * 3.0)
	dome.scale = Vector3(pul, 1.0, pul) * (.85 + .15 * dome_a)
	var dm: ShaderMaterial = dome.material_override
	dm.set_shader_parameter("amt", dome_a); dm.set_shader_parameter("hit", dome_hit)
	if P.hardenT > 0:
		(harden_q.mesh as QuadMesh).size = Vector2(1.3, 1.9)
		(harden_q.material_override as StandardMaterial3D).albedo_color = Color(.8, .95, 1, .5)
		harden_q.position = w3(P.x, P.y + 2, .95) + Vector3(0, 0, .06); harden_q.visible = true
	else: harden_q.visible = false

const LOOT := {gold = "loot_coins", pothp = "loot_hp", potmp = "loot_mp", scroll = "loot_scroll", stone = "loot_gem", hp = "", mp = ""}
const GEAR := {staff = "loot_staff", wand = "loot_wand", sceptre = "loot_staff", ring = "loot_ring", amulet = "loot_ring", cloak = "loot_cloak", robe = "loot_cloak", gloves = "loot_cloak", belt = "loot_ring", boots = "loot_cloak"}
static func _lname(d) -> String: return GEAR.get(d.it.base, "loot_cloak") if d.kind == "item" else LOOT.get(d.kind, "")

func _sync_drops(G, P) -> void:
	var live = {}
	var M = Actor.meta()
	var bd = 140.0; G.nearItem = null
	for d in G.drops:
		if d.kind == "item":
			var q = Game.hyp(P.x - d.x, P.y - d.y)
			if q < bd:
				bd = q; G.nearItem = d
	for d in G.drops:
		live[d.id] = true
		if not drops.has(d.id):
			var n = Node3D.new(); add_child(n); drops[d.id] = n
			# 입체 모형(동전 더미·유리 물약·두루마리·수정·장비)
			if d.kind in ["gold", "pothp", "potmp", "scroll", "stone", "item"]:
				var lp: String = "res://art/loot_%s.png" % (("%s_%s" % [d.it.base, d.it.rar]) if d.kind == "item" else String(d.kind))
				if ResourceLoader.exists(lp):      # 가방 그림과 같은 물건을 픽셀로(주인공과 같은 점 크기)
					var ls := Sprite3D.new(); ls.texture = load(lp); ls.pixel_size = World.ART_PS * 2.4 / 6.0; ls.billboard = BaseMaterial3D.BILLBOARD_ENABLED; ls.shaded = false
					ls.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS; ls.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; ls.offset = Vector2(0, ls.texture.get_height() / 2.0); ls.name = "spr"; n.add_child(ls)
				else:
					var lo := Props3D.loot(d.kind, d.get("it")); lo.name = "spr"; lo.scale = Vector3.ONE * (1.75 if d.kind == "item" else 1.5); n.add_child(lo)
				Props3D.shadow(n, .5, .32, .45)
			if d.kind == "item" and d.it.rar in ["normal", "magic"]:
				_glow(n, Color(Color(D.RAR[d.it.rar].color), .3), 30 * S * 1.4, Vector3(0, .12, 0))
			elif d.kind == "item":
				var col = Color(D.RAR[d.it.rar].color)
				var beam = MeshInstance3D.new(); var bq = QuadMesh.new(); bq.size = Vector2((14.0 if d.it.rar in ["unique", "set"] else 10.0) * S, 90 * UP); beam.mesh = bq
				var g = Gradient.new(); g.set_color(0, Color(col, .4)); g.set_color(1, Color(col, 0))
				var gt = GradientTexture2D.new(); gt.gradient = g; gt.fill_from = Vector2(0, 1); gt.fill_to = Vector2(0, 0); gt.width = 8; gt.height = 64
				var bm = StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; bm.albedo_texture = gt; beam.material_override = bm; beam.position = Vector3(0, 45 * UP, 0); n.add_child(beam)
				_glow(n, Color(col, .5), 44 * S * 1.4, Vector3(0, .15, 0))
			elif d.kind == "stone":
				_glow(n, Color(.6, .85, 1, .7), 30 * S * 1.4, Vector3(0, .2, 0))
			elif d.kind == "hp" or d.kind == "mp":
				var col = Color("#ff4a5a") if d.kind == "hp" else Color("#5a8cff")
				_glow(n, Color(col, .7), 32 * S * 1.4, Vector3(0, .3, 0))
				var orb = MeshInstance3D.new(); var sp = SphereMesh.new(); sp.radius = 5 * S; sp.height = 10 * S; orb.mesh = sp
				var om = StandardMaterial3D.new(); om.albedo_color = col; om.emission_enabled = true; om.emission = col; om.emission_energy_multiplier = .8; orb.material_override = om
				orb.position = Vector3(0, .3, 0); orb.name = "spr"; n.add_child(orb)
		var n: Node3D = drops[d.id]
		n.visible = game.mg.is_seen(d.x, d.y)
		var b = sin(G.time * 5 + d.x) * 2
		n.position = w3(d.x, d.y)
		var sp = n.get_node_or_null("spr")
		if sp:
			sp.position.y = _drop_base(d, M) + (d.get("h", 0.0)) * UP + (0.0 if d.kind == "gold" else b * .4 * UP)
			if d.kind != "gold" and not (sp is MeshInstance3D or sp is Sprite3D): sp.rotation.y = G.time * 1.4 + d.x * .01
	for k in drops.keys():
		if not live.has(k):
			drops[k].queue_free(); drops.erase(k)

func _drop_base(d, M) -> float:
	if d.kind == "hp" or d.kind == "mp": return .3
	if d.kind in ["gold", "pothp", "potmp", "scroll", "stone", "item"]: return .03
	var ln: String = _lname(d)
	if not M.has(ln): return .3
	var m: Dictionary = M[ln]
	var tw: float = 14.0 if d.kind == "gold" else (((12.0 if d.it.base == "ring" else 22.0)) if d.kind == "item" else 14.0)
	var k: float = tw / max(m.cw, m.ch)
	return (m.ch * .8 - m.ch / 2.0) * k * UP + 2 * UP

# ---------------- 효과 ----------------
func _put(mm: MultiMesh, i: int, x: float, y: float, r: float, c: Color, h := .06) -> void:
	var t = Transform3D(Basis().scaled(Vector3(r * 2 * S, 1, r * 2 * S)), w3(x, y, h))
	mm.set_instance_transform(i, t); mm.set_instance_color(i, c)

func _sync_fx(G, P) -> void:
	var glow: Array = []; var dot: Array = []; var mix: Array = []
	# 먼지·연기·잔해(일반 섞기)
	for f in G.fx:
		var a: float = f.life / f.max
		if f.has("dust") or f.has("smoke"):
			var c = Color(f.color); c.a = a * (.38 if f.has("smoke") else .6)
			mix.append([f.x, f.y, f.size * ((2.2 - a * 1.2) if f.has("smoke") else 1.0), c])
		elif f.has("rel"):
			# 냉기 고깔 안의 입자(내 몸 기준): 서리 안개는 크게 흐리게, 얼음 알갱이는 작게 반짝
			var hh: float = shot_h * .78 + f.hv * (f.d / 160.0)
			if f.mist:
				var c = Color(f.color); c.a = a * .22; glow.append([f.x, f.y, f.size * (3.6 - a * 2.0), c, hh])
			else:
				var c = Color(1, 1, 1, a * .95 * (.6 + .4 * sin(f.d * .4))); dot.append([f.x, f.y, f.size, c, hh])
		elif f.has("flame"):
			# 불꽃: 흰노랑 → 주황 → 검붉게 식으며 부풀어 오른다
			var c: Color
			if a > .65: c = Color("#fff1c4").lerp(Color("#ffb347"), (1 - a) / .35)
			elif a > .3: c = Color("#ffb347").lerp(Color("#ff5a1f"), (.65 - a) / .35)
			else: c = Color("#ff5a1f").lerp(Color("#7a1a10"), (.3 - a) / .3)
			c.a = min(1.0, a * 1.6) * (.75 if f.has("big") else .62)
			glow.append([f.x, f.y, f.size * (1.9 - a * .9), c, f.get("h", .06) + (1 - a) * .25])
		elif f.has("flash"):
			var c = Color(f.color); c.a = a; glow.append([f.x, f.y, f.size * (1.6 - a * .6), c, f.get("h", .06)])
			glow.append([f.x, f.y, f.size * .45, Color(1, 1, 1, a), f.get("h", .06)])
		elif f.has("cone"):
			var c = Color(f.color); c.a = a * .42; glow.append([f.x, f.y, f.size * (4.5 - a * 2.5), c, .55])
		elif f.size > 2.6:
			var c = Color(f.color); c.a = a * .8; glow.append([f.x, f.y, f.size * 2.6, c, f.get("h", .06)])
		else:
			var c = Color(f.color); c.a = a * .9; dot.append([f.x, f.y, f.size, c, f.get("h", .06)])
	for d in G.debris:
		if not game.mg.is_seen(d.x, d.y): continue
		var c = Color(d.color); c.a = min(1.0, d.life)
		var r: float = 2.5 if d.shape == "bone" else (4.0 if d.shape == "skull" else d.s)
		mix.append([d.x, d.y - d.h, r, c])
	# 구역의 빛
	for z in G.zones:
		var a: float = min(1.0, z.life / max(z.max, .001) * 3)
		if z.kind == "ember":
			var fl = .8 + .2 * sin(G.time * 14 + z.x)
			glow.append([z.x, z.y - 3, 20 * fl, Color(Color("#ff7a2a"), .7 * a)]); dot.append([z.x, z.y - 2, 2.4 * fl, Color(1, .86, .55, .8 * a)])
		elif z.kind == "acid": glow.append([z.x, z.y - 34, z.r * .9, Color(Color("#5a7a4a"), .35 * a)])
		elif z.kind == "stasis": glow.append([z.x, z.y, z.r * .9, Color(Color("#9a70ff"), .18 * a)])
		elif z.kind == "scorch":
			var k: float = z.life / z.max
			mix.append([z.x, z.y, z.r * 1.3, Color(.05, .03, .02, .4 * min(1.0, k * 2)), .03])
			glow.append([z.x, z.y, z.r * .8, Color(1, .4, .1, .3 * k * k), .04])
	# 탄 빛
	for s in G.shots:
		if s.els.has("fire"):
			# 불덩이 본체: 넓은 주황 불빛 + 단단한 노란 몸통 + 하얀 심
			var fl: float = .9 + .1 * sin(G.time * 40 + s.x)
			glow.append([s.x, s.y, s.r * 5.2 * fl, Color(1, .45, .12, .55), shot_h])
			glow.append([s.x, s.y, s.r * 3.3 * fl, Color(1, .75, .3, .95), shot_h])
			dot.append([s.x, s.y, s.r * 1.25, Color(1, .97, .85, 1), shot_h + .01])
		else: glow.append([s.x, s.y, s.r * 4, Color(Color(s.color), .5), shot_h])
	# 번개가 닿은 곳: 은은한 빛 번짐
	for b in G.bolts:
		if not b.has("elec"): continue
		var e: Vector2 = b.pts[-1]
		glow.append([e.x, e.y, randf_range(9, 13), Color(Color(b.color), .28), shot_h]); dot.append([e.x, e.y, 2.2, Color(1, 1, 1, .7), shot_h])
	for s in G.eshots:
		if s.kind == "arrow": continue
		var col = Color({ice = "#9fd0ff", poison = "#8fd14f", fire = "#ff6a2a", skull = "#b77bff", spit = "#d98a9a"}.get(s.kind, "#ffffff"))
		glow.append([s.x, s.y, s.r * 1.8, Color(col, .3), .9])
	for pair in [[mm_add_glow, glow], [mm_add_dot, dot], [mm_mix_dot, mix]]:
		var mm: MultiMesh = pair[0].multimesh; var L: Array = pair[1]
		if mm.instance_count < L.size(): mm.instance_count = max(64, L.size() + 64)
		mm.visible_instance_count = L.size()
		for i in L.size(): _put(mm, i, L[i][0], L[i][1], L[i][2], L[i][3], L[i][4] if L[i].size() > 4 else .06)
	_sync_sprite_fx(G)
	_sync_lines(G, P)
	# 탄에 빛 몇 개
	var li = 0
	for l in G.lights:
		if li >= shot_lights.size(): break
		var L: OmniLight3D = shot_lights[li]; var k: float = l.life / l.max
		L.visible = true; L.light_color = Color(l.color); L.light_energy = l.en * k * k; L.omni_range = 6.0; L.position = w3(l.x, l.y, 1.2); li += 1
	for s in G.shots:
		if li >= shot_lights.size(): break
		var L: OmniLight3D = shot_lights[li]; L.visible = true; L.light_color = Color(s.color); L.light_energy = 1.8 if s.els.has("fire") else 1.2; L.omni_range = 4.0; L.position = w3(s.x, s.y, shot_h); li += 1
	while li < shot_lights.size():
		shot_lights[li].visible = false; li += 1

# 옛 효과 이름 → 새 손그림 효과(프레임 시트)
const AFX := {fx_spark_blue = "fx_frost_hit", fx_spark_orange = "fx_arcane_hit", fx_freeze = "fx_flash_freeze", fx_blast = "fx_fire_explosion", fx_heal = "fx_heal", fx_spark_red = "fx_hit_flash"}
# 탄: [그림, 그림 칸 크기 / 탄 반지름]
const ASHOT := {arcane = ["fx_arcane_bolt", 8.5], fire = ["fx_fireball", 8.4], frost = ["fx_fusion_frosthoming", 7.0], af = ["fx_fusion_firehoming", 9.0],
	asx = ["fx_fusion_ballbolt", 8.0], afr = ["fx_fusion_frosthoming", 7.5]}
const AESHOT := {ice = ["fx_e_iceorb", 4.8], poison = ["fx_e_poisonorb", 4.8], skull = ["fx_e_skull", 4.6], fire = ["fx_e_fireball", 7.7], spit = ["fx_e_spit", 4.8]}

func _shot_art(s: Dictionary) -> Array:
	var e = s.els
	if e.has("arcane") and e.has("fire"): return ASHOT.af
	if e.has("arcane") and e.has("storm"): return ASHOT.asx
	if e.has("arcane") and e.has("frost"): return ASHOT.afr
	if e.has("fire"): return ASHOT.fire
	if e.has("frost"): return ASHOT.frost
	if e.has("storm"): return []
	return ASHOT.arcane

func _sync_sprite_fx(G) -> void:
	var M = Actor.meta()
	var AR: Dictionary = Actor.art()
	var lists = {}
	var addf = func(name: String, x: float, y: float, w: float, h: float, rot: float, fr: float, frames: float, alpha: float, ox: float, oy: float):
		if not lists.has(name): lists[name] = []
		lists[name].append([x, y, w, h, rot, fr, frames, alpha, ox, oy])
	# 새 손그림: 칸 크기를 world px 로(정사각이 아니면 비율 유지)
	var adda = func(id: String, x: float, y: float, size: float, rot: float, fr: float, alpha: float, h: float):
		var A: Dictionary = AR[id]; var n: int = int(A.n)
		var cw: float = float(A.w) / n; var ch: float = float(A.h); var k: float = size / max(cw, ch)
		addf.call("@" + id, x, y, cw * k, ch * k, rot, fr, n, alpha, 0.0, 0.0)
		lists["@" + id][-1].append(h)
	for a in G.anims:
		if AR.has(AFX.get(a.name, a.name)):
			var id: String = AFX.get(a.name, a.name); var n: int = int(AR[id].n)
			var al: float = max(0.0, 1 - (a.t - a.life * .7) / (a.life * .3)) if a.t > a.life * .7 else 1.0
			adda.call(id, a.x, a.y, a.size * 1.5, 0.0, min(n - 1, int(a.t / a.life * n)), al, a.get("h", .08))
			continue
		if not M.has(a.name): continue
		var m: Dictionary = M[a.name]; var A: Dictionary = m.anims.idle
		var fr: int = min(A.frames - 1, int(a.t / a.life * A.frames)); var k: float = a.size / max(m.cw, m.ch)
		var al: float = max(0.0, 1 - (a.t - a.life * .7) / (a.life * .3)) if a.t > a.life * .7 else 1.0
		addf.call(a.name, a.x, a.y, m.cw * k, m.ch * k, a.rot, fr, A.frames, al, (m.cw / 2.0 - m.anchor[0]) * k, (m.ch / 2.0 - m.anchor[1]) * k)
		if a.has("h"): lists[a.name][-1].append(a.h)
	# 픽셀 효과: 바닥 지대(불씨·산성비·정지·그을림·경고·독웅덩이), 번개 줄기, 냉기 숨결, 보호막
	var ZFX := {ember = "fx_z_ember", acid = "fx_z_acid", stasis = "fx_z_stasis", scorch = "fx_z_scorch", warn = "fx_z_warn", pool = "fx_z_pool"}
	for z in G.zones:
		var zid: String = ZFX.get(z.kind, "")
		if zid != "" and AR.has(zid):
			var zn: int = int(AR[zid].n)
			var zf: int = min(zn - 1, int((1.0 - z.life / max(.01, z.max)) * zn)) if z.kind == "scorch" else int(G.time * 10 + z.x) % zn
			adda.call(zid, z.x, z.y, z.r * 2.6, 0.0, zf, clampf(z.life * 2.0, 0.0, 1.0) * (.85 if z.kind != "warn" else .7), .04)
	if AR.has("fx_lightning_beam"):
		# 픽셀랩 번개 줄기: 시작점~끝점을 정사각 조각으로 나눠 이어 붙인다(그림을 늘리지 않게). 조각마다 다른 장 → 지지직
		var bn: int = int(AR.fx_lightning_beam.n)
		for b in G.bolts:
			if b.has("beam"): continue
			var p0: Vector2 = b.pts[0]; var p1: Vector2 = b.pts[-1]
			if b.get("from_p", 0): p0 = Vector2(game.P.x, game.P.y - 6)
			var ln: float = p0.distance_to(p1)
			if ln < 6: continue
			var pc: int = maxi(1, int(round(ln / 60.0))); var w: float = ln / pc
			var ang: float = atan2(p1.y - p0.y, p1.x - p0.x)
			for i in pc:
				var mid: Vector2 = p0.lerp(p1, (i + .5) / pc)
				addf.call("@fx_lightning_beam", mid.x, mid.y, w * 1.06, w, ang, (int(G.time * 24) + i * 3 + int(b.pts.size())) % bn, bn, 1.0, 0.0, 0.0)
				lists["@fx_lightning_beam"][-1].append(shot_h)
	if G.get("cone") != null and AR.has("fx_frost_breath") and G.time - float(G.cone.t) < .12:
		var cn: Dictionary = G.cone; var fn: int = int(AR.fx_frost_breath.n)
		var cl: float = float(cn.len)
		adda.call("fx_frost_breath", game.P.x + cos(cn.ang) * cl * .5, game.P.y + sin(cn.ang) * cl * .5, cl * 1.1, cn.ang, int(G.time * 12) % fn, .9, shot_h)
	if game.P.get("ward", 0.0) > 0 and AR.has("fx_shield"):
		adda.call("fx_shield", game.P.x, game.P.y, 64.0, 0.0, int(G.time * 10) % int(AR.fx_shield.n), .3, .55)
	for z in G.zones:
		if z.kind == "stasis" and AR.has("fx_z_stasis"): continue
		if z.kind == "stasis" and M.has("fx_runes"):
			var m: Dictionary = M.fx_runes; var A: Dictionary = m.anims.idle
			var fr = int(G.time * 1000 / A.dur * A.frames) % int(A.frames); var k: float = z.r * 2.1 / m.ch
			addf.call("fx_runes", z.x, z.y + z.r * .4, m.cw * k, m.ch * k, 0, fr, A.frames, min(1.0, z.life) * .8, (m.cw / 2.0 - m.anchor[0]) * k, (m.ch / 2.0 - m.anchor[1]) * k)
	for s in G.shots:
		var sa: Array = _shot_art(s)
		if sa.size() and AR.has(sa[0]):
			adda.call(sa[0], s.x, s.y, s.r * sa[1], atan2(s.vy, s.vx), int(G.time * 12 + s.x) % int(AR[sa[0]].n), 1.0, shot_h)
			continue
		if s.els.has("fire"): continue
		var sn = "fx_fireball" if s.els.has("fire") else ("fx_icicle" if s.els.has("frost") else ("fx_spark_blue" if s.els.has("storm") else "fx_plasma"))
		if not M.has(sn): continue
		var m: Dictionary = M[sn]; var A: Dictionary = m.anims.idle
		var fr = int(G.time * 12 + s.x) % int(A.frames)
		var k: float = (s.r * 5 if (sn == "fx_plasma" or sn == "fx_spark_blue") else s.r * 9) / max(m.cw, m.ch)
		var rot_ = (sn == "fx_fireball" or sn == "fx_icicle")
		var ang: float = atan2(s.vy, s.vx) + PI if rot_ else 0.0
		addf.call(sn, s.x, s.y, m.cw * k, m.ch * k, ang, fr, A.frames, 1.0, m.cw * k * (.25 if rot_ else 0.0), 0.0)
		lists[sn][-1].append(shot_h)
	for s in G.eshots:
		if AESHOT.has(s.kind) and AR.has(AESHOT[s.kind][0]):
			var ea: Array = AESHOT[s.kind]
			adda.call(ea[0], s.x, s.y, s.r * ea[1], atan2(s.vy, s.vx), int(G.time * 12 + s.x) % int(AR[ea[0]].n), 1.0, .9)
			continue
		var sn: String = {ice = "fx_spark_blue", poison = "fx_spark_green", skull = "fx_spark_red", fire = "fx_fireball", spit = "fx_spark_green"}.get(s.kind, "")
		if sn == "" or not M.has(sn): continue
		var m: Dictionary = M[sn]; var A: Dictionary = m.anims.idle
		var fr = int(G.time * 12 + s.x) % int(A.frames)
		var k: float = (s.r * 8 if sn == "fx_fireball" else s.r * 4.5) / max(m.cw, m.ch)
		var ang: float = atan2(s.vy, s.vx) + PI if sn == "fx_fireball" else 0.0
		addf.call(sn, s.x, s.y, m.cw * k, m.ch * k, ang, fr, A.frames, 1.0, m.cw * k * (.25 if sn == "fx_fireball" else 0.0), 0.0)
		lists[sn][-1].append(.9)
	for name in batches.keys():
		if not lists.has(name): batches[name].multimesh.visible_instance_count = 0
	for name in lists.keys():
		var mm: MultiMesh = _batch(name).multimesh; var L: Array = lists[name]
		if mm.instance_count < L.size(): mm.instance_count = L.size() + 16
		mm.visible_instance_count = L.size()
		for i in L.size():
			var e: Array = L[i]
			var b = Basis(Vector3.UP, -e[4]) * Basis.from_scale(Vector3(e[2] * S, 1, e[3] * S))
			var off = Vector2(e[8], e[9]).rotated(e[4])
			mm.set_instance_transform(i, Transform3D(b, w3(e[0] + off.x, e[1] + off.y, e[10] if e.size() > 10 else .08)))
			mm.set_instance_custom_data(i, Color(e[5], e[6], e[7], 0))

# 선(번개·고리·구역·화살)
func _zigzag(a: Vector3, b: Vector3, amp_px: float, n := 0) -> Array:
	var L := a.distance_to(b)
	if n <= 0: n = max(3, int(L * 32 / 16))
	var side := Vector3(-(b - a).z, 0, (b - a).x).normalized()
	var out: Array = [a]
	for i in range(1, n):
		var t := float(i) / n
		out.append(a.lerp(b, t) + side * randf_range(-amp_px, amp_px) * S + Vector3(0, randf_range(-amp_px, amp_px) * S * .5, 0))
	out.append(b)
	return out

# 3D 점들을 따라 카메라를 향한 띠(폭은 웹 px)
func _line3(im: ImmediateMesh, pts: Array, w: float, c: Color) -> void:
	if pts.size() < 2: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var p: Vector3 = pts[i]
		var dv: Vector3 = pts[min(i + 1, pts.size() - 1)] - pts[max(i - 1, 0)]
		var nrm := dv.cross(cam_fwd)
		if nrm.length() < .0001: nrm = Vector3(-dv.z, 0, dv.x)
		if nrm.length() < .0001: nrm = Vector3(0, 1, 0)
		nrm = nrm.normalized() * w * .5 * S
		im.surface_set_color(c); im.surface_add_vertex(p + nrm)
		im.surface_set_color(c); im.surface_add_vertex(p - nrm)
	im.surface_end()

func _line(im: ImmediateMesh, pts: Array, w: float, c: Color, h := .07) -> void:
	if pts.size() < 2: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var p: Vector2 = pts[i]
		var dv: Vector2 = (pts[min(i + 1, pts.size() - 1)] - pts[max(i - 1, 0)])
		var nrm = Vector2(-dv.y, dv.x).normalized() * w * .5
		im.surface_set_color(c); im.surface_add_vertex(w3(p.x + nrm.x, p.y + nrm.y, h))
		im.surface_set_color(c); im.surface_add_vertex(w3(p.x - nrm.x, p.y - nrm.y, h))
	im.surface_end()

func _circle_pts(x: float, y: float, r: float, a0 := 0.0, a1 := TAU, n := 40) -> Array:
	var out: Array = []
	for i in n + 1:
		var a: float = a0 + (a1 - a0) * i / n
		out.append(Vector2(x + cos(a) * r, y + sin(a) * r))
	return out

# 보스 예고 장판: 빨간 테두리 + 터질 때까지 차오르는 안쪽(안전지대는 초록)
const TELE_C := Color(.95, .3, .24)
func _fill(im: ImmediateMesh, pts: Array, c: Color, h := .05) -> void:
	if pts.size() < 3: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, pts.size() - 1):
		for q in [pts[0], pts[i], pts[i + 1]]:
			im.surface_set_color(c); im.surface_add_vertex(w3(q.x, q.y, h))
	im.surface_end()

func _annulus(im: ImmediateMesh, x: float, y: float, r0: float, r1: float, c: Color, h := .05) -> void:
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		var a: float = TAU * i / 48
		im.surface_set_color(c); im.surface_add_vertex(w3(x + cos(a) * r1, y + sin(a) * r1, h))
		im.surface_set_color(c); im.surface_add_vertex(w3(x + cos(a) * r0, y + sin(a) * r0, h))
	im.surface_end()

func _tele_draw(z: Dictionary) -> void:
	var t: float = clampf(1 - z.life / max(z.max, .001), 0, 1)
	var wo: bool = z.get("warn_only", false)
	var c := TELE_C; var edge := Color(c, .9); var fill := Color(c, .16 + .14 * t)
	match z.shape:
		"circle":
			_line(lines_mix, _circle_pts(z.x, z.y, z.r), 2.5, edge); _disc(lines_mix, z.x, z.y, z.r * t, fill)
			_disc(lines_mix, z.x, z.y, z.r, Color(c, .07))
		"donut":
			_line(lines_mix, _circle_pts(z.x, z.y, z.r0), 2.5, edge); _line(lines_mix, _circle_pts(z.x, z.y, z.r), 2.5, edge)
			_annulus(lines_mix, z.x, z.y, z.r0, z.r, Color(c, .07)); _annulus(lines_mix, z.x, z.y, z.r0, z.r0 + (z.r - z.r0) * t, fill)
		"line":
			var dv := Vector2(cos(z.ang), sin(z.ang)); var nv: Vector2 = Vector2(-dv.y, dv.x) * z.w
			var o := Vector2(z.x, z.y); var L: float = z.len
			var box: Array = [o + nv, o + dv * L + nv, o + dv * L - nv, o - nv, o + nv]
			_line(lines_mix, box, 2.0, edge)
			_fill(lines_mix, [o + nv, o + dv * L + nv, o + dv * L - nv, o - nv], Color(c, .06 if not wo else .1))
			_fill(lines_mix, [o + nv, o + dv * L * t + nv, o + dv * L * t - nv, o - nv], fill)
		"fan":
			var arc: Array = [Vector2(z.x, z.y)] + _circle_pts(z.x, z.y, z.len, z.ang - z.half, z.ang + z.half, 20)
			_line(lines_mix, arc + [Vector2(z.x, z.y)], 2.5, edge); _fill(lines_mix, arc, Color(c, .07))
			_fill(lines_mix, [Vector2(z.x, z.y)] + _circle_pts(z.x, z.y, z.len * t, z.ang - z.half, z.ang + z.half, 20), fill)
		"safe":
			var pul: float = .5 + .5 * sin(G_time() * 8)
			_disc(lines_mix, P_pos().x, P_pos().y, 900, Color(c, .06 + .1 * t), .04)
			for q in z.spots:
				_disc(lines_mix, q.x, q.y, z.sr, Color(.3, 1, .45, .25 + .15 * pul), .06)
				_line(lines_mix, _circle_pts(q.x, q.y, z.sr), 3.5, Color(.45, 1, .55, .95), .07)
				_line(lines_mix, _circle_pts(q.x, q.y, z.sr * (1 - t) + 6), 2.0, Color(.8, 1, .85, .7), .07)

func G_time() -> float: return game.G.time
func P_pos() -> Vector2: return Vector2(game.P.x, game.P.y)

func _disc(im: ImmediateMesh, x: float, y: float, r: float, c: Color, h := .05) -> void:
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var n = 40
	for i in n:
		var a0 = TAU * i / n; var a1 = TAU * (i + 1) / n
		for p in [Vector2(x, y), Vector2(x + cos(a0) * r, y + sin(a0) * r), Vector2(x + cos(a1) * r, y + sin(a1) * r)]:
			im.surface_set_color(c); im.surface_add_vertex(w3(p.x, p.y, h))
	im.surface_end()

static var BEAM_ART: bool = false
func _sync_lines(G, P) -> void:
	BEAM_ART = Actor.art().has("fx_lightning_beam")
	lines_add.clear_surfaces(); lines_mix.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam: cam_fwd = -cam.global_transform.basis.z
	_sync_cone(G, P)
	for b in G.bolts:
		var c = Color(b.color)
		var p3: Array = []
		for p in b.pts: p3.append(w3(p.x, p.y, shot_h))
		if b.get("from_p", 0) or b.has("beam"): p3[0] = tip3
		if b.has("beam"):
			_line3(lines_add, p3, 24, Color(c, .25)); _line3(lines_add, p3, 11, Color(c, .6)); _line3(lines_add, p3, 4, Color(1, 1, 1, .9))
		elif BEAM_ART:
			_line3(lines_add, [p3[0], p3[-1]], 14, Color(c, .08))      # 픽셀 번개 그림 밑에 은은한 번짐만
		elif b.has("elec"):
			# 전기: 매 프레임 새로 꺾이는 두 가닥 + 잔가지 + 넓은 푸른 번짐
			var a3: Vector3 = p3[0]; var b3: Vector3 = p3[-1]
			var fl: float = randf_range(.65, 1.0)          # 매 프레임 밝기가 미세하게 떨림
			var main := _zigzag(a3, b3, 7.0)
			_line3(lines_add, main, 11, Color(c, .07 * fl)); _line3(lines_add, main, 3.2, Color(c, .3 * fl)); _line3(lines_add, main, 1.1, Color(.92, .98, 1, .72 * fl))
			_line3(lines_add, _zigzag(a3, b3, 4.5), .9, Color(c.lightened(.35), .38 * fl))
			if randf() < .6: _line3(lines_add, _zigzag(a3, b3, 10.0), .7, Color(c.lightened(.2), .22 * fl))
			for f in 2:
				var k: int = randi_range(1, main.size() - 2)
				var dir: Vector3 = (b3 - a3).normalized().rotated(Vector3.UP, randf_range(-1.1, 1.1)) * randf_range(.4, 1.0)
				_line3(lines_add, _zigzag(main[k], main[k] + dir, 3.0, 4), .8, Color(c.lightened(.4), .4 * fl))
		else:
			_line3(lines_add, p3, 9, Color(c, .3)); _line3(lines_add, p3, 3, Color(c, .85)); _line3(lines_add, p3, 1.4, Color(1, 1, 1, 1))
	for r in G.rings:
		var t: float = 1 - r.life / r.max; var rr: float = r.r0 + (r.r1 - r.r0) * t; var c = Color(r.color)
		var pts = _circle_pts(r.x, r.y, rr)
		_line(lines_add, pts, 4 * (1 - t) + 1, Color(c, (1 - t) * .9)); _line(lines_add, pts, 10 * (1 - t) + 2, Color(c, (1 - t) * .25))
	for z in G.zones:
		var a: float = min(1.0, z.life / max(z.max, .001) * 3)
		if z.kind == "stasis":
			_disc(lines_mix, z.x, z.y, z.r, Color(.63, .47, 1, .1 * a))
			_line(lines_mix, _circle_pts(z.x, z.y, z.r), 2.5, Color(.78, .67, 1, .6 * a))
			for k in 10:
				var a0: float = G.time * .6 + k * TAU / 10
				_line(lines_mix, _circle_pts(z.x, z.y, z.r * .8, a0, a0 + TAU / 10 * .55, 6), 2.5, Color(.78, .67, 1, .6 * a))
		elif z.kind == "acid": _disc(lines_mix, z.x, z.y, z.r, Color(.47, .75, .24, .18 * a))
		elif z.kind == "scorch":
			var k: float = z.life / z.max
			pass   # 그을음은 _sync_fx 에서 부드러운 점으로
		elif z.kind == "warn":
			var t: float = 1 - z.life / z.max
			_line(lines_mix, _circle_pts(z.x, z.y, z.r), 2.5, Color(.9, .35, .27, .85)); _disc(lines_mix, z.x, z.y, z.r * t, Color(.9, .35, .27, .22))
		elif z.kind == "tele" and z.get("pre", 0.0) <= 0: _tele_draw(z)
		elif z.kind == "pool":
			var pc := Color(z.col); var pa: float = min(1.0, z.life / max(z.max, .001) * 3)
			_disc(lines_mix, z.x, z.y, z.r, Color(pc, .22 * pa)); _line(lines_mix, _circle_pts(z.x, z.y, z.r), 2.0, Color(pc, .5 * pa))
	for s in G.eshots:
		if s.kind == "arrow":
			var a = atan2(s.vy, s.vx)
			_line(lines_mix, [Vector2(s.x - cos(a) * 10, s.y - sin(a) * 10), Vector2(s.x, s.y)], 2, Color("#e8dcc0"), .9)
		elif s.kind == "spike":
			var a = atan2(s.vy, s.vx)
			_line(lines_mix, [Vector2(s.x - cos(a) * 16, s.y - sin(a) * 16), Vector2(s.x + cos(a) * 4, s.y + sin(a) * 4)], 4.5, Color("#d8cbb0"), .6)
			_line(lines_add, [Vector2(s.x - cos(a) * 8, s.y - sin(a) * 8), Vector2(s.x + cos(a) * 4, s.y + sin(a) * 4)], 2.0, Color(1, .85, .6, .6), .62)
	# 계단·문 앞의 회색 반원: 여기 들어서면 빨려 들어간다
	for st in [game.mg.stairs, game.mg.door, game.mg.down]:
		if st == null or G.floor == 0 or not st.get("alcove", false) or not game.mg.is_seen(st.x, st.y + 8): continue
		var pul: float = .5 + .5 * sin(G.time * 2.4)
		var pts: Array = [Vector2(st.x, st.y)]
		for k in 25: pts.append(Vector2(st.x + cos(PI * k / 24) * 44, st.y + sin(PI * k / 24) * 44))
		lines_mix.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(1, pts.size() - 1):
			for q in [pts[0], pts[k], pts[k + 1]]:
				lines_mix.surface_set_color(Color(.75, .75, .8, .16 + .06 * pul)); lines_mix.surface_add_vertex(w3(q.x, q.y, .04))
		lines_mix.surface_end()
		_line(lines_mix, pts.slice(1), 2.0, Color(.85, .85, .9, .35 + .15 * pul), .05)
	# 계단 금빛 고리
	if game.mg.stairs != null and G.floor > 0 and not game.mg.stairs.get("alcove", false) and not game.mg.stairs.has("ent") and not game.mg.stairs.get("road", false) and game.mg.is_seen(game.mg.stairs.x, game.mg.stairs.y):
		var st = game.mg.stairs; var t: float = G.time
		_line(lines_add, _circle_pts(st.x, st.y + 4, 40, t * .8, t * .8 + TAU * .8), 2, Color(.89, .69, .29, .45 + .25 * sin(t * 3)))

# ---------------- 냉기 고깔 ----------------
# 스태프 끝에서 앞으로 퍼지는 반투명 고깔. 내 몸에 붙어 같이 움직이고, 안쪽에 흐르는 서리 무늬.
const CONE_SH := """
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(.8, .95, 1., 1.);
uniform float amt = 1.0;
uniform float speed = 2.4;
uniform sampler2D noise : repeat_enable, filter_linear;
void fragment() {
	float u = UV.x; float v = UV.y;
	float n1 = texture(noise, vec2(u * .9 - TIME * speed, v * 1.5)).r;
	float n2 = texture(noise, vec2(u * 1.9 - TIME * speed * 1.4, v * 2.2 + .37)).r;
	float n = n1 * .6 + n2 * .4;
	float m = smoothstep(.3, .85, n);                       // 몽글몽글한 안개 덩어리
	// 윤곽이 칼같이 보이지 않게: 고깔 옆면(시선과 비스듬한 곳)은 흐리게
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float soft = smoothstep(.05, .75, face);
	float a = smoothstep(0.0, .16, u) * (1.0 - smoothstep(.4, 1.0, u)) * (.05 + .85 * m) * soft;
	vec3 c = mix(vec3(.95, .99, 1.0), col.rgb * vec3(.85, .95, 1.0), smoothstep(.0, .4, u));
	ALBEDO = c; ALPHA = clamp(a * amt * col.a, 0.0, 1.0);
}
"""
static var _noise_tex: Texture2D
func _cone_mesh(half: float, squash: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 10; var nv := 24; var tn := tan(half)
	var P := func(u: float, v: float) -> Vector3:
		var r: float = tn * u * (1.0 + .25 * u)          # 끝으로 갈수록 살짝 더 벌어짐
		return Vector3(u, sin(TAU * v) * r * squash, cos(TAU * v) * r)
	for i in nu:
		for j in nv:
			var u0 := float(i) / nu; var u1 := float(i + 1) / nu; var v0 := float(j) / nv; var v1 := float(j + 1) / nv
			for q in [[u0, v0], [u1, v0], [u1, v1], [u0, v0], [u1, v1], [u0, v1]]:
				# 바깥을 향한 면 방향(타원 고깔)
				st.set_normal(Vector3(-tn * .6, sin(TAU * q[1]) / squash, cos(TAU * q[1])).normalized())
				st.set_uv(Vector2(q[0], q[1])); st.add_vertex(P.call(q[0], q[1]))
	return st.commit()

func _make_cone(alpha: float) -> MeshInstance3D:
	if _noise_tex == null:
		var fn := FastNoiseLite.new(); fn.frequency = .035; fn.fractal_octaves = 3
		_noise_tex = ImageTexture.create_from_image(fn.get_seamless_image(128, 128))   # 바로 만들어지게(비동기 X)
	var m := ShaderMaterial.new(); var sh := Shader.new(); sh.code = CONE_SH; m.shader = sh
	m.set_shader_parameter("noise", _noise_tex); m.set_shader_parameter("amt", alpha); m.render_priority = 2
	var mi := MeshInstance3D.new(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false; add_child(mi); return mi

func _sync_cone(G, P) -> void:
	if cone_node == null:
		cone_node = _make_cone(.3); cone_inner = _make_cone(.34)
		(cone_inner.material_override as ShaderMaterial).set_shader_parameter("speed", 3.4)
	var c = G.get("cone")
	var on: bool = c != null and G.time - c.t < .08 and G.state == "play"
	cone_a = move_toward(cone_a, 1.0 if on else 0.0, get_process_delta_time() * (12.0 if on else 6.0))
	cone_node.visible = cone_a > .01 and c != null; cone_inner.visible = cone_node.visible
	if not cone_node.visible: return
	if absf(c.half - cone_half) > .01:
		cone_half = c.half
		cone_node.mesh = _cone_mesh(c.half, .42); cone_inner.mesh = _cone_mesh(c.half * .5, .5)
	var L: float = c.len * S
	var b := Basis(Vector3.UP, -c.ang)
	var apex := Vector3(player.position.x, tip3.y - .08, player.position.z) + b * Vector3(.3, 0, 0)
	cone_node.transform = Transform3D(b.scaled(Vector3(L, L, L)), apex)
	cone_inner.transform = Transform3D(b.scaled(Vector3(L * .85, L * .85, L * .85)), apex)
	for n in [cone_node, cone_inner]:
		var m: ShaderMaterial = n.material_override
		m.set_shader_parameter("col", Color(Color(c.color), cone_a))


# 열린 상자는 그림 키가 달라서 바닥 위치를 다시 맞춤
func _chest_foot(n: Node3D) -> void:
	var am: Dictionary = Actor.art()[String(n.get_meta("cb")) + "_open"]; var sp: Sprite3D = n.get_meta("spr")
	sp.position.y = (float(am.b[0][3]) - am.h / 2.0) * sp.pixel_size
