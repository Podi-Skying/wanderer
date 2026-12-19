class_name StrawDoll
extends Node2D
## 霧林草偶／霧殼草偶，以及第二到七夜的小怪。行為在 EnemyBrain，這裡只負責移動和畫面。
## 普通攻擊不畫地面範圍預警（#35，總監：小怪不要 ground_warn，頭目大招才有）；
## 改用 EnemyRhythm 的三段節奏讓玩家讀出要出手：後仰停住＋閃一下白 → 往前撲 → 垂頭收招。
## Sprint 3 第二輪（美術總監 A4–A7）：攻擊借走路格；死亡不再整張後倒 79°、不沉進地面、不貼整張稻草面具圖，
## 改成後仰定格＋身體淡出，稻草和面具碎片（straw_scraps 切出的單塊）各自飛出去落地；
## 有自己側面圖的敵人（駝鈴盜、井影獵犬…）死亡不噴稻草，只閃一下 hit_spark 和腳邊灰塵。

const TEXTURE_PATH := "res://assets/enemies/straw-doll-side.webp"
## 腳底中心在圖寬的 43%（鐮刀往右伸出去）
const PIVOT_X := 0.43
## ChatGPT 畫的八格走路（朝右），霧林草偶這一家用它；腳底中心在每格寬的 39%（每格留夠寬，鐮刀不會被切掉）
const WALK_PATH := "res://assets/enemies/straw-doll-walk.webp"
const WALK_FRAMES := 8
const WALK_FOOT_X := 0.392
## B 類新圖（還沒到）：攻擊三格、死亡三格，橫排分格圖＋同名 json（frames、w、h、base_y、foot_x，和走路圖同格式）。
## 有圖就自動換格，沒有就借走路格（EnemyRhythm.frame_for、EnemyFx.doll_death）
const ATTACK_PATH := "res://assets/enemies/straw-doll-attack.webp"
const DEATH_PATH := "res://assets/enemies/straw-doll-death.webp"
const LOOK_HEIGHT := 150.0
const NIGHT_SHELL_RADIUS := 182.0
const DUST_TINT := Color(0.78, 0.78, 0.74)
## B6 刀光（fx.json 的 sickle_slash，三格橫排）圖到了才畫；位置、縮放等圖到了再對
const SLASH_SCALE := 0.35

var brain: EnemyBrain
var home_left := 0.0
var home_right := 0.0
var size_scale := 1.0
var push_velocity := 0.0
## 擊退減速度（px/s²）：HitFeel.knock_motion 算的，時間到正好停在擊退距離
var push_decel := 820.0
## 打擊感：全域頓幀結束後這隻再多停到 freeze_until（原地抖 2 px）；微浮空只動圖、不動判定
var freeze_until := 0.0
var hop_vy := 0.0
var hop_y := 0.0
## 這次受擊閃白的峰值和長度（事件不同）
var flash_peak := HitFlash.PEAK
var flash_ms := HitFlash.MS
var telegraph_until := 0.0
var telegraph_start := 0.0
var shell_progress := 0.0
var hit_flash_until := 0.0
var sprite: Sprite2D
## 相加混色的特效層（其他夜敵人死亡的 hit_spark、之後的刀光）
var glow_layer: FxLayer
var _now := 0.0
var texture_path := TEXTURE_PATH
var tint := Color.WHITE
var look_height := LOOK_HEIGHT
## 走路動畫：照走的距離推進步伐，身體上下彈、前傾、左右晃
var walk_phase := 0.0
var _base_scale := 1.0
var _strike_at := -9999.0
var _lunge_px := 0.0
var _strike_dir := 1.0
## 分格圖：walk（一定有；單張側面圖時 frames = 1）、attack、death（B 類新圖到了才有）
var _sheets := {}
var _sheet := ""
var _foot_x := PIVOT_X
## 受擊後仰和倒地動畫（EnemyFx）
var hurt_at := -9999.0
var died_at := -1.0
var _death_face := 1.0
## 倒地時往哪邊退、往哪邊後仰（被打的反方向，1 往右）
var _death_away := 1.0
var _pieces: Array = []


