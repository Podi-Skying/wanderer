class_name BellHeart
extends RefCounted
## 鈴心（月下鳴鐘機制 3/6，Kai 12/20）：三枚藏在高處，前兩枚各回一點生命，集滿三枚生命上限提高並回滿。
## 撿過的存在存檔的 bellhearts（舊存檔沒有這欄就是一枚都沒撿），死掉、讀檔都保留。

const RULES_PATH := "res://data/rules/bellhearts.json"

static var rules: Dictionary = {}
static var got: Array = []


static func _ensure() -> void:
	if not rules.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RULES_PATH)) if FileAccess.file_exists(RULES_PATH) else null
	rules = parsed if parsed is Dictionary else {"hearts": []}


static func all() -> Array:
	_ensure()
	var h: Variant = rules.get("hearts", [])
	return h if h is Array else []


static func total() -> int:
	return all().size()


static func count() -> int:
	return got.size()


static func heal() -> int:
	_ensure()
	return int(rules.get("heal", 20))


static func max_bonus() -> int:
	_ensure()
	return int(rules.get("max_bonus", 20))


static func reach_px() -> float:
	_ensure()
	return float(rules.get("reach_px", 70))


static func float_px() -> float:
	_ensure()
	return float(rules.get("float_px", 64))


## 生命上限的加成：集滿才有
static func bonus() -> int:
	return max_bonus() if total() > 0 and count() >= total() else 0


## 這一夜（0 起算）還沒撿的鈴心
static func waiting(night_index: int) -> Array:
	var out: Array = []
	for h in all():
		if h is Dictionary and int(h.get("night", 0)) == night_index + 1 and not got.has(String(h.get("id", ""))):
			out.append(h)
	return out


## 腳（feet）碰到哪一枚：回傳那一枚，沒有就回傳空的
static func touching(night_index: int, feet: Vector2) -> Dictionary:
	for h in waiting(night_index):
		var at := Vector2(float(h.x), float(h.y) - float_px())
		var body := feet - Vector2(0, float_px())
		if body.distance_to(at) <= reach_px():
			return h
	return {}


## 撿起：回傳 "heal"（前兩枚）、"max"（第三枚，集滿）或 ""（已經撿過／沒有這枚）
static func collect(id: String) -> String:
	if got.has(id):
		return ""
	var known := false
	for h in all():
		if h is Dictionary and String(h.get("id", "")) == id:
			known = true
	if not known:
		return ""
	got.append(id)
	return "max" if count() >= total() else "heal"


static func reset() -> void:
	got = []


static func to_dict() -> Array:
	return got.duplicate()


static func from_dict(d: Variant) -> void:
	got = []
	if not (d is Array):
		return
	for id in d:
		if id is String and not got.has(id):
			for h in all():
				if h is Dictionary and String(h.get("id", "")) == id:
					got.append(id)
