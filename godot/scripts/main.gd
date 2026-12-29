# 견습마법사의 탑 — 고도판 진입점: 카메라·입력·컨트롤러·화면 전환을 묶는다
extends Node3D

const CAM_ELEV := 40.0     # 바닥을 내려다보는 각도(웹 CTH=50° 와 같은 기울기)
const CAM_DIST := 16.25    # 웹 RC=520px
const CAM_FOV := 37.0
const SETTINGS := "user://settings.cfg"

var game := Game.new()
var world: World
var view: View
var cam := Camera3D.new()
var env := WorldEnvironment.new()
var moon := DirectionalLight3D.new()
var plight: OmniLight3D
var hlight: OmniLight3D
var hud: Hud
var ui: Ui
var title_t := 0.0
var pad_swap := false
var quality := 1.0
var show_fps := false
var dev_desc := false
var snd := Snd.new()
var autosave_min := 5          # 자동 저장 간격(분): 5 · 10 · 15 · 30
var autosave_t := 0.0
var pad_prev := {}
var pad_was := false
var a_block := false      # 창에서 A 로 고른 뒤, 손을 떼기 전까지는 발사로 이어지지 않게
var last_town := false

# 시험용(스크린샷·성능 측정)
var shot_path := ""
var shot_frames := 0
var shot_mode := ""
var bench := false
var bench_t := 0.0
var bench_n := 0
var test_floor := 0
var test_inp = null
var samples_dir := ""
var rpgshot := false
var fieldshot := false
var decorshot := false
var graveshot := false
var storysay := false
var lessontest := false
var baltest := false
var towershot := false
var townshot := false
var simtest := false
var voiceids := false
var sim_areas := 39
var sim_start := 1
var sim_limit := 1500.0
var gravetest := false
var uishot := false
var bossstat := false
var layoutaudit := false
var lvtest := false
var fxtest := false
var tiertest := false
var roomtest := false
var terrtest := false
var padtest := false
var movetest := false
var bosstest := false
var test_pad = null

func _ready() -> void:
	Ui.init_fonts()
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)
	var cfg = ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		pad_swap = cfg.get_value("pad", "swap", false)
		quality = cfg.get_value("gfx", "quality", 1.0); show_fps = cfg.get_value("gfx", "fps", false); dev_desc = cfg.get_value("gfx", "devdesc", false)
		autosave_min = cfg.get_value("game", "autosave", 5)
		snd.music_vol = cfg.get_value("sound", "music", .7); snd.sfx_vol = cfg.get_value("sound", "sfx", .9)
	Game.migrate_old()
	# 패드로 창 고르기는 ui.pad_ui 가 직접 처리(엔진 기본 패드 연결은 빼서 A·B 바꿈 설정과 두 번 눌림을 막음)
	for a in InputMap.get_actions():
		if String(a).begins_with("ui_"):
			for e in InputMap.action_get_events(a):
				if e is InputEventJoypadButton or e is InputEventJoypadMotion: InputMap.action_erase_event(a, e)
	if OS.has_feature("mobile"): Input.emulate_touch_from_mouse = false     # 폰: 터치→마우스→터치로 한 번 더 들어오는 가짜 터치 막기
	get_viewport().scaling_3d_scale = quality
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot_path = a.substr(7)
		elif a.begins_with("--floor="): test_floor = int(a.substr(8))
		elif a.begins_with("--mode="): shot_mode = a.substr(7)
		elif a == "--bench": bench = true
		elif a.begins_with("--samples="): samples_dir = a.substr(10)
		elif a == "--lvtest": lvtest = true
		elif a == "--fxtest": fxtest = true
		elif a == "--tiertest": tiertest = true
		elif a == "--roomtest": roomtest = true
		elif a == "--terrtest": terrtest = true
		elif a == "--padtest": padtest = true
		elif a == "--movetest": movetest = true
		elif a == "--rpgshot": rpgshot = true
		elif a == "--fieldshot": fieldshot = true
		elif a == "--decorshot": decorshot = true
		elif a == "--graveshot": graveshot = true
		elif a == "--storysay": storysay = true
		elif a == "--lessontest": lessontest = true
		elif a == "--baltest": baltest = true
		elif a == "--towershot": towershot = true
		elif a == "--townshot": townshot = true
		elif a == "--simtest": simtest = true
		elif a == "--voiceids": voiceids = true
		elif a.begins_with("--areas="): sim_areas = int(a.substr(8))
		elif a.begins_with("--limit="): sim_limit = float(a.substr(8))
		elif a.begins_with("--start="): sim_start = int(a.substr(8))
		elif a == "--gravetest": gravetest = true
		elif a == "--uishot": uishot = true
		elif a == "--bosstest": bosstest = true
		elif a == "--bossstat": bossstat = true
		elif a == "--layoutaudit": layoutaudit = true
		elif a.begins_with("--seed="): seed(int(a.substr(7)))
	add_child(game)
	World.set_fog(PackedByteArray())
	world = World.new(); add_child(world)
	view = View.new(); view.game = game; view.world = world; add_child(view)
	cam.fov = CAM_FOV; cam.near = .5; cam.far = 90.0; add_child(cam)
	# 직교 카메라: 납작한 그림(건물·나무)이 좌우로 움직일 때 비틀려 종이처럼 보이지 않고, 멀리(위) 있는 것도 크기가 같다(2D 쿼터뷰 게임 방식)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.0 * CAM_DIST * tan(deg_to_rad(CAM_FOV / 2.0))
	env.environment = Environment.new(); add_child(env)
	moon.rotation_degrees = Vector3(-55, 30, 0); add_child(moon)
	plight = OmniLight3D.new(); plight.omni_range = 10.0; plight.light_energy = 1.1; plight.light_color = Color(1, .92, .85); add_child(plight)
	plight.light_cull_mask = 0xFFFFD
	hlight = OmniLight3D.new(); hlight.omni_range = 10.0; hlight.light_energy = .5; hlight.light_color = Color(1, .98, .95); hlight.light_cull_mask = 2; add_child(hlight)      # 주인공만 비추는 약한 빛
	_make_dust(); _make_vignette(); _apply_shadows()
	hud = Hud.new(); hud.main = self; hud.game = game; hud.cam = cam; add_child(hud)
	ui = Ui.new(); ui.main = self; ui.game = game; add_child(ui)
	game.toast.connect(hud.show_toast)
	game.story_say.connect(hud.story_lines)
	game.saved.connect(hud.show_saving)
	add_child(snd); game.sfx.connect(snd.play); game.foot.connect(_foot)
	game.ui.connect(_on_ui)
	game.rumble.connect(_rumble)
	# 타이틀: 마을 장면을 배경으로
	_title_scene()
	ui.open_title()
	if test_floor > 0 or shot_mode != "": _test_setup()
	if voiceids: _run_voiceids(); return
	if simtest: _run_simtest(); return
	if rpgshot: _run_rpgshot(); return
	if fieldshot: _run_fieldshot(); return
	if OS.get_cmdline_user_args().has("--exitshot"): _run_exitshot(); return
	if decorshot: _run_decorshot(); return
	if graveshot: _run_graveshot(); return
	if storysay: _run_storysay(); return
	if lessontest: _run_lesson(); return
	if baltest: _run_baltest(); return
	if towershot: _run_towershot(); return
	if townshot: _run_townshot(); return
	if gravetest: _run_gravetest(); return
	if uishot: _run_uishot(); return
	if bossstat: _run_bossstat(); return
	if layoutaudit: _run_layoutaudit(); return
	if OS.get_cmdline_user_args().has("--playtour"): _run_playtour(); return
	if OS.get_cmdline_user_args().has("--pilot"): _run_pilot(); return
	if OS.get_cmdline_user_args().has("--mapshot"): _run_mapshot(); return
	if OS.get_cmdline_user_args().has("--locktest"): _run_locktest(); return
	if OS.get_cmdline_user_args().has("--reachtest"): _run_reachtest(); return
	if samples_dir != "" and not fxtest and not tiertest and not roomtest and not terrtest and not padtest and not bosstest: _run_samples()
	if lvtest: _run_lvtest()
	if fxtest: _run_fxtest()
	if tiertest: _run_tiertest()
	if roomtest: _run_roomtest()
	if terrtest: _run_terrtest()
	if padtest: _run_padtest()
	if movetest: _run_movetest()
	if bosstest: _run_bosstest()

func _setup_env(town: bool) -> void:
	var mg := game.mg
	var e: Environment = env.environment
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0)      # 안 가 본 곳(검은 안개)과 같은 색: 남색·검정 네모가 갈라져 보이지 않게
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true; e.glow_intensity = .7; e.glow_bloom = .06; e.glow_hdr_threshold = 1.0
	# 색 보정: 대비·채도를 살짝 올려 화면이 덜 밋밋하게
	e.adjustment_enabled = true; e.adjustment_contrast = 1.1; e.adjustment_saturation = 1.06; e.adjustment_brightness = 1.02
	var dm: StandardMaterial3D = dust.mesh.surface_get_material(0)
	dm.albedo_color = Color(.85, 1, .55, .55) if town else Color(1, .82, .55, .35)
	if town:
		e.ambient_light_color = Color(.42, .44, .58); e.ambient_light_energy = 1.0
		moon.visible = true; moon.light_color = Color(.62, .68, .95); moon.light_energy = .55; plight.visible = false
		if game.story() and game.lesson() < 2:      # 습격 전: 햇살 드는 아침 광장
			e.ambient_light_color = Color(.86, .82, .72); e.ambient_light_energy = 1.25; moon.light_color = Color(1.0, .93, .76); moon.light_energy = .7
		if mg.town.get("grave", false):      # 묘지: 보라 기운을 걷고 차가운 달빛
			e.ambient_light_color = Color(.42, .48, .56); e.ambient_light_energy = .92; moon.light_color = Color(.70, .80, .95); moon.light_energy = .5
		if mg.town.get("hell", false):      # 지옥: 용암이 비추는 검붉은 빛
			e.ambient_light_color = Color(.56, .50, .52); e.ambient_light_energy = 1.0; moon.light_color = Color(.98, .84, .76); moon.light_energy = .5; dm.albedo_color = Color(1, .5, .15, .9)
	elif mg.terrace:
		e.background_color = Color(.012, .014, .035)
		# 탑 안과 이어지는 밤: 파란 기운을 걷고 살짝 어둡게, 화로 둘레만 밝다
		e.ambient_light_color = Color(.45, .47, .56); e.ambient_light_energy = .8
		moon.visible = true; moon.light_color = Color(.74, .78, .92); moon.light_energy = .28; plight.visible = true; plight.light_energy = .3
	else:
		var th: Dictionary = D.THEMES[D.theme(game.G.floor)]
		e.ambient_light_color = th.amb; e.ambient_light_energy = 1.45
		if game.G.get("grave") != null: e.ambient_light_color = Color(.44, .47, .50); e.ambient_light_energy = 1.7      # 납골당: 몰려오는 적이 잘 보이게 조금 밝게
		plight.light_energy = 1.1
		if mg.wreck:      # 탑 모드: 어디나 고르게 살짝 음침하고, 횃불 둘레만 확 밝다. 주인공 빛은 약하게
			e.ambient_light_color = Color(.44, .47, .58); e.ambient_light_energy = 1.05; plight.light_energy = .3
		moon.visible = false; plight.visible = true

# 1-1: 수업까지는 환한 아침, 습격이 시작되면 보랏빛으로 물들고 끝나면 천천히 걷힘
var sky_k := 0.0; var morn_k := 0.0
func _lesson_sky() -> void:
	var on: bool = game.G != null and game.G.floor == 1 and game.G.state != "title" and game.lesson_on()
	var dt := get_process_delta_time()
	sky_k = move_toward(sky_k, float(game.G.ls.sky) if on else 0.0, dt * .4) if game.G != null else 0.0
	morn_k = move_toward(morn_k, 1.0 if on and int(game.G.ls.step) < 3 else 0.0, dt * (9.0 if on and int(game.G.ls.step) == 0 else .5))
	if game.G == null or game.G.floor != 1 or not game.story() or env == null: return
	var e: Environment = env.environment; var b: Color = D.THEMES[D.theme(1)].amb
	e.ambient_light_color = b.lerp(Color(1.0, .95, .84), .45 * morn_k).lerp(Color(.62, .36, .95), .6 * sky_k); e.ambient_light_energy = 1.45 + .35 * morn_k - .45 * sky_k

func _on_ui(what: String) -> void:
	match what:
		"buttons": hud.build_buttons()
		"belt": hud.build_belt()
		"levelup": ui.open_level()
		"end": ui.open_end()
		"gate": ui.open_gate()
		"intro": ui.open_intro()
		"grave_lobby": ui.open_grave_lobby(func(): ui.hide_all(); game.set_state("play"))
		"state":
			if game.G.state == "first": ui.open_first()
			if game.G.state != "play": hud.clear_input()

func _rebuild_level() -> void:
	game.level_changed = false
	World.set_fog(game.mg.fog_bytes(), game.mg.MW, game.mg.MH)
	var th: Dictionary = D.THEMES[D.theme(max(1, game.G.floor))]
	World.TINT = th.tint if game.G.floor > 0 and not game.mg.terrace and game.mg.town == null else Color.WHITE
	World.TORCH = th.torch if game.G.floor > 0 else Color(1, .6, .3)
	World.FLOOR_TEX = th.floor
	World.FLOOR_PBR = th.fp; World.WALL_PBR = th.wp
	World.ART_TIER = clampi((max(1, game.G.floor) - 1) / 20 + 1, 1, 5)
	var sa: Dictionary = game.s_area() if game.G.floor > 0 else {}
	World.STORY_SET = D.story_set(sa) if game.mg.town == null or sa.get("kind", "") == "F" else ""
	World.GROUND_OVR = ""
	if game.G.get("grave") != null and game.mg.town != null:
		World.STORY_SET = "f11"      # 묘지 모드: 풀밭 대신 묘지 흙바닥(납골당은 돌바닥)
		if int(game.G.grave.map) == 0: World.GROUND_OVR = "tile_s_g1_ground"
		if int(game.G.grave.map) == 2: World.GROUND_OVR = "tile_s_g2_ground"
	elif game.G.get("grave") != null: World.STORY_SET = "d09"      # 납골당: 건물 안
	elif game.mg.wreck and not game.mg.terrace: World.STORY_SET = game.mg.sset; World.TORCH = Color(1, .80, .56)      # 탑 모드: 마법사의 탑
	if game.mg.terrace: World.TINT = Color(.80, .74, .68)      # 푸른 돌바닥을 회색 돌로
	elif game.mg.wreck:      # 바닥 그림이 밝은 곳은 눌러서 어느 층이나 비슷하게 음침하게
		var tv: float = {d01 = .36, d02 = .5, d04 = .5, d03 = .74, d06 = .84, d10 = 1.3}.get(game.mg.sset, 1.0); World.TINT = Color(tv, tv, tv)
	elif World.STORY_SET.begins_with("d"):
		# 건물 안: 구역 그림 색 그대로, 같은 건물이라도 깊은 층일수록 조금 어둡게
		var dep := 0
		for f in range(game.G.floor - 1, 0, -1):
			if D.story_set(D.story_area(f)) != World.STORY_SET: break
			dep += 1
		var v: float = 1.0 - .13 * mini(dep, 3)
		World.TINT = Color(v, v * .99, v * .97)
	elif World.STORY_SET != "": World.TINT = Color.WHITE
	world.build(game.mg); view.rebuild()
	_setup_env(game.mg.town != null)
	game.mg.dirty = true
	cam.position = Vector3()   # 다음 프레임에 바로 따라붙도록

# ---------------- 메뉴에서 부르는 것 ----------------
func new_game(diff: String, slot_i := -1) -> void:
	if slot_i < 0: slot_i = max(0, Game.free_slot())
	ui.hide_all(); game.new_game(diff, slot_i); hud.build_buttons(); autosave_t = 0.0
func continue_game(slot_i := -1, tier := -1) -> void:
	if slot_i < 0: slot_i = Game.latest_slot()
	if slot_i < 0: return
	var sv = Game.read_slot(slot_i)
	if sv == null: return
	# 다음 단계가 열려 있으면(디아블로처럼) 이어하기 전에 단계를 고른다
	if tier < 0 and int(sv.get("tierMax", 0)) > 0:
		ui.open_tier_pick(slot_i, sv); return
	ui.hide_all(); game.load_game(sv, slot_i, tier); hud.build_buttons(); autosave_t = 0.0
func sand_start() -> void:
	ui.hide_all(); game.sand_start(); hud.build_buttons(); ui.open_sand()
func open_pause() -> void:
	if game.G == null or game.G.state != "play": return
	game.set_state("pause"); ui.open_pause(); game.save()
func resume() -> void:
	ui.hide_all(); game.set_state("play"); hud.build_buttons()
func to_title(do_save := true) -> void:
	if do_save: game.save()
	_title_scene(); ui.open_title()

func _title_scene() -> void:
	game.no_save = true
	game.G = game.fresh_g("easy"); game.P = game.fresh_p(); game.recalc(); game.go_town(false); game.G.banner.t = 0
	game.set_state("title")
func grave_start(sel: Dictionary) -> void:
	ui.hide_all(); game.start_grave(sel); hud.build_buttons(); autosave_t = 0.0
func first_back() -> void:
	if game.G.get("grave") != null:
		to_title(false); return
	ui.hide_all(); game.set_state("play"); game.P.y += 40
func try_talk() -> void:
	var n = game.near_npc()
	if n != null and game.G.state == "play": ui.open_talk(n)
func save_settings() -> void:
	var cfg = ConfigFile.new(); cfg.set_value("pad", "swap", pad_swap)
	cfg.set_value("gfx", "quality", quality); cfg.set_value("gfx", "fps", show_fps); cfg.set_value("gfx", "devdesc", dev_desc); cfg.set_value("game", "autosave", autosave_min)
	cfg.set_value("sound", "music", snd.music_vol); cfg.set_value("sound", "sfx", snd.sfx_vol); cfg.save(SETTINGS)

func set_quality(q: float) -> void:
	quality = q; get_viewport().scaling_3d_scale = q; _apply_shadows(); save_settings()

# 선명하게: 내 주변 빛·달빛이 소품 그림자를 드리운다(보통·가볍게는 끔)
func _apply_shadows() -> void:
	var on := quality >= .99
	plight.shadow_enabled = on; plight.shadow_bias = .08; plight.shadow_normal_bias = 1.5; plight.shadow_blur = 1.5
	moon.shadow_enabled = on; moon.shadow_blur = 1.5
	moon.directional_shadow_max_distance = 30.0

# 공기 중에 떠다니는 먼지·반딧불(던전은 따뜻한 먼지, 마을은 연둣빛)
var dust := CPUParticles3D.new()
func _make_dust() -> void:
	var q := QuadMesh.new(); q.size = Vector2(.07, .07)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_texture = World.glow_tex()
	m.albedo_color = Color(1, .82, .55, .35); m.vertex_color_use_as_albedo = true
	q.material = m; dust.mesh = q
	dust.amount = 70; dust.lifetime = 7.0; dust.preprocess = 7.0; dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; dust.emission_box_extents = Vector3(10, 1.4, 8)
	dust.direction = Vector3(0, 1, 0); dust.spread = 180.0; dust.initial_velocity_min = .05; dust.initial_velocity_max = .25; dust.gravity = Vector3(0, .02, 0)
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.add_point(.3, Color(1, 1, 1, 1)); g.add_point(.7, Color(1, 1, 1, 1)); g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	dust.color_ramp = g; dust.scale_amount_min = .6; dust.scale_amount_max = 1.6
	add_child(dust)