func setup(spawn: Dictionary) -> void:
	var arch: Dictionary = spawn.archetype if spawn.has("archetype") else Night.archetype(spawn.get("kind", "straw"))
	brain = EnemyBrain.new(arch)
	# 進城的夜晚每隻怪有自己那一層的 y（CityNight）；直線版都站在地面
	position = Vector2(spawn.x, float(spawn.get("y", Night.GROUND_TOP)))
	home_left = spawn.home_left
	home_right = spawn.home_right
	size_scale = float(spawn.scale)
	texture_path = texture_for(str(arch.get("id", "")))
	# 還沒有自己圖的敵人先借草偶的圖，染上這一夜給的顏色
	var look: Dictionary = spawn.get("look", {})
	if texture_path == TEXTURE_PATH and look.has("tint"):
		tint = Color.hex((int(look.tint) << 8) | 0xff)
	if texture_path != TEXTURE_PATH:
		# 草偶圖的 150 對應資料裡的 160，自己的圖照同樣比例換算
		look_height = float(look.get("height", 160.0)) * LOOK_HEIGHT / 160.0


## 腳底中心在一格寬的幾成：草偶走路圖 39%、草偶單張 43%、其他敵人的圖去背後裁切在正中間；B 類新圖照它的 json
func pivot_x() -> float:
	return _foot_x


func _frame_width() -> float:
	return float(sprite.texture.get_width()) / float(sprite.hframes)


## 敵人有 ChatGPT 畫的側面圖（assets/enemies/<id>-side.webp）就用，沒有就用草偶
static func texture_for(id: String) -> String:
	var path := "res://assets/enemies/%s-side.webp" % id
	return path if id != "" and ResourceLoader.exists(path) else TEXTURE_PATH


## 草偶這一家（用草偶圖，包括借圖染色的沙紋草偶、夜幕影偶、星殼…）：死亡噴稻草和面具碎片。
## 有自己側面圖的敵人不噴（A5：之前第二到七夜的駝鈴盜、井影獵犬、墨字書僮死掉也噴出稻草面具）
static func sheds_straw(path: String) -> bool:
	return path == TEXTURE_PATH


func straw() -> bool:
	return sheds_straw(texture_path)


## 讀一張 B 類分格圖（png ＋ 同名 json），沒有就不加
func _load_sheet(sheet_name: String, png: String) -> void:
	var json := png.get_basename() + ".json"
	if not ResourceLoader.exists(png) or not FileAccess.file_exists(json):
		return
	var m: Variant = JSON.parse_string(FileAccess.get_file_as_string(json))
	if not (m is Dictionary):
		return
	var tex: Texture2D = load(png)
	_sheets[sheet_name] = {"tex": tex, "frames": maxi(1, int(m.get("frames", 1))), "foot": float(m.get("foot_x", 0.5)),
		"base": float(m.get("base_y", tex.get_height()))}


func has_sheet(sheet_name: String) -> bool:
	return _sheets.has(sheet_name)


## 換分格圖（walk／attack／death），沒有那張就用走路圖
func _use_sheet(sheet_name: String) -> void:
	var key := sheet_name if _sheets.has(sheet_name) else "walk"
	if key == _sheet:
		return
	var sh: Dictionary = _sheets[key]
	sprite.frame = 0
	sprite.texture = sh.tex
	sprite.hframes = int(sh.frames)
	_foot_x = float(sh.foot)
	sprite.offset = Vector2(-_frame_width() * _foot_x, -float(sh.base))
	_sheet = key


func _ready() -> void:
	if _bar_tex == null and ResourceLoader.exists(BAR_ART):
		_bar_tex = load(BAR_ART)
	sprite = Sprite2D.new()
	var texture: Texture2D = load(texture_path)
	var frames := 1
	_foot_x = PIVOT_X if straw() else 0.5
	if straw() and ResourceLoader.exists(WALK_PATH):
		texture = load(WALK_PATH)
		frames = WALK_FRAMES
		_foot_x = WALK_FOOT_X
		_load_sheet("attack", ATTACK_PATH)
		_load_sheet("death", DEATH_PATH)
	_sheets["walk"] = {"tex": texture, "frames": frames, "foot": _foot_x, "base": texture.get_height() * 0.99}
	sprite.centered = false
	var s := look_height / float(texture.get_height()) * size_scale
	sprite.scale = Vector2(s, s)
	_base_scale = s
	_use_sheet("walk")
	sprite.modulate = tint
	if brain.arch.shelled:
		sprite.modulate = tint * Color8(0x9f, 0xb0, 0xb4)
	# 精靈畫在節點自己的 _draw 底下，夜殼、稻草、血條才在身體前面
	sprite.show_behind_parent = true
	add_child(sprite)
	sprite.material = HitFlash.material()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	glow_layer = FxArt.add_layer(self, _draw_glow, true)


