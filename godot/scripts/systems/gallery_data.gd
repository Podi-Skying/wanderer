class_name GalleryData
extends RefCounted
## 角色圖庫的資料（設計部 docs/studio/design/character-gallery.md 第 4、5、9 節）：
## 讀 data/characters/*.json、依類別＋order 排序、決定詳細頁有哪些分頁。畫面在 ui/gallery_screen.gd。

const DIR := "res://data/characters"
const ART_DIR := "res://assets/gallery"
## 清單頁分頁（類別）的順序與名字
const GROUPS := ["hero", "resident", "boss", "enemy"]
const GROUP_LABELS := {"hero": "主角", "resident": "居民", "boss": "頭目", "enemy": "敵人"}
## 詳細頁分頁的順序。info、palette 是程式字頁；其他對應 sheets 的區塊（keyart 在左欄，不當分頁）
const TABS := ["info", "turnaround", "expr", "palette", "parts", "props", "rig", "actions", "hitstates"]
const TAB_LABELS := {"info": "資料", "turnaround": "三視圖", "expr": "表情", "palette": "配色", "parts": "拆件",
	"props": "配件", "rig": "骨架", "actions": "動作", "hitstates": "被打反應"}
## 只有某些類別才有的分頁（第 5 節：被打反應只有居民）
const TAB_GROUPS := {"hitstates": ["resident"]}
## 資料頁的欄位：(欄位, 標題)。空的欄位整列不顯示
const INFO_FIELDS := [["bio", "背景"], ["personality", "個性"], ["quote", "口頭禪"], ["relation", "和白貓的關係"],
	["mbti", "MBTI"], ["sin", "七罪"], ["first_seen", "首次登場"]]


## 讀資料夾裡全部角色，排好順序。壞檔、缺必要欄位、類別不認得的跳過（印警告，不當機）
static func load_all(dir: String = DIR) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".json"):
			continue
		var c := parse(FileAccess.get_file_as_string(dir.path_join(f)))
		if c.is_empty():
			push_warning("圖庫：跳過讀不懂的角色檔 %s" % f)
			continue
		out.append(c)
	sort(out)
	return out


## 一個角色檔的內容；不合格回傳 {}
static func parse(text: String) -> Dictionary:
	var data: Variant = JSON.parse_string(text)
	if not (data is Dictionary):
		return {}
	var c: Dictionary = data
	if String(c.get("id", "")) == "" or String(c.get("name", "")) == "" or not GROUPS.has(String(c.get("group", ""))):
		return {}
	# 沒寫或型別不對的欄位補成空的，畫面和分頁規則都不用再檢查
	for pair in [["sheets", {}], ["palette", []], ["rig_points", []]]:
		if typeof(c.get(pair[0])) != typeof(pair[1]):
			c[pair[0]] = pair[1]
	return c


static func sort(list: Array) -> void:
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ga := GROUPS.find(String(a.group))
		var gb := GROUPS.find(String(b.group))
		if ga != gb:
			return ga < gb
		if float(a.get("order", 0)) != float(b.get("order", 0)):
			return float(a.get("order", 0)) < float(b.get("order", 0))
		return String(a.id) < String(b.id))


## 有角色的類別（清單頁分頁）；沒有角色的類別不顯示
static func groups_of(list: Array) -> Array:
	var out: Array = []
	for g in GROUPS:
		for c in list:
			if String(c.group) == g:
				out.append(g)
				break
	return out


static func in_group(list: Array, group: String) -> Array:
	return list.filter(func(c: Dictionary) -> bool: return String(c.group) == group)


## 區塊圖的路徑（res://assets/gallery/<id>/<編號>.webp）；sheets 沒寫回傳 ""
static func sheet_path(c: Dictionary, block: String) -> String:
	var code := String(c.get("sheets", {}).get(block, ""))
	if code == "":
		return ""
	return "%s/%s/%s.webp" % [ART_DIR, String(c.id), code]


## 這張圖真的在嗎（sheets 寫了但檔案不在也算沒有）
static func has_sheet(c: Dictionary, block: String) -> bool:
	var p := sheet_path(c, block)
	return p != "" and ResourceLoader.exists(p)


## 詳細頁要顯示的分頁（沒有圖、也沒有文字的分頁不出現）
static func tabs_for(c: Dictionary) -> Array:
	var out: Array = []
	for t in TABS:
		if TAB_GROUPS.has(t) and not (TAB_GROUPS[t] as Array).has(String(c.group)):
			continue
		match t:
			"info":
				if not info_rows(c).is_empty():
					out.append(t)
			"palette":
				if not (c.palette as Array).is_empty() or has_sheet(c, "material"):
					out.append(t)
			_:
				if has_sheet(c, t):
					out.append(t)
	return out


## 資料頁的列：[[標題, 內容], …]，空欄位不出現
static func info_rows(c: Dictionary) -> Array:
	var out: Array = []
	for pair in INFO_FIELDS:
		var v := String(c.get(pair[0], "")).strip_edges()
		if v != "":
			out.append([pair[1], v])
	return out


## 左欄種族那一行：「山羊血脈獸娘・155 cm・5.5 頭身」（空的部分省略）
static func subtitle(c: Dictionary) -> String:
	var parts: Array = []
	if String(c.get("species", "")) != "":
		parts.append(String(c.species))
	if float(c.get("height_cm", 0)) > 0.0:
		parts.append("%d cm" % int(c.height_cm))
	if float(c.get("head_ratio", 0)) > 0.0:
		parts.append("%s 頭身" % str(snappedf(float(c.head_ratio), 0.1)).trim_suffix(".0"))
	return "・".join(parts)


## 圖等比縮小放進框裡、置中，不放大（第 3.2 節）
static func fit_rect(img: Vector2, box: Rect2) -> Rect2:
	if img.x <= 0.0 or img.y <= 0.0:
		return Rect2(box.get_center(), Vector2.ZERO)
	var k := minf(1.0, minf(box.size.x / img.x, box.size.y / img.y))
	var s := img * k
	return Rect2(box.position + (box.size - s) / 2.0, s)
