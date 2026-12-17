class_name PlayerDeath
extends RefCounted
## 主角（白貓）死亡與重生的時間表（純計算：main.gd、player.gd 和測試共用）。
## 依據：美術總監 docs/studio/handoffs/sprint3-art-round2.md 第二部分 A1–A6；
## 遊戲總監：重生後無敵 3 秒（Tuning.FEEL.respawn_invulnerable_ms，從 respawn 那一刻算）、前 350 ms 鎖輸入、
## 無敵期間低干擾閃爍（透明度 1.0／0.7，週期 200 ms，最後 600 ms 加快）。
##
## 時間 t：死亡時間，從致命一擊（頓幀結束後的遊戲時鐘）算；空中被打死時，扣掉停在後仰那一格等落地的時間。
## 時間 rt：重生時間，從 player.respawn() 那一刻算。

const DEATH_MS := 1500.0
## 骨架 down 動作（cat-rig.json，700 ms）：295 ms 後仰停一拍、545 ms 跪地觸地、700 ms 垂頭定住
const DOWN_MS := 700.0
const DOWN_HOLD_AT := 295.0
const KNEEL_AT := 545.0
## 空中被打死：停在後仰那一格往下掉，落地才接跪倒；600 ms 內沒落地就直接接下去
const AIR_WAIT_MAX_MS := 600.0
## 死亡期間地面摩擦（擊退速度在地上收掉，px/s²）
const GROUND_FRICTION := 1800.0
## 觸地灰塵（A2）：impact_dust 0.14 倍，不透明 0.4 → 0，300 ms，ease-out
const DUST_MS := 300.0
const DUST_SCALE := 0.14
const DUST_ALPHA := 0.4
## 燈熄（A3）：700 ms 起 300 ms ease-in；燈籠部件變暗；燈籠上方一縷煙 800 ms 往上 30 px
const LAMP_OUT_AT := 700.0
const LAMP_OUT_MS := 300.0
const LANTERN_OUT_TINT := Color(0.55, 0.55, 0.62)
## HUD 徽章裡的燈籠熄了之後的亮度
const MEDALLION_OUT := 0.55
const SMOKE_MS := 800.0
const SMOKE_RISE_PX := 30.0
const SMOKE_SCALE := 0.06
const SMOKE_COLOR := Color(0.7, 0.7, 0.75, 0.5)
const SMOKE_ABOVE_LANTERN := 10.0
## 橫幅「燈火熄了……」在燈熄那一刻才出現
const BANNER_AT := LAMP_OUT_AT
const BANNER_MS := 1300.0
## 世界一起暗一點（CanvasModulate × 0.82），重生後 300 ms 回來
const WORLD_DIM := 0.82
const DIM_FROM := 700.0
const DIM_TO := 1000.0
const DIM_BACK_MS := 300.0
## 化成星砂（A4）：900–1400 ms 骨架淡出 ease-in；16 顆星砂每 30 ms 一顆
const DISSOLVE_FROM := 900.0
const DISSOLVE_TO := 1400.0
const MOTE_COUNT := 16
const MOTE_EVERY_MS := 30.0
const MOTE_BONES := ["head", "hood", "cloak", "torso", "tail", "bootF", "bootB"]
## 改用 moth_dust 的那 5 顆（比較散）
const MOTE_DUST_SLOTS := [2, 5, 8, 11, 14]
const MOTE_COLOR := Color(1.0, 0.9, 0.7)
const MOTE_PEAK := 0.9
const MOTE_FADE_IN_MS := 120.0
const MOTE_FADE_OUT_MS := 400.0
const MOTE_SWAY_PX := 4.0
## 重生（A5）
const PAN_MS := 450.0
const GATHER_COUNT := 12
const GATHER_END := 450.0
const GATHER_FROM_LAMP := 4
const APPEAR_FROM := 250.0
const APPEAR_TO := 450.0
const CAST_AT := 250.0
const FLARE_AT := 300.0
const FLARE_UP_MS := 150.0
const FLARE_DOWN_MS := 300.0
const LAMP_GLOW_SCALE := 0.12
const LAMP_FLARE_SCALE := 0.2
const LIGHT_BACK_AT := 300.0
const LIGHT_BACK_MS := 400.0
## 主角身體中心：腳底往上 50 px（星砂聚過去的點）
const BODY_CENTER_DY := -50.0
## 無敵閃爍：聚回來（450 ms）之後才開始
const BLINK_FROM := 450.0
const BLINK_PERIOD := 200.0
const BLINK_FAST_PERIOD := 100.0
const BLINK_FAST_LAST := 600.0
const BLINK_LOW := 0.7
## 美術總監之後可能給的無敵光環圖（fx.json 的 respawn_aura，mode glow）：有圖就畫在主角身後，閃爍照舊
const AURA_KEY := "respawn_aura"
const AURA_SCALE := 0.3
const AURA_ALPHA := 0.55

