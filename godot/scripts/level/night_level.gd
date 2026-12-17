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
## 荊棘、石門、石柱（美術部 assets/fx、assets/environment/gate）
const THORN_ART_WIDTH := 1004.0
const GATE_SCALE := 0.5
const PILLAR_SCALE := 0.58
## 石門和石柱比守像暗、偏冷，白色頭目才跳得出來（美術總監 Sprint 1：0.64 灰和白色頭目太接近，改成約 0.48 偏冷）
const GATE_TINT := Color(0.44, 0.48, 0.54)
## 石門圖四邊的透明邊
const GATE_ART_MARGIN := 24.0
const GATE_LIT_FADE_MS := 1500.0
var breath_layer: FxLayer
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	breath_layer = FxArt.add_layer(self, _draw_lamp_breath, true)
	arena_wall = _add_body(Rect2(Night.ARENA_LEFT - 30.0, G - 420.0, 40.0, 420.0), 1, false)
	_set_wall(false)
	for stand in Night.LAMP_STANDS:
		var light := PointLight2D.new()
		light.texture = LightTexture.radial()
		light.position = lamp_glow_point(stand.x)
		light.texture_scale = 2.0
		light.energy = Lighting.LAMP_ENERGY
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
	breath_layer.queue_redraw()


func tick(now: float, veiled_solid_alpha: float) -> void:
	thorns_now = now
	veiled_alpha = veiled_solid_alpha
	queue_redraw()
	breath_layer.queue_redraw()


func _draw() -> void:
	for seg in Night.GROUND_SEGMENTS:
		# 地面底下不再用一整塊黑色方塊：往下再鋪兩排壓暗的石塊，坑邊照石塊的形狀收邊
		_draw_ground_fill(seg.from, seg.to)
		_draw_ground_art(seg.from, seg.to)
	for ledge in Night.LEDGES:
		_draw_piece("plank_mid", Vector2(ledge.x, ledge.y), LEDGE_ART_SCALE, ledge.width)
	# 霧中平台：用同一套木棧板的圖，平時只剩淡淡的影子，舉燈時浮現成泛金光的棧板
	for platform in Night.VEILED_PLATFORMS:
		var a := veiled_alpha
		var tint := Color(0.75, 0.8, 0.85, 0.16).lerp(Color(1.0, 0.92, 0.75, 0.95), a)
		_draw_piece("plank_mid", Vector2(platform.x, platform.y), LEDGE_ART_SCALE, platform.width, tint)
	_draw_terrain_features()
	# 荊棘：美術部的收起／伸出兩張圖，同畫布同地面線，換圖時位置不用變
	var out := Night.thorns_out(thorns_now)
	for row in Night.THORN_ROWS:
		var k := thorn_scale(float(row.width))
		FxArt.draw_at(self, "thorns_up" if out else "thorns_down", "base_center", Vector2(float(row.x) + float(row.width) / 2.0, G + 2.0), k)
	# 燈臺：ChatGPT 的燈柱，點亮後換成亮的那張
	for stand in Night.LAMP_STANDS:
		var key := "lamp_lit" if lit_lamps.has(stand.id) else "lamp_unlit"
		var meta: Dictionary = art_meta[key]
		var tex: Texture2D = art[key]
		var size := Vector2(float(meta.w), float(meta.h)) * LAMP_ART_SCALE
		var top_left := Vector2(float(stand.x) - float(meta.base_x) * LAMP_ART_SCALE, G + 4.0 - float(meta.base_y) * LAMP_ART_SCALE)
		draw_texture_rect(tex, Rect2(top_left, size), false)
	# 競技場的石牆：石柱圖，朝競技場那一側的柱邊對齊碰撞牆內側
	if arena_wall.get_collision_layer_value(1):
		FxArt.draw_at(self, "arena_pillar", "base_center", Vector2(pillar_x(), G + 4.0), PILLAR_SCALE, GATE_TINT)
	_draw_stone_gate()


## 荊棘圖的縮放：伸出版圖案寬 1004，縮到荊棘列的寬度
static func thorn_scale(row_width: float) -> float:
	return FxArt.fit_scale(row_width / THORN_ART_WIDTH)


