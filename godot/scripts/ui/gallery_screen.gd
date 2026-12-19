class_name GalleryScreen
extends Control
## 角色圖庫（標題畫面「角色圖庫」；設計部 docs/studio/design/character-gallery.md 第 3 節）。
## 清單頁（類別分頁＋角色格子）→ 詳細頁（左欄主視覺與名字、右邊各區塊分頁）→ 放大檢視。
## 全部是美術圖或程式字型：不畫矩形、格子框、色票（美術硬性規定，quality.md 第四節）。
## 介面零件 G1–G3（格子框、色票、分頁底）還沒畫：先只用字和設定圖本身，選中用選單同一張高亮條。
## 資料與分頁規則在 systems/gallery_data.gd。

signal closed
signal sound_requested(id: String)

const GOLD := MenuScreen.GOLD
const PALE := MenuScreen.PALE
const INFO := MenuScreen.INFO
const ON := MenuScreen.ON
const OUTLINE := MenuScreen.TEXT_OUTLINE

## 開頁、換頁後多久內不吃確認／返回（和標題一樣 250 ms 防連按）
const GUARD_MS := 250.0

## 清單頁（3.1）：每排 5 格 160×200、間距 24，第一排左上 (196,160)，第二排 y 384
const CARD := Vector2(160, 200)
const CARD_GAP := 24.0
const CARD_ORIGIN := Vector2(196, 160)
const PER_ROW := 5
const GROUP_TAB_Y := 120.0
const GROUP_TAB_W := 160.0

## 詳細頁（3.2）：左欄 400 寬；分頁 y 56；內容區 (420, 96, 840, 560)
const KEYART_BOX := Rect2(20, 32, 360, 300)
const TAB_Y := 56.0
const TAB_X0 := 420.0
const TAB_W_ALL := 840.0
const CONTENT := Rect2(420, 96, 840, 560)
const RIG_LIST_W := 220.0
const PALETTE_ROW_H := 34.0

## 按鈕（觸控目標至少 76 高）
const BACK_RECT := Rect2(20, 640, 200, 76)
const PREV_RECT := Rect2(30, 560, 170, 76)
const NEXT_RECT := Rect2(200, 560, 170, 76)

var list: Array = []
var view := "list"
var group_i := 0
var card_i := 0
## 詳細頁：目前角色在 list 裡的位置、分頁
var char_i := 0
var tab_i := 0
var device := "keyboard"
var instant := false
var page_ms := 0.0
var _hover := ""
var _press_target := ""
var _tex := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	focus_mode = Control.FOCUS_NONE
	position = Vector2.ZERO
	size = MenuScreen.fit_size(get_viewport_rect().size)


## 打開圖庫（從清單頁開始）。chars 給測試用；不給就讀 data/characters
func open(chars: Variant = null) -> void:
	list = chars if chars is Array else GalleryData.load_all()
	view = "list"
	group_i = 0
	card_i = 0
	visible = true
	_mark_page()


func _mark_page() -> void:
	page_ms = MenuScreen.now_ms()
	_press_target = ""
	queue_redraw()


func _guarded() -> bool:
	return not instant and MenuScreen.now_ms() - page_ms < GUARD_MS


## ---- 目前狀態 ----

func groups() -> Array:
	return GalleryData.groups_of(list)


func cards() -> Array:
	var gs := groups()
	if gs.is_empty():
		return []
	return GalleryData.in_group(list, String(gs[clampi(group_i, 0, gs.size() - 1)]))


func current() -> Dictionary:
	if list.is_empty():
		return {}
	return list[clampi(char_i, 0, list.size() - 1)]


func tabs() -> Array:
	return GalleryData.tabs_for(current())


func tab() -> String:
	var ts := tabs()
	return String(ts[clampi(tab_i, 0, ts.size() - 1)]) if not ts.is_empty() else ""


## 目前分頁顯示的那張圖（資料頁沒有圖；配色頁是材質圖）
func tab_image_block() -> String:
	match tab():
		"info", "":
			return ""
		"palette":
			return "material" if GalleryData.has_sheet(current(), "material") else ""
	return tab()


func open_detail(i: int) -> void:
	char_i = clampi(i, 0, list.size() - 1)
	tab_i = 0
	view = "detail"
	_mark_page()