## B7：白貓死亡分格圖（4 格橫排＋json：frames、w、h、base_y、foot_x；可選 stand_h＝第 1 格站姿身高）
const SHEET_PNG := "res://assets/characters/cat/cat-death.png"
const SHEET_JSON := "res://assets/characters/cat/cat-death.json"
const SHEET_FROM := 295.0
const SHEET_BACK_PX := 8.0
const SHEET_FRAME_AT := [295.0, 545.0, 850.0, 1100.0]
const SHEET_BUMP_PX := 6.0
const SHEET_BUMP_MS := 120.0
const SHEET_CROSS_MS := 150.0
const SHEET_FADE_TO := 1450.0
## 有 B7 時星砂從第 4 格（1100 ms）開始噴
const SHEET_DISSOLVE_FROM := 1100.0
## B8：fx.json 的 cat_motes（pieces 每件 kind：mote、mote_cluster、mote_trail、smoke、lantern_out、lantern_out_fallen）
const MOTES_KEY := "cat_motes"

static var _sheet_meta: Dictionary = {}
static var _sheet_checked := false


static func _u(t: float, a: float, b: float) -> float:
	return clampf((t - a) / maxf(b - a, 0.0001), 0.0, 1.0)


static func ease_in(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u


static func ease_out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u)


static func ease_in_out(u: float) -> float:
	return 0.5 - 0.5 * cos(PI * clampf(u, 0.0, 1.0))


# ---- 死亡（t） ----

## 提燈的光還剩多少（1 → 0）
static func lantern_light_k(t: float) -> float:
	return 1.0 - ease_in(_u(t, LAMP_OUT_AT, LAMP_OUT_AT + LAMP_OUT_MS))


## 燈籠部件的顏色（白 → 暗）
static func lantern_tint(t: float) -> Color:
	return Color.WHITE.lerp(LANTERN_OUT_TINT, 1.0 - lantern_light_k(t))


static func lamp_out(t: float) -> bool:
	return t >= LAMP_OUT_AT


## 世界的亮度倍率（CanvasModulate）
static func world_dim(t: float) -> float:
	return lerpf(1.0, WORLD_DIM, ease_in_out(_u(t, DIM_FROM, DIM_TO)))


## 骨架整體透明度：900–1400 ms ease-in 淡出（有 B7 時 295 ms 起骨架藏起來，由分格圖接手）
static func rig_alpha(t: float, sheet: bool = false) -> float:
	if sheet and t >= SHEET_FROM:
		return 0.0
	return 1.0 - ease_in(_u(t, DISSOLVE_FROM, DISSOLVE_TO))


static func dissolve_from(sheet: bool = false) -> float:
	return SHEET_DISSOLVE_FROM if sheet else DISSOLVE_FROM


## 觸地灰塵：{"on", "alpha"}
static func dust(t: float) -> Dictionary:
	var on := t >= KNEEL_AT and t < KNEEL_AT + DUST_MS
	return {"on": on, "alpha": DUST_ALPHA * (1.0 - ease_out(_u(t, KNEEL_AT, KNEEL_AT + DUST_MS))) if on else 0.0}


## 燈熄那一縷煙：{"on", "dy"（往上為負）, "alpha"}
static func smoke(t: float) -> Dictionary:
	var on := t >= LAMP_OUT_AT and t < LAMP_OUT_AT + SMOKE_MS
	var u := _u(t, LAMP_OUT_AT, LAMP_OUT_AT + SMOKE_MS)
	return {"on": on, "dy": -SMOKE_RISE_PX * ease_out(u), "alpha": SMOKE_COLOR.a * (1.0 - u) if on else 0.0}


## 16 顆星砂的出生表（固定種子，每次死亡一樣）：
## {"at", "bone", "kind"（star／dust）, "scale", "vx", "vy", "period", "phase", "life", "jit"}
static func mote_spawns(sheet: bool = false, seed_value: int = 7) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bones: Array = []
	for bone in MOTE_BONES:
		bones.append(bone)
	for bone in MOTE_BONES:
		bones.append(bone)
	while bones.size() < MOTE_COUNT:
		bones.append(MOTE_BONES[rng.randi_range(0, MOTE_BONES.size() - 1)])
	var out: Array = []
	var start := dissolve_from(sheet)
	for i in MOTE_COUNT:
		var dust_kind := MOTE_DUST_SLOTS.has(i)
		out.append({
			"at": start + i * MOTE_EVERY_MS,
			"bone": String(bones[i]),
			"kind": "dust" if dust_kind else "star",
			"scale": 0.05 if dust_kind else rng.randf_range(0.035, 0.06),
			"vx": rng.randf_range(0.0, 25.0),
			"vy": -rng.randf_range(40.0, 90.0),
			"period": rng.randf_range(400.0, 600.0),
			"phase": rng.randf_range(0.0, TAU),
			"life": rng.randf_range(700.0, 900.0),
			"jit": Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-6.0, 6.0)),
		})
	return out


