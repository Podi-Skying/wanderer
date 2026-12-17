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
## 對話框打開時（main.gd 每格設定）：技能欄、提示、字幕、橫幅都先收起來（計時暫停，對話完再接著顯示），對話框不會蓋到 HUD
var dialogue_open := false
## 對話框在畫面上方（DialogueBox.top）：這時左上的生命和燈火也收起來，面板不會蓋到它們
var dialogue_top := false
## 這一夜的字幕加淡深色底（第七夜的地面是淺色欄杆，字看不清楚）
var subtitle_backing := false
var line_until := 0.0
var hint_until := 0.0
var banner_until := 0.0
## 角落的淡顯小字（讀檔接結尾時的「按 Backspace 重來」）：對話框開著也看得到
var corner_from := 0.0
var corner_until := 0.0

var _bars: Control
## ChatGPT 畫的介面框、技能圖示、能力圖示（沒有就照舊用程式畫）
const UI_DIR := "res://assets/ui/"
const SKILL_ICONS := {"claw": 1, "star": 2, "dash": 3, "lantern": 4}
const ABILITY_ICONS := {"mistStep": 1, "paperKite": 2, "sandWalk": 3, "inkLine": 4}
var ui := {}
var ui_meta := {}
var _hint: Label
const STAR_CHARM := "res://assets/ui/panels/star_charm.png"
const STAR_CHARM_K := 0.14
const STAR_CHARM_CENTER := Vector2(128, 129)
const STAR_CHARM_SIZE := Vector2(256, 260)
## 畫面上主角腳底最低到 y 576：鏡頭 y 夾在 300–420、拉近 1.2 倍，地面 600 → 360 + (600 − 420) × 1.2
const HERO_FEET_SCREEN_MAX := 576.0
## 字型行高（約 1.3 倍字級）
const LINE_HEIGHT_K := 1.3
const DIALOGUE_SIZE := 24
const HINT_SIZE := 22
const BOSS_NAME_SIZE := 20
const BANNER_SIZE := 30
## 頭目戰時橫幅也放進地面那一行，字縮成和字幕一樣大，才不會壓到頭目名字
const BANNER_BOSS_SIZE := 24
const CORNER_SIZE := 16
const CORNER_FADE_IN := 300.0
const CORNER_FADE_OUT := 800.0
## 字幕加淡深色底的夜晚（1 起算）。底用對話框面板圖中間的石板（不畫方塊），四邊切成細條、透明度往外遞減，邊緣是淡掉的
const SUBTITLE_BACKING_NIGHTS := [7]
const BACKING_SRC := Rect2(170, 150, 1360, 180)
const BACKING_H := 44.0
const BACKING_PAD := 44.0
## 石板本身約 (62, 64, 62)、透明度 0.87，和第七夜偏暗的地面差不多，直接疊看不出來；
## 再壓暗成約 (31, 32, 34)、透明度 0.7，淺色欄杆上（約 170）會壓到 80 左右，字看得清楚
const BACKING_ALPHA := 0.8
const BACKING_TINT := Color(0.5, 0.5, 0.55)
## 淡邊：左右各 BACKING_FADE_COLS 條、上下各 BACKING_FADE_ROWS 條
const BACKING_FADE_COLS := 6
const BACKING_FADE_ROWS := 3
const BACKING_FADE_W := 56.0
var _dialogue: Label
var _banner: Label
var _center: Label
var _corner: Label
## 字幕、提示、橫幅的淡深色底（畫在字的後面），只有落在地面帶時才畫
var _backing: Control
var _banner_size := BANNER_SIZE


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
	# 星辰被動的小圓章（美術部 assets/ui/panels，0.14 倍要開 mipmap）
	if ResourceLoader.exists(STAR_CHARM):
		ui["star_charm"] = load(STAR_CHARM)
	_bars.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_bars)
	# 字幕的淡深色底（第七夜）：畫在字的後面
	if ResourceLoader.exists(DialogueBox.PANEL_DIR + "dialogue_panel.png"):
		ui["panel"] = load(DialogueBox.PANEL_DIR + "dialogue_panel.png")
	_backing = Control.new()
	_backing.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_backing.draw.connect(_draw_backings)
	add_child(_backing)
	var rows := text_rows(false)
	_hint = _make_label(Vector2(0, rows.hint), HINT_SIZE, Color(0.95, 0.9, 0.78))
	_dialogue = _make_label(Vector2(0, rows.dialogue), DIALOGUE_SIZE, Color(1, 0.96, 0.86))
	_banner = _make_label(Vector2(0, rows.banner), BANNER_SIZE, Color(1.0, 0.85, 0.55))
	_center = _make_label(Vector2(0, 300), 40, Color(1, 0.95, 0.85))
	_corner = _make_label(Vector2(0, 0), CORNER_SIZE, Color(0.95, 0.9, 0.78))
	_corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_corner.autowrap_mode = TextServer.AUTOWRAP_OFF
	_corner.visible = false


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


