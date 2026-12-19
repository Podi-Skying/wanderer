class_name DialogueBox
extends CanvasLayer
## 對話框：畫面下方的頭像、名字、台詞和選項。打開時世界暫停（main.gd 不更新關卡）。
## 操作（Kai 12/18）：Enter（或手把 A）下一句、確認選項；也可以用滑鼠／觸控點對話框（點選項就選那一個）。
## E、Space、攻擊鍵都不再推進對話（E 只負責開始對話和互動）。↑↓ 或 W/S 選選項，數字鍵 1–4 只移動到那一個、不選定。
## 有選項時（#31）：只有 Enter 或點擊才選定；↑↓ 只在選項間移動、到頭到底就停住，絕不自動前進；
## 選項剛出現的 CHOICE_GUARD_MS 內確認鍵不生效，連按「下一句」的人不會一路按進第一個選項。
## 跳躍鍵不當確認鍵：跳躍綁了 W 和 ↑，和選項往上移是同一顆鍵（之前按 ↑ 會同時移動並選定）。
## 台詞換行（#32）：自己以字為單位換行（wrap_text），不靠字型引擎的斷詞——網頁版的文字引擎不會在中文字之間斷行，
## 整句會衝出面板右邊。行首不放逗號句號、行尾不放開括號。行數多時面板長高（不分頁），最多 MAX_LINES 行。
## 美術圖（任務單 #18，交接單 sprint1-ui-art-to-eng.md）：assets/ui/panels/ 的對話框面板（五段式拉伸）、
## 頭像框、選項高亮條。頭像圖放在 res://assets/portraits/<key>.webp，畫在頭像框底下、圓形遮罩。
## 對話打開時 HUD 的技能欄、提示和字幕隱藏（Hud.dialogue_open），面板不會蓋到它們。
## 位置（Sprint 1 QA 複驗 P2：面板蓋住主角下半身）：依主角在畫面上的位置決定放上方或下方——
## 主角在畫面下半部（平常都是）時面板放上方（看得到的框離上緣 24 px，多的選項往下長），
## 這時左上的生命和燈火也收起來（Hud.dialogue_top）；頭像框和選項跟著面板走。
## 選好的那一邊若還是會壓到主角、另一邊不會，就換到另一邊（resolve_top）。

signal closed(talk_id: String)
signal sound_requested(id: String)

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
const CHOICE_TEXT_W := 500.0
## 台詞字級和行高（draw_multiline_string 用字型高度當行距；實際值在畫的時候用 font.get_height 量）
const LINE_SIZE := 23
const LINE_H := 30.0
## 最多幾行：沒有選項時面板原本放得下 BASE_LINES 行（第三行會碰到右下的「Enter 繼續」），多的每行面板長高一行、「繼續」往下讓（測試保證劇本台詞都在這之內）
const MAX_LINES := 4
const BASE_LINES := 2
## 行首不能放的標點（跟著前一個字）、行尾不能放的開括號（跟著後一個字）
const NO_LINE_START := "，。、；：！？）」』》〉】…—～·,.;:!?)]}%"
const NO_LINE_END := "（「『《〈【([{"
## 選項文字最寬多少（TEXT_X 起算，停在高亮條右邊菱形之前）；太長就縮字，最小 CHOICE_MIN_SIZE
const CHOICE_SIZE := 21
const CHOICE_MIN_SIZE := 17
const CONTINUE_DX := 820.0
const CONTINUE_DY := 213.0
## 選中的選項：亮金色條上用深墨色字（交接單第 4 節）；沒選中的照舊淺色
const CHOICE_ON_COLOR := Color(0.16, 0.1, 0.05)
const CHOICE_OFF_COLOR := Color(0.85, 0.82, 0.76)
## 確認鍵（Kai 12/18）：只有 Enter、數字鍵盤 Enter（實體鍵）和手把 A。不用 InputMap 的動作：
## interact（E）要留給「開始對話」，attack、ui_accept（含 Space＝跳躍）會讓連按攻擊或跳躍的人跳過台詞
const CONFIRM_KEYS := [KEY_ENTER, KEY_KP_ENTER]
const CONFIRM_PAD_BUTTON := JOY_BUTTON_A
## 畫面右下的提示
const CONTINUE_HINT := "Enter 繼續 ▶"
## 滑鼠點擊：-2 沒點；-1 點在面板上（沒點到選項）；≥0 點第幾個選項
const CLICK_NONE := -2
const CLICK_PANEL := -1
## 選項剛出現的這段時間確認鍵、數字鍵不生效（#31，毫秒）
const CHOICE_GUARD_MS := 250.0

