class_name StoneGate
extends Node2D
## 第一夜頭目「石門守像」。流程在 BossBrain；這裡畫預警、落石、霧波，並判定打中主角。
## 第一階段：門柱拳擊（地面裂紋光）、拱頂落石（地上先有影子）。
## 第二階段：門心長夜殼，舉燈照 1.2 秒才碎；加入橫掃全場的霧波。
## 第三階段：落石變多，大招後跪下喘息。

signal hurt_player(amount: int, from_x: float)
signal announce(text: String)
signal awakened
signal phase_changed(phase: int)
## 半血狂怒（月下鳴鐘機制 5/6）
signal enraged
signal defeated
## 倒下落地那一下（#33 A1）：main 照這個頓幀、震鏡頭
signal fall_impact(hitstop_ms: float, shake_px: float, shake_ms: float)
## 音效提示：telegraph、slam、rock、mist、charge、volley、shellBreak
signal cue(id: String)

const TEXTURE_PATH := "res://assets/enemies/stone-gate-front.webp"
const LOOK_HEIGHT := 400.0
## 第一夜石門守像的五個施法姿勢（ChatGPT 畫）：待機、舉拳、砸地、浮石、跪地
const CAST_DIR := "res://assets/bosses/night1-cast/"
## B 類新圖（還沒到）：倒下四格 fall_1–fall_4 ＋ fall.json（欄位和 poses.json 一樣），有就用，沒有就換 pose_5
const FALL_DIR := "res://assets/bosses/night1-fall/"
var poses := {}
var pose_meta := {}
var pose_name := ""
## 這一夜頭目畫出來的高度：借石門守像時固定 400，有自己的圖就照 nights.json 的 look.height
var look_height := LOOK_HEIGHT
## 胸口花形門心在身高的 49% 處（ChatGPT 三視圖正面）
const HEART_RATIO := 0.49
## 地面頂端；七夜都是 600（Night.GROUND_TOP）
const G := 600.0
## 守像站在 G + 6，本地座標的地面線
const GROUND_LOCAL := -6.0
## 特效圖（assets/fx，FxArt）的縮放
const SLAM_CRACK_SCALE := 0.72
const NIGHT_SHELL_RADIUS := 182.0
## 落石、光球落地揚起的灰塵播多久
const IMPACT_MS := 450.0
const DUST_TINT := Color(0.78, 0.78, 0.74)
## 霧波：偏冷的灰藍、半透明，和白貓分得開（美術總監 P3：之前純白 0.8，和白貓同色）
const MIST_TINT := Color(0.6, 0.74, 0.88)
const MIST_ALPHA := 0.55
var impacts: Array = []      # {"x", "at", "chips"}
## 相加混色的特效層（在守像前面）
var glow_layer: FxLayer

var brain := BossBrain.new(Night.STONE_GATE_BOSS)
var sprite: Sprite2D
var base_scale := 1.0
var telegraph_attack := ""
var telegraph_start := 0.0
var telegraph_until := 0.0
var rocks: Array = []        # {"x", "state": "shadow"/"falling", "y", "damage", "done"}
var wave = null              # {"left", "right", "damage", "hit_done"}
## 第二夜起的招式：衝撞和彈幕
var charge_target := 0.0
var charge = null            # {"from", "to", "start", "dur", "damage", "hit_done"}
var volley_marks: Array = [] # 地上的落點 x
var shots: Array = []        # {"from", "to", "start", "damage", "done"}
var shell_progress := 0.0
var flash_until := 0.0
var _now := 0.0
var base_tint := Color.WHITE
## 受擊框的寬度：石門守像 240；自己的圖照畫面寬度算，人形頭目比較窄
var box_w := 240.0
## 出手動作：出手那一刻的時間（往前撲、壓扁再彈回）
var strike_at := -9999.0
var strike_attack := ""
## 受擊晃一下、被打倒後的崩落動畫（EnemyFx）
var hurt_at := -9999.0
var defeated_at := -1.0
## 倒下怎麼畫：EnemyFx.FALL_SINGLE（只有一張圖）／FALL_POSE（換 pose_5）／FALL_ART（倒下四格）
var fall_mode := EnemyFx.FALL_SINGLE
## 被打倒那一刻的姿勢（倒下前 450 ms 停在這一格）
var defeat_pose := ""
var _fall_prev := -1.0
var _fall_pieces: Array = []
## 一般混色、畫在守像前面的特效層：倒下的碎石和落地灰塵（第二波從拱門掉下來，畫在後面會被身體擋住）
var front_layer: FxLayer


