class_name EnemyFx
extends RefCounted
## 敵人和頭目的受擊、死亡動作（純計算，畫面在 StrawDoll／StoneGate）。
## 美術總監 Sprint 3 交接單（docs/studio/handoffs/sprint3-art-death-anim.md）A1–A5：
## 整張圖不旋轉倒下、不非等比壓扁；換姿勢＋落地重量；碎片是單顆石頭／單束稻草、各自飛、落地就停。
## 有 B 類新圖（倒下四格、草偶死亡三格）時換成換格，時間表見各函式。

## 受擊後仰：180 毫秒
const HURT_MS := 180.0
## 草偶倒地（#34 A4）：後仰定格、身體淡出，稻草和面具碎片各自飛出去落地；碎片躺一下才淡出，播完節點才藏
const DOLL_DEATH_MS := 2000.0
## 提燈蛾墜落：翅膀停住、打轉往下掉、淡出
const MOTH_DEATH_MS := 720.0
## 頭目倒下（#33 A1）：總長不變，1.8 秒後開結尾對話
const BOSS_FALL_MS := 1800.0
## 頭目被打倒那一下的頓幀（比終結技 90 重一點）；落地再頓 60
const BOSS_DEFEAT_HITSTOP_MS := 120.0
## 倒下時顏色漸變到偏冷灰（美術總監 A1：最暗不低於 0.72，看得出石頭紋理）
const BOSS_FALL_GREY := Color(0.74, 0.76, 0.75)
## 壓扁、拉長任何時候都控制在 ±6%（A7）
const SQUASH_LIMIT := 0.06

## 倒下的三種畫法：single＝只有一張圖（第二到七夜的頭目），pose＝有施法姿勢圖（第一夜，換 pose_5），
## fall_art＝有 B 類倒下四格（assets/bosses/night1-fall/fall_1–4）
const FALL_SINGLE := "single"
const FALL_POSE := "pose"
const FALL_ART := "fall_art"

## rock_chips.webp（405×277）裡單顆石頭的框（原圖像素 x, y, w, h）。
## 美術總監給的框（A2）R1 下緣切到石頭 5 px、R2 左上切到 1–2 px；這裡改成每顆石頭不透明區（alpha > 40）外擴 3 px
const ROCK_PIECES := [
	Rect2(159, 26, 95, 96),   # R1 大塊帶苔蘚
	Rect2(258, 119, 87, 85),  # R2 大塊帶苔蘚
	Rect2(115, 139, 55, 58),  # R3 中塊
	Rect2(203, 204, 48, 43),  # R4 中塊
	Rect2(91, 95, 32, 37),    # R5 小塊
	Rect2(74, 189, 27, 28),   # R6 小塊
]
const ROCK_SCALES := [0.42, 0.42, 0.32, 0.32, 0.25, 0.25]
const ROCK_TINT := Color(0.86, 0.86, 0.82)
## straw_scraps.webp（487×344）裡的稻草和面具碎片（A4）；中間那塊正面大面具不用（和草偶側面灰木面具對不上）。
## 同樣是不透明區外擴 3 px
const STRAW_PIECES := [
	Rect2(161, 195, 71, 60),  # S1 三角形面具碎片
	Rect2(22, 240, 120, 75),  # S2 一束稻草
	Rect2(138, 26, 79, 77),   # S3 一束稻草
	Rect2(57, 160, 104, 38),  # S4 長稻草
	Rect2(146, 271, 76, 43),  # S5 短稻草
	Rect2(139, 122, 74, 34),  # S6 長稻草
]
const STRAW_SCALES := [0.25, 0.3, 0.28, 0.28, 0.26, 0.26]


static func _ease_in(t: float) -> float:
	return t * t


static func _ease_out(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)


static func _ease_in_out(t: float) -> float:
	return 2.0 * t * t if t < 0.5 else 1.0 - 2.0 * (1.0 - t) * (1.0 - t)


static func _k(since: float, from: float, to: float) -> float:
	return clampf((since - from) / (to - from), 0.0, 1.0)