const CIRCLE_MASK := """
shader_type canvas_item;
void fragment() {
	float d = distance(UV, vec2(0.5));
	COLOR.a *= 1.0 - smoothstep(0.47, 0.5, d);
}
"""

var dialogue: Dialogue
var selected := 0
## 觸控模式：提示改用觸控按鈕用語，選項不顯示鍵盤數字
var touch_prompt := false
## 面板現在在上方嗎（_layout_now 依主角位置決定，HUD 讀它收起左上的生命和燈火）
var top := false
## 打開時主角在畫面上的範圍（main.gd 傳進來；沒有就當成照舊放下方）
var hero_rect := Rect2()
var opened_at := 0.0
## 目前這組選項是什麼時候出現的（-1 = 現在沒有選項）；哪個節點的選項
var choices_at := -1.0
## 目前這句是什麼時候出現的（截圖用：等面板畫好再拍）
var node_at := 0.0
var _choice_node := ""
## 換行結果快取（同一句每格要量好幾次）
var _wrap_cache := {}
var _panel: Control
var _portrait_rect: TextureRect
var _front: Control
var _portraits := {}
var _art := {}
var _meta := {}
## 接滑鼠／觸控的透明 Control，大小和看得到的面板框一樣（只接事件，不畫東西）
var _hit: Control
var _press_target := CLICK_NONE
var _pending_click := CLICK_NONE
## 自動試玩用：下一格當成按了 Enter
var _forced_confirm := false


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
	_hit = Control.new()
	_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	_hit.gui_input.connect(_on_hit_input)
	_hit.visible = false
	add_child(_hit)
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
		if ResourceLoader.exists(PANEL_DIR + key + ".webp"):
			_art[key] = load(PANEL_DIR + key + ".webp")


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
## 沒有選項時台詞超過 BASE_LINES 行，面板也長高（底邊不動或上緣不動），「繼續」跟著往下
static func layout(choice_count: int, text_lines: int = 1, line_h: float = LINE_H, at_top: bool = false) -> Dictionary:
	var base := 1 if choice_count > 0 else BASE_LINES
	var push := float(maxi(0, clampi(text_lines, 1, MAX_LINES) - base)) * line_h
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
		"more": Vector2(panel.position.x + CONTINUE_DX, panel.position.y + CONTINUE_DY + push),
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
	dialogue.echo_choices = true
	dialogue.start()
	selected = 0
	opened_at = now
	node_at = now
	choices_at = -1.0
	_choice_node = ""
	_mark_choices(now)
	visible = true
	_redraw()


## 每格呼叫一次；回傳對話是否還開著
func step(now: float) -> bool:
	var forced := _forced_confirm
	_forced_confirm = false
	if not is_open():
		return false
	# 每格都讀一次按鍵（記下按住的狀態），之後的防連按才不會把「一直按著」當成新按下
	var input := {
		"up": _pressed(["ui_up"]) or _key(KEY_W),
		"down": _pressed(["ui_down"]) or _key(KEY_S),
		"confirm": _confirm_pressed() or forced,
		"number": -1,
		"click": -1,
	}
	for i in 4:
		if _key(KEY_1 + i) and input.number < 0:
			input.number = i
	# 滑鼠點擊：沒有選項時點面板任何地方 = 下一句；有選項時點到哪個選那個（點空白不算）
	if _pending_click != CLICK_NONE:
		if dialogue.choices().is_empty():
			input.confirm = true
		elif _pending_click >= 0:
			input.click = _pending_click
		_pending_click = CLICK_NONE
	return step_with(now, input)


