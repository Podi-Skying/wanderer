class_name RoomView
extends RefCounted
## 房間制的畫面與規則（全城切片 room_world 和第三夜進城的主遊戲共用）：
##   換房（記錄、滑動／淡出淡入過渡）、房間制鏡頭（跟著主角、看下方、舉燈看上方）、每間房自己的背景層和暗度、
##   危險區（碰到回安全點）、機關（裂牆突進撞開、鐵柵和活門按互動、頭目門看旗標）。
## 呼叫的一方每格：enter_if_moved → update_camera → dark_color → update_backgrounds；危險區、機關照需要呼叫。

## 互動（鐵柵、活門）要站多近：主角身體中間到機關方塊的距離
const INTERACT_RANGE := 180.0
## 衝刺撞裂牆：身體往外 30 px 碰到就算
const DASH_REACH := 30.0
## 安全點：站在地上、身體往外 40 px 都碰不到危險區
const SAFE_MARGIN := 40.0
const BG_FADE_MS := 400.0
## 碰到危險區後多久內不再算一次
const HAZARD_COOLDOWN_MS := 300.0

var map: RoomMap
var room_id := ""
var prev_room := ""
var entered_at := -100000.0
var cam_center := Vector2.ZERO
var anchor_y := 600.0
var raise_since := -1.0
## 換房過渡：{kind: slide／fade, at, from, cut}
var trans := {}
var dark_from := Color.WHITE
var dark_to := Color.WHITE
## 每間房的背景層：{房間 id: [Parallax2D]}
var bg_layers := {}
var safe_pos := Vector2.ZERO
var hazard_at := -100000.0
## 鏡頭跑出房間範圍的格數（不在過渡中）；鏡頭往下看實際移了多少
var cam_out := 0
var look_px := 0.0


func _init(m: RoomMap) -> void:
	map = m


## 一開始在哪一間：記成已探索、暗度直接到位
func start(p: Vector2, facing: float) -> void:
	room_id = map.room_at(p + Vector2(0.0, -32.0))
	Explore.see(map.area, room_id)
	dark_to = RoomCamera.dark_color(float(map.get_room(room_id).get("darkness", 0.58)))
	dark_from = dark_to
	anchor_y = p.y
	cam_center = RoomCamera.target(p, facing, map.camera_bounds(room_id), room_mode(), anchor_y, 0.0)
	safe_pos = p


func room_mode() -> String:
	return String(map.get_room(room_id).get("camera", "follow"))


## 主角身體中間換到另一間：記下（Explore）、開始過渡。回傳 {} 或 {"id", "kind"（slide／fade／""）, "first"}
func enter_if_moved(p: Vector2, now: float, dark_now: Color) -> Dictionary:
	var id := map.room_at(p + Vector2(0.0, -32.0), room_id)
	if id == room_id or id == "":
		return {}
	var e := map.exit_between(room_id, id)
	var kind := String(e.get("transition", "slide"))
	if map.same_group(room_id, id):
		kind = ""
	if kind != "":
		trans = {"kind": kind, "at": now, "from": cam_center, "cut": false}
	prev_room = room_id
	room_id = id
	dark_from = dark_now
	dark_to = RoomCamera.dark_color(float(map.get_room(id).get("darkness", 0.58)))
	entered_at = now
	var first := Explore.see(map.area, id)
	return {"id": id, "kind": kind, "first": first}


## 鏡頭：focus 是要對準的點（平常是主角；頭目戰時可以給主角和頭目中間），夾在這一間（群組）的範圍裡
func update_camera(player: Player, now: float, delta: float, focus: Vector2) -> Vector2:
	var p := player.global_position
	if player.is_on_floor():
		anchor_y = p.y
	var still := player.is_on_floor() and absf(player.velocity.x) < 1.0
	if player.raised and raise_since < 0.0:
		raise_since = now
	elif not player.raised:
		raise_since = -1.0
	var look := 0.0
	if still:
		look = RoomCamera.look_offset(player.look_down_held_ms(now), 1)
		if look == 0.0 and raise_since >= 0.0:
			look = RoomCamera.look_offset(now - raise_since, -1)
	var bounds := map.camera_bounds(room_id)
	var want := RoomCamera.target(Vector2(focus.x, p.y), player.facing, bounds, room_mode(), anchor_y, look)
	var kind := String(trans.get("kind", ""))
	if kind == "slide":
		var t := now - float(trans.at)
		if t < RoomCamera.SLIDE_MS:
			cam_center = RoomCamera.slide(t, trans.from, want)
		else:
			trans = {}
			cam_center = want
	elif kind == "fade":
		var t2 := now - float(trans.at)
		if RoomCamera.fade_cut(t2) and not bool(trans.cut):
			trans.cut = true
			cam_center = want
		elif bool(trans.cut):
			cam_center = RoomCamera.smooth(cam_center, want, delta, bounds)
		if t2 >= RoomCamera.FADE_MS:
			trans = {}
	else:
		cam_center = RoomCamera.smooth(cam_center, want, delta, bounds)
	if trans.is_empty():
		var view := Rect2(cam_center - RoomCamera.VIEW / 2.0, RoomCamera.VIEW)
		if not bounds.grow(1.0).encloses(view):
			cam_out += 1
	if look != 0.0 and trans.is_empty():
		var base := RoomCamera.target(Vector2(focus.x, p.y), player.facing, bounds, room_mode(), anchor_y, 0.0)
		look_px = maxf(look_px, absf(cam_center.y - base.y))
	return cam_center


