class_name LanternMoth
extends Node2D
## 提燈蛾：撲向舉起的燈，不舉燈時在原地繞圈。

## ChatGPT 畫的六格振翅（朝右）
const FLAP_PATH := "res://assets/enemies/lantern-moth-flap.webp"
const FLAP_FRAMES := 6
const FLAP_SCALE := 0.42
const FLAP_MS := 60.0
static var _flap: Texture2D = null
var _face := 1.0
## 燈蛾粉（assets/fx/moth_dust.webp）
const DUST_SCALE := 0.22
var glow_layer: FxLayer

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
	HitFlash.set_amount(self, HitFlash.amount(now, hit_flash_until))
	queue_redraw()
	glow_layer.queue_redraw()
	return true


func tick(now: float, delta_ms: float, player: Player) -> void:
	if not alive():
		return
	_t = now
	var before := position.x
	position = EnemyBrain.step_moth(position, home, player.lantern_point(), player.raised, delta_ms, now)
	if absf(position.x - before) > 0.05:
		_face = signf(position.x - before)
	modulate = Color.WHITE
	HitFlash.set_amount(self, HitFlash.amount(now, hit_flash_until))
	queue_redraw()
	glow_layer.queue_redraw()


func hurt_box() -> Rect2:
	return Rect2(position.x - 18, position.y - 14, 36, 28)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material = HitFlash.material()
	# 肚子透出的燈光和死掉時的鱗粉：相加混色，畫在蛾身後面
	glow_layer = FxArt.add_layer(self, _draw_glow, true)
	glow_layer.show_behind_parent = true


## 振翅：ChatGPT 畫的六格（朝右），往哪飛就翻向哪邊
func _draw() -> void:
	if _flap == null and ResourceLoader.exists(FLAP_PATH):
		_flap = load(FLAP_PATH)
	if _flap == null:
		return
	var fw := float(_flap.get_width()) / FLAP_FRAMES
	var fh := float(_flap.get_height())
	var size := Vector2(fw, fh) * FLAP_SCALE
	if not alive():
		# 墜落：翅膀停在收起那一格、一邊打轉一邊掉
		if died_at < 0.0:
			return
		var d := EnemyFx.moth_death(_t - died_at)
		draw_set_transform(Vector2.ZERO, float(d.spin), Vector2(_face, 1.0))
		draw_texture_rect_region(_flap, Rect2(-size / 2.0, size), Rect2(0, 0, fw, fh))
		draw_set_transform(Vector2.ZERO)
		return
	var frame := int(_t / FLAP_MS) % FLAP_FRAMES
	var lift := sin(_t / 110.0) * 2.5
	draw_set_transform(Vector2(0, lift), 0.0, Vector2(_face, 1.0))
	draw_texture_rect_region(_flap, Rect2(-size / 2.0, size), Rect2(frame * fw, 0, fw, fh))
	draw_set_transform(Vector2.ZERO)


## 活著：肚子一小團燈蛾粉的光，慢慢明暗；死掉：燈光一閃，鱗粉往下飄、淡出
func _draw_glow(layer: CanvasItem) -> void:
	if alive():
		FxArt.draw_at(layer, "moth_dust", "center", Vector2(0, 8), 0.1, Color(1, 1, 1, 0.35 + 0.15 * sin(_t / 120.0)))
		return
	if died_at < 0.0:
		return
	var since := _t - died_at
	var d := EnemyFx.moth_death(since)
	var t := clampf(since / EnemyFx.MOTH_DEATH_MS, 0.0, 1.0)
	# 墜落時節點本身往下掉，鱗粉落得比較慢：往上補回一點，看起來留在後面飄
	var at := Vector2(0, -float(d.drop) * 0.6 + 20.0 * t)
	FxArt.draw_at(layer, "moth_dust", "center", at, DUST_SCALE, Color(1, 1, 1, 0.9 * (1.0 - t) + 0.5 * float(d.burst)))
