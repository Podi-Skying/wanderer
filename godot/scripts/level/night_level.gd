class_name NightLevel
extends Node2D
## 依 Night 的資料蓋出第一夜：地面、單向平台、沙文平台、荊棘、燈臺。
## 碰撞層：1 地面、2 單向平台、3 沙文平台。

## 地面頂端；七夜都是 600（Night.GROUND_TOP）
const G := 600.0

var veiled_alpha := 0.0
var thorns_now := 0.0
## 截圖用（地形巡禮的 thorns 站）：荊棘一律畫伸出的那張，不管週期
var force_thorns_out := false
## 打倒頭目的時間；之後石門縫裡透光，門上的沙文一行一行亮起來
var gate_lit_at := -1.0
var lit_lamps := {}
var arena_wall: StaticBody2D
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
## 競技場石柱（Sprint 2 重畫，圖案高 1355）：顯示約 447 px 高，和舊圖一樣（美術總監 sprint3-art-round2）
const PILLAR_SCALE := 0.33
## 石門和石柱比守像暗、偏冷，白色頭目才跳得出來（美術總監 Sprint 1：0.64 灰和白色頭目太接近，改成約 0.48 偏冷）
const GATE_TINT := Color(0.44, 0.48, 0.54)
## 石門圖四邊的透明邊
const GATE_ART_MARGIN := 24.0
const GATE_LIT_FADE_MS := 1500.0
## 第二夜起每夜自己的門（gate.json 裡每扇門寫自己的 scale、tint）。第四夜鏡市門、第七夜未眠宮門退回重畫中，先用第一夜石門
const GATE_ART := {1: "gate_desert", 2: "gate_sandgate", 4: "gate_well", 5: "gate_library"}
var breath_layer: FxLayer
## 第二夜起每夜一組 ChatGPT 畫的地面石塊、棧板和燈柱（霧林那組是預設）
const GROUND_SETS := {1: "desert", 2: "sandgate", 3: "market", 4: "well", 5: "library", 6: "palace"}
## 流沙、裂牆、水池、墨鉤、蓮花石台的 ChatGPT 圖（Sprint 2 新圖，切圖資料在 mechanisms.json）
const MECH_DIR := "res://assets/environment/mechanisms/"
const MECH_KEYS := ["quicksand_wide", "crack_wall_tall", "lotus_block_tall", "ink_pool", "hook_ring", "hook_chain", "hook_tip"]
var mech := {}
var mech_meta := {}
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
		art[key] = load(FOREST_DIR + key + ".webp")
	var set_dir := ground_set_dir(Night.index)
	if set_dir != "":
		var extra = JSON.parse_string(FileAccess.get_file_as_string(set_dir + GROUND_SETS[Night.index] + ".json"))
		for key in extra:
			art_meta[key] = extra[key]
			art[key] = load(set_dir + key + ".webp")
	mech_meta = read_mech_meta()
	for key in MECH_KEYS:
		if mech_meta.has(key) and ResourceLoader.exists(MECH_DIR + key + ".webp"):
			mech[key] = load(MECH_DIR + key + ".webp")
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
		# 地面底下：岩體一列一列鋪到畫面底，坑邊用收邊石塊的下半段（_draw_ground_fill）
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
	var out := force_thorns_out or Night.thorns_out(thorns_now)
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
	_draw_bellhearts()
	# 競技場的石牆：石柱圖，朝競技場那一側的柱邊對齊碰撞牆內側
	if arena_wall.get_collision_layer_value(1):
		FxArt.draw_at(self, "arena_pillar", "base_center", Vector2(pillar_x(), G + 4.0), PILLAR_SCALE, GATE_TINT)
	_draw_stone_gate()


## 鈴心（月下鳴鐘機制 3/6）：還沒撿的浮在平台上方，慢慢上下飄。沒有圖就不畫（不畫幾何圖形代替）。
const BELLHEART_SCALE := 0.09
const BELLHEART_BOB_PX := 6.0