## 角落淡顯的小字：淡入 0.3 秒、停住、最後 0.8 秒淡出；對話框開著也顯示（放在對話框的另一邊）
func show_corner(text: String, now: float, ms: float = 4000.0) -> void:
	_corner.text = text
	corner_from = now
	corner_until = now + ms


static func corner_alpha(now: float, from: float, until: float) -> float:
	if now < from or now >= until:
		return 0.0
	return clampf((now - from) / CORNER_FADE_IN, 0.0, 1.0) * clampf((until - now) / CORNER_FADE_OUT, 0.0, 1.0)


## 角落小字的位置：對話框在上方（或沒有對話）時放右下的地面帶，對話框在下方時放右上
static func corner_rect(open: bool, top: bool) -> Rect2:
	if open and not top:
		return Rect2(956, 20, 300, 24)
	return Rect2(956, 686, 300, 24)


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
	var dt := maxf(0.0, now - _now)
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
	var boss_on := boss_ratio >= 0.0
	var hint_on := now < hint_until
	var line_on := line_until > 0.0 and now < line_until
	var banner_on := now < banner_until
	# 對話時提示、字幕、橫幅都先收起來，計時暫停，對話完再接著顯示
	# 頭目戰時三個共用地面那一行，一次只顯示一個（橫幅＞提示＞字幕），沒輪到的計時暫停
	var turn := ""
	if not dialogue_open:
		turn = ground_row_pick(banner_on, hint_on, line_on) if boss_on else "all"
	if hint_on and turn != "all" and turn != "hint":
		hint_until += dt
	if line_on and turn != "all" and turn != "line":
		line_until += dt
	if banner_on and turn != "all" and turn != "banner":
		banner_until += dt
	if now >= line_until and line_until > 0.0:
		_next_line(now)
	_hint.visible = hint_on and (turn == "all" or turn == "hint")
	_dialogue.visible = turn == "all" or turn == "line"
	_banner.visible = banner_on and (turn == "all" or turn == "banner")
	var rows := text_rows(boss_on)
	_hint.position.y = rows.hint
	_dialogue.position.y = rows.dialogue
	_banner.position.y = rows.banner
	var want := BANNER_BOSS_SIZE if boss_on else BANNER_SIZE
	if want != _banner_size:
		_banner_size = want
		_banner.add_theme_font_size_override("font_size", want)
	var ca := corner_alpha(now, corner_from, corner_until)
	_corner.visible = ca > 0.0
	if _corner.visible:
		var cr := corner_rect(dialogue_open, dialogue_top)
		_corner.position = cr.position
		_corner.size = cr.size
		_corner.modulate.a = ca
	_bars.queue_redraw()
	_backing.queue_redraw()


func _draw_bars() -> void:
	var c := _bars
	var font: Font = c.get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	# 對話框在上方時面板會經過左上角，生命和燈火先收起來（對話時世界暫停，血量不會變）
	if not (dialogue_open and dialogue_top):
		_draw_vitals(c)
	if not dialogue_open:
		_draw_skills(c, font)
	if boss_ratio >= 0.0:
		_draw_boss_bar(c, font)


## 字幕、提示、橫幅的位置（label 的上緣 y）
## - 字幕一律在主角腳底（HERO_FEET_SCREEN_MAX）下面的地面帶，不再壓到主角
## - 沒有頭目：字幕 582、提示 626（技能欄在左下 x 24–262，提示置中不會碰到）、橫幅 150
## - 頭目戰：提示和橫幅都放進技能欄上方那一行（582，和字幕同一行，一次只顯示一個，見 ground_row_pick）。
##   之前提示放上方 y 196，壓在頭目頭上（Sprint 1 QA 複驗 P2）；頭目戰鏡頭 y 固定（BossOutro.camera_y），
##   頭目和主角的腳都在 576 以上，這一行在腳底和頭目名字（618）之間，誰都不壓
static func text_rows(boss_on: bool) -> Dictionary:
	if boss_on:
		return {"dialogue": 582.0, "hint": 582.0, "banner": 582.0}
	return {"dialogue": 582.0, "hint": 626.0, "banner": 150.0}