func _ready() -> void:
	position = Vector2(Night.BOSS_X, G + 6.0)
	# 第二夜以後的頭目還沒有自己的圖，先用石門守像染上該夜的顏色
	var look: Dictionary = Night.def.boss.look
	var own_art := own_art_path(Night.index)
	var has_own := own_art != ""
	if Night.index > 0 and look.has("tint") and not has_own:
		base_tint = Color.hex((int(look.tint) << 8) | 0xff)
	sprite = Sprite2D.new()
	# 有 ChatGPT 畫的這一夜頭目（assets/bosses/night<N>-boss.webp，面朝左）就用，不然借石門守像
	if has_own:
		look_height = float(look.get("height", LOOK_HEIGHT))
	var texture: Texture2D = load(own_art if has_own else TEXTURE_PATH)
	sprite.texture = texture
	sprite.centered = false
	base_scale = look_height / float(texture.get_height())
	sprite.scale = Vector2(base_scale, base_scale)
	sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
	box_w = box_width_for(Night.index)
	if Night.index == 0 and FileAccess.file_exists(CAST_DIR + "poses.json"):
		pose_meta = JSON.parse_string(FileAccess.get_file_as_string(CAST_DIR + "poses.json"))
		for key in pose_meta:
			poses[key] = load(CAST_DIR + key + ".webp")
		# 待機姿勢的高度對齊原本的 400，其他姿勢照同一個比例（舉手的會比較高）
		base_scale = look_height / float(pose_meta.pose_1.base_y)
		_set_pose("pose_1")
		fall_mode = EnemyFx.FALL_POSE
		# 倒下四格（B1、B2）：和施法姿勢共用 base_scale（切圖時 fall_2 跪姿高度對齊 pose_5）
		if FileAccess.file_exists(FALL_DIR + "fall.json"):
			var fall_meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(FALL_DIR + "fall.json"))
			if fall_meta is Dictionary and has_fall_frames(fall_meta):
				for key in fall_meta:
					if ResourceLoader.exists(FALL_DIR + key + ".webp"):
						pose_meta[key] = fall_meta[key]
						poses[key] = load(FALL_DIR + key + ".webp")
				fall_mode = EnemyFx.FALL_ART
	add_child(sprite)
	sprite.material = HitFlash.material()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	front_layer = FxArt.add_layer(self, _draw_front, false)
	glow_layer = FxArt.add_layer(self, _draw_glow, true)


## fall.json 裡 fall_1–fall_4 四格都要有 base_x、base_y 才換成倒下四格
static func has_fall_frames(meta: Dictionary) -> bool:
	for i in range(1, 5):
		var m: Variant = meta.get("fall_%d" % i)
		if not (m is Dictionary) or not m.has("base_x") or not m.has("base_y"):
			return false
	return true


func _set_pose(key: String) -> void:
	if not poses.has(key):
		return
	pose_name = key
	var meta: Dictionary = pose_meta[key]
	sprite.texture = poses[key]
	# 腳底中心對齊站位；翻面時圖左右顛倒，腳的位置要跟著鏡射
	var bx := float(meta.base_x)
	if sprite.flip_h:
		bx = float(sprite.texture.get_width()) - bx
	sprite.offset = Vector2(-bx, -float(meta.base_y))


## 依狀態挑姿勢：硬直、跪地、倒下用跪地；砸地和衝撞蓄力舉拳；落石、彈幕、霧浪蓄力時石頭浮起；
## 砸地和霧浪出手後半秒是砸地；吼叫也舉拳；其他時候待機
static func cast_frame(mode: String, attack: String, since_strike: float, struck: String) -> String:
	if mode == "stagger" or mode == "kneel" or mode == "defeated":
		return "pose_5"
	if attack == "slam" or attack == "charge":
		return "pose_2"
	if attack == "rockfall" or attack == "volley" or attack == "mist_wave":
		return "pose_4"
	if since_strike < 500.0 and (struck == "slam" or struck == "mist_wave"):
		return "pose_3"
	if mode == "roar":
		return "pose_2"
	return "pose_1"


## 受擊框寬度：石門守像 240；有自己的圖時照畫面寬度的 85%（120 到 240）。night_index 要是目前載入的夜晚（讀 Night.def）
static func box_width_for(night_index: int) -> float:
	var own := own_art_path(night_index)
	if own == "":
		return 240.0
	var texture: Texture2D = load(own)
	var look: Dictionary = Night.all[night_index].boss.look
	var k := float(look.get("height", LOOK_HEIGHT)) / float(texture.get_height())
	return clampf(texture.get_width() * k * 0.85, 120.0, 240.0)


