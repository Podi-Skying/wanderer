class_name MenuScreen
extends Control
## 主選單（標題畫面）和暫停選單共用的畫面（設計部 docs/studio/design/menus.md 第 1–3 節）：
## 頁面一層一層疊（根頁 → 設定／操作說明／確認框），返回就退一層。製作名單已拿掉（Kai 12/18）。
## 操作：鍵盤（↑↓←→、WASD、Enter／Space／E 確認、Esc／Backspace 返回、Q／E 換分頁、P 關暫停）、
## 手把（十字鍵／左搖桿、A 確認、B 返回、LB／RB 換分頁、Start 關暫停）、滑鼠／觸控（移上去選中、按下放開在同一處才執行）。
## 時間一律用真實時間（Time.get_ticks_msec），不受 get_tree().paused 和打擊停頓影響。
## 這個節點要放在 process_mode = ALWAYS 的 CanvasLayer 底下（暫停時還要能動）。
## 美術全部是圖（MenuArt）或程式字型，不畫幾何圖形；新圖（M1–M8）到了 MenuArt 自動換、版面跟著換成設計部的座標。

signal chosen(id: String)
signal closed
signal sound_requested(id: String)
## 換頁（根頁、設定、操作說明、確認框…）：暫停時 main.gd 用來在子頁把 HUD 收起來（暫代標題牌會蓋到左上的生命框）
signal page_changed(kind: String)
## 標題選了「角色圖庫」：TitleScreen 收起選單、開 GalleryScreen，關掉後呼叫 resume_title("gallery")
signal gallery_requested

const GOLD := Color(1.0, 0.85, 0.55)
const PALE := Color(0.85, 0.82, 0.76)
const INFO := Color(0.95, 0.9, 0.78)
const ON := Color(0.16, 0.1, 0.05)
const ROW_H := 76.0
const ROW_W := 380.0
## 設定分頁之間的距離
const TAB_GAP := 160.0
## 設定的分頁（Godot 版已接上即時合成音效，聲音分頁開放）
const AUDIO_TAB_SHOWN := true
const TABS := [
	{"id": "audio", "name": "聲音", "rows": ["master", "sfx"]},
	{"id": "video", "name": "畫面", "rows": ["fullscreen", "shake", "flash"]},
	{"id": "text", "name": "文字", "rows": ["subtitle_speed"]},
	{"id": "controls", "name": "操作", "rows": []},
]
const ROW_NAMES := {"master": "主音量", "sfx": "音效", "music": "背景音樂", "fullscreen": "全螢幕", "shake": "畫面震動",
	"flash": "受擊閃爍", "subtitle_speed": "字幕速度"}
const ROW_HELP := {
	"master": "所有聲音的總音量。", "sfx": "攻擊、受傷、燈臺等聲音。", "fullscreen": "網頁版退出全螢幕時，遊戲會自動暫停。",
	"shake": "數值越低，頭目倒地和重擊時鏡頭晃得越小。", "flash": "只減弱被打中時的閃光；敵人出招前的預警不會變。",
	"subtitle_speed": "燈臺與頭目台詞在畫面下方停留的時間。",
}
const LEVELS := ["關", "弱", "標準"]
const SPEEDS := ["慢", "標準", "快"]
const SLIDERS := ["master", "sfx", "music"]
## 音效滑桿試聽的最短間隔（毫秒）
const SFX_PREVIEW_MS := 160.0
## 畫面上其他固定字（測試對照字型有沒有缺字）
const UI_STRINGS := ["旅途暫歇", "〈 返回", "還原預設值", "已得到的能力", "還沒有得到能力。打倒每一夜的守夜頭目，就會得到新的能力。",
	"取消", "開", "關", "動作", "鍵盤", "手把", "%d／2", "Enter 選擇　Esc 返回", "A 選擇　B 返回", "Esc 繼續　・　Enter 選擇", "Start 繼續　・　A 選擇"]
## 字的外框：選項、按鈕、分頁一律 LABEL_OUTLINE；說明文字 TEXT_OUTLINE；選中（底下有亮條）不加外框
const LABEL_OUTLINE := 5
const TEXT_OUTLINE := 4
const ON_OUTLINE := 0
const TITLE_OUTLINE := 6
## 設定列名、操作表、能力表共用的左邊界和欄位
const LEFT_X := 270.0
const TABLE_COLS := [270.0, 540.0, 840.0]
const CONTROL_HEADERS := ["動作", "鍵盤", "手把"]
## 設定頁「操作」分頁：欄名在第一列上方幾像素
const CONTROL_HEADER_DY := 32.0
## 設定頁「操作」分頁的表格比一般設定列低一點，讓出欄名的位置（欄名不貼分頁牌下緣）
const CONTROL_TABLE_SHIFT := 16.0
## 換分頁鍵（Q／E、LB／RB）：原本 16 號字 0.6 透明，幾乎看不到（試玩 #20）
const TAB_KEY_SIZE := 20
const TAB_KEY_ALPHA := 0.9

var mode := "title"
var pages: Array = []
var items: Array = []
var sel := 0
## 標題：「繼續旅程」下面那一行；暫停：夜名
var info := ""
var save_state := "none"
var save_night := 0
var save_checkpoint := -1.0
var device := "keyboard"
## 開啟的時間、這一頁出現的時間（真實毫秒）
var opened_ms := 0.0
var page_ms := 0.0
var intro_ms := -100000.0
## 暫停的開關動畫：closing_ms ≥ 0 表示正在關
var closing_ms := -1.0
var locked := false
var _held := {}
var _held_since := {}
var _held_prev := {}
var _press_target := ""
var _hover := ""
var _settings_dirty_ms := -1.0
var _sfx_preview_ms := -1000.0
## 截圖、自動測試可以直接把畫面當成已經開好（不等動畫）
var instant := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit_viewport()
	if not get_viewport().size_changed.is_connected(_fit_viewport):
		get_viewport().size_changed.connect(_fit_viewport)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	focus_mode = Control.FOCUS_NONE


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


