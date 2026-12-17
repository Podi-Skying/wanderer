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
signal defeated

const TEXTURE_PATH := "res://assets/enemies/stone-gate-front.png"
const LOOK_HEIGHT := 400.0
## 第一夜石門守像的五個施法姿勢（ChatGPT 畫）：待機、舉拳、砸地、浮石、跪地
const CAST_DIR := "res://assets/bosses/night1-cast/"
var poses := {}
var pose_meta := {}
var pose_name := ""
## 這一夜頭目畫出來的高度：借石門守像時固定 400，有自己的圖就照 nights.json 的 look.height
var look_height := LOOK_HEIGHT
## 胸口花形門心在身高的 49% 處（ChatGPT 三視圖正面）
const HEART_RATIO := 0.49
## 地面頂端；七夜都是 600（Night.GROUND_TOP）
const G := 600.0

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


func _ready() -> void:
	position = Vector2(Night.BOSS_X, G + 6.0)
	# 第二夜以後的頭目還沒有自己的圖，先用石門守像染上該夜的顏色
	var look: Dictionary = Night.def.boss.look
	var own_art := own_art_path(Night.index)
	var has_own := own_art != ""
	if Night.index > 0 and look.has("tint") and not has_own:
		base_tint = Color.hex((int(look.tint) << 8) | 0xff)
	sprite = Sprite2D.new()
	# 有 ChatGPT 畫的這一夜頭目（assets/bosses/night<N>-boss.png，面朝左）就用，不然借石門守像
	if has_own:
		look_height = float(look.get("height", LOOK_HEIGHT))
	var texture: Texture2D = load(own_art if has_own else TEXTURE_PATH)
	sprite.texture = texture
	sprite.centered = false
	base_scale = look_height / float(texture.get_height())
	sprite.scale = Vector2(base_scale, base_scale)
	sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
	if has_own:
		box_w = clampf(texture.get_width() * base_scale * 0.85, 120.0, 240.0)
	if Night.index == 0 and FileAccess.file_exists(CAST_DIR + "poses.json"):
		pose_meta = JSON.parse_string(FileAccess.get_file_as_string(CAST_DIR + "poses.json"))
		for key in pose_meta:
			poses[key] = load(CAST_DIR + key + ".png")
		# 待機姿勢的高度對齊原本的 400，其他姿勢照同一個比例（舉手的會比較高）
		base_scale = look_height / float(pose_meta.pose_1.base_y)
		_set_pose("pose_1")
	add_child(sprite)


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


static func own_art_path(night_index: int) -> String:
	var path := "res://assets/bosses/night%d-boss.png" % (night_index + 1)
	return path if night_index > 0 and ResourceLoader.exists(path) else ""


func heart_point() -> Vector2:
	return global_position + Vector2(0, -look_height * HEART_RATIO)


func hurt_box() -> Rect2:
	return Rect2(position.x - box_w / 2.0, position.y - look_height, box_w, look_height)


func active() -> bool:
	return brain.mode != "dormant" and brain.mode != "defeated"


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
	if now < flash_until:
		tint = Color(1.0, 0.7, 0.6)
	if brain.mode == "defeated":
		tint = Color8(0x90, 0x94, 0x92)
	sprite.modulate = tint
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
	# 受擊：被打中那一下往後晃、壓扁一點（頭目很重，只有小兵的一半）
	var hp := EnemyFx.hurt_pose(now - hurt_at)
	sprite.position = Vector2(float(pz.shake) * face - float(hp.shift) * 0.5 * face, -float(pz.lift) * motion)
	sprite.rotation = float(pz.lean) * face * motion - float(hp.lean) * 0.25 * face
	sprite.scale = Vector2(base_scale * float(pz.sx) * (1.0 + (float(hp.sx) - 1.0) * 0.5), base_scale * float(pz.sy) * (1.0 + (float(hp.sy) - 1.0) * 0.5))
	if brain.mode == "defeated":
		# 崩落：先劇烈震動，再往下沉、變暗，碎石和灰塵在 _draw 裡畫
		var fall := EnemyFx.boss_fall(now - defeated_at if defeated_at >= 0.0 else EnemyFx.BOSS_FALL_MS)
		sprite.rotation = float(fall.rot) * face
		sprite.position = Vector2(float(fall.shake), float(fall.sink))
		sprite.scale = Vector2(base_scale, base_scale * float(fall.sy))
		var dim := float(fall.dim)
		sprite.modulate = Color(tint.r * dim, tint.g * dim, tint.b * dim)
	queue_redraw()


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
	return result.broke


