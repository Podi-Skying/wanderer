class_name TalkSpot
extends RefCounted
## 對話站位（Kai 12/18）：開始對話時白貓停在 NPC 前方固定距離。
## 規則：白貓（世界半寬 Tuning.TALK.cat_half_w）不能重疊 NPC 或道具；白貓圖邊離 NPC 圖邊至少 npc_gap；
## 碰撞框整個在地面上（離坑邊 edge 以上）、不在流沙上。從 NPC 左邊（NPC 圖面朝左，白貓面向牠）往後找，
## 找不到再試右邊（白貓面朝左）；兩邊都找不到才放寬一級：允許壓在第一夜村莊的背景道具（房子、晾衣繩…）前面，
## 但絕不碰 NPC、燈臺、荊棘、石塊。再找不到就沒有站位：這段對話不靠位置開始（走不到就不開始）。
## 也算 NPC 頭上「…」的位置（置中在圖頂上方），測試用它檢查不和其他物件重疊。
## 全部是純計算：讀 Night 目前載入的那一夜和劇本，不建節點。

const NPC_DIR := "res://assets/npc/"
const VILLAGE_DIR := "res://assets/environment/props/village"


## 劇本裡站在關卡上的人：{"id", "art", "x", "h", "talk", "half_w"}（half_w 量站姿圖；自己的圖沒有就量暫代那張）
static func cast(story: Dictionary) -> Array:
	var out: Array = []
	for spot in Dialogue.cast_spots(story):
		var s: Dictionary = spot.duplicate()
		s["half_w"] = npc_half_w(String(spot.id), String(spot.art), float(spot.h))
		out.append(s)
	return out


static func npc_half_w(id: String, art: String, h: float) -> float:
	var path := NPC_DIR + id + ".webp"
	if not ResourceLoader.exists(path):
		path = NPC_DIR + art + ".webp"
	if not ResourceLoader.exists(path):
		# 沒有圖的剪影：斗篷最寬 0.44 倍身高
		return h * 0.22
	var tex: Texture2D = load(path)
	return float(tex.get_width()) * h / float(tex.get_height()) / 2.0


## 這一夜（Night 目前載入的）會擋住白貓的東西：{"name", "kind", "id", "span": Vector2(左, 右), "top", "bottom"}
## kind：npc、lamp、prop（第一夜村莊背景道具）、thorn、block、ledge（棧板只給「…」檢查，白貓可以站在棧板底下）
static func obstacles(story: Dictionary, night_index: int) -> Array:
	var g := Night.GROUND_TOP
	var out: Array = []
	var meta := art_meta(night_index)
	var lk := NightLevel.LAMP_ART_SCALE
	for stand in Night.LAMP_STANDS:
		var x := float(stand.x)
		# 亮、暗兩張圖的底座位置差幾 px，兩張都算
		var left := INF
		var right := -INF
		var top := INF
		for key in ["lamp_lit", "lamp_unlit"]:
			if not meta.has(key):
				continue
			var lm: Dictionary = meta[key]
			left = minf(left, x - float(lm.base_x) * lk)
			right = maxf(right, x + (float(lm.w) - float(lm.base_x)) * lk)
			top = minf(top, g + 4.0 - float(lm.base_y) * lk)
		out.append({"name": "燈臺 " + String(stand.id), "kind": "lamp", "id": "", "span": Vector2(left, right), "top": top, "bottom": g})
	if night_index == 0:
		var pieces := PropScatter.read_set(VILLAGE_DIR, "prop")
		for spot in Village.LAYOUT:
			var tex: Texture2D = pieces.get(spot[1], null)
			if tex == null:
				continue
			var w := float(tex.get_width()) * float(spot[2]) / float(tex.get_height())
			out.append({"name": String(spot[1]), "kind": "prop", "id": "", "span": Vector2(float(spot[0]) - w / 2.0, float(spot[0]) + w / 2.0),
				"top": g + 6.0 - float(spot[2]), "bottom": g})
	for row in Night.THORN_ROWS:
		# 荊棘的傷害範圍左右多 10
		out.append({"name": "荊棘 %d" % int(row.x), "kind": "thorn", "id": "", "span": Vector2(float(row.x) - 10.0, float(row.x) + float(row.width) + 10.0),
			"top": g - 40.0, "bottom": g})
	for b in Night.BLOCKS:
		out.append({"name": "石塊 %d" % int(b.x), "kind": "block", "id": "", "span": Vector2(float(b.x), float(b.x) + float(b.width)),
			"top": g - float(b.get("height", 100.0)), "bottom": g})
	for c in cast(story):
		out.append({"name": "NPC " + String(c.id), "kind": "npc", "id": String(c.id), "span": Vector2(float(c.x) - float(c.half_w), float(c.x) + float(c.half_w)),
			"top": g - float(c.h), "bottom": g})
	if meta.has("plank_mid"):
		var pm: Dictionary = meta.plank_mid
		var k := NightLevel.LEDGE_ART_SCALE
		for ledge in Night.LEDGES:
			out.append({"name": "棧板 %d" % int(ledge.x), "kind": "ledge", "id": "", "span": Vector2(float(ledge.x), float(ledge.x) + float(ledge.width)),
				"top": float(ledge.y) - float(pm.surface_y) * k, "bottom": float(ledge.y) + (float(pm.h) - float(pm.surface_y)) * k})
	return out