## 頭目戰時地面那一行輪到誰：橫幅（短、最要緊）＞提示＞字幕；都沒有回傳 ""
static func ground_row_pick(banner_on: bool, hint_on: bool, line_on: bool) -> String:
	if banner_on:
		return "banner"
	if hint_on:
		return "hint"
	if line_on:
		return "line"
	return ""


## 字幕淡深色底的範圍：以那一行字為中心、高 BACKING_H，寬度跟著字
static func subtitle_backing_rect(text_w: float, row_y: float = 582.0, font_size: int = DIALOGUE_SIZE) -> Rect2:
	var w := clampf(text_w + BACKING_PAD * 2.0, 200.0, 1160.0)
	var cy := row_y + font_size * LINE_HEIGHT_K / 2.0
	# 和左下技能欄同一高度時（沒有頭目時的提示行）寬度收窄，不蓋到技能欄
	var skills := skill_bar_rect()
	if cy + BACKING_H / 2.0 > skills.position.y:
		w = minf(w, 2.0 * (640.0 - skills.end.x - 8.0))
	return Rect2(640.0 - w / 2.0, cy - BACKING_H / 2.0, w, BACKING_H)


## 底圖從石板中間裁一塊和畫面上同比例的區域，等比例縮小（不放大、不變形）
static func subtitle_backing_src(dest: Rect2) -> Rect2:
	var k := minf(1.0, maxf(dest.size.x / BACKING_SRC.size.x, dest.size.y / BACKING_SRC.size.y))
	var src_w := dest.size.x / k
	var src_h := dest.size.y / k
	var c := BACKING_SRC.get_center()
	return Rect2(c.x - src_w / 2.0, c.y - src_h / 2.0, src_w, src_h)


## 底切成格子：左右淡邊各 BACKING_FADE_COLS 條、上下各 BACKING_FADE_ROWS 條，透明度往外遞減（純計算，測試用）。
## 每格 {"dest", "src", "a"}，src 和 dest 同比例對應
static func backing_cells(dest: Rect2, src: Rect2) -> Array:
	var fade_w := minf(BACKING_FADE_W, dest.size.x * 0.25)
	var fade_h := dest.size.y * 0.3
	var xs: Array = []   # [起點比例, 寬度比例, 透明度]
	for i in BACKING_FADE_COLS:
		xs.append([fade_w * i / BACKING_FADE_COLS, fade_w / BACKING_FADE_COLS, (i + 0.5) / BACKING_FADE_COLS])
	xs.append([fade_w, dest.size.x - fade_w * 2.0, 1.0])
	for i in BACKING_FADE_COLS:
		xs.append([dest.size.x - fade_w + fade_w * i / BACKING_FADE_COLS, fade_w / BACKING_FADE_COLS, 1.0 - (i + 0.5) / BACKING_FADE_COLS])
	var ys: Array = []
	for j in BACKING_FADE_ROWS:
		ys.append([fade_h * j / BACKING_FADE_ROWS, fade_h / BACKING_FADE_ROWS, (j + 0.5) / BACKING_FADE_ROWS])
	ys.append([fade_h, dest.size.y - fade_h * 2.0, 1.0])
	for j in BACKING_FADE_ROWS:
		ys.append([dest.size.y - fade_h + fade_h * j / BACKING_FADE_ROWS, fade_h / BACKING_FADE_ROWS, 1.0 - (j + 0.5) / BACKING_FADE_ROWS])
	var kx := src.size.x / dest.size.x
	var ky := src.size.y / dest.size.y
	var out: Array = []
	for cy: Array in ys:
		for cx: Array in xs:
			out.append({
				"dest": Rect2(dest.position.x + float(cx[0]), dest.position.y + float(cy[0]), float(cx[1]), float(cy[1])),
				"src": Rect2(src.position.x + float(cx[0]) * kx, src.position.y + float(cy[0]) * ky, float(cx[1]) * kx, float(cy[1]) * ky),
				"a": float(cx[2]) * float(cy[2]),
			})
	return out


