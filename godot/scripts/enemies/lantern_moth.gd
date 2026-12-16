class_name LanternMoth
extends Node2D
## 提燈蛾：撲向舉起的燈，不舉燈時在原地繞圈。

var home := Vector2.ZERO
var health := 12
var _t := 0.0


func setup(at: Vector2) -> void:
	home = at
	position = at
	health = NightOne.MOTH.health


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


func _draw() -> void:
	if not alive():
		return
	var flap := absf(sin(_t / 70.0))
	var wing := Color(0.86, 0.82, 0.68, 0.85)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(-20, -12 * flap - 2), Vector2(-16, 8)]), wing)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(20, -12 * flap - 2), Vector2(16, 8)]), wing)
	draw_circle(Vector2.ZERO, 5.0, Color(0.35, 0.3, 0.25))
	draw_circle(Vector2(0, 4), 3.0, Color(1.0, 0.85, 0.5, 0.9))