## 地面組美術的尺寸（燈臺、棧板）：霧林的再蓋上這一夜自己的
static func art_meta(night_index: int) -> Dictionary:
	var meta: Dictionary = {}
	var base: Variant = JSON.parse_string(FileAccess.get_file_as_string(NightLevel.FOREST_DIR + "forest.json"))
	if base is Dictionary:
		meta = base
	var dir := NightLevel.ground_set_dir(night_index)
	if dir != "":
		var extra: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + NightLevel.GROUND_SETS[night_index] + ".json"))
		if extra is Dictionary:
			for key in extra:
				meta[key] = extra[key]
	return meta


## 白貓站在 x 時擋到什麼（"" = 站得住）。strict：連背景道具也不能壓
static func blocked_by(x: float, obs: Array, me: String, strict: bool) -> String:
	var t: Dictionary = Tuning.TALK
	var body := float(t.body_half_w)
	var edge := float(t.edge)
	var on_ground := false
	for seg in Night.GROUND_SEGMENTS:
		if x - body - edge >= float(seg.from) and x + body + edge <= float(seg.to):
			on_ground = true
	if not on_ground:
		return "地面"
	for q in Night.QUICKSAND:
		if x - body < float(q.to) and float(q.from) < x + body:
			return "流沙"
	var half := float(t.cat_half_w)
	for o in obs:
		if o.kind == "ledge" or (o.kind == "npc" and String(o.id) == me):
			continue
		if o.kind == "prop" and not strict:
			continue
		var span: Vector2 = o.span
		if x - half < span.y and span.x < x + half:
			return String(o.name)
	return ""


## 一位 NPC 的站位：{"x", "face"（白貓面朝哪邊，1 右）, "strict"（沒有壓到背景道具）, "back"（比最近的位置多退幾 px）}；找不到回傳 {}
static func find(npc_x: float, half_w: float, me: String, obs: Array) -> Dictionary:
	var t: Dictionary = Tuning.TALK
	var near := float(t.npc_gap) + float(t.cat_half_w)
	var step := float(t.step)
	var tries := int(float(t.max_back) / step)
	for strict in [true, false]:
		for side in [-1, 1]:
			for k in tries + 1:
				var x: float = (npc_x - half_w - near - k * step) if side < 0 else (npc_x + half_w + near + k * step)
				# 中間隔著別的 NPC 就不是站在這位 NPC 前面；再往後退也一樣，換另一邊
				if npc_between(x, npc_x, me, obs) != "":
					break
				if blocked_by(x, obs, me, strict) == "":
					return {"x": x, "face": -side, "strict": strict, "back": k * step}
	return {}


## 白貓站在 x、對話的 NPC 在 npc_x：兩個中間有沒有別的 NPC（回傳名字，沒有回傳 ""）
static func npc_between(x: float, npc_x: float, me: String, obs: Array) -> String:
	var lo := minf(x, npc_x)
	var hi := maxf(x, npc_x)
	for o in obs:
		if o.kind != "npc" or String(o.id) == me:
			continue
		var span: Vector2 = o.span
		if span.x < hi and lo < span.y:
			return String(o.name)
	return ""


## 這一夜每段有人的對話的站位：talk id → {"x", "face", "strict", "npc", "npc_x", "half_w", "h"}（沒有站位的對話不在裡面）
static func spots(story: Dictionary, night_index: int) -> Dictionary:
	var obs := obstacles(story, night_index)
	var out := {}
	for c in cast(story):
		var tid := String(c.talk)
		if tid == "":
			continue
		var s := find(float(c.x), float(c.half_w), String(c.id), obs)
		if s.is_empty():
			continue
		s["npc"] = String(c.id)
		s["npc_x"] = float(c.x)
		s["half_w"] = float(c.half_w)
		s["h"] = float(c.h)
		out[tid] = s
	return out


## 走到哪裡就自動開始這段對話：劇本的 x 和站位取比較左邊的（站位在劇本 x 右邊時，走到站位才開始）
static func trigger_x(talk_x: float, spot: Dictionary) -> float:
	if spot.is_empty():
		return talk_x
	return minf(talk_x, float(spot.x))


## 白貓在 x 按 E 能不能開始這段對話：在站位左邊 e_reach 到 NPC 右邊之間
static func in_reach(x: float, spot: Dictionary) -> bool:
	if spot.is_empty():
		return false
	return x >= float(spot.x) - float(Tuning.TALK.e_reach) and x <= float(spot.npc_x) + float(spot.half_w) + float(Tuning.TALK.npc_gap)


## 頭上「…」在世界裡的範圍（置中在 NPC 圖頂上方；含上下晃 4 px）
static func mark_rect(npc_x: float, npc_h: float, ground: float = 600.0) -> Rect2:
	var size := float(Tuning.TALK.mark_size)
	var base := ground - npc_h - float(Tuning.TALK.mark_gap)
	return Rect2(npc_x - size / 2.0, base - size - 4.0, size, size + 8.0)
