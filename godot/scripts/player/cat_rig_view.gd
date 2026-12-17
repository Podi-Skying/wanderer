class_name CatRigView
extends Node2D
## 白貓的骨架動畫，改用 Godot 原生的 Skeleton2D + Bone2D + AnimationPlayer（照 ChatGPT 的建議）。
## cat-rig.json 的十個動作在載入時「烘焙」成 Animation：每秒 60 格取樣舊的骨架計算（含緩動、
## 提燈不跟身體轉），寫成每根骨頭的旋轉軌道，角度跨過 ±180° 時會接續，不會繞一大圈。
## AnimationPlayer 用手動推進，只在 update_pose(now) 時往前走，所以打擊停頓時動畫也一起停。
## 換動作的過渡交給 AnimationPlayer 自己的混合。腳底中心就是這個節點的原點。

const ATLAS_PATH := "res://assets/characters/cat/cat-parts.png"
const FRAMES_PATH := "res://assets/characters/cat/cat-parts.json"
## 後側手腳的顏色（美術 sprint3-art-cat A6）：乘 0.76、偏一點冷。原本 #A4A4B2（乘 0.64）白毛變中灰、靴子近黑，
## 讀起來像另一種材質；改淡後是「在後面、比較暗」
const BACK_TINT := Color8(0xc2, 0xc2, 0xcc)
const BAKE_FPS := 60.0
const SKELETON_NAME := "Skeleton"

static var _library: AnimationLibrary

var rig: Dictionary
var skeleton: Skeleton2D
var bones := {}       # 骨頭名 -> Bone2D
var sprites := {}     # 骨頭名 -> Sprite2D（照 drawOrder 疊）
var player: AnimationPlayer
var clip := "idle"
var _last_now := -1.0
var _flashing := false
var _image_scale := 2.0
## 提燈部件的原本取圖、熄掉的燈籠取圖（B8：cat-parts.json 有 lantern_out 部件才有，同尺寸同關節點）
var _lantern_region := Rect2()
var _lantern_out_region := Rect2()
## 受傷閃色（A9）：HitFlash 的 shader 掛在這個節點，各部件用 use_parent_material 共用；顏色是淡玫瑰
var _flash_mat: ShaderMaterial
var _flash_amount := 0.0


func _ready() -> void:
	rig = CatRig.load_rig()
	_image_scale = 1.0 / float(rig.atlasScale)
	skeleton = Skeleton2D.new()
	skeleton.name = SKELETON_NAME
	skeleton.scale = Vector2.ONE * float(rig.scale)
	add_child(skeleton)
	for bone_def in rig.bones:
		var bone := Bone2D.new()
		bone.name = bone_def.name
		bone.set_autocalculate_length_and_angle(false)
		bone.set_length(1.0)
		bone.transform = rest_transform(rig, bone_def)
		bone.rest = bone.transform
		var parent: Node = skeleton if bone_def.parent == null else bones[bone_def.parent]
		parent.add_child(bone)
		bones[bone_def.name] = bone
	_build_sprites()
	player = AnimationPlayer.new()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library("", library(rig))
	player.play("idle")
	player.advance(0.0)
	_sync_sprites()


func _build_sprites() -> void:
	_flash_mat = HitFlash.material()
	_flash_mat.set_shader_parameter("flash_color", Player.HURT_FLASH_COLOR)
	material = _flash_mat
	var atlas: Texture2D = load(ATLAS_PATH)
	var frames_data = JSON.parse_string(FileAccess.get_file_as_string(FRAMES_PATH))
	var frames: Dictionary = frames_data.frames
	var atlas_scale := float(rig.atlasScale)
	var by_name := {}
	for bone_def in rig.bones:
		by_name[bone_def.name] = bone_def
	for bone_name in rig.drawOrder:
		var bone_def: Dictionary = by_name[bone_name]
		var frame: Dictionary = frames[bone_def.part].frame
		var region := AtlasTexture.new()
		region.atlas = atlas
		region.region = Rect2(frame.x, frame.y, frame.w, frame.h)
		var sprite := Sprite2D.new()
		sprite.texture = region
		sprite.centered = false
		sprite.offset = -Vector2(float(bone_def.pivot[0]), float(bone_def.pivot[1])) * atlas_scale
		sprite.use_parent_material = true
		if bone_def.get("back", false):
			sprite.modulate = BACK_TINT
		add_child(sprite)
		sprites[bone_name] = sprite
		if bone_name == "lantern":
			_lantern_region = region.region
	if frames.has("lantern_out"):
		var out_frame: Dictionary = frames.lantern_out.frame
		_lantern_out_region = Rect2(out_frame.x, out_frame.y, out_frame.w, out_frame.h)