static func now_ms() -> float:
	return float(Time.get_ticks_msec())


## ---- 開頁 ----

func setup_title(peek: Dictionary, play_intro: bool) -> void:
	mode = "title"
	save_state = String(peek.get("state", "none"))
	save_night = int(peek.get("night", 0))
	save_checkpoint = float(peek.get("checkpoint_x", -1.0))
	items = MenuFlow.title_options(save_state)
	sel = MenuFlow.title_default(items)
	info = MenuFlow.save_summary(peek)
	pages = [{"kind": "root"}]
	_start()
	intro_ms = opened_ms if play_intro else -100000.0


## 從圖庫回到標題：不重播開場，游標停在 id 那一列；回來那一刻按著的鍵（Esc）當成按住，不會再觸發一次
func resume_title(id: String) -> void:
	sel = maxi(0, items.find(id))
	pages = [{"kind": "root"}]
	_start()
	intro_ms = -100000.0


func setup_pause(night_label: String, night: int, checkpoint_x: float) -> void:
	mode = "pause"
	items = MenuFlow.PAUSE_ITEMS.duplicate()
	sel = 0
	info = night_label
	save_night = night
	save_checkpoint = checkpoint_x
	pages = [{"kind": "root"}]
	closing_ms = -1.0
	_start()


func _start() -> void:
	opened_ms = now_ms()
	page_ms = opened_ms
	locked = false
	_press_target = ""
	_sync_held()
	visible = true
	queue_redraw()


## 開啟那一刻已經按著的鍵當成「按住」，不會一出現就被吃成確認
func _sync_held() -> void:
	for key in _inputs():
		_held[key] = _input_down(key)
		_held_since[key] = now_ms()
		_held_prev[key] = 0.0


func page() -> Dictionary:
	return pages[pages.size() - 1]


func kind() -> String:
	return String(page().kind) if not pages.is_empty() else ""


func _push(p: Dictionary) -> void:
	pages.append(p)
	page_ms = now_ms()
	_press_target = ""
	queue_redraw()
	page_changed.emit(kind())


func _pop() -> void:
	if kind() == "settings" and _settings_dirty_ms >= 0.0:
		_save_settings()
	if pages.size() > 1:
		pages.pop_back()
	page_ms = now_ms()
	_press_target = ""
	queue_redraw()
	page_changed.emit(kind())


func open_settings(tab_id: String = "video") -> void:
	var tabs := visible_tabs()
	var t := 0
	for i in tabs.size():
		if tabs[i].id == tab_id:
			t = i
	_push({"kind": "settings", "tab": t, "row": 0 if not _rows_of(tabs[t]).is_empty() else -1, "btn": 0})


func open_controls() -> void:
	_push({"kind": "controls", "sub": 0})


func open_confirm(confirm_kind: String, on_ok: String) -> void:
	var text := MenuFlow.confirm_text(confirm_kind, save_night, save_checkpoint)
	if confirm_kind == "new" and save_state == "bad":
		text = MenuFlow.confirm_text("new_bad")
	elif confirm_kind == "new" and save_state == "newer":
		text = MenuFlow.confirm_text("new_newer")
	_push({"kind": "confirm", "text": text, "sel": 0, "on_ok": on_ok})


## 暫停：關閉動畫播完才發 closed
func close() -> void:
	if closing_ms >= 0.0:
		return
	if kind() == "settings" and _settings_dirty_ms >= 0.0:
		_save_settings()
	closing_ms = now_ms()
	if instant:
		_finish_close()


func _finish_close() -> void:
	closing_ms = -1.0
	visible = false
	pages = []
	closed.emit()


static func visible_tabs() -> Array:
	var out: Array = []
	for t in TABS:
		if t.id == "audio" and not AUDIO_TAB_SHOWN:
			continue
		out.append(t)
	return out


func _rows_of(tab: Dictionary) -> Array:
	var rows: Array = []
	for r in tab.rows:
		if r == "fullscreen" and not GameSettings.fullscreen_available():
			continue
		rows.append(r)
	return rows


## ---- 輸入（每格輪詢，自己記按住狀態：搖桿、按住連續移動都一樣處理） ----

func _inputs() -> Array:
	return ["up", "down", "left", "right", "accept", "cancel", "e", "q", "lb", "rb", "pause"]


func _input_down(key: String) -> bool:
	match key:
		"up":
			return Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W)
		"down":
			return Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S)
		"left":
			return Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A)
		"right":
			return Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D)
		"accept":
			return Input.is_action_pressed("ui_accept")
		"cancel":
			return Input.is_action_pressed("ui_cancel") or Input.is_physical_key_pressed(KEY_BACKSPACE)
		"e":
			return Input.is_physical_key_pressed(KEY_E)
		"q":
			return Input.is_physical_key_pressed(KEY_Q)
		"lb":
			return _joy(JOY_BUTTON_LEFT_SHOULDER)
		"rb":
			return _joy(JOY_BUTTON_RIGHT_SHOULDER)
		"pause":
			return Input.is_physical_key_pressed(KEY_P) or _joy(JOY_BUTTON_START)
	return false