## 一顆星砂在 t 時的狀態（origin：出生那根骨頭的世界位置；drift：往哪邊偏，+1／-1）。不在就回傳 {}
static func mote_state(spawn: Dictionary, t: float, origin: Vector2, drift: float) -> Dictionary:
	var age := t - float(spawn.at)
	var life := float(spawn.life)
	if age < 0.0 or age > life:
		return {}
	var s := age / 1000.0
	var sway := MOTE_SWAY_PX * sin(TAU * age / float(spawn.period) + float(spawn.phase))
	var pos: Vector2 = origin + (spawn.jit as Vector2) + Vector2(drift * float(spawn.vx) * s + sway, float(spawn.vy) * s)
	var alpha := MOTE_PEAK * clampf(age / MOTE_FADE_IN_MS, 0.0, 1.0) * clampf((life - age) / MOTE_FADE_OUT_MS, 0.0, 1.0)
	return {"pos": pos, "alpha": alpha, "scale": float(spawn.scale) * lerpf(1.0, 0.6, age / life), "kind": spawn.kind}


# ---- 重生（rt） ----

## 鏡頭從死亡的地方平移到燈臺：450 ms ease-in-out
static func camera_pan(rt: float, from: Vector2, to: Vector2) -> Vector2:
	return from.lerp(to, ease_in_out(_u(rt, 0.0, PAN_MS)))


static func panning(rt: float) -> bool:
	return rt >= 0.0 and rt < PAN_MS


## 頭目戰中倒下：平移結束（競技場已經不在畫面裡）才把頭目刪掉重建
static func boss_rebuild_at(respawned_at: float) -> float:
	return respawned_at + PAN_MS


static func respawn_world_dim(rt: float) -> float:
	return lerpf(WORLD_DIM, 1.0, ease_out(_u(rt, 0.0, DIM_BACK_MS)))


## 提燈的光回來（300 ms 起 400 ms ease-out）
static func light_back_k(rt: float) -> float:
	return ease_out(_u(rt, LIGHT_BACK_AT, LIGHT_BACK_AT + LIGHT_BACK_MS))


static func lantern_back_tint(rt: float) -> Color:
	return LANTERN_OUT_TINT.lerp(Color.WHITE, light_back_k(rt))


## 燈臺的星芒亮一下：回傳 0–1（0.12 倍 → 0.2 倍 → 0.12 倍）
static func lamp_flare_k(rt: float) -> float:
	var up := ease_out(_u(rt, FLARE_AT, FLARE_AT + FLARE_UP_MS))
	var down := ease_in_out(_u(rt, FLARE_AT + FLARE_UP_MS, FLARE_AT + FLARE_UP_MS + FLARE_DOWN_MS))
	return up * (1.0 - down)


static func lamp_flare_scale(rt: float) -> float:
	return lerpf(LAMP_GLOW_SCALE, LAMP_FLARE_SCALE, lamp_flare_k(rt))


## 重生後主角的透明度：0–250 ms 看不見、250–450 ms 浮現（ease-out），之後是無敵閃爍，無敵結束回 1
static func respawn_alpha(rt: float, guard_ms: float = -1.0) -> float:
	if guard_ms < 0.0:
		guard_ms = Tuning.FEEL.respawn_invulnerable_ms
	if rt < BLINK_FROM:
		return ease_out(_u(rt, APPEAR_FROM, APPEAR_TO))
	if rt >= guard_ms:
		return 1.0
	var period := BLINK_FAST_PERIOD if guard_ms - rt <= BLINK_FAST_LAST else BLINK_PERIOD
	return 1.0 if fposmod(rt - BLINK_FROM, period) < period / 2.0 else BLINK_LOW


## 重生後播一次 cast（舉燈）的那段
static func casting(rt: float) -> bool:
	return rt >= CAST_AT and rt < CAST_AT + 360.0


static func input_locked(rt: float) -> bool:
	return rt >= 0.0 and rt < Tuning.FEEL.respawn_input_lock_ms


## 重生無敵：敵人、頭目、陷阱、掉坑在這段時間都不扣血
static func guarded(now: float, respawned_at: float) -> bool:
	return respawned_at > -1000.0 and now >= respawned_at and now - respawned_at < Tuning.FEEL.respawn_invulnerable_ms


