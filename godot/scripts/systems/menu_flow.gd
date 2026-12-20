class_name MenuFlow
extends RefCounted
## 主選單、暫停、設定的純邏輯（設計部 docs/studio/design/menus.md）：選項有哪些、存檔資訊那一行、確認框的字、
## 游標移動、按住連續移動、什麼時候能暫停、HUD 齒輪的位置、回主選單時把記憶體換回存檔。畫面在 ui/menu_screen.gd。

## 標題畫面按「繼續旅程」後設 true，main.gd 讀到就照存檔的燈臺開這一夜（讀一次就清掉）
static var resume_requested := false
## 從標題畫面進來的（main.gd 不再自己讀存檔）
static var from_title := false

## 製作名單已拿掉（Kai 12/18）。角色圖庫排在新的旅程和設定中間，一定出現（character-gallery.md 第 1 節）
const TITLE_LABELS := {"continue": "繼續旅程", "new": "新的旅程", "gallery": "角色圖庫", "settings": "設定"}
const PAUSE_ITEMS := ["resume", "settings", "controls", "title"]
const PAUSE_LABELS := {"resume": "繼續旅程", "settings": "設定", "controls": "操作說明", "title": "回到主選單"}

## 按住方向：第一次立刻動，HOLD_DELAY_MS 後每 HOLD_EVERY_MS 動一格
const HOLD_DELAY_MS := 400.0
const HOLD_EVERY_MS := 120.0
## 滑桿按住連續改值
const SLIDER_EVERY_MS := 80.0
## 畫面剛出現多久內不吃確認（標題 250、暫停 150）
const TITLE_GUARD_MS := 250.0
const PAUSE_GUARD_MS := 150.0
## 關掉暫停後，這幾顆鍵全部放開前（最多 500 ms）遊戲和對話框都不吃（Space 同時是確認和跳躍、E 同時是確認和互動）
const RESUME_GUARD_ACTIONS := ["jump", "attack", "interact", "ui_accept", "pause", "starfire", "dash", "guard", "burst", "spirit_cast", "spirit_cycle"]
const RESUME_GUARD_MS := 500.0
## 暫停開關動畫（真實時間）
const PAUSE_OPEN_MS := 120.0
const PAUSE_CLOSE_MS := 100.0

## HUD 右上齒輪（menus.md 4.1）：圖 48×48、點擊區一直到畫面右緣和上緣
const GEAR_RECT := Rect2(1204, 22, 48, 48)
const GEAR_HIT := Rect2(1180, 0, 100, 96)
## 角落小字搬到齒輪左邊（4.3）
const CORNER_TOP_RECT := Rect2(876, 20, 300, 24)


## 標題畫面的選項（由上到下）。save_state："none" 沒存檔、"bad" 有檔讀不出來、"ok"
static func title_options(save_state: String) -> Array:
	if save_state == "ok":
		return ["continue", "new", "gallery", "settings"]
	return ["new", "gallery", "settings"]


## 預設選中：有「繼續旅程」就是它，不然第一個
static func title_default(options: Array) -> int:
	return maxi(0, options.find("continue"))


## 「新的旅程」要不要先跳確認框（有存檔，或檔案在但讀不出來）
static func new_needs_confirm(save_state: String) -> bool:
	return save_state != "none"


## 燈臺名：存檔的 checkpoint_x 對這一夜的燈臺 x；找不到回傳 ""
static func lamp_name(night: int, checkpoint_x: float) -> String:
	if night < 0 or night >= Night.count() or checkpoint_x < 0.0:
		return ""
	for stand in Night.all[night].get("lamps", []):
		if absf(float(stand.x) - checkpoint_x) < 1.0:
			return String(stand.name)
	return ""


static func boss_name(night: int) -> String:
	if night < 0 or night >= Night.count():
		return ""
	var boss: Variant = Night.all[night].get("boss", {})
	if boss is Dictionary and boss.get("def", {}) is Dictionary:
		return String(boss.def.get("name", ""))
	return ""