func _joy(button: int) -> bool:
	for id in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(id, button):
			return true
	return false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		device = "keyboard"
	elif event is InputEventJoypadButton and event.pressed:
		device = "pad"
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		device = "pad"
	elif event is InputEventScreenTouch:
		device = "touch"
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		device = "keyboard"


func _process(_delta: float) -> void:
	if not visible:
		return
	var t := now_ms()
	if closing_ms >= 0.0:
		if t - closing_ms >= MenuFlow.PAUSE_CLOSE_MS:
			_finish_close()
		queue_redraw()
		return
	if _settings_dirty_ms >= 0.0 and t - _settings_dirty_ms > 1000.0:
		_save_settings()
	var fired: Array = []
	for key in _inputs():
		var down := _input_down(key)
		var was: bool = _held.get(key, false)
		_held[key] = down
		if down and not was:
			_held_since[key] = t
			_held_prev[key] = 0.0
			fired.append(key)
		elif down and key in ["up", "down", "left", "right"]:
			var held := t - float(_held_since[key])
			var every := MenuFlow.SLIDER_EVERY_MS if (key in ["left", "right"] and _on_slider()) else MenuFlow.HOLD_EVERY_MS
			if MenuFlow.repeat_fires(float(_held_prev[key]), held, MenuFlow.HOLD_DELAY_MS, every):
				fired.append(key)
			_held_prev[key] = held
	for key in fired:
		if locked:
			break
		# 標題開場中按任何鍵：直接跳到完成狀態，這一下不觸發選項
		if mode == "title" and _intro_running(t):
			intro_ms = -100000.0
			break
		handle(key)
	queue_redraw()


func _intro_running(t: float) -> bool:
	return t - intro_ms < 1000.0


func _guard_ms() -> float:
	return MenuFlow.TITLE_GUARD_MS if mode == "title" else MenuFlow.PAUSE_GUARD_MS


## 一個邏輯按鍵（測試和自動截圖也直接呼叫）
func handle(key: String) -> void:
	var guarded := now_ms() - opened_ms < _guard_ms() and not instant
	match kind():
		"root":
			_handle_root(key, guarded)
		"confirm":
			_handle_confirm(key, guarded)
		"settings":
			_handle_settings(key, guarded)
		"controls":
			_handle_controls(key)
	if key != "pause":
		sound_requested.emit("menu")
	queue_redraw()


func _handle_root(key: String, guarded: bool) -> void:
	match key:
		"up":
			sel = MenuFlow.move_cursor(sel, items.size(), -1)
		"down":
			sel = MenuFlow.move_cursor(sel, items.size(), 1)
		"accept", "e":
			if not guarded:
				_activate_root(String(items[sel]))
		"cancel", "pause":
			if mode == "pause":
				close()


func _activate_root(id: String) -> void:
	match id:
		"continue":
			_choose("continue")
		"new":
			if MenuFlow.new_needs_confirm(save_state):
				open_confirm("new", "new")
			else:
				_choose("new")
		"gallery":
			gallery_requested.emit()
		"settings":
			open_settings()
		"resume":
			close()
		"controls":
			open_controls()
		"title":
			open_confirm("title", "title")


func _choose(id: String) -> void:
	locked = true
	chosen.emit(id)


func _handle_confirm(key: String, guarded: bool) -> void:
	var p := page()
	match key:
		"left", "up":
			p.sel = 0
		"right", "down":
			p.sel = 1
		"accept", "e":
			if not guarded:
				_confirm_pick(int(p.sel) == 1)
		"cancel":
			_pop()
		"pause":
			if mode == "pause":
				close()


func _confirm_pick(ok: bool) -> void:
	var on_ok := String(page().on_ok)
	_pop()
	if not ok:
		return
	if on_ok == "reset":
		_reset_tab()
	else:
		_choose(on_ok)


func _handle_settings(key: String, guarded: bool) -> void:
	var p := page()
	var tabs := visible_tabs()
	var rows := _rows_of(tabs[int(p.tab)])
	var row := int(p.row)
	var last := rows.size()
	match key:
		"up":
			p.row = -1 if row <= 0 else row - 1
		"down":
			p.row = mini(last, row + 1)
		"left", "right":
			var d := -1 if key == "left" else 1
			if row < 0:
				_switch_tab(d)
			elif row < last:
				_change(String(rows[row]), d, false)
			else:
				p.btn = clampi(int(p.btn) + d, 0, 1 if _tab_resettable() else 0)
		"q", "lb":
			_switch_tab(-1)
		"e", "rb":
			_switch_tab(1)
		"accept":
			if guarded:
				return
			if row >= 0 and row < last:
				_change(String(rows[row]), 1, true)
			elif row >= last:
				if int(p.btn) == 1 and _tab_resettable():
					open_confirm("reset", "reset")
				else:
					_pop()
		"cancel":
			_pop()
		"pause":
			if mode == "pause":
				close()


func _switch_tab(d: int) -> void:
	var p := page()
	var tabs := visible_tabs()
	var t := clampi(int(p.tab) + d, 0, tabs.size() - 1)
	if t == int(p.tab):
		return
	p.tab = t
	var rows := _rows_of(tabs[t])
	if int(p.row) >= 0:
		p.row = clampi(int(p.row), 0, rows.size())
	p.btn = 0