## 自動試玩、截圖、觸控確認鍵：下一格當成按了 Enter（E 已經不推進對話）
func press_confirm() -> void:
	_forced_confirm = true


## 一格的對話邏輯（按鍵已經讀好：up、down、confirm、number＝按了第幾個數字鍵，-1 沒按；click＝點了第幾個選項，-1 沒點）。測試直接呼叫這個
func step_with(now: float, input: Dictionary) -> bool:
	if not is_open():
		return false
	# 剛打開的 250 毫秒不吃按鍵，免得連按攻擊的人一下子跳過第一句
	if now - opened_at < 250.0:
		return true
	var list := dialogue.choices()
	if list.is_empty():
		if input.get("confirm", false):
			_confirm(now)
		return _after(now)
	_mark_choices(now)
	var r := choice_input(selected, list.size(), input.get("up", false), input.get("down", false),
		input.get("confirm", false), int(input.get("number", -1)), now - choices_at, int(input.get("click", -1)))
	selected = int(r.selected)
	if int(r.choose) >= 0:
		_confirm(now)
	return _after(now)


## 有選項時這一格的按鍵怎麼處理（純邏輯，#31）。回傳 {"selected": 移動後選中第幾個, "choose": 選定第幾個（-1 不選）}
## ↑↓ 到頭到底就停住（不循環）；數字鍵只把游標移到那一個（Kai 12/18：只有 Enter 或點擊才選定）；
## click＝滑鼠點了第幾個選項。選項出現未滿 CHOICE_GUARD_MS，Enter 和點擊都不算（游標照樣移動）
static func choice_input(sel: int, count: int, up: bool, down: bool, confirm: bool, number: int, shown_ms: float, click: int = -1) -> Dictionary:
	if count <= 0:
		return {"selected": 0, "choose": -1}
	var s := clampi(sel, 0, count - 1)
	if up:
		s = maxi(0, s - 1)
	elif down:
		s = mini(count - 1, s + 1)
	if number >= 0 and number < count:
		s = number
	if click >= 0 and click < count:
		s = click
	if shown_ms < CHOICE_GUARD_MS:
		return {"selected": s, "choose": -1}
	if click >= 0 and click < count:
		return {"selected": click, "choose": click}
	if confirm:
		return {"selected": s, "choose": s}
	return {"selected": s, "choose": -1}


## 滑鼠在畫面上這一點對到第幾個選項（-1 沒有）：每列以選項中心上下各半列高為範圍、左右和高亮條一樣寬
static func choice_at(lay: Dictionary, at: Vector2) -> int:
	var rows: Array = lay.rows
	for i in rows.size():
		var center := float(rows[i])
		if Rect2(TEXT_X - 88.0, center - ROW_H / 2.0, CHOICE_W, ROW_H).has_point(at):
			return i
	return -1


func _on_hit_input(event: InputEvent) -> void:
	if not is_open():
		return
	# _hit 的座標從面板框左上角算，換回畫面座標
	var lay := _layout_now()
	var frame: Rect2 = lay.frame
	if event is InputEventMouseMotion:
		var i := choice_at(lay, event.position + frame.position)
		if i >= 0 and i != selected and not dialogue.choices().is_empty():
			selected = i
			_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var target := choice_at(lay, event.position + frame.position) if not dialogue.choices().is_empty() else CLICK_PANEL
		if event.pressed:
			_press_target = target
			if target >= 0:
				selected = target
				_redraw()
		elif target == _press_target:
			_pending_click = target
			_press_target = CLICK_NONE
		_hit.accept_event()


## 現在這個節點有選項、而且是新的一組：記下出現的時間
func _mark_choices(now: float) -> void:
	if dialogue == null or dialogue.is_done() or dialogue.choices().is_empty():
		choices_at = -1.0
		_choice_node = ""
		return
	if dialogue.node_id != _choice_node or choices_at < 0.0:
		_choice_node = dialogue.node_id
		choices_at = now
		selected = 0


