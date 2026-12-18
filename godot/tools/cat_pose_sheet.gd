extends SceneTree
## 主角骨架的動作截圖（sprint3 程式部：白貓頭部與四肢，美術 sprint3-art-cat A12）。
## 用遊戲裡同一個 CatRigView（同部件圖、同 cat-rig.json、同後側顏色）擺出每個動作的某一格，存成 PNG：
##   cat_NN_<動作>_<格>.png：原圖 1:1（骨架 0.5 倍＝部件圖 cat-parts.png 的原始像素，不放大），看頭、兜帽、披肩、手腳的銜接
##   cat_game.png：遊戲裡的大小（rig.scale 0.145），全部動作排一排
## 中灰底（和美術示意圖 mockups/cat-rig 同底色，方便對照），一條深色地面線（除錯畫面，不是遊戲畫面）。
## 用法（要有畫面，CI 用 xvfb）：
##   godot --path godot --rendering-driver opengl3 -s res://tools/cat_pose_sheet.gd -- --shot-dir=/某資料夾

const SHOT_DIR_ARG := "--shot-dir="
## [動作, 格（0–1）, 標籤]
const POSES := [
	["idle", 0.0, "idle 0 stand"],
	["idle", 0.5, "idle 0.5 breathe"],
	["run", 0.0, "run 0 contact"],
	["run", 0.25, "run 0.25 pass"],
	["run", 0.5, "run 0.5 contact"],
	["jump", 1.0, "jump 1"],
	["fall", 0.0, "fall 0"],
	["dash", 1.0, "dash 1"],
	["attack1", 0.18, "attack1 0.18 windup"],
	["attack1", 0.36, "attack1 0.36 swipe"],
	["attack2", 0.36, "attack2 0.36 upper"],
	["attack3", 0.18, "attack3 0.18 raise"],
	["attack3", 0.36, "attack3 0.36 slam"],
	["cast", 0.35, "cast 0.35"],
	["hurt", 0.0, "hurt 0 impact"],
	["hurt", 0.55, "hurt 0.55 stagger"],
	["hurt_back", 0.0, "hurt_back 0"],
	["down", 0.22, "down 0.22 recoil"],
	["down", 0.5, "down 0.5 sinking"],
	["down", 1.0, "down 1 kneel"],
	["jump", 0.0, "jump 0 takeoff"],
	["attack2", 0.18, "attack2 0.18 windup"],
]
const PER_SHOT := 3
const CELL := Vector2i(420, 400)
const SHEET_K := 0.5
const GROUND_Y := 372.0
const BG := Color(0.5, 0.5, 0.5)

var shot_dir := ""
var frame := 0
var batch := -1
var nodes: Array[Node] = []
var done := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with(SHOT_DIR_ARG):
			shot_dir = arg.substr(SHOT_DIR_ARG.length())
	if shot_dir == "":
		push_error("cat_pose_sheet：要給 --shot-dir=")
		quit(1)
		return
	RenderingServer.set_default_clear_color(BG)


func _process(_delta: float) -> bool:
	if done:
		return true
	frame += 1
	# 每 4 格換一批：第 1 格擺好，第 3 格拍（等畫面畫完）
	var step := frame % 4
	var index := frame / 4
	var batches := ceili(float(POSES.size()) / PER_SHOT)
	if step == 1:
		_clear()
		if index < batches:
			_place_batch(index)
		elif index == batches:
			_place_game_row()
		else:
			print("CAT_POSES ok %d" % POSES.size())
			done = true
			quit(0)
	elif step == 3:
		var image := root.get_texture().get_image()
		if image == null:
			print("CAT_POSES 拍不到畫面")
			done = true
			quit(1)
			return true
		if index < batches:
			for j in PER_SHOT:
				var i := index * PER_SHOT + j
				if i >= POSES.size():
					break
				var crop := image.get_region(Rect2i(j * CELL.x, 0, CELL.x, CELL.y))
				crop.save_png("%s/cat_%02d_%s_%s.png" % [shot_dir, i, POSES[i][0], str(POSES[i][1])])
		elif index == batches:
			image.get_region(Rect2i(0, 0, 1280, 200)).save_png("%s/cat_game.png" % shot_dir)
	return false


func _clear() -> void:
	for n in nodes:
		n.queue_free()
	nodes.clear()


func _add_cat(clip: String, t01: float, foot: Vector2, k: float) -> void:
	var view := CatRigView.new()
	root.add_child(view)
	view.position = foot
	view.skeleton.scale = Vector2.ONE * k
	view.show_pose(clip, t01)
	nodes.append(view)


func _add_label(text: String, at: Vector2, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(1.0, 1.0, 0.7))
	root.add_child(label)
	nodes.append(label)


func _add_ground(x: float, y: float, w: float) -> void:
	var line := ColorRect.new()
	line.color = Color(0.16, 0.16, 0.16)
	line.position = Vector2(x, y)
	line.size = Vector2(w, 1.0)
	root.add_child(line)
	nodes.append(line)


func _place_batch(index: int) -> void:
	for j in PER_SHOT:
		var i := index * PER_SHOT + j
		if i >= POSES.size():
			break
		var x0 := float(j * CELL.x)
		_add_ground(x0, GROUND_Y, float(CELL.x))
		_add_cat(POSES[i][0], POSES[i][1], Vector2(x0 + CELL.x * 0.5, GROUND_Y), SHEET_K)
		_add_label(POSES[i][2], Vector2(x0 + 6.0, 4.0), 16)


func _place_game_row() -> void:
	var k := float(CatRig.load_rig().scale)
	var gap := 1280.0 / float(POSES.size())
	_add_ground(0.0, 150.0, 1280.0)
	for i in POSES.size():
		_add_cat(POSES[i][0], POSES[i][1], Vector2(gap * (i + 0.5), 150.0), k)
	_add_label("game scale %s (rig.scale)" % k, Vector2(6.0, 4.0), 14)
