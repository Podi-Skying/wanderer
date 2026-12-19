class_name MenuArt
extends RefCounted
## 選單用的美術圖（設計部 menus.md 第 6 節、美術 sprint3-art-lantern-menu 第二節 M1–M8）。
## 新圖放進 godot/assets/ui/menu/（或美術交接單寫的 ui/title/、ui/hud/）就會自動換上；切圖的數字寫在 ui/menu/menu.json。
## 新圖還沒到時用現有的 UI 圖暫代（不用程式畫的幾何圖形）：
##   title_bg       → environment/far/night3.webp（沙城夜景）裁 16:9、壓暗
##   menu_panel     → 對話框面板 dialogue_panel 縮小當「標題牌」，選項排在下面（不拉高面板）
##   settings_panel → 同上
##   selector_arrow → HUD 短條 bar_short 左端的菱形尖端（右箭頭水平翻轉）
##   slider_knob    → 選項高亮條 choice_highlight 的菱形
##   title_flourish → HUD 短條 bar_short 整條（兩端菱形的細線）
##   settings_icon  → 能力圓章 ability_4 的外環＋石板底（HUD 用 shader 合成，見 hud.gd），中間程式字型「‖」
##   page_turn      → 沒有可借的圖：轉場改成整個畫面淡出淡入

const META_PATH := "res://assets/ui/menu/menu.json"
## 每張圖可以放的位置（前面的優先）
const PATHS := {
	"title_bg": ["menu/title_bg", "title/title_bg"],
	"page_turn": ["menu/page_turn", "title/page_turn"],
	"menu_panel": ["menu/menu_panel"],
	"settings_panel": ["menu/settings_panel"],
	"slider_knob": ["menu/slider_knob"],
	"selector_arrow": ["menu/selector_arrow"],
	"settings_icon": ["menu/settings_icon", "hud/settings_icon"],
	"title_flourish": ["menu/title_flourish", "title/title_flourish"],
}
const ART_EXTENSIONS := [".webp", ".png", ".jpg"]
const UI_ROOT := "res://assets/ui/"
## 暫代圖
const STAND_IN_BG := "res://assets/environment/far/night3.webp"
## night3 2172×724：取左邊有月亮的 16:9（1287×724 → 1280×720，幾乎 1:1）
const STAND_IN_BG_SRC := Rect2(0, 0, 1287, 724)
const STAND_IN_BG_TINT := Color(0.62, 0.62, 0.68)
const BAR_SHORT := "res://assets/ui/bar_short.webp"
## bar_short 左端的菱形尖端（frames.json：左端 0–30）
const ARROW_SRC := Rect2(0, 0, 30, 36)
const CHOICE_HIGHLIGHT := "res://assets/ui/panels/choice_highlight.webp"
## choice_highlight 左邊的菱形（panels.json diamond_x 40–112，看得到的 y 24–98）
const KNOB_SRC := Rect2(40, 24, 72, 74)

static var _cache := {}
static var _meta: Dictionary = {}
static var _meta_read := false


## 新圖的路徑（沒有回傳 ""）
static func path_of(key: String) -> String:
	for rel in PATHS.get(key, []):
		for ext in ART_EXTENSIONS:
			if ResourceLoader.exists(UI_ROOT + rel + ext):
				return UI_ROOT + rel + ext
	return ""


## 新圖到了沒
static func has(key: String) -> bool:
	return path_of(key) != ""


static func tex(key: String) -> Texture2D:
	if not _cache.has(key):
		var p := path_of(key)
		_cache[key] = load(p) if p != "" else null
	return _cache[key]