func _switch_char(d: int) -> void:
	if list.is_empty():
		return
	var keep := tab()
	char_i = posmod(char_i + d, list.size())
	# 換角色時盡量停在同一種分頁
	var ts := tabs()
	tab_i = maxi(0, ts.find(keep))
	_tex.clear()
	queue_redraw()


func _switch_tab(d: int) -> void:
	var n := tabs().size()
	if n == 0:
		return
	tab_i = clampi(tab_i + d, 0, n - 1)
	queue_redraw()


## ---- 輸入 ----

## 一個邏輯按鍵（測試和自動截圖也直接呼叫）："up" "down" "left" "right" "accept" "cancel" "prev_group" "next_group" "next_char" "prev_char"
func handle(key: String) -> void:
	var guarded := _guarded()
	match view:
		"list":
			_handle_list(key, guarded)
		"detail":
			_handle_detail(key, guarded)
		"zoom":
			if key in ["accept", "cancel"] and not guarded:
				view = "detail"
				_mark_page()
	sound_requested.emit("menu")
	queue_redraw()


func _handle_list(key: String, guarded: bool) -> void:
	var n := cards().size()
	match key:
		"left":
			card_i = maxi(0, card_i - 1)
		"right":
			card_i = mini(n - 1, card_i + 1)
		"up":
			if card_i - PER_ROW >= 0:
				card_i -= PER_ROW
		"down":
			if card_i + PER_ROW < n:
				card_i += PER_ROW
		"prev_group", "next_group":
			var gs := groups().size()
			var g := clampi(group_i + (1 if key == "next_group" else -1), 0, maxi(0, gs - 1))
			if g != group_i:
				group_i = g
				card_i = 0
		"accept":
			if not guarded and n > 0:
				open_detail(list.find(cards()[card_i]))
		"cancel":
			if not guarded:
				_close()


func _handle_detail(key: String, guarded: bool) -> void:
	match key:
		"left", "prev_group":
			_switch_tab(-1)
		"right", "next_group":
			_switch_tab(1)
		"up", "prev_char":
			_switch_char(-1)
		"down", "next_char":
			_switch_char(1)
		"accept":
			if not guarded and tab_image_block() != "":
				view = "zoom"
				_mark_page()
		"cancel":
			if not guarded:
				# 回清單，游標停在這個角色
				var c := current()
				group_i = maxi(0, groups().find(String(c.group)))
				card_i = maxi(0, cards().find(c))
				view = "list"
				_mark_page()


func _close() -> void:
	visible = false
	_tex.clear()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		device = "keyboard"
		if event.echo and not (event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S]):
			return
		var key := _key_of(event)
		if key != "":
			handle(key)
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		device = "pad"
		var key := ""
		match event.button_index:
			JOY_BUTTON_DPAD_UP: key = "up"
			JOY_BUTTON_DPAD_DOWN: key = "down"
			JOY_BUTTON_DPAD_LEFT: key = "left"
			JOY_BUTTON_DPAD_RIGHT: key = "right"
			JOY_BUTTON_A: key = "accept"
			JOY_BUTTON_B: key = "cancel"
			JOY_BUTTON_LEFT_SHOULDER: key = "prev_group"
			JOY_BUTTON_RIGHT_SHOULDER: key = "next_group"
		if key != "":
			handle(key)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		device = "touch"


func _key_of(event: InputEventKey) -> String:
	match event.physical_keycode:
		KEY_TAB:
			return "prev_char" if event.shift_pressed else "next_char"
		KEY_Q:
			return "prev_group"
		KEY_E:
			return "next_group"
		KEY_W:
			return "up"
		KEY_S:
			return "down"
		KEY_A:
			return "left"
		KEY_D:
			return "right"
		KEY_BACKSPACE:
			return "cancel"
	if event.is_action_pressed("ui_up"):
		return "up"
	if event.is_action_pressed("ui_down"):
		return "down"
	if event.is_action_pressed("ui_left"):
		return "left"
	if event.is_action_pressed("ui_right"):
		return "right"
	if event.is_action_pressed("ui_accept"):
		return "accept"
	if event.is_action_pressed("ui_cancel"):
		return "cancel"
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var target := target_at(event.position)
		if target != _hover:
			_hover = target
			_hover_select(target)
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var target := target_at(event.position)
		if event.pressed:
			_press_target = target
			_hover_select(target)
		else:
			if target != "" and target == _press_target:
				click(target)
			_press_target = ""
		accept_event()
		queue_redraw()


func _hover_select(target: String) -> void:
	if view == "list" and target.begins_with("card:"):
		card_i = int(target.substr(5))


