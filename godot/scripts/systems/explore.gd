class_name Explore
extends RefCounted
## 探索進度（存進存檔第 3 版）：每個區域去過哪些房間。進房就記下（地圖馬上畫上，不用買地圖、不用休息），
## 進房間不是事件（不寫 EventLog、不加人格和罪）。
## rooms_seen：{"n1": ["n1_r0", "n1_r1"], "graybox": [...]}，同一間只記一次、照第一次進去的順序。

static var rooms_seen := {}


static func reset() -> void:
	rooms_seen = {}


## 記下去過這間；第一次進去回傳 true
static func see(area: String, room_id: String) -> bool:
	if area == "" or room_id == "":
		return false
	var list: Array = rooms_seen.get(area, [])
	if list.has(room_id):
		return false
	list.append(room_id)
	rooms_seen[area] = list
	return true


static func has_seen(area: String, room_id: String) -> bool:
	return (rooms_seen.get(area, []) as Array).has(room_id)


static func seen(area: String) -> Array:
	return (rooms_seen.get(area, []) as Array).duplicate()


static func to_dict() -> Dictionary:
	return {"rooms_seen": rooms_seen.duplicate(true)}


## 讀檔：壞掉的欄位跳過（不是字串的 id、不是陣列的區域）
static func from_dict(d: Variant) -> void:
	reset()
	if not d is Dictionary:
		return
	var raw: Variant = d.get("rooms_seen", {})
	if not raw is Dictionary:
		return
	for area in raw:
		var list: Variant = raw[area]
		if not list is Array:
			continue
		for id in list:
			if id is String:
				see(String(area), id)


## 存檔第 2 版 → 第 3 版：舊存檔沒有探索記錄，照進度補上——前面幾夜的房間都走過；
## 這一夜走到存檔的燈臺（checkpoint_x，沒有就是開頭）為止的房間
static func infer(night_index: int, checkpoint_x: float) -> Dictionary:
	var saved := rooms_seen
	rooms_seen = {}
	for i in clampi(night_index, 0, Night.count()):
		var m := RoomMap.for_night(i)
		for r in m.rooms:
			see(m.area, String(r.id))
	if night_index >= 0 and night_index < Night.count():
		var cur := RoomMap.for_night(night_index)
		var sp: Vector2 = cur.start.get("pos", Vector2.ZERO)
		var reach := maxf(checkpoint_x, sp.x)
		for r in cur.rooms:
			if (r.rect as Rect2).position.x <= reach:
				see(cur.area, String(r.id))
	var out := to_dict()
	rooms_seen = saved
	return out