func _confirm(now: float) -> void:
	opened_at = now - 120.0
	if dialogue.choices().is_empty():
		dialogue.advance()
	else:
		dialogue.choose(clampi(selected, 0, dialogue.choices().size() - 1))
		selected = 0
	sound_requested.emit("menu")
	node_at = now
	# 下一個節點若有選項，從現在開始算防連按時間
	_mark_choices(now)


func _after(_now: float) -> bool:
	_redraw()
	if dialogue.is_done():
		visible = false
		var id := dialogue.id
		dialogue = null
		if _portrait_rect != null:
			_portrait_rect.visible = false
			_hit.visible = false
		closed.emit(id)
		return false
	return true


func _redraw() -> void:
	# 測試裡沒有放進場景（沒跑 _ready），只走邏輯不畫
	if _panel == null:
		return
	if is_open():
		_layout_now()
	_panel.queue_redraw()
	_front.queue_redraw()
	_update_portrait()
	_hit.visible = is_open() and visible
	if _hit.visible:
		var frame: Rect2 = _layout_now().frame
		_hit.position = frame.position
		_hit.size = frame.size


func _confirm_pressed() -> bool:
	var hit := false
	for code in CONFIRM_KEYS:
		# 每顆都要讀（記下按住狀態），不能短路
		hit = _key(code) or hit
	return _pad_a() or hit


var _pad_down := false


## 手把 A（任何一支手把），只算剛按下
func _pad_a() -> bool:
	var down := false
	for id in Input.get_connected_joypads():
		down = down or Input.is_joy_button_pressed(id, CONFIRM_PAD_BUTTON)
	var fired := down and not _pad_down
	_pad_down = down
	return fired


func _pressed(actions: Array) -> bool:
	for a in actions:
		if InputMap.has_action(a) and Input.is_action_just_pressed(a):
			return true
	return false


var _keys_down := {}


## 暫停關掉的那一刻（menus.md 2.5）：還按著的確認鍵、數字鍵、W／S 當成「早就按著」，放開再按才算，
## 用 Enter 選「繼續旅程」不會順便跳過一句對話。回傳記成按著的有幾顆（測試用）
func swallow_held() -> int:
	var n := 0
	for code in CONFIRM_KEYS + [KEY_W, KEY_S, KEY_1, KEY_2, KEY_3, KEY_4]:
		var down := Input.is_physical_key_pressed(code)
		_keys_down[code] = down
		if down:
			n += 1
	_pad_a()
	_forced_confirm = false
	_pending_click = CLICK_NONE
	_press_target = CLICK_NONE
	return n


func _key(code: int) -> bool:
	var down := Input.is_physical_key_pressed(code)
	var was: bool = _keys_down.get(code, false)
	_keys_down[code] = down
	return down and not was


func _portrait(key: String) -> Texture2D:
	if not _portraits.has(key):
		var path := portrait_path(key)
		_portraits[key] = load(path) if path != "" else null
	return _portraits[key]


## 頭像暫代（七罪 v1 第三夜）：角色還沒有自己的頭像時用哪一張（main 照劇本 npcs 表設定，例 {"hesao": "fox"}）
static var portrait_aliases := {}


## 頭像圖的路徑：先找自己的圖；表情版（cat_surprised）沒有圖就用同一個角色的平常頭像；都沒有再用暫代；找不到回傳 ""
static func portrait_path(key: String) -> String:
	var base := key.get_slice("_", 0)
	for k in [key, base, String(portrait_aliases.get(key, "")), String(portrait_aliases.get(base, ""))]:
		if k == "":
			continue
		var path: String = PORTRAIT_DIR + String(k) + ".webp"
		if ResourceLoader.exists(path):
			return path
	return ""