func _draw_bellhearts() -> void:
	if not FxArt.has("bellheart"):
		return
	for h in BellHeart.waiting(Night.index):
		var bob := sin(thorns_now / 520.0 + float(h.x)) * BELLHEART_BOB_PX
		var at := Vector2(float(h.x), float(h.y) - BellHeart.float_px() + bob)
		FxArt.draw(self, "bellheart", FxArt.anchor("bellheart"), at, BELLHEART_SCALE)


## 荊棘圖的縮放：伸出版圖案寬 1004，縮到荊棘列的寬度
static func thorn_scale(row_width: float) -> float:
	return FxArt.fit_scale(row_width / THORN_ART_WIDTH)


## 石柱的底部中心 x：柱身內側（inner_edge_x）對齊碰撞牆朝競技場那一側（ARENA_LEFT + 10）
static func pillar_x() -> float:
	var m := FxArt.meta("arena_pillar")
	return Night.ARENA_LEFT + 10.0 - (float(m.get("inner_edge_x", 227)) - float(FxArt.anchor("arena_pillar", "base_center").x)) * PILLAR_SCALE


## 這一夜頭目場身後的門（gate.json 的鍵）；沒有新圖的夜晚用第一夜石門
static func gate_key(night_index: int = -1) -> String:
	var i := Night.index if night_index < 0 else night_index
	var key: String = GATE_ART.get(i, "stone_gate")
	return key if FxArt.has(key) and FxArt.has(key + "_lit") else "stone_gate"


## 門的顯示縮放：每扇門在 json 寫自己的 scale（讓圖案高都約 458 px），沒寫就用第一夜的 0.5；不放大
static func gate_scale(key: String) -> float:
	return FxArt.fit_scale(float(FxArt.meta(key).get("scale", GATE_SCALE)))


## 門的顏色：每扇門自己的 tint（新門原圖比第一夜亮、暖，壓到第一夜石門那一級）
static func gate_tint(key: String) -> Color:
	var t: Variant = FxArt.meta(key).get("tint", null)
	if t is Array and t.size() >= 3:
		return Color(float(t[0]), float(t[1]), float(t[2]))
	return GATE_TINT


## 石門的門縫 x：照設計的出口位置，但整扇門（含右邊門柱）要留在世界裡，不被畫面右緣切掉
static func gate_center_x(exit_x: float, world_width: float, key: String = "") -> float:
	if key == "":
		key = gate_key()
	var m := FxArt.meta(key)
	var right_extent := (float(m.get("w", 960)) - GATE_ART_MARGIN - FxArt.anchor(key, "base_center").x) * gate_scale(key)
	return minf(exit_x, world_width - right_extent)


## 石門圖案（扣掉四邊透明邊）在世界上的左右範圍
static func gate_art_span(exit_x: float, world_width: float, key: String = "") -> Vector2:
	if key == "":
		key = gate_key()
	var cx := gate_center_x(exit_x, world_width, key)
	var m := FxArt.meta(key)
	var ax := FxArt.anchor(key, "base_center").x
	var k := gate_scale(key)
	return Vector2(cx - (ax - GATE_ART_MARGIN) * k, cx + (float(m.get("w", 960)) - GATE_ART_MARGIN - ax) * k)


## 頭目身後的門：背景層（比頭目先畫、壓暗），打倒頭目後發光版在同一個位置交叉淡入（兩張同尺寸同錨點）
func _draw_stone_gate() -> void:
	# 第七夜：門的位置換成暮鐘（月下鳴鐘機制 6/6），不畫石門
	if EveBell.here(Night.index):
		_draw_evebell()
		return
	var key := gate_key()
	var k := gate_scale(key)
	var tint := gate_tint(key)
	var at := Vector2(gate_center_x(Night.STONE_GATE_X, Night.WIDTH, key), G + 4.0)
	var lit := 0.0 if gate_lit_at < 0.0 else clampf((thorns_now - gate_lit_at) / GATE_LIT_FADE_MS, 0.0, 1.0)
	if lit < 1.0:
		FxArt.draw_at(self, key, "base_center", at, k, tint)
	if lit > 0.0:
		FxArt.draw_at(self, key + "_lit", "base_center", at, k, Color(tint, lit))


## 暮鐘：底部石柱腳對齊地面線
const EVEBELL_SCALE := 0.3


