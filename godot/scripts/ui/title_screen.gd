class_name TitleScreen
extends Node
## 標題畫面（遊戲的入口，project.godot 的 run/main_scene = res://title.tscn；網頁版也是從這裡開始）。
## 選項、確認框、設定、製作名單都在 MenuScreen；這裡只管：讀設定、決定要不要跳過標題、選好後轉場進夜晚。
##
## 測試參數（--smoke-frames、--night=、--resume-outro、--terrain-tour、--force-death、--pause-check）直接進夜晚，
## 和加主選單之前完全一樣；只有再加上下面兩個參數才停在標題：
##   --via-title：自動試玩從標題開始，自動選「新的旅程」（有存檔時在確認框選「開始新的旅程」）再進夜晚
##   --menu-shot=title（配 --shot-dir=）：拍標題、確認框、設定、製作名單的截圖後結束

const MAIN_SCENE := "res://main.tscn"
const TEST_ARGS := ["--smoke-frames=", "--night=", "--resume-outro", "--terrain-tour", "--force-death", "--pause-check"]
const VIA_TITLE_ARG := "--via-title"
const MENU_SHOT_ARG := "--menu-shot="
const SHOT_DIR_ARG := "--shot-dir="
## 淡出（沒有書頁轉場圖 page_turn 時：整個畫面淡到底色）
const FADE_OUT_MS := 300.0

## 從暫停「回到主選單」或第七夜走完回來：標題和選項直接出現，不再逐列淡入
static var skip_intro_once := false

@export_file("*.json") var profile_path := ""

var layer: CanvasLayer
var menu: MenuScreen
var gallery: GalleryScreen
var sfx: Sfx
var via_title := false
var menu_shot := ""
var shot_dir := ""
var frame := 0
var leaving := false


static func wants_lantern_demo(query: String) -> bool:
	return query.trim_prefix("?").split("&", false).has("demo=lantern")


func _ready() -> void:
	# 只接受指定的示範入口，不能從網址傳入任意檔案路徑。回標題時沿用原本的存檔槽。
	if OS.has_feature("web") and profile_path.is_empty() and RunProfile.active.is_empty():
		if wants_lantern_demo(String(JavaScriptBridge.eval("window.location.search", true))):
			get_tree().change_scene_to_file.call_deferred("res://demo.tscn")
			return
	var profile_error := RunProfile.start(profile_path)
	if not profile_error.is_empty():
		push_error(profile_error)
		get_tree().quit(1)
		return
	GameSettings.ensure_loaded()
	var test := false
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		for t in TEST_ARGS:
			if arg.begins_with(t):
				test = true
		if arg == VIA_TITLE_ARG:
			via_title = true
		elif arg.begins_with(MENU_SHOT_ARG):
			menu_shot = arg.substr(MENU_SHOT_ARG.length())
		elif arg.begins_with(SHOT_DIR_ARG):
			shot_dir = arg.substr(SHOT_DIR_ARG.length())
	if test and not via_title and menu_shot == "":
		# 自動試玩、截圖：直接進夜晚（行為和加主選單之前一樣）
		get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)
		return
	GameSettings.apply_display()
	layer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	sfx = Sfx.new()
	add_child(sfx)
	menu = MenuScreen.new()
	layer.add_child(menu)
	menu.instant = menu_shot != ""
	menu.setup_title(SaveGame.peek(), not skip_intro_once and menu_shot == "" and not via_title)
	skip_intro_once = false
	menu.chosen.connect(_on_chosen)
	menu.sound_requested.connect(func(id: String): sfx.play(id))
	menu.gallery_requested.connect(open_gallery)
	print("TITLE_READY options ", menu.items)


func _on_chosen(id: String) -> void:
	match id:
		"continue":
			if not MenuFlow.start_continue():
				# 讀不出來（剛好壞掉）：重新整理標題
				menu.setup_title(SaveGame.peek(), false)
				return
		"new":
			MenuFlow.start_new()
		_:
			return
	print("TITLE_CHOSEN ", id)
	_leave()


## 角色圖庫（character-gallery.md）：收起標題選單、開圖庫；關掉回到標題，游標停在「角色圖庫」
func open_gallery() -> void:
	if gallery == null:
		gallery = GalleryScreen.new()
		gallery.instant = menu_shot != ""
		layer.add_child(gallery)
		gallery.sound_requested.connect(func(id: String): sfx.play(id))
		gallery.closed.connect(_on_gallery_closed)
	menu.visible = false
	gallery.open()
	print("GALLERY_OPEN ", gallery.list.size())


