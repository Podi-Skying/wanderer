class_name Sins
extends RefCounted
## 七罪 v1（懲罰版）：旅人反覆傷害別人才累積的懲罰值。白貓不能主動使用任何罪的力量。
## 規則在 res://data/rules/sins.json（數值、門檻、效果都在那裡調）；這裡只負責算。
## 傲慢、憤怒、懶惰有效果；嫉妒、貪婪、暴食、色欲只記數值（enabled false）。
##
## 每罪 0–100，四級。增長：gain = min(event_cap, round(B × S × R × K × C [× 同場景 0.5]))，
## 再受「同場景上限」「單夜上限」夾住。效果只在安全點（對話關閉、燈臺、重生、每夜開始）換等級：
## level 是「目前套用中的等級」，可以暫時和 value 算出來的等級不同。

const RULES_PATH := "res://data/rules/sins.json"
const ALL := ["pride", "wrath", "sloth", "envy", "greed", "gluttony", "lust"]
## 程式強制的界線（規則檔被改錯時也不會比這更重）
const HARD_MIN_HEALTH := 60
const HARD_MIN_GROUND := 0.75
const HARD_MIN_COMBINED := 0.4
const HARD_MAX_STARFIRE_COST := 33.0
const HARD_MAX_STARFIRE_CD := 1.5

static var rules: Dictionary = load_rules()
static var state: Dictionary = fresh_state()