func _draw_evebell() -> void:
	if FxArt.has("evebell"):
		FxArt.draw_at(self, "evebell", "base_center", Vector2(EveBell.x(), G + 4.0), EVEBELL_SCALE)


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


## 地面上緣以下的岩體（Kai 12/18：地面下半像被切掉）：原本只鋪兩排整片的中段石塊（連苔帶頂），
## 坑邊縮進 26 px、最後一片直接裁掉，坑下面露出筆直的邊和方形的暗磚。現在只用現有的圖：
## 中段石塊去掉上面 30%（苔和地面那一層），只取岩體，一列一列往下鋪到畫面底（世界 y FILL_BOTTOM，鏡頭下限 720）；
## 從最下面那列往上畫，上一列的鐘乳石邊蓋住下一列筆直的上緣；越下面越暗。坑邊每列用左右收邊石塊的下半段，
## 位置每列錯開一點，岩壁是參差的，不是一條直線。頂排（_draw_ground_art）最後才畫，照舊在最上面。
const FILL_BOTTOM := 730.0
const FILL_SKIP := 0.3
const FILL_FIRST := 0.42
const FILL_STEP := 0.4
const FILL_JAG := [6.0, 14.0, 2.0, 10.0]


## 岩體每一列的上緣 y（純計算，測試用）
static func fill_rows(mid_h: float, k: float) -> Array:
	var tile_h := mid_h * (1.0 - FILL_SKIP) * k
	var out: Array = []
	var y := Night.GROUND_TOP + mid_h * k * FILL_FIRST
	while y < FILL_BOTTOM:
		out.append(y)
		y += tile_h * FILL_STEP
	return out


## 第 r 列越往下越暗（不過亮：最亮 0.58）
static func fill_shade(r: int) -> float:
	return maxf(0.4, 0.58 - 0.06 * r)


func _draw_ground_fill(from_x: float, to_x: float) -> void:
	var k := GROUND_ART_SCALE
	var m: Dictionary = art_meta.stone_mid
	var mid_w := float(m.w) * k
	var src_y := float(m.h) * FILL_SKIP
	var tile_h := (float(m.h) - src_y) * k
	var lm: Dictionary = art_meta.stone_left
	var rm: Dictionary = art_meta.stone_right
	var l_src := float(lm.surface_y) + (float(lm.h) - float(lm.surface_y)) * 0.15
	var r_src := float(rm.surface_y) + (float(rm.h) - float(rm.surface_y)) * 0.15
	var left_edge := from_x > 0.0
	var right_edge := to_x < Night.WIDTH
	var rows := fill_rows(float(m.h), k)
	for r in range(rows.size() - 1, -1, -1):
		var y: float = rows[r]
		var shade := fill_shade(r)
		var tint := Color(shade, shade, shade * 1.05)
		var jag: float = FILL_JAG[r % 4]
		var lx := from_x + jag
		var rx := to_x - float(rm.w) * k - jag
		var x0 := (lx + float(lm.w) * k * 0.55) if left_edge else from_x - 20.0
		var stop := (rx + float(rm.w) * k * 0.45) if right_edge else to_x + 20.0
		# 奇數列錯開，接縫不對齊：坑邊那側把第一片裁掉一段接上（不留縫），世界左端直接往左多鋪半片
		var x := x0
		if r % 2 == 1:
			if left_edge:
				x = x0 + mid_w * 0.37 - (mid_w - 10.0)
			else:
				x0 -= mid_w * 0.5
				x = x0
		while x < stop:
			var a := maxf(x, x0)
			var b := minf(x + mid_w, stop)
			if b > a:
				draw_texture_rect_region(art.stone_mid, Rect2(a, y, b - a, tile_h),
					Rect2((a - x) / k, src_y, (b - a) / k, float(m.h) - src_y), tint)
			x += mid_w - 10.0
		if left_edge:
			draw_texture_rect_region(art.stone_left, Rect2(lx, y - 4.0, float(lm.w) * k, (float(lm.h) - l_src) * k),
				Rect2(0, l_src, float(lm.w), float(lm.h) - l_src), tint)
		if right_edge:
			draw_texture_rect_region(art.stone_right, Rect2(rx, y - 4.0, float(rm.w) * k, (float(rm.h) - r_src) * k),
				Rect2(0, r_src, float(rm.w), float(rm.h) - r_src), tint)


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