func alive() -> bool:
	return brain.mode != "dead"


func hurt_box() -> Rect2:
	var w := 70.0 * size_scale
	var h := look_height * size_scale * 0.9
	return Rect2(position.x - w / 2.0, position.y - h, w, h)


func tick(now: float, delta_ms: float, player: Player) -> Array:
	_now = now
	if not alive():
		return []
	if now < freeze_until:
		# 單獨多停：不動腦、不移動，原地抖一下
		var face0 := -1.0 if brain.facing < 0 else 1.0
		_animate(now, face0, 0.0)
		sprite.position.x += sin(now * 0.9) * HitFeel.LOCAL_JITTER_PX
		sprite.position.y += hop_y
		sprite.modulate = (Color8(0x9f, 0xb0, 0xb4) if brain.shell_intact else Color.WHITE) * tint
		HitFlash.set_amount(sprite, HitFlash.amount(now, hit_flash_until, flash_peak, flash_ms))
		queue_redraw()
		glow_layer.queue_redraw()
		return []
	var result := brain.step({
		"now": now, "x": position.x, "player_x": player.global_position.x, "player_y": player.global_position.y,
		"enemy_y": position.y, "home_left": home_left, "home_right": home_right,
	})
	var dt := delta_ms / 1000.0
	var before := position.x
	var knock: Array = HitFeel.knock_step(push_velocity, push_decel, dt)
	position.x += float(result.velocity_x) * dt + float(knock[0])
	push_velocity = float(knock[1])
	_hop_step(dt)
	position.x = clampf(position.x, home_left - 40.0, home_right + 40.0)
	for event in result.events:
		if event.type == "telegraph":
			telegraph_start = now
			telegraph_until = now + float(event.duration_ms)
		elif event.type == "strike":
			# 判定照舊在出手那一刻、用撲擊後的位置（main 接著判）；畫面上的 70 ms 位移是圖的補間（EnemyRhythm 的 lag）
			var before_lunge := position.x
			position.x += float(event.direction) * float(event.lunge_px)
			_strike_at = now
			_strike_dir = float(event.direction)
			_lunge_px = absf(position.x - before_lunge)
	var face := -1.0 if brain.facing < 0 else 1.0
	var walked := absf(position.x - before) if absf(push_velocity) < 1.0 else 0.0
	_animate(now, face, walked)
	sprite.position.y += hop_y
	var base := (Color8(0x9f, 0xb0, 0xb4) if brain.shell_intact else Color.WHITE) * tint
	sprite.modulate = base
	# 受擊暖白閃（之前整隻染正紅）；預備停住那一刻也閃一下白（#35），取兩個較亮的
	HitFlash.set_amount(sprite, maxf(HitFlash.amount(now, hit_flash_until, flash_peak, flash_ms), EnemyRhythm.tell_flash(_rhythm(now))))
	queue_redraw()
	glow_layer.queue_redraw()
	return result.events


## 攻擊節奏現在在哪一段（EnemyRhythm）
func _rhythm(now: float) -> Dictionary:
	var since_tell := now - telegraph_start if now < telegraph_until else 99999.0
	return EnemyRhythm.phase(brain.mode, since_tell, telegraph_until - telegraph_start, now - _strike_at, float(brain.arch.get("recover_ms", 650.0)))


