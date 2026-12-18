class_name CatRig
extends RefCounted
## 白貓骨架動畫的純計算部分：讀 cat-rig.json，算出每個部件在某個時刻的位置與角度。
## 座標都用原圖像素，最後乘上 rig.scale 才是畫面像素。角度一律順時針為正（和 Godot 一樣）。

const RIG_PATH := "res://assets/characters/cat/cat-rig.json"

static var _cached: Dictionary = {}


static func load_rig() -> Dictionary:
	if _cached.is_empty():
		var text := FileAccess.get_file_as_string(RIG_PATH)
		var parsed = JSON.parse_string(text)
		if typeof(parsed) == TYPE_DICTIONARY:
			_cached = parsed
	return _cached


static func _ease(u: float) -> float:
	return 0.5 - 0.5 * cos(PI * u)


static func _pose_of(key: Dictionary) -> Dictionary:
	return {"x": float(key.get("x", 0.0)), "y": float(key.get("y", 0.0)), "r": key.get("r", {})}


## t01：片段裡的進度。循環片段會繞回，一次性的停在最後一格。
static func sample_clip(rig: Dictionary, clip: String, t01: float) -> Dictionary:
	var clip_def: Dictionary = rig.clips.get(clip, {})
	if clip_def.is_empty() or (clip_def["keys"] as Array).is_empty():
		return {"x": 0.0, "y": 0.0, "r": {}}
	var t := fposmod(t01, 1.0) if clip_def["loop"] else clampf(t01, 0.0, 1.0)
	var keys: Array = clip_def["keys"]
	var a: Dictionary = keys[keys.size() - 1]
	var b := a
	var u := 0.0
	for i in range(keys.size() - 1):
		var ka: Dictionary = keys[i]
		var kb: Dictionary = keys[i + 1]
		if t >= float(ka.t) and t <= float(kb.t):
			a = ka
			b = kb
			u = _ease((t - float(ka.t)) / maxf(1e-6, float(kb.t) - float(ka.t)))
			break
	if t < float(keys[0].t):
		a = keys[0]
		b = keys[0]
		u = 0.0
	return mix_poses(_pose_of(a), _pose_of(b), u)


