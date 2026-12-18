class_name RoomMap
extends RefCounted
## 房間資料（整座城一張大地圖的底層，Kai 12/18）：全城共用一張方格，房間佔幾格、出口、出口要的能力、背景分層、
## 房間裡的實心地形和單向平台，都從資料檔讀（data/rooms/*.json），不寫死在程式裡。
##
## 方格：一格 cell_w × cell_h 世界 px（預設 1080 × 600，比一個畫面 1067 × 600 略大，房間不會比畫面小）。
## 欄 c 的 x 是 origin_x + cell_w·c 起；列 r 的 y 是 origin_y + cell_h·r 起（origin_y 120：第 0 列剛好是現在的 y 120–720、地面 600）。
## 房間的 cell、size 可以是小數（頭目場 1.2 格寬）。
##
## 沒有房間檔的夜晚（現在的七夜，一維橫向）由 from_night 自動包成「一列房間」：頭目場前每格一間（最後一間吃掉餘數）、
## 頭目場一間，全部同一個鏡頭群組（camera_group），鏡頭邊界是整夜 0–寬 × 0–720，和以前一模一樣（相容層）。

const FORMAT := 1
const DIR := "res://data/rooms/"
const GRID_DEFAULT := {"cell_w": 1080.0, "cell_h": 600.0, "origin_x": 0.0, "origin_y": 120.0}
## 鏡頭看到的世界大小（視窗 1280×720 ÷ 鏡頭 1.2）
const VIEW := Vector2(1280.0 / 1.2, 720.0 / 1.2)
const SIDES := ["left", "right", "top", "bottom"]
## open：兩邊都能走；one_way_down：只能往下掉（回不去）；one_way：橫的單向（走過去回不來，例如往下跳進豎井）；door：要過門（換房用淡出淡入）
const EXIT_KINDS := ["open", "one_way_down", "one_way", "door"]
## 危險區（全城切片）：碰到就回到最後站穩的安全點、扣 HAZARD_DAMAGE；deep_sand 有沙行不算、water 有星潛不算
const HAZARD_KINDS := ["spikes", "deep_sand", "water", "pit"]
const HAZARD_IGNORED_BY := {"deep_sand": "sandWalk", "water": "starDive"}
const HAZARD_DAMAGE := 18
## 機關：crack 裂牆（有影偶突進時衝刺撞開）、grate 鐵柵、hatch 地板活門（站在指定那一側按互動打開）、boss_door 頭目門（旗標開）
const MECH_KINDS := ["crack", "grate", "hatch", "boss_door"]
const MECH_SIDES := ["", "above", "below", "left", "right"]
## 燈臺、開場位置和危險區左右至少隔這麼遠
const HAZARD_CLEAR := 80.0
const TRANSITIONS := ["slide", "fade"]
## follow：照主角跟（高房間上下跟）；lock：鏡頭固定在房間中心；legacy：舊的一維鏡頭（相容層）
const CAMERA_MODES := ["follow", "lock", "legacy"]
## 單向平台的厚度（和 night_level 的棧板一樣 18）
const LEDGE_H := 18.0
## 舊七夜的鏡頭上下界（相容層）
const LEGACY_TOP := 0.0
const LEGACY_BOTTOM := 720.0

## 存檔用的區域 id（n1…n7、graybox）
var area := ""
var title := ""
## 地形圖用哪一組（assets/environment/<set>/，沒有就用霧林）
var art_set := ""
var grid := {}
## 每間房：{id, name, cell, size, rect, camera_rect, camera, group, darkness, bg, exits, solids, ledges}
var rooms: Array = []
var by_id := {}
## 開場位置：{room, pos}
var start := {}
## 自動試玩路線（CI 用）
var autoroute: Array = []
## 多條自動試玩路線（全城切片：main、low）：{名字: {start, abilities, flags, steps, checks}}
var routes := {}
## 劇情事件給的旗標（可達性用）：[{flag, room}]，走得到那間房就算拿得到
var events: Array = []
## 某一夜進城時放進房間的人、怪、燈、頭目（{夜的 index 字串: 資料}；CityNight 讀）
var casts := {}
## 讀檔時發現的格式問題（validate 會一起回傳）
var load_errors: Array = []
var _bounds_cache := {}


