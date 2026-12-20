class_name TouchControls
extends CanvasLayer
## 觸控裝置的螢幕按鍵。使用既有 slot／技能圖與字型，不另外畫幾何圖形；
## TouchScreenButton 可同時按多顆鍵，動作直接寫入 InputMap，遊戲、對話與結局沿用同一套輸入流程。
## 對話確認鍵不綁 ui_accept，改由 confirm_requested 呼叫 DialogueBox.press_confirm()，一次觸控只推進一句。
## 按鍵位置照 DisplayServer.get_display_safe_area() 內縮，不被瀏海或圓角吃掉。
## 桌面與自動測試預設不顯示；第一次收到觸控事件時才啟用（--touch-ui 可強制開啟供截圖）。
## 命中區統一 76 遊戲像素（menus.md 第 0 節），比視覺圖大，手指不用點準圖案。

signal confirm_requested

const ART_SIZE := 128.0
const HIT_SIZE := 76.0
const CLUSTER_GAP := 12.0
const LABEL_FIT_WIDTH := 84.0
const VIEWPORT := Vector2(1280.0, 720.0)
const SLOT_PATH := "res://assets/ui/slot.webp"
const SKILL_ICONS := {
	"attack": "res://assets/ui/skill_1.webp",
	"starfire": "res://assets/ui/skill_2.webp",
	"dash": "res://assets/ui/skill_3.webp",
	"lantern": "res://assets/ui/skill_4.webp",
}
const SPIRIT_BUTTONS := [
	{"id": "cycle", "label": "換", "action": "spirit_cycle", "icon": "", "center": Vector2(944, 486), "size": 58.0},
	{"id": "cast", "label": "靈", "action": "spirit_cast", "icon": "", "center": Vector2(944, 572), "size": 60.0},
]
const GAME_BUTTONS := [
	{"id": "left", "label": "◀", "action": "move_left", "icon": "", "center": Vector2(56, 536), "size": 60.0},
	{"id": "right", "label": "▶", "action": "move_right", "icon": "", "center": Vector2(136, 536), "size": 60.0},
	{"id": "starfire", "label": "", "action": "starfire", "icon": "starfire", "center": Vector2(1024, 486), "size": 58.0},
	{"id": "lantern", "label": "", "action": "raise_lantern", "icon": "lantern", "center": Vector2(1104, 486), "size": 58.0},
	{"id": "jump", "label": "跳", "action": "jump", "icon": "", "center": Vector2(1184, 486), "size": 64.0},
	{"id": "dash", "label": "", "action": "dash", "icon": "dash", "center": Vector2(1024, 572), "size": 60.0},
	{"id": "interact", "label": "互", "action": "interact", "icon": "", "center": Vector2(1104, 572), "size": 64.0},
	{"id": "attack", "label": "", "action": "attack", "icon": "attack", "center": Vector2(1184, 572), "size": 70.0},
]
const DIALOGUE_BUTTONS := [
	{"id": "dialogue_up", "label": "前", "action": "ui_up", "icon": "", "center": Vector2(1202, 388), "size": 60.0},
	{"id": "dialogue_down", "label": "後", "action": "ui_down", "icon": "", "center": Vector2(1202, 468), "size": 60.0},
	{"id": "dialogue_confirm", "label": "確認", "action": "", "icon": "", "center": Vector2(1202, 552), "size": 72.0, "confirm": true},
]
const ENDING_BUTTONS := [
	{"id": "ending_confirm", "label": "繼續", "action": "interact", "icon": "", "center": Vector2(1202, 552), "size": 72.0},
]
const LABELS := ["◀", "▶", "跳", "互", "前", "後", "確認", "繼續"]

var _enabled := false
var _mode := "hidden"
var _roots := {}
var _buttons: Array[TouchScreenButton] = []
var _insets := {}


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_enabled = DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--touch-ui")
	_insets = _read_safe_insets()
	_build_group("game", buttons_for("game"))
	_build_group("dialogue", DIALOGUE_BUTTONS)
	_build_group("ending", ENDING_BUTTONS)
	_apply_mode()


func _input(event: InputEvent) -> void:
	if not _enabled and event is InputEventScreenTouch and event.pressed:
		_enabled = true
		_show_touch(_mode if _mode != "hidden" else "game")
		_apply_mode()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		release_all()
	elif what == NOTIFICATION_WM_SIZE_CHANGED or what == NOTIFICATION_WM_DPI_CHANGE:
		refresh_safe_area()


