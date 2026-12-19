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
	if not echo.is_empty():
		return echo
	var nodes: Dictionary = talk.get("nodes", {})
	return nodes.get(node_id, {})


## 選完選項先把白貓說的那句顯示一次（試玩回報 #9：選了什麼對話裡看不到）。對話框打開時才開（echo_choices），
## 純邏輯測試照舊直接跳下一句。echo 期間 node() 回傳這句、沒有選項，advance() 才真的進下一個節點
var echo_choices := false
var echo := {}
var _echo_next := ""
const ECHO_SPEAKER := "白貓"


static func echo_node(c: Dictionary) -> Dictionary:
	return {"speaker": ECHO_SPEAKER, "text": String(c.get("text", "")), "portrait": "cat", "echo": true}


## 目前節點可選的選項（已經過 requires 篩選）
func choices() -> Array:
	var out := []
	if not echo.is_empty():
		return out
	for c in node().get("choices", []):
		if available(c):
			out.append(c)
	return out


static func available(choice: Dictionary) -> bool:
	if any_flag(choice.get("unless", [])):
		return false
	var req: Variant = choice.get("requires", [])
	if req is String:
		req = [req]
	if not (req is Array) or req.is_empty():
		return true
	for f in req:
		if Story.has(String(f)):
			return true
	return false


## 沒有選項的節點往下走（有 branch 時第一個條件成立的分支優先）
func advance() -> void:
	if not echo.is_empty():
		echo = {}
		_enter(_echo_next)
		return
	if is_done() or not choices().is_empty():
		return
	_enter(next_of(node()))


## 節點的下一句：branch 是 [{"requires": 任一, "requires_all": 全部, "unless": 任一成立就跳過, "next"}]，都不成立走 next
static func next_of(n: Dictionary) -> String:
	for b in n.get("branch", []):
		if not (b is Dictionary):
			continue
		if b.has("requires") and not any_flag(b.requires):
			continue
		if b.has("requires_all") and not requires_all(b.requires_all):
			continue
		if any_flag(b.get("unless", [])):
			continue
		return String(b.get("next", ""))
	return String(n.get("next", ""))


## 任一旗標成立（空的回 false）
static func any_flag(req: Variant) -> bool:
	if req is String:
		req = [req]
	if not (req is Array):
		return false
	for f in req:
		if Story.has(String(f)):
			return true
	return false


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
	if echo_choices and String(c.get("text", "")) != "":
		echo = echo_node(c)
		_echo_next = String(c.get("next", ""))
		return result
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


## 劇本 npcs 表（七罪 v1）裡的人站在哪：[{"id", "art", "x", "h", "talk"}]。
## 沒有 npcs 表的夜晚（第一夜）照舊：每段有 x 的對話站一位，站在對話點右邊 Village.NPC_OFFSET，圖是 portrait
static func cast_spots(story: Dictionary) -> Array:
	var out := []
	var cast: Variant = story.get("npcs", {})
	if cast is Dictionary and not cast.is_empty():
		for id in cast:
			var c: Dictionary = cast[id]
			var art := String(c.get("art", id))
			out.append({"id": String(id), "art": art, "x": float(c.get("x", 0.0)),
				"h": float(c.get("h", Npc.HEIGHTS.get(art, 120.0))), "talk": String(c.get("talk", ""))})
		return out
	var talks: Dictionary = story.get("talks", {})
	for tid in talks:
		var t: Dictionary = talks[tid]
		if not t.has("x"):
			continue
		var key := String(t.get("portrait", ""))
		out.append({"id": String(tid), "art": key, "x": float(t.x) + Village.NPC_OFFSET,
			"h": float(Npc.HEIGHTS.get(key, 120.0)), "talk": String(tid)})
	return out


## 頭像暫代：npcs 表裡的人還沒有自己的頭像時，用 art 那張（{"hesao": "fox"}）
static func portrait_aliases(story: Dictionary) -> Dictionary:
	var out := {}
	var cast: Variant = story.get("npcs", {})
	if cast is Dictionary:
		for id in cast:
			if cast[id] is Dictionary and cast[id].has("art"):
				out[String(id)] = String(cast[id].art)
	var extra: Variant = story.get("portrait_aliases", {})
	if extra is Dictionary:
		for k in extra:
			out[String(k)] = String(extra[k])
	return out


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
