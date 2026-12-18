extends Node2D
## 房間灰盒（Kai 12/18 整座城一張大地圖的底層）：照 data/rooms/graybox.json 蓋出 5 間房（入口、大廳、豎井、屋頂、地窖），
## 用房間制攝影機、換房過渡、探索記錄、地圖畫面，給 CI 自動走一遍並截圖。
## 全城切片（sprint4）：--rooms=city 讀 data/rooms/city.json（城門區 17 間＋鏡市 2 間），--route=main|low 選自動試玩路線；
## 多了危險區（碰到回安全點、扣血）、機關（裂牆突進撞開、鐵柵和活門按互動、頭目門看旗標）、燈臺。
## 執行：godot --path godot res://rooms.tscn -- --smoke-frames=4200 [--rooms=city --route=main] [--shot-dir=<資料夾>]
## 玩家也可以直接開這個場景試走（方向鍵、跳躍、下＋跳穿平台、按住下看下方、Tab／M 地圖）。

const DATA := "res://data/rooms/graybox.json"
const CAMERA_ZOOM := 1.2
const LANTERN_ENERGY := 0.9
const SMOKE_FRAMES_ARG := "--smoke-frames="
const SHOT_DIR_ARG := "--shot-dir="
const ROOMS_ARG := "--rooms="
const ROUTE_ARG := "--route="
## 互動（鐵柵、活門）要站多近：主角身體中間到機關方塊的距離
const INTERACT_RANGE := 180.0
## 衝刺撞裂牆：身體往外 30 px 碰到就算
const DASH_REACH := 30.0
## 安全點：站在地上、身體往外 40 px 都碰不到危險區
const SAFE_MARGIN := 40.0
## 每個路點最多走幾格，超過就送過去（記一次 skip；CI 要求 0）
const WP_TIMEOUT := 420
## 進新房間後幾格拍一張（等滑動做完、鏡頭追上）
const ROOM_SHOT_DELAY := 50
const BG_FADE_MS := 400.0

var map: RoomMap
var level: RoomLevel
var player: Player
var camera: Camera2D
var dark: CanvasModulate
var lantern_light: PointLight2D
var map_layer: CanvasLayer
var map_screen: MapScreen
## 每間房的背景層：{房間 id: [Parallax2D]}
var bg_layers := {}
var room_id := ""
var prev_room := ""
var entered_at := -100000.0
var now := 0.0
var cam_center := Vector2.ZERO
var anchor_y := 600.0
var raise_since := -1.0
## 換房過渡：{kind: slide／fade, at, from, cut}
var trans := {}
var dark_from := Color.WHITE
var dark_to := Color.WHITE
var data_errors: Array = []
## 這次跑的路線（全城切片）：{start, abilities, flags, steps, checks, map_hover}；灰盒是空的
var route_name := ""
var route_def := {}
## 旗標（機關打開、劇情事件）
var flags := {}
var safe_pos := Vector2.ZERO
var hazard_at := -100000.0
var hazard_frame_at := -1000

