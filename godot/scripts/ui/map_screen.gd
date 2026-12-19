class_name MapScreen
extends Control
## 地圖畫面骨架（Kai 12/18 整座城一張大地圖）：去過的房間照全城方格畫出來，目前的房間亮、主角的位置有記號。
## 地圖 UI 的美術還沒到（要美術部的圖見交接單），先用現有的 UI 圖，不用程式畫的幾何圖形：
##   房間框   → HUD 技能格 slot.png 九宮格（四角的菱形固定、邊拉長），框和框之間留縫不重疊
##   你在這裡 → 對話框的星護符 star_charm.png
##   底       → 暫停選單同一張壓暗的夜景（MenuArt.draw_pause_backdrop）
##   選中條   → 選項高亮條 choice_highlight（MenuArt.draw_highlight）
## 操作：地圖鍵（Tab、M、手把 Back）、Esc、滑鼠右鍵、點「〈 返回」關掉；滑鼠滑過房間顯示名字、按住左鍵拖曳移動、滾輪縮放；
## 方向鍵、十字鍵移動。打開時世界暫停（get_tree().paused，由開地圖的場景負責）。

signal closed

const SLOT := "res://assets/ui/slot.webp"
const CHARM := "res://assets/ui/panels/star_charm.webp"
## slot.png 128×125：四角（含菱形）切 36 px
const SLOT_CORNER := 36.0
## 框在地圖上的角大小（原圖角 36 × 這個倍數）
const CORNER_K := 0.42
## 地圖畫在這個範圍裡（畫面座標）
const AREA := Rect2(140, 140, 1000, 420)
## 相鄰兩間房的框之間留的縫（每邊縮 GAP px）
const GAP := 3.0
const ZOOM_MIN := 0.5
const ZOOM_MAX := 2.5
const PAN_KEY_PX := 12.0
const BACK_AT := Vector2(290, 650)
const BACK_HIT := Rect2(180, 626, 220, 48)
const CHARM_PX := 30.0
## 房間框的顏色：目前的房間暖亮、滑過的房間亮、其他去過的房間灰暗（都不超過原圖亮度）
const TINT_CURRENT := Color(1.0, 0.9, 0.7, 1.0)
const TINT_HOVER := Color(0.95, 0.93, 0.88, 1.0)
const TINT_SEEN := Color(0.62, 0.62, 0.66, 0.9)

var map: RoomMap
var current := ""
var player_pos := Vector2.ZERO
var seen: Array = []
var hover := ""
var hover_back := false
var zoom := 1.0
var pan := Vector2.ZERO
var _drag_from := Vector2.ZERO
var _dragging := false
var _pressed_on := ""
var _key_was := {}
var opened_ms := 0.0
var marks: Array = []
## 記號（試玩回報 #5：地圖只有空框）：燈臺用技能欄的「舉燈」圖示縮小（只縮不放大），點亮的暖亮、沒點的灰暗；
## 頭目用字標「頭目」。都是現有的圖和字，不用程式畫幾何圖形
const LAMP_ICON := "res://assets/ui/skill_4.webp"
const MARK_PX := 30.0
const LAMP_LIT := Color(1.0, 0.92, 0.72, 1.0)
const LAMP_UNLIT := Color(0.42, 0.42, 0.48, 0.6)
const BOSS_MARK := "頭目"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit_viewport()
	if not get_viewport().size_changed.is_connected(_fit_viewport):
		get_viewport().size_changed.connect(_fit_viewport)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	focus_mode = Control.FOCUS_NONE
	visible = false


## 掛在 CanvasLayer 底下（暫停選單、地圖）時沒有父 Control 可以撐滿，大小會是 0，滑鼠點不到任何東西
## （Kai 12/19：暫停選單、設定頁、地圖都不能用滑鼠點）。明確設成整個畫面大小，畫面大小變了跟著變
func _fit_viewport() -> void:
	position = Vector2.ZERO
	size = fit_size(get_viewport_rect().size)


## 畫面大小；視窗還沒有大小（無畫面測試）時用專案設定的 1280×720
static func fit_size(viewport: Vector2) -> Vector2:
	if viewport.x > 0.0 and viewport.y > 0.0:
		return viewport
	return Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 1280)),
		float(ProjectSettings.get_setting("display/window/size/viewport_height", 720)))


## 打開：哪一張地圖、主角在哪一間、主角的世界座標（seen 傳空的就讀 Explore）
## marks：地圖上的記號 [{"kind": "lamp"／"boss", "pos": 世界座標, "lit": bool}]（只畫在去過的房間裡）
func open_map(m: RoomMap, current_id: String, pos: Vector2, seen_ids: Array = [], marks_in: Array = []) -> void:
	map = m
	marks = marks_in
	current = current_id
	player_pos = pos
	seen = seen_ids if not seen_ids.is_empty() else Explore.seen(m.area)
	if current != "" and not seen.has(current):
		seen.append(current)
	zoom = 1.0
	pan = Vector2.ZERO
	hover = ""
	hover_back = false
	_dragging = false
	# 開地圖那一下還按著的鍵不算（不會一打開就關掉）
	for key in ["map", "pause", "cancel"]:
		_key_was[key] = true
	opened_ms = float(Time.get_ticks_msec())
	visible = true
	queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