## 螢幕安全區相對於視窗的內縮，換成 1280×720 遊戲座標
static func safe_insets(safe: Rect2i, window: Rect2i, viewport: Vector2 = VIEWPORT) -> Dictionary:
	var zero := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if safe.size.x <= 0 or safe.size.y <= 0 or window.size.x <= 0 or window.size.y <= 0:
		return zero
	var rect := safe
	# 有些平台回傳的是視窗內的相對座標（原點 0,0）；視窗不在原點時把它換成螢幕座標
	if safe.position == Vector2i.ZERO and window.position != Vector2i.ZERO:
		rect = Rect2i(window.position, safe.size)
	var k := Vector2(viewport.x / float(window.size.x), viewport.y / float(window.size.y))
	zero.left = maxf(0.0, float(rect.position.x - window.position.x)) * k.x
	zero.top = maxf(0.0, float(rect.position.y - window.position.y)) * k.y
	zero.right = maxf(0.0, float(window.end.x - rect.end.x)) * k.x
	zero.bottom = maxf(0.0, float(window.end.y - rect.end.y)) * k.y
	return zero


static func safe_rect(insets: Dictionary) -> Rect2:
	var left := float(insets.get("left", 0.0))
	var top := float(insets.get("top", 0.0))
	var right := float(insets.get("right", 0.0))
	var bottom := float(insets.get("bottom", 0.0))
	return Rect2(left, top, maxf(0.0, VIEWPORT.x - left - right), maxf(0.0, VIEWPORT.y - top - bottom))


static func apply_safe_insets(defs: Array, insets: Dictionary) -> Array:
	var items: Array = []
	var hit_rects: Array = []
	for def: Dictionary in defs:
		var item: Dictionary = def.duplicate()
		items.append(item)
		hit_rects.append(Rect2((item.center as Vector2) - Vector2.ONE * HIT_SIZE * 0.5, Vector2.ONE * HIT_SIZE))
	if items.is_empty():
		return items
	var area := safe_rect(insets)
	# 相鄰的按鍵視為一組（左移動鍵、右側技能鍵、對話鍵…），整組一起內縮，組內的間距不變、不會互相重疊
	var seen := {}
	for i in items.size():
		if seen.has(i):
			continue
		var cluster: Array = []
		var queue: Array = [i]
		seen[i] = true
		while not queue.is_empty():
			var k: int = queue.pop_back()
			cluster.append(k)
			var grown: Rect2 = (hit_rects[k] as Rect2).grow(CLUSTER_GAP)
			for j in items.size():
				if not seen.has(j) and grown.intersects(hit_rects[j]):
					seen[j] = true
					queue.append(j)
		var bbox: Rect2 = hit_rects[cluster[0]]
		for k in cluster:
			bbox = bbox.merge(hit_rects[k])
		var shift := Vector2.ZERO
		if bbox.position.x < area.position.x:
			shift.x = area.position.x - bbox.position.x
		elif bbox.end.x > area.end.x:
			shift.x = area.end.x - bbox.end.x
		if bbox.position.y < area.position.y:
			shift.y = area.position.y - bbox.position.y
		elif bbox.end.y > area.end.y:
			shift.y = area.end.y - bbox.end.y
		for k in cluster:
			var item: Dictionary = items[k]
			item.center = (item.center as Vector2) + shift
	return items


func _read_safe_insets() -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return safe_insets(Rect2i(), Rect2i())
	var window := Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	return safe_insets(DisplayServer.get_display_safe_area(), window)


func refresh_safe_area() -> void:
	var next := _read_safe_insets()
	if next == _insets:
		return
	_insets = next
	if not _roots.is_empty():
		_layout_all()


func _show_touch(wanted: String) -> void:
	_enabled = true
	_insets = _read_safe_insets()
	if not _roots.is_empty():
		_layout_all()
	_mode = wanted


func _build_group(group: String, defs: Array) -> void:
	var root := Node2D.new()
	root.visible = false
	add_child(root)
	_roots[group] = root
	var placed := apply_safe_insets(defs, _insets)
	for i in placed.size():
		var button := _make_button(placed[i])
		root.add_child(button)
		_buttons.append(button)


func _layout_all() -> void:
	for group in _roots:
		var root: Node2D = _roots[group]
		var placed := apply_safe_insets(buttons_for(group), _insets)
		for i in mini(placed.size(), root.get_child_count()):
			var def: Dictionary = placed[i]
			var side := float(def.size)
			var button := root.get_child(i) as TouchScreenButton
			if button != null:
				button.position = (def.center as Vector2) - Vector2.ONE * (side * 0.5)


