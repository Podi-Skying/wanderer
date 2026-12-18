class_name EnemyRhythm
extends RefCounted
## 小怪普通攻擊的三段節奏（#35）：預備 → 出手 → 收招。純計算，StrawDoll 照它擺姿勢、換格、閃白；測試直接驗。
## 小怪不再畫地面攻擊範圍預警（ground_warn），玩家靠身體動作讀出要出手：
##   預備 = 後仰（coil，重心移到後腳、往後拉）＋停住（hold，約 0.35 秒不動，最後 100 ms 抖一下；一開始閃一下白）
##   出手 = strike：EnemyBrain 的 strike 事件那一刻起 enemy_strike_ms（220）；前 enemy_lunge_ms（70）把撲擊距離補間走完，之後定住
##   收招 = settle（垂頭喘一下，enemy_settle_ms）＋ return（剩下到 recover_ms 結束，慢慢回待機）
## 預備總長 = EnemyBrain.telegraph_ms()（資料的 windup_ms，下限 350），這裡只分段，不改長度；判定照舊在 strike 事件那一刻。
## Sprint 3 第二輪（美術總監 A6）：借走路格——預備第 3 格（雙腳併攏）、出手和垂頭第 4 格（大跨步）、回待機第 0 格；
## 壓扁拉長都在 ±6% 以內。有 B 類攻擊圖（straw-doll-attack.webp 三格）時換成攻擊圖，見 frame_for()。


## 後仰那段多長：預備總長扣掉想停住的時間，夾在 min–max 之間（停住的時間 = 總長 − 後仰）
static func coil_ms(windup_ms: float) -> float:
	var f: Dictionary = Tuning.FEEL
	return clampf(windup_ms - float(f.enemy_hold_ms), float(f.enemy_coil_min_ms), float(f.enemy_coil_max_ms))


static func hold_ms(windup_ms: float) -> float:
	return maxf(0.0, windup_ms - coil_ms(windup_ms))


## 現在在哪一段。mode 是 EnemyBrain.mode；since_tell 是預備開始後幾毫秒；since_strike 是出手後幾毫秒；recover_ms 是收招總長。
## 回傳 {"name": "coil"/"hold"/"strike"/"settle"/"return"/"", "p": 這一段的進度 0–1, "t": 這一段過了幾毫秒, "dur": 這一段多長}
static func phase(mode: String, since_tell: float, windup_ms: float, since_strike: float, recover_ms: float = 650.0) -> Dictionary:
	var f: Dictionary = Tuning.FEEL
	var strike := float(f.enemy_strike_ms)
	var settle := float(f.enemy_settle_ms)
	if mode == "windup":
		var coil := coil_ms(windup_ms)
		if since_tell < coil:
			return {"name": "coil", "p": clampf(since_tell / coil, 0.0, 1.0), "t": maxf(0.0, since_tell), "dur": coil}
		var hold := maxf(1.0, hold_ms(windup_ms))
		return {"name": "hold", "p": clampf((since_tell - coil) / hold, 0.0, 1.0), "t": since_tell - coil, "dur": hold}
	if mode == "stagger" or mode == "dead" or since_strike < 0.0:
		return {"name": "", "p": 0.0, "t": 0.0, "dur": 0.0}
	if since_strike < strike:
		return {"name": "strike", "p": since_strike / strike, "t": since_strike, "dur": strike}
	if mode != "recover":
		return {"name": "", "p": 0.0, "t": 0.0, "dur": 0.0}
	# 收招很短時（資料 recover_ms 改小）垂頭和回待機照比例縮
	var rest := maxf(1.0, recover_ms - strike)
	var slump := minf(settle, rest * 0.55)
	var t := since_strike - strike
	if t < slump:
		return {"name": "settle", "p": t / slump, "t": t, "dur": slump}
	var back := maxf(1.0, rest - slump)
	if t < slump + back:
		return {"name": "return", "p": (t - slump) / back, "t": t - slump, "dur": back}
	return {"name": "", "p": 0.0, "t": 0.0, "dur": 0.0}


## 停住那一刻閃一下白（HitFlash 的混色量）：enemy_tell_flash 起，enemy_tell_flash_ms 內退到 0
static func tell_flash(ph: Dictionary) -> float:
	if String(ph.get("name", "")) != "hold":
		return 0.0
	var f: Dictionary = Tuning.FEEL
	var ms := float(f.enemy_tell_flash_ms)
	var t := float(ph.get("t", 0.0))
	if t < 0.0 or t >= ms:
		return 0.0
	return float(f.enemy_tell_flash) * (1.0 - t / ms)


static func _ease_out(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)


static func _ease_in_out(t: float) -> float:
	return 2.0 * t * t if t < 0.5 else 1.0 - 2.0 * (1.0 - t) * (1.0 - t)


