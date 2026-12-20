class_name RunProfile
extends RefCounted
## 試玩只取既有旅程的前幾夜，保留劇情、地圖、能力的夜序。
## 先在副本驗證所有欄位，成功後才換資料與存檔路徑。回標題時沿用，不重複套用。

static var active: Dictionary = {}

const SECTIONS := {
	"version": TYPE_FLOAT, "id": TYPE_STRING, "subtitle": TYPE_STRING, "ending": TYPE_STRING,
	"end_after": TYPE_STRING, "action": TYPE_DICTIONARY, "feel": TYPE_DICTIONARY,
	"encounters": TYPE_DICTIONARY, "hints": TYPE_DICTIONARY, "rest": TYPE_DICTIONARY,
	"spirits": TYPE_ARRAY, "combo_echo": TYPE_DICTIONARY
}


static func start(path: String) -> String:
	if path.is_empty() or not active.is_empty():
		return ""
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return "%s:%d %s" % [path, json.get_error_line(), json.get_error_message()]
	var result := prepare(json.data, Night.all)
	if result.has("error"):
		return path + " " + result.error
	active = json.data
	SaveGame.active_path = "user://profile_%s.json" % active.id
	Tuning.ACTION = result.action
	Tuning.FEEL = result.feel
	Night.all = result.nights
	Night.load_night(0)
	return ""


static func prepare(data: Variant, campaign: Array) -> Dictionary:
	if not data is Dictionary or data.get("version") != 1:
		return {"error": "Expected version 1"}
	for key in data:
		if not SECTIONS.has(key) or (key != "version" and typeof(data[key]) != SECTIONS[key]):
			return {"error": "Unknown field or wrong type: " + key}
	if not String(data.get("id", "")).is_valid_ascii_identifier():
		return {"error": "Invalid profile id"}
	for key in ["subtitle", "ending", "end_after"]:
		if data.get(key, "").strip_edges().is_empty():
			return {"error": "Missing " + key}
	var action := Tuning.DEFAULT_ACTION.duplicate(true)
	var feel := Tuning.DEFAULT_FEEL.duplicate(true)
	var err := _patch(action, data.get("action", {}))
	if not err.is_empty():
		return {"error": "action." + err}
	err = _patch(feel, data.get("feel", {}))
	if not err.is_empty():
		return {"error": "feel." + err}
	if feel.dash_invulnerable_ms > feel.dash_duration_ms or feel.combo_chain_window_ms > feel.combo_recovery_ms:
		return {"error": "Invulnerability or chain window exceeds its action"}
	if action.max_health < Sins.HARD_MIN_HEALTH or feel.starfire_cost > minf(action.max_energy, Sins.HARD_MAX_STARFIRE_COST):
		return {"error": "Health or starfire cost violates the campaign limits"}
	for key in data.get("rest", {}):
		if key not in ["respawn_enemies", "refill_energy"] or not data.rest[key] is bool:
			return {"error": "Invalid rest." + key}
	err = SpiritKit.validate(data.get("spirits", []), data.get("combo_echo", {}))
	if not err.is_empty():
		return {"error": err}

	var nights := []
	var changes: Dictionary = data.get("encounters", {})
	var hints: Dictionary = data.get("hints", {})
	var unused := changes.keys()
	var unused_hints := hints.keys()
	for original in campaign:
		var night: Dictionary = original.duplicate(true)
		var actors: Array = [night.boss.def]
		for spawn in night.enemies:
			actors.append(spawn.archetype)
		for actor in actors:
			var id: String = actor.id
			if changes.has(id):
				unused.erase(id)
				err = _patch(actor, changes[id])
				if not err.is_empty():
					return {"error": id + "." + err}
		var boss: Dictionary = night.boss.def
		var second := roundi(boss.max_health * boss.phase_two_at)
		var third := roundi(boss.max_health * boss.phase_three_at)
		if not (0 < third and third < second and second < boss.max_health):
			return {"error": "Overlapping phase thresholds for " + boss.id}
		if hints.has(night.id):
			unused_hints.erase(night.id)
			if not hints[night.id] is Array:
				return {"error": "Invalid hints for " + night.id}
			for hint in hints[night.id]:
				if not hint is Dictionary or not _number(hint.get("x")) or hint.x < 0 or hint.x > night.width or not hint.get("text") is String:
					return {"error": "Expected x and text for " + night.id}
				for key in hint:
					if key != "x" and (key not in ["text", "pad_text", "touch_text"] or not hint[key] is String):
						return {"error": "Invalid hint field " + key}
			night.hints = hints[night.id]
		nights.append(night)
		if night.id == data.end_after:
			break
	if nights.is_empty() or nights.back().id != data.end_after:
		return {"error": "Unknown end_after: " + data.end_after}
	if not unused.is_empty() or not unused_hints.is_empty():
		return {"error": "Unknown encounter or hint id: " + str(unused + unused_hints)}
	return {"action": action, "feel": feel, "nights": nights}


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


## 只容許覆寫現有的數值與開關；地形、攻擊模式等結構仍由 nights.json 管理。
static func _patch(base: Dictionary, patch: Variant) -> String:
	if not patch is Dictionary:
		return "Expected an object"
	for key in patch:
		var value: Variant = patch[key]
		var old: Variant = base.get(key)
		if key == "combo_damage":
			if not value is Array or value.is_empty():
				return "combo_damage requires at least one strike"
			var steps := []
			for amount in value:
				if not _number(amount) or amount <= 0 or int(amount) != amount:
					return "combo_damage requires positive integers"
				if not CatRig.load_rig().clips.has("attack%d" % (steps.size() + 1)):
					return "combo_damage has more steps than the rig"
				steps.append(int(amount))
			base[key] = steps
		elif old is bool and value is bool:
			base[key] = value
		elif _number(old) and _number(value):
			if (old is int and int(value) != value) or (old < 0 and value >= 0) or (old >= 0 and value < 0):
				return "Invalid value for " + key
			if value == 0 and key not in ["hit_energy", "hit_stop_ms", "finisher_hit_stop_ms", "dash_invulnerable_ms", "fall_damage", "starfire_cost", "attack_damage", "contact_damage"]:
				return key + " cannot be zero"
			if old is int:
				base[key] = int(value)
			else:
				base[key] = float(value)
		else:
			return "Unknown or unsupported override " + key
	return ""