## 這一格世界的暗度（換房時兩間交叉，淡出淡入時整個變暗）
func dark_color(now: float) -> Color:
	var base := RoomCamera.dark_blend(now - entered_at, dark_from, dark_to)
	var k := 1.0
	if String(trans.get("kind", "")) == "fade":
		k = RoomCamera.fade_k(now - float(trans.at))
	return Color(base.r * k, base.g * k, base.b * k, 1.0)


## 每間房自己的背景層（資料的 bg：圖、捲動比例、前後、顏色、透明度）；只有目前的房間看得到，換房時交叉淡入
func build_backgrounds(host: Node) -> void:
	for r in map.rooms:
		var layers: Array = []
		for layer_def in r.bg:
			var path := "res://assets/environment/" + String(layer_def.art)
			if not ResourceLoader.exists(path):
				continue
			var layer := Parallax2D.new()
			var scroll: Vector2 = layer_def.scroll
			layer.scroll_scale = scroll
			layer.z_index = int(layer_def.z)
			var texture: Texture2D = load(path)
			var s := 720.0 / float(texture.get_height())
			var sprite := Sprite2D.new()
			sprite.texture = texture
			sprite.centered = false
			sprite.scale = Vector2(s, s)
			sprite.position.y = float(layer_def.offset_y)
			var tint: Color = layer_def.tint
			sprite.modulate = Color(tint.r, tint.g, tint.b, float(layer_def.alpha))
			layer.repeat_size = Vector2(texture.get_width() * s, 0.0)
			layer.repeat_times = 3
			layer.add_child(sprite)
			layer.visible = false
			host.add_child(layer)
			layers.append(layer)
		bg_layers[String(r.id)] = layers


func update_backgrounds(now: float) -> void:
	var u := clampf((now - entered_at) / BG_FADE_MS, 0.0, 1.0)
	for id in bg_layers:
		var a := 0.0
		if id == room_id:
			a = u
		elif id == prev_room:
			a = 1.0 - u
		for layer in bg_layers[id]:
			(layer as Parallax2D).visible = a > 0.0
			(layer as Parallax2D).modulate.a = a


static func body_rect(p: Vector2) -> Rect2:
	return Rect2(p.x - Player.BODY_SIZE.x / 2.0, p.y - Player.BODY_SIZE.y, Player.BODY_SIZE.x, Player.BODY_SIZE.y)


## 身體碰到（有效的）危險區：回傳那種危險區（呼叫的一方送回 safe_pos、扣血）；
## 站在地上、離危險區夠遠就記成安全點。沒碰到回傳 ""
func check_hazards(player: Player, now: float) -> String:
	var hazards := map.all_hazards()
	if hazards.is_empty():
		return ""
	var body := body_rect(player.global_position)
	if now - hazard_at > HAZARD_COOLDOWN_MS:
		for h in hazards:
			if RoomMap.hazard_active(String(h.kind), Journey.abilities) and body.intersects(h.rect):
				hazard_at = now
				return String(h.kind)
	if player.is_on_floor():
		var wide := body.grow(SAFE_MARGIN)
		for h in hazards:
			if RoomMap.hazard_active(String(h.kind), Journey.abilities) and wide.intersects(h.rect):
				return ""
		safe_pos = player.global_position
	return ""


## 機關：頭目門看旗標；裂牆要衝刺撞上（還要有要的能力）；鐵柵、活門要站在對的那一側、夠近，按互動。
## level 要有 is_open、open_mech（RoomLevel、CityNightLevel）。回傳這一格打開的機關
func update_mechs(level, player: Player, now: float, flags: Dictionary, interact: bool) -> Array:
	var opened: Array = []
	var body := body_rect(player.global_position)
	var center := body.get_center()
	for m in map.all_mechs():
		var id := String(m.id)
		if flags.has(String(m.flag)) or level.is_open(id):
			if not level.is_open(id):
				_open(level, m, flags, opened)
			continue
		if not RoomMap.requirement_met(String(m.requires), Journey.abilities, flags):
			continue
		var r: Rect2 = m.rect
		match String(m.kind):
			"boss_door":
				_open(level, m, flags, opened)
			"crack":
				if player.is_dashing(now) and body.grow(DASH_REACH).intersects(r):
					_open(level, m, flags, opened)
			"grate", "hatch":
				if interact and side_ok(String(m.side), center, r) and dist_to_rect(center, r) <= INTERACT_RANGE:
					_open(level, m, flags, opened)
	return opened


static func _open(level, m: Dictionary, flags: Dictionary, opened: Array) -> void:
	flags[String(m.flag)] = true
	level.open_mech(String(m.id))
	opened.append(m)


static func side_ok(side: String, c: Vector2, r: Rect2) -> bool:
	match side:
		"above":
			return c.y < r.position.y
		"below":
			return c.y > r.end.y
		"left":
			return c.x < r.position.x
		"right":
			return c.x > r.end.x
	return true


static func dist_to_rect(p: Vector2, r: Rect2) -> float:
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return p.distance_to(q)