func select_tab(tab_id: String) -> void:
	if kind() != "settings":
		return
	var tabs := visible_tabs()
	for i in tabs.size():
		if tabs[i].id == tab_id:
			page().tab = i
			page().row = 0 if not _rows_of(tabs[i]).is_empty() else -1


func _tab_resettable() -> bool:
	var p := page()
	return not _rows_of(visible_tabs()[int(p.tab)]).is_empty()


func _on_slider() -> bool:
	if kind() != "settings":
		return false
	var p := page()
	var rows := _rows_of(visible_tabs()[int(p.tab)])
	var row := int(p.row)
	return row >= 0 and row < rows.size() and String(rows[row]) in SLIDERS


## 改一個設定：←→ 到頭停住；確認鍵往下一個值（到頭回第一個）
func _change(key: String, d: int, wrap: bool) -> void:
	if key == "fullscreen":
		var on := GameSettings.is_fullscreen() if DisplayServer.get_name() != "headless" else bool(GameSettings.value("fullscreen"))
		var want := (not on) if wrap else d > 0
		if want != on:
			GameSettings.set_fullscreen(want)
		_mark_dirty()
		return
	var f: Array = GameSettings.FIELDS[key]
	var step := GameSettings.VOLUME_STEP if key in SLIDERS else 1
	var v := int(GameSettings.value(key)) + d * step
	if wrap and v > int(f[3]):
		v = int(f[2])
	GameSettings.set_value(key, clampi(v, int(f[2]), int(f[3])))
	if key in SLIDERS:
		GameSettings.apply_audio()
		_play_slider_preview(key)
	_mark_dirty()


func set_slider(key: String, v: int) -> void:
	GameSettings.set_value(key, v)
	GameSettings.apply_audio()
	_play_slider_preview(key)
	_mark_dirty()


## 音效滑桿改值時試聽一次（menus.md 3.2）；按住、拖動連續改值時最多每 160 ms 播一次。
func _play_slider_preview(key: String) -> void:
	var cue := preview_at(key, now_ms())
	if cue != "":
		sound_requested.emit(cue)


## 純邏輯：這一刻該不該播試聽音效；該播就更新上次時間並回傳音效名，不該播回傳 ""
func preview_at(key: String, at_ms: float) -> String:
	var cue := preview_sound_for(key)
	if cue == "" or at_ms - _sfx_preview_ms < SFX_PREVIEW_MS:
		return ""
	_sfx_preview_ms = at_ms
	return cue


static func preview_sound_for(key: String) -> String:
	return "lamp" if key == "sfx" else ""


func _mark_dirty() -> void:
	_settings_dirty_ms = now_ms()


func _save_settings() -> void:
	_settings_dirty_ms = -1.0
	GameSettings.save_to()


func _reset_tab() -> void:
	if kind() != "settings":
		return
	var rows := _rows_of(visible_tabs()[int(page().tab)])
	var d := GameSettings.defaults()
	for key in rows:
		if key == "fullscreen":
			if GameSettings.is_fullscreen() and DisplayServer.get_name() != "headless":
				GameSettings.set_fullscreen(false)
			GameSettings.values["fullscreen"] = false
		else:
			GameSettings.set_value(key, d[key])
	GameSettings.apply_audio()
	_save_settings()


func _handle_controls(key: String) -> void:
	var p := page()
	match key:
		"left", "q", "lb":
			p.sub = 0
		"right", "e", "rb":
			p.sub = 1 if mode == "pause" else 0
		"cancel", "accept":
			_pop()
		"pause":
			if mode == "pause":
				close()


## ---- 滑鼠、觸控 ----

func _gui_input(event: InputEvent) -> void:
	if locked or closing_ms >= 0.0:
		return
	if event is InputEventMouseMotion:
		if _press_target.begins_with("track:") and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_drag_slider(_press_target.substr(6), event.position.x)
		var target := _target_at(event.position)
		if _press_target.begins_with("track:") and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_drag_slider(_press_target.substr(6), event.position.x)
		if target != _hover:
			_hover = target
			_hover_select(target)
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var target := _target_at(event.position)
		if event.pressed:
			_press_target = target
			_hover_select(target)
			if kind() == "settings" and target.begins_with("track:"):
				_drag_slider(target.substr(6), event.position.x)
		else:
			if target != "" and target == _press_target:
				_click(target)
			elif target == "" and _press_target == "" and kind() == "confirm":
				# 點框外 = 取消
				_pop()
			_press_target = ""
		accept_event()
		queue_redraw()


## 這一點底下是什麼（"row:2"、"tab:1"、"arrow:shake:-1"、"btn:0"、"ok"、"cancel"、"back"、"page"…）
func _target_at(at: Vector2) -> String:
	for hit in hit_areas():
		if (hit.rect as Rect2).has_point(at):
			return String(hit.id)
	return ""


func _hover_select(target: String) -> void:
	if target.begins_with("row:"):
		var i := int(target.substr(4))
		if kind() == "root":
			sel = i
		elif kind() == "settings":
			page().row = i
	elif target.begins_with("btn:") and kind() == "settings":
		page().row = _rows_of(visible_tabs()[int(page().tab)]).size()
		page().btn = int(target.substr(4))
	elif target in ["cancel", "ok"] and kind() == "confirm":
		page().sel = 1 if target == "ok" else 0


