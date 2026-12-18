class_name PropScatter
## 把 ChatGPT 畫的零件組（樹幹、草叢）散放成一層背景，取代會一直重複的整張圖。
## 位置用固定種子算，同一夜每次進來長得一樣。


## 在 [0, span] 之間排零件：回傳 [{name, x, scale, flip}]，x 是零件底部中心
static func place(names: Array, span: float, rng_seed: int, gap_min: float, gap_max: float,
		scale_min: float, scale_max: float) -> Array:
	var out: Array = []
	if names.is_empty() or span <= 0.0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var x := rng.randf_range(0.0, gap_max)
	var last := ""
	while x < span:
		var name: String = names[rng.randi() % names.size()]
		# 同一個零件不連著出現兩次，免得一眼看出重複
		if name == last and names.size() > 1:
			name = names[(names.find(name) + 1) % names.size()]
		last = name
		out.append({"name": name, "x": x, "scale": rng.randf_range(scale_min, scale_max), "flip": rng.randf() < 0.5})
		x += rng.randf_range(gap_min, gap_max)
	return out


## 讀零件組的說明檔（split_sheet.py 產生的 <前綴>.json），沒有就回傳空的
static func read_set(dir: String, prefix: String) -> Dictionary:
	var path := "%s/%s.json" % [dir, prefix]
	if not FileAccess.file_exists(path):
		return {}
	var meta = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not meta is Dictionary:
		return {}
	var out := {}
	for name in meta.keys():
		var tex_path := "%s/%s.webp" % [dir, name]
		if ResourceLoader.exists(tex_path):
			out[name] = load(tex_path)
	return out