# ---- 自動試玩 ----
var rooms_name := ""
var smoke_frames := -1
var smoke_total := 0
var shot_dir := ""
var frame := 0
var route: Array = []
var wp := {}
var wp_i := -1
var wp_start := 0
var wp_phase := 0
var wp_phase_frame := 0
var second_at := -1
var jump_held := false
var look_held := false
var route_done_at := -1
## 這一格是不是按了往下穿（印 DROP_TRY 診斷用）
var drop_press_frame := -1
var dash_hold_until := -1
## 自動試玩按鍵按住幾格
const HOLD_FRAMES := 3
var shots_due := {}
var shots_taken := {}
var trace := {"skips": 0, "slides": 0, "fades": 0, "drops": 0, "entries": {}, "cam_out": 0, "bright": 0,
	"map_opened": 0, "map_closed": 0, "wall_frames": 0, "look_px": 0.0, "retries": 0, "dash_frames": 0, "double_frames": 0,
	"hazard_resets": 0, "opened": []}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with(SMOKE_FRAMES_ARG):
			smoke_frames = int(arg.substr(SMOKE_FRAMES_ARG.length()))
			smoke_total = smoke_frames
		elif arg.begins_with(SHOT_DIR_ARG):
			shot_dir = arg.substr(SHOT_DIR_ARG.length())
		elif arg.begins_with(ROOMS_ARG):
			rooms_name = arg.substr(ROOMS_ARG.length())
		elif arg.begins_with(ROUTE_ARG):
			route_name = arg.substr(ROUTE_ARG.length())
	GameSettings.ensure_loaded()
	# 灰盒、全城切片都用第三夜（沉沙門）的調色和地形圖
	Night.load_night(2)
	map = RoomMap.load_file(DATA if rooms_name == "" else RoomMap.DIR + rooms_name + ".json")
	if not map.routes.is_empty():
		# 全城切片：只給路線開頭有的能力（第三夜開頭：霧行、沙行），其他的照路線拿
		if route_name == "" or not map.routes.has(route_name):
			route_name = String(map.routes.keys()[0])
		route_def = map.routes[route_name]
		Journey.start_at(0)
		for id in route_def.abilities:
			Journey.grant(String(id))
		for f in route_def.flags:
			flags[String(f)] = true
	else:
		# 灰盒：六個能力都給（二段跳、空中閃避在垂直空間裡試）
		Journey.start_at(Night.count() - 1)
		for id in Journey.ABILITIES:
			Journey.grant(id)
	data_errors = map.validate()
	if not data_errors.is_empty():
		print("ROOMS_DATA bad ", data_errors)
	var world := map.world_rect()
	_build_backgrounds()
	level = RoomLevel.new()
	level.setup(map)
	add_child(level)
	player = Player.new()
	var start_pos: Vector2 = map.start.get("pos", Vector2(160, 600))
	if not route_def.is_empty():
		start_pos = route_def.start.pos
	player.position = start_pos + Vector2(0.0, -2.0)
	safe_pos = start_pos
	player.x_min = world.position.x + 20.0
	player.x_max = world.end.x - 20.0
	player.health = Tuning.ACTION.max_health
	add_child(player)
	lantern_light = PointLight2D.new()
	lantern_light.texture = LightTexture.radial()
	lantern_light.color = Color(1.0, 0.85, 0.6)
	lantern_light.energy = LANTERN_ENERGY
	add_child(lantern_light)
	room_id = map.room_at(player.position + Vector2(0.0, -32.0))
	Explore.see(map.area, room_id)
	trace.entries[room_id] = 1
	_due(40, "room_" + room_id)
	dark = CanvasModulate.new()
	dark_to = RoomCamera.dark_color(float(map.get_room(room_id).get("darkness", 0.58)))
	dark_from = dark_to
	dark.color = dark_to
	add_child(dark)
	camera = Camera2D.new()
	camera.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
	# 邊界自己夾（RoomCamera），Camera2D 的界線放到很大，換房滑動時才不會被卡住
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	anchor_y = player.position.y
	cam_center = RoomCamera.target(player.position, player.facing, map.camera_bounds(room_id), _room_mode(), anchor_y, 0.0)
	camera.position = cam_center
	map_layer = CanvasLayer.new()
	map_layer.layer = 20
	map_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(map_layer)
	map_screen = MapScreen.new()
	map_layer.add_child(map_screen)
	map_screen.closed.connect(_on_map_closed)
	route = map.autoroute if route_def.is_empty() else route_def.steps
	_update_mechs()
	_update_backgrounds()


func _room_mode() -> String:
	return String(map.get_room(room_id).get("camera", "follow"))


## 每間房自己的背景層（資料的 bg：圖、捲動比例、前後、顏色、透明度）；只有目前的房間看得到，換房時交叉淡入
func _build_backgrounds() -> void:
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
			add_child(layer)
			layers.append(layer)
		bg_layers[String(r.id)] = layers


func _update_backgrounds() -> void:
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


