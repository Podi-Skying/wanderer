class_name Starfire
extends Node2D
## 星火：從燈籠射出的一小團光。

func _ready() -> void:
	var light := PointLight2D.new()
	light.texture = LightTexture.radial()
	light.texture_scale = 0.5
	light.color = Color(1.0, 0.85, 0.55)
	add_child(light)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 9.0, Color(1.0, 0.85, 0.5, 0.9))
	draw_circle(Vector2.ZERO, 4.0, Color(1, 1, 0.9))
