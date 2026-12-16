class_name CatRigView
extends Node2D
## 白貓的骨架動畫：每個部件一張 Sprite2D，依 cat-rig.json 的骨頭關係擺好。
## 換動作時從上一個姿勢過渡 blend_ms，不會瞬間跳格。腳底中心就是這個節點的原點。

const ATLAS_PATH := "res://assets/characters/cat/cat-parts.png"
const FRAMES_PATH := "res://assets/characters/cat/cat-parts.json"
const BACK_TINT := Color8(0xa4, 0xa4, 0xb2)

var rig: Dictionary
var sprites := {}
var clip := "idle"
var clip_start := 0.0
var clip_ms := 1000.0
var blend_from: Dictionary = {}
var blend_start := 0.0
var blend_ms := 0.0
var last_pose: Dictionary = {"x": 0.0, "y": 0.0, "r": {}}
var _flashing := false


func _ready() -> void:
	rig = CatRig.load_rig()
	var atlas: Texture2D = load(ATLAS_PATH)
	var frames_data = JSON.parse_string(FileAccess.get_file_as_string(FRAMES_PATH))
	var frames: Dictionary = frames_data.frames
	var atlas_scale := float(rig.atlasScale)
	var by_name := {}
	for bone in rig.bones:
		by_name[bone.name] = bone
	for bone_name in rig.drawOrder:
		var bone: Dictionary = by_name[bone_name]
		var frame: Dictionary = frames[bone.part].frame
		var region := AtlasTexture.new()
		region.atlas = atlas
		region.region = Rect2(frame.x, frame.y, frame.w, frame.h)
		var sprite := Sprite2D.new()
		sprite.texture = region
		sprite.centered = false
		sprite.offset = -Vector2(float(bone.pivot[0]), float(bone.pivot[1])) * atlas_scale
		if bone.get("back", false):
			sprite.modulate = BACK_TINT
		add_child(sprite)
		sprites[bone_name] = sprite
	clip_ms = float(rig.clips.idle.ms)
	_apply(0.0)


## 換動作。同一個循環動作重複呼叫不會重來；restart=true 一定重頭播（連擊每一下）。
func play(next_clip: String, now: float, duration_ms: float = -1.0, blend: float = 90.0, restart: bool = false) -> void:
	if next_clip == clip and not restart:
		return
	blend_from = last_pose
	blend_start = now
	blend_ms = blend
	clip = next_clip
	clip_start = now
	clip_ms = duration_ms if duration_ms > 0.0 else float(rig.clips[next_clip].ms)


func update_pose(now: float, speed_scale: float = 1.0) -> void:
	var t := (now - clip_start) / clip_ms * speed_scale
	var pose := CatRig.sample_clip(rig, clip, t)
	if not blend_from.is_empty() and now - blend_start < blend_ms:
		pose = CatRig.mix_poses(blend_from, pose, (now - blend_start) / blend_ms)
	else:
		blend_from = {}
	last_pose = pose
	_apply(0.0)


func _apply(_unused: float) -> void:
	var world := CatRig.solve(rig, last_pose)
	var k := float(rig.scale)
	var image_scale := k / float(rig.atlasScale)
	for bone_name in sprites:
		var w: Dictionary = world[bone_name]
		var sprite: Sprite2D = sprites[bone_name]
		sprite.position = Vector2(float(w.x) * k, float(w.y) * k)
		sprite.rotation = deg_to_rad(float(w.rotation))
		sprite.scale = Vector2.ONE * float(w.scale) * image_scale


## 某個骨頭現在相對這個節點的位置（已含左右翻面）
func bone_local(bone_name: String) -> Vector2:
	var w: Dictionary = CatRig.solve(rig, last_pose)[bone_name]
	var k := float(rig.scale)
	return Vector2(float(w.x) * k * scale.x, float(w.y) * k)


## 受傷時一閃紅；傳 null 還原
func flash(color) -> void:
	if color == null:
		if not _flashing:
			return
		_flashing = false
		for bone in rig.bones:
			if sprites.has(bone.name):
				(sprites[bone.name] as Sprite2D).modulate = BACK_TINT if bone.get("back", false) else Color.WHITE
		return
	_flashing = true
	for bone_name in sprites:
		(sprites[bone_name] as Sprite2D).modulate = color
