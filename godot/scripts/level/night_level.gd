class_name NightLevel
extends Node2D
## 依 Night 的資料蓋出第一夜：地面、單向平台、沙文平台、荊棘、燈臺。
## 碰撞層：1 地面、2 單向平台、3 沙文平台。

## 地面頂端；七夜都是 600（Night.GROUND_TOP）
const G := 600.0
const GROUND_COLOR := Color8(0x14, 0x1c, 0x1c)

var veiled_alpha := 0.0
var thorns_now := 0.0
## 打倒頭目的時間；之後石門縫裡透光，門上的沙文一行一行亮起來
var gate_lit_at := -1.0
var lit_lamps := {}
var arena_wall: StaticBody2D
var arena_wall_view: Polygon2D
var lamp_lights := {}
## ChatGPT 畫的霧林平台與燈柱（assets/environment/forest）
const FOREST_DIR := "res://assets/environment/forest/"
## 地面石塊、單向木棧板、燈柱在畫面上的縮放
const GROUND_ART_SCALE := 0.8
const LEDGE_ART_SCALE := 0.6
const LAMP_ART_SCALE := 0.45
## 第二夜起每夜一組 ChatGPT 畫的地面石塊、棧板和燈柱（霧林那組是預設）
const GROUND_SETS := {1: "desert", 2: "sandgate", 3: "market", 4: "well", 5: "library", 6: "palace"}
## 流沙、裂牆、水池、墨鉤、蓮花石塊的 ChatGPT 圖
const MECH_DIR := "res://assets/environment/mechanisms/"
var mech := {}
var art := {}
var art_meta := {}
## 第二夜起的地形機關
var block_bodies: Array = []   # 跟 Night.BLOCKS 同順序
var broken_blocks := {}
var hook_flash := {}           # 墨鉤 index -> 亮起的時間


static func ground_set_dir(night_index: int) -> String:
	if not GROUND_SETS.has(night_index):
		return ""
	var dir := "res://assets/environment/%s/" % GROUND_SETS[night_index]
	return dir if FileAccess.file_exists(dir + GROUND_SETS[night_index] + ".json") else ""


func _ready() -> void:
	art_meta = JSON.parse_string(FileAccess.get_file_as_string(FOREST_DIR + "forest.json"))
	for key in art_meta:
		art[key] = load(FOREST_DIR + key + ".png")
	var set_dir := ground_set_dir(Night.index)
	if set_dir != "":
		var extra = JSON.parse_string(FileAccess.get_file_as_string(set_dir + GROUND_SETS[Night.index] + ".json"))
		for key in extra:
			art_meta[key] = extra[key]
			art[key] = load(set_dir + key + ".png")
	for key in ["quicksand", "crack_wall", "pool", "hook", "lotus_block"]:
		if ResourceLoader.exists(MECH_DIR + key + ".png"):
			mech[key] = load(MECH_DIR + key + ".png")
	for seg in Night.GROUND_SEGMENTS:
		_add_body(Rect2(seg.from, G, seg.to - seg.from, 160.0), 1, false)
	for ledge in Night.LEDGES:
		_add_body(Rect2(ledge.x, ledge.y, ledge.width, 18.0), 2, true)
	for platform in Night.VEILED_PLATFORMS:
		_add_body(Rect2(platform.x, platform.y, platform.width, 16.0), 3, true)
	for block in Night.BLOCKS:
		block_bodies.append(_add_body(Rect2(block.x, G - float(block.height), block.width, float(block.height)), 1, false))
	# 水池：有星潛時水底可以站（游過去），沒有就跟坑一樣
	if Journey.has("starDive"):
		for pool in Night.POOLS:
			_add_body(Rect2(pool.from, G + float(pool.depth), pool.to - pool.from, 40.0), 1, false)
	arena_wall = _add_body(Rect2(Night.ARENA_LEFT - 30.0, G - 420.0, 40.0, 420.0), 1, false)
	_set_wall(false)
	for stand in Night.LAMP_STANDS:
		var light := PointLight2D.new()
		light.texture = LightTexture.radial()
		light.position = lamp_glow_point(stand.x)
		light.texture_scale = 2.2
		light.energy = 1.1
		light.color = Color(1.0, 0.82, 0.55)
		light.enabled = false
		add_child(light)
		lamp_lights[stand.id] = light