func _physics_process(delta: float) -> void:
	now += delta * 1000.0
	if smoke_frames >= 0:
		smoke_frames -= 1
		frame = smoke_total - smoke_frames
		_autopilot()
		if smoke_frames <= 0 or (route_done_at >= 0 and frame > route_done_at + 80):
			_print_trace()
			get_tree().quit(0)
			return
	var drop_before := player.drop_until
	var try_now := drop_press_frame == frame and smoke_frames >= 0
	var try_state := ""
	if try_now:
		try_state = "floor %s one_way %s down %s jump %s" % [player.is_on_floor(), player.on_one_way,
			Input.is_action_pressed("look_down"), Input.is_action_just_pressed("jump")]
	player.physics_step(now, delta)
	if player.drop_until != drop_before:
		trace.drops += 1
	if player.is_dashing(now):
		trace.dash_frames += 1
	if player.jump_count >= 2:
		trace.double_frames += 1
	if try_now:
		print("DROP_TRY f%d %s → dropping %s vy %d" % [frame, try_state, player.drop_until > now, player.velocity.y])
	_check_hazards()
	_update_mechs()
	_track_room()
	_update_camera(delta)
	_update_light()
	_update_backgrounds()
	if player.wall_side != 0:
		trace.wall_frames += 1


func _update_light() -> void:
	var glow_at := player.lantern_glow_point()
	lantern_light.position = glow_at
	lantern_light.texture_scale = player.light_radius() / 128.0 * 1.25
	var base := RoomCamera.dark_blend(now - entered_at, dark_from, dark_to)
	var k := 1.0
	if String(trans.get("kind", "")) == "fade":
		k = RoomCamera.fade_k(now - float(trans.at))
	dark.color = Color(base.r * k, base.g * k, base.b * k, 1.0)
	# 不過亮：世界顏色倍率不超過七夜的底色
	if dark.color.r > RoomCamera.DARK_BASE.r * 1.1 + 0.001:
		trace.bright += 1


## 主角身體中間在哪一間：換了就記下（Explore）、開始過渡
func _track_room() -> void:
	var id := map.room_at(player.global_position + Vector2(0.0, -32.0), room_id)
	if id == room_id or id == "":
		return
	var e := map.exit_between(room_id, id)
	var kind := String(e.get("transition", "slide"))
	if map.same_group(room_id, id):
		kind = ""
	if kind != "":
		trans = {"kind": kind, "at": now, "from": cam_center, "cut": false}
		trace[kind + "s"] = int(trace.get(kind + "s", 0)) + 1
	prev_room = room_id
	room_id = id
	dark_from = dark.color
	dark_to = RoomCamera.dark_color(float(map.get_room(id).get("darkness", 0.58)))
	entered_at = now
	var first := Explore.see(map.area, id)
	trace.entries[id] = int(trace.entries.get(id, 0)) + 1
	print("ROOM_ENTER %s %s f%d" % [id, kind if kind != "" else "same_group", frame])
	if shot_dir != "":
		if first:
			shots_due[frame + ROOM_SHOT_DELAY] = "room_" + id
		if kind == "slide" and not shots_taken.has("room_slide"):
			shots_due[frame + 9] = "room_slide"
		elif kind == "fade" and not shots_taken.has("room_fade"):
			shots_due[frame + 10] = "room_fade"


func _update_camera(delta: float) -> void:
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
	var want := RoomCamera.target(p, player.facing, bounds, _room_mode(), anchor_y, look)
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
	camera.position = cam_center
	# 檢查：不在過渡中時，畫面一定在房間（群組）範圍裡
	if trans.is_empty():
		var view := Rect2(cam_center - RoomCamera.VIEW / 2.0, RoomCamera.VIEW)
		if not bounds.grow(1.0).encloses(view):
			trace.cam_out += 1
	if look != 0.0 and trans.is_empty():
		# 鏡頭實際移了多少（不是要求的量）：和不看下方時的位置比
		var base := RoomCamera.target(p, player.facing, bounds, _room_mode(), anchor_y, 0.0)
		trace.look_px = maxf(float(trace.look_px), absf(cam_center.y - base.y))


## ---- 危險區、機關（全城切片）----

func _body_rect() -> Rect2:
	var p := player.global_position
	return Rect2(p.x - Player.BODY_SIZE.x / 2.0, p.y - Player.BODY_SIZE.y, Player.BODY_SIZE.x, Player.BODY_SIZE.y)