## ---- 版面（純計算，測試用） ----

## 去過的房間在畫面上的框：{房間 id: Rect2}。整張（去過的部分）縮放置中放進 area，再乘 zoom、加 pan；每個框四邊縮 GAP
static func layout(m: RoomMap, seen_ids: Array, area: Rect2, z: float, p: Vector2) -> Dictionary:
	var out := {}
	var box := Rect2()
	var first := true
	for r in m.rooms:
		if not seen_ids.has(String(r.id)):
			continue
		box = (r.rect as Rect2) if first else box.merge(r.rect)
		first = false
	if first or box.size.x <= 0.0 or box.size.y <= 0.0:
		return out
	var k := minf(area.size.x / box.size.x, area.size.y / box.size.y) * 0.92 * z
	var origin := area.get_center() - box.get_center() * k + p
	for r in m.rooms:
		if not seen_ids.has(String(r.id)):
			continue
		var rr: Rect2 = r.rect
		out[String(r.id)] = Rect2(origin + rr.position * k, rr.size * k).grow(-GAP)
	return out


## 世界座標 → 地圖上的點（和 layout 同一個縮放）
static func world_to_map(m: RoomMap, seen_ids: Array, area: Rect2, z: float, p: Vector2, world: Vector2) -> Vector2:
	var box := Rect2()
	var first := true
	for r in m.rooms:
		if seen_ids.has(String(r.id)):
			box = (r.rect as Rect2) if first else box.merge(r.rect)
			first = false
	if first:
		return area.get_center()
	var k := minf(area.size.x / box.size.x, area.size.y / box.size.y) * 0.92 * z
	return area.get_center() - box.get_center() * k + p + world * k


## 這一點底下是哪一間（沒有回傳 ""）
static func room_under(rects: Dictionary, at: Vector2) -> String:
	for id in rects:
		if (rects[id] as Rect2).has_point(at):
			return String(id)
	return ""


## 九宮格：slot.png 的四角固定（縮成 corner），四邊和中間拉長。回傳 [{dest, src}]（測試用）
static func frame_cells(dest: Rect2, tex_size: Vector2, corner_src: float, corner: float) -> Array:
	var c := minf(corner, minf(dest.size.x, dest.size.y) / 2.0)
	var s := corner_src
	var xs := [dest.position.x, dest.position.x + c, dest.end.x - c, dest.end.x]
	var ys := [dest.position.y, dest.position.y + c, dest.end.y - c, dest.end.y]
	var sx := [0.0, s, tex_size.x - s, tex_size.x]
	var sy := [0.0, s, tex_size.y - s, tex_size.y]
	var out: Array = []
	for j in 3:
		for i in 3:
			# 中間那格是框裡面（透明），不畫
			if i == 1 and j == 1:
				continue
			var d := Rect2(xs[i], ys[j], float(xs[i + 1]) - float(xs[i]), float(ys[j + 1]) - float(ys[j]))
			if d.size.x <= 0.0 or d.size.y <= 0.0:
				continue
			out.append({"dest": d, "src": Rect2(sx[i], sy[j], float(sx[i + 1]) - float(sx[i]), float(sy[j + 1]) - float(sy[j]))})
	return out


func rects() -> Dictionary:
	if map == null:
		return {}
	return layout(map, seen, AREA, zoom, pan)


## ---- 輸入 ----

func _process(_delta: float) -> void:
	if not visible:
		return
	# 地圖鍵、Esc、暫停鍵關掉（放開過再按才算，開地圖那一下按著的不算）
	var keys := {"map": Input.is_action_pressed("map"), "pause": Input.is_action_pressed("pause"),
		"cancel": Input.is_action_pressed("ui_cancel")}
	for key in keys:
		var down: bool = keys[key]
		var was: bool = _key_was.get(key, false)
		_key_was[key] = down
		if down and not was:
			close()
			return
	var axis := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if axis != Vector2.ZERO:
		pan -= axis * PAN_KEY_PX
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		var at: Vector2 = event.position
		if _dragging:
			pan += at - _drag_from
			_drag_from = at
		var h := room_under(rects(), at)
		var hb := BACK_HIT.has_point(at)
		if h != hover or hb != hover_back or _dragging:
			hover = h
			hover_back = hb
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom = clampf(zoom * 1.15, ZOOM_MIN, ZOOM_MAX)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom = clampf(zoom / 1.15, ZOOM_MIN, ZOOM_MAX)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			close()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressed_on = "back" if BACK_HIT.has_point(mb.position) else "map"
				_dragging = _pressed_on == "map"
				_drag_from = mb.position
			else:
				_dragging = false
				if _pressed_on == "back" and BACK_HIT.has_point(mb.position):
					close()
				_pressed_on = ""
		accept_event()
		queue_redraw()