func _add_body(rect: Rect2, layer: int, one_way: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_collision_layer_value(layer, true)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.position + rect.size / 2.0
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)
	return body


func _set_wall(on: bool) -> void:
	arena_wall.set_collision_layer_value(1, on)
	queue_redraw()


func break_block(i: int) -> void:
	broken_blocks[i] = thorns_now
	(block_bodies[i] as StaticBody2D).queue_free()
	queue_redraw()


func flash_hook(i: int) -> void:
	hook_flash[i] = thorns_now


func lock_arena(on: bool) -> void:
	_set_wall(on)


func light_lamp(id: String) -> void:
	lit_lamps[id] = true
	(lamp_lights[id] as PointLight2D).enabled = true
	queue_redraw()


## 結局時主迴圈不更新關卡，只讓石門的光繼續動
func tick_time(now: float) -> void:
	thorns_now = now
	queue_redraw()


func tick(now: float, veiled_solid_alpha: float) -> void:
	thorns_now = now
	veiled_alpha = veiled_solid_alpha
	queue_redraw()


func _draw() -> void:
	for seg in Night.GROUND_SEGMENTS:
		var w: float = seg.to - seg.from
		draw_rect(Rect2(seg.from, G, w, 160.0), GROUND_COLOR)
		_draw_ground_art(seg.from, seg.to)
		draw_rect(Rect2(seg.from, G + 80.0, w, 80.0), Color(0, 0, 0, 0.35))
	for ledge in Night.LEDGES:
		_draw_piece("plank_mid", Vector2(ledge.x, ledge.y), LEDGE_ART_SCALE, ledge.width)
	# 沙文平台：舉燈時亮起
	for platform in Night.VEILED_PLATFORMS:
		var a := veiled_alpha
		var rect := Rect2(platform.x, platform.y, platform.width, 16.0)
		draw_rect(rect, Color(0.95, 0.78, 0.43, 0.28 * a))
		draw_rect(rect, Color(1.0, 0.89, 0.63, 0.9 * a), false, 2.0)
		var i := 0.0
		while i < platform.width - 20.0:
			draw_line(Vector2(platform.x + 10.0 + i, platform.y + 8.0), Vector2(platform.x + 16.0 + i, platform.y + 5.0), Color(1, 0.94, 0.78, 0.8 * a), 1.5)
			i += 18.0
	# 斷路底下的沙文刻痕：提示這裡有東西
	if not Night.VEILED_PLATFORMS.is_empty():
		var vx := (float(Night.VEILED_PLATFORMS[0].x) + float(Night.VEILED_PLATFORMS[-1].x) + float(Night.VEILED_PLATFORMS[-1].width)) / 2.0
		for r in 6:
			draw_arc(Vector2(vx, G + 40.0), 30.0 + r * 14.0, 0.0, TAU, 48, Color(0.78, 0.65, 0.41, 0.25), 1.0)
	_draw_terrain_features()
	# 荊棘
	var out := Night.thorns_out(thorns_now)
	for row in Night.THORN_ROWS:
		var count := int(row.width / 14.0)
		for k in count:
			var bx: float = row.x + k * 14.0
			var tip := G - (34.0 if out else 8.0)
			draw_colored_polygon(PackedVector2Array([Vector2(bx, G), Vector2(bx + 7.0, tip), Vector2(bx + 14.0, G)]), Color8(0x4a, 0x3a, 0x32) if out else Color8(0x2a, 0x26, 0x22))
	# 燈臺：ChatGPT 的燈柱，點亮後換成亮的那張
	for stand in Night.LAMP_STANDS:
		var key := "lamp_lit" if lit_lamps.has(stand.id) else "lamp_unlit"
		var meta: Dictionary = art_meta[key]
		var tex: Texture2D = art[key]
		var size := Vector2(float(meta.w), float(meta.h)) * LAMP_ART_SCALE
		var top_left := Vector2(float(stand.x) - float(meta.base_x) * LAMP_ART_SCALE, G + 4.0 - float(meta.base_y) * LAMP_ART_SCALE)
		_draw_lamp_light(float(stand.x), lit_lamps.has(stand.id), true)
		draw_texture_rect(tex, Rect2(top_left, size), false)
		_draw_lamp_light(float(stand.x), lit_lamps.has(stand.id), false)
	# 競技場的石牆
	if arena_wall.get_collision_layer_value(1):
		draw_rect(Rect2(Night.ARENA_LEFT - 30.0, G - 420.0, 40.0, 420.0), Color8(0x1c, 0x22, 0x24))
		draw_rect(Rect2(Night.ARENA_LEFT - 30.0, G - 420.0, 40.0, 420.0), Color(0.78, 0.65, 0.41, 0.5), false, 2.0)
	_draw_stone_gate()


