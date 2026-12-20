class_name SaveGame
extends RefCounted
## 存檔：夜晚進度、能力、故事旗標、人格分數、事件記錄、七罪、NPC 狀態。存成 user://save.json（網頁版存在瀏覽器裡）。
## 讀檔時每一項都檢查過才套用，壞掉的欄位就用預設值。
##
## 第 2 版（七罪 v1）：加 event_seq、events_done、night_events、sins、npcs。
## 第 1 版自動轉換（migrate）：補欄位，舊旗標照回放表補進 events_done（人格不重算、不重複計分）；
## 第一次以第 2 版寫檔前把原檔複製成 <檔名>.v1.bak.json（已存在就不覆蓋）。
## 第 3 版（房間制地圖，Kai 12/18）：加 explore（每個區域去過的房間）。
## 第 2 版自動轉換：照進度補上去過的房間（前面幾夜全部、這一夜到存檔的燈臺為止），其他欄位不動；
## 第一次以第 3 版寫檔前把原檔複製成 <檔名>.v2.bak.json。第 1 版先轉第 2 版再轉第 3 版（備份照舊是 .v1.bak.json）。
## 鈴心（12/20）：加 bellhearts（撿過的鈴心 id），沒有這欄就當空的，版本不變。
## 比現在新的版本：peek 回 "newer"，不讀、不覆蓋、不刪除。

const PATH := "user://save.json"
static var active_path := PATH
const VERSION := 3

## 讀檔後：存檔時最後點亮的燈臺位置（-1 表示從這一夜開頭走）
static var last_checkpoint := -1.0

## 第 1 版的舊旗標 → 事件 key（七罪 v1 第 5.5 節的回放表）
const V1_REPLAY := [
	["night_01_asked_badger", "n1_village_ask"],
	["night_01_noticed_badger", "n1_village_notice"],
	["night_01_comforted_arong", "n1_arong_comfort"],
	["night_01_dream_evidence", "n1_arong_evidence"],
	["night_01_promised_arong", "n1_arong_promise"],
	["night_01_confronted_moren", "n1_moren_confront"],
	["night_01_asked_moren", "n1_moren_ask"],
	["night_01_nightmare_transfer_stopped", "n1_finale_stop"],
	["night_01_truth_revealed", "n1_finale_reveal"],
	["night_01_nightmare_shared", "n1_finale_share"],
	["night_01_transfer_continues", "n1_finale_keep"],
]


static func snapshot(night_index: int, checkpoint_x: float = -1.0) -> Dictionary:
	var ev := EventLog.to_dict()
	return {
		"version": VERSION,
		"night": night_index,
		"checkpoint_x": checkpoint_x,
		"abilities": Journey.abilities.duplicate(),
		"story": Story.to_dict(),
		"personality": Personality.to_dict(),
		"event_seq": ev.event_seq,
		"events_done": ev.events_done,
		"night_events": ev.night_events,
		"sins": Sins.to_dict(),
		"npcs": NpcState.to_dict(),
		"explore": Explore.to_dict(),
		"bellhearts": BellHeart.to_dict(),
	}


## 舊版存檔的備份檔名（第 1 版 .v1.bak.json、第 2 版 .v2.bak.json）
static func backup_path(path: String, version: int = 1) -> String:
	return path.get_basename() + ".v%d.bak.json" % version


static func save(night_index: int, path: String = active_path, checkpoint_x: float = -1.0) -> bool:
	_backup_old(path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(snapshot(night_index, checkpoint_x), "\t"))
	f.close()
	return true