## 點一下（放開才執行；和標題一樣）
func click(target: String) -> void:
	if _guarded():
		return
	sound_requested.emit("menu")
	if target == "back":
		if view == "list":
			_close()
		else:
			handle("cancel")
		return
	match view:
		"list":
			if target.begins_with("card:"):
				card_i = int(target.substr(5))
				open_detail(list.find(cards()[card_i]))
			elif target.begins_with("group:"):
				group_i = int(target.substr(6))
				card_i = 0
		"detail":
			if target.begins_with("tab:"):
				tab_i = int(target.substr(4))
			elif target == "prev":
				_switch_char(-1)
			elif target == "next":
				_switch_char(1)
			elif target == "image":
				view = "zoom"
				_mark_page()
		"zoom":
			view = "detail"
			_mark_page()
	queue_redraw()


## ---- 版面（純計算） ----

static func card_rect(i: int) -> Rect2:
	var row := i / PER_ROW
	var col := i % PER_ROW
	return Rect2(CARD_ORIGIN + Vector2(col * (CARD.x + CARD_GAP), row * (CARD.y + CARD_GAP + 0.0)), CARD)


static func group_tab_center(i: int, count: int) -> Vector2:
	return Vector2(640.0 + (i - (count - 1) / 2.0) * GROUP_TAB_W, GROUP_TAB_Y)


static func tab_rect(i: int, count: int) -> Rect2:
	var w := TAB_W_ALL / maxf(1.0, float(count))
	return Rect2(TAB_X0 + w * i, TAB_Y - 30.0, w, 60.0)


## 目前分頁的圖要放在哪個框（骨架頁有掛點清單時右邊留給清單；配色頁上面留給色名）
func image_box() -> Rect2:
	var c := current()
	match tab():
		"rig":
			if not (c.rig_points as Array).is_empty():
				return Rect2(CONTENT.position, Vector2(CONTENT.size.x - RIG_LIST_W, CONTENT.size.y))
		"palette":
			var top := 16.0 + PALETTE_ROW_H * (c.palette as Array).size()
			return Rect2(CONTENT.position + Vector2(0, top), CONTENT.size - Vector2(0, top))
	return CONTENT


func hit_areas() -> Array:
	var out: Array = []
	out.append({"id": "back", "rect": BACK_RECT})
	match view:
		"list":
			var gs := groups()
			for i in gs.size():
				var c := group_tab_center(i, gs.size())
				out.append({"id": "group:%d" % i, "rect": Rect2(c.x - GROUP_TAB_W / 2.0, c.y - 30.0, GROUP_TAB_W, 60.0)})
			for i in cards().size():
				out.append({"id": "card:%d" % i, "rect": card_rect(i)})
		"detail":
			var ts := tabs()
			for i in ts.size():
				out.append({"id": "tab:%d" % i, "rect": tab_rect(i, ts.size())})
			if list.size() > 1:
				out.append({"id": "prev", "rect": PREV_RECT})
				out.append({"id": "next", "rect": NEXT_RECT})
			var t := _texture(GalleryData.sheet_path(current(), tab_image_block())) if tab_image_block() != "" else null
			if t != null:
				out.append({"id": "image", "rect": GalleryData.fit_rect(t.get_size(), image_box())})
		"zoom":
			out = [{"id": "zoom", "rect": Rect2(Vector2.ZERO, size)}]
	return out


func target_at(at: Vector2) -> String:
	for hit in hit_areas():
		if (hit.rect as Rect2).has_point(at):
			return String(hit.id)
	return ""


func _texture(path: String) -> Texture2D:
	if path == "":
		return null
	if not _tex.has(path):
		_tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex[path]


## ---- 畫 ----

func _draw() -> void:
	MenuArt.draw_background(self, 0.45 if view != "zoom" else 0.2)
	match view:
		"list":
			_draw_list()
		"detail":
			_draw_detail()
		"zoom":
			_draw_zoom()