## 「繼續旅程」下面那一行：{夜}・{地區}　{燈臺名}；沒點過燈臺「這一夜的開頭」；頭目已倒結尾沒走完「{守像名}已經倒下」
static func save_summary(peek: Dictionary) -> String:
	if String(peek.get("state", "")) != "ok":
		return ""
	var n := int(peek.night)
	var def: Dictionary = Night.all[n]
	var flags: Dictionary = peek.get("flags", {})
	var where := ""
	var down := BossOutro.boss_down_flag(n)
	if flags.has(down) and flags[down] != false and not flags.has(BossOutro.done_flag(n)):
		var boss := boss_name(n)
		where = ("%s已經倒下" % boss) if boss != "" else "守夜的頭目已經倒下"
	else:
		where = lamp_name(n, float(peek.get("checkpoint_x", -1.0)))
		if where == "":
			where = "這一夜的開頭"
	return "%s・%s　%s" % [def.ordinal, def.area, where]


## 確認框：{"title", "body", "ok"}。kind：new（有存檔）、new_bad（讀不出來）、title（暫停回主選單）、reset（設定還原）
static func confirm_text(kind: String, night: int = 0, checkpoint_x: float = -1.0) -> Dictionary:
	match kind:
		"new":
			var def: Dictionary = Night.all[clampi(night, 0, Night.count() - 1)]
			return {"title": "開始新的旅程？", "body": "目前的旅程（%s・%s）會被覆蓋，無法復原。" % [def.ordinal, def.area], "ok": "開始新的旅程"}
		"new_bad":
			return {"title": "開始新的旅程？", "body": "讀不到上次的旅程。開始新的旅程會覆蓋它。", "ok": "開始新的旅程"}
		"new_newer":
			return {"title": "開始新的旅程？", "body": "這份存檔來自較新的版本。開始新的旅程會覆蓋它。", "ok": "開始新的旅程"}
		"title":
			var lamp := lamp_name(night, checkpoint_x)
			var body := ""
			if lamp != "":
				body = "下次會從「%s」繼續，之後的進度不會保留。" % lamp
			else:
				body = "下次會從%s的開頭繼續，之後的進度不會保留。" % Night.all[clampi(night, 0, Night.count() - 1)].ordinal
			return {"title": "回到主選單？", "body": body, "ok": "回到主選單"}
		"reset":
			return {"title": "還原預設值？", "body": "把這一頁的設定還原成預設值？", "ok": "還原"}
	return {"title": "", "body": "", "ok": "確定"}


## 游標移動：到頭到底停住，不循環
static func move_cursor(index: int, count: int, dir: int) -> int:
	if count <= 0:
		return 0
	return clampi(index + dir, 0, count - 1)


## 按住方向鍵：從按下算起 held_ms，上一格是 prev_ms，這一格要不要再動一格
static func repeat_fires(prev_ms: float, held_ms: float, delay: float = HOLD_DELAY_MS, every: float = HOLD_EVERY_MS) -> bool:
	if held_ms < delay:
		return false
	var before := -1 if prev_ms < delay else int(floor((prev_ms - delay) / every))
	return int(floor((held_ms - delay) / every)) > before


## 現在能不能叫出暫停：書頁轉場、場景載入、標題畫面、已經在暫停中都不行；自動試玩不行（除非是暫停檢查）
static func can_pause(ctx: Dictionary) -> bool:
	if ctx.get("transition", false) or ctx.get("loading", false) or ctx.get("title", false) or ctx.get("paused", false):
		return false
	if ctx.get("smoke", false) and not ctx.get("pause_check", false):
		return false
	return true


## 齒輪什麼時候顯示：一般遊玩、頭目戰、倒下重生、本夜結束、對話中都顯示；暫停、轉場、標題不顯示
static func gear_shown(ctx: Dictionary) -> bool:
	return not (ctx.get("paused", false) or ctx.get("transition", false) or ctx.get("title", false))