static func load_rules(path: String = RULES_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("讀不到七罪規則：" + path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func fresh_entry() -> Dictionary:
	return {"value": 0, "scenes": [], "scene_gain": {}, "night_gain": 0, "last_gain_night": -1, "level": 0}


static func fresh_state() -> Dictionary:
	var out := {}
	for s in ALL:
		out[s] = fresh_entry()
	return out


static func reset() -> void:
	state = fresh_state()


static func value(sk: String) -> int:
	return int(state.get(sk, {}).get("value", 0))


static func enabled(sk: String) -> bool:
	return bool(rules.get("enabled", {}).get(sk, false))


## 開發用預設（命令列 --sins=）："max" 三種有懲罰的罪都 100；或 "pride:60,wrath:80,sloth:55"
static func apply_preset(spec: String) -> void:
	var pairs := {}
	if spec == "max":
		for sk in ALL:
			if enabled(sk):
				pairs[sk] = 100
	else:
		for part in spec.split(",", false):
			var kv: PackedStringArray = String(part).split(":")
			if kv.size() == 2 and state.has(kv[0].strip_edges()):
				pairs[kv[0].strip_edges()] = clampi(int(kv[1]), 0, int(rules.get("max_value", 100)))
	for sk in pairs:
		state[sk]["value"] = int(pairs[sk])
	refresh_levels()


## 數值換算的等級（0–3）
static func level_of_value(v: float) -> int:
	var lv := 0
	for t in rules.get("levels", [25, 50, 75]):
		if v >= float(t):
			lv += 1
	return lv


## 目前套用中的等級（沒有效果的罪一律 0）
static func level(sk: String) -> int:
	if not enabled(sk):
		return 0
	return int(state.get(sk, {}).get("level", 0))


## 「輕／一般／重」的基礎值
static func base_of(weight: Variant) -> float:
	return float(rules.get("base", {}).get(String(weight), 0.0))


static func _pick(arr_key: String, i: int, fallback: float) -> float:
	var arr: Variant = rules.get(arr_key, [])
	if not (arr is Array) or arr.is_empty():
		return fallback
	return float(arr[clampi(i, 0, arr.size() - 1)])


## 一個事件對一罪的增長（還沒算同場景、單夜上限）。ctx：severity、scene、context（warned、had_alternative、target_vulnerable、target_surrendered）
static func raw_gain(sk: String, weight: Variant, ev: Dictionary) -> float:
	var ctx: Dictionary = ev.get("context", {}) if ev.get("context", {}) is Dictionary else {}
	if ctx.has("had_alternative") and not bool(ctx.had_alternative):
		return 0.0
	var b := base_of(weight)
	var s := _pick("severity_mult", int(ev.get("severity", 1)) - 1, 1.0)
	var r := _pick("repeat_mult", other_scenes(sk, String(ev.get("scene", ""))), 1.0)
	var warned := bool(ctx.get("warned", false))
	var k := float(rules.get("warned_mult", {}).get("true" if warned else "false", 1.0 if warned else 0.6))
	var vulnerable := bool(ctx.get("target_vulnerable", false)) or bool(ctx.get("target_surrendered", false))
	var c := float(rules.get("vulnerable_mult", 1.2)) if vulnerable else 1.0
	var g := b * s * r * k * c
	if _scene_hits(sk, String(ev.get("scene", ""))) > 0:
		g *= float(rules.get("same_scene_mult", 0.5))
	# 四捨五入（.5 進位）；加一點點避免 13.499999 這種浮點誤差
	return minf(float(rules.get("event_cap", 30)), float(round(g + 0.000001)))


## 這一罪在「其他」場景（不含這次的場景）加過分的場景數
static func other_scenes(sk: String, scene: String) -> int:
	var n := 0
	for sc in state.get(sk, {}).get("scenes", []):
		if String(sc) != scene:
			n += 1
	return n


static func _scene_hits(sk: String, scene: String) -> int:
	if scene.is_empty():
		return 0
	return 1 if state.get(sk, {}).get("scene_gain", {}).has(scene) else 0


## 套用一筆罪的增長：回傳實際加了多少（已夾住場景上限、單夜上限、100）
static func add(sk: String, weight: Variant, ev: Dictionary, night: int) -> int:
	if not state.has(sk):
		return 0
	var e: Dictionary = state[sk]
	var g := int(raw_gain(sk, weight, ev))
	if g <= 0:
		return 0
	var scene := String(ev.get("scene", ""))
	var scene_gain: Dictionary = e.scene_gain
	if not scene.is_empty():
		g = mini(g, int(rules.get("scene_cap", 30)) - int(scene_gain.get(scene, 0)))
	if int(e.last_gain_night) != night:
		e.night_gain = 0
	g = mini(g, int(rules.get("night_cap", 50)) - int(e.night_gain))
	g = mini(g, int(rules.get("max_value", 100)) - int(e.value))
	if g <= 0:
		return 0
	e.value = int(e.value) + g
	e.night_gain = int(e.night_gain) + g
	e.last_gain_night = night
	if not scene.is_empty():
		scene_gain[scene] = int(scene_gain.get(scene, 0)) + g
		if not (e.scenes as Array).has(scene):
			(e.scenes as Array).append(scene)
	return g


## 補救、燈臺休息、平靜的一夜：數值往下（不會低於 0）。回傳實際減了多少（正數）
static func reduce(sk: String, amount: int) -> int:
	if not state.has(sk) or amount <= 0:
		return 0
	var e: Dictionary = state[sk]
	var before := int(e.value)
	e.value = maxi(0, before - amount)
	return before - int(e.value)


## 一個事件對各罪的影響：{"pride": "heavy", ...} 加分；remedy {"sloth": 20} 減分。回傳 {罪: 變化}
static func apply_event(ev: Dictionary, night: int) -> Dictionary:
	var out := {}
	var sins: Variant = ev.get("sins", {})
	if sins is Dictionary:
		for sk in sins:
			var g := add(String(sk), sins[sk], ev, night)
			if g != 0:
				out[sk] = g
	var remedy: Variant = ev.get("remedy", {})
	if remedy is Dictionary:
		for sk in remedy:
			var d := reduce(String(sk), int(remedy[sk]))
			if d != 0:
				out[sk] = int(out.get(sk, 0)) - d
	return out


## 動作事件（打 NPC、期限點）用的罪：sins.json 的 actions
static func action_sins(action_type: String) -> Dictionary:
	var a: Variant = rules.get("actions", {}).get(action_type, {})
	return a if a is Dictionary else {}


## 每夜結束（換夜存檔前）：本夜沒有加分的罪 −10，單夜累計歸零。回傳 {罪: 減了多少}
static func end_night(night: int) -> Dictionary:
	var out := {}
	var calm := -int(rules.get("calm_night", -10))
	for sk in ALL:
		var e: Dictionary = state[sk]
		var gained_tonight := int(e.last_gain_night) == night and int(e.night_gain) > 0
		if not gained_tonight:
			var d := reduce(sk, calm)
			if d > 0:
				out[sk] = d
		e.night_gain = 0
	return out


## 這一夜這一罪加了多少（還沒換夜時才算數）
static func night_gain(sk: String, night: int) -> int:
	var e: Dictionary = state.get(sk, {})
	return int(e.get("night_gain", 0)) if int(e.get("last_gain_night", -1)) == night else 0


## 本夜有沒有加過分（結算句用）
static func gained_on(sk: String, night: int) -> bool:
	var e: Dictionary = state.get(sk, {})
	return int(e.get("last_gain_night", -1)) == night and int(e.get("night_gain", 0)) > 0


## 安全點：照數值更新套用中的等級。回傳等級有變的罪 [{"sk", "from", "to"}]（只列有效果的罪）
static func refresh_levels() -> Array:
	var out := []
	for sk in ALL:
		var e: Dictionary = state[sk]
		var lv := level_of_value(float(e.value))
		if lv != int(e.level):
			if enabled(sk):
				out.append({"sk": sk, "from": int(e.level), "to": lv})
			e.level = lv
	return out


## ---- 效果（都只看套用中的等級） ----

static func _effect(sk: String, key: String, fallback: float) -> float:
	var arr: Variant = rules.get("effects", {}).get(sk, {}).get(key, [])
	if not (arr is Array) or arr.is_empty():
		return fallback
	return float(arr[clampi(level(sk), 0, arr.size() - 1)])


static func _floor(key: String, hard: float) -> float:
	return float(rules.get("floors", {}).get(key, hard))


## 傲慢：最大生命（100／80／60，不低於 60）
static func max_health() -> int:
	var base := int(Tuning.ACTION.max_health)
	var floor_v := maxf(float(HARD_MIN_HEALTH), _floor("max_health", HARD_MIN_HEALTH))
	# 規則表基於正式旅程；試玩更改基礎生命時仍扣同樣的點數。
	var standard := int(Tuning.DEFAULT_ACTION.max_health)
	var penalty := standard - int(_effect("pride", "max_health", standard))
	# 鈴心集滿三枚：上限再加（月下鳴鐘機制 3/6）
	return clampi(base - penalty, int(floor_v), base) + BellHeart.bonus()


## 懶惰：地面行走倍率（只在站在地面上時乘；不低於 0.75）
static func ground_speed_mult() -> float:
	var floor_v := maxf(HARD_MIN_GROUND, _floor("ground_speed_mult", HARD_MIN_GROUND))
	return clampf(_effect("sloth", "ground_speed_mult", 1.0), floor_v, 1.0)


## 地面上的總倍率：地形（流沙）× 懶惰，懶惰不會把它壓到 0.4 以下（原本就低於 0.4 的地形不動）
static func ground_combined(terrain_mult: float) -> float:
	var floor_v := maxf(HARD_MIN_COMBINED, _floor("ground_speed_combined", HARD_MIN_COMBINED))
	return maxf(terrain_mult * ground_speed_mult(), minf(terrain_mult, floor_v))


## 憤怒：星火消耗（20／25／33，不超過 33）
static func starfire_cost() -> float:
	var base := float(Tuning.FEEL.starfire_cost)
	var cap := minf(HARD_MAX_STARFIRE_COST, _floor("starfire_cost", HARD_MAX_STARFIRE_COST))
	var standard := float(Tuning.DEFAULT_FEEL.starfire_cost)
	var extra := _effect("wrath", "starfire_cost", standard) - standard
	return clampf(base + extra, base, cap)


## 憤怒：星火冷卻倍率（3 級 ×1.5，不超過 1.5）
static func starfire_cooldown_mult() -> float:
	var cap := minf(HARD_MAX_STARFIRE_CD, _floor("starfire_cooldown_mult", HARD_MAX_STARFIRE_CD))
	return clampf(_effect("wrath", "starfire_cooldown_mult", 1.0), 1.0, cap)


## ---- 說書人的句子 ----

## 等級變化時要顯示的句子（第二行是規則說明，只在 2、3 級出現）
static func change_lines(change: Dictionary) -> Array:
	var sk := String(change.sk)
	var lines: Dictionary = rules.get("lines", {}).get(sk, {})
	var to := int(change.to)
	var out := []
	if to > int(change.from):
		var up: Array = lines.get("up", [])
		if to < up.size() and String(up[to]) != "":
			out.append(String(up[to]))
		var rule: Array = lines.get("rule", [])
		if to < rule.size() and String(rule[to]) != "":
			var text := String(rule[to])
			if text.contains("%d"):
				text = text % (max_health() if sk == "pride" else int(starfire_cost()))
			out.append(text)
	elif String(lines.get("down", "")) != "":
		out.append(String(lines.down))
	return out


static func lamp_hint(sk: String) -> String:
	return String(rules.get("lines", {}).get(sk, {}).get("lamp_hint", ""))


## ---- 存檔 ----

static func to_dict() -> Dictionary:
	return state.duplicate(true)


## 讀檔：每個欄位檢查過才用；讀檔本身是安全點，level 照 value 重算
static func from_dict(d: Variant) -> void:
	reset()
	if not (d is Dictionary):
		return
	for sk in ALL:
		var src: Variant = d.get(sk, {})
		if not (src is Dictionary):
			continue
		var e: Dictionary = state[sk]
		e.value = clampi(int(src.get("value", 0)), 0, int(rules.get("max_value", 100)))
		e.night_gain = maxi(0, int(src.get("night_gain", 0)))
		e.last_gain_night = int(src.get("last_gain_night", -1))
		var scenes: Variant = src.get("scenes", [])
		if scenes is Array:
			for sc in scenes:
				if sc is String and not (e.scenes as Array).has(sc):
					(e.scenes as Array).append(sc)
		var sg: Variant = src.get("scene_gain", {})
		if sg is Dictionary:
			for sc in sg:
				if sc is String:
					e.scene_gain[sc] = int(sg[sc])
		e.level = level_of_value(float(e.value))
