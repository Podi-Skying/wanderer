class_name RoomLevel
extends Node2D
## 依房間資料（RoomMap）蓋出地形：實心地形（層 1）、單向平台（層 2，從下面跳得上去、下＋跳穿下去）。
## 圖全部用現有的地形圖（assets/environment/<art_set>/，沒有就用霧林那組），不用程式畫的幾何圖形：
##   實心地形 → 上緣鋪石塊（stone_mid，兩端露出來的邊用 stone_left／stone_right），下面一列一列鋪石塊的岩體段，越下面越暗；
##              都裁在地形的矩形裡（不畫出界，牆和地面不互相蓋）
##   單向平台 → 木棧板 plank_mid 一片一片接（最後一片裁切，不拉長）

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

var map: RoomMap
var art := {}
var art_meta := {}


func setup(m: RoomMap) -> void:
	map = m


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_load_art()
	for s in map.all_solids():
		_add_body(s, 1, false)
	for l in map.all_ledges():
		_add_body(l, 2, true)


func _load_art() -> void:
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOREST_DIR + "forest.json"))
	if meta is Dictionary:
		for key in meta:
			art_meta[key] = meta[key]
			art[key] = load(FOREST_DIR + key + ".webp")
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