static func mix_poses(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var r := {}
	var ar: Dictionary = a.r
	var br: Dictionary = b.r
	for bone_name in ar.keys() + br.keys():
		r[bone_name] = float(ar.get(bone_name, 0.0)) * (1.0 - u) + float(br.get(bone_name, 0.0)) * u
	return {"x": a.x * (1.0 - u) + b.x * u, "y": a.y * (1.0 - u) + b.y * u, "r": r}


## 骨架的正向運算：腳底中心是 (0,0)，往右是臉朝的方向，y 往下為正。單位是原圖像素。
## 回傳 { 骨頭名: {"x","y","rotation"(度),"scale"} }
static func solve(rig: Dictionary, pose: Dictionary) -> Dictionary:
	var world := {}
	var by_name := {}
	for bone in rig.bones:
		by_name[bone.name] = bone
	var pr: Dictionary = pose.r
	for bone in rig.bones:
		var delta := float(pr.get(bone.name, 0.0))
		var bone_scale := float(bone.get("scale", 1.0))
		if bone.parent == null:
			world[bone.name] = {"x": pose.x, "y": -float(rig.hipHeight) + pose.y, "rotation": delta, "scale": bone_scale}
			continue
		var parent: Dictionary = world[bone.parent]
		var parent_bone: Dictionary = by_name[bone.parent]
		var at: Array = bone.get("at", parent_bone.pivot)
		var qx := float(at[0]) - float(parent_bone.pivot[0])
		var qy := float(at[1]) - float(parent_bone.pivot[1])
		var rad := deg_to_rad(float(parent.rotation))
		var c := cos(rad)
		var s := sin(rad)
		world[bone.name] = {
			"x": parent.x + (qx * c - qy * s) * parent.scale,
			"y": parent.y + (qx * s + qy * c) * parent.scale,
			"rotation": delta if bone.get("hang", false) else float(parent.rotation) + delta,
			"scale": float(parent.scale) * bone_scale,
		}
	return world


## 畫面上大約多高（px）
static func height_px(rig: Dictionary) -> float:
	var world := solve(rig, {"x": 0.0, "y": 0.0, "r": {}})
	var top := 0.0
	for bone in rig.bones:
		var w: Dictionary = world[bone.name]
		top = minf(top, float(w.y) - float(bone.pivot[1]) * float(w.scale))
	return -top * float(rig.scale)


## 某個部件在這個姿勢下最低的不透明像素在哪（原圖像素，腳底為 0、往下為正）。
## image：cat-parts.webp；frame：cat-parts.json 裡這個部件的 frame。step：每幾個部件圖像素取一點（越大越快、越粗）。
## 測試用來量靴底貼地、裙擺離地（骨頭關節點量不到部件的外形）。
static func part_bottom(rig: Dictionary, world: Dictionary, bone_name: String, image: Image, frame: Dictionary, step: int = 2) -> float:
	var bone_def: Dictionary = {}
	for b in rig.bones:
		if b.name == bone_name:
			bone_def = b
	var w: Dictionary = world[bone_name]
	var atlas_scale := float(rig.atlasScale)
	var rad := deg_to_rad(float(w.rotation))
	var c := cos(rad)
	var s := sin(rad)
	var k := float(w.scale)
	var px := float(bone_def.pivot[0])
	var py := float(bone_def.pivot[1])
	var lowest := -INF
	var fx := int(frame.x)
	var fy := int(frame.y)
	for v in range(0, int(frame.h), step):
		for u in range(0, int(frame.w), step):
			if image.get_pixel(fx + u, fy + v).a < 0.16:
				continue
			var ox := float(u) / atlas_scale - px
			var oy := float(v) / atlas_scale - py
			lowest = maxf(lowest, float(w.y) + (ox * s + oy * c) * k)
	return lowest


## 某個部件在這個姿勢下所有不透明像素的位置（原圖像素，腳底為 0、往下為正；臉朝右）。
## 測試用：量提燈和頭（臉）在每一格有沒有疊在一起（sprint3-art-lantern-menu 1.3）
static func part_points(rig: Dictionary, world: Dictionary, bone_name: String, image: Image, frame: Dictionary, step: int = 3) -> PackedVector2Array:
	var bone_def: Dictionary = {}
	for b in rig.bones:
		if b.name == bone_name:
			bone_def = b
	var w: Dictionary = world[bone_name]
	var atlas_scale := float(rig.atlasScale)
	var rad := deg_to_rad(float(w.rotation))
	var c := cos(rad)
	var s := sin(rad)
	var k := float(w.scale)
	var px := float(bone_def.pivot[0])
	var py := float(bone_def.pivot[1])
	var out := PackedVector2Array()
	var fx := int(frame.x)
	var fy := int(frame.y)
	for v in range(0, int(frame.h), step):
		for u in range(0, int(frame.w), step):
			if image.get_pixel(fx + u, fy + v).a < 0.16:
				continue
			var ox := float(u) / atlas_scale - px
			var oy := float(v) / atlas_scale - py
			out.append(Vector2(float(w.x) + (ox * c - oy * s) * k, float(w.y) + (ox * s + oy * c) * k))
	return out


## 部件不透明像素的高度（原圖像素，未乘骨頭縮放）
static func part_opaque_height(rig: Dictionary, image: Image, frame: Dictionary) -> float:
	var top := -1
	var bottom := -1
	for v in int(frame.h):
		for u in int(frame.w):
			if image.get_pixel(int(frame.x) + u, int(frame.y) + v).a >= 0.16:
				if top < 0:
					top = v
				bottom = v
				break
	return float(bottom - top + 1) / float(rig.atlasScale) if top >= 0 else 0.0
