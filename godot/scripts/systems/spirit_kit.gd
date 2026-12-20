class_name SpiritKit
extends RefCounted
## 燈靈只用遊戲時鐘。切換保留每一隻的次數與冷卻，暖燈被打斷不扣次數。
## 只回傳效果，沒有輸入、畫圖或對場景的依賴。

var slots: Array
var selected := 0
var remaining := {}
var ready_at := {}
var channel_end := -1.0
var echo := {}
var pending_cast := false
var pending_cycle := false


func _init(definitions: Array = [], combo_echo: Dictionary = {}) -> void:
	slots = definitions
	echo = combo_echo
	refill()


func refill() -> void:
	channel_end = -1.0
	pending_cast = false
	pending_cycle = false
	for spec in slots:
		remaining[spec.id] = int(spec.charges)
		ready_at[spec.id] = 0.0


func current() -> Dictionary:
	return slots[selected]


func cycle() -> void:
	channel_end = -1.0
	selected = (selected + 1) % slots.size()


func press(now: float, can_channel: bool, full_health: bool) -> Dictionary:
	var spec := current()
	if channel_end >= 0 or now < ready_at[spec.id]:
		return {}
	if remaining[spec.id] == 0:
		return {"hint": "燈靈用完了　・　到燈臺休息"}
	if spec.effect == "heal":
		if full_health:
			return {"hint": "生命已滿"}
		if not can_channel:
			return {"hint": spec.hint}
		channel_end = now + spec.channel_ms
		return {}
	return _spend(now)


func advance(now: float, can_channel: bool) -> Dictionary:
	if channel_end < 0:
		return {}
	if not can_channel:
		channel_end = -1.0
		return {"hint": "回復中斷"}
	if now < channel_end:
		return {}
	channel_end = -1.0
	return _spend(now)


func _spend(now: float) -> Dictionary:
	var spec := current()
	remaining[spec.id] -= 1
	ready_at[spec.id] = now + spec.cooldown_ms
	return spec


## 連段的額外追擊獨立於手動施放，沒有次數也能觸發。
func finisher() -> Dictionary:
	if echo.is_empty():
		return {}
	for spec in slots:
		if spec.id == echo.spirit:
			return spec.merged({"power": echo.power}, true)
	return {}


static func _positive(v: Variant, integer: bool = false) -> bool:
	return (v is float or v is int) and is_finite(v) and v > 0 and (not integer or int(v) == v)


static func validate(definitions: Array, bonus: Dictionary) -> String:
	var effects := {}
	for spec in definitions:
		if not spec is Dictionary:
			return "Expected a spirit object"
		for key in ["id", "effect", "name", "icon", "hint"]:
			if not spec.get(key) is String or spec[key].is_empty():
				return "Missing spirit field " + key
		if effects.has(spec.id) or spec.effect not in ["seek", "heal"]:
			return "Duplicate spirit or unknown effect: " + spec.id
		effects[spec.id] = spec.effect
		if not ResourceLoader.exists(spec.icon, "Texture2D"):
			return "Unknown icon: " + spec.icon
		var fields := ["charges", "power", "cooldown_ms"]
		if spec.effect == "seek":
			if not spec.get("sheet") is String or not ResourceLoader.exists(spec.sheet, "Texture2D"):
				return "Missing animation sheet: " + spec.id
			fields.append_array(["speed", "range_px", "lifetime_ms", "rise_px", "rise_ms", "frames", "frame_ms", "scale"])
		else:
			fields.append("channel_ms")
		for key in fields:
			if not _positive(spec.get(key), key in ["charges", "power", "frames"]):
				return "Invalid " + spec.id + "." + key
		for key in spec:
			if key not in fields and key not in ["id", "effect", "name", "icon", "hint"] and not (key == "sheet" and spec.effect == "seek"):
				return "Unknown " + spec.id + "." + key
		if spec.effect == "seek":
			var sheet := load(spec.sheet) as Texture2D
			if spec.lifetime_ms <= spec.rise_ms or sheet == null or sheet.get_width() % int(spec.frames) != 0 or spec.scale > 1:
				return "Invalid lifetime, frame count or scale: " + spec.id
	if not bonus.is_empty() and (bonus.size() != 2 or effects.get(bonus.get("spirit")) != "seek" or not _positive(bonus.get("power"), true)):
		return "combo_echo requires a seek spirit and integer power"
	return ""