## 頭目身後的石門（暫代圖，等 ChatGPT 的正式美術）
func _draw_stone_gate() -> void:
	var gx := Night.STONE_GATE_X
	var stone := Color8(0x4b, 0x50, 0x4c)
	var stone_light := Color8(0x5e, 0x63, 0x5d)
	var moss := Color8(0x4f, 0x5c, 0x3c)
	for px in [gx - 84.0, gx + 52.0]:
		draw_rect(Rect2(px, G - 300.0, 32.0, 300.0), stone)
		draw_rect(Rect2(px - 4.0, G - 312.0, 40.0, 14.0), stone_light)
		draw_rect(Rect2(px - 4.0, G - 14.0, 40.0, 14.0), stone_light)
		for k in 5:
			draw_line(Vector2(px + 3.0, G - 60.0 * (k + 1)), Vector2(px + 29.0, G - 60.0 * (k + 1) + 4.0), Color(0, 0, 0, 0.25), 2.0)
	draw_rect(Rect2(gx - 100.0, G - 346.0, 200.0, 38.0), stone_light)
	draw_rect(Rect2(gx - 100.0, G - 312.0, 200.0, 6.0), Color(0, 0, 0, 0.3))
	for m in [Vector2(gx - 92.0, G - 346.0), Vector2(gx - 30.0, G - 348.0), Vector2(gx + 70.0, G - 345.0)]:
		draw_circle(m, 10.0, moss)
		draw_line(m, m + Vector2(2.0, 46.0), moss, 2.0)
	# 門板
	var door := Rect2(gx - 52.0, G - 306.0, 104.0, 306.0)
	draw_rect(door, Color8(0x2c, 0x32, 0x30))
	var lit := 0.0 if gate_lit_at < 0.0 else clampf((thorns_now - gate_lit_at) / 1500.0, 0.0, 1.0)
	draw_line(Vector2(gx, G - 306.0), Vector2(gx, G), Color(1.0, 0.8, 0.45, 0.15 + 0.75 * lit), 2.0 + 4.0 * lit)
	# 沙文：打倒頭目後一行一行亮
	for row in 7:
		var row_lit := 0.0
		if gate_lit_at >= 0.0:
			row_lit = clampf((thorns_now - gate_lit_at - 800.0 - row * 450.0) / 450.0, 0.0, 1.0)
		var y := G - 270.0 + row * 36.0
		var color := Color(0.78, 0.65, 0.41, 0.18).lerp(Color(1.0, 0.86, 0.55, 0.95), row_lit)
		for side in [-1.0, 1.0]:
			var x0: float = gx + side * 12.0
			for c in 3:
				var cx: float = x0 + side * (c * 12.0)
				draw_line(Vector2(cx, y), Vector2(cx + side * 7.0, y - 5.0 + (c % 2) * 9.0), color, 1.5)


## 燈籠在世界上的位置（燈光和點燈都用它）
func lamp_glow_point(x: float) -> Vector2:
	var meta: Dictionary = art_meta["lamp_lit"]
	return Vector2(x + (float(meta.glow[0]) - float(meta.base_x)) * LAMP_ART_SCALE,
		G + 4.0 + (float(meta.glow[1]) - float(meta.base_y)) * LAMP_ART_SCALE)