func _draw_list() -> void:
	MenuArt.text(self, Vector2(640, 64), "角色圖庫", 30, GOLD, 0, MenuScreen.TITLE_OUTLINE)
	var gs := groups()
	for i in gs.size():
		var on := i == group_i
		var c := group_tab_center(i, gs.size())
		var label := String(GalleryData.GROUP_LABELS[gs[i]])
		if on:
			MenuArt.draw_highlight(self, c, maxf(GROUP_TAB_W, MenuArt.highlight_width(_text_w(label, 22), 0.45)), 0.45)
		MenuArt.text(self, c, label, 22, ON if on else PALE, 0, 0 if on else OUTLINE)
	var cs := cards()
	for i in cs.size():
		var r := card_rect(i)
		var on := i == card_i
		var t := _texture(GalleryData.sheet_path(cs[i], "keyart"))
		if t != null:
			var k := 1.0 if on else 0.7
			draw_texture_rect(t, card_image_rect(t.get_size(), r), false, Color(k, k, k))
		var name_at := r.position + Vector2(CARD.x / 2.0, CARD.x + 22.0)
		var nm := _short_name(cs[i])
		if on:
			MenuArt.draw_highlight(self, name_at, name_highlight_w(_text_w(nm, 20)), NAME_HIGHLIGHT_K)
		MenuArt.text(self, name_at, nm, 20, ON if on else PALE, 0, 0 if on else OUTLINE)
	if list.is_empty():
		MenuArt.text(self, Vector2(640, 360), "還沒有角色資料。", 22, PALE, 0, OUTLINE)
	_draw_back()
	_draw_hint("方向鍵 選擇　Q／E 分類　Enter 查看　Esc 返回", "十字鍵 選擇　LB／RB 分類　A 查看　B 返回")


## 格子裡的主視覺：等比例縮進正方形，貼正方形的下緣（橫圖不會浮在上面、和名字中間空一大塊）
static func card_image_rect(img: Vector2, card: Rect2) -> Rect2:
	var f := GalleryData.fit_rect(img, Rect2(card.position, Vector2(CARD.x, CARD.x)))
	return Rect2(f.position.x, card.position.y + CARD.x - f.size.y, f.size.x, f.size.y)


## 名字的選取條：寬到兩端菱形不蓋字，但不超過一格加間隔（不碰隔壁的名字）
const NAME_HIGHLIGHT_K := 0.36


static func name_highlight_w(text_w: float) -> float:
	return clampf(MenuArt.highlight_width(text_w, NAME_HIGHLIGHT_K), CARD.x + 16.0, CARD.x + CARD_GAP + 30.0)


func _text_w(text: String, size: int) -> float:
	var f := MenuArt.font()
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if f != null else text.length() * size


## 格子下的名字：「星穹書使・瑟蕾雅」這種有稱號的只放「・」後面的名字
static func _short_name(c: Dictionary) -> String:
	var n := String(c.name)
	var parts := n.split("・")
	return parts[parts.size() - 1] if parts.size() > 1 and String(c.id) != "whitecat" else n


func _draw_detail() -> void:
	var c := current()
	if c.is_empty():
		return
	# 左欄：主視覺（貼齊上緣）、名字、英文名、稱號、種族
	var y := KEYART_BOX.position.y
	var key := _texture(GalleryData.sheet_path(c, "keyart"))
	if key != null:
		var r := GalleryData.fit_rect(key.get_size(), KEYART_BOX)
		r.position.y = KEYART_BOX.position.y
		draw_texture_rect(key, r, false)
		y = r.end.y
	y += 40.0
	MenuArt.text(self, Vector2(200, y), String(c.name), 30, GOLD, 0, MenuScreen.TITLE_OUTLINE)
	y += 34.0
	if String(c.get("name_en", "")) != "":
		MenuArt.text(self, Vector2(200, y), String(c.name_en), 16, Color(PALE, 0.8), 0, OUTLINE)
		y += 34.0
	if String(c.get("title", "")) != "":
		MenuArt.text(self, Vector2(200, y), String(c.title), 18, INFO, 0, OUTLINE)
		y += 30.0
	var sub := GalleryData.subtitle(c)
	if sub != "":
		MenuArt.text(self, Vector2(200, y), sub, 18, Color(PALE, 0.9), 0, OUTLINE)
	if list.size() > 1:
		MenuArt.text(self, PREV_RECT.get_center(), "〈 上一個", 20, GOLD if _hover == "prev" else PALE, 0, OUTLINE)
		MenuArt.text(self, NEXT_RECT.get_center(), "下一個 〉", 20, GOLD if _hover == "next" else PALE, 0, OUTLINE)
	# 分頁
	var ts := tabs()
	for i in ts.size():
		var r := tab_rect(i, ts.size())
		var on := i == tab_i
		# 高亮條兩端的菱形是固定寬：分頁窄時把條縮成 0.34 倍，中間段才不會被擠扁
		if on:
			MenuArt.draw_highlight(self, r.get_center(), r.size.x + 20.0, 0.34)
		elif _hover == "tab:%d" % i:
			MenuArt.draw_highlight(self, r.get_center(), r.size.x + 20.0, 0.34, 0.35)
		var col := ON if on else PALE
		MenuArt.text(self, r.get_center(), String(GalleryData.TAB_LABELS[ts[i]]), 18, col, 0, 0 if on else OUTLINE)
	# 內容
	match tab():
		"info":
			_draw_info(c)
		"palette":
			_draw_palette(c)
		"rig":
			_draw_rig_points(c)
	var block := tab_image_block()
	if block != "":
		var t := _texture(GalleryData.sheet_path(c, block))
		if t != null:
			draw_texture_rect(t, GalleryData.fit_rect(t.get_size(), image_box()), false)
	_draw_back()
	_draw_hint("左右 換分頁　上下 換角色　Enter 放大　Esc 返回", "十字鍵左右 換分頁　上下 換角色　A 放大　B 返回")