static func area_id(night_index: int) -> String:
	return "n%d" % (night_index + 1)


## 這一夜的房間：有 data/rooms/n<夜>.json 就讀它，沒有就把一維關卡包成一列房間
static func for_night(night_index: int) -> RoomMap:
	var path := DIR + area_id(night_index) + ".json"
	if FileAccess.file_exists(path):
		var m := load_file(path)
		if not m.rooms.is_empty():
			return m
	if night_index < 0 or night_index >= Night.all.size():
		return RoomMap.new()
	return from_night(Night.all[night_index], night_index)


static func load_file(path: String) -> RoomMap:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		var bad := RoomMap.new()
		bad.load_errors.append("讀不到房間檔：" + path)
		return bad
	return from_dict(parsed)


static func from_dict(d: Dictionary) -> RoomMap:
	var m := RoomMap.new()
	m.area = String(d.get("area", ""))
	m.title = String(d.get("name", m.area))
	m.art_set = String(d.get("art_set", ""))
	if int(d.get("format", FORMAT)) != FORMAT:
		m.load_errors.append("format 應為 %d" % FORMAT)
	m.grid = GRID_DEFAULT.duplicate()
	var g: Variant = d.get("grid", {})
	if g is Dictionary:
		for k in GRID_DEFAULT:
			if g.has(k):
				m.grid[k] = float(g[k])
	var list: Variant = d.get("rooms", [])
	if list is Array:
		for r in list:
			if r is Dictionary:
				m._add_room(r)
			else:
				m.load_errors.append("房間不是物件")
	var s: Variant = d.get("start", {})
	if s is Dictionary:
		m.start = {"room": String(s.get("room", "")), "pos": Vector2(float(s.get("x", 0.0)), float(s.get("y", 0.0)))}
	var route: Variant = d.get("autoroute", [])
	if route is Array:
		m.autoroute = route
	var rs: Variant = d.get("routes", {})
	if rs is Dictionary:
		for key in rs:
			var rd: Variant = rs[key]
			if rd is Dictionary:
				var st: Dictionary = rd.get("start", {})
				m.routes[String(key)] = {
					"start": {"room": String(st.get("room", "")), "pos": Vector2(float(st.get("x", 0.0)), float(st.get("y", 0.0)))},
					"abilities": rd.get("abilities", []), "flags": rd.get("flags", []), "steps": rd.get("steps", []),
					"checks": rd.get("checks", {}), "map_hover": String(rd.get("map_hover", ""))}
	var ev: Variant = d.get("events", [])
	if ev is Array:
		for e in ev:
			if e is Dictionary:
				m.events.append({"flag": String(e.get("flag", "")), "room": String(e.get("room", ""))})
	var cs: Variant = d.get("casts", {})
	if cs is Dictionary:
		m.casts = cs
	return m


func cell_rect(cell: Vector2, size: Vector2) -> Rect2:
	var cw := float(grid.cell_w)
	var ch := float(grid.cell_h)
	return Rect2(float(grid.origin_x) + cell.x * cw, float(grid.origin_y) + cell.y * ch, size.x * cw, size.y * ch)


static func _vec(v: Variant, fallback: Vector2) -> Vector2:
	if v is Array and v.size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return fallback