## 畫一片平台圖：top_left.y 是可以站的表面；width > 0 時橫向拉到這個寬度
func _draw_piece(key: String, surface_left: Vector2, scale_k: float, width: float = -1.0) -> float:
	var meta: Dictionary = art_meta[key]
	var w := float(meta.w) * scale_k if width <= 0.0 else width
	var h := float(meta.h) * scale_k
	var top := surface_left.y - float(meta.surface_y) * scale_k
	draw_texture_rect(art[key], Rect2(surface_left.x, top, w, h), false)
	return w


## 地面上緣鋪石塊：坑邊用左右兩端的石塊，中間重複中段（每片疊 10px 蓋住接縫）
func _draw_ground_art(from_x: float, to_x: float) -> void:
	var k := GROUND_ART_SCALE
	var left_w := float(art_meta.stone_left.w) * k
	var right_w := float(art_meta.stone_right.w) * k
	var mid_w := float(art_meta.stone_mid.w) * k
	var start := from_x
	var stop := to_x
	if from_x > 0.0:
		start = from_x + left_w - 12.0
	if to_x < Night.WIDTH:
		stop = to_x - right_w + 12.0
	var x := start - (0.0 if from_x > 0.0 else 20.0)
	while x < stop:
		var w := minf(mid_w, stop - x + 10.0)
		var meta: Dictionary = art_meta.stone_mid
		var top := G - float(meta.surface_y) * k
		# 最後一片只取需要的寬度，不壓扁
		var src := Rect2(0, 0, w / k, float(meta.h))
		draw_texture_rect_region(art.stone_mid, Rect2(x, top, w, float(meta.h) * k), src)
		x += mid_w - 10.0
	if from_x > 0.0:
		_draw_piece("stone_left", Vector2(from_x, G), k)
	if to_x < Night.WIDTH:
		_draw_piece("stone_right", Vector2(to_x - right_w, G), k)


## 燈臺的光：地上一片暖色光斑（畫在燈柱後面），燈頭一圈會呼吸的光暈（畫在燈柱前面）。
## 存檔燈臺都會呼吸，讓它和背景裡的裝飾燈分得出來；點亮後更亮。
func _draw_lamp_light(x: float, lit: bool, behind: bool) -> void:
	var breath := 0.5 + 0.5 * sin(thorns_now / 700.0 + x * 0.01)
	var warm := Color(1.0, 0.78, 0.42)
	if behind:
		var strength := (0.16 if lit else 0.05) + 0.04 * breath
		for i in 4:
			var r := 1.0 - i * 0.22
			_ellipse(Vector2(x, G + 3.0), Vector2(150.0 * r, 16.0 * r), Color(warm, strength * (0.35 + i * 0.22)))
		return
	var head := lamp_glow_point(x)
	var halo := (0.10 if lit else 0.035) + (0.07 if lit else 0.03) * breath
	for i in 5:
		var radius := (64.0 if lit else 40.0) * (1.0 - i * 0.17)
		draw_circle(head, radius, Color(warm, halo * (0.4 + i * 0.15)))


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(points, color)


