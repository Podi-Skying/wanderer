class_name HitFeel
extends RefCounted
## 打擊感（Gemini WO-001 打擊感規格）：8 種命中事件的頓幀、鏡頭震動、閃白、擊退、火花、音效時間點、手把震動。
## 數值全在 EVENTS；main 在命中那一刻呼叫 hit(事件名, now)，回傳要用的數字，自己的鏡頭震動和手把震動由這個物件管。
##
## 頓幀規則：全域停頓（HitStop）＝主角那一側的毫秒數（主角攻擊時是攻擊方、被打或格擋時是被打方），
## 另一側多出來的毫秒數只停那一隻敵人（local_freeze），原地抖 2 px；主角的輸入不會被多停的那段吃掉。
## 光敏安全（規格第五節）：閃白峰值 ≤ 0.40、不用純紅；震動取 max() 不相加、上限 8 px；手把一次 ≤ 400 ms；
## 全部乘上設定的 shake_k／flash_k，設成「關」就是 0。

const SHAKE_CAP_PX := 8.0
const FLASH_CAP := 0.40
const RUMBLE_CAP_MS := 400.0
## 粒子要在這段時間內淡完，不遮住敵人下一招的預備和地上的荊棘
const SPARK_LIFE_MAX_MS := 320.0
## 敵人單獨多停時原地抖幾 px
const LOCAL_JITTER_PX := 2.0

## shake: [px, ms, 曲線, x 權重, y 權重]；flash: [顏色, ms, 峰值]；knock: [px, ms, 往上初速 vy]；
## sparks: [顆數, 散開角度]；sfx: [[音效 id, 相對命中 ms]...]；rumble: [weak, strong, ms]
const EVENTS := {
	"light": {
		"player_stop": 50.0, "other_stop": 65.0,
		"shake": [2.0, 90.0, "linear", 1.0, 0.3],
		"flash": [Color(1.0, 0.94, 0.82), 80.0, 0.32],
		"knock": [24.0, 140.0, 0.0],
		"sparks": [4, 60.0],
		"sfx": [["swing", -70.0], ["hit_light", 0.0]],
		"rumble": [0.22, 0.08, 75.0],
	},
	"finisher": {
		"player_stop": 85.0, "other_stop": 110.0,
		"shake": [4.5, 160.0, "ease_out_quad", 1.0, 0.45],
		"flash": [Color(1.0, 0.957, 0.863), 105.0, 0.38],
		"knock": [52.0, 200.0, -150.0],
		"sparks": [9, 90.0],
		"sfx": [["hit_heavy", 0.0], ["hit_heavy_tail", 25.0]],
		"rumble": [0.45, 0.35, 130.0],
	},
	"starfire": {
		"player_stop": 0.0, "other_stop": 55.0,
		"shake": [2.5, 110.0, "linear", 1.0, 0.3],
		"flash": [Color(1.0, 0.902, 0.659), 110.0, 0.36],
		"knock": [28.0, 150.0, 0.0],
		"sparks": [7, 360.0],
		"sfx": [["starfire_burst", 0.0], ["star_chime", 30.0]],
		"rumble": [0.28, 0.12, 90.0],
	},
	"hurt": {
		"player_stop": 80.0, "other_stop": 0.0,
		"shake": [2.5, 110.0, "linear", 1.0, 0.3],
		"flash": [Color(0.95, 0.66, 0.60), 120.0, 0.40],
		"knock": [60.0, 180.0, -180.0],
		"sparks": [5, 60.0],
		"sfx": [["hurt_thud", 0.0], ["cat_cry", 15.0]],
		"rumble": [0.35, 0.25, 110.0],
	},
	"hurt_heavy": {
		"player_stop": 110.0, "other_stop": 0.0,
		"shake": [4.5, 160.0, "ease_out_quad", 1.0, 0.3],
		"flash": [Color(0.95, 0.66, 0.60), 120.0, 0.40],
		"knock": [60.0, 180.0, -180.0],
		"sparks": [5, 60.0],
		"sfx": [["hurt_thud", 0.0], ["cat_cry", 15.0]],
		"rumble": [0.60, 0.55, 170.0],
	},
	"kill": {
		"player_stop": 95.0, "other_stop": 120.0,
		"shake": [4.0, 170.0, "ease_out_quad", 0.85, 0.85],
		"flash": [Color(1.0, 0.94, 0.82), 90.0, 0.35],
		"knock": [36.0, 180.0, -120.0],
		"sparks": [6, 360.0],
		"sfx": [["hit_heavy", 0.0], ["mask_break", 60.0]],
		"rumble": [0.40, 0.32, 140.0],
	},
	"boss_hit": {
		"player_stop": 55.0, "other_stop": 55.0,
		"shake": [3.0, 110.0, "linear", 1.0, 0.3],
		"flash": [Color(1.0, 0.94, 0.82), 90.0, 0.35],
		"knock": [0.0, 0.0, 0.0],
		"sparks": [6, 70.0],
		"sfx": [["hit_stone", 0.0]],
		"rumble": [0.30, 0.18, 95.0],
	},
	"boss_shell": {
		"player_stop": 40.0, "other_stop": 0.0,
		"shake": [1.5, 70.0, "linear", 1.0, 0.3],
		"flash": [Color(0.706, 0.737, 1.0), 65.0, 0.22],
		"knock": [0.0, 0.0, 0.0],
		"sparks": [4, 40.0],
		"sfx": [["clang", 0.0]],
		"rumble": [0.40, 0.05, 60.0],
	},
	"boss_phase": {
		"player_stop": 110.0, "other_stop": 110.0,
		"shake": [7.0, 380.0, "exp_decay", 0.4, 1.0],
		"flash": [Color(1.0, 0.91, 0.729), 140.0, 0.30],
		"knock": [0.0, 0.0, 0.0],
		"sparks": [16, 360.0],
		"sfx": [["shell_crack", 0.0], ["boss_roar", 110.0], ["stomp", 560.0]],
		"rumble": [0.35, 0.75, 360.0],
	},
	"block": {
		"player_stop": 45.0, "other_stop": 110.0,
		"shake": [3.5, 130.0, "ease_out_quad", 1.0, 0.5],
		"flash": [Color(1.0, 0.965, 0.839), 95.0, 0.35],
		"knock": [44.0, 180.0, 0.0],
		"sparks": [10, 360.0],
		"sfx": [["bell_parry", 0.0]],
		"rumble": [0.65, 0.20, 110.0],
	},
}