func _draw_info(c: Dictionary) -> void:
	var f := MenuArt.font()
	var x := CONTENT.position.x + 10.0
	var w := CONTENT.size.x - 20.0
	var y := CONTENT.position.y + 20.0
	for row in GalleryData.info_rows(c):
		MenuArt.text(self, Vector2(x, y), String(row[0]), 20, GOLD, -1, OUTLINE)
		y += 18.0
		var body := String(row[1])
		if row[0] == "口頭禪":
			body = "「%s」" % body
		_paragraph(f, Vector2(x, y), body, w, 18)
		y += f.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, w, 18).y + 4.0
		if row[0] == "口頭禪" and String(c.get("quote_en", "")) != "":
			_paragraph(f, Vector2(x, y), String(c.quote_en), w, 16, Color(PALE, 0.75))
			y += f.get_multiline_string_size(String(c.quote_en), HORIZONTAL_ALIGNMENT_LEFT, w, 16).y
		y += 22.0


func _paragraph(f: Font, at: Vector2, s: String, w: float, size: int, col: Color = PALE) -> void:
	var base := at + Vector2(0, f.get_ascent(size))
	draw_multiline_string_outline(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, w, size, -1, OUTLINE, Color(0, 0, 0, 0.85 * col.a))
	draw_multiline_string(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, w, size, -1, col)


## 配色：色名、用途、色碼都是字（色票圖 G2 還沒畫，不用程式畫色塊）；下面放材質特寫圖
func _draw_palette(c: Dictionary) -> void:
	var y := CONTENT.position.y + 24.0
	for p in c.palette:
		MenuArt.text(self, Vector2(CONTENT.position.x + 10.0, y), String(p.get("name", "")), 20, GOLD, -1, OUTLINE)
		MenuArt.text(self, Vector2(CONTENT.position.x + 150.0, y), String(p.get("use", "")), 18, PALE, -1, OUTLINE)
		MenuArt.text(self, Vector2(CONTENT.end.x - 10.0, y), String(p.get("rgb", "")), 18, Color(PALE, 0.8), 1, OUTLINE)
		y += PALETTE_ROW_H


func _draw_rig_points(c: Dictionary) -> void:
	var pts: Array = c.rig_points
	if pts.is_empty():
		return
	var x := CONTENT.end.x - RIG_LIST_W + 16.0
	var y := CONTENT.position.y + 24.0
	MenuArt.text(self, Vector2(x, y), "掛點", 20, GOLD, -1, OUTLINE)
	y += 34.0
	for p in pts:
		MenuArt.text(self, Vector2(x, y), String(p), 18, PALE, -1, OUTLINE)
		y += 28.0


func _draw_zoom() -> void:
	var t := _texture(GalleryData.sheet_path(current(), tab_image_block()))
	if t != null:
		draw_texture_rect(t, GalleryData.fit_rect(t.get_size(), Rect2(Vector2.ZERO, size)), false)


func _draw_back() -> void:
	MenuArt.text(self, BACK_RECT.get_center(), "〈 返回", 20, GOLD if _hover == "back" else PALE, 0, OUTLINE)


func _draw_hint(keys: String, pad: String) -> void:
	if device == "touch":
		return
	MenuArt.text(self, Vector2(1256, 698), pad if device == "pad" else keys, 16, Color(INFO, 0.75), 1, OUTLINE)