## 流沙、墨池、裂牆、蓮花石台、墨鉤（第二夜起），都用 assets/environment/mechanisms 的 Sprint 2 新圖（mechanisms.json）。
## 沙粒和墨漣漪用 assets/fx 的 terrain_sand_*、terrain_ripple_*（之前水波是 draw_line、池底是 draw_rect）
func _draw_terrain_features() -> void:
	for zone in Night.QUICKSAND:
		_draw_quicksand_art(float(zone.from), float(zone.to) - float(zone.from), bool(zone.deep))
	for pool in Night.POOLS:
		_draw_pool_art(float(pool.from), float(pool.to))
	for i in Night.BLOCKS.size():
		var block: Dictionary = Night.BLOCKS[i]
		var h := float(block.height)
		var rect := Rect2(block.x, G - h, block.width, h)
		if broken_blocks.has(i):
			_draw_block_rubble(rect, thorns_now - float(broken_blocks[i]))
			continue
		_draw_block_art("crack_wall_tall" if block.breakable else "lotus_block_tall", rect)
	for i in Night.HOOKS.size():
		_draw_hook_art(Vector2(float(Night.HOOKS[i].x), float(Night.HOOKS[i].y)))


static func read_mech_meta() -> Dictionary:
	var path := MECH_DIR + "mechanisms.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func _v2(m: Dictionary, field: String) -> Vector2:
	var v: Array = m.get(field, [0, 0])
	return Vector2(float(v[0]), float(v[1]))


## 墨池：水寬（water_x 兩岸內緣）對齊池寬，水面（surface_y）對齊 G+18；兩岸各多出約 140 px 當池邊矮石欄。
## 回傳 {k, pos}：縮放和圖左上角
static func pool_layout(m: Dictionary, from_x: float, to_x: float) -> Dictionary:
	var water := _v2(m, "water_x")
	var k := FxArt.fit_scale((to_x - from_x) / maxf(1.0, water.y - water.x))
	return {"k": k, "pos": Vector2(from_x - water.x * k, G + 18.0 - float(m.get("surface_y", 0)) * k)}


## 墨池圖在世界上的左右範圍（含兩岸）
static func pool_art_span(m: Dictionary, from_x: float, to_x: float) -> Vector2:
	var lay := pool_layout(m, from_x, to_x)
	var left: float = lay.pos.x + GATE_ART_MARGIN * float(lay.k)
	return Vector2(left, lay.pos.x + (float(m.get("w", 0)) - GATE_ART_MARGIN) * float(lay.k))


const RIPPLE_KEYS := ["terrain_ripple_1", "terrain_ripple_2", "terrain_ripple_3"]
const RIPPLE_SCALE := 0.2
const RIPPLE_CYCLE_MS := 2600.0


func _draw_pool_art(from_x: float, to_x: float) -> void:
	if not mech.has("ink_pool"):
		return
	var m: Dictionary = mech_meta.ink_pool
	var lay := pool_layout(m, from_x, to_x)
	var tex: Texture2D = mech.ink_pool
	draw_texture_rect(tex, Rect2(lay.pos, Vector2(tex.get_width(), tex.get_height()) * float(lay.k)), false)
	# 水面上的墨漣漪：幾個位置輪流浮現、擴大、淡掉（小漣漪、雙圈、偶爾一個小水花）
	var n := maxi(2, int((to_x - from_x) / 160.0))
	for j in n:
		var ph := fposmod(thorns_now + j * 977.0, RIPPLE_CYCLE_MS) / RIPPLE_CYCLE_MS
		var cycle := int(floor((thorns_now + j * 977.0) / RIPPLE_CYCLE_MS))
		var key: String = RIPPLE_KEYS[(j + cycle) % 2] if (j + cycle) % 5 != 4 else RIPPLE_KEYS[2]
		var x := from_x + (to_x - from_x) * (j + 0.5) / n + sin(cycle * 1.7 + j) * 30.0
		var a := sin(ph * PI) * 0.75
		FxArt.draw_at(self, key, "base_center", Vector2(x, G + 22.0), RIPPLE_SCALE * lerpf(0.8, 1.15, ph), Color(1, 1, 1, a))