func _handle(event: Dictionary, now: float, player) -> void:
	match event.type:
		"awakened":
			awakened.emit()
		"telegraph":
			telegraph_attack = event.attack
			telegraph_start = now
			telegraph_until = now + float(event.duration_ms)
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
			match event.attack:
				"slam":
					if player != null and BossBrain.ground_slam_hits(position.x, player.global_position.x, player.is_on_floor(), float(event.reach)):
						hurt_player.emit(int(event.damage), position.x)
				"rockfall":
					for rock in rocks:
						rock["state"] = "falling"
						rock["damage"] = int(event.damage)
				"mist_wave":
					wave = {"left": position.x - 60.0, "right": position.x + 60.0, "damage": int(event.damage), "hit_done": false}
				"charge":
					charge = {"from": position.x, "to": charge_target, "start": now, "dur": 460.0, "damage": int(event.damage), "hit_done": false}
				"volley":
					for i in volley_marks.size():
						shots.append({"from": position.x, "to": float(volley_marks[i]), "start": now + i * 70.0, "damage": int(event.damage), "done": false})
					volley_marks.clear()
		"phase":
			charge = null
			volley_marks.clear()
			phase_changed.emit(int(event.phase))
		"defeated":
			defeated_at = now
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
		rock["y"] += 1400.0 * dt
		if rock.y >= G - 20.0:
			rock["done"] = true
			var p := player.global_position
			if absf(p.x - float(rock.x)) < 50.0 and p.y > G - 120.0:
				hurt_player.emit(int(rock.damage), float(rock.x))
	rocks = rocks.filter(func(r): return not r.done)


func _update_wave(delta_ms: float, player: Player, now: float) -> void:
	if wave == null:
		return
	var step := 640.0 * delta_ms / 1000.0
	wave["left"] -= step
	wave["right"] += step
	var p := player.global_position
	var low := p.y > G - 70.0
	if not wave.hit_done and low and (absf(p.x - wave.left) < 34.0 or absf(p.x - wave.right) < 34.0):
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
			var p := player.global_position if player != null else Vector2(-9999, 0)
			if absf(p.x - float(shot.to)) < 50.0 and p.y > G - 200.0:
				hurt_player.emit(int(shot.damage), float(shot.to))
	shots = shots.filter(func(s): return not s.done)


func _draw() -> void:
	var origin := -position  # 用世界座標畫
	var progress := 0.0
	if telegraph_attack != "":
		progress = clampf((_now - telegraph_start) / maxf(1.0, telegraph_until - telegraph_start), 0.0, 1.0)
		_draw_cast_aura(progress)
	elif _now - strike_at < 260.0:
		var k := 1.0 - (_now - strike_at) / 260.0
		draw_arc(Vector2(0, -look_height * 0.5), look_height * (0.55 + 0.5 * (1.0 - k)), 0.0, TAU, 48, Color(1.0, 0.85, 0.6, 0.5 * k), 6.0 * k + 1.0)
	if telegraph_attack == "slam":
		var reach: float = Night.STONE_GATE_BOSS.attacks.slam.reach
		draw_rect(Rect2(-reach, -46.0, reach * 2.0, 40.0), Color(1.0, 0.7, 0.4, 0.12 * progress + 0.05))
		for i in 6:
			var x := -reach + reach * 2.0 * (i + 0.5) / 6.0
			draw_line(Vector2(x, -6), Vector2(x + 18.0 * progress, -14.0 - 10.0 * progress), Color(1.0, 0.7, 0.4, 0.3 + progress * 0.6), 2.0)
	elif telegraph_attack == "charge":
		var left := minf(0.0, charge_target - position.x)
		var right := maxf(0.0, charge_target - position.x)
		draw_rect(Rect2(left, -76.0, right - left, 70.0), Color(1.0, 0.6, 0.35, 0.08 + progress * 0.22))
		draw_line(Vector2(left, -8), Vector2(right, -8), Color(1.0, 0.7, 0.4, 0.3 + progress * 0.6), 3.0)
	elif telegraph_attack == "mist_wave":
		_draw_ellipse(Vector2(0, -36), Vector2(100.0 + progress * 130.0, 35.0), Color(0.55, 0.57, 0.54, 0.1 + progress * 0.25))
	for x in volley_marks:
		_draw_ellipse(Vector2(float(x) + origin.x, -4), Vector2(8.0 + 40.0 * progress, 3.0 + 6.0 * progress), Color(1.0, 0.6, 0.35, 0.2 + 0.45 * progress))
	for shot in shots:
		var t := clampf((_now - float(shot.start)) / 520.0, 0.0, 1.0)
		if _now < float(shot.start):
			continue
		var sx := lerpf(float(shot.from), float(shot.to), t) + origin.x
		var sy := lerpf(G - 220.0, G - 20.0, t) - sin(t * PI) * 180.0 + origin.y
		draw_circle(Vector2(sx, sy), 18.0, Color(1.0, 0.7, 0.4, 0.35))
		draw_circle(Vector2(sx, sy), 9.0, Color(1.0, 0.92, 0.75, 0.9))
		_draw_ellipse(Vector2(float(shot.to) + origin.x, -4), Vector2(48, 9), Color(1.0, 0.6, 0.35, 0.5))
	for rock in rocks:
		var local_x: float = float(rock.x) + origin.x
		if rock.state == "shadow":
			_draw_ellipse(Vector2(local_x, -4), Vector2(10.0 + 35.0 * progress, 4.0 + 5.0 * progress), Color(0, 0, 0, 0.25 + 0.35 * progress))
		else:
			_draw_ellipse(Vector2(local_x, -4), Vector2(45, 9), Color(0, 0, 0, 0.6))
			var ry: float = float(rock.y) + origin.y
			draw_colored_polygon(PackedVector2Array([
				Vector2(local_x - 26, ry), Vector2(local_x - 8, ry - 24), Vector2(local_x + 22, ry - 14),
				Vector2(local_x + 26, ry + 12), Vector2(local_x - 14, ry + 20)]), Color8(0x8d, 0x91, 0x8a))
	if wave != null:
		for x in [wave.left, wave.right]:
			var lx: float = float(x) + origin.x
			_draw_ellipse(Vector2(lx, -40), Vector2(35, 36), Color(0.55, 0.57, 0.54, 0.45))
			_draw_ellipse(Vector2(lx, -32), Vector2(20, 23), Color(0.91, 0.96, 0.95, 0.6))
	if brain.mode == "defeated" and defeated_at >= 0.0:
		_draw_fall()
	# 門心：亮著的核心；有夜殼時外面一圈殼
	if active():
		var heart := Vector2(0, -look_height * HEART_RATIO)
		draw_circle(heart, 14.0, Color(1.0, 0.75, 0.4, 0.55 if brain.mode != "stagger" else 0.95))
		if brain.shell_intact:
			draw_arc(heart, 40.0, 0.0, TAU, 40, Color(0.7, 0.85, 0.95, 0.35 + shell_progress * 0.6), 4.0)