## 字幕、提示、橫幅：只在這一夜要加底、那行字看得到、而且落在地面帶（主角腳底以下）時畫
func _draw_backings() -> void:
	if not subtitle_backing or not ui.has("panel"):
		return
	var tex: Texture2D = ui.panel
	for pair: Array in [[_dialogue, DIALOGUE_SIZE], [_hint, HINT_SIZE], [_banner, _banner_size]]:
		var label: Label = pair[0]
		var font_size: int = pair[1]
		if not label.visible or label.text == "" or label.position.y < HERO_FEET_SCREEN_MAX:
			continue
		var font: Font = label.get_theme_font("font")
		if font == null:
			font = ThemeDB.fallback_font
		var w := minf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 1120.0)
		var dest := subtitle_backing_rect(w, label.position.y, font_size)
		for cell in backing_cells(dest, subtitle_backing_src(dest)):
			_backing.draw_texture_rect_region(tex, cell.dest, cell.src, Color(BACKING_TINT, BACKING_ALPHA * float(cell.a)))


## 頭目名字字的上下範圍（_draw_boss_bar 畫在血條上方，基線 BOSS_BAR_Y − 34）
const BOSS_BAR_Y := 672.0


static func boss_name_band() -> Vector2:
	var baseline := BOSS_BAR_Y - 34.0
	return Vector2(baseline - BOSS_NAME_SIZE, baseline + BOSS_NAME_SIZE * 0.3)


## 技能欄的範圍（左下四格）
static func skill_bar_rect(count: int = 4) -> Rect2:
	var size := 52.0
	var gap := 10.0
	# 格子外框圖往外 7、按鍵名稱字在格子上方 12–25
	return Rect2(24.0 - 7.0, 720.0 - size - 22.0 - 25.0, count * size + (count - 1) * gap + 14.0, size + 25.0 + 7.0)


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
	# 星辰被動：燈火條右邊的小圓章（美術部 star_charm.png）。底是暗的整顆，集氣時由下往上亮起來，發動時整顆亮、微微閃
	if star_ratio >= 0.0 and ui.has("star_charm"):
		_draw_star_charm(c, Vector2(e.end.x + 24.0, e.get_center().y))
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


func _draw_star_charm(c: Control, sc: Vector2) -> void:
	var tex: Texture2D = ui.star_charm
	var k := STAR_CHARM_K
	var dest := Rect2(sc - STAR_CHARM_CENTER * k, STAR_CHARM_SIZE * k)
	if star_active:
		var pulse := 0.5 + 0.5 * sin(_now / 140.0)
		c.draw_texture_rect(tex, dest, false, Color(1, 1, 1).lerp(Color(1.25, 1.2, 1.1), pulse))
		return
	c.draw_texture_rect(tex, dest, false, Color(0.35, 0.35, 0.4))
	var r := clampf(star_ratio, 0.0, 1.0)
	if r <= 0.0:
		return
	var src_h := STAR_CHARM_SIZE.y * r
	c.draw_texture_rect_region(tex, Rect2(dest.position.x, dest.end.y - dest.size.y * r, dest.size.x, dest.size.y * r),
		Rect2(0, STAR_CHARM_SIZE.y - src_h, STAR_CHARM_SIZE.x, src_h))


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
	var r := Rect2((1280.0 - w) / 2.0, BOSS_BAR_Y, w, 12)
	var frame := Color(0.62, 0.5, 0.32)
	_bar(c, r, boss_ratio, _boss_trail, Color(0.66, 0.42, 0.3), Color(0.86, 0.62, 0.42), frame, "boss_frame")
	if boss_shell:
		c.draw_rect(Rect2(r.position, Vector2(w * boss_ratio, r.size.y)), Color(0.7, 0.85, 0.95, 0.45 + 0.15 * sin(_now / 200.0)))
	for k: float in [0.6, 0.3]:
		var tx := r.position.x + w * k
		c.draw_line(Vector2(tx, r.position.y - 3), Vector2(tx, r.end.y + 3), Color(1, 0.95, 0.85, 0.6), 1.5)
	c.draw_string(font, Vector2(r.position.x, r.position.y - (34 if ui.has("boss_frame") else 10)), boss_name, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.97, 0.92, 0.82))
