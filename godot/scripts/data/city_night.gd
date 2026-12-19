class_name CityNight
extends RefCounted
## 第三夜進城（sprint4）：把一夜的人、怪、燈、頭目搬進城市房間（data/rooms/city.json 的 casts，tools/city_rooms.py 產生並檢查）。
## 主遊戲加 --city 時：
##   Night 的靜態資料換成城市座標（apply）：地形改由房間地圖蓋（CityNightLevel），敵人、飛蛾、燈臺、提示、頭目區都有 y；
##   劇情的 NPC、對話點、觸發換位置、加上「在哪一間」的條件（remap_story）。
## 只有在 casts 裡有資料的夜晚能進城；其他夜晚照舊是一條直線。

const MAP_PATH := "res://data/rooms/city.json"
## 同一層樓：主角腳底和東西的 y 差在這以內（和敵人仇恨、出手判定一樣）
const SAME_FLOOR := 150.0
## 地面的高度（城市第 0 列）；NPC 都站在這一層
const STREET_Y := 600.0

static var map: RoomMap = null
## 這一次是不是在城市裡（apply 成功後為 true；Night.load_night 不會改它，切夜時主遊戲自己重設）
static var active := false


static func load_map() -> RoomMap:
	if map == null:
		map = RoomMap.load_file(MAP_PATH)
	return map


static func cast_for(m: RoomMap, night_index: int) -> Dictionary:
	var c: Variant = m.casts.get(str(night_index), {})
	return c if c is Dictionary else {}


static func has_cast(night_index: int) -> bool:
	return not cast_for(load_map(), night_index).is_empty()


## 把 Night 的靜態資料換成城市座標；這一夜在城市資料裡沒有就回傳 false、什麼都不改。先 Night.load_night 再呼叫
static func apply(night_index: int) -> bool:
	active = false
	var m := load_map()
	var c := cast_for(m, night_index)
	if c.is_empty():
		return false
	Night.WIDTH = m.world_rect().end.x
	Night.GROUND_TOP = STREET_Y
	Night.HERO_START_X = float(c.start.x)
	var a: Dictionary = c.arena
	Night.ARENA_LEFT = float(a.left)
	Night.ARENA_RIGHT = float(a.right)
	Night.ARENA_GATE_X = float(a.gate_x)
	Night.BOSS_X = float(a.boss_x)
	Night.STONE_GATE_X = float(a.exit_x)
	Night.GROUND_SEGMENTS = street_segments(m)
	Night.LEDGES = []
	Night.VEILED_PLATFORMS = []
	Night.THORN_ROWS = []
	Night.QUICKSAND = []
	Night.BLOCKS = []
	Night.POOLS = []
	Night.HOOKS = []
	Night.LAMP_STANDS = lamp_stands(m, c)
	Night.TUTORIAL_HINTS = hints(c)
	Night.ENEMY_SPAWNS = enemies(c)
	Night.MOTH_SPAWNS = (c.moths as Array).map(func(p): return Vector2(float(p[0]), float(p[1])))
	active = true
	return true


## 地面那一層（y 600）的地形上緣，接起來的併成一段：給對話站位、重生找站得住的地方用
static func street_segments(m: RoomMap) -> Array:
	var spans: Array = []
	for s in m.all_solids():
		var r: Rect2 = s
		if absf(r.position.y - STREET_Y) < 0.5:
			spans.append([r.position.x, r.end.x])
	spans.sort_custom(func(p, q): return p[0] < q[0])
	var out: Array = []
	for sp in spans:
		if not out.is_empty() and float(sp[0]) <= float(out[-1].to) + 0.5:
			out[-1].to = maxf(float(out[-1].to), float(sp[1]))
		else:
			out.append({"from": float(sp[0]), "to": float(sp[1])})
	return out