## 固定種子的 0–1 亂數（同一組參數每次一樣，測試和截圖才穩定）
static func _rand(seed: int, i: int, salt: int) -> float:
	var v := sin(float(seed) * 12.9898 + float(i) * 78.233 + float(salt) * 37.719) * 43758.5453
	return v - floorf(v)


## 壓扁、拉長夾在 ±6%
static func clamp_squash(v: float) -> float:
	return clampf(v, 1.0 - SQUASH_LIMIT, 1.0 + SQUASH_LIMIT)


## 受擊後仰：被打的反方向傾、壓扁一點再彈回。since 是距離被打的毫秒
static func hurt_pose(since: float) -> Dictionary:
	if since < 0.0 or since >= HURT_MS:
		return {"lean": 0.0, "sx": 1.0, "sy": 1.0, "shift": 0.0, "active": false}
	var k := 1.0 - since / HURT_MS
	var bounce := sin(k * PI)
	return {"lean": -0.22 * k, "sx": 1.0 - 0.06 * bounce, "sy": 1.0 + 0.04 * bounce, "shift": -8.0 * k, "active": true}


# ---------------------------------------------------------------- 草偶死亡（A4、A5）

## 草偶倒地的身體。shift 是往「被打的反方向」退幾像素、lean 是往那邊後仰（弧度，乘上方向）；
## 不轉倒、不沉、不壓（sink 恆 0、sx = sy = 1）。
## frame：-1＝停在被打倒那一格；走路圖時是第幾格（第 3 格雙腳併攏）；有死亡圖（has_art）時是死亡圖第幾格。
## 時間表（無死亡圖）：0–90 頓幀；90–220 換第 3 格、退 10 px、後仰到 0.12（ease-out）後停住；220–420 淡出（ease-in）。
## 有死亡圖（B3）：90–230 death_1（退 10 px）；230–430 death_2；430–880 death_3；880–1180 淡出。
static func doll_death(since: float, has_art: bool = false) -> Dictionary:
	var out := {"frame": -1, "sheet": "walk", "shift": 0.0, "lean": 0.0, "alpha": 1.0, "sink": 0.0, "sx": 1.0, "sy": 1.0,
		"done": since >= DOLL_DEATH_MS}
	if since < 90.0:
		return out
	if has_art:
		out.sheet = "death"
		out.frame = 0 if since < 230.0 else (1 if since < 430.0 else 2)
		out.shift = 10.0 * _ease_out(_k(since, 90.0, 230.0))
		out.alpha = 1.0 - _ease_in(_k(since, 880.0, 1180.0))
		return out
	out.frame = 3
	var k := _ease_out(_k(since, 90.0, 220.0))
	out.shift = 10.0 * k
	out.lean = 0.12 * k
	out.alpha = 1.0 - _ease_in(_k(since, 220.0, 420.0))
	return out


## 一顆碎片：起始時間、原圖框、縮放、起點（相對腳底中心，y 往上是負）、速度、重力、自轉、
## 水平阻力（每秒剩幾成，1＝沒有阻力）、左右飄的幅度、落地彈幾成（0＝不彈）、躺多久、淡出多久。
## r 是落地時中心離地面多高（框短邊的 35%）
static func _piece(start_ms: float, src: Rect2, scale: float, p0: Vector2, v0: Vector2, g: float, spin: float,
		drag: float, sway: float, bounce: float, lie_ms: float, fade_ms: float) -> Dictionary:
	return {"start": start_ms, "src": src, "scale": scale, "p0": p0, "v0": v0, "g": g, "spin": spin, "drag": drag,
		"sway": sway, "bounce": bounce, "lie": lie_ms, "fade": fade_ms, "r": 0.35 * minf(src.size.x, src.size.y) * scale}


## 飛多久落地（y 往下是正，起點 y0 ≤ 0、地面 0）
static func _land_time(y0: float, vy: float, g: float) -> float:
	return (-vy + sqrt(maxf(0.0, vy * vy - 2.0 * g * y0))) / g