## 待機時受擊框在世界上的左右範圍（站在 Night.BOSS_X）
static func idle_hurt_span(night_index: int, boss_x: float) -> Vector2:
	var w := box_width_for(night_index)
	return Vector2(boss_x - w / 2.0, boss_x + w / 2.0)


static func own_art_path(night_index: int) -> String:
	var path := "res://assets/bosses/night%d-boss.webp" % (night_index + 1)
	return path if night_index > 0 and ResourceLoader.exists(path) else ""


func heart_point() -> Vector2:
	return global_position + Vector2(0, -look_height * HEART_RATIO)


func hurt_box() -> Rect2:
	return Rect2(position.x - box_w / 2.0, position.y - look_height, box_w, look_height)


func active() -> bool:
	return brain.mode != "dormant" and brain.mode != "defeated"


## 讀檔接結尾時用：這一夜的頭目已經打倒過，不再出現（不畫、不打、不觸發競技場）
func mark_gone() -> void:
	brain.mode = "defeated"
	visible = false


func awaken(now: float) -> void:
	brain.awaken(now)


func tick(now: float, delta_ms: float, player: Player) -> void:
	_now = now
	for event in brain.step(now):
		_handle(event, now, player)
	_update_rocks(now, delta_ms, player)
	_update_wave(delta_ms, player, now)
	_update_charge(now, player)
	_update_shots(now, player)
	if charge == null and active() and player != null:
		sprite.flip_h = player.global_position.x > position.x
	var tint := base_tint  # 新圖本身已經上好色
	if brain.mode == "stagger" or brain.mode == "kneel":
		tint = Color8(0xff, 0xd8, 0xb0)
	sprite.modulate = tint
	# 受擊：暖白閃（HitFlash），不再整隻染紅（美術總監 P3）
	HitFlash.set_amount(sprite, HitFlash.amount(now, flash_until))
	var face := 1.0 if sprite.flip_h else -1.0
	var progress := 0.0
	if telegraph_attack != "":
		progress = clampf((now - telegraph_start) / maxf(1.0, telegraph_until - telegraph_start), 0.0, 1.0)
	var pz := cast_pose(brain.mode, telegraph_attack, progress, now - strike_at, strike_attack, now)
	var motion := 1.0
	if not poses.is_empty():
		# 有姿勢圖時動作由圖表現，程式的上抬和傾斜只留三成
		_set_pose(cast_frame(brain.mode, telegraph_attack, now - strike_at, strike_attack))
		motion = 0.3
	# 受擊：被打中那一下往後晃、往後仰、壓扁一點（頭目很重，只有小兵的一半）
	var hp := EnemyFx.hurt_pose(now - hurt_at)
	var back := hurt_offset(now - hurt_at, face)
	var sc := body_scale(pz, hp, motion)
	sprite.position = Vector2(float(pz.shake) * face + float(back.x), -float(pz.lift) * motion)
	sprite.rotation = float(pz.lean) * face * motion + float(back.rot)
	sprite.scale = Vector2(base_scale * sc.x, base_scale * sc.y)
	if brain.mode == "defeated":
		_tick_fall(now, face)
	impacts = impacts.filter(func(h): return now - float(h.at) < IMPACT_MS)
	queue_redraw()
	glow_layer.queue_redraw()


## 倒下（#33 A1）：不旋轉、不壓扁、不斜抬；停住 → 晃 → 換跪地（或倒下四格）抬起再砸到地面 → 彈一下 → 靜止當殘骸。
## 顏色往冷灰漸變（最暗 0.72），落地那一下發 fall_impact 讓 main 頓幀、震鏡頭；碎石和灰塵在 _draw_front
func _tick_fall(now: float, face: float) -> void:
	var since := now - defeated_at if defeated_at >= 0.0 else EnemyFx.BOSS_FALL_MS
	var fall := EnemyFx.boss_fall(since, fall_mode)
	if not poses.is_empty():
		var frame := String(fall.frame)
		if frame == "":
			frame = defeat_pose if defeat_pose != "" else "pose_5"
		_set_pose(frame)
	sprite.rotation = float(fall.rot)
	sprite.position = Vector2(float(fall.shake) + float(fall.recoil) * face, -float(fall.lift))
	sprite.scale = Vector2(base_scale * float(fall.sx), base_scale * float(fall.sy))
	sprite.modulate = EnemyFx.boss_fall_tint(base_tint, float(fall.grey))
	for hit in EnemyFx.boss_fall_impacts(fall_mode):
		if EnemyFx.crossed(_fall_prev, since, float(hit.at)):
			fall_impact.emit(float(hit.hitstop), float(hit.shake_px), float(hit.shake_ms))
	_fall_prev = since
	front_layer.queue_redraw()