## 身體碰到（有效的）危險區：回到最後站穩的安全點、扣血；站在地上、離危險區夠遠就記成安全點
func _check_hazards() -> void:
	var hazards := map.all_hazards()
	if hazards.is_empty():
		return
	var body := _body_rect()
	if now - hazard_at > 300.0:
		for h in hazards:
			if RoomMap.hazard_active(String(h.kind), Journey.abilities) and body.intersects(h.rect):
				_hazard_reset(String(h.kind))
				return
	if player.is_on_floor():
		var wide := body.grow(SAFE_MARGIN)
		for h in hazards:
			if RoomMap.hazard_active(String(h.kind), Journey.abilities) and wide.intersects(h.rect):
				return
		safe_pos = player.global_position


func _hazard_reset(kind: String) -> void:
	hazard_at = now
	hazard_frame_at = frame
	trace.hazard_resets += 1
	player.global_position = safe_pos + Vector2(0.0, -2.0)
	player.velocity = Vector2.ZERO
	player.hurt(RoomMap.HAZARD_DAMAGE, safe_pos.x, now, true, false)
	print("HAZARD_RESET %s → %s f%d hp %d" % [kind, safe_pos, frame, player.health])


## 機關：頭目門看旗標；裂牆要衝刺撞上（還要有要的能力）；鐵柵、活門要站在對的那一側、夠近，按互動
func _update_mechs() -> void:
	var body := _body_rect()
	var center := body.get_center()
	var interact := Input.is_action_just_pressed("interact")
	for m in map.all_mechs():
		if flags.has(String(m.flag)) or level.is_open(String(m.id)):
			if not level.is_open(String(m.id)):
				_open_mech(m)
			continue
		if not RoomMap.requirement_met(String(m.requires), Journey.abilities, flags):
			continue
		var r: Rect2 = m.rect
		match String(m.kind):
			"boss_door":
				_open_mech(m)
			"crack":
				if player.is_dashing(now) and body.grow(DASH_REACH).intersects(r):
					_open_mech(m)
			"grate", "hatch":
				if interact and _side_ok(String(m.side), center, r) and _dist_to_rect(center, r) <= INTERACT_RANGE:
					_open_mech(m)


static func _side_ok(side: String, c: Vector2, r: Rect2) -> bool:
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


static func _dist_to_rect(p: Vector2, r: Rect2) -> float:
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return p.distance_to(q)


func _open_mech(m: Dictionary) -> void:
	flags[String(m.flag)] = true
	level.open_mech(String(m.id))
	(trace.opened as Array).append(String(m.id))
	print("MECH_OPEN %s %s f%d" % [m.id, m.kind, frame])


## ---- 地圖 ----

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map") and not event.is_echo() and not map_screen.is_open():
		_open_map(true)
		get_viewport().set_input_as_handled()


## 打開地圖：一般遊玩時世界暫停；自動試玩不暫停（暫停後自動試玩停住就關不掉），只是不動
func _open_map(pause: bool, m: RoomMap = null, current: String = "", pos: Vector2 = Vector2.ZERO, seen_ids: Array = []) -> void:
	if m == null:
		map_screen.open_map(map, room_id, player.global_position)
	else:
		map_screen.open_map(m, current, pos, seen_ids)
	trace.map_opened += 1
	if pause:
		get_tree().paused = true


func _on_map_closed() -> void:
	trace.map_closed += 1
	get_tree().paused = false
	for action in ["jump", "attack", "dash", "map"]:
		Input.action_release(action)


## ---- 自動試玩（--smoke-frames）：照 autoroute 走一遍 ----

func _toward(x: float, target: float) -> float:
	var d := target - x
	if absf(d) <= 5.0:
		return 0.0
	return signf(d)