## 有阻力時的水平位移：x(t) = vx (d^t − 1) / ln d
static func _drag_x(vx: float, drag: float, t: float) -> float:
	if drag >= 0.999:
		return vx * t
	return vx * (pow(drag, t) - 1.0) / log(drag)


## 稻草左右飄（週期 300 ms）
static func _sway(amp: float, t: float) -> float:
	return amp * sin(TAU * t / 0.3)


## 碎片在 since（從這顆開始算）毫秒時的狀態 {src, scale, pos, rot, alpha, landed, stopped}。
## 第一次碰地：彈 bounce 成（x、自轉剩 3 成）；第二次碰地（或不彈的碎片第一次）就完全停住，不沿地面滑
static func piece_state(pc: Dictionary, since: float) -> Dictionary:
	var out := {"src": pc.src, "scale": pc.scale, "pos": pc.p0, "rot": 0.0, "alpha": 0.0, "landed": false, "stopped": false}
	if since < 0.0:
		return out
	var t := since / 1000.0
	var r := float(pc.r)
	var g := float(pc.g)
	var drag := float(pc.drag)
	var amp := float(pc.sway)
	var spin := float(pc.spin)
	var v0: Vector2 = pc.v0
	var p0: Vector2 = pc.p0
	var t1 := _land_time(p0.y + r, v0.y, g)
	if t < t1:
		out.pos = Vector2(p0.x + _drag_x(v0.x, drag, t) + _sway(amp, t), p0.y + v0.y * t + 0.5 * g * t * t)
		out.rot = spin * t
		out.alpha = 1.0
		return out
	out.landed = true
	var x_end := p0.x + _drag_x(v0.x, drag, t1) + _sway(amp, t1)
	var rot_end := spin * t1
	var stop_t := t1
	if float(pc.bounce) > 0.0:
		var vyb := -float(pc.bounce) * (v0.y + g * t1)
		var vxb := 0.3 * v0.x * (pow(drag, t1) if drag < 0.999 else 1.0)
		var t2 := 2.0 * absf(vyb) / g
		var dt := t - t1
		if dt < t2:
			out.pos = Vector2(x_end + vxb * dt, -r + vyb * dt + 0.5 * g * dt * dt)
			out.rot = rot_end + 0.3 * spin * dt
			out.alpha = 1.0
			return out
		x_end += vxb * t2
		rot_end += 0.3 * spin * t2
		stop_t = t1 + t2
	out.stopped = true
	out.pos = Vector2(x_end, -r)
	out.rot = rot_end
	var lying := (t - stop_t) * 1000.0
	out.alpha = 1.0 - clampf((lying - float(pc.lie)) / float(pc.fade), 0.0, 1.0)
	return out


## 碎片哪一刻完全停住（毫秒，從這顆開始算）
static func piece_stop_ms(pc: Dictionary) -> float:
	var v0: Vector2 = pc.v0
	var p0: Vector2 = pc.p0
	var g := float(pc.g)
	var t1 := _land_time(p0.y + float(pc.r), v0.y, g)
	var t2 := 2.0 * float(pc.bounce) * (v0.y + g * t1) / g
	return (t1 + maxf(0.0, t2)) * 1000.0


