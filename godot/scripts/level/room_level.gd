class_name RoomLevel
extends Node2D
## 依房間資料（RoomMap）蓋出地形：實心地形（層 1）、單向平台（層 2，從下面跳得上去、下＋跳穿下去）。
## 圖全部用現有的地形圖（assets/environment/<art_set>/，沒有就用霧林那組），不用程式畫的幾何圖形：
##   實心地形 → 上緣鋪石塊（stone_mid，兩端露出來的邊用 stone_left／stone_right），下面一列一列鋪石塊的岩體段，越下面越暗；
##              都裁在地形的矩形裡（不畫出界，牆和地面不互相蓋）
##   單向平台 → 木棧板 plank_mid 一片一片接（最後一片裁切，不拉長）
## 全城切片多的東西（也都是現有的圖）：
##   機關：裂牆 → crack_wall_tall；頭目門 → lotus_block_tall；鐵柵、活門 → plank_mid 一排（直的鐵柵整排轉 90°），壓暗偏鐵色
##   危險區：荊棘、坑底 → thorns_up_tile 一片一片接；深流沙 → quicksand_wide；積水 → ink_pool
##   燈臺 → 這組地形圖的 lamp_lit，加一盞小燈（不疊到過亮）

const FOREST_DIR := "res://assets/environment/forest/"
const GROUND_K := 0.8
const LEDGE_K := 0.6
## 岩體：stone_mid 去掉上面 30%（苔和地面那一層），一列疊上一列 40%
const FILL_SKIP := 0.3
const FILL_STEP := 0.55
## 岩體越下面越暗（最亮 0.58，和 NightLevel 的地面岩體一樣，不過亮）
const SHADE_TOP := 0.58
const SHADE_MIN := 0.36
const SHADE_PER_ROW := 0.03

const MECH_DIR := "res://assets/environment/mechanisms/"
const LAMP_K := 0.45
const LAMP_ENERGY := 0.5
const THORN_K := 0.12
const GRATE_TINT := Color(0.62, 0.62, 0.68)
const SAND_TINT := Color(0.8, 0.7, 0.6)

var map: RoomMap
var art := {}
var art_meta := {}
var mech_art := {}
var mech_meta := {}
## 機關的碰撞體：{id: StaticBody2D}；打開了就拿掉
var mech_bodies := {}
var opened := {}
## 夜晚模式（第三夜進城）：燈臺一開始是暗的，主角點了才亮（light_lamp）；房間灰盒、全城切片照舊一直亮著
var night_lamps := false
var lit_lamps := {}
## 燈臺的燈光：{燈臺 id: PointLight2D}
var lamp_lights := {}


func setup(m: RoomMap) -> void:
	map = m


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_load_art()
	for s in map.all_solids():
		_add_body(s, 1, false)
	for l in map.all_ledges():
		_add_body(l, 2, true)
	for m in map.all_mechs():
		mech_bodies[String(m.id)] = _add_body(m.rect, 1, false)
	for lamp in map.all_lamps():
		_add_lamp_light(lamp)


func is_open(id: String) -> bool:
	return opened.has(id)


func open_mech(id: String) -> void:
	if opened.has(id):
		return
	opened[id] = true
	if mech_bodies.has(id):
		(mech_bodies[id] as Node).queue_free()
		mech_bodies.erase(id)
	queue_redraw()


func _add_lamp_light(lamp: Dictionary) -> void:
	if not art_meta.has("lamp_lit"):
		return
	var light := PointLight2D.new()
	light.texture = LightTexture.radial()
	light.color = Color(1.0, 0.82, 0.55)
	light.energy = LAMP_ENERGY
	light.texture_scale = 1.6
	light.position = lamp_glow_point(art_meta.lamp_lit, lamp.pos)
	light.enabled = not night_lamps
	add_child(light)
	lamp_lights[String(lamp.id)] = light


func light_lamp(id: String) -> void:
	lit_lamps[id] = true
	if lamp_lights.has(id):
		(lamp_lights[id] as PointLight2D).enabled = true
	queue_redraw()


## 燈臺燈頭在世界上的位置（id 找不到就回傳 NAN 向量）
func lamp_glow(id: String) -> Vector2:
	for lamp in map.all_lamps():
		if String(lamp.id) == id and art_meta.has("lamp_lit"):
			return lamp_glow_point(art_meta.lamp_lit, lamp.pos)
	return Vector2(NAN, NAN)


static func lamp_glow_point(meta: Dictionary, base: Vector2) -> Vector2:
	var glow: Array = meta.get("glow", [meta.get("base_x", 0), 0])
	return base + Vector2(float(glow[0]) - float(meta.base_x), float(glow[1]) - float(meta.base_y)) * LAMP_K