func _on_gallery_closed() -> void:
	menu.resume_title("gallery")


## 選單淡出、整個畫面淡到底色，再換場景（main.gd 開場淡入）
func _leave() -> void:
	leaving = true
	var tween := create_tween()
	tween.tween_property(menu, "modulate:a", 0.0, FADE_OUT_MS / 1000.0)
	tween.tween_callback(func(): get_tree().change_scene_to_file(MAIN_SCENE))


func _process(_delta: float) -> void:
	if menu == null or leaving:
		return
	frame += 1
	if via_title:
		_auto_new()
	elif menu_shot == "title":
		_shots()


## --via-title：每 15 格按一次，選「新的旅程」；有確認框選「開始新的旅程」
func _auto_new() -> void:
	if frame % 15 != 0:
		return
	if menu.kind() == "root":
		menu.sel = menu.items.find("new")
		menu.handle("accept")
	elif menu.kind() == "confirm":
		menu.page().sel = 1
		menu.handle("accept")


## --menu-shot=title：依序拍標題、確認框（有存檔才有）、設定三個分頁、滑鼠滑過的標題
func _shots() -> void:
	match frame:
		30:
			_save("menu_title")
		32:
			if menu.save_state != "none":
				menu.open_confirm("new", "new")
		45:
			if menu.kind() == "confirm":
				_save("menu_confirm_new")
				menu.handle("cancel")
		50:
			menu.open_settings("video")
		64:
			_save("menu_settings_video")
			menu.select_tab("text")
		78:
			_save("menu_settings_text")
			menu.select_tab("controls")
		92:
			_save("menu_settings_controls")
			menu.handle("cancel")
		100:
			# 滑鼠滑到「設定」那一列：和鍵盤選中一樣亮起來（Kai 12/18：選單都要能用滑鼠）
			var ev := InputEventMouseMotion.new()
			ev.position = MenuScreen.root_row_center("title", menu.items.find("settings"))
			menu._gui_input(ev)
		112:
			_save("menu_title_mouse")
		116:
			# 角色圖庫：清單（主角、居民）、白貓詳細頁各分頁、居民的被打反應、放大
			menu.sel = menu.items.find("gallery")
			menu.handle("accept")
		124:
			_save("gallery_list")
			gallery.handle("next_group")
		130:
			_save("gallery_list_residents")
			gallery.handle("prev_group")
			gallery.handle("accept")
		136:
			_gallery_tab_shots(136)
		_:
			if frame > 136 and frame < 400:
				_gallery_tab_shots(frame)


## 圖庫詳細頁：白貓每個分頁拍一張，再換到伊莉絲拍資料與被打反應、放大檢視，最後回標題
func _gallery_tab_shots(f: int) -> void:
	if (f - 136) % 6 != 0:
		return
	var step := (f - 136) / 6
	var white_tabs := gallery.tabs().size() if gallery.current().get("id", "") == "whitecat" else 0
	if gallery.view == "detail" and gallery.current().get("id", "") == "whitecat":
		_save("gallery_whitecat_%s" % gallery.tab())
		if gallery.tab_i + 1 < white_tabs:
			gallery.handle("right")
		else:
			gallery.handle("down")
		return
	if gallery.view == "detail" and gallery.current().get("id", "") == "iris":
		if gallery.tab() != "hitstates":
			_save("gallery_iris_%s" % gallery.tab())
			gallery.tab_i = gallery.tabs().find("hitstates")
			gallery.queue_redraw()
		else:
			_save("gallery_iris_hitstates")
			gallery.handle("accept")
		return
	if gallery.view == "zoom":
		_save("gallery_zoom")
		gallery.handle("cancel")
		gallery.handle("cancel")
		gallery.handle("cancel")
		return
	if gallery.visible == false and step > 0:
		_save("menu_title_after_gallery")
		print("GALLERY_SHOTS ok sel=", menu.items[menu.sel])
		print("MENU_SHOTS ok title")
		get_tree().quit(0)


func _save(shot: String) -> void:
	if shot_dir == "":
		return
	var image := get_viewport().get_texture().get_image()
	if image != null:
		image.save_png("%s/%s.png" % [shot_dir, shot])
		print("MENU_SHOT ", shot)
