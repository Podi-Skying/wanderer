class_name LanternMoth
extends Node2D
## 提燈蛾：撲向舉起的燈，不舉燈時在原地繞圈。

var home := Vector2.ZERO
var health := 12
var _t := 0.0


func setup(at: Vector2) -> void:
	home = at
	position = at
	health = Night.MOTH.health


func alive() -> bool:
	return health > 0


func tick(now: float, delta_ms: float, player: Player) -> void:
	if not alive():
		return
	_t = now
	position = EnemyBrain.step_moth(position, home, player.lantern_point(), player.raised, delta_ms, now)
	queue_redraw()


func hurt_box() -> Rect2:
	return Rect2(position.x - 18, position.y - 14, 36, 28)


## 拍翅：前翅後翅一起往上收再展開，翅膀上有一顆眼紋；身體有節，觸角跟著晃，肚子透出燈光
func _draw() -> void:
	if not alive():
		return
	var flap := 0.5 + 0.5 * sin(_t / 55.0)          # 0 收起，1 展開
	var bob := sin(_t / 55.0) * 2.5
	var o := Vector2(0, bob)
	draw_circle(o + Vector2(0, 4), 16.0, Color(1.0, 0.8, 0.45, 0.12))
	var fore := Color(0.82, 0.76, 0.6, 0.92)
	var hind := Color(0.7, 0.62, 0.48, 0.88)
	var vein := Color(0.45, 0.38, 0.28, 0.8)
	for side: float in [-1.0, 1.0]:
		var span := 0.35 + 0.65 * flap
		var tip := o + Vector2(side * 24.0 * span, -14.0 + 10.0 * (1.0 - flap))
		var back := o + Vector2(side * 20.0 * span, 2.0)
		var low := o + Vector2(side * 15.0 * span, 13.0)
		draw_colored_polygon(PackedVector2Array([o + Vector2(side * 2, 2), back, low, o + Vector2(side * 3, 9)]), hind)
		draw_colored_polygon(PackedVector2Array([o + Vector2(side * 2, -3), tip, back, o + Vector2(side * 3, 3)]), fore)
		draw_line(o + Vector2(side * 2, -1), tip, vein, 1.0)
		draw_line(o + Vector2(side * 2, 0), back, vein, 1.0)
		var spot := o + Vector2(side * 13.0 * span, -4.0 + 3.0 * (1.0 - flap))
		draw_circle(spot, 3.4 * span + 0.6, Color(0.3, 0.25, 0.2, 0.85))
		draw_circle(spot, 1.6 * span + 0.3, Color(1.0, 0.82, 0.45, 0.95))
		draw_line(o + Vector2(side * 1.5, -7), o + Vector2(side * (6.0 + 2.0 * flap), -15), Color(0.4, 0.34, 0.26), 1.2)
	for k in 3:
		draw_circle(o + Vector2(0, -3 + k * 4.0), 3.6 - k * 0.6, Color(0.32, 0.27, 0.22))
	draw_circle(o + Vector2(0, 6), 2.6, Color(1.0, 0.85, 0.5, 0.75 + 0.25 * sin(_t / 120.0)))