## 直接擺到某個動作的某一格（不混合、不往前推）。截圖工具 tools/cat_pose_sheet.gd 用；遊戲裡照舊用 play()
func show_pose(clip_name: String, t01: float) -> void:
	clip = clip_name
	player.play(clip_name, 0.0)
	player.seek(clampf(t01, 0.0, 1.0) * player.current_animation_length, true)
	_sync_sprites()


## 換動作。同一個循環動作重複呼叫不會重來；restart=true 一定重頭播（連擊每一下）。
## duration_ms 給了就把整段縮放到這個長度。
func play(next_clip: String, now: float, duration_ms: float = -1.0, blend: float = 90.0, restart: bool = false) -> void:
	if next_clip == clip and not restart:
		return
	var natural_ms := float(rig.clips[next_clip].ms)
	var speed := natural_ms / duration_ms if duration_ms > 0.0 else 1.0
	var same := next_clip == clip
	clip = next_clip
	player.play(next_clip, blend / 1000.0, speed)
	if same:
		player.seek(0.0, true)
	if _last_now < 0.0:
		_last_now = now


## 每個物理格由主角呼叫：照遊戲時鐘把動畫往前推。
func update_pose(now: float, speed_scale: float = 1.0) -> void:
	if _last_now < 0.0:
		_last_now = now
	var dt := maxf(0.0, now - _last_now) / 1000.0 * speed_scale
	_last_now = now
	player.advance(dt)
	_sync_sprites()


func _sync_sprites() -> void:
	var image := Transform2D().scaled(Vector2.ONE * _image_scale)
	for bone_name in sprites:
		(sprites[bone_name] as Sprite2D).transform = bone_transform(bone_name) * image


## 骨頭相對這個節點（未翻面）的變換
func bone_transform(bone_name: String) -> Transform2D:
	var node: Node2D = bones[bone_name]
	var t := node.transform
	var parent := node.get_parent()
	while parent is Bone2D:
		t = (parent as Bone2D).transform * t
		parent = parent.get_parent()
	return skeleton.transform * t


## 某個骨頭現在相對這個節點的位置（已含左右翻面）
func bone_local(bone_name: String) -> Vector2:
	var p := bone_transform(bone_name).origin
	return Vector2(p.x * scale.x, p.y)


## 燈芯在燈籠部件上的位置（骨頭空間，原圖像素）：燈芯 (80,140) 減掉掛點 pivot (80,34)（美術 sprint3-art-lantern-menu 1.4）
const LANTERN_WICK := Vector2(0.0, 106.0)


## 燈芯現在相對這個節點的位置（已含左右翻面）：提燈的光放在這裡，光從燈籠裡發出
func lantern_flame_local() -> Vector2:
	var p := bone_transform("lantern") * LANTERN_WICK
	return Vector2(p.x * scale.x, p.y)


## 提燈熄掉／亮回來（主角死亡 A3、重生 A5）：有 B8 的熄燈籠部件就換貼圖（out 決定），沒有就把燈籠染暗（tint）
func set_lantern(tint: Color, out: bool) -> void:
	var sprite: Sprite2D = sprites.get("lantern")
	if sprite == null:
		return
	if has_lantern_out_art():
		(sprite.texture as AtlasTexture).region = _lantern_out_region if out else _lantern_region
		sprite.modulate = Color.WHITE
	else:
		sprite.modulate = tint


## 受傷閃色的強度（0 = 原色）
func set_flash(amount: float) -> void:
	if _flash_mat == null or is_equal_approx(amount, _flash_amount):
		return
	_flash_amount = amount
	_flash_mat.set_shader_parameter("amount", amount)


func flash_amount() -> float:
	return _flash_amount


func has_lantern_out_art() -> bool:
	return _lantern_out_region.has_area()