## 依狀態擺姿勢：走路（彈、傾、晃）、待機呼吸、硬直時抖；攻擊三段（預備、出手、收招）照 EnemyRhythm.pose。
## rhythm 是 EnemyRhythm.phase 的結果；回傳 {lift, lean, sx, sy, shift（往面向那邊挪幾像素）, lag（撲擊補間還差幾成）, frame（借走路第幾格，-1 不換）}
static func pose(mode: String, now: float, phase: float, rhythm: Dictionary = {}) -> Dictionary:
	var lift := 0.0
	var lean := 0.0
	var sx := 1.0
	var sy := 1.0
	var attack := EnemyRhythm.pose(rhythm, now)
	if not attack.is_empty() and mode != "stagger":
		return {"lift": 0.0, "lean": float(attack.lean), "sx": float(attack.sx), "sy": float(attack.sy),
			"shift": float(attack.shift), "lag": float(attack.lag), "frame": int(attack.frame)}
	if mode == "stagger":
		lean = sin(now / 40.0) * 0.06
		sy = 0.94
	elif mode == "patrol" or mode == "chase":
		var step := sin(phase)
		lift = absf(step) * 7.0
		lean = (0.1 if mode == "chase" else 0.05) + step * 0.05
		sy = 1.0 + 0.04 * absf(step)
		sx = 1.0 - 0.03 * absf(step)
	else:
		sy = 1.0 + 0.018 * sin(now / 380.0)
	return {"lift": lift, "lean": lean, "sx": sx, "sy": sy, "shift": 0.0, "lag": 0.0, "frame": -1}


## 這一格的變形：同一時間只取一組（A7）——受擊後仰那 180 ms 只用受擊的，不再和攻擊、走路的相乘；
## 壓扁、拉長夾在 ±6%。回傳 {lean, sx, sy, shift}（shift 已經是像素，攻擊姿勢的 shift 乘了 size_scale）
static func blend(pz: Dictionary, hp: Dictionary, size_k: float) -> Dictionary:
	var out := {"lean": float(pz.lean), "sx": float(pz.sx), "sy": float(pz.sy), "shift": float(pz.shift) * size_k}
	if bool(hp.get("active", false)):
		out = {"lean": float(hp.lean), "sx": float(hp.sx), "sy": float(hp.sy), "shift": float(hp.shift)}
	out.sx = EnemyFx.clamp_squash(float(out.sx))
	out.sy = EnemyFx.clamp_squash(float(out.sy))
	return out


func _animate(now: float, face: float, walked: float) -> void:
	walk_phase += walked * 0.085
	var moving := walked > 0.05
	var mode := brain.mode if moving or brain.mode != "patrol" and brain.mode != "chase" else "idle"
	var rh := _rhythm(now)
	var pz := pose(mode, now, walk_phase, rh)
	var b := blend(pz, EnemyFx.hurt_pose(now - hurt_at), size_scale)
	var lift := float(pz.lift)
	var fr := EnemyRhythm.frame_for(rh, has_sheet("attack")) if mode != "stagger" else {"sheet": "walk", "frame": -1}
	_use_sheet(String(fr.sheet))
	if _sheet == "walk" and sprite.hframes > 1:
		# 分格圖自己會邁腿：走路時照步伐換格，彈跳減到三成；停下來站第一格；攻擊時借第 3、4、0 格
		if int(fr.frame) >= 0:
			sprite.frame = int(fr.frame) % sprite.hframes
		else:
			sprite.frame = int(fposmod(walk_phase, TAU) / TAU * WALK_FRAMES) % WALK_FRAMES if moving else 0
		lift *= 0.3
	elif _sheet != "walk":
		sprite.frame = clampi(int(fr.frame), 0, sprite.hframes - 1)
	# 撲擊補間：節點已經在撲擊後的位置，圖往回退還沒走完的那段
	var lag := float(pz.lag) * _lunge_px
	sprite.position = Vector2(float(b.shift) * face - lag * _strike_dir, -lift * size_scale)
	sprite.rotation = float(b.lean) * face
	sprite.scale = Vector2(_base_scale * float(b.sx) * face, _base_scale * float(b.sy))
	sprite.offset.x = -_frame_width() * pivot_x()


## 被打中：後仰一下
func on_hurt(now: float) -> void:
	hurt_at = now


## 被打倒：開始倒地動畫（後仰定格、身體淡出、碎片飛出去落地），播完才消失。away 是被打飛的方向（1 往右）
func die(now: float, away: float = 0.0) -> void:
	died_at = now
	_death_face = -1.0 if brain.facing < 0 else 1.0
	_death_away = signf(away) if away != 0.0 else -_death_face
	telegraph_until = 0.0
	_pieces = []
	if straw():
		var custom := FxArt.pieces("doll_pieces") if has_sheet("death") else []
		_pieces = EnemyFx.doll_pieces(look_height * size_scale, size_scale, custom)


