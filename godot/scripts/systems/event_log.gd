class_name EventLog
extends RefCounted
## 統一事件記錄（七罪 v1 第 5 節）：對話選項、打 NPC、承諾、補救、燈臺休息都變成一筆事件。
## 去重：同一個 key 整份存檔只會分派一次（events_done）；第二次 record 回傳空的、任何系統都收不到。
## 分派順序固定：Story 旗標 → 人格 → 罪 → NPC 狀態 → 本夜事件清單。
## 讀檔不重播事件：罪、NPC、人格的狀態直接從存檔讀回來；night_events 只給結算顯示。

## 已經處理過的 key（照發生順序）
static var done_keys: Array = []
static var _done := {}
## 本夜的事件（完整格式，換夜存檔時清空）
static var night_events: Array = []
## 事件序號（存檔）
static var seq := 0
## 這一夜的遊戲時間（毫秒），由 main 每格寫入；自動測試才穩，不用真實時間
static var night_ms := 0.0


static func reset() -> void:
	done_keys = []
	_done = {}
	night_events = []
	seq = 0
	night_ms = 0.0


static func is_done(key: String) -> bool:
	return _done.has(key)


static func flag_of(key: String) -> String:
	return "ev_" + key


## key 只用小寫英文、數字、底線
static func valid_key(key: Variant) -> bool:
	if not (key is String) or key.is_empty():
		return false
	for ch in key:
		if not ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_"):
			return false
	return true


## 記錄並分派一筆事件。ev 至少要有 key；personality 是這個選項的人格影響（對話選項才有）。
## 回傳 {"recorded": bool, "personality": 人格的變化, "sins": {罪: 變化}, "npc": {...}, "event": 完整事件}
static func dispatch(ev: Dictionary, personality: Variant = {}, night: int = -1) -> Dictionary:
	var key := String(ev.get("key", ""))
	if not valid_key(key) or is_done(key):
		return {"recorded": false}
	if night < 0:
		night = Night.index
	done_keys.append(key)
	_done[key] = true
	seq += 1
	# 1. Story 旗標
	Story.set_flag(flag_of(key))
	var extra_flags: Variant = ev.get("set", {})
	if extra_flags is Dictionary:
		for f in extra_flags:
			Story.set_flag(String(f), extra_flags[f])
	# 2. 人格
	var p_result := Personality.apply(personality)
	# 3. 罪
	var sin_result := Sins.apply_event(ev, night)
	# 4. NPC 狀態
	var npc_result := NpcState.apply_event(ev, night)
	# 5. 本夜事件清單
	var full := build(ev, night)
	var results := {}
	for s in sin_result:
		results[s] = sin_result[s]
	if not npc_result.is_empty():
		results["npc"] = npc_result
	full["results"] = results
	night_events.append(full)
	return {"recorded": true, "personality": p_result, "sins": sin_result, "npc": npc_result, "event": full}


## 只記下 key、不分派（舊存檔轉換用：分數已經含這些選項的影響，補進來是為了之後不會再加一次）
static func mark_done(key: String) -> void:
	if valid_key(key) and not is_done(key):
		done_keys.append(key)
		_done[key] = true


## 事件的完整格式（第 5.2 節）
static func build(ev: Dictionary, night: int) -> Dictionary:
	var ctx: Dictionary = (ev.get("context", {}) as Dictionary).duplicate() if ev.get("context", {}) is Dictionary else {}
	var tags: Array = (ev.get("tags", []) as Array).duplicate() if ev.get("tags", []) is Array else []
	if ctx.has("had_alternative") and not bool(ctx.had_alternative) and not tags.has("no_alternative"):
		tags.append("no_alternative")
	var region := ""
	if night >= 0 and night < Night.count():
		region = String(Night.all[night].get("id", ""))
	return {
		"id": "e%d_%04d" % [night + 1, seq],
		"key": String(ev.get("key", "")),
		"type": String(ev.get("type", "dialogue_choice")),
		"night": night,
		"region": region,
		"scene": String(ev.get("scene", "")),
		"t_ms": int(night_ms),
		"actor": "cat",
		"target": String(ev.get("target", "")),
		"action": String(ev.get("action", "")),
		"context": ctx,
		"options": ev.get("options", []),
		"known": ev.get("known", []),
		"outcome": ev.get("outcome", {}),
		"affected": ev.get("affected", []),
		"severity": int(ev.get("severity", 1)),
		"tags": tags,
	}


## 本夜某一型的事件數（結算句用，例如承諾幾次、兌現幾次）
static func count_tonight(type: String) -> int:
	var n := 0
	for e in night_events:
		if String(e.get("type", "")) == type:
			n += 1
	return n


## 換夜：清空本夜事件
static func end_night() -> void:
	night_events = []


static func to_dict() -> Dictionary:
	return {"event_seq": seq, "events_done": done_keys.duplicate(), "night_events": night_events.duplicate(true)}


static func from_dict(d: Variant) -> void:
	reset()
	if not (d is Dictionary):
		return
	seq = maxi(0, int(d.get("event_seq", 0)))
	var keys: Variant = d.get("events_done", [])
	if keys is Array:
		for k in keys:
			mark_done(String(k) if k is String else "")
	var evs: Variant = d.get("night_events", [])
	if evs is Array:
		for e in evs:
			if e is Dictionary:
				night_events.append(e)