## 受傷時一閃紅；傳 null 還原
func flash(color) -> void:
	if color == null:
		if not _flashing:
			return
		_flashing = false
		for bone_def in rig.bones:
			if sprites.has(bone_def.name):
				(sprites[bone_def.name] as Sprite2D).modulate = BACK_TINT if bone_def.get("back", false) else Color.WHITE
		return
	_flashing = true
	for bone_name in sprites:
		(sprites[bone_name] as Sprite2D).modulate = color


# ---- 烘焙：cat-rig.json → Animation ----

## 骨頭的靜止變換：接在父骨頭原圖上的哪一點，減掉父骨頭的關節點
static func rest_transform(rig_def: Dictionary, bone_def: Dictionary) -> Transform2D:
	var bone_scale := float(bone_def.get("scale", 1.0))
	if bone_def.parent == null:
		return Transform2D(0.0, Vector2.ONE * bone_scale, 0.0, Vector2(0.0, -float(rig_def.hipHeight)))
	var parent_def: Dictionary = _bone_def(rig_def, bone_def.parent)
	var at: Array = bone_def.get("at", parent_def.pivot)
	var offset := Vector2(float(at[0]) - float(parent_def.pivot[0]), float(at[1]) - float(parent_def.pivot[1]))
	return Transform2D(0.0, Vector2.ONE * bone_scale, 0.0, offset)


static func _bone_def(rig_def: Dictionary, bone_name: String) -> Dictionary:
	for bone_def in rig_def.bones:
		if bone_def.name == bone_name:
			return bone_def
	return {}


## AnimationPlayer（掛在這個節點下）看到的骨頭路徑
static func bone_path(rig_def: Dictionary, bone_name: String) -> String:
	var parts: Array[String] = []
	var current := bone_name
	while current != "":
		parts.push_front(current)
		var parent = _bone_def(rig_def, current).parent
		current = "" if parent == null else String(parent)
	return SKELETON_NAME + "/" + "/".join(parts)


static func library(rig_def: Dictionary) -> AnimationLibrary:
	if _library == null:
		_library = AnimationLibrary.new()
		for clip_name in rig_def.clips:
			_library.add_animation(clip_name, bake_clip(rig_def, clip_name))
	return _library


static func bake_clip(rig_def: Dictionary, clip_name: String) -> Animation:
	var clip_def: Dictionary = rig_def.clips[clip_name]
	var length := float(clip_def.ms) / 1000.0
	var frames := maxi(2, ceili(length * BAKE_FPS) + 1)
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if clip_def["loop"] else Animation.LOOP_NONE
	var root_name: String = rig_def.bones[0].name
	var pos_track := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(pos_track, bone_path(rig_def, root_name) + ":position")
	var rot_tracks := {}
	for bone_def in rig_def.bones:
		var track := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track, bone_path(rig_def, bone_def.name) + ":rotation")
		rot_tracks[bone_def.name] = track
	var previous := {}
	for i in frames:
		var t01 := float(i) / float(frames - 1)
		# 循環動作最後一格用 0.999999，免得取樣繞回第一格前就被當成第一格
		var pose := CatRig.sample_clip(rig_def, clip_name, minf(t01, 0.999999) if clip_def["loop"] else t01)
		var world := CatRig.solve(rig_def, pose)
		var time := t01 * length
		anim.track_insert_key(pos_track, time, Vector2(float(pose.x), -float(rig_def.hipHeight) + float(pose.y)))
		for bone_def in rig_def.bones:
			var local_deg: float
			if bone_def.parent == null or not bone_def.get("hang", false):
				local_deg = float((pose.r as Dictionary).get(bone_def.name, 0.0))
			else:
				local_deg = float(world[bone_def.name].rotation) - float(world[bone_def.parent].rotation)
			if previous.has(bone_def.name):
				var prev: float = previous[bone_def.name]
				local_deg = prev + wrapf(local_deg - prev, -180.0, 180.0)
			previous[bone_def.name] = local_deg
			anim.track_insert_key(rot_tracks[bone_def.name], time, deg_to_rad(local_deg))
	for track in anim.get_track_count():
		anim.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
		anim.value_track_set_update_mode(track, Animation.UPDATE_CONTINUOUS)
	return anim