## 回到主選單：把記憶體裡的夜晚、能力、旗標、人格換回存檔（沒存檔就全部清空），沒存到的旗標不會被帶回「繼續旅程」
static func reload_saved(path: String = SaveGame.active_path) -> int:
	var night := SaveGame.load_save(path)
	if night < 0:
		Journey.start_at(0)
		SaveGame.clear_progress()
		Night.load_night(0)
		SaveGame.last_checkpoint = -1.0
		return -1
	Night.load_night(night)
	return night


## 標題畫面按「繼續旅程」：讀檔套用、換到存檔的夜晚，main.gd 照 last_checkpoint 放主角
static func start_continue(path: String = SaveGame.active_path) -> bool:
	var night := SaveGame.load_save(path)
	if night < 0:
		return false
	Night.load_night(night)
	resume_requested = true
	from_title = true
	return true


## 標題畫面按「新的旅程」（確認後）：清掉存檔（設定檔不動），從第一夜開頭
static func start_new(path: String = SaveGame.active_path) -> void:
	BossOutro.new_journey(path)
	Night.load_night(0)
	SaveGame.last_checkpoint = -1.0
	resume_requested = false
	from_title = true


## main.gd 開夜晚時讀一次：要不要照存檔接著走
static func take_resume() -> bool:
	var r := resume_requested
	resume_requested = false
	return r


## 操作說明的按鍵表（3.4）：[動作, 鍵盤, 手把, input_map 裡的動作（測試對照用，"" 不對照）]
const CONTROLS := [
	["移動", "A／D、←／→", "左搖桿、十字鍵", "move_left"],
	["跳躍", "Space、W、↑", "A", "jump"],
	["爪擊", "X、J", "X", "attack"],
	["星火", "C、K", "Y", "starfire"],
	["閃避", "Shift", "LB", "dash"],
	["格擋（對方出刀前按）", "R", "LT", "guard"],
	["月華斬（月華滿三格）", "G", "按下右搖桿", "burst"],
	["舉燈", "按住 V、L", "按住 RT", "raise_lantern"],
	["開始對話、點亮燈臺、墨線", "E", "B", "interact"],
	["對話：下一句、選項", "Enter；↑／↓ 選", "A；十字鍵選", ""],
	["暫停", "Esc、P", "Start", "pause"],
	["看下方、往下穿過平台", "按住 S、↓（再按跳躍）", "十字鍵下（再按 A）", "look_down"],
	["地圖", "Tab、M", "Back", "map"],
]
## 按鍵表裡寫的鍵盤鍵，對到 input_map 的實體鍵碼（測試：表格寫的鍵都真的綁在那個動作上）
const CONTROL_KEYS := {
	"move_left": [KEY_A, KEY_LEFT], "jump": [KEY_SPACE, KEY_W, KEY_UP], "attack": [KEY_X, KEY_J],
	"starfire": [KEY_C, KEY_K], "dash": [KEY_SHIFT], "guard": [KEY_R], "burst": [KEY_G], "raise_lantern": [KEY_V, KEY_L], "interact": [KEY_E],
	"pause": [KEY_ESCAPE, KEY_P], "look_down": [KEY_S, KEY_DOWN], "map": [KEY_TAB, KEY_M],
}
## 按鍵表最後一列不低於這裡（下面是返回鈕 616）；列多時列距縮小，最多 36
const CONTROL_TABLE_BOTTOM := 576.0


## 按鍵表的列距（列多了就縮，最後一列不壓到返回鈕）
static func control_row_step(y0: float, count: int = CONTROLS.size()) -> float:
	return minf(36.0, (CONTROL_TABLE_BOTTOM - y0) / maxf(1.0, count - 1.0))


static func controls() -> Array:
	if RunProfile.active.get("spirits", []).is_empty():
		return CONTROLS
	return CONTROLS + [["切換／使用燈靈", "Q／F", "十字鍵上／RB", "spirit_cast"]]


## 每個矩形和齒輪點擊區都不相交（測試用）：回傳相交的名字
static func gear_overlaps(rects: Dictionary) -> Array:
	var out: Array = []
	for key in rects:
		if (rects[key] as Rect2).intersects(GEAR_HIT):
			out.append(key)
	return out