## 石柱的底部中心 x：柱身內側（inner_edge_x）對齊碰撞牆朝競技場那一側（ARENA_LEFT + 10）
static func pillar_x() -> float:
	var m := FxArt.meta("arena_pillar")
	return Night.ARENA_LEFT + 10.0 - (float(m.get("inner_edge_x", 227)) - float(FxArt.anchor("arena_pillar", "base_center").x)) * PILLAR_SCALE


## 石門的門縫 x：照設計的出口位置，但整扇門（含右邊門柱）要留在世界裡，不被畫面右緣切掉
static func gate_center_x(exit_x: float, world_width: float) -> float:
	var m := FxArt.meta("stone_gate")
	var right_extent := (float(m.get("w", 960)) - GATE_ART_MARGIN - FxArt.anchor("stone_gate", "base_center").x) * GATE_SCALE
	return minf(exit_x, world_width - right_extent)


## 石門圖案（扣掉四邊透明邊）在世界上的左右範圍
static func gate_art_span(exit_x: float, world_width: float) -> Vector2:
	var cx := gate_center_x(exit_x, world_width)
	var m := FxArt.meta("stone_gate")
	var ax := FxArt.anchor("stone_gate", "base_center").x
	return Vector2(cx - (ax - GATE_ART_MARGIN) * GATE_SCALE, cx + (float(m.get("w", 960)) - GATE_ART_MARGIN - ax) * GATE_SCALE)


## 頭目身後的石門：背景層（比守像先畫、壓暗），打倒頭目後發光版在同一個位置淡入
func _draw_stone_gate() -> void:
	var at := Vector2(gate_center_x(Night.STONE_GATE_X, Night.WIDTH), G + 4.0)
	FxArt.draw_at(self, "stone_gate", "base_center", at, GATE_SCALE, GATE_TINT)
	var lit := 0.0 if gate_lit_at < 0.0 else clampf((thorns_now - gate_lit_at) / GATE_LIT_FADE_MS, 0.0, 1.0)
	if lit > 0.0:
		FxArt.draw_at(self, "stone_gate_lit", "base_center", at, GATE_SCALE, Color(GATE_TINT, lit))


## 相加層：燈臺的呼吸光、墨鉤的光暈
func _draw_lamp_breath(layer: CanvasItem) -> void:
	_draw_hook_glow(layer)
	for stand in Night.LAMP_STANDS:
		if lit_lamps.has(stand.id):
			continue
		var a := lamp_breath_alpha(thorns_now)
		var glow := Color(1.0, 0.78, 0.45, a)
		FxArt.draw_at(layer, "star_spark", "hot_spot", lamp_glow_point(float(stand.x)), 0.12, glow, false, -PI / 2.0)
		FxArt.draw_at(layer, "ground_warn", "hot_spot", Vector2(float(stand.x), G + 2.0), 0.22, Color(glow, a * 0.8))


## 呼吸光的透明度：0.35 到 0.85 之間，週期約 3.3 秒
static func lamp_breath_alpha(now: float) -> float:
	return 0.6 + 0.25 * sin(now / 520.0)


## 點亮的燈臺燈頭位置（提燈曝光補償用）
func lit_lamp_points() -> Array:
	var out: Array = []
	for stand in Night.LAMP_STANDS:
		if lit_lamps.has(stand.id):
			out.append(lamp_glow_point(stand.x))
	return out


## 燈籠在世界上的位置（燈光和點燈都用它）
func lamp_glow_point(x: float) -> Vector2:
	var meta: Dictionary = art_meta["lamp_lit"]
	return Vector2(x + (float(meta.glow[0]) - float(meta.base_x)) * LAMP_ART_SCALE,
		G + 4.0 + (float(meta.glow[1]) - float(meta.base_y)) * LAMP_ART_SCALE)


## 畫一片平台圖：top_left.y 是可以站的表面；width > 0 時橫向拉到這個寬度
func _draw_piece(key: String, surface_left: Vector2, scale_k: float, width: float = -1.0, tint: Color = Color.WHITE) -> float:
	var meta: Dictionary = art_meta[key]
	var w := float(meta.w) * scale_k if width <= 0.0 else width
	var h := float(meta.h) * scale_k
	var top := surface_left.y - float(meta.surface_y) * scale_k
	draw_texture_rect(art[key], Rect2(surface_left.x, top, w, h), false, tint)
	return w


