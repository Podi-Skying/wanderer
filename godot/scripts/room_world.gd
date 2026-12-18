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
## 互動距離、衝刺撞牆、安全點的規則在 RoomView（第三夜進城的主遊戲也用）
## 每個路點最多走幾格，超過就送過去（記一次 skip；CI 要求 0）
const WP_TIMEOUT := 420
## 進新房間後幾格拍一張（等滑動做完、鏡頭追上）
const ROOM_SHOT_DELAY := 50

var map: RoomMap
## 換房、鏡頭、背景、暗度、危險區、機關（RoomView）
var view: RoomView
var level: RoomLevel
var player: Player
var camera: Camera2D
var dark: CanvasModulate
var lantern_light: PointLight2D
var map_layer: CanvasLayer
var map_screen: MapScreen
var room_id := ""
var now := 0.0
var data_errors: Array = []
## 這次跑的路線（全城切片）：{start, abilities, flags, steps, checks, map_hover}；灰盒是空的
var route_name := ""
var route_def := {}
## 旗標（機關打開、劇情事件）
var flags := {}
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
	view = RoomView.new(map)
	view.build_backgrounds(self)
	level = RoomLevel.new()
	level.setup(map)
	add_child(level)
	player = Player.new()
	var start_pos: Vector2 = map.start.get("pos", Vector2(160, 600))
	if not route_def.is_empty():
		start_pos = route_def.start.pos
	player.position = start_pos + Vector2(0.0, -2.0)
	player.x_min = world.position.x + 20.0
	player.x_max = world.end.x - 20.0
	player.health = Tuning.ACTION.max_health
	add_child(player)
	lantern_light = PointLight2D.new()
	lantern_light.texture = LightTexture.radial()
	lantern_light.color = Color(1.0, 0.85, 0.6)
	lantern_light.energy = LANTERN_ENERGY
	add_child(lantern_light)
	view.start(player.position, player.facing)
	room_id = view.room_id
	trace.entries[room_id] = 1
	_due(40, "room_" + room_id)
	dark = CanvasModulate.new()
	dark.color = view.dark_to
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
	camera.position = view.cam_center
	map_layer = CanvasLayer.new()
	map_layer.layer = 20
	map_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(map_layer)
	map_screen = MapScreen.new()
	map_layer.add_child(map_screen)
	map_screen.closed.connect(_on_map_closed)
	route = map.autoroute if route_def.is_empty() else route_def.steps
	_update_mechs()
	view.update_backgrounds(now)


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
	view.update_backgrounds(now)
	if player.wall_side != 0:
		trace.wall_frames += 1


func _update_light() -> void:
	var glow_at := player.lantern_glow_point()
	lantern_light.position = glow_at
	lantern_light.texture_scale = player.light_radius() / 128.0 * 1.25
	dark.color = view.dark_color(now)
	# 不過亮：世界顏色倍率不超過七夜的底色
	if dark.color.r > RoomCamera.DARK_BASE.r * 1.1 + 0.001:
		trace.bright += 1


## 主角身體中間換到另一間：RoomView 記下、開始過渡；這裡記 trace、排截圖
func _track_room() -> void:
	var e := view.enter_if_moved(player.global_position, now, dark.color)
	if e.is_empty():
		return
	var kind := String(e.kind)
	if kind != "":
		trace[kind + "s"] = int(trace.get(kind + "s", 0)) + 1
	room_id = view.room_id
	trace.entries[room_id] = int(trace.entries.get(room_id, 0)) + 1
	print("ROOM_ENTER %s %s f%d" % [room_id, kind if kind != "" else "same_group", frame])
	if shot_dir != "":
		if bool(e.first):
			shots_due[frame + ROOM_SHOT_DELAY] = "room_" + room_id
		if kind == "slide" and not shots_taken.has("room_slide"):
			shots_due[frame + 9] = "room_slide"
		elif kind == "fade" and not shots_taken.has("room_fade"):
			shots_due[frame + 10] = "room_fade"


func _update_camera(delta: float) -> void:
	camera.position = view.update_camera(player, now, delta, player.global_position)
	trace.cam_out = view.cam_out
	trace.look_px = view.look_px


## ---- 危險區、機關（全城切片，規則在 RoomView）----

## 身體碰到（有效的）危險區：回到最後站穩的安全點、扣血
func _check_hazards() -> void:
	var kind := view.check_hazards(player, now)
	if kind != "":
		_hazard_reset(kind)


func _hazard_reset(kind: String) -> void:
	hazard_frame_at = frame
	trace.hazard_resets += 1
	var safe_pos := view.safe_pos
	player.global_position = safe_pos + Vector2(0.0, -2.0)
	player.velocity = Vector2.ZERO
	player.hurt(RoomMap.HAZARD_DAMAGE, safe_pos.x, now, true, false)
	print("HAZARD_RESET %s → %s f%d hp %d" % [kind, safe_pos, frame, player.health])


func _update_mechs() -> void:
	for m in view.update_mechs(level, player, now, flags, Input.is_action_just_pressed("interact")):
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