func _next_wp() -> void:
	wp_i += 1
	wp_start = frame
	wp_phase = 0
	second_at = -1
	jump_held = false
	look_held = false
	if wp_i >= route.size():
		wp = {}
		route_done_at = frame
		return
	wp = (route[wp_i] as Dictionary).duplicate()
	wp["_resets"] = int(trace.hazard_resets)
	# 長距離的走法給比較多時間：每 255 px 一秒，再多留四成給換房滑動
	var dx := absf(float(wp.get("x", player.global_position.x)) - player.global_position.x)
	wp["_timeout"] = WP_TIMEOUT + int(dx / 255.0 * 60.0 * 1.4)


func _autopilot() -> void:
	if frame <= dash_hold_until:
		Input.action_press("dash")
	else:
		Input.action_release("dash")
	if route_done_at >= 0:
		_release_moves()
		Input.action_release("jump")
		return
	if wp.is_empty():
		_next_wp()
		if wp.is_empty():
			return
	var act := String(wp.get("act", "walk"))
	if act == "map":
		_map_step()
		return
	if act == "flag":
		flags[String(wp.get("flag", ""))] = true
		_next_wp()
		return
	if act == "grant":
		Journey.grant(String(wp.get("ability", "")))
		_next_wp()
		return
	var p := player.global_position
	var tx := float(wp.get("x", p.x))
	var ty := float(wp.get("y", p.y))
	var fx := float(wp.get("from_x", NAN))
	var on_floor := player.is_on_floor()
	var axis := 0.0
	var interact_held := false
	match act:
		"walk", "fall":
			axis = _toward(p.x, tx)
		"hazard":
			axis = _toward(p.x, tx)
			if int(trace.hazard_resets) > int(wp.get("_resets", 0)):
				wp_phase = 1
				axis = 0.0
		"interact":
			if wp_phase == 0:
				axis = _toward(p.x, tx)
				if axis == 0.0 and on_floor:
					wp_phase = 1
					wp_phase_frame = frame
			elif frame - wp_phase_frame < HOLD_FRAMES:
				interact_held = true
			elif frame - wp_phase_frame > 30 and not _mech_open(String(wp.get("mech", ""))):
				wp_phase = 0
				trace.retries += 1
		"dash":
			if wp_phase == 0:
				axis = _toward(p.x, fx)
				if axis == 0.0 and on_floor:
					wp_phase = 1
					wp_phase_frame = frame
					dash_hold_until = frame + HOLD_FRAMES
					axis = _toward(p.x, tx)
			elif wp_phase == 1:
				axis = _toward(p.x, tx)
				if _mech_open(String(wp.get("mech", ""))):
					wp_phase = 2
				elif frame - wp_phase_frame > 40 and on_floor:
					# 沒撞開：走回起點再衝一次
					wp_phase = 0
					trace.retries += 1
			else:
				axis = _toward(p.x, tx)
		"look":
			look_held = true
			if frame - wp_start == 70 and shot_dir != "":
				shots_due[frame + 1] = "room_look_down"
		"drop":
			# 下和跳一起按住幾格（Input.action_press 的「剛按下」下一格才讀得到，只按一格的話下已經放開，變成普通的跳）
			if wp_phase == 0 and on_floor and player.on_one_way:
				look_held = true
				jump_held = true
				wp_phase = 1
				wp_phase_frame = frame
				drop_press_frame = frame + 1
			elif wp_phase == 1 and frame - wp_phase_frame >= HOLD_FRAMES:
				look_held = false
				jump_held = false
				wp_phase = 2
			elif wp_phase == 2 and on_floor and p.y < ty - 20.0:
				# 還在上面那層（沒穿下去）：再按一次
				wp_phase = 0
				trace.retries += 1
		"jump", "double", "jump_dash":
			if wp_phase == 0:
				if not is_nan(fx) and absf(p.x - fx) > 6.0:
					axis = _toward(p.x, fx)
				elif on_floor:
					jump_held = true
					wp_phase = 1
					wp_phase_frame = frame
			else:
				axis = _toward(p.x, tx)
				if wp_phase == 1 and on_floor and frame - wp_phase_frame > 20:
					# 這一下沒跳起來：重來
					jump_held = false
					wp_phase = 0
				elif wp_phase == 1 and not on_floor and player.velocity.y > -60.0:
					# 到頂了：放開；二段跳下一格再按，閃避這一格按
					jump_held = false
					wp_phase = 2
					if act == "double":
						second_at = frame + 1
					elif act == "jump_dash":
						dash_hold_until = frame + HOLD_FRAMES
				elif wp_phase == 2 and act == "double" and frame == second_at:
					jump_held = true
					wp_phase = 3
				elif wp_phase == 3 and not on_floor and player.velocity.y > -60.0:
					jump_held = false
					wp_phase = 4
				if wp_phase >= 2 and on_floor and p.y > ty + 20.0 and frame - wp_phase_frame > 30:
					# 掉回下面那層：走回起跳點再跳一次
					wp_phase = 0
					jump_held = false
					trace.retries += 1
	_release_moves()
	if axis > 0.0:
		Input.action_press("move_right")
	elif axis < 0.0:
		Input.action_press("move_left")
	if jump_held:
		Input.action_press("jump")
	else:
		Input.action_release("jump")
	if look_held:
		Input.action_press("look_down")
	else:
		Input.action_release("look_down")
	if interact_held:
		Input.action_press("interact")
	else:
		Input.action_release("interact")
	if _arrived(act, p, tx, ty, on_floor):
		_next_wp()
	elif frame - wp_start > int(wp.get("_timeout", WP_TIMEOUT)):
		print("ROUTE_SKIP %d %s %s → (%d, %d)" % [wp_i, act, p, tx, ty])
		trace.skips += 1
		player.global_position = Vector2(tx, ty - 2.0)
		player.velocity = Vector2.ZERO
		_next_wp()


