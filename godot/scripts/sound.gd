# 소리: 배경음(장면마다 바뀌고 부드럽게 넘어감) + 효과음(동시에 여러 개)
# 인트로 음악(cs_*)은 Suno 로 직접 만든 곡, 나머지는 OpenGameArt 의 CC0(자유 이용) 작품 — sound/CREDITS.txt
class_name Snd
extends Node

var music_vol := 0.7      # 0~1 (설정에서 바꿈)
var sfx_vol := 0.9
var cur_music := ""
var mA := AudioStreamPlayer.new()
var mB := AudioStreamPlayer.new()
var front: AudioStreamPlayer
var pool: Array = []
var last := {}            # 같은 소리가 너무 겹치지 않게
var loop_p := AudioStreamPlayer.new()
var loop_name := ""
var cache := {}
var mtw: Tween
# 인트로 음악: 한 바퀴 돈 뒤 처음이 아니라 이 지점(초)으로 돌아가야 이음새가 안 들림
const LOOP_AT := {cs_spring = 22.29, cs_ball = 2.97, cs_shadow = 10.08, cs_betray = 10.26, cs_chase = 3.3, cs_wake = 4.0}

func _ready() -> void:
	for p in [mA, mB, loop_p]: add_child(p)
	mA.volume_db = -80; mB.volume_db = -80; front = mA
	for i in 14:
		var p = AudioStreamPlayer.new(); add_child(p); pool.append(p)

func _stream(path: String, loop := false) -> AudioStream:
	var key := path + ("|L" if loop else "")
	if cache.has(key): return cache[key]
	if not ResourceLoader.exists(path): return null
	var s = load(path)
	if s is AudioStreamOggVorbis:
		s = s.duplicate(); s.loop = loop
		if loop: s.loop_offset = float(LOOP_AT.get(path.get_file().get_basename(), 0.0))
	cache[key] = s
	return s

static func db(v: float) -> float: return linear_to_db(max(v, .0001))

# ---------------- 배경음 ----------------
func music(id: String) -> void:
	if id == cur_music: return
	cur_music = id
	var back: AudioStreamPlayer = mB if front == mA else mA
	var s := _stream("res://sound/bgm/%s.ogg" % id, not (id in ["defeat", "victory"]))
	if mtw and mtw.is_valid(): mtw.kill()          # 빨리 넘길 때 앞 곡의 소리 조절이 남아 겹치지 않게
	var tw := create_tween().set_parallel(true); mtw = tw
	tw.tween_property(front, "volume_db", -60.0, 1.2)
	if s != null:
		back.stream = s; back.volume_db = -60.0; back.play()
		tw.tween_property(back, "volume_db", db(music_vol * .8 * ducked), 1.4)
		tw.chain().tween_callback(func(): if front == back: back.volume_db = db(music_vol * .8 * ducked))
	front = back

func set_music_vol(v: float) -> void:
	music_vol = v
	if front.playing: front.volume_db = db(music_vol * .8 * ducked)

# 목소리가 나오는 동안 배경음을 낮췄다가 끝나면 되돌림
var ducked := 1.0
var dtw: Tween
func duck(on: bool) -> void:
	var to := .4 if on else 1.0
	if is_equal_approx(to, ducked): return
	ducked = to
	if dtw and dtw.is_valid(): dtw.kill()
	if mtw and mtw.is_valid() and mtw.is_running(): return      # 곡이 바뀌는 중이면 그쪽 목표가 이미 반영됨
	dtw = create_tween(); dtw.tween_property(front, "volume_db", db(music_vol * .8 * ducked), .25 if on else .8)

# 둘레 소리(비·새·밤벌레·장터 웅성거림): 배경음과 따로 도는 한 줄. 장면이 바뀌면 부드럽게 갈아탐
var amb_p := AudioStreamPlayer.new()
var amb_name := ""
var amb_vol := 0.0
var atw: Tween
func amb(name: String, vol := 1.0) -> void:
	if name != "" and not ResourceLoader.exists("res://sound/sfx/%s.ogg" % name): name = ""
	if name == amb_name and is_equal_approx(vol * sfx_vol, amb_vol): return
	if amb_p.get_parent() == null: add_child(amb_p)
	if atw and atw.is_valid(): atw.kill()
	atw = create_tween()
	var target := db(sfx_vol * vol)
	if name == amb_name: atw.tween_property(amb_p, "volume_db", target, .8)
	else:
		if amb_p.playing: atw.tween_property(amb_p, "volume_db", -60.0, .5)
		if name == "": atw.tween_callback(amb_p.stop)
		else:
			var s := _stream("res://sound/sfx/%s.ogg" % name, true)
			atw.tween_callback(func(): amb_p.stream = s; amb_p.volume_db = -50.0; amb_p.play())
			atw.tween_property(amb_p, "volume_db", target, .9)
	amb_name = name; amb_vol = vol * sfx_vol

