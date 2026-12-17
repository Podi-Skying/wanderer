class_name Story
extends RefCounted
## 故事旗標：記下每一夜發生過的重要事件（例如 night_01_truth_revealed）。
## 只有這裡能改旗標，存檔時整份存起來。旗標名稱一律英文小寫加底線。

static var flags := {}


static func set_flag(id: String, value: Variant = true) -> void:
	if id.is_empty():
		return
	flags[id] = value


static func flag(id: String, fallback: Variant = false) -> Variant:
	return flags.get(id, fallback)


static func has(id: String) -> bool:
	return flags.has(id) and flags[id] != false and flags[id] != null


static func reset() -> void:
	flags = {}


static func to_dict() -> Dictionary:
	return flags.duplicate(true)


static func from_dict(d: Variant) -> void:
	flags = {}
	if d is Dictionary:
		for k in d:
			if k is String and not k.is_empty():
				flags[k] = d[k]
