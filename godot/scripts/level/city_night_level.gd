class_name CityNightLevel
extends NightLevel
## 第三夜進城（sprint4）：地形、機關、危險區、燈臺都由 RoomLevel 依城市地圖蓋（和全城切片同一套圖）；
## 這裡只接上 NightLevel 給主遊戲用的介面：點燈、燈頭位置、競技場的石牆（石柱圖）、燈臺呼吸光。
## 直線版的地面、平台、荊棘、石門都不蓋（城市裡的出口是 G13 右邊的頭目門）。

var room: RoomLevel


func setup_city(m: RoomMap) -> void:
	room = RoomLevel.new()
	room.setup(m)
	room.night_lamps = true


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(room)
	breath_layer = FxArt.add_layer(self, _draw_lamp_breath, true)
	# 競技場的牆：和直線版一樣在 ARENA_LEFT 左邊 30，高 420（G13 的地面也在 600）
	arena_wall = _add_body(Rect2(Night.ARENA_LEFT - 30.0, G - 420.0, 40.0, 420.0), 1, false)
	_set_wall(false)
	for stand in Night.LAMP_STANDS:
		lamp_lights[String(stand.id)] = room.lamp_lights.get(String(stand.id), null)


func light_lamp(id: String) -> void:
	lit_lamps[id] = true
	room.light_lamp(id)
	queue_redraw()


func is_open(id: String) -> bool:
	return room.is_open(id)


func open_mech(id: String) -> void:
	room.open_mech(id)


## 點亮的燈臺燈頭位置（提燈曝光補償用）：城市的燈臺有自己的 y
func lit_lamp_points() -> Array:
	var out: Array = []
	for stand in Night.LAMP_STANDS:
		if lit_lamps.has(stand.id):
			out.append(room.lamp_glow(String(stand.id)))
	return out


## 用燈臺的 x 找燈頭（重生聚光、檢查點用）；找不到就在這個 x 的地面上方
func lamp_glow_point(x: float) -> Vector2:
	for stand in Night.LAMP_STANDS:
		if absf(float(stand.x) - x) < 1.0:
			var p := room.lamp_glow(String(stand.id))
			if not is_nan(p.x):
				return p
	return Vector2(x, G - 110.0)


func tick_time(now: float) -> void:
	thorns_now = now
	queue_redraw()
	breath_layer.queue_redraw()


func tick(now: float, veiled_solid_alpha: float) -> void:
	thorns_now = now
	veiled_alpha = veiled_solid_alpha
	breath_layer.queue_redraw()
	if arena_wall.get_collision_layer_value(1):
		queue_redraw()


## 只畫競技場的石柱（鎖住時）；其他都在 RoomLevel
func _draw() -> void:
	if arena_wall.get_collision_layer_value(1):
		FxArt.draw_at(self, "arena_pillar", "base_center", Vector2(NightLevel.pillar_x(), G + 4.0), PILLAR_SCALE, GATE_TINT)


## 還沒點的燈臺：燈頭的呼吸光、腳下的小光圈（燈臺有自己的 y）
func _draw_lamp_breath(layer: CanvasItem) -> void:
	for stand in Night.LAMP_STANDS:
		if lit_lamps.has(stand.id):
			continue
		var a := NightLevel.lamp_breath_alpha(thorns_now)
		var glow := Color(1.0, 0.78, 0.45, a)
		var head := room.lamp_glow(String(stand.id))
		if is_nan(head.x):
			continue
		FxArt.draw_at(layer, "star_spark", "hot_spot", head, 0.12, glow, false, -PI / 2.0)
		FxArt.draw_at(layer, "ground_warn", "hot_spot", Vector2(float(stand.x), float(stand.get("y", G)) + 2.0), 0.22, Color(glow, a * 0.8))