## 死了以後每格叫這個；倒地動畫播完就藏起來，回傳還在不在播
func tick_dead(now: float) -> bool:
	_now = now
	if not visible:
		return false
	if died_at < 0.0:
		visible = false
		return false
	var d := EnemyFx.doll_death(now - died_at, has_sheet("death"))
	if d.done:
		visible = false
		return false
	queue_redraw()
	glow_layer.queue_redraw()
	if int(d.frame) < 0:
		# 頓幀：停在被打倒那一格
		return true
	_use_sheet(String(d.sheet))
	if sprite.hframes > 1:
		sprite.frame = clampi(int(d.frame), 0, sprite.hframes - 1)
	# 不轉倒、不沉（腳底貼地）、不壓：只往被打的反方向退 10 px、後仰 ≤ 0.12 弧度、淡出
	sprite.rotation = float(d.lean) * _death_away
	sprite.position = Vector2(float(d.shift) * size_scale * _death_away, -float(d.sink))
	sprite.scale = Vector2(_base_scale * float(d.sx) * _death_face, _base_scale * float(d.sy))
	sprite.offset.x = -_frame_width() * pivot_x()
	sprite.modulate = Color(tint.r * 0.8, tint.g * 0.78, tint.b * 0.74, float(d.alpha))
	HitFlash.set_amount(sprite, HitFlash.amount(now, hit_flash_until, flash_peak, flash_ms))
	return true


## 擊退 px，在 ms 內減速停下；vy < 0 時微浮空（只動圖）。ms 不給就照普通攻擊的 140 ms
func knock(direction: float, px: float, ms: float = 140.0, vy: float = 0.0) -> void:
	var motion := HitFeel.knock_motion(px, ms)
	push_velocity = direction * motion.x
	push_decel = motion.y if motion.y > 0.0 else 820.0
	if vy < 0.0:
		hop_vy = vy


## 被打中那一刻：閃白用事件自己的峰值和長度，另外多停 local_ms
func feel_hit(now: float, flash_until: float, peak: float, ms: float, local_ms: float) -> void:
	hit_flash_until = flash_until
	flash_peak = peak
	flash_ms = ms
	freeze_until = maxf(freeze_until, now + local_ms)


func _hop_step(dt: float) -> void:
	if hop_vy == 0.0 and hop_y == 0.0:
		return
	hop_y += hop_vy * dt
	hop_vy += 1100.0 * dt
	if hop_y >= 0.0:
		hop_y = 0.0
		hop_vy = 0.0


## 一般混色：倒地散出的稻草和面具碎片、腳邊灰塵、夜殼、血條（精靈設成 show_behind_parent，這些畫在身體前面）
func _draw() -> void:
	if not alive():
		if died_at >= 0.0 and visible:
			var since := _now - died_at
			# 碎片：x 往正＝被打飛的方向（乘 _death_away），各自飛、落地就停、躺一下淡出
			var key := "doll_pieces" if has_sheet("death") and FxArt.has("doll_pieces") else "straw_scraps"
			for st in EnemyFx.pieces_at(_pieces, since):
				var a := float(st.alpha)
				if a <= 0.0:
					continue
				var pos: Vector2 = st.pos
				FxArt.draw_region(self, key, st.src, Vector2(pos.x * _death_away, pos.y), float(st.scale),
					Color(tint.r, tint.g, tint.b, a), _death_away < 0.0, float(st.rot) * _death_away)
			var dust := EnemyFx.doll_dust(since, straw())
			if float(dust.alpha) > 0.0:
				FxArt.draw_at(self, "impact_dust", "base_center", Vector2(0, 2.0), float(dust.scale) * size_scale, Color(DUST_TINT, float(dust.alpha)))
		return
	var h := look_height * size_scale
	# 夜殼：一圈淡藍的殼，舉燈照它時越來越亮
	if brain.shell_intact:
		var k := 62.0 * size_scale / NIGHT_SHELL_RADIUS
		FxArt.draw_at(self, "night_shell", "ring_center", Vector2(0, -h * 0.5), k, Color(1, 1, 1, 0.35 + shell_progress * 0.6))
	# 血條：介面部的 bar_short 長條框，填色用同一張圖上橫桿那一段染成褪色赭紅（Sprint 1 QA 複驗 P2：之前是 draw_rect）
	var ratio := float(brain.health) / float(brain.arch.max_health)
	if ratio < 1.0 and _bar_tex != null:
		for part in health_bar_parts(h, ratio):
			draw_texture_rect_region(_bar_tex, part.dest, part.src, part.color)


