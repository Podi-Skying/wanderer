class_name DialogueBox
extends CanvasLayer
## 對話框：畫面下方的頭像、名字、台詞和選項。打開時世界暫停（main.gd 不更新關卡）。
## 操作：E / Space / X 下一句或確認，↑↓ 或 W/S 選選項，也可以直接按 1–4。
## 美術圖（任務單 #18，交接單 sprint1-ui-art-to-eng.md）：assets/ui/panels/ 的對話框面板（五段式拉伸）、
## 頭像框、選項高亮條。頭像圖放在 res://assets/portraits/<key>.png，畫在頭像框底下、圓形遮罩。
## 對話打開時 HUD 的技能欄、提示和字幕隱藏（Hud.dialogue_open），面板不會蓋到它們。
## 位置（Sprint 1 QA 複驗 P2：面板蓋住主角下半身）：依主角在畫面上的位置決定放上方或下方——
## 主角在畫面下半部（平常都是）時面板放上方（看得到的框離上緣 24 px，多的選項往下長），
## 這時左上的生命和燈火也收起來（Hud.dialogue_top）；頭像框和選項跟著面板走。
## 選好的那一邊若還是會壓到主角、另一邊不會，就換到另一邊（resolve_top）。

signal closed(talk_id: String)

const PORTRAIT_DIR := "res://assets/portraits/"
const PANEL_DIR := "res://assets/ui/panels/"
## 沒有頭像圖時，名字首字的顏色
const PORTRAIT_COLORS := {
	"cat": Color(0.92, 0.9, 0.84), "badger": Color(0.55, 0.52, 0.48), "rabbit": Color(0.86, 0.78, 0.72),
	"moren": Color(0.6, 0.64, 0.68), "owl": Color(0.66, 0.56, 0.42), "fox": Color(0.82, 0.55, 0.32),
}

## 面板縮放（交接單建議 0.6）；0–2 個選項時面板 1022×268，底邊在 y 715
const PANEL_K := 0.6
const PANEL_BASE := Rect2(129, 447, 1022, 268)
## 面板放上方時，看得到的框離畫面上緣多遠（面板圖四邊 24 px 透明，乘 PANEL_K）
const TOP_FRAME_Y := 24.0
## 主角在畫面上的大小（腳底往上，含耳朵和提燈；寬度左右各 50）
const HERO_SCREEN_H := 112.0
const HERO_SCREEN_HALF_W := 50.0
## 每多一個選項（超過 2 個）面板往上長一列
const ROW_H := 34.0
const RING_K := 0.36
const CHOICE_K := 0.75
const CHOICE_W := 690.0
## 文字位置（相對面板左上角）
const TEXT_X := 418.0
const NAME_DY := 92.0
const LINE_DY := 128.0
const CHOICE_DY := 165.0
const TEXT_W := 640.0
const CHOICE_TEXT_W := 480.0
## 台詞字級和行高（draw_multiline_string 用字型高度當行距；實際值在畫的時候用 font.get_height 量）
const LINE_SIZE := 23
const LINE_H := 30.0
const MAX_LINES := 3
const CONTINUE_DX := 820.0
const CONTINUE_DY := 213.0
## 選中的選項：亮金色條上用深墨色字（交接單第 4 節）；沒選中的照舊淺色
const CHOICE_ON_COLOR := Color(0.16, 0.1, 0.05)
const CHOICE_OFF_COLOR := Color(0.85, 0.82, 0.76)

const CIRCLE_MASK := """
shader_type canvas_item;
void fragment() {
	float d = distance(UV, vec2(0.5));
	COLOR.a *= 1.0 - smoothstep(0.47, 0.5, d);
}
"""

var dialogue: Dialogue
var selected := 0
## 面板現在在上方嗎（_layout_now 依主角位置決定，HUD 讀它收起左上的生命和燈火）
var top := false
## 打開時主角在畫面上的範圍（main.gd 傳進來；沒有就當成照舊放下方）
var hero_rect := Rect2()
var opened_at := 0.0
var _panel: Control
var _portrait_rect: TextureRect
var _front: Control
var _portraits := {}
var _art := {}
var _meta := {}