## 草偶碎片（A4）：h 是草偶畫面高度；k 是大小倍率（size_scale）。x 往正＝背對主角（被打飛的方向）。
## S1 面具碎片 120 ms 從頭部前緣往後上方彈出；S2–S6 稻草 240 ms 從身體中心往四周噴，有水平阻力、左右飄，落地就停（不彈）
## custom 是 B4 新圖（fx.json 的 doll_pieces.pieces，FxArt.pieces 讀出來的 [{rect, kind}]）：
## kind 以 mask 開頭的從頭部彈出、其他從身體中心噴，時間從 death_2（230 ms）開始，縮放 0.25 × k
static func doll_pieces(h: float, k: float, custom: Array = []) -> Array:
	var out: Array = []
	if not custom.is_empty():
		for i in custom.size():
			var rect: Rect2 = custom[i].rect
			var side := 1.0 if i % 2 == 1 else -1.0
			if String(custom[i].kind).begins_with("mask"):
				out.append(_piece(230.0, rect, 0.25 * k, Vector2(-0.1 * h, -0.78 * h),
					Vector2(side * lerpf(100.0, 200.0, _rand(5, i, 1)), -lerpf(200.0, 280.0, _rand(5, i, 2))), 1100.0,
					side * 6.0, 1.0, 0.0, 0.0, 400.0, 250.0))
			else:
				out.append(_piece(230.0, rect, 0.25 * k, Vector2(0.0, -0.5 * h),
					Vector2(side * lerpf(60.0, 160.0, _rand(5, i, 3)), -lerpf(120.0, 220.0, _rand(5, i, 4))), 600.0,
					side * 2.0, 0.4, 6.0, 0.0, 400.0, 250.0))
		return out
	out.append(_piece(120.0, STRAW_PIECES[0], STRAW_SCALES[0] * k, Vector2(-0.1 * h, -0.78 * h),
		Vector2(lerpf(140.0, 200.0, _rand(3, 0, 1)), -260.0), 1100.0, 6.0, 1.0, 0.0, 0.0, 400.0, 250.0))
	for i in range(1, 6):
		var side := 1.0 if i % 2 == 1 else -1.0
		var vx := side * lerpf(60.0, 160.0, _rand(3, i, 2))
		var vy := -lerpf(120.0, 220.0, _rand(3, i, 3))
		var spin := (1.0 if _rand(3, i, 4) > 0.5 else -1.0) * 2.0
		out.append(_piece(240.0, STRAW_PIECES[i], STRAW_SCALES[i] * k, Vector2(0.0, -0.5 * h), Vector2(vx, vy),
			600.0, spin, 0.4, 6.0, 0.0, 400.0, 250.0))
	return out


## 腳邊灰塵：300 ms 起 400 ms，不透明 0.45 → 0；草偶 0.16 倍、其他敵人 0.18 倍（A4、A5）
static func doll_dust(since: float, straw: bool) -> Dictionary:
	var a := 0.0
	if since >= 300.0 and since < 700.0:
		a = 0.45 * (1.0 - _ease_out(_k(since, 300.0, 700.0)))
	return {"scale": 0.16 if straw else 0.18, "alpha": a}


## 其他夜有自己側面圖的敵人（A5）：倒下那一刻 hit_spark 0.22 倍一閃 120 ms，不噴稻草
static func death_spark(since: float) -> float:
	if since < 0.0 or since >= 120.0:
		return 0.0
	var t := since / 120.0
	return 1.0 - t * t


# ---------------------------------------------------------------- 頭目倒下（A1–A3）