func _click(target: String) -> void:
	if now_ms() - page_ms < 120.0 and not instant:
		return
	if target != "":
		sound_requested.emit("menu")
	match kind():
		"root":
			if target.begins_with("row:"):
				sel = int(target.substr(4))
				_activate_root(String(items[sel]))
		"confirm":
			if target in ["ok", "cancel"]:
				_confirm_pick(target == "ok")
		"settings":
			if target.begins_with("tab:"):
				var p := page()
				_switch_tab(int(target.substr(4)) - int(p.tab))
			elif target.begins_with("arrow:"):
				var parts := target.split(":")
				_change(parts[1], int(parts[2]), false)
			elif target.begins_with("btn:"):
				page().btn = int(target.substr(4))
				handle("accept")
			elif target.begins_with("row:"):
				# 點設定列本身 = 選中後按 Enter：往下一個值（到頭回第一個）
				var rows := _rows_of(visible_tabs()[int(page().tab)])
				var i := int(target.substr(4))
				if i >= 0 and i < rows.size():
					page().row = i
					_change(String(rows[i]), 1, true)
		"controls":
			if target == "page":
				page().sub = 1 - int(page().sub) if mode == "pause" else 0
			elif target == "back":
				_pop()


## 滑鼠停在這個目標上（亮條和選中一樣，只是淡一點）
func is_hovered(target: String) -> bool:
	return _hover == target


func _drag_slider(key: String, x: float) -> void:
	var track := _slider_track(0.0)
	var v := int(round(clampf((x - track.position.x) / track.size.x, 0.0, 1.0) * 100.0))
	set_slider(key, v)


## ---- 版面（純計算；有新圖用設計部的座標，沒有用暫代的版面） ----

static func root_row_center(m: String, i: int) -> Vector2:
	if m == "title":
		return Vector2(900.0, 262.0 + ROW_H * i)
	return Vector2(640.0, 268.0 + ROW_H * i)


static func confirm_layout(has_panel: bool) -> Dictionary:
	if has_panel:
		return {"panel": Rect2(340, 190, 600, 340), "title_y": 230.0, "body_y": 286.0, "body_w": 500.0, "btn_y": 460.0}
	return {"plaque": MenuArt.plaque_rect(640.0, 196.0, 900.0, 0.6), "plaque_k": 0.6, "title_y": 292.0, "body_y": 330.0,
		"body_w": 680.0, "btn_y": 392.0}


static func settings_layout(has_panel: bool) -> Dictionary:
	var lay := {"title_y": 100.0, "tab_y": 152.0, "row_y0": 236.0, "help_y": 560.0, "btn_y": 616.0}
	if has_panel:
		lay["panel"] = Rect2(160, 60, 960, 600)
	else:
		lay["plaque"] = MenuArt.plaque_rect(640.0, 30.0, 960.0, 0.42)
		lay["plaque_k"] = 0.42
		lay["title_y"] = 90.0
		lay["tab_y"] = 150.0
	return lay


## 分頁依「看得到的分頁數」對 x 640 置中（聲音頁隱藏時三頁也置中；美術總監 B）；四頁時和原本一樣是 400、560、720、880
static func tab_center(i: int, count: int, y: float) -> Vector2:
	return Vector2(640.0 + TAB_GAP * (i - (count - 1) / 2.0), y)


static func settings_table_y0() -> float:
	return setting_row_y(0) + CONTROL_TABLE_SHIFT


static func setting_row_y(i: int) -> float:
	return 236.0 + 68.0 * i


func _slider_track(row_y: float) -> Rect2:
	return Rect2(660, row_y - 15.0, 316, 29)


## 這一頁可以點的地方（畫面座標）
func hit_areas() -> Array:
	var out: Array = []
	match kind():
		"root":
			for i in items.size():
				var c := root_row_center(mode, i)
				out.append({"id": "row:%d" % i, "rect": Rect2(c.x - ROW_W / 2.0, c.y - ROW_H / 2.0, ROW_W, ROW_H)})
		"confirm":
			var lay := confirm_layout(MenuArt.has("menu_panel"))
			out.append({"id": "cancel", "rect": Rect2(500.0 - 120.0, float(lay.btn_y) - 38.0, 240.0, 76.0)})
			out.append({"id": "ok", "rect": Rect2(780.0 - 120.0, float(lay.btn_y) - 38.0, 240.0, 76.0)})
			# 框裡面點空白不算點框外
			var frame: Rect2 = lay.get("panel", lay.get("plaque", Rect2()))
			out.append({"id": "inside", "rect": frame})
		"settings":
			var lay := settings_layout(MenuArt.has("settings_panel"))
			var tabs := visible_tabs()
			for i in tabs.size():
				var c := tab_center(i, tabs.size(), float(lay.tab_y))
				out.append({"id": "tab:%d" % i, "rect": Rect2(c.x - 75.0, c.y - 32.0, 150.0, 64.0)})
			var rows := _rows_of(tabs[int(page().tab)])
			for i in rows.size():
				var y := setting_row_y(i)
				var key := String(rows[i])
				if key in SLIDERS:
					out.append({"id": "track:" + key, "rect": _slider_track(y).grow(8.0)})
				else:
					out.append({"id": "arrow:%s:-1" % key, "rect": Rect2(700.0 - 38.0, y - 34.0, 76.0, 68.0)})
					out.append({"id": "arrow:%s:1" % key, "rect": Rect2(960.0 - 38.0, y - 34.0, 76.0, 68.0)})
				out.append({"id": "row:%d" % i, "rect": Rect2(200.0, y - 34.0, 880.0, 68.0)})
			out.append({"id": "btn:0", "rect": Rect2(200, 588, 180, 56)})
			if _tab_resettable():
				out.append({"id": "btn:1", "rect": Rect2(900, 588, 180, 56)})
		"controls":
			out.append({"id": "back", "rect": Rect2(200, 588, 180, 56)})
			if mode == "pause":
				out.append({"id": "page", "rect": Rect2(580, 588, 120, 56)})
	return out