## 身體的等比／壓扁倍率（A7）：同一時間只取一組變形——受擊那 180 ms 只用受擊的（頭目減半），
## 不和施法的相乘；有姿勢圖時施法的壓扁也只留三成；任何時候都夾在 ±6%
static func body_scale(pz: Dictionary, hp: Dictionary, motion: float) -> Vector2:
	var sx := 1.0 + (float(pz.sx) - 1.0) * motion
	var sy := 1.0 + (float(pz.sy) - 1.0) * motion
	if bool(hp.get("active", false)):
		sx = 1.0 + (float(hp.sx) - 1.0) * 0.5
		sy = 1.0 + (float(hp.sy) - 1.0) * 0.5
	return Vector2(EnemyFx.clamp_squash(sx), EnemyFx.clamp_squash(sy))


## 頭目的施法姿勢。每招蓄力不同：
## 砸地 slam 舉高往後仰、落石 rockfall 往上長高、霧浪 mist_wave 壓低蓄力、衝撞 charge 前傾壓低、彈幕 volley 往後仰長高；
## 蓄力最後 30% 會抖；出手瞬間往前撲、壓扁再彈回；硬直和跪地往下沉；待機時慢慢呼吸
static func cast_pose(mode: String, attack: String, p: float, since_strike: float, struck: String, now: float) -> Dictionary:
	var out := {"lift": 0.0, "lean": 0.0, "sx": 1.0, "sy": 1.0, "shake": 0.0}
	if attack != "":
		match attack:
			"slam":
				out.lift = 22.0 * p
				out.lean = -0.12 * p
				out.sy = 1.0 + 0.08 * p
				out.sx = 1.0 - 0.04 * p
			"rockfall", "volley":
				out.lift = 10.0 * p
				out.lean = -0.08 * p
				out.sy = 1.0 + 0.1 * p
				out.sx = 1.0 - 0.05 * p
			"mist_wave":
				out.sy = 1.0 - 0.1 * p
				out.sx = 1.0 + 0.08 * p
			"charge":
				out.lean = 0.16 * p
				out.sy = 1.0 - 0.07 * p
				out.sx = 1.0 + 0.05 * p
		if p > 0.7:
			out.shake = sin(now / 18.0) * 4.0 * (p - 0.7) / 0.3
	elif since_strike < 320.0:
		var k := 1.0 - since_strike / 320.0
		var bounce := sin(k * PI)
		out.lean = (0.06 if struck == "mist_wave" else 0.18) * k
		out.sx = 1.0 + 0.1 * bounce
		out.sy = 1.0 - 0.1 * bounce
	elif struck == "charge" and since_strike < 460.0:
		out.lean = 0.14
	elif mode == "stagger" or mode == "kneel":
		out.sy = 0.9
		out.sx = 1.05
		out.lean = sin(now / 60.0) * 0.03
	else:
		out.sy = 1.0 + 0.02 * sin(now / 520.0)
		out.lift = 3.0 * sin(now / 520.0)
	return out


func take_hit(amount: float, now: float) -> Dictionary:
	var result := brain.damage(amount, now)
	if result.dealt > 0:
		flash_until = now + 90.0
		hurt_at = now
	for event in result.events:
		_handle(event, now, null)
	return result


func expose(lit: bool, delta_ms: float, now: float) -> bool:
	var result := brain.expose_shell(lit, delta_ms, now)
	shell_progress = result.progress
	if result.broke:
		announce.emit("夜殼碎了　・　趁現在攻擊")
		cue.emit("shellBreak")
	return result.broke