func _ready() -> void:
	layer = 12
	_load_art()
	_panel = _make_layer(_draw_panel)
	_portrait_rect = TextureRect.new()
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mask := Shader.new()
	mask.code = CIRCLE_MASK
	var mat := ShaderMaterial.new()
	mat.shader = mask
	_portrait_rect.material = mat
	_portrait_rect.visible = false
	add_child(_portrait_rect)
	_front = _make_layer(_draw_front)
	visible = false


func _make_layer(painter: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(painter)
	add_child(c)
	return c


func _load_art() -> void:
	_meta = panel_meta()
	for key in _meta:
		if ResourceLoader.exists(PANEL_DIR + key + ".png"):
			_art[key] = load(PANEL_DIR + key + ".png")


static func panel_meta() -> Dictionary:
	var meta_path := PANEL_DIR + "panels.json"
	if not FileAccess.file_exists(meta_path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	return parsed if parsed is Dictionary else {}


## 對話框各部分在 1280×720 畫面上的位置（純計算，給畫圖和測試用）。
## panel 是整張面板圖（含透明邊），frame 是看得到的框，text 是文字區（石板裡沒有藤葉的地方）。
## 有選項時，台詞每多一行，選項列往下讓一行、面板往上長一行（底邊不動），台詞不會壓到選項
## at_top：面板放上方，上緣固定、往下長
static func layout(choice_count: int, text_lines: int = 1, line_h: float = LINE_H, at_top: bool = false) -> Dictionary:
	var push := float(clampi(text_lines, 1, MAX_LINES) - 1) * line_h if choice_count > 0 else 0.0
	var extra := maxf(0.0, float(choice_count) - 2.0) * ROW_H + push
	var k := PANEL_K
	var panel_y := TOP_FRAME_Y - 24.0 * k if at_top else PANEL_BASE.position.y - extra
	var panel := Rect2(PANEL_BASE.position.x, panel_y, PANEL_BASE.size.x, PANEL_BASE.size.y + extra)
	# 面板圖四邊 24 px 透明（panels.json visible）
	var frame := panel.grow(-24.0 * k)
	# panels.json text_area 是 [x, y, 寬, 高]
	var text := Rect2(panel.position + Vector2(150, 104) * k, Vector2(1400 * k, 262 * k + extra))
	var ring := Rect2(panel.position + Vector2(62, 53), Vector2(475, 488) * RING_K)
	var hole := ring.position + Vector2(240, 247) * RING_K
	var rows: Array = []
	for i in choice_count:
		rows.append(panel.position.y + CHOICE_DY + push + i * ROW_H)
	return {
		"panel": panel, "frame": frame, "text": text, "ring": ring,
		"hole_center": hole, "portrait": Rect2(hole - Vector2(150, 150) * RING_K, Vector2(300, 300) * RING_K),
		"name": Vector2(TEXT_X, panel.position.y + NAME_DY),
		"line": Vector2(TEXT_X, panel.position.y + LINE_DY),
		"rows": rows,
		"more": Vector2(panel.position.x + CONTINUE_DX, panel.position.y + CONTINUE_DY),
	}


## 主角在畫面上的範圍：feet 是主角腳底的世界座標，cam_center 是鏡頭中心（已套用邊界），zoom 是鏡頭倍率
static func hero_screen_rect(feet: Vector2, cam_center: Vector2, zoom: float) -> Rect2:
	var at := (feet - cam_center) * zoom + Vector2(640, 360)
	return Rect2(at.x - HERO_SCREEN_HALF_W, at.y - HERO_SCREEN_H, HERO_SCREEN_HALF_W * 2.0, HERO_SCREEN_H)


## 製作人決定：主角在畫面下半部時面板放上方，否則放下方
static func prefer_top(hero: Rect2) -> bool:
	return hero.size.y > 0.0 and hero.get_center().y >= 360.0


## 最後放哪邊：先照 prefer_top；那一邊的框會壓到主角、另一邊不會，就換邊
static func resolve_top(hero: Rect2, choice_count: int, text_lines: int = 1, line_h: float = LINE_H) -> bool:
	var want := prefer_top(hero)
	if hero.size.y <= 0.0:
		return want
	var here: Rect2 = layout(choice_count, text_lines, line_h, want).frame
	var there: Rect2 = layout(choice_count, text_lines, line_h, not want).frame
	if here.intersects(hero) and not there.intersects(hero):
		return not want
	return want


## 選中那列的高亮條（0.75 倍、寬 690，只拉中間段）
static func choice_bar(row_center: float) -> Rect2:
	return Rect2(TEXT_X - 88.0, row_center - 46.0, CHOICE_W, 122.0 * CHOICE_K)


func is_open() -> bool:
	return dialogue != null and not dialogue.is_done()


func open(d: Dialogue, now: float, hero: Rect2 = Rect2()) -> void:
	hero_rect = hero
	dialogue = d
	dialogue.start()
	selected = 0
	opened_at = now
	visible = true
	_redraw()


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
	_redraw()
	if dialogue.is_done():
		visible = false
		var id := dialogue.id
		dialogue = null
		_portrait_rect.visible = false
		closed.emit(id)
		return false
	return true


func _redraw() -> void:
	if is_open():
		_layout_now()
	_panel.queue_redraw()
	_front.queue_redraw()
	_update_portrait()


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


func _font() -> Font:
	var font: Font = ThemeDB.fallback_font
	var theme_font: Variant = ProjectSettings.get_setting("gui/theme/custom_font", "")
	if theme_font is String and theme_font != "" and ResourceLoader.exists(theme_font):
		font = load(theme_font)
	return font


## 頭像：TextureRect 加圓形遮罩，放在頭像框的洞裡（框在 _front 畫在上面，頭像邊緣藏進框裡）
func _update_portrait() -> void:
	if not is_open():
		_portrait_rect.visible = false
		return
	var key := String(dialogue.node().get("portrait", "cat"))
	var tex := _portrait(key)
	_portrait_rect.visible = tex != null
	if tex == null:
		return
	var r: Rect2 = _layout_now().portrait
	_portrait_rect.texture = tex
	_portrait_rect.position = r.position
	_portrait_rect.size = r.size


## 目前這句台詞要幾行（用實際字型量），算出版面
func _layout_now() -> Dictionary:
	var font := _font()
	var text := String(dialogue.node().get("text", ""))
	var line_h := font.get_height(LINE_SIZE)
	var lines := 1
	if line_h > 0.0 and text != "":
		var size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, LINE_SIZE, MAX_LINES)
		lines = clampi(roundi(size.y / line_h), 1, MAX_LINES)
	var count := dialogue.choices().size()
	top = resolve_top(hero_rect, count, lines, line_h)
	return layout(count, lines, line_h, top)


func _draw_panel() -> void:
	if not is_open() or not _art.has("dialogue_panel"):
		return
	var lay := _layout_now()
	draw_five_slice(_panel, _art.dialogue_panel, _meta.dialogue_panel, lay.panel, PANEL_K)


## 對話框面板的五段式拉伸（交接單第 1 節）：橫向「左角｜可拉｜正中裝飾｜可拉｜右角」，縱向「上｜可拉｜下」。
## 固定段一律乘 k，多出來的寬度兩段可拉區平分、高度給中間那段，菱形和葉飾不會被拉扁。
static func draw_five_slice(c: CanvasItem, tex: Texture2D, meta: Dictionary, dest: Rect2, k: float) -> void:
	for cell in five_slice_cells(meta, dest, k):
		c.draw_texture_rect_region(tex, cell.dest, cell.src)


## 五段式的 15 格：每格 {"src": 圖上的區域, "dest": 畫面上的區域}（純計算，測試用）
static func five_slice_cells(meta: Dictionary, dest: Rect2, k: float) -> Array:
	var w := float(meta.w)
	var h := float(meta.h)
	var sx: Array = meta.stretch_x
	var a0 := float(sx[0][0])
	var a1 := float(sx[0][1])
	var b0 := float(sx[1][0])
	var b1 := float(sx[1][1])
	var src_x := [0.0, a0, a1, b0, b1, w]
	var fixed_w := (a0 + (b0 - a1) + (w - b1)) * k
	var stretch_each := maxf(0.0, dest.size.x - fixed_w) / 2.0
	var dest_w := [a0 * k, stretch_each, (b0 - a1) * k, stretch_each, (w - b1) * k]
	var y0 := float(meta.stretch_y[0])
	var y1 := float(meta.stretch_y[1])
	var src_y := [0.0, y0, y1, h]
	var dest_h := [y0 * k, maxf(0.0, dest.size.y - (y0 + h - y1) * k), (h - y1) * k]
	var out: Array = []
	var dy := dest.position.y
	for row in 3:
		var dx := dest.position.x
		for col in 5:
			out.append({
				"src": Rect2(src_x[col], src_y[row], src_x[col + 1] - src_x[col], src_y[row + 1] - src_y[row]),
				"dest": Rect2(dx, dy, dest_w[col], dest_h[row]),
			})
			dx += dest_w[col]
		dy += dest_h[row]
	return out


func _draw_front() -> void:
	if not is_open():
		return
	var c := _front
	var font := _font()
	var n := dialogue.node()
	var list := dialogue.choices()
	var lay := _layout_now()
	var key := String(n.get("portrait", "cat"))
	if _art.has("portrait_ring"):
		c.draw_texture_rect(_art.portrait_ring, lay.ring, false)
	if _portrait(key) == null:
		# 沒有頭像圖：只畫空框，名字首字寫在洞中間（不再用 draw_circle）
		var col: Color = PORTRAIT_COLORS.get(key.get_slice("_", 0), Color(0.8, 0.78, 0.72))
		var initial := String(n.get("speaker", "?")).left(1)
		c.draw_string(font, lay.hole_center + Vector2(-22, 16), initial, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, col)
	c.draw_string(font, lay.name, String(n.get("speaker", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.85, 0.55))
	c.draw_multiline_string(font, lay.line, String(n.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, LINE_SIZE, MAX_LINES, Color(1, 0.96, 0.88))
	if list.is_empty():
		c.draw_string(font, lay.more, "E 繼續 ▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.8, 0.7, 0.8))
		return
	for i in list.size():
		var on := i == selected
		var center: float = lay.rows[i]
		if on and _art.has("choice_highlight"):
			_draw_choice_bar(c, choice_bar(center))
		var line := "%d　%s" % [i + 1, String(list[i].text)]
		c.draw_string(font, Vector2(TEXT_X, center + 8.0), line, HORIZONTAL_ALIGNMENT_LEFT, CHOICE_TEXT_W, 21,
			CHOICE_ON_COLOR if on else CHOICE_OFF_COLOR)


## 選項高亮條：左右兩端（含菱形）固定、只拉中間段（0.75 倍時中段 510，對原圖 512 幾乎 1:1）
func _draw_choice_bar(c: CanvasItem, dest: Rect2) -> void:
	var tex: Texture2D = _art.choice_highlight
	var m: Dictionary = _meta.choice_highlight
	var w := float(m.w)
	var h := float(m.h)
	var edge := float(m.patch_margin.left)
	var edge_r := float(m.patch_margin.right)
	var el := edge * CHOICE_K
	var er := edge_r * CHOICE_K
	c.draw_texture_rect_region(tex, Rect2(dest.position, Vector2(el, dest.size.y)), Rect2(0, 0, edge, h))
	c.draw_texture_rect_region(tex, Rect2(dest.position.x + el, dest.position.y, dest.size.x - el - er, dest.size.y), Rect2(edge, 0, w - edge - edge_r, h))
	c.draw_texture_rect_region(tex, Rect2(dest.end.x - er, dest.position.y, er, dest.size.y), Rect2(w - edge_r, 0, edge_r, h))