func _load_art() -> void:
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOREST_DIR + "forest.json"))
	if meta is Dictionary:
		for key in meta:
			art_meta[key] = meta[key]
			art[key] = load(FOREST_DIR + key + ".webp")
	var mm := NightLevel.read_mech_meta()
	for key in mm:
		if ResourceLoader.exists(MECH_DIR + key + ".webp"):
			mech_meta[key] = mm[key]
			mech_art[key] = load(MECH_DIR + key + ".webp")
	if map.art_set == "":
		return
	var dir := "res://assets/environment/%s/" % map.art_set
	var path := dir + map.art_set + ".json"
	if not FileAccess.file_exists(path):
		return
	var extra: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not extra is Dictionary:
		return
	for key in extra:
		if ResourceLoader.exists(dir + key + ".webp"):
			art_meta[key] = extra[key]
			art[key] = load(dir + key + ".webp")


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


func _draw() -> void:
	if map == null or not art.has("stone_mid"):
		return
	for s in map.all_solids():
		_draw_solid(s)
	for l in map.all_ledges():
		_draw_ledge(l)
	for h in map.all_hazards():
		_draw_hazard(h)
	for m in map.all_mechs():
		if not opened.has(String(m.id)):
			_draw_mech(m)
	for lamp in map.all_lamps():
		_draw_lamp(lamp)


## 岩體每一列：[y, 高, 亮度]（裁在矩形裡；純計算，測試用）
static func fill_rows(rect: Rect2, tile_h: float) -> Array:
	var out: Array = []
	var y := rect.position.y
	var r := 0
	while y < rect.end.y - 0.5:
		var h := minf(tile_h, rect.end.y - y)
		out.append([y, h, maxf(SHADE_MIN, SHADE_TOP - SHADE_PER_ROW * r)])
		y += tile_h * FILL_STEP
		r += 1
	return out


## 一列橫著鋪：[x, 寬, 來源 x 起點] 的片段（每片疊 10 px 蓋接縫，最後一片裁切）
static func row_pieces(from_x: float, to_x: float, piece_w: float, shift: float) -> Array:
	var out: Array = []
	var x := from_x - shift
	while x < to_x - 0.5:
		var a := maxf(x, from_x)
		var b := minf(x + piece_w, to_x)
		if b > a:
			out.append([a, b - a, a - x])
		x += piece_w - 10.0
	return out


func _draw_solid(rect: Rect2) -> void:
	var m: Dictionary = art_meta.stone_mid
	var k := GROUND_K
	var mid_w := float(m.w) * k
	var src_y := float(m.h) * FILL_SKIP
	var tile_h := (float(m.h) - src_y) * k
	var rows := fill_rows(rect, tile_h)
	# 從最下面一列往上畫：上一列蓋住下一列筆直的上緣
	for i in range(rows.size() - 1, -1, -1):
		var row: Array = rows[i]
		var y: float = row[0]
		var h: float = row[1]
		var shade: float = row[2]
		var tint := Color(shade, shade, shade * 1.05)
		var shift := mid_w * 0.37 if i % 2 == 1 else 0.0
		for piece in row_pieces(rect.position.x, rect.end.x, mid_w, shift):
			draw_texture_rect_region(art.stone_mid, Rect2(piece[0], y, piece[1], h),
				Rect2(float(piece[2]) / k, src_y, float(piece[1]) / k, h / k), tint)
	# 上緣（可以站的面）：stone_mid 整片的上半段，裁在矩形裡
	var top_h := minf(float(m.h) * k * 0.5, rect.size.y)
	var surf := float(m.surface_y) * k
	for piece in row_pieces(rect.position.x, rect.end.x, mid_w, 0.0):
		draw_texture_rect_region(art.stone_mid, Rect2(piece[0], rect.position.y, piece[1], top_h),
			Rect2(float(piece[2]) / k, surf / k, float(piece[1]) / k, top_h / k), Color(0.86, 0.86, 0.88))


func _draw_ledge(rect: Rect2) -> void:
	var key := "plank_mid"
	if not art_meta.has(key):
		return
	var m: Dictionary = art_meta[key]
	var k := LEDGE_K
	var w := float(m.w) * k
	var h := float(m.h) * k
	var top := rect.position.y - float(m.surface_y) * k
	for piece in row_pieces(rect.position.x, rect.end.x, w, 0.0):
		draw_texture_rect_region(art[key], Rect2(piece[0], top, piece[1], h), Rect2(float(piece[2]) / k, 0.0, float(piece[1]) / k, float(m.h)))


## ---- 全城切片：機關、危險區、燈臺 ----