## 流沙、水池、石牆／裂牆、墨鉤（第二夜起）。先用程式畫，之後換 ChatGPT 的圖。
## 流沙：表面微微起伏，中間往下陷、顏色較深，沙粒慢慢往中心流
func _draw_quicksand(from_x: float, w: float, deep: bool) -> void:
	var rim := Color8(0xc9, 0xa8, 0x72, 235)
	var core := Color8(0x6e, 0x52, 0x30, 240) if deep else Color8(0x94, 0x74, 0x48, 235)
	var mid_x := from_x + w / 2.0
	var top: PackedVector2Array = []
	var steps := maxi(int(w / 16.0), 4)
	for k in steps + 1:
		var x := from_x + w * k / steps
		var edge := absf(x - mid_x) / (w / 2.0)
		# 兩邊和地面齊平，越往中間越陷
		var sag := (1.0 - edge * edge) * (10.0 if deep else 6.0)
		top.append(Vector2(x, G - 2.0 + sag + sin(thorns_now / 420.0 + k * 0.7) * 1.5))
	var body := top.duplicate()
	body.append(Vector2(from_x + w, G + 44.0))
	body.append(Vector2(from_x, G + 44.0))
	draw_colored_polygon(body, rim)
	# 深色的中心，往兩側淡出
	for ring in 4:
		var t := float(ring) / 4.0
		var half := w / 2.0 * (0.85 - t * 0.6)
		var c := rim.lerp(core, 0.35 + t * 0.65)
		draw_rect(Rect2(mid_x - half, G + 4.0 + t * 6.0, half * 2.0, 40.0 - t * 6.0), Color(c, 0.5))
	draw_polyline(top, Color(1, 0.93, 0.72, 0.55), 2.0)
	# 沙粒往中心流
	for k in int(w / 22.0):
		var phase := fposmod(thorns_now / 2600.0 + k * 0.37, 1.0)
		var side := -1.0 if k % 2 == 0 else 1.0
		var start := mid_x + side * w / 2.0 * (0.9 - float(k % 5) * 0.12)
		var x := lerpf(start, mid_x, phase)
		var y := G + 6.0 + float(k % 3) * 9.0 + phase * 8.0
		draw_line(Vector2(x, y), Vector2(x - side * 7.0, y - 1.0), Color(1, 0.9, 0.65, 0.45 * (1.0 - phase)), 1.5)


func _draw_terrain_features() -> void:
	for zone in Night.QUICKSAND:
		var w := float(zone.to) - float(zone.from)
		var deep: bool = zone.deep
		if mech.has("quicksand"):
			_draw_quicksand_art(float(zone.from), w, deep)
		else:
			_draw_quicksand(float(zone.from), w, deep)
	for pool in Night.POOLS:
		var w := float(pool.to) - float(pool.from)
		draw_rect(Rect2(pool.from, G + 18.0, w, 160.0), Color(0.1, 0.2, 0.26, 0.85))
		if mech.has("pool"):
			# 池子圖左右各多出一點岩岸，水面（圖高 41% 處）對齊 G+18
			var tex: Texture2D = mech.pool
			var draw_w := w * 1.15
			var draw_h := draw_w * tex.get_height() / tex.get_width()
			draw_texture_rect(tex, Rect2(float(pool.from) - w * 0.075, G + 18.0 - draw_h * 0.41, draw_w, draw_h), false)
		for k in int(w / 48.0):
			var x := float(pool.from) + 24.0 + k * 48.0
			draw_line(Vector2(x - 12.0, G + 20.0 + sin(thorns_now / 500.0 + k) * 2.0), Vector2(x + 12.0, G + 20.0 + sin(thorns_now / 500.0 + k + 1.0) * 2.0), Color(0.75, 0.9, 1.0, 0.4), 2.0)
	for i in Night.BLOCKS.size():
		var block: Dictionary = Night.BLOCKS[i]
		var h := float(block.height)
		var rect := Rect2(block.x, G - h, block.width, h)
		if broken_blocks.has(i):
			var t := clampf((thorns_now - float(broken_blocks[i])) / 500.0, 0.0, 1.0)
			if t < 1.0:
				draw_rect(rect, Color(0.55, 0.5, 0.42, 0.6 * (1.0 - t)))
			continue
		var key := "crack_wall" if block.breakable else "lotus_block"
		if mech.has(key):
			_draw_block_art(key, rect)
			continue
		draw_rect(rect, Color8(0x3a, 0x3c, 0x38))
		draw_rect(rect, Color8(0x6e, 0x6a, 0x5c), false, 2.0)
		var y := G - h + 30.0
		while y < G:
			draw_line(Vector2(block.x, y), Vector2(block.x + float(block.width), y), Color(0, 0, 0, 0.25), 1.0)
			y += 34.0
		if block.breakable:
			# 裂牆：中間一道發亮的裂縫，表示撞得碎
			var cx := float(block.x) + float(block.width) / 2.0
			var pts := PackedVector2Array([Vector2(cx, G - h + 20.0), Vector2(cx - 10.0, G - h * 0.65), Vector2(cx + 8.0, G - h * 0.45), Vector2(cx - 6.0, G - h * 0.2), Vector2(cx + 4.0, G - 6.0)])
			draw_polyline(pts, Color(1.0, 0.8, 0.5, 0.8), 2.0)
	for i in Night.HOOKS.size():
		var hook: Dictionary = Night.HOOKS[i]
		var at := Vector2(hook.x, hook.y)
		var lit := hook_flash.has(i) and thorns_now - float(hook_flash[i]) < 400.0
		if mech.has("hook"):
			# 墨鉤圖：上面的環（圖上 (36,42)，半徑 36）對齊鉤點，縮一半
			var tex: Texture2D = mech.hook
			var k := 0.5
			draw_circle(at, 30.0, Color(1.0, 0.85, 0.55, 0.35 if lit else 0.1))
			draw_line(at + Vector2(0, -18), at + Vector2(0, -70), Color(0.2, 0.2, 0.24, 0.8), 2.0)
			draw_texture_rect(tex, Rect2(at - Vector2(36.0, 42.0) * k, Vector2(tex.get_width(), tex.get_height()) * k), false)
			continue
		draw_circle(at, 22.0, Color(0.1, 0.1, 0.14, 0.5))
		draw_arc(at, 14.0, 0.0, TAU, 24, Color(0.95, 0.9, 0.75, 1.0 if lit else 0.7), 3.0)
		draw_line(at + Vector2(0, -14), at + Vector2(0, -60), Color(0.2, 0.2, 0.24, 0.8), 2.0)


