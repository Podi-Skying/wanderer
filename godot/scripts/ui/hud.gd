class_name Hud
extends CanvasLayer
## 畫面上的資訊：生命、燈火、頭目血條、操作提示、對話。

var health_ratio := 1.0
var energy_ratio := 1.0
## 星辰被動的集氣（-1 = 還沒有群組，不畫）
var star_ratio := -1.0
var star_active := false
var boss_ratio := -1.0
var boss_name := ""
var boss_shell := false
## 技能欄：每格 {"key", "name", "icon", "cd"（0 好了，1 剛用掉）, "usable"}，main.gd 每格更新
var skills: Array = []
## 拿到的旅程能力名稱（霧行、沙行⋯）
var abilities: Array = []
## 扣血時的延遲白條，慢慢追上現在的血量
var _health_trail := 1.0
var _boss_trail := 1.0
var _trail_hold_until := 0.0
var _last_health := 1.0
var _now := 0.0
var lines: Array = []
var line_until := 0.0
var hint_until := 0.0
var banner_until := 0.0

var _bars: Control
## ChatGPT 畫的介面框、技能圖示、能力圖示（沒有就照舊用程式畫）
const UI_DIR := "res://assets/ui/"
const SKILL_ICONS := {"claw": 1, "star": 2, "dash": 3, "lantern": 4}
const ABILITY_ICONS := {"mistStep": 1, "paperKite": 2, "sandWalk": 3, "inkLine": 4}
var ui := {}
var ui_meta := {}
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
	if FileAccess.file_exists(UI_DIR + "frames.json"):
		ui_meta = JSON.parse_string(FileAccess.get_file_as_string(UI_DIR + "frames.json"))
		for key in ui_meta:
			ui[key] = load(UI_DIR + key + ".png")
	for icon in SKILL_ICONS:
		var path := UI_DIR + "skill_%d.png" % SKILL_ICONS[icon]
		if ResourceLoader.exists(path):
			ui["skill_" + icon] = load(path)
	for id in ABILITY_ICONS:
		var path := UI_DIR + "ability_%d.png" % ABILITY_ICONS[id]
		if ResourceLoader.exists(path):
			ui["ability_" + id] = load(path)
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
	_now = now
	if health_ratio < _last_health:
		_trail_hold_until = now + 450.0
	_last_health = health_ratio
	if health_ratio > _health_trail:
		_health_trail = health_ratio
	elif now > _trail_hold_until:
		_health_trail = move_toward(_health_trail, health_ratio, 0.012)
	if boss_ratio < 0.0:
		_boss_trail = 1.0
	elif boss_ratio > _boss_trail:
		_boss_trail = boss_ratio
	else:
		_boss_trail = move_toward(_boss_trail, boss_ratio, 0.006)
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
	var font: Font = c.get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	_draw_vitals(c)
	_draw_skills(c, font)
	if boss_ratio >= 0.0:
		_draw_boss_bar(c, font)


