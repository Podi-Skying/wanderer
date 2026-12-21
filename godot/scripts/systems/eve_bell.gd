class_name EveBell
extends RefCounted
## 敲鐘結局（月下鳴鐘機制 6/6，Kai 12/21：放在第七夜結尾）。
## 打倒第七夜頭目後不直接結束：走到暮鐘前按 E 敲鐘，才出結局卡。結局文字在 Arrow 劇本（data/story/arrow/）。

const RULES_PATH := "res://data/rules/evebell.json"

static var rules: Dictionary = {}


static func _ensure() -> void:
	if not rules.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RULES_PATH)) if FileAccess.file_exists(RULES_PATH) else null
	rules = parsed if parsed is Dictionary else {"night": 0}


## 這一夜（0 起算）有沒有暮鐘
static func here(night_index: int) -> bool:
	_ensure()
	return int(rules.get("night", 0)) == night_index + 1


static func x() -> float:
	_ensure()
	return float(rules.get("x", 0.0))


static func reach_px() -> float:
	_ensure()
	return float(rules.get("reach_px", 120.0))


static func near(p: Vector2, ground_y: float) -> bool:
	return absf(p.x - x()) <= reach_px() and absf(p.y - ground_y) < 40.0


## 結局卡的字：Arrow 劇本的標題、內文，加上鈴心數
static func ending(bellhearts: int, total: int) -> Dictionary:
	_ensure()
	var lines := ArrowStory.play(ArrowStory.load_project(String(rules.get("story", ""))), {"bellhearts": bellhearts})
	var title := "暮鐘已響"
	var body: Array = []
	for c in lines:
		if String(c.title) != "":
			title = String(c.title)
		if String(c.content) != "":
			body.append(String(c.content))
	return {"title": title, "body": body, "score": "鈴心 %d／%d" % [bellhearts, total]}