func _handle(event: Dictionary, now: float, player) -> void:
	match event.type:
		"awakened":
			awakened.emit()
		"telegraph":
			telegraph_attack = event.attack
			telegraph_start = now
			telegraph_until = now + float(event.duration_ms)
			cue.emit("telegraph")
			if event.attack == "rockfall" and player != null:
				_spawn_rocks(int(event.count), player.global_position.x)
			elif event.attack == "charge" and player != null:
				charge_target = Night.ARENA_LEFT + 200.0 if player.global_position.x < position.x else Night.ARENA_RIGHT - 200.0
				announce.emit("%s要衝過來了　・　跳起來或閃避" % brain.boss_def.name)
			elif event.attack == "volley" and player != null:
				volley_marks = BossBrain.volley_targets(int(event.count), player.global_position.x, Night.ARENA_LEFT, Night.ARENA_RIGHT)
		"strike":
			telegraph_attack = ""
			strike_at = now
			strike_attack = String(event.attack)
			var strike_cue: String = {"slam": "slam", "rockfall": "rock", "mist_wave": "mist",
				"charge": "charge", "volley": "volley"}.get(strike_attack, "")
			if strike_cue != "":
				cue.emit(strike_cue)
			match event.attack:
				"slam":
					if player != null and BossBrain.ground_slam_hits(position.x, player.global_position.x, player.is_on_floor(), float(event.reach)):
						hurt_player.emit(int(event.damage), position.x)
				"rockfall":
					for rock in rocks:
						rock["state"] = "falling"
						rock["damage"] = int(event.damage)
				"mist_wave":
					wave = {"left": position.x - Tuning.FEEL.wave_start_px, "right": position.x + Tuning.FEEL.wave_start_px, "damage": int(event.damage), "hit_done": false}
				"charge":
					charge = {"from": position.x, "to": charge_target, "start": now, "dur": 460.0, "damage": int(event.damage), "hit_done": false}
				"volley":
					for i in volley_marks.size():
						shots.append({"from": position.x, "to": float(volley_marks[i]), "start": now + i * 70.0, "damage": int(event.damage), "done": false})
					volley_marks.clear()
		"enrage":
			announce.emit("%s陷入狂怒　・　留意連斬" % brain.boss_def.name)
			cue.emit("slam")
			enraged.emit()
		"phase":
			charge = null
			volley_marks.clear()
			phase_changed.emit(int(event.phase))
		"defeated":
			defeated_at = now
			defeat_pose = pose_name
			_fall_prev = -1.0
			_fall_pieces = EnemyFx.boss_pieces(box_w / 2.0, look_height, fall_mode)
			rocks.clear()
			wave = null
			charge = null
			shots.clear()
			volley_marks.clear()
			telegraph_attack = ""
			defeated.emit()


func _spawn_rocks(count: int, player_x: float) -> void:
	rocks.clear()
	var xs := [player_x]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_now)
	for i in range(1, count):
		xs.append(rng.randf_range(Night.ARENA_LEFT + 80.0, Night.ARENA_RIGHT - 120.0))
	for x in xs:
		rocks.append({"x": clampf(x, Night.ARENA_LEFT + 60.0, Night.ARENA_RIGHT - 60.0), "state": "shadow", "y": -60.0, "damage": 0, "done": false})


func _update_rocks(now: float, delta_ms: float, player: Player) -> void:
	var dt := delta_ms / 1000.0
	for rock in rocks:
		if rock.state != "falling" or rock.done:
			continue
		rock["y"] += Tuning.FEEL.rockfall_speed * dt
		if rock.y >= G - 20.0:
			rock["done"] = true
			impacts.append({"x": float(rock.x), "at": now, "chips": true})
			var p := player.global_position
			if absf(p.x - float(rock.x)) < Tuning.FEEL.rockfall_half_width_px and p.y > G - Tuning.FEEL.rockfall_height_px:
				hurt_player.emit(int(rock.damage), float(rock.x))
	rocks = rocks.filter(func(r): return not r.done)


func _update_wave(delta_ms: float, player: Player, now: float) -> void:
	if wave == null:
		return
	var step: float = Tuning.FEEL.wave_speed * delta_ms / 1000.0
	wave["left"] -= step
	wave["right"] += step
	var p := player.global_position
	var low: bool = p.y > G - Tuning.FEEL.wave_height_px
	var radius: float = Tuning.FEEL.wave_half_width_px
	if not wave.hit_done and low and (absf(p.x - wave.left) < radius or absf(p.x - wave.right) < radius):
		if not player.is_invulnerable(now):
			wave["hit_done"] = true
			hurt_player.emit(int(wave.damage), position.x)
	if wave.left < Night.ARENA_LEFT - 80.0 and wave.right > Night.ARENA_RIGHT + 80.0:
		wave = null