## 城市地圖上的燈臺：名字和台詞照這一夜的燈（同一個 id），這一夜沒有的燈照 casts 的 lamps；兩邊都沒有的（下一區的燈）不算
static func lamp_stands(m: RoomMap, c: Dictionary) -> Array:
	var night_lamps := {}
	for stand in Night.def.get("lamps", []):
		night_lamps[String(stand.id)] = stand
	var extra: Dictionary = c.get("lamps", {})
	var out: Array = []
	for lamp in m.all_lamps():
		var id := String(lamp.id)
		var src: Dictionary = night_lamps.get(id, extra.get(id, {}))
		if src.is_empty():
			continue
		var p: Vector2 = lamp.pos
		out.append({"id": id, "x": p.x, "y": p.y, "room": String(lamp.room), "name": String(src.get("name", "")),
			"lines": src.get("lines", [])})
	return out


static func hints(c: Dictionary) -> Array:
	var src: Array = Night.def.get("hints", [])
	var out: Array = []
	for h in c.get("hints", []):
		var i := int(h.from)
		if i < 0 or i >= src.size():
			continue
		var d: Dictionary = (src[i] as Dictionary).duplicate(true)
		d.x = float(h.x)
		d.y = float(h.y)
		d.room = String(h.room)
		out.append(d)
	return out


static func enemies(c: Dictionary) -> Array:
	var src: Array = Night.def.get("enemies", [])
	var out: Array = []
	for e in c.get("enemies", []):
		var i := int(e.from)
		if i < 0 or i >= src.size():
			continue
		var d: Dictionary = (src[i] as Dictionary).duplicate(true)
		d.x = float(e.x)
		d.y = float(e.y)
		d.home_left = float(e.home[0])
		d.home_right = float(e.home[1])
		d.room = String(e.room)
		out.append(d)
	return out


## 劇情搬進城：NPC 換 x、對話點換 x 並加上房間、觸發加上房間（拿掉不再用的 x 條件）。回傳新的一份，不改原本的
static func remap_story(story: Dictionary, c: Dictionary) -> Dictionary:
	var s := story.duplicate(true)
	var npcs: Variant = s.get("npcs", {})
	if npcs is Dictionary:
		var moved: Dictionary = c.get("npcs", {})
		for nid in moved:
			if npcs.has(nid):
				npcs[nid]["x"] = float(moved[nid])
	var talks: Variant = s.get("talks", {})
	if talks is Dictionary:
		var tc: Dictionary = c.get("talks", {})
		for tid in tc:
			if talks.has(tid):
				for k in tc[tid]:
					talks[tid][k] = tc[tid][k]
	var trig: Variant = s.get("triggers", [])
	if trig is Array:
		var rc: Dictionary = c.get("triggers", {})
		for t in trig:
			var tid := String(t.get("id", ""))
			if not rc.has(tid):
				continue
			for k in rc[tid].get("drop", []):
				t.erase(k)
			t["room"] = String(rc[tid].room)
	return s


## 讀檔的燈臺位置換成城裡的：本來就是城裡的燈就照用；第三夜預設進城（Kai 12/18）以前存的直線版燈臺，
## 照燈的 id 換到城裡同一盞；都對不上回傳 NAN（從起點開始）。存檔格式不變，先 apply 再呼叫
static func checkpoint_x(saved_x: float) -> float:
	for stand in Night.LAMP_STANDS:
		if absf(float(stand.x) - saved_x) < 1.0:
			return float(stand.x)
	for lamp in Night.def.get("lamps", []):
		if absf(float(lamp.x) - saved_x) < 1.0:
			for stand in Night.LAMP_STANDS:
				if String(stand.id) == String(lamp.id):
					return float(stand.x)
	return NAN


## 東西有房間條件時：要在那一間才算（沒有房間條件的一律算）
static func in_room(d: Dictionary, room_id: String) -> bool:
	return not d.has("room") or String(d.room) == room_id


## 東西有 y 時：主角要在同一層樓
static func same_floor(d: Dictionary, p: Vector2) -> bool:
	return not d.has("y") or absf(p.y - float(d.y)) < SAME_FLOOR