## 地面上緣以下：兩排壓暗的中段石塊，左右各縮進一點，坑邊看起來是岩壁不是方塊
func _draw_ground_fill(from_x: float, to_x: float) -> void:
	var k := GROUND_ART_SCALE
	var meta: Dictionary = art_meta.stone_mid
	var mid_w := float(meta.w) * k
	var h := float(meta.h) * k
	var inset_l := 26.0 if from_x > 0.0 else -20.0
	var inset_r := 26.0 if to_x < Night.WIDTH else -20.0
	for row in 2:
		var y := G + h * 0.55 + row * (h - 14.0)
		var shade := 0.55 - row * 0.18
		var x := from_x + inset_l + (row * mid_w * 0.5)
		var stop := to_x - inset_r
		x -= mid_w * 0.5 * row
		while x < stop:
			var w := minf(mid_w, stop - x)
			draw_texture_rect_region(art.stone_mid, Rect2(x, y, w, h), Rect2(0, 0, w / k, float(meta.h)), Color(shade, shade, shade * 1.05))
			x += mid_w - 10.0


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


## 流沙、水池、石牆／裂牆、墨鉤（第二夜起），都用 assets/environment/mechanisms 的圖。
## 水池底色和水波還是程式畫的（等美術部的寬版墨池圖 ink-pool-wide.png、地形粒子 terrain-particles.png）。
func _draw_terrain_features() -> void:
	for zone in Night.QUICKSAND:
		_draw_quicksand_art(float(zone.from), float(zone.to) - float(zone.from), bool(zone.deep))
	for pool in Night.POOLS:
		var w := float(pool.to) - float(pool.from)
		# 暫留：水池是坑，池子圖底下沒有東西接，先用深色底；等 ink-pool-wide.png
		draw_rect(Rect2(pool.from, G + 18.0, w, 160.0), Color(0.1, 0.2, 0.26, 0.85))
		if mech.has("pool"):
			# 池子圖左右各多出一點岩岸，水面（圖高 41% 處）對齊 G+18
			var tex: Texture2D = mech.pool
			var draw_w := w * 1.15
			var draw_h := draw_w * tex.get_height() / tex.get_width()
			draw_texture_rect(tex, Rect2(float(pool.from) - w * 0.075, G + 18.0 - draw_h * 0.41, draw_w, draw_h), false)
		# 暫留：水波線，等 terrain-particles.png 的墨漣漪
		for k in int(w / 48.0):
			var x := float(pool.from) + 24.0 + k * 48.0
			draw_line(Vector2(x - 12.0, G + 20.0 + sin(thorns_now / 500.0 + k) * 2.0), Vector2(x + 12.0, G + 20.0 + sin(thorns_now / 500.0 + k + 1.0) * 2.0), Color(0.75, 0.9, 1.0, 0.4), 2.0)
	for i in Night.BLOCKS.size():
		var block: Dictionary = Night.BLOCKS[i]
		var h := float(block.height)
		var rect := Rect2(block.x, G - h, block.width, h)
		if broken_blocks.has(i):
			_draw_block_rubble(rect, thorns_now - float(broken_blocks[i]))
			continue
		var key := "crack_wall" if block.breakable else "lotus_block"
		if mech.has(key):
			_draw_block_art(key, rect)
	for i in Night.HOOKS.size():
		var hook: Dictionary = Night.HOOKS[i]
		if mech.has("hook"):
			# 墨鉤圖：上面的環（圖上 (36,42)，半徑 36）對齊鉤點，縮一半。
			# 光暈在相加層（_draw_hook_glow）；垂下的繩子等美術部的 hook-chain.png
			var tex: Texture2D = mech.hook
			var k := 0.5
			draw_texture_rect(tex, Rect2(Vector2(hook.x, hook.y) - Vector2(36.0, 42.0) * k, Vector2(tex.get_width(), tex.get_height()) * k), false)