## 頭目倒下的姿勢。全程不旋轉、等比（rot 0、sx = sy = 1），腳底貼地（lift ≥ 0，只會往上抬再落下）。
## frame："" 停在被打倒那一格；"pose_5" 跪地；有 B 圖時 "fall_1"–"fall_4"。
## shake／recoil 是 x 位移（recoil 負＝往後退，乘面向）；grey 0–1 是往冷灰漸變的進度；
## heart_k／heart_a 門心光的大小和不透明；spark_a 門心 hit_spark 的不透明。
## A（pose）時間表：0–120 停住、門心爆光；120–450 左右晃 6 → 0 px（約 18 Hz）；450 換跪地、抬 28 px、
## 110 ms ease-in 落地；560 落地（頓幀、鏡頭震、灰塵、碎石）；560–700 彈 4 px；700 以後靜止，對話中留著。
## B（fall_art）：0–100 停住；100–450 fall_1 往後退 12 px、晃 4 → 0；450 fall_2 抬 28 px 落地；950 fall_3；1250 fall_4。
## single（只有一張圖）：不換圖也不抬，晃、落地衝擊、灰塵碎石、變灰照樣。
static func boss_fall(since: float, mode: String = FALL_POSE) -> Dictionary:
	var out := {"frame": "", "shake": 0.0, "recoil": 0.0, "lift": 0.0, "rot": 0.0, "sx": 1.0, "sy": 1.0,
		"grey": 0.0, "heart_k": 0.3, "heart_a": 1.0, "spark_a": 0.0, "done": since >= BOSS_FALL_MS}
	var s := maxf(0.0, since)
	var art := mode == FALL_ART
	var hold := 100.0 if art else 120.0
	var amp := 4.0 if art else 6.0
	# 晃：幅度 ease-out 衰減
	if s >= hold and s < 450.0:
		out.shake = amp * (1.0 - _ease_out(_k(s, hold, 450.0))) * sin(TAU * 18.0 * (s - hold) / 1000.0)
	if art:
		out.recoil = -12.0 * _ease_out(_k(s, 100.0, 450.0))
		if s >= 1250.0:
			out.frame = "fall_4"
		elif s >= 950.0:
			out.frame = "fall_3"
		elif s >= 450.0:
			out.frame = "fall_2"
		elif s >= 100.0:
			out.frame = "fall_1"
	elif mode == FALL_POSE and s >= 450.0:
		out.frame = "pose_5"
	# 換跪姿那一下抬 28 px，110 ms ease-in（越掉越快）落到地面；落地後 back-out 彈 4 px
	if mode != FALL_SINGLE:
		if s >= 450.0 and s < 560.0:
			out.lift = 28.0 * (1.0 - _ease_in(_k(s, 450.0, 560.0)))
		elif s >= 560.0 and s < 700.0:
			out.lift = 4.0 * sin(PI * _ease_out(_k(s, 560.0, 700.0)))
	out.grey = _ease_in_out(_k(s, 450.0, 1300.0))
	# 門心：一開始放大到 0.3、全亮，120–450 縮回 0.12、慢慢暗，450–600 熄滅；hit_spark 只在一開始那一下
	if s < hold:
		out.spark_a = 1.0 - _ease_in(s / hold)
	else:
		var k2 := _k(s, hold, 450.0)
		out.heart_k = lerpf(0.3, 0.12, k2)
		out.heart_a = lerpf(1.0, 0.6, k2) * (1.0 - _k(s, 450.0, 600.0))
	return out


## 頭目倒下的顏色：原色往冷灰漸變（不再乘到 55%）
static func boss_fall_tint(base: Color, grey: float) -> Color:
	var c := base * Color.WHITE.lerp(BOSS_FALL_GREY, clampf(grey, 0.0, 1.0))
	c.a = base.a
	return c


## 落地的衝擊點：{at, hitstop, shake_px, shake_ms}。560 落地；有 B 圖時 1250 殘骸塌下再震一下
static func boss_fall_impacts(mode: String = FALL_POSE) -> Array:
	var out: Array = [{"at": 560.0, "hitstop": 60.0, "shake_px": 8.0, "shake_ms": 250.0}]
	if mode == FALL_ART:
		out.append({"at": 1250.0, "hitstop": 0.0, "shake_px": 4.0, "shake_ms": 180.0})
	return out


## 這一格（prev → now）有沒有跨過 at
static func crossed(prev: float, now: float, at: float) -> bool:
	return prev < at and now >= at


## 鏡頭震動：px 起、ms 內線性衰減到 0，水平為主、垂直一半
static func camera_shake(since: float, px: float, ms: float) -> Vector2:
	if since < 0.0 or since >= ms or px <= 0.0:
		return Vector2.ZERO
	var k := px * (1.0 - since / ms)
	return Vector2(sin(since / 11.0) * k, cos(since / 17.0) * k * 0.5)