static func load_path(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


## ui/menu/menu.json（技術美術切圖時寫的數字）；沒有就 {}
static func meta(key: String) -> Dictionary:
	if not _meta_read:
		_meta_read = true
		if FileAccess.file_exists(META_PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
			if parsed is Dictionary:
				_meta = parsed
	var m: Variant = _meta.get(key, {})
	return m if m is Dictionary else {}


static func font() -> Font:
	return DialogueBox.ui_font()


## ---- 畫圖（全部是美術圖或程式字型） ----

## 全畫面背景：M1 到了畫 M1；沒有就畫沙城夜景暫代（壓暗）。k 是額外的亮度（製作名單壓暗 0.45）
static func draw_background(c: CanvasItem, k: float = 1.0, alpha: float = 1.0) -> void:
	var t := tex("title_bg")
	if t != null:
		c.draw_texture_rect(t, Rect2(0, 0, 1280, 720), false, Color(k, k, k, alpha))
		return
	var bg := load_path(STAND_IN_BG)
	if bg != null:
		var tint := STAND_IN_BG_TINT * k
		c.draw_texture_rect_region(bg, Rect2(0, 0, 1280, 720), STAND_IN_BG_SRC, Color(tint, alpha))


## 暫停選單的暫代底（QA3-07）：M3 menu_panel／M4 settings_panel 還沒到時，暫停的各頁先用標題同一張夜景、
## 再壓暗到 PAUSE_BACKDROP_K，整個蓋住遊戲畫面（不透明），字不會壓在主角、小怪、血條上。新圖到了 menu_screen 就不畫這張
const PAUSE_BACKDROP_K := 0.55


static func draw_pause_backdrop(c: CanvasItem, alpha: float = 1.0) -> void:
	draw_background(c, PAUSE_BACKDROP_K, alpha)


## 暫代底的實際顏色倍率（沒有 M1 時是夜景的 tint × k；測試用來確認不會過亮）
static func pause_backdrop_tint() -> Color:
	if tex("title_bg") != null:
		return Color(PAUSE_BACKDROP_K, PAUSE_BACKDROP_K, PAUSE_BACKDROP_K)
	return STAND_IN_BG_TINT * PAUSE_BACKDROP_K


## 選中列的高亮條（和對話選項同一張 choice_highlight：兩端菱形固定、中間段接長）
## 中間段比原圖中段（512 px）寬時，不一次拉長，改成同一段重複貼幾次、每段都不比原圖寬（美術總監 D：設定頁 960 寬原本被拉 1.52 倍）
const HIGHLIGHT_EDGE := 120.0


static func draw_highlight(c: CanvasItem, center: Vector2, width: float, k: float = 0.75, alpha: float = 1.0) -> void:
	var t := load_path(CHOICE_HIGHLIGHT)
	if t == null:
		return
	var h := 122.0 * k
	var dest := Rect2(center.x - width / 2.0, center.y - h / 2.0 + 4.0 * k, width, h)
	var w := float(t.get_width())
	var edge := HIGHLIGHT_EDGE
	var el := edge * k
	var col := Color(1, 1, 1, alpha)
	c.draw_texture_rect_region(t, Rect2(dest.position, Vector2(el, h)), Rect2(0, 0, edge, 122), col)
	var x := dest.position.x + el
	for piece_w in highlight_mid_pieces(width - el * 2.0, w - edge * 2.0):
		c.draw_texture_rect_region(t, Rect2(x, dest.position.y, piece_w, h), Rect2(edge, 0, w - edge * 2.0, 122), col)
		x += piece_w
	c.draw_texture_rect_region(t, Rect2(dest.end.x - el, dest.position.y, el, h), Rect2(w - edge, 0, edge, 122), col)


## 高亮條要多寬才不會讓兩端的菱形蓋到字：字寬＋兩端花邊（HIGHLIGHT_EDGE × k）＋留白（Kai 12/19：圖庫選取框蓋到名字）
static func highlight_width(text_w: float, k: float, pad: float = 16.0) -> float:
	return text_w + 2.0 * HIGHLIGHT_EDGE * k + pad


## 高亮條中間段要貼幾段、每段多寬（純計算，測試用）：段數 = ceil(中段寬 ÷ 原圖中段寬)，每段一樣寬
static func highlight_mid_pieces(mid_w: float, src_mid_w: float) -> Array:
	if mid_w <= 0.0:
		return []
	var n := maxi(1, int(ceil(mid_w / src_mid_w)))
	var out: Array = []
	for i in n:
		out.append(mid_w / n)
	return out


## 標題牌（暫代面板）：對話框面板五段式縮小，不拉高（dest 的高度就是 446 × k）
## 對話框面板的石板只有 0.87 不透明；opaque 時同一張圖疊 OPAQUE_PASSES 次（1 − 0.13³ ≈ 0.998），後面的字不會透出來（QA3-08）。
## 顏色就是原本的石板色，不另外畫底
const OPAQUE_PASSES := 3


static func draw_plaque(c: CanvasItem, dest: Rect2, k: float, alpha: float = 1.0, opaque: bool = false) -> void:
	var meta := DialogueBox.panel_meta()
	var t := load_path(DialogueBox.PANEL_DIR + "dialogue_panel.webp")
	if t == null or not meta.has("dialogue_panel"):
		return
	var cells := DialogueBox.five_slice_cells(meta.dialogue_panel, dest, k)
	for _pass in (OPAQUE_PASSES if opaque else 1):
		for cell in cells:
			c.draw_texture_rect_region(t, cell.dest, cell.src, Color(1, 1, 1, alpha))


## 疊 passes 次之後石板的不透明度
static func stacked_alpha(slate_alpha: float, passes: int) -> float:
	return 1.0 - pow(1.0 - slate_alpha, passes)


## 暫代標題牌的大小（寬 w、縮放 k）
static func plaque_rect(center_x: float, top: float, w: float, k: float) -> Rect2:
	return Rect2(center_x - w / 2.0, top, w, 446.0 * k)


## M3 menu_panel：整張縮到 dest 的寬，中段「裁短」到 dest 的高（不拉伸）；menu.json 有 top_h、bottom_h（原圖像素）
static func draw_menu_panel(c: CanvasItem, dest: Rect2, alpha: float = 1.0) -> void:
	var t := tex("menu_panel")
	if t == null:
		return
	for cell in cut_cells(t.get_size(), meta("menu_panel"), dest):
		c.draw_texture_rect_region(t, cell.dest, cell.src, Color(1, 1, 1, alpha))


## 三段裁切：上段、下段照比例，中段從原圖正中間取需要的高度（原圖不夠高才拉，不會發生在設計的尺寸）
static func cut_cells(size: Vector2, m: Dictionary, dest: Rect2) -> Array:
	var k := dest.size.x / size.x
	var top_h := float(m.get("top_h", size.y * 0.3))
	var bottom_h := float(m.get("bottom_h", size.y * 0.3))
	var mid_dest := dest.size.y - (top_h + bottom_h) * k
	if mid_dest <= 0.0:
		return [{"dest": dest, "src": Rect2(Vector2.ZERO, size)}]
	var mid_src_h := mini(int(mid_dest / k), int(size.y - top_h - bottom_h))
	var mid_from := top_h + (size.y - top_h - bottom_h - mid_src_h) / 2.0
	return [
		{"dest": Rect2(dest.position, Vector2(dest.size.x, top_h * k)), "src": Rect2(0, 0, size.x, top_h)},
		{"dest": Rect2(dest.position.x, dest.position.y + top_h * k, dest.size.x, mid_dest), "src": Rect2(0, mid_from, size.x, mid_src_h)},
		{"dest": Rect2(dest.position.x, dest.end.y - bottom_h * k, dest.size.x, bottom_h * k), "src": Rect2(0, size.y - bottom_h, size.x, bottom_h)},
	]


## M4 settings_panel：整張縮到 dest
static func draw_settings_panel(c: CanvasItem, dest: Rect2, alpha: float = 1.0) -> void:
	var t := tex("settings_panel")
	if t != null:
		c.draw_texture_rect(t, dest, false, Color(1, 1, 1, alpha))


## 「◀ 值 ▶」箭頭：M6 到了用 M6（右箭頭水平翻轉），沒有用 bar_short 左端的菱形尖端
static func draw_arrow(c: CanvasItem, center: Vector2, right: bool, alpha: float = 1.0, size: Vector2 = Vector2(24, 28)) -> void:
	var t := tex("selector_arrow")
	var src := Rect2(Vector2.ZERO, t.get_size()) if t != null else ARROW_SRC
	if t == null:
		t = load_path(BAR_SHORT)
		if t == null:
			return
	var dest := Rect2(center - size / 2.0, size)
	if right:
		# 寬度給負的：水平翻轉
		dest = Rect2(dest.end.x, dest.position.y, -dest.size.x, dest.size.y)
	c.draw_texture_rect_region(t, dest, src, Color(1, 1, 1, alpha))


## 滑桿旋鈕：M5，沒有用選項高亮條的菱形
static func draw_knob(c: CanvasItem, center: Vector2, alpha: float = 1.0) -> void:
	var t := tex("slider_knob")
	var src := Rect2(Vector2.ZERO, t.get_size()) if t != null else KNOB_SRC
	if t == null:
		t = load_path(CHOICE_HIGHLIGHT)
		if t == null:
			return
	c.draw_texture_rect_region(t, Rect2(center - Vector2(14, 14), Vector2(28, 28)), src, Color(1, 1, 1, alpha))


## 標題字下的花飾線：M8（360 寬），沒有用 bar_short（兩端菱形的細線，0.91 倍）
static func draw_flourish(c: CanvasItem, center: Vector2, alpha: float = 1.0) -> void:
	var t := tex("title_flourish")
	if t != null:
		var k := 360.0 / t.get_width()
		var s := t.get_size() * k
		c.draw_texture_rect(t, Rect2(center - s / 2.0, s), false, Color(1, 1, 1, alpha))
		return
	var bar := load_path(BAR_SHORT)
	if bar != null:
		var s2 := bar.get_size() * (360.0 / bar.get_width())
		c.draw_texture_rect(bar, Rect2(center - s2 / 2.0, s2), false, Color(1.0, 0.92, 0.75, alpha))


## 程式字型的字（含外框）；align：-1 靠左（x 是左緣）、0 置中（x 是中心）、1 靠右（x 是右緣）
static func text(c: CanvasItem, at: Vector2, s: String, size: int, color: Color, align: int = 0, outline: int = 6, spacing: float = 0.0) -> void:
	var f := font()
	var w := text_width(s, size, spacing)
	var x := at.x - (w / 2.0 if align == 0 else (w if align > 0 else 0.0))
	var base := Vector2(x, at.y + size * 0.36)
	var oc := Color(0, 0, 0, 0.85 * color.a)
	if spacing == 0.0:
		if outline > 0:
			c.draw_string_outline(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, oc)
		c.draw_string(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		return
	var cx := base.x
	for ch in s:
		if outline > 0:
			c.draw_string_outline(f, Vector2(cx, base.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, oc)
		c.draw_string(f, Vector2(cx, base.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		cx += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + spacing


static func text_width(s: String, size: int, spacing: float = 0.0) -> float:
	var f := font()
	if spacing == 0.0:
		return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var w := 0.0
	for ch in s:
		w += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + spacing
	return w - spacing