## 12 顆聚回來的星砂（固定種子）：前 4 顆從燈臺頭出發，其他從主角周圍 60–90 px 的圓上；
## 每顆 350–450 ms、ease-in，在 450 ms 前到。{"from"（lamp／ring）, "start", "dur", "angle", "radius", "jit", "scale"}
static func gather_spawns(seed_value: int = 11) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array = []
	for i in GATHER_COUNT:
		var dur := rng.randf_range(350.0, 450.0)
		out.append({
			"from": "lamp" if i < GATHER_FROM_LAMP else "ring",
			"dur": dur,
			"start": maxf(0.0, GATHER_END - dur - rng.randf_range(0.0, 50.0)),
			"angle": TAU * float(i) / float(GATHER_COUNT) + rng.randf_range(-0.2, 0.2),
			"radius": rng.randf_range(60.0, 90.0),
			"jit": Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 8.0)),
			"scale": rng.randf_range(0.035, 0.055),
		})
	return out


static func gather_state(spawn: Dictionary, rt: float, lamp_point: Vector2, target: Vector2) -> Dictionary:
	var age := rt - float(spawn.start)
	var dur := float(spawn.dur)
	if age < 0.0 or age > dur:
		return {}
	var from: Vector2
	if String(spawn.from) == "lamp":
		from = lamp_point + (spawn.jit as Vector2)
	else:
		from = target + Vector2(cos(float(spawn.angle)), sin(float(spawn.angle))) * float(spawn.radius)
	var u := age / dur
	var alpha := MOTE_PEAK * clampf(age / 80.0, 0.0, 1.0) * clampf((dur - age) / 60.0, 0.0, 1.0)
	return {"pos": from.lerp(target, ease_in(u)), "alpha": alpha, "scale": float(spawn.scale) * lerpf(1.0, 0.6, u)}


# ---- B7、B8 新圖接口 ----

## B7 死亡分格圖的資料；圖或欄位不齊就回傳 {}（照現有骨架做 A 類）
static func sheet_meta() -> Dictionary:
	if _sheet_checked:
		return _sheet_meta
	_sheet_checked = true
	if not ResourceLoader.exists(SHEET_PNG) or not FileAccess.file_exists(SHEET_JSON):
		return _sheet_meta
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SHEET_JSON))
	if valid_sheet_meta(parsed):
		_sheet_meta = parsed
	return _sheet_meta


static func valid_sheet_meta(meta: Variant) -> bool:
	if not (meta is Dictionary):
		return false
	for field in ["frames", "w", "h", "base_y", "foot_x"]:
		if not (meta as Dictionary).has(field):
			return false
	if int(meta.frames) < 4:
		return false
	var foot: Variant = meta.foot_x
	return not (foot is Array) or (foot as Array).size() >= 4


static func has_sheet() -> bool:
	return not sheet_meta().is_empty()


## 第 i 格的腳底錨點 x（foot_x 可以每格各寫）
static func sheet_foot_x(meta: Dictionary, i: int) -> float:
	var foot: Variant = meta.foot_x
	return float(foot[i]) if foot is Array else float(foot)


## B7 時間表（美術文件「新圖上線後的時間表」）：
## {"frame"（-1 = 還是骨架）, "prev"（交叉淡化的上一格，-1 沒有）, "mix"（0–1）, "dx"（往後，朝向座標）, "dy", "alpha"}
static func sheet_frame(t: float) -> Dictionary:
	var out := {"frame": -1, "prev": -1, "mix": 1.0, "dx": 0.0, "dy": 0.0, "alpha": 1.0}
	if t < SHEET_FRAME_AT[0]:
		return out
	out.dx = -SHEET_BACK_PX * ease_out(_u(t, SHEET_FRAME_AT[0], SHEET_FRAME_AT[1]))
	if t < SHEET_FRAME_AT[1]:
		out.frame = 0
	elif t < SHEET_FRAME_AT[2]:
		out.frame = 1
	elif t < SHEET_FRAME_AT[3]:
		out.frame = 2
		out.dy = SHEET_BUMP_PX * (1.0 - ease_out(_u(t, SHEET_FRAME_AT[2], SHEET_FRAME_AT[2] + SHEET_BUMP_MS)))
	else:
		out.frame = 3
		out.prev = 2
		out.mix = _u(t, SHEET_FRAME_AT[3], SHEET_FRAME_AT[3] + SHEET_CROSS_MS)
		out.alpha = 1.0 - ease_in(_u(t, SHEET_FRAME_AT[3], SHEET_FADE_TO))
	return out


## B8 的某一件（kind）在 cat_motes 圖上的框；沒有圖或沒有這件就回傳 Rect2()（用現有 star_spark／moth_dust）
static func mote_piece(kind: String) -> Rect2:
	if not FxArt.has(MOTES_KEY):
		return Rect2()
	for piece in FxArt.pieces(MOTES_KEY):
		if String(piece.kind) == kind:
			return piece.rect
	return Rect2()