func _release_moves() -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")


func _mech_open(id: String) -> bool:
	return id != "" and level.is_open(id)


func _arrived(act: String, p: Vector2, tx: float, ty: float, on_floor: bool) -> bool:
	match act:
		"look":
			return frame - wp_start > 80
		"hazard":
			return wp_phase == 1 and on_floor and frame - hazard_frame_at > 20
		"interact":
			return _mech_open(String(wp.get("mech", ""))) and on_floor
		"dash":
			return wp_phase == 2 and on_floor and absf(p.x - tx) < 14.0 and absf(p.y - ty) < 8.0
		"walk":
			return on_floor and absf(p.x - tx) < 10.0 and absf(p.y - ty) < 8.0
		"drop":
			return wp_phase == 2 and on_floor and absf(p.y - ty) < 8.0
		_:
			return wp_phase != 0 and on_floor and absf(p.y - ty) < 8.0 and absf(p.x - tx) < 14.0 or \
				(act == "fall" and on_floor and absf(p.y - ty) < 8.0 and absf(p.x - tx) < 14.0)


## 最後一站：打開地圖拍一張、滑鼠停在豎井上拍一張、換成第一夜（一列房間）的地圖拍一張，關掉
func _map_step() -> void:
	_release_moves()
	Input.action_release("jump")
	Input.action_release("look_down")
	var t := frame - wp_start
	if t == 1:
		_open_map(false)
		_due(frame + 12, "map_" + map.area)
	elif t == 20:
		map_screen.hover = "gb_shaft" if route_def.is_empty() else String(route_def.get("map_hover", ""))
		map_screen.queue_redraw()
		_due(frame + 6, "map_hover")
	elif t == 34 and not route_def.is_empty():
		map_screen.close()
		_next_wp()
	elif t == 34:
		var n1 := RoomMap.for_night(0)
		var ids := n1.ids()
		_open_map(false, n1, String(ids[1]), Vector2(1500.0, 600.0), ids.slice(0, 3))
		_due(frame + 8, "map_night1")
	elif t == 50:
		map_screen.close()
		_next_wp()


func _due(at: int, shot_name: String) -> void:
	if shot_dir != "":
		shots_due[at] = shot_name


func _process(_delta: float) -> void:
	if shot_dir == "" or not shots_due.has(frame):
		return
	var shot_name: String = shots_due[frame]
	if shots_taken.has(shot_name):
		return
	shots_taken[shot_name] = true
	var image := get_viewport().get_texture().get_image()
	if image != null:
		image.save_png("%s/fx_%s.png" % [shot_dir, shot_name])
		image.save_png("%s/f_%04d.png" % [shot_dir, frame])