func _font() -> Font:
	return ui_font()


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
	var lines := clampi(_wrapped(text).size(), 1, MAX_LINES)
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
		# 沒有頭像圖：只畫空框，名字首字寫在洞中間（不再用程式畫圓）
		var col: Color = PORTRAIT_COLORS.get(key.get_slice("_", 0), Color(0.8, 0.78, 0.72))
		var initial := String(n.get("speaker", "?")).left(1)
		c.draw_string(font, lay.hole_center + Vector2(-22, 16), initial, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, col)
	c.draw_string(font, lay.name, String(n.get("speaker", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.85, 0.55))
	var wrapped := _wrapped(String(n.get("text", "")))
	var line_h := font.get_height(LINE_SIZE)
	for i in mini(wrapped.size(), MAX_LINES):
		c.draw_string(font, lay.line + Vector2(0.0, i * line_h), wrapped[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_SIZE, Color(1, 0.96, 0.88))
	if list.is_empty():
		var hint := "點「確認」繼續 ▶" if touch_prompt else CONTINUE_HINT
		c.draw_string(font, lay.more, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.8, 0.7, 0.8))
		return
	for i in list.size():
		var on := i == selected
		var center: float = lay.rows[i]
		if on and _art.has("choice_highlight"):
			_draw_choice_bar(c, choice_bar(center))
		var line := String(list[i].text) if touch_prompt else choice_label(i, String(list[i].text))
		c.draw_string(font, Vector2(TEXT_X, center + 8.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, choice_font_size(font, line),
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


## 目前這句台詞換成幾行（沒開就 0）
func text_lines() -> int:
	if not is_open():
		return 0
	return _wrapped(String(dialogue.node().get("text", ""))).size()


## 這句台詞換好的行（快取）
func _wrapped(text: String) -> PackedStringArray:
	if not _wrap_cache.has(text):
		_wrap_cache[text] = wrap_text(text, _font(), LINE_SIZE, TEXT_W)
	return _wrap_cache[text]


## 以字為單位換行（#32）：每行盡量塞滿但不超過 width；行首不放 NO_LINE_START 的標點、行尾不放 NO_LINE_END 的開括號
## （往前挪一個字到下一行）；英數字的單字不從中間切；\n 強制換行；換行處的空白不帶到下一行開頭
static func wrap_text(text: String, font: Font, size: int, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	for para in text.split("\n"):
		var n := para.length()
		if n == 0:
			out.append("")
			continue
		var start := 0
		while start < n:
			var end := start + 1
			while end < n and _width(font, para.substr(start, end + 1 - start), size) <= width:
				end += 1
			if end < n:
				var b := end
				while b > start + 1 and (NO_LINE_START.contains(para[b]) or NO_LINE_END.contains(para[b - 1])):
					b -= 1
				if _is_word_char(para[b]) and _is_word_char(para[b - 1]):
					var w := b
					while w > start + 1 and _is_word_char(para[w - 1]):
						w -= 1
					if w > start + 1:
						b = w
				end = b
			out.append(para.substr(start, end - start).strip_edges(false, true))
			start = end
			while start < n and para[start] == " ":
				start += 1
	return out


static func _width(font: Font, s: String, size: int) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func _is_word_char(c: String) -> bool:
	var code := c.unicode_at(0)
	return (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122)


## 選項那一列的字（編號＋全形空白＋選項）
static func choice_label(i: int, text: String) -> String:
	return "%d　%s" % [i + 1, text]


## 選項字級：放得進 CHOICE_TEXT_W 就用 CHOICE_SIZE，太長往下縮（最小 CHOICE_MIN_SIZE）
static func choice_font_size(font: Font, label: String) -> int:
	var size := CHOICE_SIZE
	while size > CHOICE_MIN_SIZE and _width(font, label, size) > CHOICE_TEXT_W:
		size -= 1
	return size


## 對話框用的字型（project.godot 的 gui/theme/custom_font；測試也用這個量字寬）
static func ui_font() -> Font:
	var font: Font = ThemeDB.fallback_font
	var theme_font: Variant = ProjectSettings.get_setting("gui/theme/custom_font", "")
	if theme_font is String and theme_font != "" and ResourceLoader.exists(theme_font):
		font = load(theme_font)
	return font