## 預備後仰的極值（A6）
const COIL_LEAN := -0.18
const COIL_SHIFT := -8.0
const COIL_SX := 0.98
const COIL_SY := 1.04
## 出手：一格內前傾到 0.22，壓 5%、拉寬 6%
const STRIKE_LEAN := 0.22
const STRIKE_SX := 1.06
const STRIKE_SY := 0.95
## 垂頭喘一下
const SLUMP_LEAN := 0.12
const SLUMP_SY := 0.97


## 這一段的姿勢 {"lean", "sx", "sy", "shift", "lag", "frame"}：
## lean 正＝往面向那邊倒；shift 是往面向那邊挪幾像素（乘 size_scale）；
## lag 0–1 是撲擊距離還有幾成沒走完（畫面補間：節點在出手那一刻就已經移到撲擊後的位置，圖往回退 lag × lunge_px 再補上來）；
## frame 是走路圖借哪一格（-1＝不換）。不在攻擊三段裡回傳空字典
static func pose(ph: Dictionary, now: float) -> Dictionary:
	var f: Dictionary = Tuning.FEEL
	var p := float(ph.get("p", 0.0))
	var t := float(ph.get("t", 0.0))
	match String(ph.get("name", "")):
		"coil":
			var k := _ease_out(p)
			return {"lean": COIL_LEAN * k, "sx": lerpf(1.0, COIL_SX, k), "sy": lerpf(1.0, COIL_SY, k),
				"shift": COIL_SHIFT * k, "lag": 0.0, "frame": 3}
		"hold":
			# 停在最後仰的位置不動（這一拍最好讀），只有最後 100 ms 抖 1.5 px
			var left := float(ph.get("dur", 0.0)) - t
			var shake := 0.0
			if left <= float(f.enemy_hold_shake_ms):
				shake = sin(now / 16.0) * float(f.enemy_hold_shake_px)
			return {"lean": COIL_LEAN, "sx": COIL_SX, "sy": COIL_SY, "shift": COIL_SHIFT + shake, "lag": 0.0, "frame": 3}
		"strike":
			# 一格內前傾到底；前 70 ms 把撲擊距離和後仰退的 8 px 補上來（ease-out），之後定住
			var k := _ease_out(clampf(t / float(f.enemy_lunge_ms), 0.0, 1.0))
			return {"lean": STRIKE_LEAN, "sx": STRIKE_SX, "sy": STRIKE_SY, "shift": COIL_SHIFT * (1.0 - k), "lag": 1.0 - k, "frame": 4}
		"settle":
			var k := _ease_in_out(p)
			return {"lean": lerpf(STRIKE_LEAN, SLUMP_LEAN, k), "sx": lerpf(STRIKE_SX, 1.0, k), "sy": lerpf(STRIKE_SY, SLUMP_SY, k),
				"shift": 0.0, "lag": 0.0, "frame": 4}
		"return":
			var k := _ease_in_out(p)
			return {"lean": lerpf(SLUMP_LEAN, 0.0, k), "sx": 1.0, "sy": lerpf(SLUMP_SY, 1.0, k), "shift": 0.0, "lag": 0.0, "frame": 0}
	return {}


## 用哪張圖的第幾格：{"sheet": "walk"/"attack", "frame": int}（-1＝不換）。
## 沒有攻擊圖：借走路格（pose 的 frame）。有攻擊圖（B5，三格）：預備 attack_1、出手 attack_2、收招 attack_3，
## 收招最後 150 ms 換回走路第 0 格
static func frame_for(ph: Dictionary, has_attack_art: bool) -> Dictionary:
	var name := String(ph.get("name", ""))
	if name == "":
		return {"sheet": "walk", "frame": -1}
	if not has_attack_art:
		return {"sheet": "walk", "frame": int(pose(ph, 0.0).get("frame", -1))}
	match name:
		"coil", "hold":
			return {"sheet": "attack", "frame": 0}
		"strike":
			return {"sheet": "attack", "frame": 1}
		"settle":
			return {"sheet": "attack", "frame": 2}
	var left := float(ph.get("dur", 0.0)) - float(ph.get("t", 0.0))
	return {"sheet": "walk", "frame": 0} if left <= 150.0 else {"sheet": "attack", "frame": 2}


## 鐮刀刀光（B6 sickle_slash 三格，圖到了才畫）：出手 0–50 第 0 格、50–130 第 1 格、130–220 第 2 格；其他時候 -1
static func slash_frame(ph: Dictionary) -> int:
	if String(ph.get("name", "")) != "strike":
		return -1
	var t := float(ph.get("t", 0.0))
	return 0 if t < 50.0 else (1 if t < 130.0 else 2)