## 墨鉤光暈：assets/fx 的 star_spark（相加），平常淡淡的，拉過去那一下亮起來（之前是 draw_circle）
func _draw_hook_glow(layer: CanvasItem) -> void:
	for i in Night.HOOKS.size():
		var hook: Dictionary = Night.HOOKS[i]
		var lit := hook_flash.has(i) and thorns_now - float(hook_flash[i]) < 400.0
		FxArt.draw_at(layer, "star_spark", "hot_spot", Vector2(hook.x, hook.y), hook_glow_scale(lit), Color(1.0, 0.85, 0.55, hook_glow_alpha(lit, thorns_now)), false, -PI / 2.0)


static func hook_glow_scale(lit: bool) -> float:
	return 0.16 if lit else 0.11


static func hook_glow_alpha(lit: bool, now: float) -> float:
	return 0.9 if lit else 0.3 + 0.1 * sin(now / 600.0)


## 裂牆碎掉後 600 毫秒：碎石（rock_chips）往兩側噴、掉到地上，牆腳揚起灰塵（impact_dust）。之前是半透明方塊
const RUBBLE_MS := 600.0


func _draw_block_rubble(rect: Rect2, since: float) -> void:
	if since >= RUBBLE_MS:
		return
	var t := clampf(since / RUBBLE_MS, 0.0, 1.0)
	var base := Vector2(rect.get_center().x, G)
	var i := 0
	for bit in EnemyFx.debris(int(rect.position.x) % 97, 6, since, rect.size.x * 1.6, rect.size.y, RUBBLE_MS):
		FxArt.draw_at(self, "rock_chips", "center", base + bit.pos, 0.16, Color(0.8, 0.78, 0.72, float(bit.alpha)), i % 2 == 0, float(bit.rot) * 0.3)
		i += 1
	var a := 0.7 * sin((1.0 - t) * PI * 0.5)
	for side: float in [-1.0, 1.0]:
		FxArt.draw_at(self, "impact_dust", "base_center", base + Vector2(side * (20.0 + 50.0 * t), 2.0), lerpf(0.3, 0.42, t), Color(0.78, 0.74, 0.66, a), side < 0.0)


## 流沙圖橫向拉到流沙區寬度，沙帶中線對齊地面；深流沙壓暗。
## 底下就是地面石塊（流沙都在地面段上），不再墊一塊程式畫的沙色方塊；沙粒動態等 terrain-particles.png
func _draw_quicksand_art(from_x: float, w: float, deep: bool) -> void:
	if not mech.has("quicksand"):
		return
	var tex: Texture2D = mech.quicksand
	var draw_w := w + 60.0
	var draw_h := clampf(draw_w * tex.get_height() / tex.get_width(), 60.0, 110.0)
	var tint := Color(0.72, 0.62, 0.52) if deep else Color(0.95, 0.9, 0.82)
	draw_texture_rect(tex, Rect2(from_x - 30.0, G + 8.0 - draw_h * 0.55, draw_w, draw_h), false, tint)


## 石塊和裂牆：圖寬對齊石塊寬，往上一層一層疊到石塊高度。
## 只取圖裡完全不透明的一段（裂牆取發亮的裂縫、蓮花石取石身），疊起來中間不會透出背景，
## 所以後面不再墊深色方框（美術總監 Sprint 1 P2）。接縫還看得出來，等直式整張圖 crack-wall-tall.png、lotus-block-tall.png
const CRACK_SRC := Rect2(132, 32, 70, 130)
const LOTUS_SRC := Rect2(33, 18, 157, 140)


func _draw_block_art(key: String, rect: Rect2) -> void:
	var tex: Texture2D = mech[key]
	var src := CRACK_SRC if key == "crack_wall" else LOTUS_SRC
	var tile_h := rect.size.x * src.size.y / src.size.x
	var n := maxi(1, roundi(rect.size.y / tile_h))
	var each := rect.size.y / n
	for k in n:
		draw_texture_rect_region(tex, Rect2(rect.position.x - 4.0, rect.end.y - each * (k + 1), rect.size.x + 8.0, each), src)
