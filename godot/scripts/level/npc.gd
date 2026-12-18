class_name Npc
extends Node2D
## 村民和守夜人站在關卡裡的樣子。圖在 res://assets/npc/<key>.webp（腳底在圖的底邊中央、面朝左）；
## 還沒有圖時畫一個披斗篷的剪影，頭頂有小提示。

const NPC_DIR := "res://assets/npc/"
const HEIGHTS := {"badger": 120.0, "rabbit": 110.0, "moren": 170.0, "owl": 115.0, "fox": 110.0}

var key := ""
var talked := false
var tint := Color(0.62, 0.6, 0.56)
var _t := 0.0


func setup(npc_key: String, x: float, ground: float) -> void:
	key = npc_key
	position = Vector2(x, ground)
	z_index = -2
	var path := NPC_DIR + key + ".webp"
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		var k: float = HEIGHTS.get(key, 120.0) / float(tex.get_height())
		s.scale = Vector2(k, k)
		s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
		add_child(s)
	tint = DialogueBox.PORTRAIT_COLORS.get(key, tint)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var h: float = HEIGHTS.get(key, 120.0)
	if get_child_count() == 0:
		var col := tint.darkened(0.35)
		var body := PackedVector2Array([Vector2(-h * 0.22, 0), Vector2(-h * 0.16, -h * 0.62), Vector2(0, -h * 0.74),
			Vector2(h * 0.16, -h * 0.62), Vector2(h * 0.22, 0)])
		draw_colored_polygon(body, col)
		draw_circle(Vector2(0, -h * 0.8), h * 0.13, col.lightened(0.1))
		draw_colored_polygon(PackedVector2Array([Vector2(-h * 0.1, -h * 0.88), Vector2(-h * 0.06, -h * 1.02), Vector2(-h * 0.02, -h * 0.9)]), col)
		draw_colored_polygon(PackedVector2Array([Vector2(h * 0.02, -h * 0.9), Vector2(h * 0.06, -h * 1.02), Vector2(h * 0.1, -h * 0.88)]), col)
		draw_circle(Vector2(-h * 0.05, -h * 0.8), 2.5, Color(1.0, 0.85, 0.55))
	if not talked:
		var bob := sin(_t * 3.0) * 4.0
		draw_string(ThemeDB.fallback_font, Vector2(-8, -h - 22 + bob), "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.85, 0.55))
