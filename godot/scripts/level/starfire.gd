class_name Starfire
extends Node2D
## 星火：從燈籠射出的一小團光。圖是美術部的星芒（assets/fx/star_spark.webp，尾巴在左、朝右飛），
## 相加混色；燈光偏琥珀，亮度由 Lighting.starfire_energy 依附近的燈臺和提燈減光（任務 #9）。

const SPARK_SCALE := 0.18
const TINT := Color(1.0, 0.78, 0.5)
## 飛行方向：1 朝右、-1 朝左（朝左時圖水平翻轉，尾巴拖在後面）
var dir := 1.0
var light: PointLight2D


func _ready() -> void:
	material = FxArt.additive_material()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	light = PointLight2D.new()
	light.texture = LightTexture.radial()
	light.texture_scale = Lighting.STARFIRE_SCALE
	light.color = Lighting.STARFIRE_COLOR
	light.energy = Lighting.STARFIRE_ENERGY
	add_child(light)


func _draw() -> void:
	# 星芒原圖偏黃綠，夜色（CanvasModulate 偏藍）壓上去會更綠，往琥珀推一點
	FxArt.draw_at(self, "star_spark", "hot_spot", Vector2.ZERO, SPARK_SCALE, TINT, dir < 0.0)
