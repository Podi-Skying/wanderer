class_name DialogueBox
extends CanvasLayer
## 對話框：畫面下方的頭像、名字、台詞和選項。打開時世界暫停（main.gd 不更新關卡）。
## 操作：E / Space / X 下一句或確認，↑↓ 或 W/S 選選項，也可以直接按 1–4。
## 頭像圖放在 res://assets/portraits/<key>.png；還沒有圖時畫一個有名字首字的圓。

signal closed(talk_id: String)

const PORTRAIT_DIR := "res://assets/portraits/"
const PORTRAIT_COLORS := {
	"cat": Color(0.92, 0.9, 0.84), "badger": Color(0.55, 0.52, 0.48), "rabbit": Color(0.86, 0.78, 0.72),
	"moren": Color(0.6, 0.64, 0.68), "owl": Color(0.66, 0.56, 0.42), "fox": Color(0.82, 0.55, 0.32),
}

var dialogue: Dialogue
var selected := 0
var opened_at := 0.0
var _panel: Control
var _portraits := {}


func _ready() -> void:
	layer = 12
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_box)
	add_child(_panel)
	visible = false


func is_open() -> bool:
	return dialogue != null and not dialogue.is_done()


func open(d: Dialogue, now: float) -> void:
	dialogue = d
	dialogue.start()
	selected = 0
	opened_at = now
	visible = true
	_panel.queue_redraw()


## 每格呼叫一次；回傳對話是否還開著
func step(now: float) -> bool:
	if not is_open():
		return false
	# 剛打開的 250 毫秒不吃按鍵，免得連按攻擊的人一下子跳過第一句
	if now - opened_at < 250.0:
		return true
	var list := dialogue.choices()
	if not list.is_empty():
		if _pressed(["ui_up"]) or _key(KEY_W):
			selected = posmod(selected - 1, list.size())
		elif _pressed(["ui_down"]) or _key(KEY_S):
			selected = posmod(selected + 1, list.size())
		for i in mini(list.size(), 4):
			if _key(KEY_1 + i):
				selected = i
				_confirm(now)
				return _after(now)
	if _pressed(["interact", "jump", "attack", "ui_accept"]):
		_confirm(now)
	return _after(now)


func _confirm(now: float) -> void:
	opened_at = now - 120.0
	if dialogue.choices().is_empty():
		dialogue.advance()
	else:
		dialogue.choose(clampi(selected, 0, dialogue.choices().size() - 1))
		selected = 0


func _after(_now: float) -> bool:
	_panel.queue_redraw()
	if dialogue.is_done():
		visible = false
		var id := dialogue.id
		dialogue = null
		closed.emit(id)
		return false
	return true


func _pressed(actions: Array) -> bool:
	for a in actions:
		if InputMap.has_action(a) and Input.is_action_just_pressed(a):
			return true
	return false


var _keys_down := {}


func _key(code: int) -> bool:
	var down := Input.is_physical_key_pressed(code)
	var was: bool = _keys_down.get(code, false)
	_keys_down[code] = down
	return down and not was


func _portrait(key: String) -> Texture2D:
	if not _portraits.has(key):
		# 表情版（cat_surprised）沒有圖就用同一個角色的平常頭像
		var path := PORTRAIT_DIR + key + ".png"
		if not ResourceLoader.exists(path):
			path = PORTRAIT_DIR + key.get_slice("_", 0) + ".png"
		_portraits[key] = load(path) if ResourceLoader.exists(path) else null
	return _portraits[key]


func _draw_box() -> void:
	if not is_open():
		return
	var c := _panel
	var font := ThemeDB.fallback_font
	var theme_font: Variant = ProjectSettings.get_setting("gui/theme/custom_font", "")
	if theme_font is String and theme_font != "" and ResourceLoader.exists(theme_font):
		font = load(theme_font)
	var n := dialogue.node()
	var list := dialogue.choices()
	var box := Rect2(150, 470, 980, 210 + maxf(0.0, list.size() - 2) * 34.0)
	box.position.y = 690.0 - box.size.y
	c.draw_rect(box, Color(0.05, 0.06, 0.08, 0.82))
	c.draw_rect(box, Color(0.78, 0.66, 0.42, 0.9), false, 2.0)
	var key := String(n.get("portrait", "cat"))
	var pr := Rect2(box.position + Vector2(18, 18), Vector2(132, 132))
	var tex := _portrait(key)
	if tex:
		c.draw_texture_rect(tex, pr, false)
	else:
		var col: Color = PORTRAIT_COLORS.get(key, Color(0.7, 0.7, 0.7))
		c.draw_circle(pr.get_center(), 60.0, col.darkened(0.55))
		c.draw_arc(pr.get_center(), 60.0, 0.0, TAU, 48, col, 3.0)
		var initial := String(n.get("speaker", "?")).left(1)
		c.draw_string(font, pr.get_center() + Vector2(-22, 16), initial, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, col)
	c.draw_rect(pr, Color(0.78, 0.66, 0.42, 0.7), false, 1.5)
	var tx := box.position.x + 172.0
	c.draw_string(font, Vector2(tx, box.position.y + 44), String(n.get("speaker", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.85, 0.55))
	c.draw_multiline_string(font, Vector2(tx, box.position.y + 84), String(n.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 200.0, 23, 3, Color(1, 0.96, 0.88))
	if list.is_empty():
		c.draw_string(font, Vector2(box.end.x - 120, box.end.y - 16), "E 繼續 ▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.8, 0.7, 0.8))
		return
	var y := box.position.y + 150.0
	for i in list.size():
		var on := i == selected
		var line := "%d　%s" % [i + 1, String(list[i].text)]
		if on:
			c.draw_rect(Rect2(tx - 10, y - 24, box.size.x - 190.0, 32), Color(0.78, 0.66, 0.42, 0.22))
			c.draw_string(font, Vector2(tx - 6, y), "▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.85, 0.55))
		c.draw_string(font, Vector2(tx + 14, y), line, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 220.0, 21,
			Color(1.0, 0.92, 0.7) if on else Color(0.85, 0.82, 0.76))
		y += 34.0