## 流沙圖橫向拉到流沙區寬度，沙帶中線對齊地面；深流沙壓暗。沙粒照舊往中心流。
func _draw_quicksand_art(from_x: float, w: float, deep: bool) -> void:
	var tex: Texture2D = mech.quicksand
	var draw_w := w + 60.0
	var draw_h := clampf(draw_w * tex.get_height() / tex.get_width(), 60.0, 110.0)
	draw_rect(Rect2(from_x, G + 10.0, w, 40.0), Color8(0x5e, 0x46, 0x2a) if deep else Color8(0x8a, 0x6c, 0x44))
	var tint := Color(0.72, 0.62, 0.52) if deep else Color(0.95, 0.9, 0.82)
	draw_texture_rect(tex, Rect2(from_x - 30.0, G + 8.0 - draw_h * 0.55, draw_w, draw_h), false, tint)
	var mid_x := from_x + w / 2.0
	for k in int(w / 22.0):
		var phase := fposmod(thorns_now / 2600.0 + k * 0.37, 1.0)
		var side := -1.0 if k % 2 == 0 else 1.0
		var start := mid_x + side * w / 2.0 * (0.9 - float(k % 5) * 0.12)
		var x := lerpf(start, mid_x, phase)
		var y := G - 2.0 + float(k % 3) * 6.0 + phase * 6.0
		draw_line(Vector2(x, y), Vector2(x - side * 7.0, y - 1.0), Color(1, 0.9, 0.65, 0.45 * (1.0 - phase)), 1.5)


## 石塊和裂牆：圖寬對齊石塊寬，往上一層一層疊到石塊高度（裂牆取中間一段發亮的裂縫）
func _draw_block_art(key: String, rect: Rect2) -> void:
	var tex: Texture2D = mech[key]
	var src := Rect2(0, 0, tex.get_width(), tex.get_height())
	if key == "crack_wall":
		src = Rect2(tex.get_width() * 0.4, 20.0, 70.0, 130.0)
	var tile_h := rect.size.x * src.size.y / src.size.x
	var n := maxi(1, roundi(rect.size.y / tile_h))
	var each := rect.size.y / n
	draw_rect(rect, Color(0.12, 0.12, 0.12, 0.6))
	for k in n:
		draw_texture_rect_region(tex, Rect2(rect.position.x - 4.0, rect.end.y - each * (k + 1), rect.size.x + 8.0, each), src)
