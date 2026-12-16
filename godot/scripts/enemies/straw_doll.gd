class_name StrawDoll
extends Node2D
## 霧林草偶／霧殼草偶。行為在 EnemyBrain，這裡只負責移動、畫面與預警光。

const TEXTURE_PATH := "res://assets/enemies/straw-doll-side.png"
## 腳底中心在圖寬的 43%（鐮刀往右伸出去）
const PIVOT_X := 0.43
const LOOK_HEIGHT := 150.0

var brain: EnemyBrain
var home_left := 0.0
var home_right := 0.0
var size_scale := 1.0
var push_velocity := 0.0
var telegraph_until := 0.0
var telegraph_start := 0.0
var shell_progress := 0.0
var hit_flash_until := 0.0
var sprite: Sprite2D
var _now := 0.0
var texture_path := TEXTURE_PATH
var tint := Color.WHITE
var look_height := LOOK_HEIGHT


func setup(spawn: Dictionary) -> void:
	var arch: Dictionary = spawn.archetype if spawn.has("archetype") else Night.archetype(spawn.get("kind", "straw"))
	brain = EnemyBrain.new(arch)
	position = Vector2(spawn.x, Night.GROUND_TOP)
	home_left = spawn.home_left
	home_right = spawn.home_right
	size_scale = float(spawn.scale)
	texture_path = texture_for(str(arch.get("id", "")))
	# 還沒有自己圖的敵人先借草偶的圖，染上這一夜給的顏色
	var look: Dictionary = spawn.get("look", {})
	if texture_path == TEXTURE_PATH and look.has("tint"):
		tint = Color.hex((int(look.tint) << 8) | 0xff)
	if texture_path != TEXTURE_PATH:
		# 草偶圖的 150 對應資料裡的 160，自己的圖照同樣比例換算
		look_height = float(look.get("height", 160.0)) * LOOK_HEIGHT / 160.0


## 草偶的鐮刀往右伸，腳在 43%；其他敵人的圖去背後裁切，腳在正中間
func pivot_x() -> float:
	return PIVOT_X if texture_path == TEXTURE_PATH else 0.5


## 敵人有 ChatGPT 畫的側面圖（assets/enemies/<id>-side.png）就用，沒有就用草偶
static func texture_for(id: String) -> String:
	var path := "res://assets/enemies/%s-side.png" % id
	return path if id != "" and ResourceLoader.exists(path) else TEXTURE_PATH


func _ready() -> void:
	sprite = Sprite2D.new()
	var texture: Texture2D = load(texture_path)
	sprite.texture = texture
	sprite.centered = false
	var s := look_height / float(texture.get_height()) * size_scale
	sprite.scale = Vector2(s, s)
	sprite.offset = Vector2(-texture.get_width() * pivot_x(), -texture.get_height() * 0.99)
	sprite.modulate = tint
	if brain.arch.shelled:
		sprite.modulate = tint * Color8(0x9f, 0xb0, 0xb4)
	add_child(sprite)


func alive() -> bool:
	return brain.mode != "dead"


func hurt_box() -> Rect2:
	var w := 70.0 * size_scale
	var h := look_height * size_scale * 0.9
	return Rect2(position.x - w / 2.0, position.y - h, w, h)


func tick(now: float, delta_ms: float, player: Player) -> Array:
	_now = now
	if not alive():
		return []
	var result := brain.step({
		"now": now, "x": position.x, "player_x": player.global_position.x, "player_y": player.global_position.y,
		"enemy_y": position.y, "home_left": home_left, "home_right": home_right,
	})
	var dt := delta_ms / 1000.0
	position.x += (float(result.velocity_x) + push_velocity) * dt
	push_velocity = move_toward(push_velocity, 0.0, 820.0 * dt)
	position.x = clampf(position.x, home_left - 40.0, home_right + 40.0)
	for event in result.events:
		if event.type == "telegraph":
			telegraph_start = now
			telegraph_until = now + float(event.duration_ms)
		elif event.type == "strike":
			position.x += float(event.direction) * float(event.lunge_px)
	var face := -1.0 if brain.facing < 0 else 1.0
	sprite.scale.x = absf(sprite.scale.x) * face
	sprite.offset.x = -sprite.texture.get_width() * pivot_x()
	var red := now < hit_flash_until
	var base := (Color8(0x9f, 0xb0, 0xb4) if brain.shell_intact else Color.WHITE) * tint
	sprite.modulate = Color(1.0, 0.55, 0.5) if red else base
	if brain.mode == "stagger":
		sprite.rotation = sin(now / 40.0) * 0.04
	else:
		sprite.rotation = 0.0
	queue_redraw()
	return result.events


func knock(direction: float, px: float) -> void:
	push_velocity = direction * px / 0.12


func _draw() -> void:
	if not alive():
		return
	var h := look_height * size_scale
	# 出手預備：腳下亮起一道光，越接近出手越亮
	if _now < telegraph_until:
		var span := maxf(1.0, telegraph_until - telegraph_start)
		var p := clampf((_now - telegraph_start) / span, 0.0, 1.0)
		var reach: float = brain.arch.hit_reach
		var dir := float(brain.facing)
		var x0 := 0.0 if dir > 0 else -reach
		draw_rect(Rect2(x0, -8.0, reach, 8.0), Color(1.0, 0.7, 0.4, 0.15 + p * 0.45))
	# 夜殼：一圈淡藍的殼，舉燈照它時越來越亮
	if brain.shell_intact:
		var radius := 62.0 * size_scale
		draw_arc(Vector2(0, -h * 0.5), radius, 0.0, TAU, 40, Color(0.7, 0.85, 0.95, 0.35 + shell_progress * 0.6), 3.0)
	# 血條
	var ratio := float(brain.health) / float(brain.arch.max_health)
	if ratio < 1.0:
		draw_rect(Rect2(-30, -h - 16, 60, 5), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(-30, -h - 16, 60 * ratio, 5), Color(0.86, 0.45, 0.35))
