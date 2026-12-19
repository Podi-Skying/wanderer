class_name Npc
extends Node2D
## 村民和守夜人站在關卡裡的樣子。圖在 res://assets/npc/<key>.webp（腳底在圖的底邊中央、面朝左）；
## 還沒有圖時畫一個披斗篷的剪影，頭頂有小提示。
## 七罪 v1：劇本 npcs 表裡的人用自己的 id（以後有 <id>.webp 就換上），還沒有圖時用表裡的 art 那張暫代；
## 被打到時縮身抖一下（6 px、120 ms）；第三下受傷，一跛一跛往遠離白貓的方向走；再挨打就倒下、淡出（Kai 12/19）。

const NPC_DIR := "res://assets/npc/"
const HEIGHTS := {"badger": 120.0, "rabbit": 110.0, "moren": 170.0, "owl": 115.0, "fox": 110.0}

var key := ""
## 劇本裡的 id（第一夜沿用對話 id）
var id := ""
var height := 120.0
var talked := false
## 對話開著時 main 設成 true：頭上的「…」先收起來
var hide_mark := false
var tint := Color(0.62, 0.6, 0.56)
var _t := 0.0
var sprite: Sprite2D
## 縮身抖一下：開始的時間、方向、幅度、長度
var flinch_at := -100000.0
var flinch_dir := 1.0
var flinch_px := 6.0
var flinch_ms := 120.0
## 逃走：速度（px/s，0 表示沒在逃）、方向
var flee_speed := 0.0
var flee_dir := 1.0
## 受傷：一跛一跛（上下晃、往前傾）
var hurt := false
## 倒下：開始的時間（-1 表示沒倒）、長度、往哪邊倒
var die_at := -1.0
var die_ms := 650.0
var die_dir := 1.0
const LIMP_PX := 4.0
const LIMP_HZ := 2.2
const LEAN := 0.07
const FALL_ANGLE := 1.45


## art：還沒有 <key>.webp 時用哪一張（第一夜 key 就是 art）；h：畫出來的高度（-1 照 HEIGHTS）
func setup(npc_key: String, x: float, ground: float, art: String = "", h: float = -1.0) -> void:
	key = npc_key
	id = npc_key
	position = Vector2(x, ground)
	z_index = -2
	var path := NPC_DIR + key + ".webp"
	if not ResourceLoader.exists(path) and art != "":
		path = NPC_DIR + art + ".webp"
	var look := art if art != "" else key
	height = h if h > 0.0 else float(HEIGHTS.get(look, 120.0))
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		sprite = Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		var k: float = height / float(tex.get_height())
		sprite.scale = Vector2(k, k)
		sprite.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
		add_child(sprite)
	tint = DialogueBox.PORTRAIT_COLORS.get(look, tint)


## 受擊框（世界座標）：腳底往上 h_k 倍身高、左右各 half_w
func hurt_box(half_w: float = 22.0, h_k: float = 0.9) -> Rect2:
	return Rect2(global_position.x - half_w, global_position.y - height * h_k, half_w * 2.0, height * h_k)


func flinch(now: float, from_x: float, px: float, ms: float) -> void:
	flinch_at = now
	flinch_dir = 1.0 if global_position.x >= from_x else -1.0
	flinch_px = px
	flinch_ms = ms


func flee(from_x: float, speed: float, wounded: bool = false) -> void:
	flee_dir = 1.0 if global_position.x >= from_x else -1.0
	flee_speed = speed
	hurt = hurt or wounded
	talked = true


## 倒下：往遠離白貓的方向倒、停下來、淡出。main 等 died() 之後拿掉
func die(now: float, from_x: float, ms: float) -> void:
	die_dir = 1.0 if global_position.x >= from_x else -1.0
	die_at = now
	die_ms = maxf(ms, 1.0)
	flee_speed = 0.0
	talked = true


func dying() -> bool:
	return die_at >= 0.0


## 倒下的動畫播完了
func died(now: float) -> bool:
	return dying() and now - die_at >= die_ms


## 倒下的進度 0–1：前 55% 倒下（先快後慢），後面淡出
static func fall_pose(t: float) -> Dictionary:
	t = clampf(t, 0.0, 1.0)
	var fall := clampf(t / 0.55, 0.0, 1.0)
	var angle := FALL_ANGLE * (1.0 - pow(1.0 - fall, 3.0))
	var alpha := 1.0 if t < 0.55 else 1.0 - (t - 0.55) / 0.45
	return {"angle": angle, "alpha": clampf(alpha, 0.0, 1.0)}


## 每格由 main 呼叫（遊戲時鐘）：抖一下的位移、逃走、受傷跛行、倒下
func step(now: float, delta_ms: float) -> void:
	if dying():
		var pose := fall_pose((now - die_at) / die_ms)
		rotation = float(pose.angle) * die_dir
		modulate.a = float(pose.alpha)
		return
	if hurt and flee_speed > 0.0:
		var ph := now / 1000.0 * LIMP_HZ * TAU
		rotation = LEAN * flee_dir + sin(ph) * 0.03
		if sprite != null:
			sprite.position.y = -absf(sin(ph)) * LIMP_PX
	if sprite != null:
		var t := (now - flinch_at) / maxf(flinch_ms, 1.0)
		var dx := 0.0
		if t >= 0.0 and t < 1.0:
			dx = sin(t * PI) * flinch_px * flinch_dir
		sprite.position.x = dx
		# 逃走時面朝跑的方向（圖面朝左）
		if flee_speed > 0.0:
			sprite.flip_h = flee_dir > 0.0
	if flee_speed > 0.0:
		position.x += flee_dir * flee_speed * delta_ms / 1000.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var h: float = height
	if get_child_count() == 0:
		var col := tint.darkened(0.35)
		var body := PackedVector2Array([Vector2(-h * 0.22, 0), Vector2(-h * 0.16, -h * 0.62), Vector2(0, -h * 0.74),
			Vector2(h * 0.16, -h * 0.62), Vector2(h * 0.22, 0)])
		draw_colored_polygon(body, col)
		draw_circle(Vector2(0, -h * 0.8), h * 0.13, col.lightened(0.1))
		draw_colored_polygon(PackedVector2Array([Vector2(-h * 0.1, -h * 0.88), Vector2(-h * 0.06, -h * 1.02), Vector2(-h * 0.02, -h * 0.9)]), col)
		draw_colored_polygon(PackedVector2Array([Vector2(h * 0.02, -h * 0.9), Vector2(h * 0.06, -h * 1.02), Vector2(h * 0.1, -h * 0.88)]), col)
		draw_circle(Vector2(-h * 0.05, -h * 0.8), 2.5, Color(1.0, 0.85, 0.55))
	if not talked and not hide_mark:
		# 「…」置中在頭頂上方（Kai 12/18：放在 NPC 頭上，不和其他物件重疊；位置和 TalkSpot.mark_rect 一致），對話中不顯示
		var bob := sin(_t * 3.0) * 4.0
		var font := ThemeDB.fallback_font
		var size := int(Tuning.TALK.mark_size)
		var w := font.get_string_size("…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(font, Vector2(-w / 2.0, -h - float(Tuning.TALK.mark_gap) + bob), "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1.0, 0.85, 0.55))