## 左上：燈籠徽章＋生命條＋燈火條，有外框、延遲白條，燈火滿時發光
func _draw_vitals(c: Control) -> void:
	var gold := Color(0.93, 0.78, 0.46)
	var frame := Color(0.62, 0.5, 0.32)
	var center := Vector2(58, 52)
	var flicker := 0.9 + 0.1 * sin(_now / 130.0)
	if ui.has("medallion"):
		# 徽章圖：圓框中心在圖上 (100, 80)、半徑 64，縮一半；燈火少時燈籠變暗
		var tex: Texture2D = ui.medallion
		var k := 0.5
		var lit := 0.55 + 0.45 * energy_ratio
		c.draw_texture_rect(tex, Rect2(center - Vector2(100.0, 80.0) * k, tex.get_size() * k), false, Color(lit, lit, lit))
		c.draw_circle(center + Vector2(0, 4), 6.0 + 9.0 * energy_ratio, Color(1.0, 0.75, 0.35, 0.22 * flicker * energy_ratio))
	else:
		# 徽章：燈籠的圓框，裡面的火光跟著燈火量變亮
		c.draw_circle(center, 31.0, Color(0.06, 0.07, 0.08, 0.8))
		c.draw_arc(center, 30.0, 0.0, TAU, 40, frame, 2.5, true)
		c.draw_arc(center, 25.0, 0.0, TAU, 40, Color(frame, 0.5), 1.0, true)
		c.draw_circle(center + Vector2(0, 2), 9.0 + 8.0 * energy_ratio, Color(1.0, 0.75, 0.35, 0.25 * flicker))
		_lantern_icon(c, center, 1.0, Color(1.0, 0.86, 0.55, 0.45 + 0.55 * energy_ratio))
	# 生命條（框的左端收尾不要壓到徽章）
	var x := 112.0 if ui.has("bar_long") else 96.0
	_bar(c, Rect2(x, 30, 280, 16), health_ratio, _health_trail, Color(0.82, 0.32, 0.3), Color(0.95, 0.5, 0.42), frame, "bar_long")
	# 燈火條：滿了會亮一圈
	var e := Rect2(x, 56, 220, 10)
	_bar(c, e, energy_ratio, energy_ratio, Color(0.88, 0.66, 0.3), gold, frame, "bar_short")
	if energy_ratio >= 0.999:
		var glow := 0.35 + 0.25 * sin(_now / 220.0)
		c.draw_rect(e.grow(3.0), Color(1.0, 0.85, 0.5, glow * 0.5), false, 2.0)
	# 燈火刻度：每 20 一格（星火要 20）
	for i in range(1, 5):
		var tx := e.position.x + e.size.x * i / 5.0
		c.draw_line(Vector2(tx, e.position.y), Vector2(tx, e.end.y), Color(0, 0, 0, 0.45), 1.0)
	# 星辰被動：燈火條右邊的小星，外圈是集氣，發動時整顆亮起來
	if star_ratio >= 0.0:
		var sc := Vector2(e.end.x + 20.0, e.get_center().y)
		c.draw_circle(sc, 10.0, Color(0.05, 0.06, 0.08, 0.8))
		c.draw_arc(sc, 10.0, 0.0, TAU, 28, Color(frame, 0.6), 1.0, true)
		if star_ratio > 0.0:
			c.draw_arc(sc, 10.0, -PI / 2.0, -PI / 2.0 + TAU * star_ratio, 28, Color(0.7, 0.8, 1.0), 2.5, true)
		var pulse := 0.75 + 0.25 * sin(_now / 140.0)
		var star_col := Color(0.85, 0.92, 1.0, pulse) if star_active else Color(0.6, 0.66, 0.78, 0.45 + 0.45 * star_ratio)
		if star_active:
			c.draw_circle(sc, 14.0, Color(0.7, 0.8, 1.0, 0.18 * pulse))
		var pts := PackedVector2Array()
		for i in 8:
			var r := 6.5 if i % 2 == 0 else 2.2
			var a := -PI / 2.0 + i * PI / 4.0
			pts.append(sc + Vector2(cos(a), sin(a)) * r)
		c.draw_colored_polygon(pts, star_col)
	# 拿到的旅程能力：小圓章
	for i in abilities.size():
		var at := Vector2(x + 10.0 + i * 30.0, 98 if ui.has("bar_short") else 88)
		var badge := "ability_" + String(abilities[i])
		if ui.has(badge):
			c.draw_texture_rect(ui[badge], Rect2(at - Vector2(13, 13), Vector2(26, 26)), false)
			continue
		c.draw_circle(at, 10.0, Color(0.06, 0.07, 0.08, 0.75))
		c.draw_arc(at, 10.0, 0.0, TAU, 24, frame, 1.5, true)
		c.draw_circle(at, 3.5, Color(0.95, 0.85, 0.6, 0.9))


func _bar(c: Control, r: Rect2, value: float, trail: float, dark: Color, light: Color, frame: Color, art: String = "") -> void:
	c.draw_rect(r.grow(2.0), Color(0.04, 0.05, 0.06, 0.85))
	if trail > value:
		c.draw_rect(Rect2(r.position, Vector2(r.size.x * trail, r.size.y)), Color(1.0, 0.95, 0.88, 0.85))
	var fill := Rect2(r.position, Vector2(r.size.x * clampf(value, 0.0, 1.0), r.size.y))
	c.draw_rect(fill, dark)
	c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, r.size.y * 0.45)), light)
	if art != "" and ui.has(art):
		_frame_art(c, art, r.grow(2.0))
		return
	c.draw_rect(r.grow(2.0), frame, false, 1.5)
	# 兩端的小菱形收尾
	for ex: float in [r.position.x - 2.0, r.end.x + 2.0]:
		var cy := r.position.y + r.size.y / 2.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(ex - 5, cy), Vector2(ex, cy - 5), Vector2(ex + 5, cy), Vector2(ex, cy + 5)]), frame)


## ChatGPT 的長條框套在條外面：上下兩條橫桿之間（gap）對齊條的高度，
## 兩端收尾照比例畫，中段只拉一小段直桿，正中間的裝飾（頭目條的星）照比例疊上去
func _frame_art(c: Control, key: String, inner: Rect2) -> void:
	var tex: Texture2D = ui[key]
	var meta: Dictionary = ui_meta[key]
	var g0 := float(meta.gap[0])
	var g1 := float(meta.gap[1])
	var x0 := float(meta.inner[0])
	var x1 := float(meta.inner[1])
	var w := float(meta.w)
	var h := float(meta.h)
	var k := inner.size.y / (g1 - g0)
	var top := inner.position.y - g0 * k
	c.draw_texture_rect_region(tex, Rect2(inner.position.x - x0 * k, top, x0 * k, h * k), Rect2(0, 0, x0, h))
	c.draw_texture_rect_region(tex, Rect2(inner.end.x, top, (w - x1) * k, h * k), Rect2(x1, 0, w - x1, h))
	c.draw_texture_rect_region(tex, Rect2(inner.position.x, top, inner.size.x, h * k), Rect2(x0 + 20.0, 0, 40.0, h))
	var deco := minf(160.0, (x1 - x0) * 0.4)
	var deco_w := minf(deco * k, inner.size.x * 0.5)
	c.draw_texture_rect_region(tex, Rect2(inner.get_center().x - deco_w / 2.0, top, deco_w, h * k), Rect2(w / 2.0 - deco_w / k / 2.0, 0, deco_w / k, h))