## 蓄力光：身後一圈慢慢變亮的光暈，加上往上飄的火星；顏色跟招式走
func _draw_cast_aura(p: float) -> void:
	var col := Color(1.0, 0.72, 0.4)
	if telegraph_attack == "mist_wave":
		col = Color(0.75, 0.85, 0.9)
	elif telegraph_attack == "volley" or telegraph_attack == "rockfall":
		col = Color(1.0, 0.86, 0.55)
	var center := Vector2(0, -look_height * 0.52)
	for i in 4:
		var r := look_height * (0.32 + 0.1 * i) * (0.8 + 0.3 * p)
		draw_circle(center, r, Color(col, 0.05 * p))
	draw_arc(center, look_height * (0.45 + 0.08 * sin(_now / 90.0)), 0.0, TAU, 48, Color(col, 0.25 + 0.5 * p), 2.0 + 3.0 * p)
	for i in 10:
		var sd := float(i) * 37.0
		var t := fmod(_now / 900.0 + sd / 100.0, 1.0)
		var x := sin(sd) * look_height * 0.35
		var y := -t * look_height * 0.9
		draw_circle(Vector2(x, y), 3.0 * (1.0 - t) + 1.0, Color(col, (1.0 - t) * p))


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(points, color)


## 崩落：門心的光熄掉、石塊從身上剝落、腳邊揚起灰塵
func _draw_fall() -> void:
	var since := _now - defeated_at
	var fall := EnemyFx.boss_fall(since)
	var heart := Vector2(0, -look_height * HEART_RATIO)
	var fade := clampf(1.0 - since / 500.0, 0.0, 1.0)
	if fade > 0.0:
		draw_circle(heart, 14.0 + 50.0 * (1.0 - fade), Color(1.0, 0.8, 0.5, 0.6 * fade))
	if since > 200.0:
		for bit in EnemyFx.debris(7, 14, since - 200.0, box_w * 0.9, look_height, EnemyFx.BOSS_FALL_MS):
			var p: Vector2 = bit.pos
			var r := 7.0 + float(int(p.x * 7.0) % 6)
			var a := float(bit.rot)
			var pts := PackedVector2Array()
			for k in 5:
				var ang := a + TAU * k / 5.0
				pts.append(p + Vector2(cos(ang), sin(ang)) * r * (0.7 + 0.3 * float(k % 2)))
			draw_colored_polygon(pts, Color(0.55, 0.57, 0.53, float(bit.alpha)))
	var dust := float(fall.dust)
	if dust > 0.0:
		var a := 0.35 * sin(dust * PI)
		for side: float in [-1.0, 1.0]:
			_draw_ellipse(Vector2(side * (box_w * 0.35 + 90.0 * dust), -18.0 - 10.0 * dust), Vector2(60.0 + 60.0 * dust, 18.0 + 12.0 * dust), Color(0.62, 0.62, 0.58, a))