# 화면 가장자리를 살짝 어둡게(비네트) — 시선이 가운데로 모이고 화면이 묵직해 보인다
func _make_vignette() -> void:
	var cl := CanvasLayer.new(); cl.layer = 0; add_child(cl)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new(); sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 d = UV - .5; d.x *= 1.6;
	float v = smoothstep(.45, 1.05, length(d));
	COLOR = vec4(.01, .005, .02, v * .55);
}
"""
	var sm := ShaderMaterial.new(); sm.shader = sh; r.material = sm; cl.add_child(r)
func pad_mode(on: bool) -> void: hud.set_pad(on)

# ---------------- 시스템 ----------------
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not _back() and what == NOTIFICATION_WM_CLOSE_REQUEST: get_tree().quit()
		elif what == NOTIFICATION_WM_GO_BACK_REQUEST and game.G != null and game.G.state == "title": get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if hud: hud.clear_input()          # 가려진 동안 뗀 손가락이 계속 눌린 걸로 남지 않게
		if game.G != null and game.G.state == "play" and shot_path == "" and not bench: open_pause()
		game.save()

func _back() -> bool:
	if game.G == null: return false
	if game.G.state == "play":
		open_pause(); return true
	return ui.back()

# ---------------- 입력 ----------------
func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		hud.handle_input(ev)
	if ev is InputEventKey and ev.pressed and not ev.echo and game.G != null:
		var k: int = ev.keycode
		if k == KEY_ESCAPE or k == KEY_P:
			if game.G.state == "play": open_pause()
			elif ui.cur != "": ui.back()
			return
		if game.G.state != "play": return
		match k:
			KEY_Q: game.swap_active()
			KEY_I, KEY_B: ui.open_bag()
			KEY_E: try_talk()
			KEY_Z: game.use_pot("pothp")
			KEY_X: game.use_pot("potmp")
			KEY_R: game.use_pot("scroll")
			KEY_1, KEY_2, KEY_3:
				var n: int = k - KEY_1
				if n < game.P.secOrder.size(): game.cast_sec(game.P.secOrder[n])

func pad_connected() -> bool: return Input.get_connected_joypads().size() > 0
func pad_name() -> String:
	var j = Input.get_connected_joypads()
	return Input.get_joy_name(j[0]) if j.size() else ""

func _rumble(ms: int, s: float) -> void:
	if not hud.pad_on: return
	for d in Input.get_connected_joypads(): Input.start_joy_vibration(d, s * .6, s, ms / 1000.0)

func _dz(v: Vector2, d: float) -> Vector2:
	var m = v.length()
	if m < d: return Vector2()
	return v / m * min(1.0, (m - d) / (1 - d))

var trig_rest := {}
func _pad_state() -> Dictionary:
	var st = {on = false, l = Vector2(), r = Vector2(), b = {}}
	if test_pad != null:
		st.on = true; st.l = test_pad.get("l", Vector2())
		for k in ["a", "b", "x", "y", "lb", "rb", "select", "start", "l3", "r3", "up", "down", "left", "right", "lt", "rt"]: st.b[k] = test_pad.b.get(k, false)
		return st
	var js = Input.get_connected_joypads()
	if js.is_empty(): return st
	var d: int = js[0]; st.on = true
	st.l = _dz(Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)), .2)
	st.r = _dz(Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)), .25)
	var B = {a = JOY_BUTTON_A, b = JOY_BUTTON_B, x = JOY_BUTTON_X, y = JOY_BUTTON_Y, lb = JOY_BUTTON_LEFT_SHOULDER, rb = JOY_BUTTON_RIGHT_SHOULDER,
		select = JOY_BUTTON_BACK, start = JOY_BUTTON_START, l3 = JOY_BUTTON_LEFT_STICK, r3 = JOY_BUTTON_RIGHT_STICK,
		up = JOY_BUTTON_DPAD_UP, down = JOY_BUTTON_DPAD_DOWN, left = JOY_BUTTON_DPAD_LEFT, right = JOY_BUTTON_DPAD_RIGHT}
	for k in B.keys(): st.b[k] = Input.is_joy_button_pressed(d, B[k])
	# 트리거: 기기마다 손 뗀 값이 0이 아닌 경우가 있다(-1 또는 1에 머묾) → 처음 읽은 값을 '쉬는 값'으로 잡고, 거기서 충분히 움직여야 눌림
	var lt_v: float = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT); var rt_v: float = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT)
	if not trig_rest.has(d): trig_rest[d] = Vector2(lt_v, rt_v)
	var tr: Vector2 = trig_rest[d]
	st.b.lt = absf(lt_v - tr.x) > .45
	st.b.rt = absf(rt_v - tr.y) > .45
	if pad_swap:
		var t = st.b.a; st.b.a = st.b.b; st.b.b = t
		t = st.b.x; st.b.x = st.b.y; st.b.y = t
	return st

func _pad_frame() -> Dictionary:
	var st = _pad_state()
	if st.on != pad_was:
		pad_was = st.on; trig_rest.clear()
		hud.show_toast("컨트롤러가 연결됐어요" if st.on else "컨트롤러 연결이 끊겼어요")
		if not st.on and game.G != null and game.G.state == "play": open_pause()
	var hit = func(k: String) -> bool: return st.b.get(k, false) and not pad_prev.get(k, false)
	if st.on:
		var any: bool = st.l.length() > 0 or st.r.length() > 0
		for k in st.b.keys(): any = any or st.b[k]
		if any and not hud.pad_on:
			hud.pad_on = true; pad_mode(true)
	if not st.b.get("a", false): a_block = false
	if hud.pad_on and game.G != null:
		if ui.cur != "":
			if st.b.get("a", false): a_block = true
			ui.pad_ui(st, hit, pad_prev, get_process_delta_time())
		elif game.G.state == "play":
			if hit.call("start"): open_pause()
			elif hit.call("select"): ui.open_bag()
			elif hit.call("l3"): ui.open_map()
			elif hit.call("a") and game.G.floor == 0 and game.near_npc() != null: try_talk(); a_block = true
			else:
				var P = game.P
				if hit.call("x") and P.secOrder.size() > 0: game.cast_sec(P.secOrder[0])
				if hit.call("y") and P.secOrder.size() > 1: game.cast_sec(P.secOrder[1])
				if hit.call("b") and P.secOrder.size() > 2: game.cast_sec(P.secOrder[2])
				if hit.call("lb"): game.use_pot("pothp")
				if hit.call("rb"): game.use_pot("potmp")
				if hit.call("lt"): game.swap_active()
				if hit.call("r3"): game.use_pot("scroll")
	pad_prev = st.b.duplicate()
	return st

func _read_input(st: Dictionary) -> void:
	var G = game.G; var P = game.P
	var mx = 0.0; var my = 0.0
	var t = hud.read_touch(P, Vector2())
	mx = t.mx; my = t.my
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mx += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mx -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): my += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): my -= 1
	var ml = Game.hyp(mx, my)
	if ml > 1:
		mx /= ml; my /= ml
	var firing = false; var ang: float = P.face
	if t.aim:
		firing = true
		if not t.auto: ang = t.ang
		else:
			var e = game.nearest_enemy(P.x, P.y, 420, true, null)
			if e != null: ang = atan2(e.y - P.y, e.x - P.x)
	if Input.is_key_pressed(KEY_SPACE):
		firing = true; var e = game.nearest_enemy(P.x, P.y, 420, true, null)
		if e != null: ang = atan2(e.y - P.y, e.x - P.x)
	if st.on:
		var B: Dictionary = st.b
		var p: Vector2 = st.l + Vector2((1 if B.right else 0) - (1 if B.left else 0), (1 if B.down else 0) - (1 if B.up else 0))
		if p.length() > 1: p = p.normalized()
		if p.length() > 0:
			mx = p.x; my = p.y
		if st.r.length() > .35:
			firing = true; ang = atan2(st.r.y, st.r.x)
			var best = null; var bd = .35
			for e in G.enemies:
				if e.dead: continue
				var d = Game.hyp(e.x - P.x, e.y - P.y)
				if d > 460: continue
				var ad = absf(Game.ang_diff(atan2(e.y - P.y, e.x - P.x), ang))
				if ad < bd and game.mg.los(P.x, P.y, e.x, e.y):
					bd = ad; best = e
			if best != null: ang = atan2(best.y - P.y, best.x - P.x)
		elif B.rt or (B.a and not a_block and not (G.floor == 0 and game.near_npc() != null)):
			firing = true; var e = game.nearest_enemy(P.x, P.y, 420, true, null)
			if e != null: ang = atan2(e.y - P.y, e.x - P.x)
	game.inp = {mx = mx, my = my, firing = firing, ang = ang}
	if test_inp != null: game.inp = test_inp

# ---------------- 매 프레임 ----------------
# 레벨업 순간 슬로모션 → 멈춤, 고른 뒤에는 부드럽게 원래 속도로
var tscale := 1.0
func slow_resume() -> void: tscale = min(tscale, .15)

# 회전 잠금을 켜 둬도 가로 화면은 위아래(정방향↔뒤집힌 가로)만 기울기 센서로 돌려 준다
# 화면 기준 가속도: 똑바로 들면 y가 음수(중력이 화면 아래). 0.5초 넘게 y가 크게 양수면 화면이 뒤집힌 것 → 반대 가로로
var flip_t := 0.0; var flip_sgn := 1.0; var flip_last := -99.0; var flip_off := false
func _auto_flip(dt: float) -> void:
	if OS.get_name() != "Android" or flip_off: return
	var a: Vector3 = Input.get_accelerometer()
	if a.length() < 4.0: return
	if a.y * flip_sgn > 6.0 and absf(a.z) < 7.0: flip_t += dt
	else: flip_t = 0.0
	if flip_t < .5: return
	flip_t = 0.0
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - flip_last < 2.0:
		# 바로 또 뒤집히려 하면 부호를 거꾸로 짚은 것: 한 번 바로잡고, 그래도 안 되면 끈다
		if flip_sgn > 0: flip_sgn = -1.0
		else: flip_off = true
	flip_last = now
	var cur: int = DisplayServer.screen_get_orientation()
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_REVERSE_LANDSCAPE if cur != DisplayServer.SCREEN_REVERSE_LANDSCAPE else DisplayServer.SCREEN_LANDSCAPE)

func _process(dt: float) -> void:
	if simtest or pilot_hold: return
	dt = min(dt, .05)
	_auto_flip(dt)
	var st = _pad_frame()
	var G = game.G
	if G != null and G.state == "play":
		_read_input(st)
		if G.pendingLv > 0: tscale = move_toward(tscale, .12, dt * 2.2)
		elif tscale < 1.0: tscale = move_toward(tscale, 1.0, dt * 1.35)
		# 타격감: 처치 순간 아주 짧게 멈춤
		var hs: float = float(G.get("hitstop", 0.0))
		if hs > 0:
			G.hitstop = hs - dt; game.update(dt * tscale * .06)
		else: game.update(dt * tscale)
		autosave_t += dt
		if autosave_t >= autosave_min * 60.0:
			autosave_t = 0.0; game.save()
	elif G != null and G.state == "title":
		title_t += dt
	if game.level_changed: _rebuild_level()
	_sound_frame(); _lesson_sky()
	if game.G != null:
		view.sync(dt)
		_place_cam(dt)
	_test_hooks(dt)

func _place_cam(dt: float) -> void:
	var P = game.P; var G = game.G
	var e = deg_to_rad(CAM_ELEV)
	var px: float = P.x / 32.0; var py: float = P.y / 32.0
	if G.state == "title":
		# 타이틀: 마을 위를 천천히 오가며 보여줌
		px += sin(title_t * .12) * 5 + 3; py -= 3 + sin(title_t * .07) * 1.5
	if game.mg != null and game.mg.town != null and game.mg.town.has("exits") and G.floor == 0:
		# 탑 앞에 서면 화면이 위로 올라가 거대한 탑을 올려다보게
		var tn: Vector2 = game.mg.town.exits.n / 32.0
		if absf(px - tn.x) < 9.0: py -= 3.4 * smoothstep(9.5, 2.5, py - tn.y) * smoothstep(9.0, 5.0, absf(px - tn.x))
	var sx = 0.0; var sy = 0.0
	if G.shake > 0:
		sx = Game.rnd(-3, 3) * G.shake * 6 / 32.0; sy = Game.rnd(-3, 3) * G.shake * 6 / 32.0
	var target = Vector3(px + sx, .4, py + sy)
	var want = target + Vector3(0, sin(e), cos(e)) * CAM_DIST
	var far = cam.position.distance_to(want) > 6
	cam.position = want if (far or dt == 0) else cam.position.lerp(want, 1.0 - exp(-12.0 * dt))
	cam.rotation = Vector3(-e, 0, 0)
	cam.v_offset = .65
	plight.position = Vector3(P.x / 32.0, 1.6, P.y / 32.0 + .6); hlight.position = plight.position; hlight.visible = plight.visible
	dust.position = Vector3(P.x / 32.0, 1.2, P.y / 32.0)

# ---------------- 시험 ----------------
func _test_setup() -> void:
	hud.touch_ui = true
	if shot_mode == "title": return
	ui.hide_all()
	game.new_game("norm"); game.G.sb = {god = true, mana = true, nocd = false, still = false}
	var P = game.P
	P.prim.fire = 3; P.prim.arcane = 2; P.active = "fire"
	P.sec.ward = 1; P.secOrder.append("ward"); P.sec.nova = 1; P.secOrder.append("nova")
	P.lv = 6; P.next = Game.xp_need(6); game.recalc()
	P.bag.append(game.make_item("rare", 3)); P.bag.append(game.make_item("unique", 5)); P.bag.append(game.make_item("magic", 2))
	if test_floor > 0:
		game.G.resume = test_floor; game.enter_tower()
		var r: Dictionary = game.mg.rooms[0]
		P.x = r.cx; P.y = r.cy
		var n = 0
		for e in game.G.enemies:
			if n < 5 and not e.isBoss:
				e.x = P.x - 120 + n * 60; e.y = P.y - 70 + (n % 2) * 40; n += 1
		game.mg.reveal(P.x, P.y); game.mg.dirty = true
	hud.build_buttons()

func _test_hooks(dt: float) -> void:
	if bench:
		bench_t += dt; bench_n += 1
		if bench_t > 8.0:
			print("BENCH avg_fps=%.1f frames=%d" % [bench_n / bench_t, bench_n]); get_tree().quit()
	if shot_path != "":
		shot_frames += 1
		var G = game.G
		if shot_frames == 4 and shot_mode == "px" and G.state == "play":
			var P = game.P
			for i in 9:
				var an: float = i / 9.0 * TAU
				var t: String = ["zombie", "skel", "bat", "imp", "archer", "zombie", "skel", "bat", "bat"][i]
				var ex: float = P.x + cos(an) * 150; var ey: float = P.y + sin(an) * 105
				if not game.mg.hits(ex, ey, 10):
					var e = game.spawn_enemy(t, ex, ey); e.spd = 0.0; e.cd = 99.0
		if shot_frames == 40 and shot_mode == "town": game.go_town(false)
		if shot_frames == 50 and shot_mode == "town":
			game.P.x = game.G.npcs[0].x + 40; game.P.y = game.G.npcs[0].y + 20
		if shot_frames == 5 and G.state == "play" and test_floor > 0:
			# 싸우는 장면: 오른쪽 조준 버튼을 누르고 있는 것처럼
			game.cast_sec("ward")
		if shot_frames > 5 and shot_frames < 60 and G.state == "play" and test_floor > 0 and shot_mode != "px":
			test_inp = {mx = .3, my = 0.0, firing = true, ang = 0.0}
			var e = game.nearest_enemy(game.P.x, game.P.y, 420, true, null)
			if e != null: test_inp.ang = atan2(e.y - game.P.y, e.x - game.P.x)
		if shot_frames == 40:
			match shot_mode:
				"levelup":
					G.pendingLv = 1; game.set_state("levelup"); ui.open_level()
				"bag":
					ui.open_bag(); ui.bag_sel = {from = "bag", i = 0}; ui._render_bag()
				"pause": open_pause()
				"talk":
					game.go_town(false)
				"sand": ui.open_sand()
		if shot_frames == 46 and shot_mode == "talk":
			game.P.x = game.G.npcs[1].x; game.P.y = game.G.npcs[1].y + 30; ui.open_talk(game.G.npcs[1])
		if shot_frames == 70:
			var img = get_viewport().get_texture().get_image()
			img.save_png(shot_path); print("SHOT ", shot_path); get_tree().quit()

# ---------------- 한 번 실행으로 주요 화면 여러 장 캡처 ----------------
func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _snap(name: String) -> void:
	await _frames(2)
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [samples_dir, name]); print("SAMPLE ", name)

func _fight(n: int) -> void:
	for i in n:
		var e = game.nearest_enemy(game.P.x, game.P.y, 420, true, null)
		test_inp = {mx = 0.0, my = 0.0, firing = true, ang = atan2(e.y - game.P.y, e.x - game.P.x) if e != null else 0.0}
		await get_tree().process_frame
	test_inp = null

# RPG 모드 화면 확인(개발용): --samples=DIR --rpgshot
func _run_rpgshot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10)
	ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); var P = game.P
	P.rp["prim:fire"] = 1; P.active = "fire"; P.lv = 12; P.sp = 14; P.stp = 5; game.recalc()
	print("RPG start hp=", P.maxhp, " mp=", P.maxmp, " dmg=", game.attack_of("fire").dmg)
	for i in 6: game.rpg_learn("prim", "fire")
	for i in 3: game.rpg_learn("sub", "blast")
	game.rpg_learn("sec", "nova"); hud.build_buttons(); await _frames(6)
	ui.sk_tab = "fire"; ui.sk_sel = "sub:embers"
	ui.open_tab("magic"); await _frames(4); await _snap("r1_skills")
	ui.sk_tab = "common"; ui.sk_sel = ""; ui.open_tab("magic"); await _frames(4); await _snap("r3_common")
	ui.sk_tab = "fusion"; ui.open_tab("magic"); await _frames(4); await _snap("r4_fusion")
	ui.hide_all(); game.set_state("play"); game.G.floor = 6; game.gen_floor(); await _frames(30)
	for e in game.G.enemies.slice(0, 12): game.kill_enemy(e)
	await _frames(20); await _snap("r5_story"); print("STORY enemies=", game.G.enemies.size(), " combo=", game.G.get("combo"), " spd=", game.P.speed)
	ui.open_tab("stats"); await _frames(4); await _snap("r2_stats")
	ui.hide_all(); game.set_state("play"); game.stash_floor(); game.G.floor = 1; game.gen_floor(); await _frames(40); await _snap("r6_field")
	var mi := Image.create(game.mg.MW, game.mg.MH, false, Image.FORMAT_RGB8)
	for j in game.mg.MH:
		for i in game.mg.MW: mi.set_pixel(i, j, Color(.3, .5, .3) if game.mg.map[j * game.mg.MW + i] == 0 else Color(.05, .05, .08))
	for e in game.G.enemies: mi.set_pixel(clampi(int(e.x / 32), 0, game.mg.MW - 1), clampi(int(e.y / 32), 0, game.mg.MH - 1), Color(1, .2, .2))
	mi.resize(game.mg.MW * 4, game.mg.MH * 4, Image.INTERPOLATE_NEAREST); mi.save_png(samples_dir + "/r6_map.png")
	print("FIELD areas=", D.story_n(), " enemies=", game.G.enemies.size(), " sev=", game.G.sev.size(), " chests=", game.G.chests.size(), " stairs=", game.mg.stairs)
	for e in game.G.sev:
		if e.k != "ambush":
			game.P.x = e.x; game.P.y = e.y + 60; break
	await _frames(30); await _snap("r7_event")
	game.stash_floor(); game.G.floor = 11; game.gen_floor(); await _frames(30); await _snap("r8_boss")
	var mj := Image.create(game.mg.MW, game.mg.MH, false, Image.FORMAT_RGB8)
	for j in game.mg.MH:
		for i in game.mg.MW: mj.set_pixel(i, j, Color(.5, .45, .6) if game.mg.map[j * game.mg.MW + i] == 0 else Color(.05, .05, .08))
	for e in game.G.enemies: mj.set_pixel(clampi(int(e.x / 32), 0, game.mg.MW - 1), clampi(int(e.y / 32), 0, game.mg.MH - 1), Color(1, .2, .2))
	mj.resize(game.mg.MW * 4, game.mg.MH * 4, Image.INTERPOLATE_NEAREST); mj.save_png(samples_dir + "/r8_map.png")
	print("BOSS area=", D.story_area(10), " bossMax=", game.G.bossMax, " lvf=", game.lvf())
	get_tree().quit()

# RPG 필드 지역별 화면(개발용): --samples=DIR --fieldshot
func _run_fieldshot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10)
	ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); var P = game.P
	P.rp["prim:fire"] = 1; P.active = "fire"; P.lv = 15; game.recalc(); hud.build_buttons()
	game.set_state("play"); await _frames(30); await _snap("fld_00_start")
	var only := OS.get_environment("FLOORS")   # 개발용: "3,7" 처럼 일부 층만
	for fl in range(1, D.story_n() + 1):
		if only != "" and not str(fl) in only.split(","): continue
		game.stash_floor(); game.G.floor = fl; game.gen_floor()
		for k in 4:
			P.maxhp = 99999; P.hp = 99999; game.set_state("play"); await _frames(25)
		await _snap("fld_%02d_a" % fl)
		var spots: Array = []
		for e in game.G.sev: spots.append(e)
		if spots.size():
			if OS.get_environment("NOMOB") != "": game.G.enemies = []
			var e = spots[spots.size() / 2]; P.x = e.x; P.y = e.y + 60; P.hp = 99999; await _frames(25); P.hp = 99999; await _snap("fld_%02d_b" % fl)
		print("AREA ", fl, " ", D.story_area(fl).get("name", ""))
	get_tree().quit()

# 필드 출구 확인(개발용): --samples=DIR --exitshot  — 옆길·건물 입구 앞에서 찍기
func _run_exitshot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10)
	ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); var P = game.P
	P.rp["prim:fire"] = 1; P.active = "fire"; P.lv = 15; game.recalc(); hud.build_buttons()
	for fl in [1, 2, 8, 22, 34]:
		if fl > D.story_n(): continue
		if D.story_area(fl).kind != "F": continue
		game.stash_floor(); game.G.floor = fl; game.gen_floor(); game.G.enemies = []
		var st = game.mg.stairs
		for i in game.mg.seen.size(): game.mg.seen[i] = 1
		P.x = st.x - (150 if st.get("road", false) else 0); P.y = st.y + (0 if st.get("road", false) else 40)
		for k in 3:
			P.maxhp = 99999; P.hp = 99999; game.G.pendingLv = 0; game.set_state("play"); await _frames(25)
		await _snap("exit_%02d" % fl)
		print("EXIT ", fl, " ", D.story_area(fl).name, " -> ", st.get("to", ""), " ", "road" if st.get("road", false) else st.get("ent", "?"))
	get_tree().quit()

# 방 꾸미기·마을 소품 확인(개발용): --samples=DIR --decorshot
func _run_decorshot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10)
	ui.hide_all(); game.next_mode = "tower"; game.new_game("norm"); var P = game.P
	P.lv = 15; game.recalc(); hud.build_buttons(); game.set_state("play"); await _frames(20)
	# 마을: 지도 곳곳
	var mg = game.mg; var n := 0
	for j in range(4, mg.MH - 4, 9):
		for i in range(4, mg.MW - 4, 12):
			if mg.map[j * mg.MW + i] != 0: continue
			P.x = i * 32 + 16; P.y = j * 32 + 16; P.maxhp = 99999; P.hp = 99999
			await _frames(8); await _snap("town_%02d" % n); n += 1
			if n >= 14: break
		if n >= 14: break
	for fl in [2, 4, 6, 8, 12, 16]:
		game.stash_floor(); game.G.floor = fl; game.gen_floor(); game.G.enemies.clear(); await _frames(10)
		for r in game.mg.rooms:
			var th: String = r.get("theme", "plain")
			if th == "plain": continue
			P.x = r.cx; P.y = r.cy + 40; P.maxhp = 99999; P.hp = 99999; game.G.pendingLv = 0; game.G.banner.t = 0.0; game.set_state("play"); ui.hide_all()
			await _frames(10); game.G.banner.t = 0.0; await _frames(2); await _snap("f%02d_%s" % [fl, th])
	# 스토리 던전도 구역마다 방 세 개씩
	ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); await _frames(5); P = game.P
	for fl in [5, 6, 9, 13, 18, 25, 30, 35, 38]:
		game.G.floor = fl; game.G.cleared = []; game.G.fcache = {}; game.gen_floor(); game.G.enemies.clear(); await _frames(10); var k := 0
		for r in game.mg.rooms.slice(1):
			P.x = r.cx; P.y = r.cy + 30; P.maxhp = 99999; P.hp = 99999; game.G.pendingLv = 0; game.G.banner.t = 0.0; game.set_state("play"); ui.hide_all()
			await _frames(10); game.G.banner.t = 0.0; await _frames(2); await _snap("s%02d_%d_%s" % [fl, k, r.get("theme", "")]); k += 1
			if k >= 3: break
	get_tree().quit()

func _run_uishot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10); await _snap("u0_title"); ui.audit_overflow("u0_title")
	if OS.get_environment("NOTICE") != "":
		game.next_mode = "rpg"; game.new_game("norm"); game.P.prim["arcane"] = 1; game.P.active = "arcane"; game.P.rp["prim:arcane"] = 1; game.P.tut = 99; game.recalc(); hud.touch_ui = true; hud.build_buttons()
		game.G.floor = 1; game.G.cleared = []; game.G.fcache = {}; game.gen_floor(); game.set_state("play"); ui.hide_all(); game.P.maxhp = 9999; game.P.hp = 9999
		await get_tree().create_timer(2.6).timeout; await _snap("n1_say")
		await get_tree().create_timer(3.0).timeout; game.toast.emit("강화석이 떨어졌다!"); game.toast.emit("매직 아이템이 떨어졌다!"); game.toast.emit("마나가 부족해요"); await get_tree().create_timer(.9).timeout; await _snap("n2_feed")
		game.toast.emit("목표: 정원의 요정 5마리 잡기"); await get_tree().create_timer(.6).timeout; await _snap("n3_goal")
		await get_tree().create_timer(3.0).timeout; game.G.tip = {text = "왼쪽 스틱으로 움직이고 오른쪽 스틱을 당기면 그쪽으로 마법을 쏴요. 버튼은 한 번 누르면 바로 나가요.", t = 5.0, max = 5.0}; await get_tree().create_timer(1.2).timeout; await _snap("n4_tip")
		ui.open_tab("bag"); await _frames(6); hud.show_toast("금화 +35"); await get_tree().create_timer(.6).timeout; await _snap("n5_menu")
		get_tree().quit(); return
	if OS.get_environment("DETAIL") != "":
		# 세부 점검: 스킬창 탭 · 통 뒤에 선 주인공 · 물웅덩이 · 탑
		game.next_mode = "rpg"; game.new_game("norm"); game.P.prim["arcane"] = 1; game.P.active = "arcane"; game.P.rp["prim:arcane"] = 1; game.recalc(); hud.touch_ui = true; hud.build_buttons(); game.set_state("play"); await _frames(40)
		for t in ["arcane", "common", "fusion"]:
			ui.sk_tab = t; ui.sk_sel = ""; ui.hide_all(); ui.open_tab("magic"); await _frames(6); await _snap("s_" + t); ui.audit_overflow("s_" + t)
		ui.hide_all(); game.set_state("play")
		var bq: Vector2 = game.mg.town.smith + Vector2(-44, -50)
		game.P.x = bq.x; game.P.y = bq.y - 18; await _frames(20); await _snap("d_barrel")
		for d in game.mg.flats:
			if d[0] == "dec_pond": game.P.x = d[1].x * 32 + 30; game.P.y = d[1].y * 32 + 60; await _frames(20); await _snap("d_pond"); break
		var en: Vector2 = game.mg.town.exits.n
		game.P.x = en.x; game.P.y = en.y + 80; await _frames(40); await _snap("d_tower")
		hud.move_id = 5; hud.mo = Vector2(300, 300); hud.mc = Vector2(330, 280); hud.aim_id = 6; hud.ao = Vector2(800, 330); hud.ac = Vector2(780, 300); await _frames(3); await _snap("d_stick")
		get_tree().quit(); return
	if OS.get_environment("FLOWONLY") != "":
		# 스토리 새 게임 흐름: 첫 장면 → 이름 → 루멘 → 볼트 → 정문 → 첫 필드
		game.next_mode = "rpg"; new_game("norm", 0); await _frames(30)
		var cs = ui.get_node_or_null("cutlayer/cutscene")
		print("FLOW cut=", cs != null)
		# 컷신을 실제 속도로 끝까지 재생하며 비트마다 두 번(시작 1.6초 뒤 · 넘어가기 직전) 찍고 글자 검사
		# 줄이 뜰 때마다(0.5초 뒤) + 넘어가기 직전에 찍음. FROM=번호 부터만 찍기
		var last := -1; var t0 := Time.get_ticks_msec(); var seen := 0; var due := -1.0; var total := 0.0
		var from := int(OS.get_environment("FROM"))
		while is_instance_valid(cs) and cs.idx < cs.cuts.size():
			if cs.idx < from or (OS.get_environment("ONLY") != "" and not (str(cs.idx) in OS.get_environment("ONLY").split(","))): total += cs.dur; cs._next(); await get_tree().process_frame; continue
			if OS.get_environment("TAP") != "":          # 계속 눌러 넘기기: 말이 하나씩 나오고 끝까지 가는지
				await _frames(3)
				if is_instance_valid(cs):
					var bi: int = cs.idx; var np0 := 0
					for x in cs.shown: np0 += 1 if x.placed else 0
					if bi != last: last = bi; seen = 0
					if snd.cur_music != str(get_meta("mlog", "")): set_meta("mlog", snd.cur_music); print("MUSIC %02d %s" % [bi, snd.cur_music])
					cs._tap(); seen += 1
					if is_instance_valid(cs) and cs.idx != bi: print("TAP %02d 번 누름=%d 나온 말=%d/%d" % [bi, seen, np0, cs.cuts[bi].lines.filter(func(l): return l[0] != "w").size()])
				continue
			if cs.idx != last:
				last = cs.idx; seen = 0; due = -1.0; total += cs.dur
				print("CUT %02d dur=%.1f %s %s" % [last, cs.dur, cs.cur_map, cs.line_t])
			var np := 0
			for x in cs.shown:
				if x.placed: np += 1
			if np > seen: seen = np; due = cs.t_cut + .5
			var ev := float(OS.get_environment("EVERY"))      # EVERY=.5 → 0.5초마다 한 장(움직임 확인용)
			if ev > 0.0:
				var en := int(cs.t_cut / ev)
				if en != int(cs.get_meta("en", -1)): cs.set_meta("en", en); await _snap("e%02d_%02d" % [last, en])
				await get_tree().process_frame; continue
			if due > 0.0 and cs.t_cut >= due:
				due = -1.0; var nm := "c%02d_%d" % [last, seen]
				await _snap(nm)
				if is_instance_valid(cs): cs.audit(nm)
			elif cs.t_cut >= cs.dur - .42 and seen < 90: seen = 99; await _snap("c%02d_z" % last)
			await get_tree().process_frame
		print("CUT total=", total)
		print("FLOW cutscene done sec=", (Time.get_ticks_msec() - t0) / 1000.0)
		if OS.get_environment("CUTONLY") != "": get_tree().quit(); return
		await _frames(20); await _snap("f1_intro0"); ui.audit_overflow("f1")
		print("FLOW state=", game.G.state, " ui=", ui.cur)
		ui.intro_page = 2; ui._render_intro(); await _frames(20)
		for le in ui.box.find_children("*", "", true, false):
			if le is HangulPad: (le as HangulPad).set_text("세린")
		await _frames(5); await _snap("f3_name"); ui.audit_overflow("f3")
		var ok_b: Button = null
		for b in ui.box.find_children("*", "Button", true, false):
			if b.text == "이 이름으로 할게요": ok_b = b
		ok_b.pressed.emit(); await _frames(30); await _snap("f4_town"); ui.audit_overflow("f4")
		print("FLOW name=", game.P.get("name", "?"))
		print("FLOW after name state=", game.G.state, " tut=", game.P.tut)
		var gd = null
		for n in game.G.npcs:
			if n.id == "guide": gd = n
		game.P.x = gd.x + 40; game.P.y = gd.y + 70; await _frames(20); await _snap("f5_near_lumen")
		ui.open_talk(gd); await _frames(5); await _snap("f6_talk"); ui.audit_overflow("f6")
		for tp in range(1, 4):
			ui.talk_page = tp; ui._render_talk(); await _frames(5); await _snap("f7_talk%d" % tp); ui.audit_overflow("f7_%d" % tp)
		for b in ui.box.find_children("*", "Button", true, false):
			if b.text == "볼트 고르기": b.pressed.emit()
		await _frames(10); await _snap("f8_pick"); ui.audit_overflow("f8")
		ui.hide_all(); game.P.prim["arcane"] = 1; game.P.active = "arcane"; game.P.rp["prim:arcane"] = 1; game.recalc(); game.P.tut = 2; game.set_state("play"); hud.build_buttons()
		game.tip("매직 볼트! 좋아. 이제 정문으로 나가 야외 수업에 가자", 6.0)
		game.P.x = game.mg.gate.x; game.P.y = game.mg.gate.y + 200; await _frames(30); await _snap("f9_gate")
		game.enter_tower(); await _frames(40); await _snap("f10_field")
		# 첫 필드에서 잠깐 싸워 보기(모션·타격·팁 확인)
		for k in 4:
			await _fight(90); await _snap("f11_fight%d" % k)
		await _frames(5); ui.audit_overflow("f11")
		print("FLOW end state=", game.G.state, " floor=", game.G.floor, " tut=", game.P.tut)
		get_tree().quit(); return
	if OS.get_environment("SKONLY") != "":
		ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); hud.build_buttons(); game.set_state("play"); await _frames(20)
		game.P.lv = 14; game.P.sp = 3; game.recalc()
		for t in ["storm"]:
			ui.sk_tab = t; ui.sk_sel = ""; ui.hide_all(); ui.open_tab("magic"); await _frames(4); await _snap("s_%s" % t); ui.audit_overflow("s_" + t)
		ui.hide_all(); ui.open_sand(); await _frames(4); await _snap("s_sand"); ui.audit_overflow("s_sand")
		ui.hide_all(); game.set_state("play"); game.G.portal = {x = game.P.x + 90, y = game.P.y - 10, born = -9.0}; game.place_portal(); await _frames(30); await _snap("s_portal")
		game.G.floor = 1; game.gen_floor(); game.set_state("play"); await _frames(20)
		game.G.portal = {x = game.P.x - 70, y = game.P.y, resume = 1, way = true, born = -9.0}; game.place_portal(); await _frames(30); await _snap("s_portal_field")
		for c in game.G.chests:
			game.P.x = c.x - 70; game.P.y = c.y + 60; game.mg.reveal(game.P.x, game.P.y); game.mg.dirty = true; await _frames(20); await _snap("s_chest_" + String(c.get("kind", "x")))
		game.P.x = game.mg.start.x; game.P.y = game.mg.start.y; await _frames(5)
		game.G.portal = null; game.G.sb = {god = true, mana = true, nocd = true, still = true}
		game.P.rp["prim:storm"] = 5; game.P.active = "storm"; game.recalc(); hud.build_buttons()
		for i in 4: game.spawn_enemy("s_slime", game.P.x + 120 + i * 40, game.P.y - 20 + (i % 2) * 40)
		game.P.face = 0.0
		test_inp = {mx = 0.0, my = 0.0, firing = true, ang = 0.0}
		await _frames(25)
		await _snap("s_storm_fight")
		get_tree().quit(); return
	if OS.get_environment("HUDONLY") != "":
		ui.hide_all(); game.next_mode = "tower"; game.new_game("norm"); hud.build_buttons(); game.G.floor = 3; game.gen_floor(); game.G.pendingLv = 0; game.set_state("play"); await _frames(40); await _snap("u12_hud"); ui.audit_overflow("u12_hud"); get_tree().quit(); return
	ui.open_modes(); await _frames(3); await _snap("u1_modes"); ui.audit_overflow("u1_modes")
	ui.open_mode_menu("rpg"); await _frames(3); await _snap("u1b_menu"); ui.audit_overflow("u1b_menu")
	ui.open_grave_lobby(); await _frames(3); await _snap("u2_grave"); ui.audit_overflow("u2_grave")
	ui.hide_all(); game.next_mode = "tower"; game.new_game("norm"); game.P.prim.fire = 3; game.P.active = "fire"; game.recalc(); hud.build_buttons(); await _frames(6)
	ui.open_pause(); await _frames(3); await _snap("u3_pause"); ui.audit_overflow("u3_pause")
	ui.open_tab("settings"); await _frames(3); await _snap("u4_settings"); ui.audit_overflow("u4_settings")
	ui.open_tab("stats"); await _frames(3); await _snap("u5_stats"); ui.audit_overflow("u5_stats")
	ui.hide_all(); game.G.pendingLv = 1; game.set_state("levelup"); ui.open_level(); await _frames(6); await _snap("u6_level"); ui.audit_overflow("u6_level")
	ui.hide_all(); game.set_state("play"); ui.open_talk(game.G.npcs[1]); await _frames(4); await _snap("u7_shop"); ui.audit_overflow("u7_shop")
	# 가방·마법·기록·대화·전투 화면·지도·끝 화면
	for rr in ["normal", "magic", "rare", "unique", "rare", "magic", "normal", "set"]:
		var it = game.make_item(rr, 12); if it != null and not it.is_empty(): game.P.bag.append(it)
	ui.hide_all(); ui.open_tab("bag"); await _frames(4); await _snap("u8_bag"); ui.audit_overflow("u8_bag")
	ui.bag_sel = {from = "bag", i = 0}; ui._render_bag(); await _frames(4); await _snap("u8b_pop"); ui.audit_overflow("u8b_pop")
	ui.hide_all(); ui.open_tab("magic"); await _frames(4); await _snap("u9_magic"); ui.audit_overflow("u9_magic")
	ui.hide_all(); ui.open_tab("record"); await _frames(4); await _snap("u10_record"); ui.audit_overflow("u10_record")
	ui.hide_all(); game.set_state("play"); ui.open_talk(game.G.npcs[0]); await _frames(4); await _snap("u11_talk"); ui.audit_overflow("u11_talk")
	ui.hide_all(); game.set_state("play"); ui.open_talk(game.G.npcs[2]); await _frames(4); await _snap("u11b_smith"); ui.audit_overflow("u11b_smith")
	ui.hide_all(); ui.open_slots(false); await _frames(4); await _snap("u15_slots"); ui.audit_overflow("u15_slots")
	game.G.pendingLv = 0; ui.hide_all(); game.set_state("play"); ui.open_gate(); await _frames(4); await _snap("u16_gate"); ui.audit_overflow("u16_gate")
	ui.hide_all(); ui.open_first(); await _frames(4); await _snap("u17_first"); ui.audit_overflow("u17_first")
	ui.hide_all(); ui._open_first_magic("세린"); await _frames(4); await _snap("u17b_magic"); ui.audit_overflow("u17b_magic")
	game.next_mode = "rpg"; game.new_game("norm"); await _frames(4); game.G.floor = 9; game.gen_floor(); game.end_win = false; ui.hide_all(); ui.open_end(); await _frames(4); await _snap("u18_dead"); ui.audit_overflow("u18_dead")
	game.G.floor = 3; game.gen_floor(); game.G.pendingLv = 0; ui.hide_all(); game.set_state("play"); ui.open_map(); await _frames(4); await _snap("u19_map"); ui.audit_overflow("u17_first")
	game.G.pendingLv = 0; ui.hide_all(); game.set_state("play"); ui.open_end(); await _frames(6); await _snap("u18_end"); ui.audit_overflow("u18_end")
	ui.hide_all(); game.set_state("play"); game.G.floor = 3; game.gen_floor(); game.G.pendingLv = 0; ui.hide_all(); game.set_state("play"); await _frames(40); await _snap("u12_hud"); ui.audit_overflow("u12_hud")
	ui.open_map(); await _frames(4); await _snap("u13_map"); ui.audit_overflow("u13_map")
	ui.hide_all(); game.set_state("play"); game.P.hp = 0; await _frames(60); await _snap("u14_end"); ui.audit_overflow("u14_end")
	get_tree().quit()

# 탑 모드 층마다 시작방·먼 방 찍기(개발용): --towershot --samples=DIR (AREAS="1,5,9")
func _run_towershot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true; await _frames(10); game.no_save = true
	ui.hide_all(); game.next_mode = "tower"; game.new_game("norm"); await _frames(5); var P = game.P; var G = game.G
	P.prim["fire"] = 1; P.active = "fire"; P.tut = 99; game.recalc(); hud.build_buttons()
	for a in OS.get_environment("AREAS").split(","):
		var f := int(a); seed(31 + f); G.floor = f; G.cleared = []; G.fcache = {}; game.gen_floor(); ui.hide_all(); game.set_state("play"); G.sb = {god = true, mana = true, nocd = true, still = true}
		if OS.has_environment("TERR") and f < D.ROOF:      # 바깥 테라스
			if game.mg.door == null: game.mg.door = {x = P.x, y = P.y, dir = ["n", "s", "e", "w"][f % 4]}
			game.enter_terrace("fight"); await _frames(2); game.set_state("play")
		var mg = game.mg; var pts: Array = [Vector2(P.x, P.y)]; var rs: Array = mg.rooms.duplicate(); rs.sort_custom(func(x, y): return x.w * x.h > y.w * y.h)
		for r in rs:
			if pts.size() < 4 and pts.all(func(q): return q.distance_to(Vector2(r.cx, r.cy)) > 200): pts.append(Vector2(r.cx, r.cy + 20))
		if OS.has_environment("CHECK"):      # 막힌 방·계단만 확인
			mg.build_flow(P.x, P.y); var bad: Array = []
			for r in mg.rooms:
				var okr := false
				for j in range(r.y, r.y + r.h):
					for i in range(r.x, r.x + r.w): okr = okr or mg.flow[j * mg.MW + i] > 0
				if not okr: bad.append("방")
			if mg.stairs != null and mg.flow[int((mg.stairs.y + 30) / 32.0) * mg.MW + int(mg.stairs.x / 32.0)] < 0: bad.append("계단")
			if mg.hits(P.x, P.y, 9.0): bad.append("시작자리")
			var eb := 0
			for e in G.enemies: eb += int(mg.hits(e.x, e.y, 6.0))
			print("CHK ", f, " ", mg.sset, " ", bad, " 낀몹 ", eb); continue
		print("TOWER ", f, " 방 ", mg.rooms.size(), " 테라스 ", mg.terrace, " 테마 ", rs.map(func(r): return r.get("theme", "-")))
		for i in pts.size():
			P.x = pts[i].x; P.y = pts[i].y; mg.reveal(P.x, P.y); mg.build_flow(P.x, P.y); G.banner.t = 0.0; await _frames(14); await _snap("w%03d_%d" % [f, i])
	get_tree().quit()
# 몬스터 밸런스(개발용): 종류마다 셋이 달려들 때 ① 가만히 맞는 피해 ② 보고 피할 때 피해를 60·30·20프레임에서 재고, 볼트 연사도 비교
func _bal_run(t: String, dt: float, dodge: bool) -> Array:
	var G = game.G; var P = game.P; seed(7); G.enemies = []; G.eshots = []; G.zones = []; G.fx = []; P.poisonT = 0.0; P.poisonDps = 0.0; P.slowT = 0.0; P.inv = 0.0
	var c0: Vector2 = _bal_c; P.x = c0.x; P.y = c0.y; P.vx = 0.0; P.vy = 0.0; P.hp = P.maxhp
	for i in (1 if dodge else _bal_n):
		var a := i * TAU / maxf(3.0, _bal_n) + .4; var e: Dictionary = game.spawn_enemy(t, c0.x + cos(a) * 110, c0.y + sin(a) * 110); e.aggro = true; e.hp = 1e9; e.max = 1e9
	var tt := 0.0; var sum := 0.0; var hits := 0; var react := 0.0; var keep := 0.0
	while tt < 20.0:
		game.inp.firing = false; game.inp.mx = 0.0; game.inp.my = 0.0
		if dodge:      # 사람: 휘두르기 시작을 0.2초 뒤에 알아채고 반대로 뜀, 아니면 가운데로 돌아옴
			var w := Vector2.ZERO
			for e in G.enemies:
				if e.get("windT", 0.0) > 0 and float(e.get("windMax", .22)) - e.windT > .2: w += (Vector2(P.x, P.y) - Vector2(e.x, e.y)).normalized()
			if w.length() > .1: react = .35; _bal_mv = w.normalized()
			react -= dt
			var mv: Vector2 = _bal_mv if react > 0 else ((c0 - Vector2(P.x, P.y)) / 60.0).limit_length(.6)
			game.inp.mx = mv.x; game.inp.my = mv.y
		P.hp = P.maxhp; game.update(dt); tt += dt
		if P.hp < P.maxhp - .5: hits += 1
		sum += maxf(0.0, P.maxhp - P.hp); G.state = "play"
	return [sum / 20.0 / P.maxhp * 100.0, hits]
var _bal_n := 3
var _bal_c := Vector2.ZERO
var _bal_mv := Vector2.ZERO
func _run_baltest() -> void:
	await _frames(5); game.no_save = true; ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); game.set_state("play"); var P = game.P; var G = game.G
	P.tut = 99; P.lv = 10; P.prim["arcane"] = 1; P.active = "arcane"; game.recalc(); G.floor = 22; game.gen_floor(); G.sev = []; G.mis = null
	_bal_c = game.mg.reach_snap(game.mg.start, game.mg.start + Vector2(500, 0)); G.chests = []
	var seen := {}
	for k in D.STORY_POOL:
		for t in D.STORY_POOL[k]: seen[t] = true
	for t in seen:
		var o: Array = []
		for nn in [3, 6, 10]: _bal_n = nn; o.append(_bal_run(t, 1.0 / 30, false)[0])
		var dg: Array = _bal_run(t, 1.0 / 60, true); var d2: Array = _bal_run(t, 1.0 / 20, true)
		print("BAL %-12s 무리3·6·10 %5.1f %5.1f %5.1f | 피하기 %5.1f %5.1f | %s" % [t, o[0], o[1], o[2], dg[0], d2[0], D.MONSTERS[t].name])
	for dt in [1.0 / 60, 1.0 / 30, 1.0 / 20]:
		G.enemies = []; P.mp = 1e6; P.maxmp = 1e6; var n0 := 0; var tt := 0.0; var ids := {}
		while tt < 20.0:
			game.inp.firing = true; game.inp.ang = 0.0; P.mp = 1e6; game.update(dt); tt += dt
			for q in G.shots: ids[q.get("id", str(q.get("born", 0)))] = 1
		print("FIRE ", 1.0 / dt, " ", ids.size(), " keys ", (G.shots[0].keys() if G.shots.size() else []))
	get_tree().quit()
# 이야기 대사 점검(개발용): 마을 단계별 말 걸기 + 모든 구역 진입·목표·보스 대사가 띠에 들어가는지
# 1-1 앞부분 시험(개발용): 아침 광장 → 등굣길 → 수업 → 습격 → 토비
func _run_lesson() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); await _frames(10); game.no_save = true; hud.touch_ui = true; seed(int(OS.get_environment("SEED")))
	ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); await _frames(5); var P = game.P; var G = game.G; var quick: bool = OS.get_environment("QUICK") != ""
	P.name = "세린"; P.tut = 1; ui.hide_all(); game.set_state("play"); hud.build_buttons(); await _frames(20)
	if not quick:
		await _snap("a1_town"); ui.audit_overflow("a1")
		for n in G.npcs:
			P.x = n.x + 26; P.y = n.y + 40; await _frames(12); ui.open_talk(n); await _frames(4); ui.audit_overflow("a2_" + n.id)
			if n.id in ["guide", "v0", "v2"]:
				await _snap("a2_" + n.id)
				if n.id == "guide":
					for tp in [1, 2, 3]: ui.talk_page = tp; ui._render_talk(); await _frames(3); ui.audit_overflow("a2g%d" % tp); await _snap("a2_guide%d" % tp)
			ui.close_talk()
	P.prim["arcane"] = 1; P.active = "arcane"; P.rp["prim:arcane"] = 1; P.tut = 2; game.recalc(); hud.build_buttons(); hud.say_q = []; hud.say_t = 0.0
	game.enter_tower(); ui.hide_all(); game.set_state("play")
	print("LS step=", G.ls.step if G.ls != null else -1, " c=", G.ls.c if G.ls != null else "-", " start=", game.mg.start, " toby=", G.ls.hold.sev.filter(func(e): return e.get("toby", false)).map(func(e): return Vector2(e.x, e.y).distance_to(G.ls.c)) if G.ls != null else [])
	var t := 0.0; var rp := 0.0; var last := -1; var nx := 2.0; var n_ := 0; var hurt := 0.0; var ph: float = P.hp; var deaths := 0; var ended := -1.0
	while t < 200.0:
		var s = G.ls; var goal := Vector2(P.x, P.y); var fire_ := false; var ang := 0.0; var mv := Vector2.ZERO
		if s != null and int(s.step) != last: last = int(s.step); print("LS t=%.1f step=%d hp=%d lv=%d" % [t, last, int(P.hp), P.lv]); nx = minf(nx, t + 1.2)
		if s != null and int(s.step) in [0, 5]: goal = s.c
		elif s != null and int(s.step) == 1:
			goal = (s.c as Vector2) + Vector2(0, 30)
			for d in s.dum:
				if not d.hit and s.t < 16.0: fire_ = true; ang = atan2(d.y - 10 - P.y, d.x - P.x); break
		elif s == null or int(s.step) == 4:
			var near = game.nearest_enemy(P.x, P.y, 330, true, null)
			if s == null:
				if ended < 0: ended = t; print("LS end t=%.1f hp=%d lv=%d 적 %d" % [t, int(P.hp), P.lv, G.enemies.size()]); nx = t + 1.0
				var m = game._lesson_marker()
				if m == null: print("LS 토비 구함 t=%.1f" % t); await _frames(60); await _snap("z_toby"); break
				goal = m
			if near != null:
				fire_ = true; ang = atan2(near.y - P.y, near.x - P.x); var nd := Game.hyp(near.x - P.x, near.y - P.y)
				if nd < 120 and fmod(t, 8.0) < 4.5: mv = (Vector2(P.x, P.y) - Vector2(near.x, near.y)).normalized() * .8
		rp -= get_process_delta_time()
		if mv == Vector2.ZERO and goal.distance_to(Vector2(P.x, P.y)) > 24.0:
			if rp <= 0: _sim_bfs(goal); rp = .5
			mv = _sim_dir(P)
		test_inp = {mx = mv.x, my = mv.y, firing = fire_, ang = ang}
		await get_tree().process_frame; t += get_process_delta_time()
		if P.hp < ph: hurt += ph - P.hp
		ph = P.hp
		if P.hp < P.maxhp * .35 and int(P.pot.pothp) > 0: game.use_pot("pothp")
		if G.state != "play": print("LS state=", G.state, " t=", t); deaths += 1; break
		if t >= nx and not quick: nx = t + 3.0; n_ += 1; await _snap("b%02d_s%d" % [n_, last if s != null else 9])
	if t >= 200.0 and game._lesson_marker() != null:
		var tm: Vector2 = game._lesson_marker(); game.mg.build_flow(P.x, P.y); print("LS 멈춤 P=", Vector2(P.x, P.y), " 토비=", tm, " 걸음=", game.mg.flow[int(tm.y / 32) * game.mg.MW + int(tm.x / 32)], " 부딪힘=", game.mg.hits(tm.x, tm.y, 8), " 이음=", game.mg.reach_snap(Vector2(P.x, P.y), tm))
	print("LS done t=%.1f hurt=%d 물약 %d 죽음 %d" % [t, int(hurt), int(P.pot.pothp), deaths]); get_tree().quit()
func _run_storysay() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); await _frames(10); game.no_save = true; hud.touch_ui = true
	ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); await _frames(5); var P = game.P; var G = game.G
	P.name = "아리아"; P.tut = 99; P.maxhp = 99999; P.prim["arcane"] = 1; P.active = "arcane"; game.recalc(); hud.build_buttons()
	for st in [0, 4, 9]:
		for f in range(1, D.story_n() + 1):
			if D.story_area(f).ch == st: G.resume = f; break
		game.go_town(false); ui.hide_all(); game.set_state("play"); await _frames(20)
		print("STAGE ", st, " -> ", game.story_stage(), " ", G.npcs.map(func(n): return n.name))
		for n in G.npcs:
			if n.id in ["shop", "smith"]: continue
			P.x = n.x + 26; P.y = n.y + 30; await _frames(8); ui.open_talk(n); await _frames(4); ui.audit_overflow("t%d_%s" % [st, n.id])
			if n.id in ["guide", "v0", "v2", "v3"]: await _snap("t%d_%s" % [st, n.id])
			ui.close_talk()
		var sm = G.npcs[1]; P.x = sm.x; P.y = sm.y + 60; hud.say_q = []; hud.say_t = 0.0; G.talkSeen.erase("st:pass:shop:%d" % (0 if st == 0 else (3 if st == 4 else 9))); await get_tree().create_timer(2.0).timeout; await _snap("p%d" % st)
	for id in [1, 2]:
		ui.open_talk(G.npcs[id]); await _frames(6); await _snap("trade%d" % id); ui.close_talk()
	ui.open_bag(); await _frames(8); await _snap("bag"); ui.close_bag()
	# 부탁: 단계마다 맡기 → 세기 → 보고까지
	P.bagMax = 60; G.gold = 500
	for sg in range(1, 10):
		for f in range(1, D.story_n() + 1):
			if D.story_area(f).ch == sg: G.resume = f; break
		game.go_town(false); ui.hide_all(); game.set_state("play")
		for t in 3:
			for n in G.npcs:
				var q: Dictionary = game.q_of(n.name)
				if q.is_empty(): continue
				var nm: String = "q%d_%s" % [sg, q.id]
				if sg in [1, 6] and t == 0: P.x = n.x + 26; P.y = n.y + 60; await _frames(6); await _snap(nm + "_0")
				ui.open_talk(n); await _frames(3); ui.audit_overflow(nm); ui.talk_page = 9; ui._render_talk(); await _frames(3)
				if sg in [1, 6] and t == 0: await _snap(nm + "_1")
				ui.close_talk()
				if game.q_state(q.id) == 0: game.q_accept(q)
				if q.k != "pay":
					for i in int(q.n): game.q_kill({type = String(q.get("t", "s_slime")), name = String(q.get("t", "")), isBoss = q.k == "boss", elite = q.k == "elite"})
				var g0: int = G.gold
				if sg == 1 and t == 0: await _snap(nm + "_2")
				if sg == 6 and t == 0: ui.open_tab("record"); await _frames(8); await _snap("journal_mid"); ui.close_bag()
				game.q_finish(q); print("QUEST ", sg, " ", q.name, " st=", game.q_state(q.id), " 금화 ", g0, "→", G.gold, " 가방 ", P.bag.size(), " 돌 ", P.get("stones", 0))
	# 실제 필드에서 잡아 세기 + 저장 뒤에도 남는지
	P.quest = {}; game.q_accept(Story.QUEST[0]); G.floor = 4; G.resume = 4; G.cleared = []; G.fcache = {}; game.gen_floor()
	for i in 6: game.kill_enemy(game.spawn_enemy("s_slime", P.x + 40, P.y))
	game.kill_enemy(game.spawn_enemy("s_sock", P.x + 40, P.y)); P.quest = JSON.parse_string(JSON.stringify(P.quest))
	print("REAL ", game.q_count(Story.QUEST[0]), " st=", game.q_state("q_slime")); await _frames(20); await _snap("q_field")
	for i in 4: game.kill_enemy(game.spawn_enemy("s_slime", P.x + 40, P.y))
	print("REAL2 ", game.q_count(Story.QUEST[0]), " st=", game.q_state("q_slime"))
	var js: String = JSON.stringify(P.quest); print("QSAVE ", js.length()); ui.open_tab("record"); await _frames(8); await _snap("journal"); ui.audit_overflow("journal"); ui.diary_p = 2; ui.open_tab("record"); await _frames(6); ui.audit_overflow("journal2"); await _snap("journal2"); ui.close_bag()
	for f in range(1, D.story_n() + 1):
		if OS.get_environment("TOWNONLY") != "": break
		if OS.get_environment("FL") != "" and not str(f) in OS.get_environment("FL").split(","): continue
		var a: Dictionary = D.story_area(f); G.floor = f; G.resume = f; G.cleared = []; G.fcache = {}; hud.say_q = []; hud.say_t = 0.0; game.gen_floor(); P.maxhp = 99999; P.hp = 99999
		var b = null
		for e in G.enemies:
			if e.isBoss: b = e
		G.enemies = [b] if b != null else []
		await get_tree().create_timer(1.9).timeout
		var nq: int = hud.say_q.size() + (1 if hud.say_t > 0 else 0)
		var toby: int = G.sev.filter(func(e): return e.get("toby", false)).size()
		if f in [3, 7, 11, 39]: await _snap("a%02d" % f)
		if b != null: b.hp = 1.0; game.kill_enemy(b)
		elif G.mis != null: game._mis_done()
		await get_tree().create_timer(1.0).timeout
		print("SAY ", f, " ", a.name, " 진입 ", nq, " 뒤 ", hud.say_q.size(), " 토비 ", toby, " 보스 ", b.name if b != null else "-")
	# 띠 글자가 두 줄 안에 드는지: 모든 말을 한 번씩 얹어 봄
	var worst := 0
	for tb in [Story.AREA, Story.WIN, Story.DONE, {t = Story.TOBY}]:
		for k in tb:
			for l in tb[k]:
				hud._say_set(l[0], String(l[1]).replace("{이름}", "아리아"), hud.get_viewport().get_visible_rect().size, hud.inset()); await _frames(1)
				var n: int = hud.say_l.get_line_count(); worst = maxi(worst, n)
				if n > 2: print("LONG ", k, " ", n, " ", l[1])
	print("WORST ", worst); get_tree().quit()
# 묘지(본야드) 모드 여기저기(개발용): --samples=DIR --graveshot
func _run_graveshot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10)
	for mp in [0, 1, 2]:
		if OS.get_environment("GMAP") != "" and OS.get_environment("GMAP") != str(mp): continue
		grave_start({map = mp, diff = 1, char = "lucre", perks = []}); game.G.sb = {god = true, mana = true, nocd = true, still = false}
		await _frames(60)
		var P = game.P; var mg = game.mg; var n := 0
		if OS.get_environment("GWAVE") != "":   # 개발용: 해당 웨이브 몬스터와 맵 보스만 확인
			for wv in [int(OS.get_environment("GWAVE")), 10]:
				for e in game.G.enemies: e.dead = true
				game.G.grave.wave = wv - 1; game._grave_next_wave()
				for i in 360: await get_tree().process_frame
				game.G.pendingLv = 0; ui.hide_all(); game.set_state("play"); await _frames(5); await _snap("gw%d_w%02d" % [mp, wv])
				var names := {}
				for e in game.G.enemies:
					if not e.dead: names[e.get("name", D.MONSTERS[e.type].name)] = true
				print("GW map=", mp, " wave=", wv, " ", names.keys())
			continue
		if OS.get_environment("GPTS") != "":      # GPTS=이름:x,y;… 정한 칸만 찍기
			for q in OS.get_environment("GPTS").split(";"):
				var nm: String = q.get_slice(":", 0); var xy: PackedStringArray = q.get_slice(":", 1).split(",")
				for e in game.G.enemies: e.dead = true
				P.x = float(xy[0]) * 32; P.y = float(xy[1]) * 32; game.G.pendingLv = 0; ui.hide_all(); game.set_state("play")
				await _frames(14); await _snap("gp%d_%s" % [mp, nm])
			continue
		for fy in [.25, .5, .75]:
			for fx in [.25, .5, .75]:
				var x: float = mg.MW * 32 * fx; var y: float = mg.MH * 32 * fy
				if mg.hits(x, y, 12): continue
				P.x = x; P.y = y; game.G.pendingLv = 0; ui.hide_all(); game.set_state("play")
				await _frames(30); await _snap("gr%d_%02d" % [mp, n]); n += 1
		for i in 600: await get_tree().process_frame
		game.G.pendingLv = 0; ui.hide_all(); game.set_state("play"); await _frames(5); await _snap("gr%d_fight" % mp)
	get_tree().quit()

# 마을(모드별): --samples=DIR --townshot
func _run_townshot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10)
	var mds: Array = ["tower", "rpg", "grave"]
	if OS.get_environment("TMODES") != "": mds = OS.get_environment("TMODES").split(",")
	for md in mds:
		ui.hide_all()
		if md == "grave": game.start_grave_town()
		else: game.next_mode = md; game.new_game("norm")
		hud.build_buttons(); game.set_state("play"); await _frames(40)
		var t = game.mg.town; var P = game.P
		print("TOWN ", md, " size ", game.mg.MW, "x", game.mg.MH, " gate ", game.mg.gate, " npcs ", game.G.npcs.size())
		await _snap("t_%s_start" % md)
		for nm in ["n", "e", "s"]:
			var ep: Vector2 = t.exits[nm]
			var off: Vector2 = {n = Vector2(0, 150), e = Vector2(-200, 0), s = Vector2(0, -170)}[nm]
			P.x = ep.x + off.x; P.y = ep.y + off.y; game.set_state("play"); await _frames(20); await _snap("t_%s_%s" % [md, nm])
		for q in [t.shop + Vector2(0, 80), t.smith + Vector2(0, 90), t.guide + Vector2(0, 70)]:
			P.x = q.x; P.y = q.y; await _frames(20); await _snap("t_%s_%d" % [md, int(q.x)])
		var ni := 0
		for n in game.G.npcs:
			P.x = n.x + 50; P.y = n.y + 60; await _frames(16); await _snap("t_%s_npc%d" % [md, ni]); ni += 1
	get_tree().quit()

func _run_gravetest() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10); ui.open_grave_lobby(); await _frames(4); await _snap("g0_lobby")
	grave_start({map = 0, diff = 1, char = "lucre", perks = ["life", "ring", "sec"]}); game.G.sb = {god = true, mana = true, nocd = true, still = false}
	for i in 300: await get_tree().process_frame
	await _snap("g1_play"); print("GRAVE w=", game.G.grave.wave, " left=", game.G.grave.left, " st=", game.G.grave.state)
	for e in game.G.enemies: e.dead = true
	game.G.grave.left = 0
	for i in 200: await get_tree().process_frame
	print("GRAVE w=", game.G.grave.wave, " st=", game.G.grave.state)
	game.G.grave.wave = 4; game.G.grave.state = "break"; game.G.grave.t = 0.1
	for i in 120: await get_tree().process_frame
	await _snap("g2_boss"); print("GRAVE w=", game.G.grave.wave, " floor=", game.G.floor, " boss=", game.G.bossMax)
	game.G.grave.wave = 16; game.G.sb = null; game.P.hp = 1; game.P.inv = 0.0; game.hurt_player(999.0)
	await _frames(30); await _snap("g3_end")
	print("REC ", Game.grave_rec())
	get_tree().quit()

func _run_samples() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir)
	hud.touch_ui = true
	await _frames(20); await _snap("1_title")
	ui.hide_all(); game.new_game("norm"); game.G.sb = {god = true, mana = true, nocd = true, still = false}
	var P = game.P
	P.prim.fire = 3; P.prim.arcane = 2; P.active = "fire"
	P.sec.ward = 1; P.secOrder.append("ward"); P.sec.nova = 1; P.secOrder.append("nova")
	P.lv = 6; P.next = Game.xp_need(6); game.recalc()
	for r in ["rare", "unique", "set", "magic", "normal"]: P.bag.append(game.make_item(r, 3))
	game.G.gold = 26000; P.stones = 6
	P.eq.amulet = game.make_item("set", 4, "amulet"); P.eq.boots = game.make_item("set", 4, "boots"); P.eq.weapon = game.make_item("unique", 4, "staff"); P.eq.weapon.enh = 3
	P.eq.gloves = game.make_item("rare", 4, "gloves"); game.recalc()
	hud.build_buttons()
	await _frames(10)
	P.x = game.G.npcs[0].x + 40; P.y = game.G.npcs[0].y + 30
	await _frames(12); await _snap("2_town")
	var fo = game.mg.town.fountain
	var kp := Vector2(P.x, P.y); P.x = fo.x; P.y = fo.y + 120; await _frames(8); await _snap("2c_fountain"); P.x = kp.x; P.y = kp.y
	var gx = game.mg.gate
	if gx != null:
		var keep_p := Vector2(P.x, P.y); P.x = gx.x; P.y = gx.y + 170; await _frames(10); await _snap("2b_gate"); P.x = keep_p.x; P.y = keep_p.y
	ui.open_talk(game.G.npcs[1]); await _frames(4); await _snap("3_shop"); ui.close_talk()
	P.x = game.G.npcs[2].x + 30; P.y = game.G.npcs[2].y + 40; await _frames(10); await _snap("3a_smith")
	ui.open_talk(game.G.npcs[2]); ui.enh_sel = ui._enh_items()[0]; ui._render_enhance(); await _frames(4); await _snap("3b_enhance"); ui.close_talk()
	ui.open_slots(false); await _frames(4); await _snap("3c_slots"); ui.hide_all(); game.set_state("play")
	var keep = P.prim.duplicate()
	for k in P.prim.keys(): P.prim[k] = 0
	game.set_state("first"); await _frames(4); await _snap("3d_first"); ui.hide_all(); P.prim = keep; P.active = "fire"; game.set_state("play")
	game.G.resume = 1; game.enter_tower(); await _frames(3)
	var r0: Dictionary = game.mg.rooms[0]; P.x = r0.cx; P.y = r0.cy
	var n := 0
	for e in game.G.enemies:
		if n < 6:
			e.x = P.x - 150 + n * 60; e.y = P.y - 80 + (n % 2) * 50; e.aggro = true; n += 1
	game.mg.reveal(P.x, P.y); game.mg.dirty = true
	await _frames(4); game.cast_sec("ward"); await _fight(26); await _snap("4_fight")
	var el = game.spawn_elite("skel_knight", P.x + 90, P.y - 40); el.aggro = true; await _frames(6); await _snap("4b_elite")
	# 바닥 아이템 모형
	game.G.enemies = []; game.G.drops = []
	var kinds := ["gold", "gold", "pothp", "potmp", "scroll", "stone"]
	for i in kinds.size(): game.G.drops.append({id = game.nid(), x = P.x - 100 + i * 40, y = P.y + 50, kind = kinds[i], v = 10, t = 0.0, noPick = 1})
	var bases := ["staff", "wand", "sceptre", "ring", "amulet", "cloak", "gloves", "belt", "boots"]
	for i in bases.size(): game.G.drops.append({id = game.nid(), x = P.x - 160 + i * 40, y = P.y + 110, kind = "item", it = game.make_item(D.RAR_ORDER[i % 5], 5, bases[i]), t = 0.0, noPick = 1})
	await _frames(8); await _snap("4c_loot"); game.G.drops = []
	game.cast_sec("nova"); await _frames(6); await _snap("5_nova")
	game.levelup_blast(); await _frames(5); await _snap("5b_blast")
	game.G.pendingLv = 1; game.set_state("levelup"); ui.open_level(); await _frames(40); await _snap("6_levelup")
	var g0 = ui.box.get_node_or_null("lvgrid")
	if g0 and g0.get_child_count(): ui._lv_pick(g0.get_child(0).get_meta("opt"))
	await _frames(45); await _snap("6b_pick")
	# 두 번째 레벨업: 실제 터치(마우스 누름·뗌)로 카드를 골라 확인
	if g0 and g0.get_child_count(): ui._lv_confirm(g0.get_child(0).get_meta("opt"))
	await _frames(30)
	game.G.pendingLv = 1; game.set_state("levelup"); ui.open_level(); await _frames(40)
	var g1 = ui.lv_grid
	if g1 and g1.get_child_count() > 1:
		var c1: Control = g1.get_child(1); var cp: Vector2 = c1.get_viewport().get_screen_transform() * c1.get_global_rect().get_center()
		for pr in [true, false]:
			var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = pr; ev.position = cp; ev.global_position = cp
			Input.parse_input_event(ev); await _frames(2)
	await _frames(40); await _snap("6c_second_pick")
	print("LVTEST sel=", ui.lv_sel != null)
	ui.hide_all(); ui.bg.material = null; game.G.pendingLv = 0; game.set_state("play")
	ui.open_bag(); ui.bag_sel = {from = "bag", i = 2}; ui._render_bag(); await _frames(4); await _snap("7_bag"); ui.close_bag()
	ui.open_bag(); ui.bag_sel = {from = "eq", slot = "weapon"}; ui._render_bag(); await _frames(4); await _snap("7a_bag_unique"); ui.close_bag()
	# 포탈: 그 자리에 열고 → 마을 → 마을 포탈로 다시 그 자리
	game.G.enemies = []; game.use_pot("scroll"); await _frames(3); await _snap("8a0_portal_open")
	await _frames(14); await _snap("8a_portal")
	P.x = game.G.portal.x; P.y = game.G.portal.y + 30
	for k in 80:
		if game.G.floor == 0: break
		await _frames(1)
	await _frames(14); await _snap("8b_town_portal")
	P.x = game.G.portal.x; P.y = game.G.portal.y + 30
	for k in 80:
		if game.G.floor > 0: break
		await _frames(1)
	await _frames(3); await _snap("8c_back")
	game.G.killsBy = {skel = 12, zombie = 5, archer = 3}
	ui.open_tab("stats"); await _frames(4); await _snap("7b_stats")
	ui.open_tab("record"); await _frames(4); await _snap("7c_record")
	ui.open_tab("settings"); await _frames(4); await _snap("7d_settings"); ui.close_bag()
	ui.open_map(); await _frames(4); await _snap("7e_map"); ui.close_map()
	# 계단(벽을 판 자리)
	var st = game.mg.stairs
	if st != null:
		P.x = st.x + 20; P.y = st.y + 110; game.G.enemies = []
		for k in 3: game.mg.reveal(P.x, P.y - k * 60)
		game.mg.dirty = true; await _frames(8); await _snap("8_stairs")
		P.x = st.x; P.y = st.y + 40; await _frames(14); await _snap("8d_climb")
		while game.G.pull != null: await _frames(2)
		await _frames(10); await _snap("8e_arrive")
	# 테라스
	for f in range(2, 12):
		game.sand_goto(f); await _frames(2)
		if game.mg.door != null: break
	if game.mg.door != null:
		game.enter_terrace(); await _frames(10); await _snap("9_terrace")
	game.sand_goto(5); await _frames(3)
	P.y -= 120; await _fight(20); await _snap("10_boss")
	open_pause(); await _frames(4); await _snap("11_pause"); resume()
	for f in [25, 45, 65]:
		game.sand_goto(f); game.G.enemies = []; await _frames(3)
		hud.move_id = 0; hud.mo = hud.pad_pos(0) + Vector2(30, -20); hud.mc = hud.mo + Vector2(40, -10)
		await _frames(6); await _snap("12_theme_%d" % f)
	hud.move_id = -1
	get_tree().quit()

# ---------------- 소리: 장면에 맞는 배경음 · 누르는 동안 나는 소리 ----------------
# 내 발소리: 바닥에 따라 풀/돌. 싸움 소리를 가리지 않게 작게
func _outdoor() -> bool: return game.G.floor == 0 or game.mg.terrace or String(game.mg.sset).begins_with("f")
func _foot() -> void: snd.play("cs_%s%d" % ["sgrass" if _outdoor() else "smarble", randi() % 4 + 1], .26, .1)
# 둘레 소리: 마을 분수와 새, 들판, 묘지 바람, 던전 물방울, 탑의 바람
func _ambient_frame() -> void:
	var G = game.G; var n := ""; var v := .4
	if G.state in ["play", "pause", "levelup"]:
		if G.floor == 0: n = "cs_night" if game.mg.town != null and game.mg.town.get("grave", false) else "el_amb_town"
		elif G.get("grave") != null: n = "el_amb_grave"
		elif game.lesson_on(): n = "cs_birds" if int(G.ls.step) < 3 else ""
		elif game.story(): n = "cs_night" if _outdoor() else "el_amb_dungeon"
		else: n = "el_amb_tower"
		if n == "cs_night": v = .28
	if n.begins_with("el_") and not ResourceLoader.exists("res://sound/sfx/%s.ogg" % n): n = "cs_birds" if n == "el_amb_town" else ("cs_night" if n == "el_amb_grave" else ""); v = .28
	snd.amb(n, v)

func _sound_frame() -> void:
	var G = game.G
	if G == null or (ui != null and ui.get_node_or_null("cutlayer/cutscene") != null): return          # 컷신 동안은 컷신이 음악을 고름
	var id := ""
	match G.state:
		"title": id = "title"
		"dead": id = "defeat"
		"win": id = "victory"
		_:
			if G.floor == 0: id = "town"
			elif (game.mg.terrace and G.floor != D.ROOF) or G.floor == D.COW: id = "terrace"
			else:
				var boss := false
				for e in G.enemies:
					if e.isBoss and not e.dead: boss = true
				if game.lesson_on() and int(G.ls.step) < 4: id = "town" if int(G.ls.step) < 3 else ""      # 수업까지는 평화로운 음악 → 습격 직전 뚝 끊김
				elif boss: id = "final" if G.floor == D.ROOF else "boss"
				else: id = "d%d" % (D.theme(G.floor) + 1)
	snd.music(id); _ambient_frame()
	var lp := ""
	if G.state == "play" and game.inp.firing and game.P.active != null and G.floor > 0 and game.P.mp > 1:
		var k: String = game.attack_of(game.P.active).kind
		if k == "chain" or k == "beam": lp = "storm"
		elif k == "cone": lp = "frost"
	snd.loop(lp)

# 레벨업 선택 시험(개발용): 레벨업 세 번 연속, 실제 터치로 카드 고르고 "선택"
func _tap(c: Control) -> void:
	var cp: Vector2 = c.get_viewport().get_screen_transform() * c.get_global_rect().get_center()
	for pr in [true, false]:
		var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = pr; ev.position = cp; ev.global_position = cp
		Input.parse_input_event(ev); await _frames(2)

func _run_lvtest() -> void:
	await _frames(10)
	ui.hide_all(); game.new_game("norm"); game.G.sb = {god = true, mana = true, nocd = true, still = true}
	game.P.prim.arcane = 1; game.P.active = "arcane"; game.G.resume = 1; game.enter_tower(); hud.build_buttons(); await _frames(5)
	for round in 3:
		game.gain_xp((game.P.next - game.P.xp) / game.diff_d().reward + 1)
		for k in 200:
			if ui.cur == "level": break
			await _frames(1)
		await _frames(30)
		await _tap(ui.lv_grid.get_child(round % 3))
		for k in 100:
			if ui.box.get_node_or_null("lvconfirm") != null: break
			await _frames(1)
		var bar = ui.box.get_node_or_null("lvconfirm")
		print("LVTEST round ", round, " picked=", ui.lv_sel != null, " confirm=", bar != null)
		if bar == null: break
		var yes: Control = bar.get_child(1).get_child(0)
		await _tap(yes)
		for k in 100:
			if game.G.state == "play": break
			await _frames(1)
		print("LVTEST round ", round, " state=", game.G.state, " pending=", game.G.pendingLv)
		await _frames(20)
	get_tree().quit()

# 마법 효과·판매 창 빠른 확인(개발용): --samples=DIR --fxtest
func _run_fxtest() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir)
	hud.touch_ui = true
	await _frames(10)
	ui.hide_all(); game.new_game("norm"); game.G.sb = {god = true, mana = true, nocd = true, still = true}
	var P = game.P
	P.prim.fire = 3; P.prim.arcane = 2; P.prim.storm = 3; P.prim.frost = 3; P.active = "fire"; P.lv = 6; game.recalc()
	for r in ["rare", "unique", "set", "magic", "normal"]: P.bag.append(game.make_item(r, 3))
	game.G.resume = 1; game.enter_tower(); hud.build_buttons(); await _frames(3)
	var r0: Dictionary = game.mg.rooms[0]; P.x = r0.cx; P.y = r0.cy
	var n := 0
	for e in game.G.enemies:
		if n < 5:
			e.x = P.x + 260 + (n % 2) * 30; e.y = P.y - 60 + n * 30; n += 1
		else: e.x = -9999.0; e.y = -9999.0
	game.mg.reveal(P.x, P.y); game.mg.dirty = true; await _frames(6)
	test_inp = {mx = 0.0, my = 0.0, firing = true, ang = 0.0}
	await _frames(7); await _snap("f1_fireball")
	test_inp = null
	game.fire_explode(P.x + 90, P.y + 10); game.sfx.emit("boom"); await _frames(1); await _snap("f2_explode")
	await _frames(10); await _snap("f3_explode_late")
	P.active = "frost"; test_inp = {mx = 0.0, my = .8, firing = true, ang = 0.0}
	await _frames(24); await _snap("f4_frost_move")
	test_inp = {mx = 0.0, my = 0.0, firing = true, ang = -.5}; await _frames(14); await _snap("f4b_frost_turn")
	P.active = "storm"; test_inp = {mx = 0.0, my = 0.0, firing = true, ang = 0.0}
	await _frames(12); await _snap("f5_storm")
	test_inp = null; await _frames(4)
	P.sec.ward = 1; P.secOrder.append("ward"); game.cast_sec("ward"); await _frames(20); await _snap("f9_ward")
	if game.mg.door == null: game.mg.door = {x = P.x, y = P.y, found = true, alcove = false, kind = "door"}
	game.enter_terrace(); await _frames(4)
	if game.mg.door != null:
		P.x = game.mg.door.x; P.y = game.mg.door.y + 150
	await _frames(14); await _snap("f10_terrace")
	game.go_town(false); await _frames(6)
	ui.open_bag(true); await _frames(4); await _snap("f6_sell")
	ui.bag_sel = {from = "bag", i = 1}; ui._render_bag(); await _frames(4); await _snap("f7_sell_sel")
	ui._sell_ask(1); await _frames(16); await _snap("f8_sell_ask")
	print("FXTEST done"); get_tree().quit()

# 단계·괴생물 퀘스트·토끼 동산 확인(개발용): --samples=DIR --tiertest
func _run_tiertest() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir)
	hud.touch_ui = true
	await _frames(10)
	new_game("norm", 4); await _frames(5)
	var P = game.P; var G = game.G
	P.prim.fire = 5; P.prim.frost = 4; P.active = "fire"; P.lv = 40; P.next = Game.xp_need(40); game.recalc(); hud.build_buttons()
	G.talkSeen.guide = 1
	# 옥상 보스 처치 → 나이트메어 열림
	G.resume = 100; game.enter_tower(100); await _frames(6)
	for e in G.enemies:
		if e.isBoss: game.kill_enemy(e)
	await _frames(200); await _snap("t1_win")
	print("TIER after win: tier=", G.tier, " max=", G.tierMax, " state=", G.state)
	game.switch_tier(1); ui.hide_all(); hud.build_buttons(); await _frames(8); await _snap("t2_nm_town")
	game.enter_tower(1); await _frames(6)
	var hp0 := 0.0
	for e in G.enemies:
		hp0 = max(hp0, e.max)
	print("NM f1 enemies=", G.enemies.size(), " maxhp=", hp0, " lvf=", game.lvf())
	await _snap("t3_nm_f1")
	game.go_town(false); await _frames(4)
	ui.open_talk(G.npcs[0]); await _frames(4); await _snap("t4_quest")
	game.cow_talk_done("cow_q"); ui.close_talk(); print("cowQ=", G.cowQ, " cowF=", G.cowF)
	game.set_state("gate"); ui.open_gate(); await _frames(30); await _snap("t5_gate_glow"); ui.hide_all(); game.set_state("play")
	G.sb = {god = true, mana = true, nocd = true, still = false}
	game.enter_tower(G.cowF); await _frames(6)
	var rb = null
	for e in G.enemies:
		if e.get("cowq", false): rb = e
	print("quest rabbit: ", rb != null, " hp=", rb.max if rb else 0)
	if rb:
		P.x = rb.x; P.y = rb.y + 150; game.mg.reveal(P.x, P.y); game.mg.dirty = true; rb.aggro = true
		await _frames(30); await _snap("t6_rabbit_boss")
		game.kill_enemy(rb); await _frames(20); await _snap("t7_portal")
	G.sb = null
	game.go_town(false); await _frames(4)
	ui.open_talk(G.npcs[0]); await _frames(4); await _snap("t8_quest2")
	game.cow_talk_done("cow_open"); ui.close_talk(); await _frames(4)
	P.x = G.redPortal.x + 60; P.y = G.redPortal.y + 70; await _frames(20); await _snap("t9_red_portal")
	G.sb = {god = true, mana = true, nocd = true, still = false}
	game.enter_cow(); await _frames(10); await _snap("t10_cow_start")
	print("cow enemies=", G.enemies.size(), " herds=", G.herds.size())
	var h0 = G.herds[0]; P.x = h0.x + 220; P.y = h0.y + 120; await _frames(40); await _snap("t11_herd")
	var king = null
	for e in G.enemies:
		if e.type == "rabbit_king": king = e
	if king:
		P.x = king.x; P.y = king.y + 200; await _frames(30); await _snap("t12_king")
	P.active = "frost"; test_inp = {mx = 0.0, my = 0.0, firing = true, ang = -1.2}; await _frames(20); await _snap("t13_frost"); test_inp = null
	G.sb = null; game.save(); await _frames(2)
	to_title(false); await _frames(4)
	continue_game(4); await _frames(6); await _snap("t14_tierpick")
	continue_game(4, 0); await _frames(10); await _snap("t15_normal_town")
	print("after load normal: tier=", G.tier if game.G else -1, " floor=", game.G.floor, " resume=", game.G.resume, " cowQ=", game.G.cowQ)
	print("TIERTEST done"); get_tree().quit()

# 방 꾸미기 확인(개발용): --samples=DIR --roomtest
func _run_roomtest() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir)
	await _frames(10)
	new_game("norm", 4); await _frames(4)
	var P = game.P; var G = game.G
	P.prim.arcane = 2; P.active = "arcane"; G.sb = {god = true, mana = true, nocd = true, still = true}
	var seen := {}
	for f in [3, 7, 12, 16, 23, 27, 33, 38, 44, 48, 52, 57, 62, 66, 72, 77, 83, 87]:
		G.resume = f; game.enter_tower(f); await _frames(3)
		G.enemies = []
		for r in game.mg.rooms:
			var th: String = r.get("theme", "plain")
			if th == "plain" and seen.has("plain"): continue
			if seen.get(th, 0) >= 1: continue
			seen[th] = seen.get(th, 0) + 1
			P.x = r.cx; P.y = r.cy + 30; game.mg.reveal(P.x, P.y); game.mg.dirty = true
			for rr in game.mg.rooms:
				if Game.hyp(rr.cx - P.x, rr.cy - P.y) < 400: game.mg.reveal(rr.cx, rr.cy)
			await _frames(8); await _snap("r_%s_%d_f%d" % [th, seen[th], f])
		if seen.size() >= 11: break
	print("ROOMTEST done ", seen); get_tree().quit()

# 테라스 확인(개발용): --samples=DIR --terrtest
func _run_terrtest() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir)
	await _frames(10)
	new_game("norm", 4); await _frames(4)
	var P = game.P; var G = game.G
	P.prim.arcane = 2; P.active = "arcane"; G.sb = {god = true, mana = true, nocd = true, still = false}
	# 던전 쪽 문(동·서·남쪽) 찾기
	var found := 0
	for f in range(2, 40):
		G.resume = f; game.enter_tower(f); await _frames(2)
		var d = game.mg.door
		if d != null and d.get("side", "") != "" and found < 2:
			found += 1; G.enemies = []
			P.x = d.x - d.dx * 70; P.y = d.y - d.dy * 70; game.mg.reveal(P.x, P.y); game.mg.dirty = true
			await _frames(8); await _snap("t_door_%s_f%d" % [d.side, f])
		if found >= 2: break
	var evs := ["survive", "corpse", "named", "empty", "fight", "quiet"]
	var dirs := ["n", "e", "s", "w", "e", "s"]
	for i in evs.size():
		G.resume = 5; game.enter_tower(5); await _frames(2)
		var dd: Dictionary = game.mg.door if game.mg.door != null else {}
		game.mg.door = {x = P.x, y = P.y, dir = dirs[i], dx = 0.0, dy = -1.0, kind = "door"}
		game.enter_terrace(evs[i]); await _frames(4)
		var r: Dictionary = game.mg.rooms[0]
		if evs[i] == "survive":
			await _frames(200)
		else: await _frames(20)
		await _snap("t_ter_%s_%s" % [dirs[i], evs[i]])
		print("TERR ", dirs[i], " ", evs[i], " shape=", r.get("shape", ""), " size=", r.w, "x", r.h, " door=", game.mg.door.get("side", "n"))
		game.leave_terrace(); await _frames(2)
	print("TERRTEST done"); get_tree().quit()

# 마을 시작 지점에서 사방으로 걸어 보기(개발용): --movetest
func _run_movetest() -> void:
	await _frames(10)
	test_pad = {b = {}}
	for rep in 6:
		new_game("norm", 1); await _frames(8)
		await _movecheck()
	get_tree().quit()

func _movecheck() -> void:
	var P = game.P
	var mg = game.mg
	for o in mg.obst:
		if Vector2(o.x, o.y).distance_to(Vector2(P.x, P.y)) < 90: print("MOVE obst ", o)
	print("MOVE tile ", mg.at(int(P.x / 32), int(P.y / 32)), " town ", mg.town.cx, ",", mg.town.cy, " smith ", mg.town.smith, " stall ", mg.town.stall)
	print("MOVE start ", P.x, ",", P.y, " floor ", game.G.floor, " state ", game.G.state, " talk ", game.G.get("talk"))
	for d in [Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]:
		var x0: float = P.x; var y0: float = P.y
		test_pad.l = d; await _frames(40); test_pad.l = Vector2()
		print("MOVE ", d, " → ", snappedf(P.x - x0, .1), ",", snappedf(P.y - y0, .1), " state ", game.G.state)

# 컨트롤러로 창 다루기 확인(개발용): --samples=DIR --padtest
func _press(k: String) -> void:
	test_pad = {b = {k: true}}; await _frames(3)
	test_pad = {b = {}}; await _frames(3)

func _fo(tag: String) -> void:
	var f = get_viewport().gui_get_focus_owner()
	var d := "없음"
	if f != null:
		d = f.get_class()
		if f.has_meta("key"): d += " key=" + str(f.get_meta("key"))
		if f is Button: d += " '" + f.text + "'"
	print("PAD ", tag, " | cur=", ui.cur, " state=", game.G.state if game.G else "-", " focus=", d)

func _run_padtest() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir)
	await _frames(10)
	test_pad = {b = {}}; await _frames(3)
	_fo("title")
	await _press("right"); _fo("title →")
	await _press("a"); await _frames(4); _fo("new(난이도)"); await _snap("p01_new")
	await _press("b"); await _frames(4); _fo("B → title")
	new_game("norm", 4); await _frames(8)
	var P = game.P; var G = game.G
	G.talkSeen.guide = 1; G.gold = 5000
	for i in 5: P.bag.append(game.make_item(["magic", "rare", "unique", "set", "magic"][i], 5))
	game.go_town(false); await _frames(4); print("PAD npcs ", G.npcs.size())
	await _press("start"); await _frames(4); _fo("pause"); await _snap("p02_pause")
	await _press("down"); _fo("pause ↓")
	for i in 3: await _press("left")
	_fo("pause ←←← (가방에서 멈춰야)")
	await _press("a"); await _frames(6); _fo("bag (A)"); await _snap("p03_bag")
	await _press("right"); await _frames(4); _fo("bag →"); await _snap("p04_bag_hover")
	var n0: int = P.bag.size()
	await _press("a"); await _frames(6); _fo("bag A(착용)"); print("PAD bag size ", n0, " → ", P.bag.size())
	await _press("rb"); await _frames(4); _fo("RB"); await _press("rb"); await _frames(4); _fo("RB"); await _press("rb"); await _frames(4); _fo("RB settings"); await _snap("p05_settings")
	for i in 3: await _press("down")
	_fo("settings ↓↓↓"); await _press("a"); await _frames(6); _fo("settings A (같은 버튼이어야)")
	await _press("b"); await _frames(4); _fo("B → pause 로 돌아와야")
	await _press("b"); await _frames(4); _fo("B → play")
	for n in G.npcs:
		if n.id == "shop": ui.open_talk(n)
	await _frames(6); _fo("shop")
	await _press("down"); await _press("a"); await _frames(6); _fo("shop 구매 뒤(같은 자리)"); await _snap("p06_shop")
	await _press("b"); await _frames(4)
	ui.open_bag(true); await _frames(6); _fo("trade bag")
	await _press("a"); await _frames(8); _fo("판매 확인창"); await _snap("p07_sellask")
	await _press("up"); await _press("left"); _fo("확인창 ←↑ (창 안에 있어야)")
	await _press("b"); await _frames(6); _fo("B → 확인창만 닫힘")
	await _press("b"); await _frames(6); _fo("B → 가게"); await _press("b"); await _frames(4)
	G.talkSeen.erase("guide")
	for n in G.npcs:
		if n.id == "guide": ui.open_talk(n)
	await _frames(6); _fo("guide talk(다음 이어야)"); await _press("a"); await _frames(6); _fo("talk 다음 →"); await _snap("p08_talk")
	await _press("b"); await _frames(4)
	G.pendingLv = 1; game.set_state("levelup"); ui.open_level(); await _frames(60); _fo("level")
	await _press("right"); await _press("a"); await _frames(50); _fo("level 고름 → 선택"); await _snap("p09_level_confirm")
	await _press("b"); await _frames(20); _fo("B → 다시 고르기")
	ui.hide_all(); game.set_state("play")
	ui.open_sand(); await _frames(6); _fo("sand")
	for i in 6: await _press("down")
	_fo("sand ↓x6"); await _press("a"); await _frames(6); _fo("sand A(같은 칩)"); await _snap("p10_sand")
	await _press("start"); await _frames(4); _fo("start → play")
	ui.hide_all(); G.pendingLv = 0; game.set_state("play"); P.prim.fire = 2; P.active = "fire"; game.enter_tower(1)
	P.prim.storm = 1
	for k in ["ward", "nova", "blink"]:
		if not P.secOrder.has(k): P.sec[k] = 1; P.secOrder.append(k)
	hud.build_buttons(); hud.set_pad(true); await _frames(10); await _snap("p11_play_hints")
	game.set_state("pause"); ui.open_pause(); await _frames(4); await _snap("p12_pause_focus")
	test_pad = null
	get_tree().quit()

# 보스 패턴·감옥·드랍 확인(개발용): --samples=DIR --bosstest
# 스토리 보스·유니크 세기 표: 같은 구역 일반 몹과 체력·공격·속도 비교
# 배치 점검(개발용): 마을 3종 + 스토리 지역 전부에서 겹침·길 위 물건 개수
# 길 검사: 시작 자리에서 걸어서(가구에 막히지 않고) 모든 방·계단·상자·적에게 닿는지
func _run_reachtest() -> void:
	await _frames(5); var bad := 0; var n := 0; var rooms_n := 0; var mid_n := 0; var obst_n := 0
	for md in ["tower", "rpg"]:
		ui.hide_all(); game.next_mode = md; game.new_game("norm"); await _frames(3)
		for f in (range(1, 41) if md == "tower" else range(1, D.story_n() + 1)):
			game.G.floor = f; game.G.cleared = []; game.G.fcache = {}; game.gen_floor(); n += 1
			var m = game.mg; var st := 8.0; var W: int = m.MW * 4; var H: int = m.MH * 4
			var g := PackedByteArray(); g.resize(W * H)
			for y in H:
				for x in W:
					if m.solid_at((x + .5) * st, (y + .5) * st): g[y * W + x] = 1
			for o in m.obst:
				var rr: float = float(o.r) + 9.0
				for y in range(max(0, int((o.y - rr) / st)), min(H, int((o.y + rr) / st) + 1)):
					for x in range(max(0, int((o.x - rr) / st)), min(W, int((o.x + rr) / st) + 1)):
						if Vector2((x + .5) * st, (y + .5) * st).distance_to(Vector2(o.x, o.y)) < rr: g[y * W + x] = 1
			var q: Array = [int(m.start.y / st) * W + int(m.start.x / st)]; g[q[0]] = 2; var qi := 0
			while qi < q.size():
				var c: int = q[qi]; qi += 1
				for d in [1, -1, W, -W]:
					var e: int = c + d
					if e >= 0 and e < W * H and g[e] == 0: g[e] = 2; q.append(e)
			var near := func(px: float, py: float, r: float) -> bool:
				for y in range(max(0, int((py - r) / st)), min(H, int((py + r) / st) + 1)):
					for x in range(max(0, int((px - r) / st)), min(W, int((px + r) / st) + 1)):
						if g[y * W + x] == 2: return true
				return false
			if m.rooms.size() > 1:
				for r in m.rooms:
					var k := 0; var all := 0
					for o in m.obst:
						if o.x < r.x * 32 or o.x > (r.x + r.w) * 32 or o.y < r.y * 32 or o.y > (r.y + r.h) * 32: continue
						all += 1; var wall := false
						for a in 16:
							for dd in [28.0, 52.0, 78.0]:
								var q2: Vector2 = Vector2(o.x, o.y) + Vector2.from_angle(a * TAU / 16) * dd
								if m.solid_at(q2.x, q2.y): wall = true
						if not wall: k += 1
					rooms_n += 1; mid_n += k; obst_n += all
					if k > 0: print("MID ", md, " ", f, " ", r.get("theme", ""), " 가운데 ", k)
			var T: Array = []
			for r in m.rooms: T.append(["방 " + String(r.get("theme", "")), r.cx, r.cy, 60.0])
			for c in game.G.chests: T.append(["상자", c.x, c.y, 34.0])
			for e in game.G.enemies: T.append(["적", e.x, e.y, 16.0])
			if m.stairs != null: T.append(["계단", m.stairs.x, m.stairs.y, 40.0])
			for t in T:
				if String(t[0]) == "방 " or near.call(float(t[1]), float(t[2]), float(t[3])): continue          # 들판의 가운데(숲·연못일 수 있음)는 빼고
				bad += 1; print("REACH ", md, " ", f, " 못 감: ", t, " 도달칸=", q.size(), " reach=", m.reach.count(1), " 시작막힘=", m.hits(m.start.x, m.start.y, 9.0), " ", m.start, " open=", m._cell_near(m._flood(m._walk_grid(false)), Vector2(t[1], t[2]), 3), " obst지금=", m._cell_near(m._flood(m._walk_grid(true)), Vector2(t[1], t[2]), 3))
	print("REACH 끝 ", n, "개 층, 못 가는 곳 ", bad, " · 방 ", rooms_n, "개, 가운데 장애물 ", mid_n, ", 방마다 장애물 평균 ", snappedf(float(obst_n) / max(1, rooms_n), .1)); get_tree().quit()

func _run_layoutaudit() -> void:
	await _frames(5)
	for md in ["tower", "rpg", "grave"]:
		ui.hide_all()
		if md == "grave": game.start_grave_town()
		else: game.next_mode = md; game.new_game("norm")
		await _frames(3); print("LAYOUT town_", md, " ", game.mg.layout_issues())
	game.next_mode = "rpg"; game.new_game("norm")
	for f in range(1, D.story_n() + 1):
		game.G.floor = f; game.G.cleared = []; game.G.fcache = {}; game.gen_floor()
		print("LAYOUT ", f, " ", D.story_area(f).get("name", ""), " ", game.mg.layout_issues())
	get_tree().quit()

func _run_bossstat() -> void:
	await _frames(5)
	ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); game.set_state("play")
	var G = game.G; var P = game.P
	for ai in D.story_areas().size():
		var f: int = ai + 1
		P.lv = 1 + f * 20 / 39; P.prim["arcane"] = 1; P.active = "arcane"; P.ep["arcane"] = max(1, P.lv / 2); game.recalc()
		G.floor = f; G.cleared = []; G.fcache = {}; game.gen_floor()
		var mob_hp := 0.0; var mob_dmg := 0.0; var n := 0
		var lines: Array = []
		for e in G.enemies:
			if not e.isBoss and not e.get("elite", false) and not e.get("treasure", false): mob_hp += e.max; mob_dmg += e.dmg; n += 1
		if n == 0: mob_hp = 1; mob_dmg = 1; n = 1
		mob_hp /= n; mob_dmg /= n
		for e in G.enemies:
			if e.isBoss or e.get("elite", false):
				lines.append("%s%s hp=%d(x%.1f) dmg=%.1f(x%.1f) spd=%d/%d" % ["BOSS " if e.isBoss else "UNIQ ", e.get("name", e.type), e.max, e.max / mob_hp, e.dmg, e.dmg / mob_dmg, e.spd, P.speed])
		print("F%d %s lv%d mob hp=%.0f dmg=%.1f n=%d | %s" % [f, D.story_areas()[ai].name, P.lv, mob_hp, mob_dmg, n, " ; ".join(lines)])
		# 플탐 추정: 몹 전체 체력, 시작→계단 길이(칸), 지속 화력(마나 포함)
		var tot := 0.0; var all := 0
		for e in G.enemies: tot += e.max; all += 1
		var mg = game.mg; var st0 := Vector2i(int(mg.start.x / 32), int(mg.start.y / 32)); var sx = mg.stairs.get("x", mg.start.x) if mg.stairs is Dictionary else mg.start.x; var sy = mg.stairs.get("y", mg.start.y) if mg.stairs is Dictionary else mg.start.y; var go := Vector2i(int(sx / 32), int(sy / 32))
		var openset := {}
		for c in mg.open_cells: openset[c] = true
		var dist := {st0: 0}; var q := [st0]; var qi := 0; var plen := -1
		while qi < q.size():
			var c: Vector2i = q[qi]; qi += 1
			if c.distance_to(go) < 2.5: plen = dist[c]; break
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nc: Vector2i = c + d
				if openset.has(nc) and not dist.has(nc): dist[nc] = dist[c] + 1; q.append(nc)
		var ab: Dictionary = game.attack_of(P.active)
		var avg: float = (ab.dmg[0] + ab.dmg[1]) / 2.0
		var regen: float = .16 * (8 * (1 + P.st.regen) + .3 * P.lv)
		var dps_cast: float = avg / max(ab.cd / (1 + P.st.cast), .1); var dps_mana: float = regen / max(ab.mana, .1) * avg
		print("  PT all=%d hp_tot=%.0f open=%d path=%d tiles spd=%.0f | bolt avg=%.1f cd=%.2f mana=%.1f maxmp=%.0f regen=%.2f/s dps_cast=%.1f dps_mana=%.1f" % [all, tot, mg.open_cells.size(), plen, P.speed, avg, ab.cd, ab.mana, P.maxmp, regen, dps_cast, dps_mana])
	get_tree().quit()

func _run_bosstest() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir)
	await _frames(10)
	new_game("norm", 4); await _frames(4)
	var P = game.P; var G = game.G
	P.prim.arcane = 3; P.active = "arcane"; P.lv = 20; game.recalc(); G.sb = {god = true, mana = true, nocd = true, still = true}
	# 1) 드랍 등급 분포
	for f in [1, 3, 5, 8, 12, 20, 40]:
		G.floor = f
		var cnt := {}
		for i in 20000:
			var r: String = game.roll_rarity(1.0); cnt[r] = cnt.get(r, 0) + 1
		print("RAR f%d %s" % [f, str(cnt)])
	# 2) 감옥 칸 안에 몬스터가 생기는지
	var bad := 0; var prisons := 0
	for f in range(2, 30):
		if D.boss_kind(f) != "": continue
		G.cleared = []; G.fcache = {}; G.resume = f; game.enter_tower(f); await _frames(1)
		if game.mg.nospawn.size() > 0: prisons += 1
		for e in G.enemies:
			if game.mg.no_spawn(e.x, e.y): bad += 1
		if prisons == 1 and game.mg.nospawn.size() > 0:
			var q: Rect2 = game.mg.nospawn[0]
			P.x = q.position.x + q.size.x / 2; P.y = q.end.y + 90; game.mg.reveal(P.x, P.y); game.mg.dirty = true
			G.enemies = []; await _frames(8); await _snap("b00_prison_f%d" % f)
	print("PRISON floors=", prisons, " enemies_in_cells=", bad)
	var bfloors: Array = [100] if OS.get_cmdline_user_args().has("--final") else [5, 10, 20, 40, 100]
	# 3) 보스: 층마다 패턴을 하나씩 강제로 써 보고 찍기
	for f in bfloors:
		G.cleared = []; G.fcache = {}; G.resume = f; game.enter_tower(f); await _frames(4)
		var b = null
		for e in G.enemies:
			if e.isBoss: b = e
		if b == null:
			print("BOSS none f", f); continue
		print("BOSS f%d %s hp=%d dmg=%.1f pool=%s lvl=%.2f" % [f, b.name, int(b.max), b.dmg, b.pk, b.lvl])
		var pool: Array = Game.PAT[b.pk].duplicate()
		var uniq := {}
		for p in pool: uniq[p] = true
		if f == 100: uniq["safe"] = true
		for p in uniq.keys():
			G.zones = []; G.eshots = []; b.cast = 0.0; b.dash = null; b.spin = null; b.q = []; b.stun = 0.0; b.pt = 99.0
			P.x = b.x + 150; P.y = b.y + 60; b.aggro = true
			game._pat(b, p, 160.0)
			await _frames(3)
			await _snap("b_f%d_%s" % [f, p])
			await _frames(25)
		if f == 100:
			b.hp = b.max * .6; b.pt = 99.0; G.sb.still = false; await _frames(6); G.sb.still = true
			print("SEAL ", b.get("seal", false)); await _snap("b_f100_seal")
			for e in G.enemies:
				if e.get("guard", false): game.kill_enemy(e)
			G.sb.still = false; await _frames(6); G.sb.still = true; print("SEAL after guards ", b.get("seal", false), " stun=", b.stun)
		# 잠깐 실제로 싸우게 두기(오류 확인)
		b.pt = .5; G.sb.still = false
		var r0: Dictionary = game.mg.rooms[0]; P.x = r0.cx; P.y = r0.cy + 100
		if f == 100: b.hp = b.max * .36
		for k in 240:
			test_inp = {mx = 0.0, my = 0.0, firing = true, ang = atan2(b.y - P.y, b.x - P.x)}
			await get_tree().process_frame
			if k == 60: print("FIGHT shots=", G.shots.size(), " P=", Vector2(P.x, P.y), " B=", Vector2(b.x, b.y), " seal=", b.get("seal", false), " state=", G.state, " mp=", P.mp)
		test_inp = null; G.sb.still = true
		print("BOSS f%d after fight hp=%d/%d" % [f, int(b.hp), int(b.max)])
	print("BOSSTEST done"); get_tree().quit()


# 인트로 목소리 파일 이름 뽑기·빠진 것 확인(개발용): VOICEIDS=1 … --voiceids
func _run_voiceids() -> void:
	await get_tree().process_frame
	if OS.get_environment("CUTSHOT") != "":      # CUTSHOT="장면:줄,장면:줄…" 그 줄이 떠 있는 화면만 찍음(줄 -1 = 큰 그림만)
		ui.root.visible = false; hud.visible = false; var c2 := Cutscene.new(); var l2 := CanvasLayer.new(); l2.layer = 50; add_child(l2); l2.add_child(c2)
		DirAccess.make_dir_recursive_absolute(samples_dir); c2.play(Cutscene.PROLOGUE, ui.display, func(): get_tree().quit())
		for e in OS.get_environment("CUTSHOT").split(","):
			var bi := int(e.get_slice(":", 0)); var li := int(e.get_slice(":", 1))
			while c2.idx < bi: c2._next()
			Engine.time_scale = 14.0; var goal: float = c2.full_at + 1.6 if li < 0 else float(c2.line_t[mini(li, c2.line_t.size() - 1)]) + .9
			while c2.t_cut < goal and c2.idx == bi: await get_tree().process_frame
			Engine.time_scale = 1.0; c2.audit(e)
			if OS.get_environment("NOSNAP") == "": await _snap("cut_%d_%d" % [bi, li])
		get_tree().quit(); return
	var cs := Cutscene.new(); var pv := OS.get_environment("VOICEPLAY")
	if pv != "":      # VOICEPLAY="처음,끝" 장면만 실제로 재생(영상 뽑기: --write-movie)
		ui.root.visible = false; hud.visible = false; cs.snd = snd; var cl := CanvasLayer.new(); cl.layer = 50; add_child(cl); cl.add_child(cs)
		var part: Array = Cutscene.PROLOGUE.slice(int(pv.get_slice(",", 0)), int(pv.get_slice(",", 1)))
		cs.play(part, ui.display, func(): get_tree().quit()); return
	add_child(cs); cs.play(Cutscene.PROLOGUE, ui.display, func(): print("VID END"); get_tree().quit())
	for i in 400:
		if not is_instance_valid(cs) or cs.is_queued_for_deletion(): break
		print("VBEAT ", cs.idx, " ", snappedf(cs.dur, .1)); cs._next(); await get_tree().process_frame

# ================= 자동 플레이 테스트(깃헙에서 돌림): --simtest [--areas=N] =================
# 봇이 스토리 모드를 처음부터 진행: 가까운 적을 쏘고, 미션 물건·사람을 챙기고, 계단으로 간다.
# 지역마다 걸린 시간·처치 수·레벨·죽은 횟수·보스 잡는 시간을 출력한다(배속, 화면 없음)
var _sim_goal := Vector2.ZERO
var _sim_side := 1.0
var _sim_dist := PackedInt32Array()
var _sim_loose := false
var _sim_mp_log: Array = []
var _sim_best := 1e9
var _sim_prog := 0.0
var _sim_wand := Vector2.ZERO
var _sim_wandT := 0.0
func _sim_bfs(goal: Vector2) -> void:
	var mg = game.mg; var W: int = mg.MW; var H: int = mg.MH
	_sim_dist = PackedInt32Array(); _sim_dist.resize(W * H); _sim_dist.fill(-1)
	var gi := Vector2i(int(goal.x / 32), int(goal.y / 32))
	gi.x = clampi(gi.x, 0, W - 1); gi.y = clampi(gi.y, 0, H - 1)
	var q: Array = [gi]; _sim_dist[gi.y * W + gi.x] = 0; var h := 0
	while h < q.size():
		var c: Vector2i = q[h]; h += 1
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + dv
			if n.x < 0 or n.y < 0 or n.x >= W or n.y >= H: continue
			if mg.map[n.y * W + n.x] != 0 or _sim_dist[n.y * W + n.x] >= 0: continue
			if not _sim_loose and mg.hits((n.x + .5) * 32, (n.y + .5) * 32, 9) and n.distance_to(gi) > 1.5: continue   # 가구·기둥도 피해 감
			_sim_dist[n.y * W + n.x] = _sim_dist[c.y * W + c.x] + 1; q.append(n)
	_sim_goal = goal

func _sim_dir(P) -> Vector2:
	var mg = game.mg; var W: int = mg.MW
	var ci := Vector2i(int(P.x / 32), int(P.y / 32))
	if _sim_dist.size() != W * mg.MH: return Vector2.ZERO
	var best := ci; var bd: int = _sim_dist[ci.y * W + ci.x] if _sim_dist[ci.y * W + ci.x] >= 0 else 1 << 30
	for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var n: Vector2i = ci + dv
		if n.x < 0 or n.y < 0 or n.x >= W or n.y >= mg.MH: continue
		var d: int = _sim_dist[n.y * W + n.x]
		if dv.x != 0 and dv.y != 0 and (_sim_dist[ci.y * W + n.x] < 0 or _sim_dist[n.y * W + ci.x] < 0): continue   # 모서리 깎지 않기
		if d >= 0 and d < bd: bd = d; best = n
	if best == ci and _sim_dist[ci.y * W + ci.x] < 0:      # 길 밖(가구 틈 등)에 끼면 가장 가까운 길 칸으로
		var bb := 1e9
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var n2 := ci + Vector2i(dx, dy)
				if n2.x < 0 or n2.y < 0 or n2.x >= W or n2.y >= mg.MH or _sim_dist[n2.y * W + n2.x] < 0: continue
				if dx * dx + dy * dy < bb: bb = dx * dx + dy * dy; best = n2
	var tgt := Vector2((best.x + .5) * 32, (best.y + .5) * 32)
	if best == ci: tgt = _sim_goal
	return (tgt - Vector2(P.x, P.y)).normalized()

# 봇: 가방의 장비 중 더 좋은 것(값 기준)을 착용하고, 나머지는 팔아 금화로
func _sim_gear() -> void:
	var P = game.P
	var i: int = P.bag.size() - 1
	while i >= 0:
		var it = P.bag[i]
		var sl: String = String(it.get("slot", ""))
		if sl == "ring": sl = "ring1" if P.eq.get("ring1") == null or (P.eq.get("ring2") != null and game.item_value(P.eq.ring1) <= game.item_value(P.eq.ring2)) else "ring2"
		if P.eq.has(sl) and (P.eq[sl] == null or game.item_value(it) > game.item_value(P.eq[sl])):
			game.equip(i, sl)
		i -= 1
	for it in P.bag: game.G.gold += game.item_value(it)
	P.bag.clear()

# 직접 조작 점검에서 레벨업 카드 고르기
func _ms_pick() -> void:
	var o: Array = game.build_options()
	if o.is_empty(): game.G.pendingLv = 0; return
	var best = o[0]; var bw := -1.0
	for x in o:
		var w: float = {prim = 3.0, sub = 2.6, fusion = 3.5, sec = 1.6, secnew = 2.4}.get(x.kind, 1.0) + randf() * 1.6
		if w > bw: bw = w; best = x
	game.apply_option(best)
	if game.G.state == "levelup": game.G.state = "play"

# 직접 조작(개발용): --pilot --samples=DIR  DIR/in.txt 에 한 줄씩 적은 명령을 하고 멈춰서 기다림
#  start tower|rpg|grave 맵 난이도 캐릭터 / floor N / tap x y / wait 초 / go 초 [x y|stairs|mark|enemy|npc id] / move 초 dx dy / fight 초 / kite 초 / cast id / pot id / lv N / god 0|1 / key ESC / shot 이름
#  끝에 @N 을 붙이면 그 시간 동안 N장을 고르게 찍음
var pilot_hold := false
func _run_pilot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true; game.no_save = true; await _frames(12); var fin := samples_dir + "/in.txt"; var sn := 0
	print("PILOT 준비")
	while true:
		if not FileAccess.file_exists(fin): pilot_hold = true; OS.delay_msec(25); await get_tree().process_frame; continue
		var txt := FileAccess.get_file_as_string(fin); DirAccess.remove_absolute(fin); pilot_hold = false
		for ln in txt.split("\n", false):
			var shots := 0
			if ln.contains("@"): shots = int(ln.get_slice("@", 1)); ln = ln.get_slice("@", 0)
			var a: PackedStringArray = ln.strip_edges().split(" ", false); var P = game.P; var G = game.G
			if a.is_empty(): continue
			match a[0]:
				"start":
					ui.hide_all(); seed(int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 5)
					if a[1] == "grave": game.start_grave({map = int(a[2]), diff = int(a[3]), char = a[4], perks = []}); hud.build_buttons()
					else: game.next_mode = a[1]; game.new_game("norm"); game.set_state("play"); hud.build_buttons()
					game.no_save = true; await _frames(6)
				"learn": P.prim[a[1]] = 1; P.active = a[1]; P.rp["prim:" + a[1]] = 1; P.tut = 99; P.lesson = 3; game.recalc(); hud.build_buttons()
				"floor": G.floor = int(a[1]); G.cleared = []; G.fcache = {}; game.gen_floor(); ui.hide_all(); game.set_state("play"); await _frames(4)
				"lv":
					while P.lv < int(a[1]): game.gain_xp(P.next)
					if P.get("mode", "tower") == "rpg":
						while P.sp > 0:
							if not (game.rpg_learn("prim", P.active) or game.rpg_learn("sub", {fire = "blast", arcane = "split", storm = "chain", frost = "chill"}.get(P.active, "blast")) or game.rpg_learn("sec", "nova") or game.rpg_learn("sec", "ward")): break
						while P.stp > 0: game.rpg_stat(["int", "vit", "ene", "int"][P.stp % 4])
					while G.pendingLv > 0: _ms_pick()
					hud.build_buttons(); P.hp = P.maxhp; P.mp = P.maxmp; game.set_state("play"); await _frames(3); ui.hide_all(); game.set_state("play")
				"enter": game.enter_tower(int(a[1])); ui.hide_all(); game.set_state("play"); await _frames(3); print("PILOT 들어감 층", G.floor, " P=", Vector2(P.x, P.y), " portal=", G.portal)
				"next": game.next_floor(); ui.hide_all(); game.set_state("play"); await _frames(int(a[1]) if a.size() > 1 else 3); print("PILOT 다음 층 → 층", G.floor, " P=", Vector2(P.x, P.y), " start=", game.mg.start, " down=", game.mg.down, " door=", game.mg.door, " portal=", G.portal, " pull=", G.pull)
				"god": G.sb = {god = true, mana = true, nocd = false, still = false} if a[1] == "1" else null
				"tp": P.x = float(a[1]); P.y = float(a[2])
				"lobby": ui.hide_all(); ui.gsel.char = a[1]; Game.grave_put("chars", ["sirmin", "lucre", "morth", "aliss", "gris", "athic", "andra", "wegnus"]); ui.open_grave_lobby(); await _frames(6)
				"wave": G.grave.wave = int(a[1]) - 1; G.grave.state = "break"; G.grave.t = .1; G.enemies = []
				"cast": game.cast_sec(a[1])
				"pot": game.use_pot(a[1])
				"tap":
					var vp := Vector2(float(a[1]), float(a[2]))
					for pr in [true, false]:
						var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = pr; ev.position = vp; ev.global_position = vp; Input.parse_input_event(ev); await _frames(3)
					await _frames(6)
				"bolt": P.prim = {}; ui.open_bolt_pick(a[1] if a.size() > 1 else "", a.size() > 2)
				"pad": pad_mode(a[1] == "1"); hud.set_pad(a[1] == "1")
				"name": ui.intro_page = 2; ui._render_intro()
				"lumen": P.tut = 1; P.lesson = 0; ui.open_talk({id = "guide", name = "루멘 교수"}); ui.talk_page = int(a[1]); ui._render_talk()
				"key": var k := InputEventKey.new(); k.keycode = OS.find_keycode_from_string(a[1]); k.pressed = true; Input.parse_input_event(k); await _frames(8)
				"wait", "go", "move", "fight", "kite":
					var aimb: bool = a.size() > 2 and a[2] == "boss"
					var sec := float(a[1]); var t := 0.0; var nx := 0.0; var gap: float = sec / maxf(1.0, shots); var rp := 0.0; var goal = null; var h0: float = P.hp; var hurt := 0.0; var k0: int = G.kills; var side := 1.0
					nx = gap * .6
					while t < sec:
						P = game.P; G = game.G
						var near = game.nearest_enemy(P.x, P.y, 330, true, null) if G.floor > 0 else null; var mv := Vector2.ZERO; var fire_ := false; var nd: float = 1e9 if near == null else Game.hyp(near.x - P.x, near.y - P.y)
						if aimb:      # 보스가 보이면 보스부터 노림
							for e in G.enemies:
								if e.isBoss and not e.dead and e.get("named", true) and Game.hyp(e.x - P.x, e.y - P.y) < 340: near = e; nd = Game.hyp(e.x - P.x, e.y - P.y); break
						if a[0] == "move": mv = Vector2(float(a[2]), float(a[3]))
						elif a[0] == "go":
							var g: String = a[2] if a.size() > 2 else "enemy"
							if g == "stairs": goal = Vector2(game.mg.stairs.x, game.mg.stairs.y) if game.mg.stairs != null else null
							elif g == "mark": goal = game._lesson_marker()
							elif g == "npc":
								for n in G.npcs:
									if n.id == a[3]: goal = Vector2(n.x, n.y + 34)
							elif g == "enemy":
								var e0 = game.nearest_enemy(P.x, P.y, 9000, false, null); goal = Vector2(e0.x, e0.y) if e0 != null else null
							else: goal = Vector2(float(a[2]), float(a[3]))
							rp -= get_process_delta_time()
							if goal != null:
								if rp <= 0: _sim_bfs(goal); rp = .7
								mv = _sim_dir(P)
								if goal.distance_to(Vector2(P.x, P.y)) < 14: mv = Vector2.ZERO
							if near != null and nd < 300: fire_ = true
							if near != null and nd < 110: mv = (Vector2(P.x, P.y) - Vector2(near.x, near.y)).normalized()
						elif a[0] == "fight" or a[0] == "kite":
							fire_ = near != null
							if a[0] == "kite":
								for e in G.enemies:
									var v := Vector2(P.x - e.x, P.y - e.y)
									if not e.dead and v.length() < 170: mv += v.normalized() * (1.0 - v.length() / 170.0)
								for z in G.zones:      # 붉은 예고는 보고 피함
									if z.kind == "tele" and float(z.get("pre", 0.0)) < .3 and game.in_tele(z, P.x, P.y, P.r + 14.0):
										var out := Vector2(P.x - z.x, P.y - z.y).normalized() if z.shape != "line" else Vector2.from_angle(float(z.get("ang", 0.0)) + PI / 2)
										mv = (out if z.shape != "donut" or Game.hyp(P.x - z.x, P.y - z.y) > (float(z.get("r0", 0)) + float(z.get("r", 0))) / 2.0 else -out) * 3.0
								for q in G.eshots:
									var vq := Vector2(P.x - q.x, P.y - q.y); var pv := Vector2(-q.vy, q.vx).normalized()
									if vq.length() < 80 and vq.dot(Vector2(q.vx, q.vy)) > 0: mv += pv * (1.0 if vq.dot(pv) >= 0 else -1.0) * 1.2
								var lt = null; var ld := 280.0      # 줍기: 둘레가 비었을 때 가까운 것부터
								for q in G.drops:
									var dq: float = Vector2(q.x - P.x, q.y - P.y).length()
									if dq < ld: ld = dq; lt = q
								if lt != null and mv.length() < .3: mv += Vector2(lt.x - P.x, lt.y - P.y).normalized() * .9
								elif mv.length() > .1: mv = mv.normalized() + mv.normalized().rotated(1.57 * side) * .6
								if P.hp < P.maxhp * .4 and P.pot.get("pothp", 0) > 0 and P.potCd <= 0: game.use_pot("pothp")
								if P.mp < P.maxmp * .1 and P.pot.get("potmp", 0) > 0 and P.potCd <= 0: game.use_pot("potmp")
								if mv.length() > .6:
									for sid in P.secOrder:
										if P.secCd.get(sid, 0.0) <= 0 and P.mp > D.sec_mana(sid, 1) * 1.5: game.cast_sec(sid); break
								if G.get("grave") != null: mv += (Vector2(game.mg.MW * 16, game.mg.MH * 16) - Vector2(P.x, P.y)) * .0008
								if game.mg.hits(P.x + mv.x * 26, P.y + mv.y * 26, 10): side = -side; mv = mv.rotated(side)
								mv = mv.limit_length(1.0)
						test_inp = {mx = mv.x, my = mv.y, firing = fire_, ang = atan2(near.y - P.y, near.x - P.x) if near != null else 0.0} if a[0] != "wait" else null
						RenderingServer.render_loop_enabled = shots > 0 and t >= nx - .12
						await get_tree().process_frame; t += get_process_delta_time()
						if game.P.hp < h0: hurt += h0 - game.P.hp
						h0 = game.P.hp
						if shots > 0 and t >= nx: nx += gap; sn += 1; await _snap("p%04d" % sn)
						if G.state == "levelup" and not OS.has_environment("LVSTOP"): 
							while G.pendingLv > 0: _ms_pick()
							ui.hide_all(); game.set_state("play"); hud.build_buttons()
						if G.state == "dead": break
					RenderingServer.render_loop_enabled = true; test_inp = null
					print("PILOT %s → P(%d,%d) hp %d/%d mp %d/%d lv%d 층%d 처치+%d 받은피해 %d 남은적 %d 상태 %s 물약 %s 금화 %d%s" % [ln.strip_edges(), P.x, P.y, P.hp, P.maxhp, P.mp, P.maxmp, P.lv, G.floor, G.kills - k0, hurt, G.enemies.size(), G.state, [P.pot.get("pothp", 0), P.pot.get("potmp", 0)], G.gold, (" 웨이브 %d" % G.grave.wave) if G.get("grave") != null else ""])
				"shot": sn += 1; await _snap("p%04d" % sn)
				"info":
					var ab: Dictionary = game.attack_of(P.active)
					print("PILOT 정보 ", P.active, " ", P.prim, " 화력/초 ", int(ab.dps) if ab.has("dps") else int((ab.dmg[0] + ab.dmg[1]) / 2.0 / ab.cd), " | ", G.enemies.map(func(e): return "%s%s %d/%d 방%d 공%.0f" % ["★" + String(e.get("name", "")) + "/" + String(e.get("boss", "")) + " " if e.isBoss else "", e.type, e.hp, e.max, e.shield, e.dmg]).slice(0, 8))
				"quit": get_tree().quit(); return
		pilot_hold = true
		var f := FileAccess.open(samples_dir + "/done.txt", FileAccess.WRITE); f.store_string(str(sn)); f.close()

func _run_simtest() -> void:
	await get_tree().process_frame
	ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); game.set_state("play")
	var G = game.G; var P = game.P
	if P.active == null:
		P.rp["prim:fire"] = 1; P.active = "fire"; game.recalc(); hud.build_buttons()
	while sim_start > 1 and P.lv < 2 + sim_start * 12 / 39: game.gain_xp(50.0 * P.lv * P.lv)
	G.pendingLv = 0
	while P.sp > 0:
		if not (game.rpg_learn("prim", "fire") or game.rpg_learn("sub", "blast") or game.rpg_learn("sec", "nova")): break
	while P.stp > 0: game.rpg_stat(["int", "vit", "ene", "int"][P.stp % 4])
	G.floor = sim_start; game.gen_floor()
	var dt := 1.0 / 20.0
	var total := 0.0; var area_t := 0.0; var area_k: int = G.kills; var deaths := 0; var cur: int = G.floor
	var boss_t := -1.0; var boss_res := ""
	var repath := 0.0; var stuck := 0.0; var lastp := Vector2(P.x, P.y)
	var lines: Array = []
	print("SIM start lv=", P.lv, " hp=", P.maxhp, " spd=", P.speed, " pull=", G.pull, " pos=", P.x, ",", P.y, " st=", game.mg.stairs, " state=", G.state)
	while G.floor <= sim_areas and total < 3600.0 * 6:
		# 레벨 포인트 자동 배분
		while P.sp > 0:
			if not (game.rpg_learn("prim", "fire") or game.rpg_learn("sub", "blast") or game.rpg_learn("sec", "nova")): break
		while P.stp > 0: game.rpg_stat(["int", "vit", "ene", "int"][P.stp % 4])
		# 사람처럼 물약 마시기
		if P.mp < 3 and P.pot.get("potmp", 0) > 0: game.use_pot("potmp")
		if P.hp < P.maxhp * .35 and P.pot.get("pothp", 0) > 0: game.use_pot("pothp")
		# 목표 정하기: 가까운 적 → 미션 대상 → 계단
		var near = null; var nd: float = 1e9
		for e in G.enemies:
			if e.dead or e.get("treasure", false) and not e.aggro: continue
			var d: float = Game.hyp(e.x - P.x, e.y - P.y)
			if d < nd: nd = d; near = e
		var goal := Vector2(P.x, P.y)
		if game.mg.stairs != null: goal = Vector2(game.mg.stairs.x, game.mg.stairs.y)
		else:
			for e in G.enemies:
				if e.isBoss and not e.dead: goal = Vector2(e.x, e.y); break
		if G.get("mis") != null and not G.mis.done:
			for e in G.sev:
				if (e.k == "qitem" and not e.done) or (e.k == "qnpc" and not e.follow): goal = Vector2(e.x, e.y); break
			if G.mis.k == "hunt":
				var hd := 1e9
				for e in G.enemies:
					if not e.dead and Game.hyp(e.x - P.x, e.y - P.y) < hd: hd = Game.hyp(e.x - P.x, e.y - P.y); goal = Vector2(e.x, e.y)
		repath -= dt
		if repath <= 0 or goal.distance_to(_sim_goal) > 40: _sim_bfs(goal); repath = 2.0
		var pc: int = int(P.y / 32) * game.mg.MW + int(P.x / 32)
		if _sim_dist.size() == game.mg.MW * game.mg.MH and pc >= 0 and pc < _sim_dist.size() and _sim_dist[pc] < 0 and not _sim_loose:
			_sim_loose = true; _sim_bfs(goal)        # 가구 때문에 길이 끊겼으면 가구 무시하고 다시
		elif _sim_loose and fmod(total, 10.0) < dt: _sim_loose = false
		var mv := _sim_dir(P)
		# 오래 계단 쪽으로 가까워지지 않으면 잠깐 아무 방향으로 돌아다님(몹·가구에 막힌 길 우회)
		var dnow: float = Vector2(P.x, P.y).distance_to(goal)
		if dnow < _sim_best - 64: _sim_best = dnow; _sim_prog = total
		elif total - _sim_prog > 45.0:
			_sim_wand = Vector2.RIGHT.rotated(randf() * TAU); _sim_wandT = total + 5.0; _sim_prog = total; _sim_best = 1e9; _sim_loose = false
		if total < _sim_wandT: mv = _sim_wand
		if game.mg.hits(P.x + _sim_wand.x * 24, P.y + _sim_wand.y * 24, 10) and total < _sim_wandT: _sim_wand = _sim_wand.rotated(randf_range(1.0, 2.5))
		game.mg.down = null; game.mg.door = null; G.portal = null        # 봇은 되돌아가는 계단·문은 안 씀
		var bd: float = goal.distance_to(Vector2(P.x, P.y))
		if game.mg.stairs == null and bd < 300:      # 보스와는 거리 두고 옆으로 돌며 쏨
			var away: Vector2 = (Vector2(P.x, P.y) - goal).normalized() if bd > 1 else Vector2.RIGHT
			var side := away.rotated(PI / 2 * _sim_side)
			mv = (away * (1.0 if bd < 200 else 0.0) + side).normalized()
			if game.mg.hits(P.x + mv.x * 30, P.y + mv.y * 30, 10): _sim_side = -_sim_side
		elif goal.distance_to(Vector2(P.x, P.y)) < 90: mv = (goal + Vector2(0, 6) - Vector2(P.x, P.y)).normalized()
		game.inp.firing = false
		if game.mg.stairs == null and goal != Vector2(P.x, P.y) and goal.distance_to(Vector2(P.x, P.y)) < 380 and (near == null or nd > 140):
			game.inp.firing = true; game.inp.ang = atan2(goal.y - P.y, goal.x - P.x)
		elif near != null and nd < 360:
			game.inp.firing = true; game.inp.ang = atan2(near.y - P.y, near.x - P.x)
			if nd < 120: mv = -Vector2(near.x - P.x, near.y - P.y).normalized() * .7 + mv * .3
		# 막히면 옆으로
		stuck += dt
		if stuck > 2.0:
			if Vector2(P.x, P.y).distance_to(lastp) < 20: mv = mv.rotated(randf_range(-1.5, 1.5)); repath = 0
			stuck = 0.0; lastp = Vector2(P.x, P.y)
		game.inp.mx = mv.x; game.inp.my = mv.y
		if P.hp < P.maxhp * .35 and P.potCd <= 0: game.use_pot("pothp")
		elif P.mp < P.maxmp * .15 and P.potCd <= 0 and P.pot.get("potmp", 0) > 0: game.use_pot("potmp")
		if fmod(total, 30.0) < dt: _sim_mp_log.append(int(100 * P.mp / max(1, P.maxmp)))
		if G.pendingLv > 0: G.pendingLv = 0
		if P.bag.size() > 0 and fmod(total, 5.0) < dt: _sim_gear()
		game.update(dt)
		total += dt; area_t += dt
		if fmod(total, 60.0) < dt: print("SIM .. %d분 지역%d 처치%d Lv%d 적%d 계단까지%.0f %s" % [int(total / 60), G.floor, G.kills, P.lv, G.enemies.size(), Vector2(P.x, P.y).distance_to(goal), game.mis_text()])
		if G.bossMax > 0 and boss_t < 0 and D.story_area(G.floor).get("kind", "") == "B":
			for e in G.enemies:
				if e.isBoss and e.aggro: boss_t = 0.0; break
		if boss_t >= 0: boss_t += dt
		if G.state != "play" or P.hp <= 0:
			if P.hp <= 0 or G.state == "dead":
				deaths += 1
				if sim_start > 1: print("SIM death near ", near.type if near != null else "-", " d=", int(nd), " n160=", G.enemies.filter(func(e): return not e.dead and Game.hyp(e.x - P.x, e.y - P.y) < 160).map(func(e): return e.type + ("*" if e.get("elite", false) else "")))
			P.hp = P.maxhp; P.mp = P.maxmp; game.set_state("play")
		if area_t > sim_limit:
			print("SIM stuck dbg P=", Vector2(P.x, P.y), " goal=", goal, " dP=", _sim_dist[int(P.y / 32) * game.mg.MW + int(P.x / 32)] if _sim_dist.size() else -9, " hits=", game.mg.hits(P.x, P.y, 10), " pull=", G.pull, " sev=", G.get("sev", []).filter(func(e): return e.k.begins_with("q")).map(func(e): return [e.k, int(e.x), int(e.y), e.done, e.get("follow", null)]), " mp=", int(P.mp), "/", P.maxmp, " pots=", P.pot, " near=", (["%s hp%d/%d ag%s" % [near.type, int(near.hp), int(near.max), near.aggro]] if near != null else []), " boss=", G.enemies.filter(func(e): return e.isBoss).map(func(e): return "%d/%d" % [int(e.hp), int(e.max)])); print("SIM stuck at area ", G.floor, " 계단까지 ", Vector2(P.x, P.y).distance_to(goal), " ", game.mis_text(), " — 건너뜀"); G.mis = null; game.next_floor()
		if G.floor != cur:
			var a = D.story_area(cur)
			if boss_t >= 0: boss_res = " 보스%.0f초" % boss_t
			var ln := "%2d %-14s %5.0f초 처치%4d Lv%2d 죽음%d%s" % [cur, a.get("name", "?"), area_t, G.kills - area_k, P.lv, deaths, boss_res]
			print("SIM ", ln); lines.append(ln)
			if G.floor < cur: break                    # 마지막 지역 끝(처음으로 돌아감)
			# 사람처럼: 지역마다 마을에 들러 물약을 채운다(마나 먼저)
			for pid in ["potmp", "pothp", "potmp", "pothp", "potmp", "pothp", "potmp", "pothp", "potmp", "pothp"]: game.buy(pid)
			cur = G.floor; _sim_best = 1e9; _sim_prog = total; area_t = 0.0; area_k = G.kills; boss_t = -1.0; boss_res = ""; _sim_dist = PackedInt32Array()
	var sum := "총 %.1f분 · Lv%d · 죽음 %d · 처치 %d" % [total / 60.0, P.lv, deaths, G.kills]
	print("SIM DONE ", sum)
	var f := FileAccess.open("user://simtest.md", FileAccess.WRITE)
	if f: f.store_string("## 자동 플레이 결과\n\n" + sum + "\n\n```\n" + "\n".join(lines) + "\n```\n"); f.close()
	get_tree().quit()


# 실제 플레이 둘러보기(개발용): --samples=DIR --playtour  (AREAS="1,2,3" 지역, TOURSEC=초)
#  진짜 프레임으로 걷고 쏘며 3초마다 찍음. 체력만 0이 되지 않게 채움
func _run_playtour() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10); ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); await _frames(5)
	var P = game.P; P.rp["prim:fire"] = 1; P.active = "fire"; P.prim["fire"] = 1; P.tut = 9
	var sec := float(OS.get_environment("TOURSEC")) if OS.get_environment("TOURSEC") != "" else 24.0
	for a in OS.get_environment("AREAS").split(","):
		var f := int(a)
		while P.lv < 1 + f * 14 / 39: game.gain_xp(50.0 * P.lv * P.lv)
		game.G.pendingLv = 0
		while P.sp > 0:
			if not (game.rpg_learn("prim", "fire") or game.rpg_learn("sub", "blast") or game.rpg_learn("sec", "nova")): break
		while P.stp > 0: game.rpg_stat(["int", "vit", "ene", "int"][P.stp % 4])
		game.G.floor = f; game.G.cleared = []; game.G.fcache = {}; game.gen_floor(); game.recalc(); hud.build_buttons(); ui.hide_all(); game.set_state("play"); P.hp = P.maxhp; P.mp = P.maxmp
		var t := 0.0; var nx := 1.0; var rp := 0.0; var hurt := 0.0; var hp0: float = P.hp
		while t < sec:
			var near = game.nearest_enemy(P.x, P.y, 330, false, null)
			var goal := Vector2(P.x, P.y); var bd := 1e9
			for e in game.G.enemies:
				var d: float = Game.hyp(e.x - P.x, e.y - P.y)
				if not e.dead and d < bd: bd = d; goal = Vector2(e.x, e.y)
			rp -= get_process_delta_time()
			if rp <= 0: _sim_bfs(goal); rp = .8
			var mv: Vector2 = _sim_dir(P)
			if bd < 150: mv = (Vector2(P.x, P.y) - goal).normalized() * .6
			test_inp = {mx = mv.x, my = mv.y, firing = near != null, ang = atan2(near.y - P.y, near.x - P.x) if near != null else 0.0}
			await get_tree().process_frame
			t += get_process_delta_time()
			if P.hp < hp0: hurt += hp0 - P.hp
			if P.hp < P.maxhp * .3: P.hp = P.maxhp
			if P.mp < 5: P.mp = P.maxmp
			hp0 = P.hp
			if game.G.state == "levelup" or game.G.pendingLv > 0: game.G.pendingLv = 0; ui.hide_all(); game.set_state("play")
			if t >= nx: nx += 3.0; await _snap("a%02d_%02d" % [f, int(t)])
		print("TOUR ", f, " ", D.story_area(f).get("name", ""), " Lv", P.lv, " hp", P.maxhp, " 받은피해 ", int(hurt), " 남은적 ", game.G.enemies.size())
	test_inp = null; get_tree().quit()

# 큰 지도·작은 지도 찍기(개발용): --mapshot --samples=DIR (AREAS)  길을 따라 절반쯤 걸어 본 상태
func _run_mapshot() -> void:
	DirAccess.make_dir_recursive_absolute(samples_dir); hud.touch_ui = true
	await _frames(10); ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); await _frames(5)
	var P = game.P; P.rp["prim:fire"] = 1; P.active = "fire"; P.prim["fire"] = 1; P.tut = 9; hud.build_buttons()
	for a in OS.get_environment("AREAS").split(","):
		var f := int(a); seed(77 + f)
		if f == 0: game.go_town(false)
		else: game.G.floor = f; game.G.cleared = []; game.G.fcache = {}; game.gen_floor()
		ui.hide_all(); game.set_state("play"); await _frames(3)
		var mg = game.mg; var frac: float = float(OS.get_environment("FRAC")) if OS.get_environment("FRAC") != "" else .6
		var pts: Array = []
		if mg.stairs != null:
			mg.build_flow(mg.stairs.x, mg.stairs.y + 40)
			var c := Vector2i(int(P.x / 32), int(P.y / 32))
			for n in 600:
				pts.append(c); var bv: int = mg.flow[c.y * mg.MW + c.x]; var bn := c
				for dv in mg.DIR8:
					var q: Vector2i = c + dv
					if mg.at(q.x, q.y) != 0: continue
					var v: int = mg.flow[q.y * mg.MW + q.x]
					if v >= 0 and v < bv: bv = v; bn = q
				if bn == c: break
				c = bn
		for i in int(pts.size() * frac):
			P.x = pts[i].x * 32 + 16; P.y = pts[i].y * 32 + 16; mg.reveal(P.x, P.y)
			for r in mg.rooms:
				if P.x > r.x * 32 and P.x < (r.x + r.w) * 32 and P.y > r.y * 32 and P.y < (r.y + r.h) * 32: r.seen = true
		game.G.enemies = game.G.enemies.filter(func(e): return Game.hyp(e.x - P.x, e.y - P.y) > 250)
		mg.dirty = true; await _frames(8); await _snap("m%02d_a" % f)
		ui.open_map(); await _frames(4); await _snap("m%02d_b" % f)
		if OS.get_environment("SCENES") != "":      # 길가 장면마다 옆에 서서 찍기
			ui.close_map(); game.G.enemies = []; var done := {}
			for si in mg.scene_at.size():
				var key: String = mg.scene_keys[si]
				if done.has(key) or done.size() >= int(OS.get_environment("SCENES")): continue
				done[key] = true; P.x = mg.scene_at[si].x * 32; P.y = mg.scene_at[si].y * 32 + 78
				mg.reveal(P.x, P.y); mg.seen.fill(1); mg.dirty = true; hud.visible = false; await _frames(12); await _snap("s%02d_%s" % [f, key]); hud.visible = true
	get_tree().quit()

# 보스전 문 잠금 시험(개발용): 모든 보스 지역에서 싸우는 중 / 잡은 뒤 뒤쪽 계단을 밟아 봄
func _run_locktest() -> void:
	await _frames(10); ui.hide_all(); game.next_mode = "rpg"; game.new_game("norm"); await _frames(5)
	var P = game.P; P.tut = 9
	for f in range(1, D.story_n() + 1):
		if D.story_area(f).get("boss", "") == "": continue
		game.G.floor = f; game.G.cleared = []; game.G.fcache = {}; game.gen_floor(); ui.hide_all(); game.set_state("play"); await _frames(3)
		var res := []
		for alive in [true, false]:
			for e in game.G.enemies:
				if e.isBoss: e.aggro = true; e.dead = not alive; e.dmg = 0
			if game.mg.down == null: res.append("뒤계단없음"); continue
			P.x = game.mg.down.x; P.y = game.mg.down.y + 30; P.hp = P.maxhp
			for i in 90:
				P.hp = P.maxhp; test_inp = {mx = 0.0, my = -1.0, firing = false, ang = 0.0}; await get_tree().process_frame
				if game.G.floor != f: break
			res.append("%s→%d" % ["싸움중" if alive else "잡은뒤", game.G.floor])
			if game.G.floor != f: break
		print("LOCK ", f, " ", D.story_area(f).name, " ", res)
	get_tree().quit()
