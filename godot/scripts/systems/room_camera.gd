class_name RoomCamera
extends RefCounted
## 房間制攝影機（純計算，測試用；Kai 12/18 整座城一張大地圖）：
## - 房間邊界鎖定：鏡頭中心夾在房間（或群組）範圍內，畫面永遠不露出房間外；房間比畫面窄或矮就置中
## - 垂直跟隨：站在地上時鏡頭中心在腳上方 FOOT_LIFT（平台吸附：跳起來鏡頭不上下晃）；
##   往下掉、往上跳太高時，主角在畫面上的位置不出 BAND 範圍（掉下去鏡頭直接跟）
## - 看上看下：站著不動按住「下」350 ms 鏡頭往下 180；按住舉燈 350 ms 往上 140（不超出房間）
## - 換房間：滑動 SLIDE_MS（鏡頭從舊房間的位置平滑滑到新房間）；門、洞口用淡出淡入（最暗壓到 FADE_MIN，
##   只會變暗、不會比原本亮，不閃白），最暗那一格硬切鏡頭

const VIEW := Vector2(1280.0 / 1.2, 720.0 / 1.2)
const LOOK_AHEAD := 60.0
## 站在地上時鏡頭中心在腳上方多少（腳在畫面 75% 高的地方）
const FOOT_LIFT := 150.0
## 主角腳底在畫面上最高、最低到哪（從畫面上緣算）：超出就跟著主角
const BAND_TOP := 140.0
const BAND_BOTTOM := 470.0
const LOOK_HOLD_MS := 350.0
const LOOK_DOWN_PX := 180.0
const LOOK_UP_PX := 140.0
const SMOOTH_SPEED := 7.0
const SLIDE_MS := 300.0
const FADE_MS := 360.0
## 淡出最暗到原本的幾倍（不到全黑，也不會比原本亮）
const FADE_MIN := 0.4
## 換房時房間暗度的漸變
const DARK_BLEND_MS := 400.0


## 鏡頭中心夾在範圍內：畫面（VIEW）整個在 bounds 裡；bounds 比畫面小的那一軸置中
static func clamp_center(c: Vector2, bounds: Rect2) -> Vector2:
	var half := VIEW / 2.0
	var x := bounds.get_center().x
	if bounds.size.x > VIEW.x:
		x = clampf(c.x, bounds.position.x + half.x, bounds.end.x - half.x)
	var y := bounds.get_center().y
	if bounds.size.y > VIEW.y:
		y = clampf(c.y, bounds.position.y + half.y, bounds.end.y - half.y)
	return Vector2(x, y)


## 垂直跟隨：腳底 foot_y、最後站穩的高度 anchor_y → 鏡頭中心 y（還沒夾房間邊界）
static func follow_y(foot_y: float, anchor_y: float) -> float:
	var half := VIEW.y / 2.0
	# 腳在畫面上的位置 = foot_y - (cy - half)，要在 BAND_TOP..BAND_BOTTOM 之間
	return clampf(anchor_y - FOOT_LIFT, foot_y + half - BAND_BOTTOM, foot_y + half - BAND_TOP)


## 看上看下的位移：按住多久、往哪邊（1 下、-1 上、0 沒有）
static func look_offset(held_ms: float, dir: int) -> float:
	if dir == 0 or held_ms < LOOK_HOLD_MS:
		return 0.0
	return LOOK_DOWN_PX if dir > 0 else -LOOK_UP_PX


## 這一格鏡頭要去哪：lock 房間固定在中心；follow 照主角走
static func target(foot: Vector2, facing: int, bounds: Rect2, mode: String, anchor_y: float, look_y: float) -> Vector2:
	if mode == "lock":
		return clamp_center(bounds.get_center(), bounds)
	# 看上看下加在夾好邊界的位置上（先加再夾的話，靠近房間頂端時看下方會被邊界吃掉）
	var c := clamp_center(Vector2(foot.x + facing * LOOK_AHEAD, follow_y(foot.y, anchor_y)), bounds)
	return clamp_center(c + Vector2(0.0, look_y), bounds)


## 平滑追上（和 Camera2D 的 position_smoothing_speed 7 一樣的指數趨近），追完再夾一次邊界
static func smooth(cur: Vector2, want: Vector2, dt: float, bounds: Rect2) -> Vector2:
	var k := 1.0 - exp(-SMOOTH_SPEED * dt)
	return clamp_center(cur.lerp(want, k), bounds)


## 滑動換房：t_ms 從開始算，回傳鏡頭中心（smoothstep，不會超過終點）
static func slide(t_ms: float, from: Vector2, to: Vector2) -> Vector2:
	var u := clampf(t_ms / SLIDE_MS, 0.0, 1.0)
	return from.lerp(to, u * u * (3.0 - 2.0 * u))


## 淡出淡入的亮度倍率（1 → FADE_MIN → 1），只會變暗
static func fade_k(t_ms: float) -> float:
	if t_ms <= 0.0 or t_ms >= FADE_MS:
		return 1.0
	return 1.0 - (1.0 - FADE_MIN) * sin(PI * t_ms / FADE_MS)


## 淡出淡入在哪一格硬切鏡頭（最暗那一刻）
static func fade_cut(t_ms: float) -> bool:
	return t_ms >= FADE_MS / 2.0


## 換房後房間暗度從 from 漸變到 to
static func dark_blend(t_ms: float, from: Color, to: Color) -> Color:
	var u := clampf(t_ms / DARK_BLEND_MS, 0.0, 1.0)
	var c := from.lerp(to, u)
	c.a = 1.0
	return c


## 房間暗度（0.58 是第一夜）→ 世界顏色倍率：和 Night.darkness_scale 同一條公式、同一個底色，不會比七夜亮
const DARK_BASE := Color(0.46, 0.5, 0.54)


static func dark_color(darkness: float) -> Color:
	var k := clampf(1.0 - (darkness - 0.58) * 1.5, 0.8, 1.1)
	var c := DARK_BASE * k
	c.a = 1.0
	return c