func _draw_mech(m: Dictionary) -> void:
	var r: Rect2 = m.rect
	match String(m.kind):
		"crack", "boss_door":
			var key := "crack_wall_tall" if String(m.kind) == "crack" else "lotus_block_tall"
			if mech_art.has(key):
				var lay := NightLevel.block_layout(mech_meta[key], key == "crack_wall_tall", r)
				draw_texture_rect_region(mech_art[key], lay.dst, lay.src)
		"grate", "hatch":
			if r.size.x >= r.size.y:
				_draw_plank_row(r.position, r.size.x, r.size.y, 0.0)
			else:
				# 直的鐵柵：整排轉 90°（左上角放在方塊右上角，往下鋪）
				_draw_plank_row(Vector2(r.end.x, r.position.y), r.size.y, r.size.x, PI / 2.0)


## 木棧板一排（鐵柵、活門）：長 length、厚 thick，鋪在 origin 起、旋轉 rot；壓暗偏鐵色
func _draw_plank_row(origin: Vector2, length: float, thick: float, rot: float) -> void:
	if not art_meta.has("plank_mid"):
		return
	var m: Dictionary = art_meta.plank_mid
	var k := thick / float(m.h)
	var w := float(m.w) * k
	draw_set_transform(origin, rot, Vector2.ONE)
	for piece in row_pieces(0.0, length, w, 0.0):
		draw_texture_rect_region(art.plank_mid, Rect2(piece[0], 0.0, piece[1], thick),
			Rect2(float(piece[2]) / k, 0.0, float(piece[1]) / k, float(m.h)), GRATE_TINT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_hazard(h: Dictionary) -> void:
	var r: Rect2 = h.rect
	match String(h.kind):
		"spikes", "pit":
			_draw_thorn_row(r.position.x, r.end.x, r.end.y)
		"deep_sand":
			_draw_sand(r)
		"water":
			_draw_water(r)


## 荊棘一排：thorns_up_tile 左右可以無縫接，一片一片接（最後一片裁切），地面線對齊 base_y
func _draw_thorn_row(from_x: float, to_x: float, base_y: float) -> void:
	var tex := FxArt.texture("thorns_up_tile")
	if tex == null:
		return
	var m := FxArt.meta("thorns_up_tile")
	var k := THORN_K
	var w := float(m.w) * k
	var top := base_y - float(m.ground_y) * k
	for piece in row_pieces(from_x, to_x, w, 0.0):
		draw_texture_rect_region(tex, Rect2(piece[0], top, piece[1], float(m.h) * k),
			Rect2(float(piece[2]) / k, 0.0, float(piece[1]) / k, float(m.h)))


## 深流沙：quicksand_wide 的沙帶（band_x）對齊危險區寬＋60，沙面中線對齊地面
static func sand_layout(m: Dictionary, r: Rect2) -> Dictionary:
	var band: Array = m.get("band_x", [0, m.w])
	var band_w := maxf(1.0, float(band[1]) - float(band[0]))
	var k := FxArt.fit_scale((r.size.x + 60.0) / band_w)
	var center := r.get_center().x
	return {"k": k, "pos": Vector2(center - (float(band[0]) + band_w / 2.0) * k, r.end.y + 6.0 - float(m.get("mid_y", 0)) * k)}


func _draw_sand(r: Rect2) -> void:
	if not mech_art.has("quicksand_wide"):
		return
	var tex: Texture2D = mech_art.quicksand_wide
	var lay := sand_layout(mech_meta.quicksand_wide, r)
	draw_texture_rect(tex, Rect2(lay.pos, Vector2(tex.get_width(), tex.get_height()) * float(lay.k)), false, SAND_TINT)


## 積水：ink_pool 的水寬（water_x）對齊危險區寬，水面對齊危險區頂
static func water_layout(m: Dictionary, r: Rect2) -> Dictionary:
	var water: Array = m.get("water_x", [0, m.w])
	var k := FxArt.fit_scale(r.size.x / maxf(1.0, float(water[1]) - float(water[0])))
	return {"k": k, "pos": Vector2(r.position.x - float(water[0]) * k, r.position.y - float(m.get("surface_y", 0)) * k)}


func _draw_water(r: Rect2) -> void:
	if not mech_art.has("ink_pool"):
		return
	var tex: Texture2D = mech_art.ink_pool
	var lay := water_layout(mech_meta.ink_pool, r)
	draw_texture_rect(tex, Rect2(lay.pos, Vector2(tex.get_width(), tex.get_height()) * float(lay.k)), false)


func _draw_lamp(lamp: Dictionary) -> void:
	if not art_meta.has("lamp_lit"):
		return
	var key := "lamp_unlit" if night_lamps and not lit_lamps.has(String(lamp.id)) and art_meta.has("lamp_unlit") else "lamp_lit"
	var meta: Dictionary = art_meta[key]
	var base: Vector2 = lamp.pos
	var size := Vector2(float(meta.w), float(meta.h)) * LAMP_K
	draw_texture_rect(art[key], Rect2(base - Vector2(float(meta.base_x), float(meta.base_y)) * LAMP_K + Vector2(0.0, 4.0), size), false)
