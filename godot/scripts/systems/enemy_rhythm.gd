class_name EnemyRhythm
extends RefCounted
## 小怪普通攻擊的三段節奏（#35）：預備 → 出手 → 收招。純計算，StrawDoll 照它擺姿勢、閃白；測試直接驗。
## 小怪不再畫地面攻擊範圍預警（ground_warn），玩家靠身體動作讀出要出手：
##   預備 = 後仰（coil，往後拉、身體拉高）＋停住（hold，抖一下、閃一下白，約 0.35 秒）
##   出手 = 往前撲（strike，EnemyBrain 的 strike 事件那一刻起 enemy_strike_ms）
##   收招 = 慢慢回正、身體往下沉一點（settle，之後站著等 recover_ms 結束）
## 預備總長 = EnemyBrain.telegraph_ms()（資料的 windup_ms，下限 350），這裡只分段，不改長度。


## 後仰那段多長：預備總長扣掉想停住的時間，夾在 min–max 之間（停住的時間 = 總長 − 後仰）
static func coil_ms(windup_ms: float) -> float:
	var f: Dictionary = Tuning.FEEL
	return clampf(windup_ms - float(f.enemy_hold_ms), float(f.enemy_coil_min_ms), float(f.enemy_coil_max_ms))


static func hold_ms(windup_ms: float) -> float:
	return maxf(0.0, windup_ms - coil_ms(windup_ms))


## 現在在哪一段。mode 是 EnemyBrain.mode；since_tell 是預備開始後幾毫秒；since_strike 是出手後幾毫秒。
## 回傳 {"name": "coil"/"hold"/"strike"/"settle"/"", "p": 這一段的進度 0–1, "t": 這一段過了幾毫秒}
static func phase(mode: String, since_tell: float, windup_ms: float, since_strike: float) -> Dictionary:
	var f: Dictionary = Tuning.FEEL
	var strike := float(f.enemy_strike_ms)
	var settle := float(f.enemy_settle_ms)
	if mode == "windup":
		var coil := coil_ms(windup_ms)
		if since_tell < coil:
			return {"name": "coil", "p": clampf(since_tell / coil, 0.0, 1.0), "t": maxf(0.0, since_tell)}
		var hold := maxf(1.0, hold_ms(windup_ms))
		return {"name": "hold", "p": clampf((since_tell - coil) / hold, 0.0, 1.0), "t": since_tell - coil}
	if since_strike >= 0.0 and since_strike < strike and mode != "stagger" and mode != "dead":
		return {"name": "strike", "p": since_strike / strike, "t": since_strike}
	if mode == "recover" and since_strike >= strike and since_strike < strike + settle:
		return {"name": "settle", "p": (since_strike - strike) / settle, "t": since_strike - strike}
	return {"name": "", "p": 0.0, "t": 0.0}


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


## 這一段的姿勢 {"lean", "sx", "sy", "shift"}（lean 正＝往面向那邊倒；shift 是往面向那邊挪幾像素）；不在三段裡回傳空字典
static func pose(ph: Dictionary, now: float) -> Dictionary:
	var p := float(ph.get("p", 0.0))
	match String(ph.get("name", "")):
		"coil":
			var k := _ease_out(p)
			return {"lean": -0.16 * k, "sx": 1.0 - 0.05 * k, "sy": 1.0 + 0.08 * k, "shift": -6.0 * k}
		"hold":
			# 停在最後仰的位置，只有很小的抖（蓄力），不再移動
			var shake := sin(now / 26.0) * 0.012
			return {"lean": -0.16 + shake, "sx": 0.95, "sy": 1.08, "shift": -6.0}
		"strike":
			# 一下子撲到最前面，壓扁一點
			var k := _ease_out(clampf(p * 2.0, 0.0, 1.0))
			return {"lean": lerpf(-0.16, 0.22, k), "sx": lerpf(0.95, 1.1, k), "sy": lerpf(1.08, 0.92, k), "shift": lerpf(-6.0, 4.0, k)}
		"settle":
			# 慢慢回正，身體先往下沉一點再站好
			var k := _ease_out(p)
			return {"lean": lerpf(0.22, 0.0, k), "sx": lerpf(1.1, 1.0, k), "sy": lerpf(0.92, 1.0, k) - 0.03 * sin(p * PI), "shift": lerpf(4.0, 0.0, k)}
	return {}