## 鏡頭震動（同時只有一個；新的比剩下的大才換掉，所以多段命中取 max 不相加）
var shake_at := -99999.0
var shake_px := 0.0
var shake_ms := 0.0
var shake_curve := "linear"
var shake_ax := 1.0
var shake_ay := 0.5
## 等著播的音效：[{id, at}]（Summer 的 sfx.gd 從 due_cues() 拿；沒接音效時只是清掉）
var cues: Array = []
## 測試、自動試玩看的記錄
var trace := {"hits": 0, "rumbles": 0, "rumble_stops": 0, "last_rumble": [], "cues": 0}


static func spec(event: String) -> Dictionary:
	return EVENTS.get(event, {})


## 全域停頓：主角那一側
static func global_stop(event: String) -> float:
	return float(spec(event).get("player_stop", 0.0))


## 那一隻敵人（或頭目）在全域停頓之後再多停多久
static func local_freeze(event: String) -> float:
	var s := spec(event)
	return maxf(0.0, float(s.get("other_stop", 0.0)) - float(s.get("player_stop", 0.0)))


## 擊退：[距離, 時間, 往上初速]
static func knock_of(event: String) -> Array:
	return spec(event).get("knock", [0.0, 0.0, 0.0])


## 擊退的初速和減速度：時間 T 內線性減到 0，正好走 d
static func knock_motion(px: float, ms: float) -> Vector2:
	if px <= 0.0 or ms <= 0.0:
		return Vector2.ZERO
	var t := ms / 1000.0
	var v0 := 2.0 * px / t
	return Vector2(v0, v0 / t)


## 擊退每一格：回傳 [這格位移, 這格後的速度]。線性減速用平均速度算，加總正好是 d（不會多走半格）
static func knock_step(v: float, decel: float, dt: float) -> Array:
	if v == 0.0 or dt <= 0.0:
		return [0.0, v]
	var speed := absf(v)
	if decel <= 0.0:
		return [v * dt, v]
	var stop_t := speed / decel
	if stop_t <= dt:
		return [signf(v) * speed * speed / (2.0 * decel), 0.0]
	var after := speed - decel * dt
	return [signf(v) * (speed + after) * 0.5 * dt, signf(v) * after]


## 命中前就要播的音效（揮空、蓄力），在出手那一刻排：[[id, 相對命中 ms]]
static func pre_cues(event: String) -> Array:
	var out: Array = []
	for c in spec(event).get("sfx", []):
		if float(c[1]) < 0.0:
			out.append([String(c[0]), float(c[1])])
	return out


## 閃白 [顏色, ms, 峰值]；峰值夾在 0.40
static func flash_of(event: String) -> Array:
	var f: Array = spec(event).get("flash", [Color(1.0, 0.94, 0.82), 90.0, 0.35])
	return [f[0], float(f[1]), minf(float(f[2]), FLASH_CAP)]


## 手把震動參數：[weak, strong, 秒]，夾在 0–1、≤ 0.4 秒
static func rumble_args(event: String) -> Array:
	var r: Array = spec(event).get("rumble", [0.0, 0.0, 0.0])
	return [clampf(float(r[0]), 0.0, 1.0), clampf(float(r[1]), 0.0, 1.0), clampf(float(r[2]), 0.0, RUMBLE_CAP_MS) / 1000.0]


