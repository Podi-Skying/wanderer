class_name SaveGame
extends RefCounted
## 存檔：夜晚進度、能力、故事旗標、人格分數。存成 user://save.json（網頁版存在瀏覽器裡）。
## 讀檔時每一項都檢查過才套用，壞掉的欄位就用預設值。

const PATH := "user://save.json"
const VERSION := 1

## 讀檔後：存檔時最後點亮的燈臺位置（-1 表示從這一夜開頭走）
static var last_checkpoint := -1.0


static func snapshot(night_index: int, checkpoint_x: float = -1.0) -> Dictionary:
	return {
		"version": VERSION,
		"night": night_index,
		"checkpoint_x": checkpoint_x,
		"abilities": Journey.abilities.duplicate(),
		"story": Story.to_dict(),
		"personality": Personality.to_dict(),
	}


static func save(night_index: int, path: String = PATH, checkpoint_x: float = -1.0) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(snapshot(night_index, checkpoint_x), "\t"))
	f.close()
	return true


static func exists(path: String = PATH) -> bool:
	return FileAccess.file_exists(path)


## 讀檔並套用，回傳存檔裡的夜晚（0 起算）；沒有或壞掉回傳 -1
static func load_save(path: String = PATH) -> int:
	if not FileAccess.file_exists(path):
		return -1
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return apply(parsed)


## 只看不套用（標題畫面的「繼續旅程」那一行用）：{"state": "none"／"bad"／"ok", "night", "checkpoint_x", "flags"}
static func peek(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"state": "none"}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or int(d.get("version", 0)) != VERSION:
		return {"state": "bad"}
	var cp: Variant = d.get("checkpoint_x", -1.0)
	var flags: Variant = d.get("story", {})
	return {"state": "ok", "night": clampi(int(d.get("night", 0)), 0, maxi(Night.count() - 1, 0)),
		"checkpoint_x": float(cp) if (cp is float or cp is int) else -1.0, "flags": flags if flags is Dictionary else {}}


static func apply(d: Variant) -> int:
	if not (d is Dictionary) or int(d.get("version", 0)) != VERSION:
		return -1
	var night := clampi(int(d.get("night", 0)), 0, maxi(Night.count() - 1, 0))
	var cp: Variant = d.get("checkpoint_x", -1.0)
	last_checkpoint = float(cp) if (cp is float or cp is int) else -1.0
	Journey.abilities = []
	var abilities: Variant = d.get("abilities", [])
	if abilities is Array:
		for id in abilities:
			Journey.grant(id)
	# 舊存檔相容：之前勝利一倒下就存成下一夜、能力還沒給（QA P0），讀到第 N 夜時補上前面幾夜的能力
	for id in Journey.abilities_before(night):
		Journey.grant(id)
	Story.from_dict(d.get("story", {}))
	Personality.from_dict(d.get("personality", {}))
	return night


static func erase(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