## ---- 畫 ----

func _draw() -> void:
	var t := now_ms()
	var a := 1.0
	var dy := 0.0
	if mode == "pause":
		if closing_ms >= 0.0:
			a = 1.0 - clampf((t - closing_ms) / MenuFlow.PAUSE_CLOSE_MS, 0.0, 1.0)
		elif not instant:
			var u := clampf((t - opened_ms) / MenuFlow.PAUSE_OPEN_MS, 0.0, 1.0)
			a = u
			dy = 12.0 * (1.0 - (1.0 - (1.0 - u) * (1.0 - u)))
	if mode == "title":
		MenuArt.draw_background(self)
	elif needs_pause_backdrop(kind()):
		MenuArt.draw_pause_backdrop(self, a)
	match kind():
		"root":
			if mode == "title":
				_draw_title_root(t)
			else:
				_draw_pause_root(a, dy)
		"confirm":
			if mode == "title":
				# 暫代確認框（標題牌）後面不放選項列：不會有「旅程」之類的字透出或露在框邊（QA3-08）
				_draw_title_root(t, 0.35, MenuArt.has("menu_panel"))
			_draw_confirm(a)
		"settings":
			_draw_settings(a)
		"controls":
			_draw_controls(a)


## 暫停的這一頁要不要先鋪不透明的暫代底（QA3-07）：根頁、確認框看 M3 menu_panel，設定、操作說明看 M4 settings_panel
static func needs_pause_backdrop(page_kind: String) -> bool:
	match page_kind:
		"root", "confirm":
			return not MenuArt.has("menu_panel")
		"settings", "controls":
			return not MenuArt.has("settings_panel")
	return false


func _intro_alpha(t: float, from_ms: float, length: float) -> float:
	return clampf((t - intro_ms - from_ms) / length, 0.0, 1.0)


func _draw_title_root(t: float, dim: float = 1.0, rows: bool = true) -> void:
	var ta := _intro_alpha(t, 300.0, 400.0) * dim
	var rise := 12.0 * (1.0 - _intro_alpha(t, 300.0, 400.0))
	MenuArt.text(self, Vector2(900, 118 + rise), "千夜旅人", 84, Color(GOLD, ta), 0, 8, 12.0)
	var subtitle: String = RunProfile.active.get("subtitle", "Thousand Nights Wanderer")
	MenuArt.text(self, Vector2(900, 182 + rise), subtitle, 18, Color(PALE, 0.7 * ta), 0, TEXT_OUTLINE)
	MenuArt.draw_flourish(self, Vector2(900, 216 + rise), ta)
	for i in items.size():
		if not rows:
			break
		var ra := _intro_alpha(t, 500.0 + 60.0 * i, 200.0) * dim
		_draw_row(root_row_center("title", i), String(MenuFlow.TITLE_LABELS[items[i]]), i == sel, 30, ra)
	if rows and items[sel] == "continue" and info != "":
		var last := root_row_center("title", items.size() - 1)
		MenuArt.text(self, Vector2(900, last.y + ROW_H / 2.0 + 26.0), info, 18, Color(INFO, 0.8 * ta), 0, TEXT_OUTLINE)
	_draw_hint(Vector2(1256, 698), 1, ta)


func _draw_row(center: Vector2, label: String, on: bool, size: int, alpha: float) -> void:
	if on:
		MenuArt.draw_highlight(self, center, ROW_W, 0.75, alpha)
	MenuArt.text(self, center, label, size, Color(ON if on else PALE, alpha), 0, ON_OUTLINE if on else LABEL_OUTLINE)


func _draw_hint(at: Vector2, align: int, alpha: float, text_override: String = "") -> void:
	if device == "touch":
		return
	var s := text_override
	if s == "":
		s = "A 選擇　B 返回" if device == "pad" else "Enter 選擇　Esc 返回"
		if mode == "pause" and kind() == "root":
			s = "Start 繼續　・　A 選擇" if device == "pad" else "Esc 繼續　・　Enter 選擇"
	MenuArt.text(self, at, s, 16, Color(INFO, 0.75 * alpha), align, TEXT_OUTLINE)


func _draw_pause_root(a: float, dy: float) -> void:
	var has_panel := MenuArt.has("menu_panel")
	var title_y := 160.0
	var night_y := 198.0
	var hint_y := 562.0
	if has_panel:
		MenuArt.draw_menu_panel(self, Rect2(380, 110 + dy, 520, 500), a)
	else:
		# 暫代：對話框面板縮小當標題牌（不拉高），選項排在下面暗掉的世界上
		MenuArt.draw_plaque(self, MenuArt.plaque_rect(640.0, 84.0 + dy, 681.0, 0.4), 0.4, a, true)
		title_y = 146.0
		night_y = 186.0
		hint_y = 590.0
	MenuArt.text(self, Vector2(640, title_y + dy), "旅途暫歇", 34, Color(GOLD, a), 0, TITLE_OUTLINE)
	MenuArt.text(self, Vector2(640, night_y + dy), info, 18, Color(PALE, 0.9 * a), 0, TEXT_OUTLINE)
	for i in items.size():
		var c := root_row_center("pause", i) + Vector2(0, dy)
		_draw_row(c, String(MenuFlow.PAUSE_LABELS[items[i]]), i == sel, 28, a)
	_draw_hint(Vector2(640, hint_y + dy), 0, a)


