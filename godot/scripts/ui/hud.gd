class_name Hud
extends CanvasLayer
## 畫面上的資訊：生命、燈火、頭目血條、操作提示、對話。

var health_ratio := 1.0
var energy_ratio := 1.0
var boss_ratio := -1.0
var boss_name := ""
var boss_shell := false
var lines: Array = []
var line_until := 0.0
var hint_until := 0.0
var banner_until := 0.0

var _bars: Control
var _hint: Label
var _dialogue: Label
var _banner: Label
var _center: Label


func _ready() -> void:
	layer = 10
	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	add_child(_bars)
	_hint = _make_label(Vector2(0, 640), 22, Color(0.95, 0.9, 0.78))
	_dialogue = _make_label(Vector2(0, 560), 24, Color(1, 0.96, 0.86))
	_banner = _make_label(Vector2(0, 150), 30, Color(1.0, 0.85, 0.55))
	_center = _make_label(Vector2(0, 300), 40, Color(1, 0.95, 0.85))


func _make_label(at: Vector2, size: int, color: Color) -> Label:
	var label := Label.new()
	# 左右各留 80 像素安全邊界，長句自動換行，不會被畫面邊緣切掉
	label.position = Vector2(80.0, at.y)
	label.size = Vector2(1120, 60)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	return label


func show_hint(text: String, now: float, ms: float = 4500.0) -> void:
	_hint.text = text
	hint_until = now + ms


func show_banner(text: String, now: float, ms: float = 2600.0) -> void:
	_banner.text = text
	banner_until = now + ms


func say(new_lines: Array, now: float) -> void:
	lines = new_lines.duplicate()
	_next_line(now)


func advance_dialogue(now: float) -> void:
	if not lines.is_empty() or now < line_until:
		_next_line(now)


func talking(now: float) -> bool:
	return now < line_until or not lines.is_empty()


func _next_line(now: float) -> void:
	if lines.is_empty():
		_dialogue.text = ""
		line_until = 0.0
		return
	_dialogue.text = lines.pop_front()
	line_until = now + 3400.0


func show_center(text: String) -> void:
	_center.text = text


func tick(now: float) -> void:
	if now >= line_until and line_until > 0.0:
		_next_line(now)
	_hint.visible = now < hint_until
	# 頭目血條在畫面底部，提示字往上讓開，免得和頭目名字疊在一起；對白再往上
	_hint.position.y = 606.0 if boss_ratio >= 0.0 else 640.0
	_dialogue.position.y = 548.0 if boss_ratio >= 0.0 else 560.0
	_banner.visible = now < banner_until
	_bars.queue_redraw()


func _draw_bars() -> void:
	var c := _bars
	c.draw_rect(Rect2(32, 28, 260, 14), Color(0, 0, 0, 0.55))
	c.draw_rect(Rect2(32, 28, 260 * health_ratio, 14), Color(0.86, 0.42, 0.36))
	c.draw_rect(Rect2(32, 50, 200, 10), Color(0, 0, 0, 0.55))
	c.draw_rect(Rect2(32, 50, 200 * energy_ratio, 10), Color(0.95, 0.78, 0.43))
	if boss_ratio >= 0.0:
		var w := 640.0
		var x := (1280.0 - w) / 2.0
		c.draw_rect(Rect2(x, 670, w, 12), Color(0, 0, 0, 0.6))
		c.draw_rect(Rect2(x, 670, w * boss_ratio, 12), Color(0.78, 0.62, 0.42))
		if boss_shell:
			c.draw_rect(Rect2(x, 670, w * boss_ratio, 12), Color(0.7, 0.85, 0.95, 0.45))
		var font := ThemeDB.fallback_font if c.get_theme_default_font() == null else c.get_theme_default_font()
		c.draw_string(font, Vector2(x, 662), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.9, 0.8))
