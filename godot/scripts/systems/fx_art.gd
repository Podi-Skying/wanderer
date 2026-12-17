class_name FxArt
extends RefCounted
## 特效、荊棘、石門的美術圖（美術部切好的 assets/fx/fx.json、assets/environment/gate/gate.json）。
## 各處都用 FxArt.draw 畫：圖上的錨點（原圖像素）對到世界上的一點，縮放不超過 1（不准放大顯示）。
## 相加混色的特效畫在 FxLayer（additive 材質的子節點）上。

const FX_DIR := "res://assets/fx/"
const GATE_DIR := "res://assets/environment/gate/"
## 縮小到這個比例以下的圖開 mipmap 取樣，不然會閃爍、鋸齒
const MIPMAP_BELOW := 0.5

static var _meta: Dictionary = {}
static var _tex: Dictionary = {}
static var _loaded := false


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for dir in [FX_DIR, GATE_DIR]:
		var json_path: String = dir + ("fx.json" if dir == FX_DIR else "gate.json")
		if not FileAccess.file_exists(json_path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
		if not (parsed is Dictionary):
			continue
		for key in parsed:
			_meta[key] = parsed[key]
			var png: String = dir + key + ".png"
			if ResourceLoader.exists(png):
				_tex[key] = load(png)


static func has(key: String) -> bool:
	_ensure()
	return _tex.has(key)


static func meta(key: String) -> Dictionary:
	_ensure()
	return _meta.get(key, {})


static func texture(key: String) -> Texture2D:
	_ensure()
	return _tex.get(key, null)


## 圖上的錨點（原圖像素），例如 "hot_spot"、"base_center"、"rock_center"；沒有這個欄位就用圖中心
static func anchor(key: String, field: String = "center") -> Vector2:
	var m := meta(key)
	var v: Variant = m.get(field, m.get("center", [0, 0]))
	if v is Array and v.size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return Vector2(float(m.get("w", 0)) / 2.0, float(m.get("h", 0)) / 2.0)


## 顯示縮放：不超過原圖（1 倍），也不小於 0
static func fit_scale(want: float) -> float:
	return clampf(want, 0.0, 1.0)


## 圖在畫面上的大小（已套用不放大的限制）
static func display_size(key: String, want_scale: float) -> Vector2:
	var m := meta(key)
	return Vector2(float(m.get("w", 0)), float(m.get("h", 0))) * fit_scale(want_scale)


## 把圖的錨點畫在 at（ci 的本地座標）。flip 水平翻轉、rot 旋轉（弧度）、color 是 modulate（含透明度）
static func draw(ci: CanvasItem, key: String, anchor_px: Vector2, at: Vector2, scale_k: float,
		color: Color = Color.WHITE, flip: bool = false, rot: float = 0.0) -> void:
	var tex := texture(key)
	if tex == null or color.a <= 0.0:
		return
	var k := fit_scale(scale_k)
	if k <= 0.0:
		return
	ci.draw_set_transform(at, rot, Vector2(-k if flip else k, k))
	ci.draw_texture(tex, -anchor_px, color)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## 同 draw，錨點用 json 裡的欄位名
static func draw_at(ci: CanvasItem, key: String, field: String, at: Vector2, scale_k: float,
		color: Color = Color.WHITE, flip: bool = false, rot: float = 0.0) -> void:
	draw(ci, key, anchor(key, field), at, scale_k, color, flip, rot)


## 只畫圖上的一塊（原圖像素 src），那一塊的中心放在 at：碎石、稻草碎片這種「一張圖裡切出單顆」的粒子用。
## 縮放一樣不超過 1 倍
static func draw_region(ci: CanvasItem, key: String, src: Rect2, at: Vector2, scale_k: float,
		color: Color = Color.WHITE, flip: bool = false, rot: float = 0.0) -> void:
	var tex := texture(key)
	if tex == null or color.a <= 0.0:
		return
	var k := fit_scale(scale_k)
	if k <= 0.0:
		return
	ci.draw_set_transform(at, rot, Vector2(-k if flip else k, k))
	ci.draw_texture_rect_region(tex, Rect2(-src.size / 2.0, src.size), src, color)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## 圖上 json 的「pieces」框列表（技術美術之後可以把碎石、碎片的框寫進 fx.json），沒有就回傳空的
static func pieces(key: String) -> Array:
	var out: Array = []
	var list: Variant = meta(key).get("pieces", [])
	if not (list is Array):
		return out
	for item in list:
		var box: Variant = item.get("box", item) if item is Dictionary else item
		if box is Array and box.size() >= 4:
			out.append({"rect": Rect2(float(box[0]), float(box[1]), float(box[2]), float(box[3])),
				"kind": String(item.get("kind", "")) if item is Dictionary else ""})
	return out


static func additive_material() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return mat


## 加一個畫特效的子節點：painter(layer) 在 layer 上畫；additive 時用相加混色
static func add_layer(parent: Node, painter: Callable, additive: bool, z: int = 0) -> FxLayer:
	var layer := FxLayer.new()
	layer.painter = painter
	if additive:
		layer.material = additive_material()
	layer.z_index = z
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(layer)
	return layer