func _make_button(def: Dictionary) -> TouchScreenButton:
	var button := TouchScreenButton.new()
	button.name = String(def.id)
	var side := float(def.size)
	button.position = (def.center as Vector2) - Vector2.ONE * (side * 0.5)
	button.scale = Vector2.ONE * side / ART_SIZE
	button.texture_normal = load(SLOT_PATH)
	button.texture_pressed = load(SLOT_PATH)
	button.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	button.action = String(def.action)
	button.passby_press = true
	var hit_shape := RectangleShape2D.new()
	hit_shape.size = Vector2.ONE * HIT_SIZE / button.scale.x
	button.shape = hit_shape
	button.shape_centered = true
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.pressed.connect(func(): button.self_modulate = Color(1.18, 1.12, 1.0, 1.0))
	if bool(def.get("confirm", false)):
		button.pressed.connect(func(): confirm_requested.emit())
	button.released.connect(func(): button.self_modulate = Color.WHITE)
	var icon_key := String(def.icon)
	if icon_key != "" and SKILL_ICONS.has(icon_key):
		var icon := TextureRect.new()
		icon.texture = load(String(SKILL_ICONS[icon_key]))
		icon.position = Vector2(12, 10)
		icon.size = Vector2(104, 104)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		button.add_child(icon)
	var label_text := String(def.label)
	if label_text != "":
		var label := Label.new()
		label.text = label_text
		label.position = Vector2.ZERO
		label.size = Vector2(ART_SIZE, ART_SIZE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.add_theme_font_size_override("font_size", label_font_size(label_text))
		label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7, 0.96))
		label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.04, 0.95))
		label.add_theme_constant_override("outline_size", 12)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(label)
	return button


func set_mode(wanted: String) -> void:
	if not _enabled:
		wanted = "hidden"
	if wanted == _mode:
		return
	release_all()
	_mode = wanted
	_apply_mode()


func _apply_mode() -> void:
	for group in _roots:
		(_roots[group] as Node2D).visible = _enabled and group == _mode


func release_all() -> void:
	for button in _buttons:
		if button.action != "" and InputMap.has_action(button.action):
			Input.action_release(button.action)
		button.self_modulate = Color.WHITE


func is_enabled() -> bool:
	return _enabled


func mode() -> String:
	return _mode if _enabled else "hidden"


static func buttons_for(group: String) -> Array:
	match group:
		"game":
			return GAME_BUTTONS if RunProfile.active.get("spirits", []).is_empty() else GAME_BUTTONS + SPIRIT_BUTTONS
		"dialogue":
			return DIALOGUE_BUTTONS
		"ending":
			return ENDING_BUTTONS
	return []


static func rects_for(group: String, insets: Dictionary = {}) -> Array:
	var out: Array = []
	for def: Dictionary in apply_safe_insets(buttons_for(group), insets):
		out.append(Rect2((def.center as Vector2) - Vector2.ONE * HIT_SIZE * 0.5, Vector2.ONE * HIT_SIZE))
	return out


static func visual_rects_for(group: String, insets: Dictionary = {}) -> Array:
	var out: Array = []
	for def: Dictionary in apply_safe_insets(buttons_for(group), insets):
		var side := float(def.size)
		out.append(Rect2((def.center as Vector2) - Vector2.ONE * side * 0.5, Vector2.ONE * side))
	return out


static func label_font_size(text: String) -> int:
	return 60 if text.length() <= 1 else 40


## 把教學提示裡的鍵盤／手把按鍵改成觸控按鈕名稱；桌面版維持原文。
static func touch_hint_text(text: String) -> String:
	var out := text
	var swaps := [
		["按住 V 舉燈", "按住燈"],
		["按住 RT 舉燈", "按住燈"],
		["Space 跳躍", "跳躍"],
		["A 跳躍", "跳躍"],
		["Shift 閃避", "閃避"],
		["LB 閃避", "閃避"],
		["X 提燈斬", "提燈斬"],
		["在空中按 Shift", "在空中按閃避"],
		["在空中按 LB", "在空中按閃避"],
		["按 E", "按互動"],
		["按十字鍵上", "按互動"],
		["按 A", "按跳躍"],
	]
	for pair: Array in swaps:
		out = out.replace(String(pair[0]), String(pair[1]))
	return out