## 全城切片：照路線的 checks 判斷（all_rooms、rooms、min_slides、min_fades、min_drops、hazard_resets、revisit、flags、map）
func route_ok(seen: Array) -> Array:
	var bad: Array = []
	var c: Dictionary = route_def.get("checks", {})
	if not data_errors.is_empty():
		bad.append("data")
	if int(trace.skips) != 0:
		bad.append("skips")
	if route_done_at < 0:
		bad.append("not_done")
	if int(trace.cam_out) != 0:
		bad.append("cam_out")
	if int(trace.bright) != 0:
		bad.append("bright")
	if bool(c.get("all_rooms", false)) and seen.size() != map.rooms.size():
		bad.append("rooms %d/%d" % [seen.size(), map.rooms.size()])
	for id in c.get("rooms", []):
		if not seen.has(String(id)):
			bad.append("room " + String(id))
	for key in ["slides", "fades", "drops"]:
		if int(trace[key]) < int(c.get("min_" + key, 0)):
			bad.append("%s %d < %d" % [key, int(trace[key]), int(c.get("min_" + key, 0))])
	if c.has("hazard_resets") and int(trace.hazard_resets) != int(c.hazard_resets):
		bad.append("hazard_resets %d" % int(trace.hazard_resets))
	for id in c.get("revisit", []):
		if int(trace.entries.get(String(id), 0)) < 2:
			bad.append("revisit " + String(id))
	for f in c.get("flags", []):
		if not flags.has(String(f)):
			bad.append("flag " + String(f))
	if bool(c.get("map", false)) and (int(trace.map_opened) < 1 or int(trace.map_closed) < 1):
		bad.append("map")
	return bad


func _print_trace() -> void:
	var seen := Explore.seen(map.area)
	if not route_def.is_empty():
		var bad := route_ok(seen)
		print("ROUTE_TRACE %s %s/%s rooms %d/%d skips %d slides %d fades %d drops %d retries %d hazards %d opened %s cam_out %d bright %d hp %d done %s %s" % [
			"ok" if bad.is_empty() else "bad", map.area, route_name, seen.size(), map.rooms.size(), int(trace.skips), int(trace.slides),
			int(trace.fades), int(trace.drops), int(trace.retries), int(trace.hazard_resets), trace.opened, int(trace.cam_out),
			int(trace.bright), player.health, route_done_at >= 0, bad])
		print("ROUTE_SEEN ", seen, " entries ", trace.entries, " player ", player.global_position, " flags ", flags.keys())
		return
	var revisit := int(trace.entries.get("gb_shaft", 0)) >= 2 and int(trace.entries.get("gb_hall", 0)) >= 2
	var ok: bool = data_errors.is_empty() and seen.size() == map.rooms.size() and int(trace.skips) == 0 \
		and route_done_at >= 0 and revisit and int(trace.drops) >= 4 and int(trace.fades) >= 1 and int(trace.slides) >= 4 \
		and int(trace.cam_out) == 0 and int(trace.bright) == 0 and int(trace.map_opened) >= 1 and int(trace.map_closed) >= 1 \
		and float(trace.look_px) >= RoomCamera.LOOK_DOWN_PX * 0.8 and int(trace.dash_frames) > 0 and int(trace.double_frames) > 0
	print("ROUTE_TRACE %s rooms %d/%d skips %d slides %d fades %d drops %d retries %d revisit %s cam_out %d bright %d map %d/%d look %d walls %d dash %d double %d done %s" % [
		"ok" if ok else "bad", seen.size(), map.rooms.size(), int(trace.skips), int(trace.slides), int(trace.fades),
		int(trace.drops), int(trace.retries), revisit, int(trace.cam_out), int(trace.bright), int(trace.map_opened), int(trace.map_closed),
		int(trace.look_px), int(trace.wall_frames), int(trace.dash_frames), int(trace.double_frames), route_done_at >= 0])
	print("ROUTE_SEEN ", seen, " entries ", trace.entries, " player ", player.global_position)
