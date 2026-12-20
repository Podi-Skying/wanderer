class_name Parry
## 完美格擋（Kai 12/20：月下鳴鐘機制融入第 1 件）
## 按下格擋鍵起 WINDOW_MS 內被打到 = 完美格擋：不扣血、打過來的那隻僵直、之後 COUNTER_MS 內下一刀加重（追擊）。
## 一直按住格擋鍵（或過了完美時機）被打到 = 普通格擋：傷害減半。
## 數字照月下鳴鐘 src/game.js（perfect .19 s、guardCD .275 s、counter 1.24 s、守衛僵直 1.12 s、守鐘者 .84 s）

const WINDOW_MS := 190.0
const COOLDOWN_MS := 275.0
const COUNTER_MS := 1240.0
## 追擊那一刀的倍數（月下鳴鐘一般斬 1、追擊 5；千夜的連段傷害本來就分段，取 2.5 倍不破壞頭目血量節奏）
const COUNTER_MULT := 2.5
const DOLL_STAGGER_MS := 1120.0
const BOSS_STAGGER_MS := 840.0
## 打過來的那隻離主角多遠以內才吃僵直（遠程彈幕被格掉不會讓遠處的頭目僵直）
const STAGGER_RANGE_PX := 220.0
const BLOCK_DAMAGE_K := 0.5


## "perfect"、"block" 或 "none"
static func outcome(pressed_at: float, held: bool, now: float) -> String:
	if now >= pressed_at and now - pressed_at <= WINDOW_MS:
		return "perfect"
	return "block" if held else "none"


## 普通格擋後實際扣多少（至少 1）
static func blocked_amount(amount: int) -> int:
	return maxi(1, int(ceil(amount * BLOCK_DAMAGE_K)))


## 追擊：counter_until 之前出的那一刀加重
static func counter_damage(damage: int, counter_until: float, now: float) -> int:
	return int(round(damage * COUNTER_MULT)) if now < counter_until else damage


## ---- 月華（月下鳴鐘機制 2/6）：每次完美格擋得一格，滿三格按月華斬鍵放出前後大範圍斬 ----
const LUNAR_MAX := 3
## 月下鳴鐘大範圍斬 9（一般斬 1），千夜一刀約 10；取 60，約頭目一成血，不會一刀秒小怪以外的東西
const BURST_DAMAGE := 60
## 前後各 230 px、高 150 px（一般爪擊只往前 95 px）
const BURST_REACH_PX := 230.0
const BURST_HEIGHT_PX := 150.0


static func gain_lunar(lunar: int) -> int:
	return mini(LUNAR_MAX, lunar + 1)


static func can_burst(lunar: int) -> bool:
	return lunar >= LUNAR_MAX


## 月華斬的範圍：以主角腳底為中心，前後都打
static func burst_box(feet: Vector2) -> Rect2:
	return Rect2(feet.x - BURST_REACH_PX, feet.y - BURST_HEIGHT_PX, BURST_REACH_PX * 2.0, BURST_HEIGHT_PX)