static func _rect(v: Variant) -> Rect2:
	if v is Array and v.size() >= 4:
		return Rect2(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
	if v is Dictionary:
		return Rect2(float(v.get("x", 0.0)), float(v.get("y", 0.0)), float(v.get("w", 0.0)), float(v.get("h", 0.0)))
	return Rect2()


func _add_room(r: Dictionary) -> void:
	var id := String(r.get("id", ""))
	var cell := _vec(r.get("cell", null), Vector2.ZERO)
	var size := _vec(r.get("size", null), Vector2.ONE)
	var rect := cell_rect(cell, size)
	var entry := {
		"id": id, "name": String(r.get("name", id)), "cell": cell, "size": size, "rect": rect,
		"camera_rect": rect, "camera": String(r.get("camera", "follow")), "group": String(r.get("camera_group", "")),
		"darkness": float(r.get("darkness", 0.58)), "bg": [], "exits": [], "solids": [], "ledges": [],
		"hazards": [], "lamps": [], "mechs": [],
	}
	var hz: Variant = r.get("hazards", [])
	if hz is Array:
		for h in hz:
			if h is Dictionary:
				entry.hazards.append({"kind": String(h.get("kind", "")), "rect": _rect(h.get("rect", null)), "room": id})
	var lamps: Variant = r.get("lamps", [])
	if lamps is Array:
		for l in lamps:
			if l is Dictionary:
				entry.lamps.append({"id": String(l.get("id", "")), "pos": Vector2(float(l.get("x", 0.0)), float(l.get("y", 0.0))), "room": id})
	var mechs: Variant = r.get("mechanisms", [])
	if mechs is Array:
		for mm in mechs:
			if mm is Dictionary:
				entry.mechs.append({"id": String(mm.get("id", "")), "kind": String(mm.get("kind", "")), "rect": _rect(mm.get("rect", null)),
					"requires": String(mm.get("requires", "")), "flag": String(mm.get("flag", mm.get("id", ""))),
					"from": String(mm.get("from", id)), "side": String(mm.get("side", "")), "room": id})
	var bg: Variant = r.get("bg", [])
	if bg is Array:
		for layer in bg:
			if layer is Dictionary:
				entry.bg.append({"art": String(layer.get("art", "")), "scroll": _vec(layer.get("scroll", null), Vector2(0.15, 0.05)),
					"z": int(layer.get("z", -20)), "tint": _vec3(layer.get("tint", null)), "alpha": float(layer.get("alpha", 1.0)),
					"offset_y": float(layer.get("offset_y", 0.0))})
	var exits: Variant = r.get("exits", [])
	if exits is Array:
		for e in exits:
			if e is Dictionary:
				var span := _vec(e.get("span", null), Vector2.ZERO)
				entry.exits.append({"side": String(e.get("side", "")), "to": String(e.get("to", "")),
					"span": Vector2(minf(span.x, span.y), maxf(span.x, span.y)), "kind": String(e.get("kind", "open")),
					"requires": String(e.get("requires", "")), "transition": String(e.get("transition", "slide"))})
	var solids: Variant = r.get("solids", [])
	if solids is Array:
		for s in solids:
			entry.solids.append(_rect(s))
	var ledges: Variant = r.get("ledges", [])
	if ledges is Array:
		for l in ledges:
			var lr := _rect(l)
			if l is Array and l.size() == 3:
				lr = Rect2(float(l[0]), float(l[1]), float(l[2]), LEDGE_H)
			elif l is Dictionary and not l.has("h"):
				lr.size.y = LEDGE_H
			entry.ledges.append(lr)
	rooms.append(entry)
	by_id[id] = entry


static func _vec3(v: Variant) -> Color:
	if v is Array and v.size() >= 3:
		return Color(float(v[0]), float(v[1]), float(v[2]))
	return Color.WHITE


## 相容層：一維的夜晚包成一列房間（頭目場前每格一間、最後一間吃掉餘數；頭目場自己一間；寬度不夠一個畫面就併進前一間）
static func from_night(def: Dictionary, night_index: int) -> RoomMap:
	var m := RoomMap.new()
	m.area = area_id(night_index)
	m.title = "%s　%s" % [String(def.get("ordinal", "")), String(def.get("area", ""))]
	m.grid = GRID_DEFAULT.duplicate()
	var width := float(def.get("width", 6400.0))
	var arena := clampf(float(def.get("arena_left", width)), 0.0, width)
	if width - arena < VIEW.x:
		arena = width
	var cw := float(m.grid.cell_w)
	var field_n := maxi(1, int(floor(arena / cw)))
	var edges: Array = []
	for i in field_n:
		edges.append(i * cw)
	edges.append(arena)
	if arena < width:
		edges.append(width)
	var cam := Rect2(0.0, LEGACY_TOP, width, LEGACY_BOTTOM - LEGACY_TOP)
	var oy := float(m.grid.origin_y)
	var ch := float(m.grid.cell_h)
	for i in edges.size() - 1:
		var x0: float = edges[i]
		var x1: float = edges[i + 1]
		var is_arena := arena < width and i == edges.size() - 2
		var id := "%s_%s" % [m.area, "arena" if is_arena else "r%d" % i]
		var entry := {
			"id": id, "name": "頭目場" if is_arena else "第 %d 段" % (i + 1), "cell": Vector2(x0 / cw, 0.0),
			"size": Vector2((x1 - x0) / cw, 1.0), "rect": Rect2(x0, oy, x1 - x0, ch), "camera_rect": cam,
			"camera": "legacy", "group": m.area, "darkness": float(def.get("palette", {}).get("darkness", 0.58)),
			"bg": [], "exits": [], "solids": [], "ledges": [],
		}
		m.rooms.append(entry)
		m.by_id[id] = entry
	for i in m.rooms.size():
		var r: Dictionary = m.rooms[i]
		if i > 0:
			r.exits.append({"side": "left", "to": m.rooms[i - 1].id, "span": Vector2(oy, oy + ch), "kind": "open", "requires": "", "transition": "slide"})
		if i < m.rooms.size() - 1:
			r.exits.append({"side": "right", "to": m.rooms[i + 1].id, "span": Vector2(oy, oy + ch), "kind": "open", "requires": "", "transition": "slide"})
	m.start = {"room": m.rooms[0].id, "pos": Vector2(float(def.get("hero_start_x", 160.0)), float(def.get("ground_top", 600.0)))}
	return m


func get_room(id: String) -> Dictionary:
	return by_id.get(id, {})


func ids() -> Array:
	return rooms.map(func(r): return String(r.id))


## 房間的範圍含左、上邊，不含右、下邊（相鄰兩間共用的邊只算右邊那間）
static func contains(rect: Rect2, p: Vector2) -> bool:
	return p.x >= rect.position.x and p.x < rect.end.x and p.y >= rect.position.y and p.y < rect.end.y


## p 在哪一間房。還在目前這間就不換（不會在邊上來回跳）；在所有房間外面（掉進坑、在房間上方）就留在目前這間
func room_at(p: Vector2, current: String = "") -> String:
	if current != "" and by_id.has(current) and contains(by_id[current].rect, p):
		return current
	for r in rooms:
		if contains(r.rect, p):
			return String(r.id)
	return current


## 鏡頭邊界：有群組的房間是整個群組的聯集（相容層：整夜一個範圍，和以前一樣），沒有就是自己的範圍
func camera_bounds(id: String) -> Rect2:
	if _bounds_cache.has(id):
		return _bounds_cache[id]
	var r: Dictionary = by_id.get(id, {})
	if r.is_empty():
		return Rect2()
	var out: Rect2 = r.camera_rect
	if String(r.group) != "":
		for other in rooms:
			if String(other.group) == String(r.group):
				out = out.merge(other.camera_rect)
	_bounds_cache[id] = out
	return out


## 兩間是不是同一個鏡頭群組（換房不用過渡）
func same_group(a: String, b: String) -> bool:
	var ra: Dictionary = by_id.get(a, {})
	var rb: Dictionary = by_id.get(b, {})
	return not ra.is_empty() and not rb.is_empty() and String(ra.group) != "" and String(ra.group) == String(rb.group)


## 從 a 走到 b 用的出口（沒有就空的）
func exit_between(a: String, b: String) -> Dictionary:
	var r: Dictionary = by_id.get(a, {})
	for e in r.get("exits", []):
		if String(e.to) == b:
			return e
	return {}


## 出口要的條件有沒有滿足：""（沒有）、能力 id（Journey.ABILITIES）、"flag:<旗標>"；幾個條件用 + 連起來就要全部滿足
static func requirement_met(req: String, abilities: Array, flags: Dictionary = {}) -> bool:
	if req == "":
		return true
	if req.contains("+"):
		for part in req.split("+", false):
			if not requirement_met(part.strip_edges(), abilities, flags):
				return false
		return true
	if req.begins_with("flag:"):
		return flags.has(req.substr(5))
	return abilities.has(req)


## 拆開的條件（驗證用）
static func requirement_parts(req: String) -> Array:
	var out: Array = []
	for part in req.split("+", false):
		if part.strip_edges() != "":
			out.append(part.strip_edges())
	return out


## 全部的危險區、燈臺、機關（每個都帶 room）
func all_hazards() -> Array:
	var out: Array = []
	for r in rooms:
		out.append_array(r.get("hazards", []))
	return out


func all_lamps() -> Array:
	var out: Array = []
	for r in rooms:
		out.append_array(r.get("lamps", []))
	return out


func all_mechs() -> Array:
	var out: Array = []
	for r in rooms:
		out.append_array(r.get("mechs", []))
	return out


## 這個危險區對有這些能力的主角算不算數（深流沙有沙行、水有星潛就不算）
static func hazard_active(kind: String, abilities: Array) -> bool:
	return not (HAZARD_IGNORED_BY.has(kind) and abilities.has(HAZARD_IGNORED_BY[kind]))


## 從 from 出發、一路開機關和拿事件旗標，最後走得到哪些房間、拿得到哪些旗標：{rooms, flags}
func closure(from: String, abilities: Array, flags: Dictionary = {}) -> Dictionary:
	var have := flags.duplicate()
	var seen := {}
	var changed := true
	while changed:
		changed = false
		seen = reachable(from, abilities, have)
		for m in all_mechs():
			if not have.has(m.flag) and seen.has(String(m.from)) and requirement_met(String(m.requires), abilities, have):
				have[m.flag] = true
				changed = true
		for e in events:
			if not have.has(e.flag) and seen.has(String(e.room)):
				have[e.flag] = true
				changed = true
	return {"rooms": seen, "flags": have}


## 從 from 走得到的房間（照出口方向、能力、旗標）
func reachable(from: String, abilities: Array, flags: Dictionary = {}) -> Dictionary:
	var seen := {}
	if not by_id.has(from):
		return seen
	var todo: Array = [from]
	seen[from] = true
	while not todo.is_empty():
		var id: String = todo.pop_back()
		for e in by_id[id].exits:
			var to := String(e.to)
			if by_id.has(to) and not seen.has(to) and requirement_met(String(e.requires), abilities, flags):
				seen[to] = true
				todo.append(to)
	return seen


## 整份地圖在世界上的範圍
func world_rect() -> Rect2:
	if rooms.is_empty():
		return Rect2()
	var out: Rect2 = rooms[0].rect
	for r in rooms:
		out = out.merge(r.rect)
	return out


## 實心地形（全部房間）
func all_solids() -> Array:
	var out: Array = []
	for r in rooms:
		out.append_array(r.solids)
	return out


func all_ledges() -> Array:
	var out: Array = []
	for r in rooms:
		out.append_array(r.ledges)
	return out


func point_in_solid(p: Vector2) -> bool:
	for s in all_solids():
		if (s as Rect2).has_point(p):
			return true
	return false


## 出口這一側、出口範圍中間、往房間裡 inset px 的那一點（走路的出口取範圍底下 32 px：主角身體中間）
static func exit_probe(rect: Rect2, e: Dictionary, inset: float) -> Vector2:
	var span: Vector2 = e.span
	match String(e.side):
		"left":
			return Vector2(rect.position.x + inset, span.y - 32.0)
		"right":
			return Vector2(rect.end.x - inset, span.y - 32.0)
		"top":
			return Vector2((span.x + span.y) / 2.0, rect.position.y + inset)
		"bottom":
			return Vector2((span.x + span.y) / 2.0, rect.end.y - inset)
	return rect.get_center()


const OPPOSITE := {"left": "right", "right": "left", "top": "bottom", "bottom": "top"}


## 資料檢查：回傳問題清單（空的就是沒問題）。房間不重疊、不比畫面小、出口兩邊對得上、出口沒被地形擋住、
## 地形都在自己的房間裡、彼此不重疊、開場位置在房間裡
func validate() -> Array:
	var errs: Array = load_errors.duplicate()
	var seen_ids := {}
	for r in rooms:
		var id := String(r.id)
		if id == "":
			errs.append("有房間沒有 id")
		elif seen_ids.has(id):
			errs.append("房間 id 重複：" + id)
		seen_ids[id] = true
		var rect: Rect2 = r.rect
		if rect.size.x < VIEW.x - 0.5 or rect.size.y < VIEW.y - 0.5:
			errs.append("%s 比一個畫面小（%s）" % [id, rect.size])
		if not String(r.camera) in CAMERA_MODES:
			errs.append("%s 的 camera 不認得：%s" % [id, r.camera])
	for i in rooms.size():
		for j in range(i + 1, rooms.size()):
			var a: Rect2 = rooms[i].rect
			var b: Rect2 = rooms[j].rect
			var cut := a.intersection(b)
			if cut.size.x > 0.5 and cut.size.y > 0.5:
				errs.append("%s 和 %s 重疊" % [rooms[i].id, rooms[j].id])
	for r in rooms:
		errs.append_array(_check_exits(r))
		errs.append_array(_check_terrain(r))
	var all_s := all_solids()
	for i in all_s.size():
		for j in range(i + 1, all_s.size()):
			var cut2 := (all_s[i] as Rect2).intersection(all_s[j])
			if cut2.size.x > 0.5 and cut2.size.y > 0.5:
				errs.append("實心地形重疊：%s 和 %s" % [all_s[i], all_s[j]])
	for l in all_ledges():
		for s in all_s:
			var cut3 := (l as Rect2).intersection(s)
			if cut3.size.x > 0.5 and cut3.size.y > 0.5:
				errs.append("單向平台 %s 壓到地形 %s" % [l, s])
	errs.append_array(_check_hazards_mechs())
	var starts: Array = []
	if not start.is_empty():
		starts.append(start)
	for key in routes:
		starts.append(routes[key].start)
	for st in starts:
		var pos: Vector2 = st.pos
		if room_at(pos + Vector2(0.0, -32.0)) != String(st.room):
			errs.append("開場位置不在 %s 裡" % st.room)
		if point_in_solid(pos + Vector2(0.0, -32.0)):
			errs.append("開場位置在地形裡")
		if near_hazard(pos, HAZARD_CLEAR):
			errs.append("開場位置 %s 離危險區不到 %d px" % [pos, HAZARD_CLEAR])
	return errs


## 每個旗標是哪個機關或事件給的
func flag_sources() -> Dictionary:
	var out := {}
	for m in all_mechs():
		out[String(m.flag)] = "mech:" + String(m.id)
	for e in events:
		out[String(e.flag)] = "event"
	return out


## 站在 p（腳底）左右 clear px 內有沒有危險區（同一個高度帶：危險區頂端在腳底上下 140 px 內）
func near_hazard(p: Vector2, clear: float) -> bool:
	for h in all_hazards():
		var hr: Rect2 = h.rect
		if p.x > hr.position.x - clear and p.x < hr.end.x + clear and absf(hr.position.y - p.y) < 140.0:
			return true
	return false


func _check_hazards_mechs() -> Array:
	var errs: Array = []
	var ids := {}
	var solids := all_solids()
	for r in rooms:
		var rect: Rect2 = r.rect
		for h in r.get("hazards", []):
			var hr: Rect2 = h.rect
			if not String(h.kind) in HAZARD_KINDS:
				errs.append("%s 的危險區種類不認得：%s" % [r.id, h.kind])
			if hr.size.x <= 0.0 or hr.size.y <= 0.0 or not rect.grow(0.5).encloses(hr):
				errs.append("%s 的危險區 %s 超出房間或大小是 0" % [r.id, hr])
		for l in r.get("lamps", []):
			var lp: Vector2 = l.pos
			if not contains(rect, lp + Vector2(0.0, -32.0)):
				errs.append("%s 的燈臺 %s 不在房間裡" % [r.id, l.id])
			if near_hazard(lp, HAZARD_CLEAR):
				errs.append("%s 的燈臺 %s 離危險區不到 %d px" % [r.id, l.id, HAZARD_CLEAR])
		for m in r.get("mechs", []):
			var mr: Rect2 = m.rect
			var mid := String(m.id)
			if mid == "" or ids.has(mid):
				errs.append("%s 的機關 id 空的或重複：%s" % [r.id, mid])
			ids[mid] = true
			if not String(m.kind) in MECH_KINDS:
				errs.append("%s 的機關種類不認得：%s" % [r.id, m.kind])
			if not String(m.side) in MECH_SIDES:
				errs.append("%s 的機關 %s 站的那一側不認得：%s" % [r.id, mid, m.side])
			if not by_id.has(String(m.from)):
				errs.append("%s 的機關 %s 要從不存在的 %s 開" % [r.id, mid, m.from])
			if mr.size.x <= 0.0 or mr.size.y <= 0.0 or not rect.grow(0.5).encloses(mr):
				errs.append("%s 的機關 %s 超出房間或大小是 0" % [r.id, mid])
			for s in solids:
				var cut := mr.intersection(s)
				if cut.size.x > 0.5 and cut.size.y > 0.5:
					errs.append("機關 %s 壓到地形 %s" % [mid, s])
			for req in requirement_parts(String(m.requires)):
				if not req.begins_with("flag:") and not Journey.ABILITIES.has(req):
					errs.append("機關 %s 要的能力不認得：%s" % [mid, req])
	return errs


func _check_exits(r: Dictionary) -> Array:
	var errs: Array = []
	var rect: Rect2 = r.rect
	for e in r.exits:
		var side := String(e.side)
		var to := String(e.to)
		var span: Vector2 = e.span
		if not side in SIDES:
			errs.append("%s 的出口方向不認得：%s" % [r.id, side])
			continue
		if not String(e.kind) in EXIT_KINDS:
			errs.append("%s 的出口種類不認得：%s" % [r.id, e.kind])
		if not String(e.transition) in TRANSITIONS:
			errs.append("%s 的換房過渡不認得：%s" % [r.id, e.transition])
		for req in requirement_parts(String(e.requires)):
			if req.begins_with("flag:"):
				if not flag_sources().has(req.substr(5)):
					errs.append("%s 的出口要的旗標沒有機關或事件給：%s" % [r.id, req])
			elif not Journey.ABILITIES.has(req):
				errs.append("%s 的出口要的能力不認得：%s" % [r.id, req])
		if not by_id.has(to):
			errs.append("%s 的出口通到不存在的 %s" % [r.id, to])
			continue
		var other: Rect2 = by_id[to].rect
		var ok := false
		match side:
			"right":
				ok = absf(other.position.x - rect.end.x) < 0.5 and span.x >= maxf(rect.position.y, other.position.y) - 0.5 and span.y <= minf(rect.end.y, other.end.y) + 0.5
			"left":
				ok = absf(other.end.x - rect.position.x) < 0.5 and span.x >= maxf(rect.position.y, other.position.y) - 0.5 and span.y <= minf(rect.end.y, other.end.y) + 0.5
			"bottom":
				ok = absf(other.position.y - rect.end.y) < 0.5 and span.x >= maxf(rect.position.x, other.position.x) - 0.5 and span.y <= minf(rect.end.x, other.end.x) + 0.5
			"top":
				ok = absf(other.end.y - rect.position.y) < 0.5 and span.x >= maxf(rect.position.x, other.position.x) - 0.5 and span.y <= minf(rect.end.x, other.end.x) + 0.5
		if not ok or span.y - span.x < 64.0:
			errs.append("%s → %s 的出口（%s %s）和隔壁房間的邊對不上或太窄" % [r.id, to, side, span])
			continue
		# 雙向的出口：隔壁要有反方向、範圍重疊的出口
		if not String(e.kind) in ["one_way_down", "one_way"]:
			var back := false
			for e2 in by_id[to].exits:
				var s2: Vector2 = e2.span
				if String(e2.to) == String(r.id) and String(e2.side) == String(OPPOSITE[side]) and s2.x < span.y and s2.y > span.x:
					back = true
			if not back:
				errs.append("%s → %s 是雙向的，但 %s 沒有回來的出口" % [r.id, to, to])
		# 出口不能被地形擋住（兩邊各往裡 2 px）
		var p1 := exit_probe(rect, e, 2.0)
		var p2 := exit_probe(other, {"side": OPPOSITE[side], "span": span}, 2.0)
		if point_in_solid(p1) or point_in_solid(p2):
			errs.append("%s → %s 的出口被地形擋住" % [r.id, to])
	return errs


func _check_terrain(r: Dictionary) -> Array:
	var errs: Array = []
	var rect: Rect2 = r.rect
	for s in r.solids + r.ledges:
		var sr: Rect2 = s
		if sr.size.x <= 0.0 or sr.size.y <= 0.0:
			errs.append("%s 有大小是 0 的地形" % r.id)
		elif not rect.grow(0.5).encloses(sr):
			errs.append("%s 的地形 %s 超出房間" % [r.id, sr])
	return errs
