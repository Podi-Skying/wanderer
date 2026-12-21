class_name ArrowStory
extends RefCounted
## Arrow v3 劇本（https://mhgolkar.github.io/Arrow/v3/ 存的 JSON）的最小播放器（Kai 12/20：故事一律用 Arrow 寫）。
## 目前支援 entry、content、condition（數字比較）三種節點：從場景入口照連線往下走，
## 把經過的 content（標題＋內文）依序回傳。其他節點遇到就停，之後要用再補。

const NUM_OPS := {
	"eq": "==", "nq": "!=", "gt": ">", "gte": ">=", "ls": "<", "lse": "<=",
}


static func load_project(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## 播放：vars 用變數名稱給值（例如 {"bellhearts": 3}），沒給的用劇本裡的初始值。
## 回傳 [{"name", "title", "content"}...]
static func play(project: Dictionary, vars: Dictionary = {}, max_steps: int = 64) -> Array:
	var res: Dictionary = project.get("resources", {})
	var nodes: Dictionary = res.get("nodes", {})
	var variables: Dictionary = res.get("variables", {})
	var links := _links(res.get("scenes", {}))
	var out: Array = []
	var at := str(int(project.get("entry", -1)))
	var steps := 0
	while nodes.has(at) and steps < max_steps:
		steps += 1
		var node: Dictionary = nodes[at]
		var data: Dictionary = node.get("data", {}) if node.get("data", {}) is Dictionary else {}
		var slot := 0
		match String(node.get("type", "")):
			"entry":
				slot = 0
			"content":
				out.append({"name": String(node.get("name", at)), "title": String(data.get("title", "")),
					"content": String(data.get("content", ""))})
				slot = 0
			"condition":
				slot = 1 if _condition(data, variables, vars) else 0
			_:
				break
		var key := "%s:%d" % [at, slot]
		if not links.has(key):
			break
		at = links[key]
	return out


## 連線表：「節點:出口」→ 下一個節點（Arrow 的 io 是 [從, 出口, 到, 入口]）
static func _links(scenes: Dictionary) -> Dictionary:
	var out := {}
	for sid in scenes:
		var scene: Variant = scenes[sid]
		if not (scene is Dictionary):
			continue
		var map: Dictionary = scene.get("map", {})
		for nid in map:
			for io in map[nid].get("io", []):
				if io is Array and io.size() >= 3:
					out["%s:%d" % [str(int(io[0])), int(io[1])]] = str(int(io[2]))
	return out


static func _condition(data: Dictionary, variables: Dictionary, vars: Dictionary) -> bool:
	var vid := str(int(data.get("variable", -1)))
	if not variables.has(vid):
		return false
	var v: Dictionary = variables[vid]
	if String(v.get("type", "")) != "num":
		return false
	var lhs := float(vars.get(String(v.get("name", "")), v.get("init", 0)))
	var cmp: Variant = data.get("with", [])
	if not (cmp is Array) or cmp.size() < 2:
		return false
	var rhs := 0.0
	if int(cmp[0]) == 0:
		rhs = float(cmp[1])
	else:
		var other := str(int(cmp[1]))
		if other == vid:
			rhs = float(v.get("init", 0))
		elif variables.has(other):
			rhs = float(vars.get(String(variables[other].get("name", "")), variables[other].get("init", 0)))
	match String(data.get("operator", "")):
		"eq": return lhs == rhs
		"nq": return lhs != rhs
		"gt": return lhs > rhs
		"gte": return lhs >= rhs
		"ls": return lhs < rhs
		"lse": return lhs <= rhs
	return false