## 墨鉤：上面的環（ring_center）對齊鉤點；環下面接 0 到幾節鏈（hook_chain 一節一節接），最後是鉤。
## 鏈子＋鉤往下畫的長度不超過地面上方 HOOK_GROUND_GAP（之前是 hook.webp 只有一個環、沒有鏈）
const HOOK_SCALE := 0.34
const HOOK_GROUND_GAP := 16.0


## 回傳要畫幾節鏈、鉤底的 y（世界座標）
static func hook_layout(m: Dictionary, hook_y: float) -> Dictionary:
	var ring: Dictionary = m.get("hook_ring", {})
	var tip: Dictionary = m.get("hook_tip", {})
	var chain: Dictionary = m.get("hook_chain", {})
	var k := HOOK_SCALE
	var chain_top := hook_y + (float(ring.get("chain_y", 0)) - _v2(ring, "ring_center").y) * k
	var tip_len := (float(tip.get("bottom_y", 0)) - float(tip.get("chain_y", 0))) * k
	var link_px := float(chain.get("chain_tile", 224)) / 2.0 * k
	var room := G - HOOK_GROUND_GAP - chain_top - tip_len
	var links := maxi(0, int(floor(room / link_px)))
	return {"links": links, "chain_top": chain_top, "bottom": chain_top + links * link_px + tip_len}


func _draw_hook_art(at: Vector2) -> void:
	if not (mech.has("hook_ring") and mech.has("hook_tip") and mech.has("hook_chain")):
		return
	var k := HOOK_SCALE
	var ring: Dictionary = mech_meta.hook_ring
	var chain: Dictionary = mech_meta.hook_chain
	var tip: Dictionary = mech_meta.hook_tip
	var lay := hook_layout(mech_meta, at.y)
	var rc := _v2(ring, "ring_center")
	var axis := at.x + (float(ring.chain_x) - rc.x) * k
	var ring_tex: Texture2D = mech.hook_ring
	var y := float(lay.chain_top)
	var tile := float(chain.chain_tile)
	var tex: Texture2D = mech.hook_chain
	for j in int(lay.links):
		var src := Rect2(0, (j % 2) * tile / 2.0, float(chain.w), tile / 2.0)
		draw_texture_rect_region(tex, Rect2(axis - float(chain.chain_x) * k, y, float(chain.w) * k, tile / 2.0 * k), src)
		y += tile / 2.0 * k
	var tip_tex: Texture2D = mech.hook_tip
	draw_texture_rect(tip_tex, Rect2(axis - float(tip.chain_x) * k, y - float(tip.chain_y) * k, tip_tex.get_width() * k, tip_tex.get_height() * k), false)
	# 環最後畫，蓋住第一節鏈的接頭
	draw_texture_rect(ring_tex, Rect2(at - rc * k, Vector2(ring_tex.get_width(), ring_tex.get_height()) * k), false)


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


## 流沙：寬版流沙圖照寬度等比縮到流沙區（左右各多 30 px），沙帶中線（mid_y）對齊地面；不壓扁：
## 沙帶高度至少 QUICKSAND_MIN_BAND（窄的流沙區寧可兩端多畫一點）。深流沙壓暗。上面飄幾撮沙粒（terrain_sand_*）
const QUICKSAND_MIN_BAND := 52.0
const QUICKSAND_TINT := Color(1.0, 0.97, 0.92)
const QUICKSAND_DEEP_TINT := Color(0.8, 0.7, 0.6)
const SAND_KEYS := ["terrain_sand_1", "terrain_sand_2", "terrain_sand_3"]
const SAND_CYCLE_MS := 1900.0


