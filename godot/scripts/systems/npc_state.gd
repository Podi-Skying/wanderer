class_name NpcState
extends RefCounted
## NPC 的狀態（七罪 v1 第 4 節）：信任、害怕、受傷、離開、被打了幾下。跨夜保留、存檔。
## 劇本（data/story/night<N>.json）的 npcs 表定義誰是誰（role、能不能被攻擊、站哪裡、警告台詞）；
## 規則（警告次數、時間、距離）在 res://data/rules/npc_attack.json。
## 孩子、重傷者、照顧者、關鍵角色沒有受擊判定；v1 沒有 NPC 死亡（第三下受傷並離開這一夜）。

const RULES_PATH := "res://data/rules/npc_attack.json"

static var rules: Dictionary = load_rules()
## id → 狀態（第 4.4 節的欄位）
static var npcs: Dictionary = {}
## 執行時（不存檔）：id → {"last_hit_at", "last_warn_at", "fleeing_events"}
static var _runtime: Dictionary = {}


static func load_rules(path: String = RULES_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("讀不到 NPC 規則：" + path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func reset() -> void:
	npcs = {}
	_runtime = {}


static func fresh(role: String = "adult", attackable: bool = false) -> Dictionary:
	return {"role": role, "attackable": attackable, "alive": true, "condition": "well", "state": "calm",
		"warn_stage": 0, "trust": 0, "fear": 0, "quest": "", "promises": [], "witnessed": [], "left_night": -1}


## 第幾下會受傷離開（預設 2 次警告後的第 3 下）
static func harm_stage() -> int:
	return int(rules.get("warnings_before_harm", 2)) + 1


static func no_hurtbox_role(role: String) -> bool:
	return (rules.get("no_hurtbox_roles", ["child", "injured", "caretaker", "key"]) as Array).has(role)


## 劇本 npcs 表的檢查：孩子、傷者、照顧者、關鍵角色不能寫 attackable；role 要認得。回傳錯誤清單
static func validate_cast(cast: Variant) -> Array:
	var errors := []
	if not (cast is Dictionary):
		return errors
	var roles: Array = rules.get("roles", ["adult", "child", "injured", "caretaker", "key"])
	for id in cast:
		var c: Variant = cast[id]
		if not (c is Dictionary):
			errors.append("%s 不是表" % id)
			continue
		var role := String(c.get("role", ""))
		if not roles.has(role):
			errors.append("%s 的 role「%s」不認得" % [id, role])
		if bool(c.get("attackable", false)) and role != "adult":
			errors.append("%s 是 %s，不能寫 attackable" % [id, role])
	return errors


## 對話選項有沒有對不可攻擊的人寫 "action": "attack"（劇本檢查用）
static func attack_choice_errors(story: Dictionary) -> Array:
	var errors := []
	var cast: Dictionary = story.get("npcs", {}) if story.get("npcs", {}) is Dictionary else {}
	for tid in story.get("talks", {}):
		var nodes: Dictionary = story.talks[tid].get("nodes", {})
		for nid in nodes:
			for c in nodes[nid].get("choices", []):
				var ev: Variant = c.get("event", {})
				if ev is Dictionary and String(ev.get("action", "")) == "attack":
					var target := String(ev.get("target", ""))
					var role := String(cast.get(target, {}).get("role", ""))
					if role != "adult" or not bool(cast.get(target, {}).get("attackable", false)):
						errors.append("%s/%s 對 %s 寫了 attack" % [tid, nid, target])
	return errors


## 進入一夜：照劇本的 npcs 表建立（已存在的保留信任、害怕等，只更新 role 與 attackable）
static func define_cast(cast: Variant) -> void:
	if not (cast is Dictionary):
		return
	for id in cast:
		var c: Dictionary = cast[id]
		var role := String(c.get("role", "adult"))
		var attackable := bool(c.get("attackable", false)) and role == "adult"
		if not npcs.has(id):
			npcs[id] = fresh(role, attackable)
		else:
			npcs[id].role = role
			npcs[id].attackable = attackable
		# 成年人受傷到 badly_hurt 自動變成傷者（沒有受擊判定）
		if String(npcs[id].condition) == "badly_hurt":
			npcs[id].role = "injured"
			npcs[id].attackable = false


static func get_npc(id: String) -> Dictionary:
	return npcs.get(id, {})


## 這位 NPC 這一夜還在不在場（被打跑的這一夜不再出現）
static func present(id: String, night: int) -> bool:
	if not npcs.has(id):
		return true
	return int(npcs[id].left_night) != night and String(npcs[id].state) != "gone"


## 有沒有受擊判定：只有可攻擊的成年人，而且這一夜還沒逃走
static func has_hurtbox(id: String) -> bool:
	var n: Dictionary = npcs.get(id, {})
	if n.is_empty() or not bool(n.attackable) or no_hurtbox_role(String(n.role)):
		return false
	return String(n.state) != "fled"


## 打得到嗎：可攻擊的成年人；逃走中的人也打得到（記成「攻擊逃走中的人」，最多 fleeing_events_max 次）
static func can_take_hit(id: String) -> bool:
	var n: Dictionary = npcs.get(id, {})
	return not n.is_empty() and bool(n.attackable) and not no_hurtbox_role(String(n.role))


## 防誤打（第 4.3 節）：附近有敵人、競技場鎖住、對話中、重生後不久，所有 NPC 都打不到
static func hits_blocked(enemy_dist: float, arena_locked: bool, dialogue_open: bool, since_respawn_ms: float) -> bool:
	if arena_locked or dialogue_open:
		return true
	if enemy_dist < float(rules.get("enemy_block_px", 600)):
		return true
	return since_respawn_ms < float(rules.get("respawn_block_ms", 350))


## 一次命中算不算新的「一下」：同一位 1200 ms 內的命中算同一下；上一句警告出現未滿 800 ms 不算
static func counts_as_new(last_hit_at: float, last_warn_at: float, now: float) -> bool:
	if now - last_hit_at < float(rules.get("same_hit_ms", 1200)):
		return false
	return now - last_warn_at >= float(rules.get("warn_visible_ms", 800))


## 打到一位 NPC（已經確定有受擊判定、沒被擋）。回傳 {"counted": bool, "stage": 第幾下, "fleeing": 逃走中又被打}
static func register_hit(id: String, now: float) -> Dictionary:
	if not npcs.has(id):
		return {"counted": false}
	var rt: Dictionary = _runtime.get(id, {"last_hit_at": -100000.0, "last_warn_at": -100000.0, "fleeing_events": 0})
	_runtime[id] = rt
	var n: Dictionary = npcs[id]
	if not counts_as_new(float(rt.last_hit_at), float(rt.last_warn_at), now):
		return {"counted": false}
	rt.last_hit_at = now
	rt.last_warn_at = now
	if int(n.warn_stage) >= harm_stage():
		rt.fleeing_events = int(rt.fleeing_events) + 1
		if int(rt.fleeing_events) > int(rules.get("fleeing_events_max", 3)):
			return {"counted": false}
		return {"counted": true, "stage": int(n.warn_stage), "fleeing": true, "seq": int(rt.fleeing_events)}
	return {"counted": true, "stage": int(n.warn_stage) + 1, "fleeing": false}


## 打 NPC 的動作事件（key 照第 5.2 節的固定格式）。scene：n<夜>_<對話 id>_<npc>
static func hit_event(id: String, hit: Dictionary, night: int, scene: String, cast_entry: Dictionary) -> Dictionary:
	var stage := int(hit.stage)
	var n := night + 1
	var vulnerable := Story.has(String(cast_entry.get("surrendered_flag", "")))
	var ev := {"target": id, "action": "attack", "scene": scene, "affected": [id],
		"options": ["stop", "talk", "walk_away"],
		"context": {"warned": stage > 1, "warn_count": mini(stage - 1, harm_stage() - 1), "had_alternative": true,
			"target_vulnerable": vulnerable, "target_surrendered": vulnerable, "in_combat": false},
		"npc_hit": {"id": id, "stage": stage, "fleeing": bool(hit.get("fleeing", false))}}
	if bool(hit.get("fleeing", false)):
		ev["key"] = "n%d_atkflee_%s_%d" % [n, id, int(hit.seq)]
		ev["type"] = "npc_attack_fleeing"
		ev["severity"] = 1
		ev["sins"] = Sins.action_sins("npc_attack_fleeing")
		ev["tags"] = ["npc_attack", "fleeing"]
	elif stage >= harm_stage():
		ev["key"] = "n%d_atk_%s_s%d" % [n, id, stage]
		ev["type"] = "npc_harm"
		ev["severity"] = int(rules.get("harm_severity", 2))
		ev["sins"] = Sins.action_sins("npc_harm")
		ev["outcome"] = {"condition": "hurt", "state": "fled"}
		ev["tags"] = ["npc_harm"]
		var harm_flag := String(cast_entry.get("harm_flag", ""))
		if harm_flag != "":
			ev["set"] = {harm_flag: true}
	else:
		ev["key"] = "n%d_atk_%s_s%d" % [n, id, stage]
		ev["type"] = "npc_attack"
		ev["severity"] = 1
		ev["tags"] = ["npc_attack", "warning"]
	return ev


## 事件對 NPC 狀態的影響：劇本的 "npc": {id: {"trust": -1, "fear": 1}}，加上打 NPC 的階段變化
static func apply_event(ev: Dictionary, night: int) -> Dictionary:
	var out := {}
	var deltas: Variant = ev.get("npc", {})
	if deltas is Dictionary:
		for id in deltas:
			if deltas[id] is Dictionary:
				_ensure(String(id))
				_nudge(String(id), deltas[id])
				out[id] = deltas[id]
	var hit: Variant = ev.get("npc_hit", {})
	if hit is Dictionary and not hit.is_empty():
		var hid := String(hit.id)
		_ensure(hid)
		var n: Dictionary = npcs[hid]
		if bool(hit.get("fleeing", false)):
			out[hid] = {"fleeing_hit": true}
		elif int(hit.stage) >= harm_stage():
			n.warn_stage = int(hit.stage)
			n.condition = "hurt"
			n.state = "fled"
			n.fear = int(rules.get("fear_max", 3))
			n.left_night = night
			_nudge(hid, rules.get("harm_delta", {"trust": -2}))
			out[hid] = {"stage": int(hit.stage), "state": "fled"}
		else:
			n.warn_stage = int(hit.stage)
			n.state = "afraid" if int(hit.stage) >= harm_stage() - 1 else "wary"
			_nudge(hid, rules.get("warn_delta", {"trust": -1, "fear": 1}))
			out[hid] = {"stage": int(hit.stage)}
		var witnesses: Variant = ev.get("witnesses", [])
		if witnesses is Array:
			for w in witnesses:
				_ensure(String(w))
				var seen: Array = npcs[String(w)].witnessed
				if not seen.has(String(ev.get("key", ""))):
					seen.append(String(ev.get("key", "")))
	return out


static func _ensure(id: String) -> void:
	if not npcs.has(id):
		npcs[id] = fresh()


static func _nudge(id: String, d: Variant) -> void:
	if not (d is Dictionary):
		return
	var n: Dictionary = npcs[id]
	if d.has("trust"):
		n.trust = clampi(int(n.trust) + int(d.trust), int(rules.get("trust_min", -3)), int(rules.get("trust_max", 3)))
	if d.has("fear"):
		n.fear = clampi(int(n.fear) + int(d.fear), 0, int(rules.get("fear_max", 3)))
	if d.has("quest"):
		n.quest = String(d.quest)


## 換夜：被打的次數歸零、害怕 −1、逃走的人回到「警戒」（之後的夜照劇本出現）
static func end_night() -> void:
	for id in npcs:
		var n: Dictionary = npcs[id]
		n.warn_stage = 0
		n.fear = maxi(0, int(n.fear) - 1)
		if String(n.state) == "fled":
			n.state = "wary"
	_runtime = {}


static func to_dict() -> Dictionary:
	return npcs.duplicate(true)


static func from_dict(d: Variant) -> void:
	reset()
	if not (d is Dictionary):
		return
	var roles: Array = rules.get("roles", ["adult", "child", "injured", "caretaker", "key"])
	for id in d:
		var src: Variant = d[id]
		if not (id is String) or not (src is Dictionary):
			continue
		var role := String(src.get("role", "adult"))
		if not roles.has(role):
			role = "adult"
		var n := fresh(role, bool(src.get("attackable", false)) and role == "adult")
		n.alive = true
		for key in ["condition", "state", "quest"]:
			if src.get(key, null) is String:
				n[key] = src[key]
		n.warn_stage = clampi(int(src.get("warn_stage", 0)), 0, harm_stage())
		n.trust = clampi(int(src.get("trust", 0)), int(rules.get("trust_min", -3)), int(rules.get("trust_max", 3)))
		n.fear = clampi(int(src.get("fear", 0)), 0, int(rules.get("fear_max", 3)))
		n.left_night = int(src.get("left_night", -1))
		for key in ["promises", "witnessed"]:
			var arr: Variant = src.get(key, [])
			if arr is Array:
				for v in arr:
					if v is String:
						(n[key] as Array).append(v)
		npcs[id] = n
