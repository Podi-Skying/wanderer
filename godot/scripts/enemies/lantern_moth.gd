class_name LanternMoth
extends Node2D
## 提燈蛾：撲向舉起的燈，不舉燈時在原地繞圈。

## ChatGPT 畫的六格振翅（朝右），有就用，沒有照舊用程式畫
const FLAP_PATH := "res://assets/enemies/lantern-moth-flap.png"
const FLAP_FRAMES := 6
const FLAP_SCALE := 0.42
const FLAP_MS := 60.0
static var _flap: Texture2D = null
var _face := 1.0

var home := Vector2.ZERO
var health := 12
var _t := 0.0
## 受擊閃紅、死掉的時間（墜落動畫）
var hit_flash_until := 0.0
var died_at := -1.0
var _fall_from := Vector2.ZERO


func setup(at: Vector2) -> void:
	home = at
	position = at
	health = Night.MOTH.health


func alive() -> bool:
	return health > 0


## 被打中：扣血、閃一下；打死就開始墜落
func damage(amount: int, now: float) -> bool:
	if not alive():
		return false
	health -= amount
	hit_flash_until = now + 90.0
	if health <= 0:
		died_at = now
		_fall_from = position
	return health <= 0


## 死了以後每格叫這個；墜落播完就藏起來，回傳還在不在播
func tick_dead(now: float) -> bool:
	_t = now
	if not visible:
		return false
	if died_at < 0.0:
		visible = false
		return false
	var d := EnemyFx.moth_death(now - died_at)
	if d.done:
		visible = false
		return false
	position = _fall_from + Vector2(sin(float(d.spin)) * 10.0, float(d.drop))
	modulate = Color(0.85, 0.8, 0.75, float(d.alpha))
	queue_redraw()
	return true


func tick(now: float, delta_ms: float, player: Player) -> void:
	if not alive():
		return
	_t = now
	var before := position.x
	position = EnemyBrain.step_moth(position, home, player.lantern_point(), player.raised, delta_ms, now)
	if absf(position.x - before) > 0.05:
		_face = signf(position.x - before)
	modulate = Color(1.0, 0.55, 0.5) if now < hit_flash_until else Color.WHITE
	queue_redraw()


func hurt_box() -> Rect2:
	return Rect2(position.x - 18, position.y - 14, 36, 28)


## 拍翅：前翅後翅一起往上收再展開，翅膀上有一顆眼紋；身體有節，觸角跟著晃，肚子透出燈光
func _draw() -> void:
	if _flap == null and ResourceLoader.exists(FLAP_PATH):
		_flap = load(FLAP_PATH)
	if not alive():
		_draw_falling()
		return
	if _flap != null:
		var fw := float(_flap.get_width()) / FLAP_FRAMES
		var fh := float(_flap.get_height())
		var frame := int(_t / FLAP_MS) % FLAP_FRAMES
		var lift := sin(_t / 110.0) * 2.5
		draw_circle(Vector2(0, 8), 18.0, Color(1.0, 0.8, 0.45, 0.14 + 0.06 * sin(_t / 120.0)))
		draw_set_transform(Vector2(0, lift), 0.0, Vector2(_face, 1.0))
		var size := Vector2(fw, fh) * FLAP_SCALE
		draw_texture_rect_region(_flap, Rect2(-size / 2.0, size), Rect2(frame * fw, 0, fw, fh))
		draw_set_transform(Vector2.ZERO)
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


## 墜落：翅膀停在收起那一格、一邊打轉一邊掉，燈光一閃就熄；碎掉的鱗粉往下飄
func _draw_falling() -> void:
	if died_at < 0.0:
		return
	var since := _t - died_at
	var d := EnemyFx.moth_death(since)
	if float(d.burst) > 0.0:
		draw_circle(Vector2.ZERO, 30.0 * (1.0 - float(d.burst)) + 10.0, Color(1.0, 0.85, 0.5, 0.5 * float(d.burst)))
	for bit in EnemyFx.debris(int(_fall_from.x) % 53, 6, since, 40.0, 30.0, EnemyFx.MOTH_DEATH_MS):
		var at: Vector2 = bit.pos + Vector2(0, -float(d.drop) * 0.6 + 30.0)
		draw_circle(at, 2.0, Color(1.0, 0.82, 0.5, float(bit.alpha) * 0.8))
	draw_set_transform(Vector2.ZERO, float(d.spin), Vector2(_face, 1.0))
	if _flap != null:
		var fw := float(_flap.get_width()) / FLAP_FRAMES
		var fh := float(_flap.get_height())
		var size := Vector2(fw, fh) * FLAP_SCALE
		draw_texture_rect_region(_flap, Rect2(-size / 2.0, size), Rect2(0, 0, fw, fh))
	else:
		for k in 3:
			draw_circle(Vector2(0, -3 + k * 4.0), 3.6 - k * 0.6, Color(0.32, 0.27, 0.22))
		for side: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(side * 2, -3), Vector2(side * 8, -12), Vector2(side * 9, 4)]), Color(0.7, 0.62, 0.48, 0.9))
	draw_set_transform(Vector2.ZERO)
