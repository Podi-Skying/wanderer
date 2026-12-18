class_name Dialogue
extends RefCounted
## 對話與選擇：資料在 res://data/story/night<N>.json，程式只負責照資料走。
## 一段對話（talk）由節點組成；節點可以有 choices，選了之後寫故事旗標（Story）
## 並把人格影響交給 Personality。選項的 requires 是「任一旗標成立才出現」。

const STORY_PATH := "res://data/story/night%d.json"

var id := ""
var talk: Dictionary = {}
var node_id := ""


static func story_for(night_index: int) -> Dictionary:
	var path := STORY_PATH % (night_index + 1)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _init(talk_id: String = "", data: Dictionary = {}) -> void:
	id = talk_id
	talk = data


func start() -> void:
	_enter(String(talk.get("start", "")))


func is_done() -> bool:
	return node_id.is_empty()


func node() -> Dictionary:
	var nodes: Dictionary = talk.get("nodes", {})
	return nodes.get(node_id, {})


## 目前節點可選的選項（已經過 requires 篩選）
func choices() -> Array:
	var out := []
	for c in node().get("choices", []):
		if available(c):
			out.append(c)
	return out


static func available(choice: Dictionary) -> bool:
	var req: Variant = choice.get("requires", [])
	if req is String:
		req = [req]
	if not (req is Array) or req.is_empty():
		return true
	for f in req:
		if Story.has(String(f)):
			return true
	return false


## 沒有選項的節點往下走
func advance() -> void:
	if is_done() or not choices().is_empty():
		return
	_enter(String(node().get("next", "")))


## 選第 i 個（可選的）選項；回傳人格的變化。
## 選項有 event（七罪 v1）時交給 EventLog 分派：同一個 key 第二次選（例如讀檔後再走一次）旗標照設，
## 但人格、罪、NPC 都不再加。event.followups 是條件成立（requires 全部成立）才多記的事件。
func choose(i: int) -> Dictionary:
	var list := choices()
	if i < 0 or i >= list.size():
		return {}
	var c: Dictionary = list[i]
	_apply_set(c.get("set", {}))
	var result := {}
	var ev: Variant = c.get("event", {})
	if ev is Dictionary and ev.has("key"):
		result = dispatch_choice(c, list).get("personality", {})
	else:
		result = Personality.apply(c.get("personality", {}))
	last_choice = c
	_enter(String(c.get("next", "")))
	return result


## 最後一次選的選項（main 用來看有沒有承諾、要不要交東西）
var last_choice: Dictionary = {}


## 選項的事件：補上 options（同一節點其他選項的 key）、known（requires 裡當時成立的旗標）再分派
static func dispatch_choice(c: Dictionary, siblings: Array) -> Dictionary:
	var ev: Dictionary = (c.event as Dictionary).duplicate(true)
	var options := []
	for other in siblings:
		var oe: Variant = other.get("event", {})
		if other != c and oe is Dictionary and oe.has("key"):
			options.append(String(oe.key))
	ev["options"] = options
	var known := []
	var req: Variant = c.get("requires", [])
	if req is String:
		req = [req]
	if req is Array:
		for f in req:
			if Story.has(String(f)):
				known.append(String(f))
	ev["known"] = known
	if not ev.has("type"):
		ev["type"] = "dialogue_choice"
	if c.has("remedy") and not ev.has("remedy"):
		ev["remedy"] = c.remedy
	var out := EventLog.dispatch(ev, c.get("personality", {}))
	for fu in ev.get("followups", []):
		if fu is Dictionary and requires_all(fu.get("requires", [])):
			EventLog.dispatch(fu)
	return out


## requires 全部成立（followups 用；選項的 requires 是「任一」）
static func requires_all(req: Variant) -> bool:
	if req is String:
		req = [req]
	if not (req is Array):
		return true
	for f in req:
		if not Story.has(String(f)):
			return false
	return true


func _enter(next_id: String) -> void:
	var nodes: Dictionary = talk.get("nodes", {})
	node_id = next_id if nodes.has(next_id) else ""
	if not node_id.is_empty():
		_apply_set(node().get("set", {}))


static func _apply_set(values: Variant) -> void:
	if values is Dictionary:
		for k in values:
			Story.set_flag(String(k), values[k])


## 這一夜結算時要顯示的後果
static func summary_lines(story: Dictionary) -> Array:
	var out := []
	for item in story.get("summary", []):
		if not Story.has(String(item.get("flag", ""))):
			continue
		if item.has("unless") and Story.has(String(item.unless)):
			continue
		if item.has("and") and not Story.has(String(item.get("and"))):
			continue
		out.append(String(item.text))
	return out