func _update_charge(now: float, player: Player) -> void:
	if charge == null:
		return
	var t := clampf((now - float(charge.start)) / float(charge.dur), 0.0, 1.0)
	var previous := position.x
	position.x = lerpf(float(charge.from), float(charge.to), t * t)
	if player != null and not charge.hit_done and not player.is_invulnerable(now):
		var height := G - player.global_position.y
		if BossBrain.charge_hits(previous, position.x, player.global_position.x, height):
			charge["hit_done"] = true
			hurt_player.emit(int(charge.damage), previous)
	if t >= 1.0:
		charge = null


func _update_shots(now: float, player: Player) -> void:
	for shot in shots:
		if shot.done or now < float(shot.start):
			continue
		if now - float(shot.start) >= 520.0:
			shot["done"] = true
			impacts.append({"x": float(shot.to), "at": now, "chips": false})
			var p := player.global_position if player != null else Vector2(-9999, 0)
			if absf(p.x - float(shot.to)) < 50.0 and p.y > G - 200.0:
				hurt_player.emit(int(shot.damage), float(shot.to))
	shots = shots.filter(func(s): return not s.done)


## 受擊位移：往背對主角的方向晃、往後仰（face 是守像面向，1 朝右、-1 朝左）
## 之前 x 和旋轉都乘了負號，被打時反而往主角那邊撲（任務 #13）
static func hurt_offset(since: float, face: float) -> Dictionary:
	var hp := EnemyFx.hurt_pose(since)
	return {"x": float(hp.shift) * 0.5 * face, "rot": float(hp.lean) * 0.25 * face}


## 一般混色的特效：落石、霧波、灰塵、碎石（畫在守像後面）
func _draw() -> void:
	var origin := -position  # 用世界座標畫
	var progress := _telegraph_progress()
	if telegraph_attack == "mist_wave":
		# 霧波預備：從 0.3 長到 0.6 倍、越來越濃，左右各一張
		var k := lerpf(0.3, 0.6, progress)
		var c := Color(MIST_TINT, lerpf(0.25, MIST_ALPHA, progress))
		FxArt.draw_at(self, "mist_wave", "base_center", Vector2(30.0, GROUND_LOCAL), k, c)
		FxArt.draw_at(self, "mist_wave", "base_center", Vector2(-30.0, GROUND_LOCAL), k, c, true)
	# 落石陰影（assets/fx 的 rock_shadow_1–3，Sprint 2 新圖）：預備時由小到大換格、越來越濃；落下中用最大那格
	for rock in rocks:
		var p := progress if rock.state == "shadow" else 1.0
		_draw_rock_shadow(Vector2(float(rock.x) + origin.x, GROUND_LOCAL), p)
	for rock in rocks:
		if rock.state == "falling":
			var at := Vector2(float(rock.x) + origin.x, float(rock.y) + origin.y)
			FxArt.draw_at(self, "fall_rock", "rock_center", at, 0.33)
	if wave != null:
		FxArt.draw_at(self, "mist_wave", "base_center", Vector2(float(wave.left) + origin.x, GROUND_LOCAL), 0.6, Color(MIST_TINT, MIST_ALPHA), true)
		FxArt.draw_at(self, "mist_wave", "base_center", Vector2(float(wave.right) + origin.x, GROUND_LOCAL), 0.6, Color(MIST_TINT, MIST_ALPHA))
	for hit in impacts:
		var t := clampf((_now - float(hit.at)) / IMPACT_MS, 0.0, 1.0)
		var at := Vector2(float(hit.x) + origin.x, GROUND_LOCAL)
		FxArt.draw_at(self, "impact_dust", "base_center", at, lerpf(0.3, 0.42, t), Color(DUST_TINT, sin((1.0 - t) * PI * 0.5) * 0.7))
		if hit.chips:
			FxArt.draw_at(self, "rock_chips", "center", at + Vector2(0, -20.0 * t - 10.0), 0.3, Color(1, 1, 1, 1.0 - t), int(hit.x) % 2 == 0)


## 落石陰影貼在地面頂上：壓扁成地上的橢圓（ROCK_SHADOW_SQUASH），同一張疊兩次，
## 不然 0.35–0.63 的透明度在暗色地面上幾乎看不見（CI 50072483519 截圖只差 10–16 灰階）
func _draw_rock_shadow(at: Vector2, p: float) -> void:
	var key := rock_shadow_key(p)
	var tex := FxArt.texture(key)
	if tex == null:
		return
	var k := FxArt.fit_scale(ROCK_SHADOW_SCALE)
	draw_set_transform(at, 0.0, Vector2(k, k * ROCK_SHADOW_SQUASH))
	for _i in ROCK_SHADOW_LAYERS:
		draw_texture(tex, -FxArt.anchor(key, "center"), Color(1, 1, 1, rock_shadow_alpha(p)))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## 相加混色的特效（畫在守像前面）：砸地裂紋、衝撞和落點預警、光球、門心、夜殼、施法光環