## ---- 畫 ----

func _draw() -> void:
	if map == null:
		return
	MenuArt.draw_pause_backdrop(self)
	MenuArt.text(self, Vector2(640, 72), "地圖　・　%s" % map.title, 30, MenuScreen.GOLD, 0, MenuScreen.TITLE_OUTLINE)
	MenuArt.draw_flourish(self, Vector2(640, 104), 0.85)
	var slot := MenuArt.load_path(SLOT)
	var rs := rects()
	for id in rs:
		var tint := TINT_SEEN
		if id == current:
			tint = TINT_CURRENT
		elif id == hover:
			tint = TINT_HOVER
		if slot != null:
			for cell in frame_cells(rs[id], slot.get_size(), SLOT_CORNER, SLOT_CORNER * CORNER_K):
				draw_texture_rect_region(slot, cell.dest, cell.src, tint)
	_draw_marks(rs)
	var charm := MenuArt.load_path(CHARM)
	if charm != null and rs.has(current):
		var at := world_to_map(map, seen, AREA, zoom, pan, player_pos + Vector2(0.0, -32.0))
		draw_texture_rect(charm, Rect2(at - Vector2(CHARM_PX, CHARM_PX) / 2.0, Vector2(CHARM_PX, CHARM_PX)), false)
	# 下面一行：滑過的房間名字（沒有就是目前的房間）、探索了幾間
	var show_id := hover if hover != "" else current
	var room_name := String(map.get_room(show_id).get("name", ""))
	if room_name != "":
		var label := ("目前　" if show_id == current else "") + room_name
		MenuArt.draw_highlight(self, Vector2(640, 596), 420.0, 0.5, 0.45)
		MenuArt.text(self, Vector2(640, 596), label, 24, MenuScreen.INFO, 0, MenuScreen.LABEL_OUTLINE)
	MenuArt.text(self, Vector2(1100, 596), "已探索 %d／%d" % [rs.size(), map.rooms.size()], 18, MenuScreen.PALE, 1, MenuScreen.TEXT_OUTLINE)
	if hover_back:
		MenuArt.draw_highlight(self, BACK_AT, 220.0, 0.5, 0.35)
	MenuArt.text(self, BACK_AT, "〈 返回", 22, MenuScreen.PALE, 0, MenuScreen.LABEL_OUTLINE)
	MenuArt.text(self, Vector2(1100, 650), "Tab、M 關閉　拖曳移動　滾輪縮放", 18, Color(MenuScreen.PALE, 0.8), 1, MenuScreen.TEXT_OUTLINE)
	_draw_legend()


## 只留落在去過的房間裡的記號
func visible_marks() -> Array:
	var out: Array = []
	if map == null:
		return out
	for mk in marks:
		var id := map.room_at(mk.pos)
		if id != "" and seen.has(id):
			out.append(mk)
	return out


## 圖例：左下（「〈 返回」上面那一行的左邊，不碰中間的房間名字條）亮燈「已點亮」、灰燈「未點亮」
const LEGEND_AT := Vector2(180, 596)


func _draw_legend() -> void:
	var lamp := MenuArt.load_path(LAMP_ICON)
	if lamp == null or visible_marks().filter(func(mk): return mk.kind == "lamp").is_empty():
		return
	var x := LEGEND_AT.x
	for item in [[LAMP_LIT, "已點亮"], [LAMP_UNLIT, "未點亮"]]:
		var px := minf(22.0, lamp.get_size().x)
		draw_texture_rect(lamp, Rect2(Vector2(x, LEGEND_AT.y - px / 2.0), Vector2(px, px)), false, item[0])
		x += px + 6.0
		MenuArt.text(self, Vector2(x, LEGEND_AT.y), item[1], 18, Color(MenuScreen.PALE, 0.85), -1, MenuScreen.TEXT_OUTLINE)
		x += MenuArt.text_width(item[1], 18) + 18.0


func _draw_marks(rs: Dictionary) -> void:
	if rs.is_empty():
		return
	var lamp := MenuArt.load_path(LAMP_ICON)
	for mk in visible_marks():
		var at := world_to_map(map, seen, AREA, zoom, pan, mk.pos + Vector2(0.0, -40.0))
		if mk.kind == "lamp" and lamp != null:
			var px := minf(MARK_PX, lamp.get_size().x)
			draw_texture_rect(lamp, Rect2(at - Vector2(px, px) / 2.0, Vector2(px, px)), false, LAMP_LIT if mk.get("lit", false) else LAMP_UNLIT)
		elif mk.kind == "boss":
			MenuArt.text(self, at, BOSS_MARK, 16, MenuScreen.GOLD, 0, MenuScreen.LABEL_OUTLINE)