func _draw_confirm(a: float) -> void:
	var has_panel := MenuArt.has("menu_panel")
	var lay := confirm_layout(has_panel)
	var p := page()
	if has_panel:
		MenuArt.draw_menu_panel(self, lay.panel, a)
	else:
		MenuArt.draw_plaque(self, lay.plaque, float(lay.plaque_k), a, true)
	var text: Dictionary = p.text
	MenuArt.text(self, Vector2(640, float(lay.title_y)), String(text.title), 26, Color(GOLD, a), 0, TITLE_OUTLINE)
	var lines := DialogueBox.wrap_text(String(text.body), MenuArt.font(), 20, float(lay.body_w))
	for i in mini(lines.size(), 3):
		MenuArt.text(self, Vector2(640, float(lay.body_y) + 28.0 * i), lines[i], 20, Color(INFO, a), 0, TEXT_OUTLINE)
	var labels := ["取消", String(text.ok)]
	for i in 2:
		var c := Vector2(500.0 if i == 0 else 780.0, float(lay.btn_y))
		var on := int(p.sel) == i
		if on:
			MenuArt.draw_highlight(self, c, 240.0, 0.6, a)
		MenuArt.text(self, c, labels[i], 24, Color(ON if on else PALE, a), 0, ON_OUTLINE if on else LABEL_OUTLINE)


func _draw_settings(a: float) -> void:
	var has_panel := MenuArt.has("settings_panel")
	var lay := settings_layout(has_panel)
	var p := page()
	if has_panel:
		MenuArt.draw_settings_panel(self, lay.panel, a)
	else:
		MenuArt.draw_plaque(self, lay.plaque, float(lay.plaque_k), a, true)
	MenuArt.text(self, Vector2(640, float(lay.title_y)), "設定", 30, Color(GOLD, a), 0, TITLE_OUTLINE)
	var tabs := visible_tabs()
	var row := int(p.row)
	for i in tabs.size():
		var c := tab_center(i, tabs.size(), float(lay.tab_y))
		var on := i == int(p.tab)
		if on:
			MenuArt.draw_highlight(self, c, 200.0, 0.5, a * (1.0 if row < 0 else 0.7))
		elif is_hovered("tab:%d" % i):
			# 滑鼠滑過還沒選的分頁：淡亮條，字仍是淺色
			MenuArt.draw_highlight(self, c, 200.0, 0.5, 0.35 * a)
		MenuArt.text(self, c, String(tabs[i].name), 24, Color(ON if on else PALE, a), 0, ON_OUTLINE if on else LABEL_OUTLINE)
	if device != "touch":
		var keys := ["LB", "RB"] if device == "pad" else ["Q", "E"]
		MenuArt.text(self, Vector2(tab_center(0, tabs.size(), 0).x - 110.0, float(lay.tab_y)), keys[0], TAB_KEY_SIZE, Color(PALE, TAB_KEY_ALPHA * a), 0, TEXT_OUTLINE)
		MenuArt.text(self, Vector2(tab_center(tabs.size() - 1, tabs.size(), 0).x + 110.0, float(lay.tab_y)), keys[1], TAB_KEY_SIZE, Color(PALE, TAB_KEY_ALPHA * a), 0, TEXT_OUTLINE)
	var tab: Dictionary = tabs[int(p.tab)]
	if tab.id == "controls":
		_draw_control_header(settings_table_y0() - CONTROL_HEADER_DY, a)
		_draw_control_table(settings_table_y0(), a)
	else:
		var rows := _rows_of(tab)
		for i in rows.size():
			_draw_setting_row(String(rows[i]), setting_row_y(i), i == row, a)
		if row >= 0 and row < rows.size():
			MenuArt.text(self, Vector2(640, float(lay.help_y)), String(ROW_HELP.get(rows[row], "")), 18, Color(PALE, 0.8 * a), 0, TEXT_OUTLINE)
	var on_btn := row >= _rows_of(tab).size()
	_draw_button(Vector2(290, float(lay.btn_y)), "〈 返回", on_btn and int(p.btn) == 0, a, is_hovered("btn:0"))
	if _tab_resettable():
		_draw_button(Vector2(990, float(lay.btn_y)), "還原預設值", on_btn and int(p.btn) == 1, a, is_hovered("btn:1"))


## hover：滑鼠在上面但不是鍵盤焦點（例如還在拖滑桿）時的淡亮條
func _draw_button(c: Vector2, label: String, on: bool, a: float, hover: bool = false) -> void:
	if on:
		MenuArt.draw_highlight(self, c, 220.0, 0.5, a)
	elif hover:
		MenuArt.draw_highlight(self, c, 220.0, 0.5, 0.35 * a)
	MenuArt.text(self, c, label, 22, Color(ON if on else PALE, a), 0, ON_OUTLINE if on else LABEL_OUTLINE)


