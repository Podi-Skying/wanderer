class_name Personality
extends RefCounted
## 星辰人格：四條人格軸的連續分數，旅人每做一次有意義的選擇就累積一點。
## 正數偏向第一個字母（E、S、T、J），負數偏向第二個字母（I、N、F、P）。
## 類型不會因為一次選擇就換：新的傾向要連續出現 CONFIRM_EVENTS 次才正式更新。
## 第三夜之前玩家看不到這些（Story 旗標 night_03_stars_unlocked 打開後才顯示）。
## 這是遊戲自己的機制，不是心理測驗，也不判斷善惡。

const AXES := ["ei", "sn", "tf", "jp"]
const LETTERS := {"ei": ["E", "I"], "sn": ["S", "N"], "tf": ["T", "F"], "jp": ["J", "P"]}
## 分數離 0 不到這麼多時，那條軸維持原本的字母，避免來回跳
const MARGIN := 1.5
const CONFIRM_EVENTS := 2
const UNLOCK_FLAG := "night_03_stars_unlocked"
## 四個群組與被動（被動名稱照企劃，數值要等戰鬥測試）
const GROUPS := {
	"analyst": {"name": "解析之星", "passive": "星辰解析", "hint": "看穿敵人的出招，下一擊打弱點更痛"},
	"diplomat": {"name": "共鳴之星", "passive": "靈魂共鳴", "hint": "守護與援助累積共鳴，換來短暫護盾"},
	"sentinel": {"name": "守序之星", "passive": "堅定守序", "hint": "穩定的格擋與閃避換來減傷"},
	"explorer": {"name": "本能之星", "passive": "瞬息本能", "hint": "閃避與反擊之後跑得更快"},
}

static var scores := {"ei": 0.0, "sn": 0.0, "tf": 0.0, "jp": 0.0}
static var current := ""
static var pending := ""
static var pending_events := 0
static var events := 0


static func reset() -> void:
	scores = {"ei": 0.0, "sn": 0.0, "tf": 0.0, "jp": 0.0}
	current = ""
	pending = ""
	pending_events = 0
	events = 0


## 一次選擇的影響，例如 {"ei": 1, "tf": -1}。回傳這次有沒有換類型、有沒有換群組
static func apply(effects: Variant) -> Dictionary:
	var result := {"changed": false, "group_changed": false, "from": current, "to": current}
	if not (effects is Dictionary) or effects.is_empty():
		return result
	var counted := false
	for axis in effects:
		if scores.has(axis):
			scores[axis] = float(scores[axis]) + float(effects[axis])
			counted = true
	if not counted:
		return result
	events += 1
	var lean := leaning()
	if current.is_empty():
		current = lean
	elif lean == current:
		pending = ""
		pending_events = 0
	else:
		if lean == pending:
			pending_events += 1
		else:
			pending = lean
			pending_events = 1
		if pending_events >= CONFIRM_EVENTS:
			result.changed = true
			result.group_changed = group_of(current) != group_of(lean)
			current = lean
			pending = ""
			pending_events = 0
	result.to = current
	return result


## 依目前分數算出最接近的類型；靠近 0 的軸沿用原本的字母（還沒有類型時偏向第二個字母）
static func leaning() -> String:
	var out := ""
	for i in AXES.size():
		var axis: String = AXES[i]
		var s := float(scores[axis])
		var pair: Array = LETTERS[axis]
		if absf(s) < MARGIN:
			out += current[i] if current.length() == 4 else pair[0 if s > 0.0 else 1]
		else:
			out += pair[0] if s > 0.0 else pair[1]
	return out


static func group_of(type: String) -> String:
	if type.length() != 4:
		return ""
	if type[1] == "N":
		return "analyst" if type[2] == "T" else "diplomat"
	return "sentinel" if type[3] == "J" else "explorer"


static func group() -> String:
	return group_of(current)


static func unlocked() -> bool:
	return Story.has(UNLOCK_FLAG)


static func is_valid_type(type: Variant) -> bool:
	if not (type is String) or type.length() != 4:
		return false
	for i in AXES.size():
		if not (type[i] in LETTERS[AXES[i]]):
			return false
	return true


static func to_dict() -> Dictionary:
	return {"scores": scores.duplicate(), "current": current, "pending": pending,
		"pending_events": pending_events, "events": events}


## 讀檔：分數是真正的資料，類型字串只是驗證用；對不上就從分數重算
static func from_dict(d: Variant) -> void:
	reset()
	if not (d is Dictionary):
		return
	var s: Variant = d.get("scores", {})
	if s is Dictionary:
		for axis in AXES:
			if s.has(axis) and (s[axis] is float or s[axis] is int):
				scores[axis] = float(s[axis])
	events = int(d.get("events", 0))
	var saved_current: Variant = d.get("current", "")
	var saved_pending: Variant = d.get("pending", "")
	if is_valid_type(saved_current):
		current = saved_current
	elif events > 0:
		current = leaning()
	if is_valid_type(saved_pending) and saved_pending != current:
		pending = saved_pending
		pending_events = clampi(int(d.get("pending_events", 0)), 0, CONFIRM_EVENTS - 1)