## 相加混色：其他夜敵人倒下那一刻的 hit_spark（A5）；B6 刀光圖到了以後的鐮刀刀光
func _draw_glow(layer: CanvasItem) -> void:
	var h := look_height * size_scale
	if not alive():
		if died_at >= 0.0 and visible and not straw():
			var a := EnemyFx.death_spark(_now - died_at)
			if a > 0.0:
				FxArt.draw_at(layer, "hit_spark", "hot_spot", Vector2(0, -h * 0.5), 0.22, Color(1, 1, 1, a))
		return
	if not FxArt.has("sickle_slash"):
		return
	var f := EnemyRhythm.slash_frame(_rhythm(_now))
	if f < 0:
		return
	var m := FxArt.meta("sickle_slash")
	var cw := float(m.get("w", 0)) / 3.0
	var face := -1.0 if brain.facing < 0 else 1.0
	var src := Rect2(cw * f, 0, cw, float(m.get("h", 0)))
	FxArt.draw_region(layer, "sickle_slash", src, Vector2(face * 40.0 * size_scale, -h * 0.45), SLASH_SCALE * size_scale, Color.WHITE, face < 0.0)


## 血條的圖：assets/ui/bar_short.webp（395×36，兩條橫桿中間的空隙 y 12–25，左右收尾到 x 30／365，見 frames.json）
const BAR_ART := "res://assets/ui/bar_short.webp"
const BAR_W := 60.0
const BAR_H := 5.0
const BAR_GAP := Vector2(12, 25)
const BAR_INNER := Vector2(30, 365)
const BAR_SIZE := Vector2(395, 36)
## 填色：上面那根橫桿（y 6–11 全不透明）的直段，染成褪色赭紅
const BAR_FILL_SRC := Rect2(60, 6, 280, 6)
const BAR_FILL_TINT := Color(0.95, 0.52, 0.42)
static var _bar_tex: Texture2D


## 血條各段（純計算，畫圖和測試用）：左收尾、中段、右收尾照同一個倍率 k 縮小（不放大、不變形），填色在兩條橫桿中間
static func health_bar_parts(h: float, ratio: float) -> Array:
	var inner := Rect2(-BAR_W / 2.0 - 1.0, -h - 16.0 - 1.0, BAR_W + 2.0, BAR_H + 2.0)
	var k := inner.size.y / (BAR_GAP.y - BAR_GAP.x)
	var top := inner.position.y - BAR_GAP.x * k
	var x0 := BAR_INNER.x
	var x1 := BAR_INNER.y
	var mid_src_w := inner.size.x / k
	var mid_src_x := (x0 + x1) / 2.0 - mid_src_w / 2.0
	var out: Array = []
	var fill_w := BAR_W * clampf(ratio, 0.0, 1.0)
	if fill_w > 0.0:
		var src_w := minf(BAR_FILL_SRC.size.x, fill_w / k)
		out.append({"dest": Rect2(-BAR_W / 2.0, -h - 16.0, fill_w, BAR_H),
			"src": Rect2(BAR_FILL_SRC.position, Vector2(src_w, BAR_FILL_SRC.size.y)), "color": BAR_FILL_TINT})
	out.append({"dest": Rect2(inner.position.x - x0 * k, top, x0 * k, BAR_SIZE.y * k), "src": Rect2(0, 0, x0, BAR_SIZE.y), "color": Color.WHITE})
	out.append({"dest": Rect2(inner.position.x, top, inner.size.x, BAR_SIZE.y * k), "src": Rect2(mid_src_x, 0, mid_src_w, BAR_SIZE.y), "color": Color.WHITE})
	out.append({"dest": Rect2(inner.end.x, top, (BAR_SIZE.x - x1) * k, BAR_SIZE.y * k), "src": Rect2(x1, 0, BAR_SIZE.x - x1, BAR_SIZE.y), "color": Color.WHITE})
	return out