## 震動曲線：t 從 0 到 1，回傳剩下多少（1 → 0）
static func shake_k(curve: String, t: float) -> float:
	if t < 0.0 or t >= 1.0:
		return 0.0
	match curve:
		"ease_out_quad":
			return (1.0 - t) * (1.0 - t)
		"exp_decay":
			return exp(-4.0 * t) * (1.0 - t)
		_:
			return 1.0 - t


## 某一刻的震動位移（還沒乘設定）
static func shake_offset(since: float, px: float, ms: float, curve: String, ax: float, ay: float) -> Vector2:
	if since < 0.0 or ms <= 0.0 or px <= 0.0:
		return Vector2.ZERO
	var k := minf(px, SHAKE_CAP_PX) * shake_k(curve, since / ms)
	if k <= 0.0:
		return Vector2.ZERO
	return Vector2(sin(since / 11.0) * k * ax, cos(since / 17.0) * k * ay)


## 火花散開：count 顆，沿 dir（1 往右）± spread/2 度；回傳 [{dir: Vector2, speed, scale, ms}]
static func spark_burst(event: String, dir: float, salt: int) -> Array:
	var s: Array = spec(event).get("sparks", [1, 60.0])
	var count := int(s[0])
	var spread := deg_to_rad(float(s[1]))
	var out: Array = []
	var base := 0.0 if dir >= 0.0 else PI
	for i in count:
		var u := 0.5 if count == 1 else float(i) / float(count - 1)
		var jitter := _rand(salt, i) - 0.5
		var a := base + (u - 0.5) * spread + jitter * spread / maxf(1.0, float(count))
		out.append({"dir": Vector2(cos(a), sin(a) * 0.8 - 0.25), "speed": lerpf(60.0, 160.0, _rand(salt + 7, i)),
			"scale": lerpf(0.6, 1.0, _rand(salt + 13, i)), "ms": lerpf(220.0, SPARK_LIFE_MAX_MS, _rand(salt + 19, i))})
	return out


static func _rand(salt: int, i: int) -> float:
	var x := sin(float(salt) * 12.9898 + float(i) * 78.233) * 43758.5453
	return x - floor(x)


## 命中那一刻：開震動、排音效、震手把；回傳 main 要用的頓幀和閃白
func hit(event: String, now: float) -> Dictionary:
	var s := spec(event)
	if s.is_empty():
		return {}
	trace.hits += 1
	var sh: Array = s.shake
	request_shake(now, float(sh[0]), float(sh[1]), String(sh[2]), float(sh[3]), float(sh[4]))
	for c in s.sfx:
		if float(c[1]) >= 0.0:
			cues.append({"id": String(c[0]), "at": now + float(c[1]), "event": event})
	rumble(event)
	return {"stop": global_stop(event), "local": local_freeze(event), "flash": flash_of(event), "knock": knock_of(event)}


## 開一次震動：比目前剩下的大才換掉（max，不相加），上限 8 px
func request_shake(now: float, px: float, ms: float, curve: String = "linear", ax: float = 1.0, ay: float = 0.5) -> void:
	px = minf(px, SHAKE_CAP_PX)
	if px * maxf(ax, ay) < current_amplitude(now):
		return
	shake_at = now
	shake_px = px
	shake_ms = ms
	shake_curve = curve
	shake_ax = ax
	shake_ay = ay


func current_amplitude(now: float) -> float:
	if shake_ms <= 0.0:
		return 0.0
	return shake_px * maxf(shake_ax, shake_ay) * shake_k(shake_curve, (now - shake_at) / shake_ms)


## 加在 camera.offset 的位移（已乘「畫面震動」設定）
func offset(now: float) -> Vector2:
	return shake_offset(now - shake_at, shake_px, shake_ms, shake_curve, shake_ax, shake_ay) * GameSettings.shake_k()


## 到時間的音效 id（每個只回一次）
func due_cues(now: float) -> Array:
	var due: Array = []
	var keep: Array = []
	for c in cues:
		if float(c.at) <= now:
			due.append(String(c.id))
		else:
			keep.append(c)
	cues = keep
	trace.cues += due.size()
	return due


## 手把震動：只震已連上的手把；設定「畫面震動」關時也不震
func rumble(event: String) -> void:
	var r := rumble_args(event)
	var k := GameSettings.shake_k()
	if k <= 0.0 or float(r[2]) <= 0.0:
		return
	trace.rumbles += 1
	trace.last_rumble = [float(r[0]) * k, float(r[1]) * k, float(r[2])]
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, float(r[0]) * k, float(r[1]) * k, float(r[2]))


## 暫停、轉場、倒下：手把立刻停
func stop_rumble() -> void:
	trace.rumble_stops += 1
	for pad in Input.get_connected_joypads():
		Input.stop_joy_vibration(pad)


func reset() -> void:
	shake_at = -99999.0
	shake_px = 0.0
	shake_ms = 0.0
	cues = []