## 第一次以新版覆蓋舊版存檔前，留一份原檔（.v<舊版>.bak.json；已經有備份就不動）
static func _backup_old(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	var d: Variant = JSON.parse_string(text)
	if not (d is Dictionary):
		return
	var v := int(d.get("version", 0))
	if v < 1 or v >= VERSION:
		return
	var bak := backup_path(path, v)
	if FileAccess.file_exists(bak):
		return
	var f := FileAccess.open(bak, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


static func exists(path: String = active_path) -> bool:
	return FileAccess.file_exists(path)


## 讀檔並套用，回傳存檔裡的夜晚（0 起算）；沒有、壞掉或比較新的版本回傳 -1
static func load_save(path: String = active_path) -> int:
	if not FileAccess.file_exists(path):
		return -1
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return apply(parsed)


## 存檔版本的狀態："ok"（1、2、3 都算）、"newer"（比遊戲新）、"bad"
static func version_state(d: Variant) -> String:
	if not (d is Dictionary):
		return "bad"
	var v: Variant = d.get("version", 0)
	if not (v is float or v is int):
		return "bad"
	if int(v) > VERSION:
		return "newer"
	if int(v) < 1:
		return "bad"
	return "ok"


## 只看不套用（標題畫面的「繼續旅程」那一行用）：{"state": "none"／"bad"／"newer"／"ok", "night", "checkpoint_x", "flags"}
static func peek(path: String = active_path) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"state": "none"}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var st := version_state(d)
	if st != "ok":
		return {"state": st}
	var cp: Variant = d.get("checkpoint_x", -1.0)
	var flags: Variant = d.get("story", {})
	return {"state": "ok", "night": clampi(int(d.get("night", 0)), 0, maxi(Night.count() - 1, 0)),
		"checkpoint_x": float(cp) if (cp is float or cp is int) else -1.0, "flags": flags if flags is Dictionary else {}}


static func _flag_on(flags: Dictionary, f: String) -> bool:
	return flags.has(f) and flags[f] != false and flags[f] != null


## 舊版 → 現在的版本（只在記憶體裡做）：一版一版往上轉
static func migrate(d: Dictionary) -> Dictionary:
	var out := d
	if int(out.get("version", 0)) < 2:
		out = migrate_v1(out)
	if int(out.get("version", 0)) < 3:
		out = migrate_v2(out)
	return out


## 第 2 版 → 第 3 版：補 explore（照進度推得出來的房間），其他欄位不動
static func migrate_v2(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	out["version"] = 3
	var night := clampi(int(out.get("night", 0)), 0, maxi(Night.count() - 1, 0))
	var cp: Variant = out.get("checkpoint_x", -1.0)
	out["explore"] = Explore.infer(night, float(cp) if (cp is float or cp is int) else -1.0)
	return out


## 第 1 版 → 第 2 版：補欄位、照回放表補 events_done；
## 答應過阿絨又選了「什麼都不改變」的存檔，照新玩家同一條公式補懶惰（scene n1_finale）
static func migrate_v1(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	out["version"] = 2
	var flags: Dictionary = out.get("story", {}) if out.get("story", {}) is Dictionary else {}
	var keys: Array = []
	for pair in V1_REPLAY:
		if _flag_on(flags, String(pair[0])):
			keys.append(String(pair[1]))
	if _flag_on(flags, "night_01_talked_moren") and not _flag_on(flags, "night_01_confronted_moren") \
			and not _flag_on(flags, "night_01_asked_moren"):
		keys.append("n1_moren_silent")
	var saved_sins := Sins.to_dict()
	Sins.reset()
	if _flag_on(flags, "night_01_promised_arong") and _flag_on(flags, "night_01_transfer_continues"):
		keys.append("n1_finale_promise_broken")
		Sins.apply_event(promise_broken_n1(), 0)
		Sins.refresh_levels()
	out["sins"] = Sins.to_dict()
	Sins.state = saved_sins
	out["event_seq"] = keys.size()
	out["events_done"] = keys
	out["night_events"] = []
	out["npcs"] = {}
	return out


## 第一夜「答應了阿絨，結局卻什麼都不改變」的懶惰事件（劇本 finale 和舊存檔轉換共用同一份）
static func promise_broken_n1() -> Dictionary:
	var story := Dialogue.story_for(0)
	var nodes: Dictionary = story.get("talks", {}).get("finale", {}).get("nodes", {})
	for c in nodes.get("e2", {}).get("choices", []):
		var ev: Variant = c.get("event", {})
		if ev is Dictionary and String(ev.get("key", "")) == "n1_finale_keep":
			for fu in ev.get("followups", []):
				if fu is Dictionary and String(fu.get("key", "")) == "n1_finale_promise_broken":
					return fu
	return {"key": "n1_finale_promise_broken", "scene": "n1_finale", "type": "promise_broken", "severity": 2,
		"context": {"warned": true, "had_alternative": true, "target_vulnerable": true}, "sins": {"sloth": "standard"}}


static func apply(d: Variant) -> int:
	if version_state(d) != "ok":
		return -1
	var data: Dictionary = d
	if int(data.get("version", 0)) < VERSION:
		data = migrate(data)
	var night := clampi(int(data.get("night", 0)), 0, maxi(Night.count() - 1, 0))
	var cp: Variant = data.get("checkpoint_x", -1.0)
	last_checkpoint = float(cp) if (cp is float or cp is int) else -1.0
	Journey.abilities = []
	var abilities: Variant = data.get("abilities", [])
	if abilities is Array:
		for id in abilities:
			Journey.grant(id)
	# 舊存檔相容：之前勝利一倒下就存成下一夜、能力還沒給（QA P0），讀到第 N 夜時補上前面幾夜的能力
	for id in Journey.abilities_before(night):
		Journey.grant(id)
	Story.from_dict(data.get("story", {}))
	Personality.from_dict(data.get("personality", {}))
	EventLog.from_dict(data)
	Sins.from_dict(data.get("sins", {}))
	NpcState.from_dict(data.get("npcs", {}))
	Explore.from_dict(data.get("explore", {}))
	# 鈴心（12/20 加）：舊存檔沒有這欄就是一枚都沒撿，不用升版本
	BellHeart.from_dict(data.get("bellhearts", []))
	return night


## 進度全部歸零（新的旅程、讀不到存檔回主選單）
static func clear_progress() -> void:
	Story.reset()
	Personality.reset()
	EventLog.reset()
	Sins.reset()
	NpcState.reset()
	Explore.reset()
	BellHeart.reset()


static func erase(path: String = active_path) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
