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


## 選第 i 個（可選的）選項；回傳人格的變化
func choose(i: int) -> Dictionary:
	var list := choices()
	if i < 0 or i >= list.size():
		return {}
	var c: Dictionary = list[i]
	_apply_set(c.get("set", {}))
	var result := Personality.apply(c.get("personality", {}))
	_enter(String(c.get("next", "")))
	return result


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