# ---------------- 효과음 ----------------
# 전체적으로 크다는 의견 → 모든 효과음을 한 단계(약 -3dB) 낮춤
const MASTER := .68
const GAIN := {hit = .45, coin = .5, coin2 = .5, click = .55, step = .5, hurt = .55, die = .6, arrow = .55, eorb = .5, pickup = .6, item = .7, boom = .75, arcane = .5, fire = .75, creak = .6, chest = .7, levelup = .8, roar = .8, die_boss = .85, bolt_storm = .5, bolt_frost = .5, hit_fire = .45, hit_storm = .4, hit_frost = .45, die_bone = .6, die_slime = .6, efire = .55, melee = .4, growl = .4, wallhit = .35, ward_hit = .5, tele = .4, phurt = .55, done = .8, boss = .85}
# 새 효과음(el_*)이 있으면 그것을, 여러 벌(el_이름, el_이름2, el_이름3)이면 번갈아, 없으면 예전 소리. 예전에도 없던 소리는 OLD 의 비슷한 소리("" = 조용)
const OLD := {coin2 = "el_coin", step = "cs_smarble1", bolt_storm = "arcane", bolt_frost = "arcane", hit_fire = "hit", hit_storm = "hit", hit_frost = "hit", die_bone = "die", die_slime = "die", efire = "eorb", done = "levelup", boss = "roar", die_boss = "roar",
	melee = "", ward_hit = "", growl = "", wallhit = "", tele = ""}
const GAP := {growl = 2600, melee = 110, ward_hit = 180, tele = 700, phurt = 160, hit = 55, hit_fire = 55, hit_storm = 90, hit_frost = 55}      # 같은 소리 사이 최소 간격(ms)
var alts := {}
var alt_last := {}
func _pick(name: String) -> AudioStream:
	if not alts.has(name):
		var l: Array = []
		for k in ["", "2", "3", "4"]:
			var p := "res://sound/sfx/el_%s%s.ogg" % [name, k]
			if ResourceLoader.exists(p): l.append(p)
		if l.is_empty():
			var o: String = OLD.get(name, name)
			if o != "": l.append("res://sound/sfx/%s.ogg" % o)
		alts[name] = l
	var L: Array = alts[name]
	if L.is_empty(): return null
	var i := randi() % L.size()
	if L.size() > 1 and i == int(alt_last.get(name, -1)): i = (i + 1) % L.size()
	alt_last[name] = i
	return _stream(L[i])
func play(name: String, vol := 1.0, pitch_var := .08) -> void:
	if sfx_vol <= .01: return
	var now := Time.get_ticks_msec()
	if last.get(name, -9000) > now - int(GAP.get(name, 45)): return
	last[name] = now
	var s := _pick(name)
	if s == null: return
	var p: AudioStreamPlayer = null
	for q in pool:
		if not q.playing:
			p = q; break
	if p == null: p = pool[randi() % pool.size()]
	p.stream = s; p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.volume_db = db(sfx_vol * vol * MASTER * GAIN.get(name, .85)); p.play()

const LOOP_GAIN := {storm = .6, frost = .75}
# 누르고 있는 동안 계속 나는 소리(번개·냉기 숨결)
func loop(name: String) -> void:
	if name == loop_name: return
	loop_name = name
	if name == "":
		var tw := create_tween(); tw.tween_property(loop_p, "volume_db", -60.0, .15); tw.tween_callback(_loop_off); return
	loop_p.stream = _stream("res://sound/sfx/%s%s.ogg" % ["el_" if ResourceLoader.exists("res://sound/sfx/el_%s.ogg" % name) else "", name], true)
	var target := db(sfx_vol * MASTER * LOOP_GAIN.get(name, .6))
	loop_p.volume_db = target - 14.0; loop_p.play()
	create_tween().tween_property(loop_p, "volume_db", target, .12)   # 부드럽게 시작

func _loop_off() -> void:
	if loop_name == "": loop_p.stop()