## 回傳 {k, pos}：流沙圖的縮放和左上角
static func quicksand_layout(m: Dictionary, from_x: float, w: float) -> Dictionary:
	var band := _v2(m, "band_x")
	var band_w := maxf(1.0, band.y - band.x)
	var band_h := maxf(1.0, 2.0 * (float(m.get("mid_y", 0)) - float(m.get("top_y", 0))))
	var k := FxArt.fit_scale(maxf((w + 60.0) / band_w, QUICKSAND_MIN_BAND / band_h))
	var center := from_x + w / 2.0
	return {"k": k, "pos": Vector2(center - (band.x + band_w / 2.0) * k, G + 6.0 - float(m.get("mid_y", 0)) * k)}


func _draw_quicksand_art(from_x: float, w: float, deep: bool) -> void:
	if not mech.has("quicksand_wide"):
		return
	var m: Dictionary = mech_meta.quicksand_wide
	var tex: Texture2D = mech.quicksand_wide
	var lay := quicksand_layout(m, from_x, w)
	var tint := QUICKSAND_DEEP_TINT if deep else QUICKSAND_TINT
	draw_texture_rect(tex, Rect2(lay.pos, Vector2(tex.get_width(), tex.get_height()) * float(lay.k)), false, tint)
	var n := maxi(2, int(w / 140.0))
	for j in n:
		var t := thorns_now + j * 733.0
		var ph := fposmod(t, SAND_CYCLE_MS) / SAND_CYCLE_MS
		var cycle := int(floor(t / SAND_CYCLE_MS))
		var x := from_x + w * (j + 0.5) / n + sin(cycle * 2.3 + j) * 24.0 + ph * 18.0
		var a := sin(ph * PI) * 0.6
		FxArt.draw_at(self, SAND_KEYS[(j + cycle) % 3], "base_center", Vector2(x, G + 4.0 - ph * 14.0), 0.14, Color(tint, a), (j + cycle) % 2 == 0)


## 石塊和裂牆：整張直立圖畫一次（不再一段段疊）。
## 裂牆（crack_wall_tall）以高度對齊：石柱本體（body_x）置中對碰撞方塊，圖案高 = 方塊高，寬照比例（約 68 px，藤蔓再往外伸一點）。
## 蓮花石台（lotus_block_tall）寬對齊石台寬（+8 px）、高對齊石台高；縱橫差在 ±7% 以內直接縮，超過就裁掉圖的下緣（或兩側），不再壓
const BLOCK_STRETCH_MAX := 0.07


## 回傳 {src, dst}：要取的原圖範圍和畫在世界上的範圍
static func block_layout(m: Dictionary, crack: bool, rect: Rect2) -> Dictionary:
	var body := _v2(m, "body_x")
	var top := float(m.get("top_y", 0))
	var ground := float(m.get("ground_y", 0))
	var src_h := ground - top
	if crack:
		var k := FxArt.fit_scale(rect.size.y / src_h)
		var cx := rect.get_center().x - ((body.x + body.y) / 2.0) * k
		return {"src": Rect2(0, top, float(m.w), src_h), "dst": Rect2(cx, rect.position.y, float(m.w) * k, rect.size.y)}
	var dst := Rect2(rect.position.x - 4.0, rect.position.y, rect.size.x + 8.0, rect.size.y)
	var src_w := body.y - body.x
	var sx := dst.size.x / src_w
	var sy := dst.size.y / src_h
	var ratio := sy / sx
	var src := Rect2(body.x, top, src_w, src_h)
	if ratio < 1.0 - BLOCK_STRETCH_MAX:
		# 圖太高：縱向縮到差 7%，多的從下緣裁掉
		sy = sx * (1.0 - BLOCK_STRETCH_MAX)
		src.size.y = dst.size.y / sy
	elif ratio > 1.0 + BLOCK_STRETCH_MAX:
		# 圖太寬：橫向照縱向的比例，左右各裁一半
		sx = sy / (1.0 + BLOCK_STRETCH_MAX)
		var keep := dst.size.x / sx
		src.position.x += (src_w - keep) / 2.0
		src.size.x = keep
	return {"src": src, "dst": dst}


func _draw_block_art(key: String, rect: Rect2) -> void:
	if not mech.has(key):
		return
	var lay := block_layout(mech_meta[key], key == "crack_wall_tall", rect)
	draw_texture_rect_region(mech[key], lay.dst, lay.src)
