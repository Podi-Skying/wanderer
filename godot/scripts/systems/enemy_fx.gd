class_name EnemyFx
extends RefCounted
## 敵人和頭目的受擊、死亡動作（程式動畫）。ChatGPT 的逐格圖還沒來之前先用這些，
## 之後有圖就換成換格，時間長度照 docs/art-asset-spec.md。

## 受擊後仰：180 毫秒
const HURT_MS := 180.0
## 草偶倒地：先僵一下，往後倒、往下沉，最後淡出
const DOLL_DEATH_MS := 760.0
## 提燈蛾墜落：翅膀停住、打轉往下掉、淡出
const MOTH_DEATH_MS := 720.0
## 頭目崩落：先劇烈震動，再往下沉、碎石掉落、灰塵散開
const BOSS_FALL_MS := 1800.0


static func _ease_in(t: float) -> float:
	return t * t


static func _ease_out(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)


## 受擊後仰：被打的反方向傾、壓扁一點再彈回。since 是距離被打的毫秒
static func hurt_pose(since: float) -> Dictionary:
	if since < 0.0 or since >= HURT_MS:
		return {"lean": 0.0, "sx": 1.0, "sy": 1.0, "shift": 0.0}
	var k := 1.0 - since / HURT_MS
	var bounce := sin(k * PI)
	return {"lean": -0.22 * k, "sx": 1.0 - 0.06 * bounce, "sy": 1.0 + 0.04 * bounce, "shift": -8.0 * k}


## 草偶倒地。rot 是往後倒的角度（乘上面向），sink 往下沉，alpha 透明度，done 動畫完
static func doll_death(since: float) -> Dictionary:
	var t := clampf(since / DOLL_DEATH_MS, 0.0, 1.0)
	var out := {"rot": 0.0, "sink": 0.0, "alpha": 1.0, "sx": 1.0, "sy": 1.0, "done": since >= DOLL_DEATH_MS}
	var jolt := 120.0 / DOLL_DEATH_MS
	if t < jolt:
		var k := t / jolt
		out.sx = 1.0 + 0.1 * sin(k * PI)
		out.sy = 1.0 - 0.08 * sin(k * PI)
		out.rot = -0.08 * k
		return out
	var f := (t - jolt) / (1.0 - jolt)
	out.rot = -0.08 - 1.3 * _ease_in(minf(1.0, f * 1.4))
	out.sink = 18.0 * _ease_in(f)
	out.sy = 1.0 - 0.12 * f
	out.alpha = 1.0 if f < 0.55 else 1.0 - (f - 0.55) / 0.45
	return out


## 提燈蛾墜落：往下掉 drop 像素、轉 spin 弧度
static func moth_death(since: float) -> Dictionary:
	var t := clampf(since / MOTH_DEATH_MS, 0.0, 1.0)
	return {
		"drop": 160.0 * _ease_in(t),
		"spin": 4.5 * t,
		"alpha": 1.0 if t < 0.5 else 1.0 - (t - 0.5) / 0.5,
		"burst": maxf(0.0, 1.0 - since / 220.0),
		"done": since >= MOTH_DEATH_MS,
	}


## 頭目崩落：前 600 毫秒震動越來越小，之後往下壓扁、傾斜、變暗。
## 腳底一直貼著地面：不再往下沉（之前 sink 34 px 加上傾斜，沉進地面約 45 px），傾斜時用 tilt_lift 抬回地面線
static func boss_fall(since: float) -> Dictionary:
	var t := clampf(since / BOSS_FALL_MS, 0.0, 1.0)
	var shake_t := clampf(since / 600.0, 0.0, 1.0)
	var sink_t := clampf((since - 450.0) / (BOSS_FALL_MS - 450.0), 0.0, 1.0)
	return {
		"shake": 10.0 * (1.0 - shake_t) * sin(since / 22.0),
		"sy": 1.0 - 0.16 * _ease_out(sink_t),
		"rot": -0.12 * _ease_out(sink_t),
		"dim": 1.0 - 0.45 * t,
		"dust": sink_t,
		"done": since >= BOSS_FALL_MS,
	}


## 以腳底中心為軸轉 rot 弧度時，底邊較低那一角會沉到地面下 half_width * |sin(rot)|；回傳要往上抬多少
static func tilt_lift(rot: float, half_width: float) -> float:
	return absf(sin(rot)) * half_width


## 碎屑：固定的亂數種子算出 count 片碎屑在 since 毫秒時的位置、角度和透明度。
## 往上和兩側噴，再被重力拉下來；落到地面（y >= 0）就停住
static func debris(seed: int, count: int, since: float, spread: float, height: float, life_ms: float) -> Array:
	var out: Array = []
	var s := since / 1000.0
	for i in count:
		var a := float((seed * 31 + i * 97) % 360) * PI / 180.0
		var speed := 120.0 + float((seed * 13 + i * 53) % 100) * 2.2
		var vx := cos(a) * speed * spread / 100.0
		var vy := -absf(sin(a)) * speed - 80.0
		var start := Vector2(float((i * 37) % 21 - 10) * spread / 40.0, -height * (0.25 + 0.6 * float(i % 5) / 4.0))
		var p := start + Vector2(vx * s, vy * s + 520.0 * s * s)
		if p.y > 0.0:
			p.y = 0.0
		out.append({"pos": p, "rot": a + s * 6.0, "alpha": clampf(1.0 - since / life_ms, 0.0, 1.0)})
	return out
