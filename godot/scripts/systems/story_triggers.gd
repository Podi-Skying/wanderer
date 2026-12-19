class_name StoryTriggers
extends RefCounted
## 劇本的位置觸發（七罪 v1 第三夜）：走到某個位置、某些旗標成立時自動發生的事
## （把藥袋交給禾嫂、帶著藥袋走過期限點、回營地補救、借燈扣燈火）。寫在 data/story/night<N>.json 的 triggers：
## {"id", "x_lt" / "x_gt", "requires_all": [...], "requires_any": [...], "unless": [...],
##  "set": {旗標}, "event": {事件；"action_sins" 指 sins.json 的 actions}, "lines": [字幕], "energy": 燈火增減}
## 每個觸發一夜一次（旗標 night_<NN>_trg_<id>）；事件交給 EventLog（同一個 key 不會加兩次）。


static func fired_flag(night: int, id: String) -> String:
	return "night_%02d_trg_%s" % [night + 1, id]


## 條件成立嗎（不看有沒有觸發過）
static func ready(t: Dictionary, x: float) -> bool:
	if t.has("x_lt") and not (x < float(t.x_lt)):
		return false
	if t.has("x_gt") and not (x > float(t.x_gt)):
		return false
	if not Dialogue.requires_all(t.get("requires_all", [])):
		return false
	if t.has("requires_any") and not Dialogue.any_flag(t.requires_any):
		return false
	return not Dialogue.any_flag(t.get("unless", []))


## 這一格該發生的觸發：照順序檢查（前一個設的旗標會影響後一個），設旗標、分派事件，回傳發生了的項目
## room：主角在哪一間（進城時觸發可以帶 room 條件，要在那一間才算；直線版的觸發沒有 room，不受影響）
static func check(story: Dictionary, x: float, night: int, room: String = "") -> Array:
	var out := []
	var list: Variant = story.get("triggers", [])
	if not (list is Array):
		return out
	for t in list:
		if not (t is Dictionary):
			continue
		var tid := String(t.get("id", ""))
		if tid == "" or Story.has(fired_flag(night, tid)) or not CityNight.in_room(t, room) or not ready(t, x):
			continue
		Story.set_flag(fired_flag(night, tid))
		var flags: Variant = t.get("set", {})
		if flags is Dictionary:
			for f in flags:
				Story.set_flag(String(f), flags[f])
		var ev: Variant = t.get("event", null)
		if ev is Dictionary:
			var e: Dictionary = (ev as Dictionary).duplicate(true)
			if e.has("action_sins"):
				e["sins"] = Sins.action_sins(String(e.action_sins))
			EventLog.dispatch(e, {}, night)
		out.append(t)
	return out