func _draw_glow(layer: CanvasItem) -> void:
	var origin := -position
	var progress := _telegraph_progress()
	# 預警不透明度從 0.5 起（驗收要求 ≥ 0.5）
	var warn := Color(1, 1, 1, lerpf(0.5, 1.0, progress))
	if telegraph_attack != "":
		_draw_cast_aura(layer, progress)
	elif _now - strike_at < 260.0:
		var k := 1.0 - (_now - strike_at) / 260.0
		FxArt.draw_at(layer, "night_shell", "ring_center", Vector2(0, -look_height * 0.5), lerpf(0.6, 1.0, 1.0 - k), Color(1.0, 0.85, 0.6, 0.5 * k))
	if telegraph_attack == "slam":
		var reach: float = Night.STONE_GATE_BOSS.attacks.slam.reach
		var crack := Color(1.0, 0.85, 0.65, warn.a)
		FxArt.draw_at(layer, "slam_crack", "center", Vector2(reach / 2.0, GROUND_LOCAL - 4.0), SLAM_CRACK_SCALE, crack)
		FxArt.draw_at(layer, "slam_crack", "center", Vector2(-reach / 2.0, GROUND_LOCAL - 4.0), SLAM_CRACK_SCALE, crack, true)
	elif telegraph_attack == "charge":
		# 衝撞路線上並排幾張地面預警，不拉寬單張
		for x in charge_marks(0.0, charge_target - position.x):
			FxArt.draw_at(layer, "ground_warn", "hot_spot", Vector2(float(x), GROUND_LOCAL), 0.3, warn)
	for x in volley_marks:
		FxArt.draw_at(layer, "ground_warn", "hot_spot", Vector2(float(x) + origin.x, GROUND_LOCAL), lerpf(0.2, 0.25, progress), warn)
	for shot in shots:
		if _now < float(shot.start):
			continue
		var t := clampf((_now - float(shot.start)) / 520.0, 0.0, 1.0)
		var at := shot_point(shot, t) + origin
		var ahead := shot_point(shot, minf(1.0, t + 0.02)) + origin
		var dir := (ahead - at).angle() if ahead != at else 0.0
		FxArt.draw_at(layer, "gold_orb", "hot_spot", at, 0.4, Color.WHITE, false, dir)
		FxArt.draw_at(layer, "ground_warn", "hot_spot", Vector2(float(shot.to) + origin.x, GROUND_LOCAL), 0.25, Color(1, 1, 1, 0.6 + 0.4 * t))
	# 落石不再用地面預警光條：陰影圖畫在一般混色層（_draw），見 rock_shadow_key
	# 門心：亮著的核心；有夜殼時外面一圈殼
	if active():
		var heart := Vector2(0, -look_height * HEART_RATIO)
		FxArt.draw_at(layer, "star_spark", "hot_spot", heart, 0.12, Color(1, 1, 1, 0.55 if brain.mode != "stagger" else 0.95), false, -PI / 2.0)
		if brain.shell_intact:
			FxArt.draw_at(layer, "night_shell", "ring_center", heart, 40.0 / NIGHT_SHELL_RADIUS, Color(1, 1, 1, 0.35 + shell_progress * 0.6))
	elif brain.mode == "defeated" and defeated_at >= 0.0:
		# 倒下：門心一開始放大到 0.3 全亮、hit_spark 一閃，之後縮小變暗，450–600 熄滅（A1）
		var fall := EnemyFx.boss_fall(_now - defeated_at, fall_mode)
		var heart := _heart_local()
		if float(fall.heart_a) > 0.0:
			FxArt.draw_at(layer, "star_spark", "hot_spot", heart, float(fall.heart_k), Color(1, 1, 1, float(fall.heart_a)), false, -PI / 2.0)
		if float(fall.spark_a) > 0.0:
			FxArt.draw_at(layer, "hit_spark", "hot_spot", heart, 0.35, Color(1, 1, 1, float(fall.spark_a)))