## 左下：技能欄，顯示按鍵、冷卻和燈火夠不夠
func _draw_skills(c: Control, font: Font) -> void:
	var size := 52.0
	var gap := 10.0
	var y := 720.0 - size - 22.0
	for i in skills.size():
		var skill: Dictionary = skills[i]
		var r := Rect2(24.0 + i * (size + gap), y, size, size)
		var usable: bool = skill.get("usable", true)
		var cd: float = clampf(float(skill.get("cd", 0.0)), 0.0, 1.0)
		c.draw_rect(r, Color(0.05, 0.06, 0.07, 0.78))
		var col := Color(0.98, 0.88, 0.62) if usable and cd <= 0.0 else Color(0.55, 0.55, 0.55)
		var icon_key := "skill_" + String(skill.get("icon", ""))
		if ui.has(icon_key):
			var is_ready := usable and cd <= 0.0
			c.draw_texture_rect(ui[icon_key], r.grow(-2.0), false, Color.WHITE if is_ready else Color(0.45, 0.45, 0.45, 0.85))
		else:
			_skill_icon(c, String(skill.get("icon", "")), r.get_center() + Vector2(0, -3), col)
		if cd > 0.0:
			c.draw_rect(Rect2(r.position, Vector2(size, size * cd)), Color(0, 0, 0, 0.55))
		if ui.has("slot"):
			c.draw_texture_rect(ui.slot, r.grow(7.0), false, Color.WHITE if usable else Color(0.6, 0.55, 0.5))
		else:
			var edge := Color(0.62, 0.5, 0.32) if usable else Color(0.4, 0.36, 0.3)
			c.draw_rect(r, edge, false, 2.0)
		c.draw_string(font, Vector2(r.position.x + 4, r.end.y - 4), String(skill.get("key", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.9, 0.8))
		c.draw_string(font, Vector2(r.position.x, r.position.y - (12 if ui.has("slot") else 5)), String(skill.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, size, 13, Color(0.92, 0.86, 0.72, 0.9))


func _skill_icon(c: Control, icon: String, at: Vector2, col: Color) -> void:
	match icon:
		"claw":
			for k in 3:
				var dx := -9.0 + k * 9.0
				c.draw_arc(at + Vector2(dx - 6, 8), 16.0, -1.25, -0.35, 10, col, 2.5, true)
		"star":
			var pts := PackedVector2Array()
			for k in 10:
				var rad := 13.0 if k % 2 == 0 else 5.5
				var a := -PI / 2.0 + k * PI / 5.0
				pts.append(at + Vector2(cos(a), sin(a)) * rad)
			c.draw_colored_polygon(pts, col)
		"dash":
			for k in 2:
				var ox := -8.0 + k * 10.0
				c.draw_polyline(PackedVector2Array([at + Vector2(ox, -9), at + Vector2(ox + 9, 0), at + Vector2(ox, 9)]), col, 3.0, true)
		"lantern":
			_lantern_icon(c, at, 0.8, col)


func _lantern_icon(c: Control, at: Vector2, k: float, col: Color) -> void:
	c.draw_line(at + Vector2(0, -16) * k, at + Vector2(0, -11) * k, col, 2.0)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-8, -11) * k, at + Vector2(8, -11) * k, at + Vector2(6, 10) * k, at + Vector2(-6, 10) * k]), Color(col, col.a * 0.35))
	c.draw_polyline(PackedVector2Array([at + Vector2(-8, -11) * k, at + Vector2(8, -11) * k, at + Vector2(6, 10) * k, at + Vector2(-6, 10) * k, at + Vector2(-8, -11) * k]), col, 2.0, true)
	c.draw_circle(at + Vector2(0, 1) * k, 4.0 * k, col)


## 底部中間：頭目名字和血條，有外框、延遲白條、夜殼的藍光
func _draw_boss_bar(c: Control, font: Font) -> void:
	var w := 640.0
	var r := Rect2((1280.0 - w) / 2.0, 672, w, 12)
	var frame := Color(0.62, 0.5, 0.32)
	_bar(c, r, boss_ratio, _boss_trail, Color(0.66, 0.42, 0.3), Color(0.86, 0.62, 0.42), frame, "boss_frame")
	if boss_shell:
		c.draw_rect(Rect2(r.position, Vector2(w * boss_ratio, r.size.y)), Color(0.7, 0.85, 0.95, 0.45 + 0.15 * sin(_now / 200.0)))
	for k: float in [0.6, 0.3]:
		var tx := r.position.x + w * k
		c.draw_line(Vector2(tx, r.position.y - 3), Vector2(tx, r.end.y + 3), Color(1, 0.95, 0.85, 0.6), 1.5)
	c.draw_string(font, Vector2(r.position.x, r.position.y - (34 if ui.has("boss_frame") else 10)), boss_name, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.97, 0.92, 0.82))