## 頭目碎石（A2）：half_w 是受擊框半寬、look_h 是身高。單顆石頭；第一波 560 ms 從膝蓋、手掌著地點往外上方噴（6 顆），
## 第二波從拱門高度往下掉（900 ms 起 4 顆；有 B 圖時 950 ms 起 5 顆）。碰地彈一次（y 速度 × −0.25，x、自轉 × 0.3），
## 第二次碰地完全停住，躺 500 ms 後 300 ms 淡出
static func boss_pieces(half_w: float, look_h: float, mode: String = FALL_POSE) -> Array:
	var out: Array = []
	var box_w := half_w * 2.0
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p0 := Vector2(side * 0.3 * box_w, -lerpf(20.0, 60.0, _rand(7, i, 1)))
		var v0 := Vector2(side * lerpf(120.0, 260.0, _rand(7, i, 2)), -lerpf(220.0, 380.0, _rand(7, i, 3)))
		var spin := (1.0 if _rand(7, i, 4) > 0.5 else -1.0) * lerpf(3.0, 6.0, _rand(7, i, 5))
		out.append(_piece(560.0, ROCK_PIECES[i], ROCK_SCALES[i], p0, v0, 1400.0, spin, 1.0, 0.0, 0.25, 500.0, 300.0))
	var wave2: Array = [2, 4, 3, 5, 2] if mode == FALL_ART else [2, 4, 3, 5]
	var at := 950.0 if mode == FALL_ART else 900.0
	for j in wave2.size():
		var idx: int = wave2[j]
		var p0 := Vector2((_rand(11, j, 1) - 0.5) * 0.5 * box_w, -look_h * 0.9)
		var v0 := Vector2((_rand(11, j, 2) * 2.0 - 1.0) * 40.0, 0.0)
		var spin := (_rand(11, j, 3) * 2.0 - 1.0) * 4.0
		out.append(_piece(at + float(j) * 30.0, ROCK_PIECES[idx], ROCK_SCALES[idx], p0, v0, 1400.0, spin, 1.0, 0.0, 0.25, 500.0, 300.0))
	return out


## 一組碎片在 since（從倒下／死亡算起）時的狀態，還沒開始的不列
static func pieces_at(pieces: Array, since: float) -> Array:
	var out: Array = []
	for pc in pieces:
		if since >= float(pc.start):
			out.append(piece_state(pc, since - float(pc.start)))
	return out


## 第二波碎石第一顆落地的時間（毫秒，從倒下算）
static func boss_wave2_land_ms(half_w: float, look_h: float, mode: String = FALL_POSE) -> float:
	var first := INF
	for pc in boss_pieces(half_w, look_h, mode).slice(6):
		var p0: Vector2 = pc.p0
		var v0: Vector2 = pc.v0
		first = minf(first, float(pc.start) + _land_time(p0.y + float(pc.r), v0.y, float(pc.g)) * 1000.0)
	return first


## 落地灰塵（A3）：[{x, scale, alpha, flip}]，x 相對守像中心、畫在地面線。
## 560 ms 左右各一張：0.42 → 0.55 倍、往外 60 px、700 ms、不透明 0.7 → 0（ease-out）；
## 第二波碎石落地時置中一張 0.3 倍、0.4 → 0；有 B 圖時 1250 殘骸塌下置中 0.45 倍
static func boss_dust(since: float, half_w: float, look_h: float, mode: String = FALL_POSE) -> Array:
	var out: Array = []
	var box_w := half_w * 2.0
	if since >= 560.0 and since < 1260.0:
		var k := _ease_out(_k(since, 560.0, 1260.0))
		for side: float in [-1.0, 1.0]:
			out.append({"x": side * (0.3 * box_w + 60.0 * k), "scale": lerpf(0.42, 0.55, k), "alpha": 0.7 * (1.0 - k), "flip": side < 0.0})
	var land := boss_wave2_land_ms(half_w, look_h, mode)
	if since >= land and since < land + 500.0:
		var k2 := _ease_out(_k(since, land, land + 500.0))
		out.append({"x": 0.0, "scale": lerpf(0.3, 0.36, k2), "alpha": 0.4 * (1.0 - k2), "flip": false})
	if mode == FALL_ART and since >= 1250.0 and since < 1950.0:
		var k3 := _ease_out(_k(since, 1250.0, 1950.0))
		out.append({"x": 0.0, "scale": lerpf(0.45, 0.55, k3), "alpha": 0.6 * (1.0 - k3), "flip": true})
	return out


## 碎屑：固定的亂數種子算出 count 片碎屑在 since 毫秒時的位置、角度和透明度（裂牆碎掉用，NightLevel）。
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