## 落石陰影：三格由小到大（rock_shadow_1 207、2 297、3 481 寬），同一個縮放，所以換格就是長大。
## 顯示寬約 50 → 70 → 115 px（落石圖 0.33 倍約 106 寬）
const ROCK_SHADOW_SCALE := 0.26
## 陰影壓扁成地上的橢圓（高度 × 0.75）、疊兩層
const ROCK_SHADOW_SQUASH := 0.75
const ROCK_SHADOW_LAYERS := 2


static func rock_shadow_key(progress: float) -> String:
	return "rock_shadow_%d" % (1 + clampi(int(progress * 3.0), 0, 2))


## 陰影圖本身的 alpha 最高約 0.35–0.63，再乘這個：預備一開始 0.8、落下前 1
static func rock_shadow_alpha(progress: float) -> float:
	return lerpf(0.8, 1.0, clampf(progress, 0.0, 1.0))


func _telegraph_progress() -> float:
	if telegraph_attack == "":
		return 0.0
	return clampf((_now - telegraph_start) / maxf(1.0, telegraph_until - telegraph_start), 0.0, 1.0)


## 光球在第 t（0 到 1）的世界座標：拋物線從頭目飛到落點
static func shot_point(shot: Dictionary, t: float) -> Vector2:
	var sx := lerpf(float(shot.from), float(shot.to), t)
	var sy := lerpf(G - 220.0, G - 20.0, t) - sin(t * PI) * 180.0
	return Vector2(sx, sy)


## 衝撞預警的位置（相對頭目）：沿路線每 130 px 一張，至少兩張、最多六張
static func charge_marks(from_x: float, to_x: float) -> Array:
	var length := absf(to_x - from_x)
	var n := clampi(int(round(length / 130.0)) + 1, 2, 6)
	var out: Array = []
	for i in n:
		out.append(lerpf(from_x, to_x, (float(i) + 0.5) / float(n)))
	return out


## 蓄力光：身後一圈慢慢變亮的夜殼光環，加上往上飄的星火；顏色跟招式走
func _draw_cast_aura(layer: CanvasItem, p: float) -> void:
	var col := Color(1.0, 0.72, 0.4)
	if telegraph_attack == "mist_wave":
		col = Color(0.75, 0.85, 0.9)
	elif telegraph_attack == "volley" or telegraph_attack == "rockfall":
		col = Color(1.0, 0.86, 0.55)
	var center := Vector2(0, -look_height * 0.52)
	var ring := look_height * (0.45 + 0.03 * sin(_now / 90.0)) / NIGHT_SHELL_RADIUS
	FxArt.draw_at(layer, "night_shell", "ring_center", center, ring, Color(col, 0.2 + 0.4 * p))
	for i in 8:
		var sd := float(i) * 37.0
		var t := fmod(_now / 900.0 + sd / 100.0, 1.0)
		var at := Vector2(sin(sd) * look_height * 0.35, -t * look_height * 0.9)
		FxArt.draw_at(layer, "star_spark", "hot_spot", at, 0.05 + 0.03 * (1.0 - t), Color(col, (1.0 - t) * p), false, -PI / 2.0)


## 門心在畫面上的位置（本地座標）：跟著現在這一格姿勢的高度和位移（跪地時門心比較低）
func _heart_local() -> Vector2:
	var h := look_height
	if pose_meta.has(pose_name):
		h = float(pose_meta[pose_name].base_y) * base_scale
	return Vector2(sprite.position.x, sprite.position.y - h * HEART_RATIO)


## 畫在守像前面的一般混色特效：倒下的碎石（rock_chips 切出的單顆，A2）和落地灰塵（impact_dust，A3）
func _draw_front(layer: CanvasItem) -> void:
	if brain.mode != "defeated" or defeated_at < 0.0:
		return
	var since := _now - defeated_at
	for st in EnemyFx.pieces_at(_fall_pieces, since):
		var a := float(st.alpha)
		if a <= 0.0:
			continue
		var pos: Vector2 = st.pos
		FxArt.draw_region(layer, "rock_chips", st.src, Vector2(pos.x, GROUND_LOCAL + pos.y), float(st.scale),
			Color(EnemyFx.ROCK_TINT, a), false, float(st.rot))
	for d in EnemyFx.boss_dust(since, box_w / 2.0, look_height, fall_mode):
		FxArt.draw_at(layer, "impact_dust", "base_center", Vector2(float(d.x), GROUND_LOCAL), float(d.scale),
			Color(DUST_TINT, float(d.alpha)), bool(d.flip))