func _draw_setting_row(key: String, y: float, on: bool, a: float) -> void:
	if on:
		MenuArt.draw_highlight(self, Vector2(640, y), 960.0, 0.75, 0.35 * a)
	MenuArt.text(self, Vector2(LEFT_X, y), String(ROW_NAMES.get(key, key)), 24, Color(INFO if on else PALE, a), -1, LABEL_OUTLINE)
	if key in SLIDERS:
		var v := float(GameSettings.value(key))
		var track := _slider_track(y)
		var bar := MenuArt.load_path(MenuArt.BAR_SHORT)
		if bar != null:
			draw_texture_rect(bar, Rect2(track.position, Vector2(316, 29)), false, Color(1, 1, 1, a))
		MenuArt.draw_knob(self, Vector2(track.position.x + 15.0 + (track.size.x - 30.0) * v / 100.0, y), a)
		MenuArt.text(self, Vector2(1020, y), "%d" % int(v), 22, Color(INFO, a), 1, TEXT_OUTLINE)
		return
	var value := _value_text(key)
	MenuArt.draw_arrow(self, Vector2(700, y), false, a * _arrow_alpha(key, -1))
	MenuArt.draw_arrow(self, Vector2(960, y), true, a * _arrow_alpha(key, 1))
	MenuArt.text(self, Vector2(830, y), value, 24, Color(INFO, a), 0, LABEL_OUTLINE)


## 箭頭：到頭 0.35；可以按 0.8；滑鼠滑過 1.0
func _arrow_alpha(key: String, d: int) -> float:
	if not _can_step(key, d):
		return 0.35
	return 1.0 if is_hovered("arrow:%s:%d" % [key, d]) else 0.8


func _value_text(key: String) -> String:
	match key:
		"fullscreen":
			var on := GameSettings.is_fullscreen() if DisplayServer.get_name() != "headless" else bool(GameSettings.value("fullscreen"))
			return "開" if on else "關"
		"shake", "flash":
			return LEVELS[int(GameSettings.value(key))]
		"subtitle_speed":
			return SPEEDS[int(GameSettings.value(key))]
	return str(GameSettings.value(key))


func _can_step(key: String, d: int) -> bool:
	if key == "fullscreen":
		var on := _value_text(key) == "開"
		return on if d < 0 else not on
	var f: Array = GameSettings.FIELDS[key]
	var v := int(GameSettings.value(key))
	return v > int(f[2]) if d < 0 else v < int(f[3])


## 操作表的欄名（動作／鍵盤／手把）：設定頁「操作」分頁和暫停「操作說明」都有，看得出每一欄是什麼
func _draw_control_header(y: float, a: float) -> void:
	for i in CONTROL_HEADERS.size():
		MenuArt.text(self, Vector2(TABLE_COLS[i], y), CONTROL_HEADERS[i], 18, Color(GOLD, 0.85 * a), -1, TEXT_OUTLINE)


func _draw_control_table(y0: float, a: float) -> void:
	var rows := MenuFlow.controls()
	for i in rows.size():
		var r: Array = rows[i]
		var y := y0 + MenuFlow.control_row_step(y0, rows.size()) * i
		MenuArt.text(self, Vector2(TABLE_COLS[0], y), String(r[0]), 20, Color(INFO, a), -1, TEXT_OUTLINE)
		MenuArt.text(self, Vector2(TABLE_COLS[1], y), String(r[1]), 20, Color(PALE, a), -1, TEXT_OUTLINE)
		MenuArt.text(self, Vector2(TABLE_COLS[2], y), String(r[2]), 20, Color(PALE, a), -1, TEXT_OUTLINE)


func _draw_controls(a: float) -> void:
	var has_panel := MenuArt.has("settings_panel")
	var lay := settings_layout(has_panel)
	var y0 := 196.0 if has_panel else 236.0
	var sub := int(page().sub)
	if has_panel:
		MenuArt.draw_settings_panel(self, lay.panel, a)
	else:
		MenuArt.draw_plaque(self, lay.plaque, float(lay.plaque_k), a, true)
	MenuArt.text(self, Vector2(640, float(lay.title_y)), "操作說明" if sub == 0 else "已得到的能力", 30, Color(GOLD, a), 0, TITLE_OUTLINE)
	if sub == 0:
		# 欄名放在標題牌裡（暫代面板下半是空的）
		_draw_control_header(float(lay.tab_y), a)
		_draw_control_table(y0, a)
	else:
		_draw_abilities(y0, a)
	# 返回是這一頁唯一的焦點，所以一直是選中的樣子（Enter／Esc 都是返回）
	_draw_button(Vector2(290, 616), "〈 返回", true, a)
	if mode == "pause":
		var page_hover := is_hovered("page")
		if page_hover:
			MenuArt.draw_highlight(self, Vector2(640, 616), 120.0, 0.5, 0.35 * a)
		MenuArt.text(self, Vector2(640, 616), "%d／2" % (sub + 1), 20, Color(INFO if page_hover else PALE, a), 0, TEXT_OUTLINE)


func _draw_abilities(y0: float, a: float) -> void:
	if Journey.abilities.is_empty():
		var lines := DialogueBox.wrap_text("還沒有得到能力。打倒每一夜的守夜頭目，就會得到新的能力。", MenuArt.font(), 20, 760.0)
		for i in lines.size():
			MenuArt.text(self, Vector2(640, y0 + 30.0 * i), lines[i], 20, Color(PALE, a), 0, TEXT_OUTLINE)
		return
	for i in mini(Journey.abilities.size(), 6):
		var id := String(Journey.abilities[i])
		var y := y0 + 52.0 * i
		if Hud.ABILITY_ICONS.has(id):
			var icon := MenuArt.load_path(Hud.UI_DIR + "ability_%d.webp" % Hud.ABILITY_ICONS[id])
			if icon != null:
				draw_texture_rect(icon, Rect2(LEFT_X, y - 13, 26, 26), false, Color(1, 1, 1, a))
		MenuArt.text(self, Vector2(LEFT_X + 40.0, y), String(Journey.ABILITIES[id].hint), 20, Color(INFO, a), -1, TEXT_OUTLINE)
