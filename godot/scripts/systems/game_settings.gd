class_name GameSettings
extends RefCounted
## 遊戲設定（設計部 docs/studio/design/menus.md 第 3 節）：存在本機 user://settings.cfg（ConfigFile；網頁版存在瀏覽器裡），
## 和存檔分開，「新的旅程」不會清掉。讀檔時壞掉、不在、版本不對全部用預設值；單一欄位超出範圍夾回範圍、型別不對用預設。
## 其他程式用 shake_k()、flash_k()、subtitle_ms() 讀係數。

const PATH := "user://settings.cfg"
const VERSION := 1
## 鍵 → [ConfigFile 段落, 預設, 最小, 最大]（bool 的最小最大不用）
const FIELDS := {
	"master": ["audio", 80, 0, 100],
	"sfx": ["audio", 80, 0, 100],
	"music": ["audio", 70, 0, 100],
	"fullscreen": ["video", false, 0, 1],
	"shake": ["video", 2, 0, 2],
	"flash": ["video", 2, 0, 2],
	"subtitle_speed": ["text", 1, 0, 2],
}
## 畫面震動、受擊閃爍：關／弱／標準
const LEVEL_K := [0.0, 0.5, 1.0]
## 字幕停留時間：慢／標準／快
const SUBTITLE_MS := [4400.0, 3400.0, 2600.0]
const BUSES := ["Master", "SFX", "Music"]
## 音量滑桿每格
const VOLUME_STEP := 10

static var values := _defaults()
static var loaded := false


static func _defaults() -> Dictionary:
	var d := {}
	for key in FIELDS:
		d[key] = FIELDS[key][1]
	return d


static func defaults() -> Dictionary:
	return _defaults()


static func reset() -> void:
	values = _defaults()


static func value(key: String) -> Variant:
	return values.get(key, FIELDS[key][1] if FIELDS.has(key) else null)


## 夾到範圍內；型別不對回傳預設值
static func clean(key: String, v: Variant) -> Variant:
	if not FIELDS.has(key):
		return null
	var f: Array = FIELDS[key]
	if f[1] is bool:
		return v if v is bool else f[1]
	if not (v is int or v is float) or (v is float and is_nan(v)):
		return f[1]
	var n := clampi(int(round(float(v))), int(f[2]), int(f[3]))
	if key in ["master", "sfx", "music"]:
		n = clampi(int(round(float(n) / VOLUME_STEP)) * VOLUME_STEP, int(f[2]), int(f[3]))
	return n


static func set_value(key: String, v: Variant) -> void:
	if FIELDS.has(key):
		values[key] = clean(key, v)


## 讀設定檔；回傳有沒有讀到一份能用的檔（沒有也會把全部設成預設值）
static func load_from(path: String = PATH) -> bool:
	reset()
	loaded = true
	if not FileAccess.file_exists(path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	if int(cfg.get_value("meta", "version", 0)) != VERSION:
		return false
	for key in FIELDS:
		var section: String = FIELDS[key][0]
		if cfg.has_section_key(section, key):
			values[key] = clean(key, cfg.get_value(section, key))
	return true


static func save_to(path: String = PATH) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	for key in FIELDS:
		cfg.set_value(String(FIELDS[key][0]), key, values[key])
	return cfg.save(path) == OK


## 遊戲一開就讀一次（標題畫面出現前；自動試玩直接進夜晚時由 main.gd 呼叫）
static func ensure_loaded() -> void:
	if loaded:
		return
	load_from()
	apply_audio()


static func shake_k() -> float:
	return LEVEL_K[clampi(int(value("shake")), 0, 2)]


static func flash_k() -> float:
	return LEVEL_K[clampi(int(value("flash")), 0, 2)]


static func subtitle_ms() -> float:
	return SUBTITLE_MS[clampi(int(value("subtitle_speed")), 0, 2)]


## 建好 Master／SFX／Music 三條匯流排（沒有才建），套用音量；0 = 靜音
static func apply_audio() -> void:
	for bus_name in BUSES:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, "Master")
	var map := {"Master": "master", "SFX": "sfx", "Music": "music"}
	for bus_name in map:
		var i := AudioServer.get_bus_index(bus_name)
		var v := float(value(map[bus_name])) / 100.0
		AudioServer.set_bus_mute(i, v <= 0.0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))


## 網頁版：瀏覽器只准在按鍵或點擊的那一刻進全螢幕，重新整理後一定是視窗，所以不存這個值、每次顯示實際狀態
static func fullscreen_saved() -> bool:
	return not OS.has_feature("web")


## iPhone Safari 不支援全螢幕：這一列不顯示
static func fullscreen_available() -> bool:
	return not OS.has_feature("web_ios") and DisplayServer.get_name() != "headless"


static func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## 切換全螢幕（要在輸入事件裡呼叫，網頁版才會准）
static func set_fullscreen(on: bool) -> void:
	values["fullscreen"] = on
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


## 電腦版開遊戲時照存的值進全螢幕（網頁版不讀）
static func apply_display() -> void:
	if fullscreen_saved() and bool(value("fullscreen")) and fullscreen_available():
		set_fullscreen(true)
